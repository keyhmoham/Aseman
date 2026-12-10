package store

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"sort"
	"time"

	"github.com/jackc/pgx/v5"
)

// PaymentStatus is where a payment is in its life.
//
//	pending   a checkout was made; the buyer has not opened the bot with its code yet
//	invoiced  the bot sent the buyer an invoice; nothing is paid yet
//	paid      the payment provider confirmed the money; the wallet is not (fully) credited yet
//	credited  every credit is in the buyer's wallet
//	expired   never paid in time (nothing was charged: the bot refuses to take money for it)
type PaymentStatus string

const (
	PaymentPending  PaymentStatus = "pending"
	PaymentInvoiced PaymentStatus = "invoiced"
	PaymentPaid     PaymentStatus = "paid"
	PaymentCredited PaymentStatus = "credited"
	PaymentExpired  PaymentStatus = "expired"
)

// Open reports whether a payment may still have work for the background pass.
func (s PaymentStatus) Open() bool {
	return s == PaymentPending || s == PaymentInvoiced || s == PaymentPaid
}

// SettlementPart is one gift card charge that credits part of a payment.
type SettlementPart struct {
	// Ref is the idempotency reference sent to Decillion: the same ref never credits twice.
	Ref string `json:"ref"`
	// CardID names a configured gift card by a hash of its code, never the code itself.
	CardID string `json:"card_id"`
	Units  int64  `json:"units"`
	// State is "planned" (saved before the charge is attempted), "done" or "failed".
	State string `json:"state"`
}

// Payment is one purchase of credits paid through the Bale bot.
type Payment struct {
	ID string `json:"id"`
	// Account is the Decillion account that gets the credits.
	Account string `json:"account"`
	// Code is the one-time code the buyer presents to the bot to claim this payment.
	Code       string        `json:"code"`
	PackID     string        `json:"pack_id"`
	Credits    int64         `json:"credits"`
	Units      int64         `json:"units"`
	PriceToman int64         `json:"price_toman"`
	PriceRial  int64         `json:"price_rial"`
	Status     PaymentStatus `json:"status"`

	// BaleUserID and BaleChatID are the person who presented the code.
	BaleUserID int64 `json:"bale_user_id,omitempty"`
	BaleChatID int64 `json:"bale_chat_id,omitempty"`
	// BindMessageID is the chat message that presented the code, so a redelivered update does not send a second invoice.
	BindMessageID    int64 `json:"bind_message_id,omitempty"`
	InvoiceMessageID int64 `json:"invoice_message_id,omitempty"`

	// ChargeID and ProviderChargeID identify the confirmed payment on Bale's side.
	ChargeID         string `json:"charge_id,omitempty"`
	ProviderChargeID string `json:"provider_charge_id,omitempty"`

	Settlement []SettlementPart `json:"settlement"`
	LastError  string           `json:"last_error,omitempty"`

	CreatedAt  time.Time `json:"created_at"`
	UpdatedAt  time.Time `json:"updated_at"`
	ExpiresAt  time.Time `json:"expires_at"`
	PaidAt     time.Time `json:"paid_at,omitzero"`
	CreditedAt time.Time `json:"credited_at,omitzero"`
}

// Clone returns a copy that shares nothing with p.
func (p Payment) Clone() Payment {
	p.Settlement = append([]SettlementPart(nil), p.Settlement...)
	return p
}

var paymentMigrations = []string{
	`CREATE TABLE IF NOT EXISTS gateway.bale_payments (
		id         text        PRIMARY KEY,
		account    text        NOT NULL,
		code       text        NOT NULL,
		status     text        NOT NULL,
		data       jsonb       NOT NULL,
		created_at timestamptz NOT NULL,
		updated_at timestamptz NOT NULL
	)`,
	`CREATE UNIQUE INDEX IF NOT EXISTS bale_payments_code ON gateway.bale_payments (code)`,
	`CREATE INDEX IF NOT EXISTS bale_payments_open ON gateway.bale_payments (created_at)
		WHERE status IN ('pending', 'invoiced', 'paid')`,
}

// ErrPaymentCodeTaken means another payment already holds that code.
var ErrPaymentCodeTaken = errors.New("that payment code is already in use")

