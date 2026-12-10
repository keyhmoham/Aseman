package balepay

import (
	"strings"
	"testing"
)

func env(m map[string]string) Getenv { return func(k string) string { return m[k] } }

func goodEnv() map[string]string {
	return map[string]string{
		EnvBotToken: "111:bot", EnvPayToken: "WALLET-x", EnvDecillionKey: "dk_live_x",
		EnvGiftCards: "gc-aaa, GC-BBB\nGC-aaa", EnvTomanPerCr: "1000",
	}
}

func TestPaymentsAreOffWhenNothingIsSet(t *testing.T) {
	c, errs := LoadConfig(env(map[string]string{EnvAPIURL: "https://x", EnvPackCredits: "1,2"}))
	if c != nil || errs != nil {
		t.Fatalf("no secrets means off, got %+v %v", c, errs)
	}
}

func TestLoadAppliesDefaultsAndNormalises(t *testing.T) {
	c, errs := LoadConfig(env(goodEnv()))
	if errs != nil || c == nil {
		t.Fatal(errs)
	}
	if c.APIURL != "https://tapi.bale.ai" || c.TTL != DefaultTTL || c.TomanPerCredit != 1000 {
		t.Fatalf("%+v", c)
	}
	if strings.Join(c.GiftCards, ",") != "GC-AAA,GC-BBB" {
		t.Fatalf("codes are upper-cased and de-duplicated: %v", c.GiftCards)
	}
	if len(c.PackCredits) != 4 || c.PackCredits[0] != 500 {
		t.Fatalf("default packs: %v", c.PackCredits)
	}
}

func TestAPaymentTokenAloneIsNotEnoughAndEveryProblemIsReported(t *testing.T) {
	// The operator set only the payment token, as one might expect to be enough.
	_, errs := LoadConfig(env(map[string]string{EnvPayToken: "WALLET-x"}))
	if len(errs) != 1 {
		t.Fatalf("%v", errs)
	}
	for _, want := range []string{EnvBotToken, EnvDecillionKey, EnvGiftCards, EnvTomanPerCr} {
		if !strings.Contains(errs[0].Error(), want) {
			t.Errorf("missing %s in: %v", want, errs[0])
		}
	}
	if strings.Contains(errs[0].Error(), "WALLET-x") {
		t.Error("a secret must not appear in an error")
	}
}

func TestBadValuesAreRefused(t *testing.T) {
	for name, set := range map[string]map[string]string{
		"no price on purpose":  {EnvTomanPerCr: ""},
		"a price of zero":      {EnvTomanPerCr: "0"},
		"a price that is text": {EnvTomanPerCr: "cheap"},
		"a huge price":         {EnvTomanPerCr: "999999999999"},
		"a bad pack":           {EnvPackCredits: "500,lots"},
		"a negative pack":      {EnvPackCredits: "-5"},
		"a huge pack":          {EnvPackCredits: "99999999999"},
		"only commas":          {EnvPackCredits: ",,"},
		"a bad API URL":        {EnvAPIURL: "ftp://bale"},
	} {
		m := goodEnv()
		for k, v := range set {
			m[k] = v
		}
		if c, errs := LoadConfig(env(m)); errs == nil || c != nil {
			t.Errorf("%s was accepted: %+v", name, c)
		}
	}
}
