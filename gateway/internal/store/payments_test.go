package store

import (
	"context"
	"errors"
	"testing"
	"time"

	"github.com/jackc/pgx/v5"
)

func samplePayment(id, code string, status PaymentStatus, at time.Time) Payment {
	return Payment{
		ID: id, Account: "0000000000000001aaaaaaaaaaaaaaaa", Code: code, PackID: "c500",
		Credits: 500, Units: 5_000_000, PriceToman: 500_000, PriceRial: 5_000_000, Status: status,
		Settlement: []SettlementPart{}, CreatedAt: at, UpdatedAt: at, ExpiresAt: at.Add(30 * time.Minute),
	}
}

// checkPayments is what both stores (memory and PostgreSQL) must do the same way.
func checkPayments(t *testing.T, s *Store) {
	t.Helper()
	ctx := context.Background()
	at := time.Now().UTC().Truncate(time.Millisecond)

	if _, ok, err := s.Payment(ctx, "nope"); err != nil || ok {
		t.Fatalf("a missing payment: ok=%v err=%v", ok, err)
	}
	if _, ok, err := s.PaymentByCode(ctx, "NOPE"); err != nil || ok {
		t.Fatalf("a missing code: ok=%v err=%v", ok, err)
	}

	a := samplePayment("a", "AAAAAAAA", PaymentPending, at)
	b := samplePayment("b", "BBBBBBBB", PaymentPending, at.Add(time.Second))
	for _, p := range []Payment{b, a} { // saved out of order: listing must still be oldest first
		if err := s.SavePayment(ctx, p); err != nil {
			t.Fatal(err)
		}
	}

	got, ok, err := s.Payment(ctx, "a")
	if err != nil || !ok || got.Code != "AAAAAAAA" || got.PriceRial != 5_000_000 || !got.ExpiresAt.Equal(a.ExpiresAt) {
		t.Fatalf("read back: %+v ok=%v err=%v", got, ok, err)
	}
	if byCode, ok, _ := s.PaymentByCode(ctx, "BBBBBBBB"); !ok || byCode.ID != "b" {
		t.Fatalf("by code: %+v ok=%v", byCode, ok)
	}

	// A second payment may not take a code that is in use.
	clash := samplePayment("c", "AAAAAAAA", PaymentPending, at)
	if err := s.SavePayment(ctx, clash); !errors.Is(err, ErrPaymentCodeTaken) {
		t.Fatalf("a duplicate code must be refused, got %v", err)
	}

	// Saving again replaces: settlement and status move forward.
	a.Status = PaymentPaid
	a.ChargeID = "charge-1"
	a.PaidAt = at.Add(time.Minute)
	a.Settlement = []SettlementPart{{Ref: "bale:a:0", CardID: "abc", Units: a.Units, State: "planned"}}
	if err := s.SavePayment(ctx, a); err != nil {
		t.Fatal(err)
	}
	got, _, _ = s.Payment(ctx, "a")
	if got.Status != PaymentPaid || got.ChargeID != "charge-1" || len(got.Settlement) != 1 || got.Settlement[0].State != "planned" || !got.PaidAt.Equal(a.PaidAt) {
		t.Fatalf("an update was lost: %+v", got)
	}

	// A copy read from the store shares nothing with it.
	got.Settlement[0].State = "done"
	again, _, _ := s.Payment(ctx, "a")
	if again.Settlement[0].State != "planned" {
		t.Fatal("the store handed out its own slice")
	}

	open, err := s.OpenPayments(ctx)
	if err != nil || len(open) != 2 || open[0].ID != "a" || open[1].ID != "b" {
		t.Fatalf("open payments: %+v err=%v", open, err)
	}

	// Closed payments are not listed.
	a.Status = PaymentCredited
	b.Status = PaymentExpired
	for _, p := range []Payment{a, b} {
		if err := s.SavePayment(ctx, p); err != nil {
			t.Fatal(err)
		}
	}
	if open, _ := s.OpenPayments(ctx); len(open) != 0 {
		t.Fatalf("credited and expired payments are not open: %+v", open)
	}
}

func TestPaymentsInMemory(t *testing.T) { checkPayments(t, NewMemory()) }

func TestPaymentsInPostgres(t *testing.T) {
	dsn := testDSN(t)
	c, err := pgx.Connect(context.Background(), dsn)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := c.Exec(context.Background(), `DROP TABLE IF EXISTS gateway.bale_payments`); err != nil {
		t.Fatal(err)
	}
	c.Close(context.Background())
	checkPayments(t, open(t, dsn, ""))
}

func TestPaymentsSurviveReopen(t *testing.T) {
	dsn := testDSN(t)
	ctx := context.Background()
	s := open(t, dsn, "")
	at := time.Now().UTC().Truncate(time.Millisecond)
	p := samplePayment("persist-"+at.Format("150405.000"), "PERSIST"+at.Format("0405"), PaymentInvoiced, at)
	if err := s.SavePayment(ctx, p); err != nil {
		t.Fatal(err)
	}
	s.Close()
	s2 := open(t, dsn, "")
	got, ok, err := s2.Payment(ctx, p.ID)
	if err != nil || !ok || got.Status != PaymentInvoiced {
		t.Fatalf("after reopen: %+v ok=%v err=%v", got, ok, err)
	}
}