// SavePayment writes p, making it or replacing what was there. The whole record is
// written each time, so the caller changes a copy it read and saves that.
func (s *Store) SavePayment(ctx context.Context, p Payment) error {
	p = p.Clone()
	if s.pool == nil {
		s.pmu.Lock()
		defer s.pmu.Unlock()
		for _, other := range s.payments {
			if other.Code == p.Code && other.ID != p.ID {
				return ErrPaymentCodeTaken
			}
		}
		if s.payments == nil {
			s.payments = map[string]Payment{}
		}
		s.payments[p.ID] = p
		return nil
	}
	raw, err := json.Marshal(p)
	if err != nil {
		return err
	}
	ctx, cancel := context.WithTimeout(ctx, writeTimeout)
	defer cancel()
	_, err = s.pool.Exec(ctx, `INSERT INTO gateway.bale_payments (id, account, code, status, data, created_at, updated_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7)
		ON CONFLICT (id) DO UPDATE SET status = EXCLUDED.status, data = EXCLUDED.data, updated_at = EXCLUDED.updated_at`,
		p.ID, p.Account, p.Code, string(p.Status), raw, p.CreatedAt, p.UpdatedAt)
	if err != nil {
		if isUniqueViolation(err) {
			return ErrPaymentCodeTaken
		}
		return fmt.Errorf("saving a payment: %w", err)
	}
	return nil
}

// Payment returns the payment with id, and whether there is one.
func (s *Store) Payment(ctx context.Context, id string) (Payment, bool, error) {
	if s.pool == nil {
		s.pmu.Lock()
		defer s.pmu.Unlock()
		p, ok := s.payments[id]
		return p.Clone(), ok, nil
	}
	return s.onePayment(ctx, `SELECT data FROM gateway.bale_payments WHERE id = $1`, id)
}

// PaymentByCode returns the payment a buyer's code belongs to.
func (s *Store) PaymentByCode(ctx context.Context, code string) (Payment, bool, error) {
	if s.pool == nil {
		s.pmu.Lock()
		defer s.pmu.Unlock()
		for _, p := range s.payments {
			if p.Code == code {
				return p.Clone(), true, nil
			}
		}
		return Payment{}, false, nil
	}
	return s.onePayment(ctx, `SELECT data FROM gateway.bale_payments WHERE code = $1`, code)
}

// OpenPayments lists the payments that may still need work (pending, invoiced or
// paid), oldest first.
func (s *Store) OpenPayments(ctx context.Context) ([]Payment, error) {
	if s.pool == nil {
		s.pmu.Lock()
		defer s.pmu.Unlock()
		var out []Payment
		for _, p := range s.payments {
			if p.Status.Open() {
				out = append(out, p.Clone())
			}
		}
		sort.Slice(out, func(i, j int) bool { return out[i].CreatedAt.Before(out[j].CreatedAt) })
		return out, nil
	}
	ctx, cancel := context.WithTimeout(ctx, writeTimeout)
	defer cancel()
	rows, err := s.pool.Query(ctx, `SELECT data FROM gateway.bale_payments
		WHERE status IN ('pending', 'invoiced', 'paid') ORDER BY created_at`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []Payment
	for rows.Next() {
		var raw []byte
		if err := rows.Scan(&raw); err != nil {
			return nil, err
		}
		var p Payment
		if err := json.Unmarshal(raw, &p); err != nil {
			return nil, fmt.Errorf("a stored payment is unreadable: %w", err)
		}
		out = append(out, p)
	}
	return out, rows.Err()
}

func (s *Store) onePayment(ctx context.Context, query string, arg any) (Payment, bool, error) {
	ctx, cancel := context.WithTimeout(ctx, writeTimeout)
	defer cancel()
	var raw []byte
	if err := s.pool.QueryRow(ctx, query, arg).Scan(&raw); err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return Payment{}, false, nil
		}
		return Payment{}, false, err
	}
	var p Payment
	if err := json.Unmarshal(raw, &p); err != nil {
		return Payment{}, false, fmt.Errorf("a stored payment is unreadable: %w", err)
	}
	return p, true, nil
}

// isUniqueViolation reports a PostgreSQL unique_violation (SQLSTATE 23505).
func isUniqueViolation(err error) bool {
	var pg interface{ SQLState() string }
	return errors.As(err, &pg) && pg.SQLState() == "23505"
}
