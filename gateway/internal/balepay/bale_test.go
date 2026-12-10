package balepay

import (
	"context"
	"encoding/json"
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"
)

const secretToken = "123456:SECRET-bot-token"

// fakeTapi is Bale's API: it answers by method name and keeps what it was sent.
func fakeTapi(t *testing.T, handle func(method string, body map[string]any) (int, string)) (*Client, *[]string) {
	t.Helper()
	var seen []string
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodPost || !strings.HasPrefix(r.URL.Path, "/bot"+secretToken+"/") {
			t.Errorf("unexpected request %s %s", r.Method, r.URL.Path)
		}
		raw, _ := io.ReadAll(r.Body)
		var body map[string]any
		_ = json.Unmarshal(raw, &body)
		method := strings.TrimPrefix(r.URL.Path, "/bot"+secretToken+"/")
		seen = append(seen, method+" "+string(raw))
		code, out := handle(method, body)
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(code)
		_, _ = io.WriteString(w, out)
	}))
	t.Cleanup(srv.Close)
	return NewClient(srv.URL, secretToken), &seen
}

func TestTheClientSpeaksBalesBotAPI(t *testing.T) {
	c, seen := fakeTapi(t, func(method string, body map[string]any) (int, string) {
		switch method {
		case "getMe":
			return 200, `{"ok":true,"result":{"id":9,"is_bot":true,"first_name":"Aseman","username":"aseman_pay_bot"}}`
		case "getUpdates":
			return 200, `{"ok":true,"result":[
			 {"update_id":41,"message":{"message_id":3,"from":{"id":77},"chat":{"id":77,"type":"private"},"text":"/start ABCD2345"}},
			 {"update_id":42,"pre_checkout_query":{"id":"q9","from":{"id":77},"currency":"IRR","total_amount":5000000,"invoice_payload":"pay1"}},
			 {"update_id":43,"message":{"message_id":4,"from":{"id":77},"chat":{"id":77,"type":"private"},
			   "successful_payment":{"currency":"IRR","total_amount":5000000,"invoice_payload":"pay1","telegram_payment_charge_id":"tc1","provider_payment_charge_id":"pc1"}}}]}`
		case "sendInvoice":
			return 200, `{"ok":true,"result":{"message_id":55,"chat":{"id":77,"type":"private"}}}`
		}
		return 200, `{"ok":true,"result":true}`
	})
	ctx := context.Background()
	me, err := c.GetMe(ctx)
	if err != nil || me.Username != "aseman_pay_bot" {
		t.Fatalf("%+v %v", me, err)
	}
	ups, err := c.GetUpdates(ctx, 41, 50, 20)
	if err != nil || len(ups) != 3 {
		t.Fatalf("%v %v", ups, err)
	}
	if ups[0].Message.Text != "/start ABCD2345" || ups[1].PreCheckoutQuery.TotalAmount != 5_000_000 || ups[1].PreCheckoutQuery.From.ID != 77 {
		t.Fatalf("%+v %+v", ups[0], ups[1])
	}
	sp := ups[2].Message.SuccessfulPayment
	if sp == nil || sp.ChargeID != "tc1" || sp.ProviderChargeID != "pc1" || sp.InvoicePayload != "pay1" {
		t.Fatalf("%+v", sp)
	}
	msg, err := c.SendInvoice(ctx, Invoice{ChatID: 77, Title: "t", Description: "d", Payload: "pay1", ProviderToken: "WALLET-x", Prices: []LabeledPrice{{Label: "500", Amount: 5_000_000}}})
	if err != nil || msg.MessageID != 55 {
		t.Fatalf("%+v %v", msg, err)
	}
	if err := c.AnswerPreCheckoutQuery(ctx, "q9", false, "no"); err != nil {
		t.Fatal(err)
	}
	if err := c.AnswerPreCheckoutQuery(ctx, "q9", true, ""); err != nil {
		t.Fatal(err)
	}
	if err := c.SendMessage(ctx, 77, "hi"); err != nil {
		t.Fatal(err)
	}

	joined := strings.Join(*seen, "\n")
	for _, want := range []string{
		`getUpdates {"limit":50,"offset":41,"timeout":20}`,
		`"chat_id":77`, `"provider_token":"WALLET-x"`, `"prices":[{"label":"500","amount":5000000}]`, `"payload":"pay1"`,
		`answerPreCheckoutQuery {"error_message":"no","ok":false,"pre_checkout_query_id":"q9"}`,
		`answerPreCheckoutQuery {"ok":true,"pre_checkout_query_id":"q9"}`,
	} {
		if !strings.Contains(joined, want) {
			t.Errorf("a request lacked %s in:\n%s", want, joined)
		}
	}
}

func TestAnErrorFromBaleKeepsItsWordsAndNeverTheToken(t *testing.T) {
	c, _ := fakeTapi(t, func(string, map[string]any) (int, string) {
		return 401, `{"ok":false,"error_code":401,"description":"Unauthorized: bad token ` + secretToken + `"}`
	})
	_, err := c.GetMe(context.Background())
	api, ok := err.(*APIError)
	if !ok || !api.Unauthorized() || api.Code != 401 {
		t.Fatalf("%#v", err)
	}
	if strings.Contains(err.Error(), "SECRET") {
		t.Fatalf("the token is in the error: %v", err)
	}

	c2, _ := fakeTapi(t, func(string, map[string]any) (int, string) { return 502, `<html>bad gateway</html>` })
	if _, err := c2.GetMe(context.Background()); err == nil || strings.Contains(err.Error(), "SECRET") {
		t.Fatalf("%v", err)
	}
}

func TestATransportFailureNeverQuotesTheURLWithTheToken(t *testing.T) {
	// Nothing listens here: Go's own error would say `Post "http://127.0.0.1:1/bot123456:SECRET…/getMe": dial tcp …`.
	c := NewClient("http://127.0.0.1:1", secretToken)
	c.HTTP = &http.Client{Timeout: time.Second}
	_, err := c.GetMe(context.Background())
	if err == nil {
		t.Fatal("want an error")
	}
	if strings.Contains(err.Error(), "SECRET") || strings.Contains(err.Error(), "/bot") {
		t.Fatalf("the bot token leaks through a transport error: %v", err)
	}
	if !strings.Contains(err.Error(), "getMe") {
		t.Fatalf("the error should still say which call failed: %v", err)
	}
}

func TestAnUnexpectedShapeIsAnErrorNotAPanic(t *testing.T) {
	c, _ := fakeTapi(t, func(string, map[string]any) (int, string) { return 200, `{"ok":true,"result":"not a user"}` })
	if _, err := c.GetMe(context.Background()); err == nil {
		t.Fatal("want an error")
	}
}
