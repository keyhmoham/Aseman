// Command aseman-gateway is the unified messenger API of an Aseman container.
//
//	aseman-gateway              run the gateway
//	aseman-gateway healthcheck  exit 0 when a running gateway answers
//
// It is configured only through the environment (see internal/config).
package main

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"path/filepath"
	"syscall"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/api"
	"github.com/keyhmoham/aseman/gateway/internal/config"
	"github.com/keyhmoham/aseman/gateway/internal/hub"
	"github.com/keyhmoham/aseman/gateway/internal/identity"
	"github.com/keyhmoham/aseman/gateway/internal/matrix"
	"github.com/keyhmoham/aseman/gateway/internal/platform"
	"github.com/keyhmoham/aseman/gateway/internal/store"
)

func main() {
	if len(os.Args) > 1 && os.Args[1] == "healthcheck" {
		os.Exit(healthcheck())
	}
	log := slog.New(slog.NewJSONHandler(os.Stderr, nil))
	if err := run(log); err != nil {
		log.Error("the gateway stopped", "error", err)
		os.Exit(1)
	}
}

func healthcheck() int {
	addr := os.Getenv("ASEMAN_GATEWAY_ADDR")
	if addr == "" {
		addr = "127.0.0.1:8480"
	}
	c := &http.Client{Timeout: 3 * time.Second}
	resp, err := c.Get("http://" + addr + api.Prefix + "/health")
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		return 1
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		fmt.Fprintln(os.Stderr, "unhealthy:", resp.Status)
		return 1
	}
	return 0
}

func run(log *slog.Logger) error {
	cfg, err := config.Load(nil)
	if err != nil {
		return err
	}
	if err := cfg.EnsureSessionSecret(); err != nil {
		return fmt.Errorf("session secret: %w", err)
	}
	st, err := store.Open(filepath.Join(cfg.DataDir, "state.json"))
	if err != nil {
		return fmt.Errorf("state: %w", err)
	}
	entries, err := platform.LoadEntries(cfg.BridgesFile)
	if err != nil {
		return fmt.Errorf("bridges: %w", err)
	}
	live, err := platform.Connect(entries)
	if err != nil {
		return fmt.Errorf("bridges: %w", err)
	}

	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()

	h := hub.New(ctx, matrix.New(cfg.MatrixURL, cfg.ASToken), cfg.ServerName, st, log)
	srv := api.New(&api.Server{
		Sessions: &identity.Sessions{Secret: cfg.SessionSecret, TTL: cfg.SessionTTL},
		Verifier: &identity.Verifier{NodeURL: cfg.DecillionURL},
		Hub:      h, Live: live, Log: log, Allowed: cfg.AllowedAccounts,
	})

	httpSrv := &http.Server{
		Addr: cfg.Addr, Handler: srv.Handler(),
		ReadHeaderTimeout: 10 * time.Second, IdleTimeout: 2 * time.Minute,
		// No write timeout: /events streams for as long as the client stays.
	}
	errc := make(chan error, 1)
	go func() { errc <- httpSrv.ListenAndServe() }()
	log.Info("the gateway is up", "addr", cfg.Addr, "bridges", live.Enabled(), "node", cfg.DecillionURL)

	select {
	case err := <-errc:
		if !errors.Is(err, http.ErrServerClosed) {
			return err
		}
	case <-ctx.Done():
		shutdown, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()
		return httpSrv.Shutdown(shutdown)
	}
	return nil
}
