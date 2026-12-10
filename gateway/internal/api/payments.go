package api

import (
	"context"
	"errors"
	"net/http"

	"github.com/keyhmoham/aseman/gateway/internal/balepay"
)

// BalePayments is the Bale payment service as the API uses it.
type BalePayments interface {
	Info() balepay.Info
	Checkout(ctx context.Context, account, packID string) (*balepay.Checkout, error)
	Status(ctx context.Context, account, id string) (*balepay.View, error)
}

// GET /payments/bale — whether credits can be bought through Bale, and the packs.
// Always answers, so the app can hide the option when it is off.
func (s *Server) balePayInfo(w http.ResponseWriter, r *http.Request) {
	if s.BalePay == nil {
		write(w, http.StatusOK, balepay.Info{Enabled: false, Packs: []balepay.PackView{}})
		return
	}
	write(w, http.StatusOK, s.BalePay.Info())
}

// POST /payments/bale/checkout {"pack_id":"c500"}
//
// The app names a pack; the server owns what it costs and what it credits. The
// answer holds a one-time code and the Bale link to continue in the bot.
func (s *Server) balePayCheckout(w http.ResponseWriter, r *http.Request) {
	if s.BalePay == nil {
		failCode(w, http.StatusServiceUnavailable, "payments_disabled", "paying with Bale is not set up on this server")
		return
	}
	account := accountOf(r)
	if !s.payLimiter.allow(account) {
		failCode(w, http.StatusTooManyRequests, "rate_limited", "too many purchase attempts, wait a minute")
		return
	}
	var in struct {
		PackID string `json:"pack_id"`
	}
	if !decode(w, r, &in) {
		return
	}
	co, err := s.BalePay.Checkout(r.Context(), account, in.PackID)
	switch {
	case errors.Is(err, balepay.ErrUnknownPack):
		failCode(w, http.StatusBadRequest, "unknown_pack", err.Error())
	case errors.Is(err, balepay.ErrNotReady):
		failCode(w, http.StatusServiceUnavailable, "payments_starting", "paying with Bale is starting up, try again in a moment")
	case err != nil:
		fail(w, err, s.Log)
	default:
		write(w, http.StatusCreated, co)
	}
}

// GET /payments/bale/{id} — one of the caller's payments, for the app to poll
// until it reads "credited".
func (s *Server) balePayStatus(w http.ResponseWriter, r *http.Request) {
	if s.BalePay == nil {
		failCode(w, http.StatusServiceUnavailable, "payments_disabled", "paying with Bale is not set up on this server")
		return
	}
	v, err := s.BalePay.Status(r.Context(), accountOf(r), r.PathValue("id"))
	switch {
	case errors.Is(err, balepay.ErrNotFound):
		failCode(w, http.StatusNotFound, "not_found", "no such payment")
	case err != nil:
		fail(w, err, s.Log)
	default:
		write(w, http.StatusOK, v)
	}
}
