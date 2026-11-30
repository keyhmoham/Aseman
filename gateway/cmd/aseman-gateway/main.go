// Command aseman-gateway is the unified messenger API of an Aseman container.
//
//	aseman-gateway              run the gateway
//	aseman-gateway healthcheck  exit 0 when a running gateway answers
//	aseman-gateway platforms    print the bridges the container can run, as JSON
//
// It is configured only through the environment (see internal/config).
package main

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"path"
	"path/filepath"
	"syscall"
	"time"

	"github.com/keyhmoham/aseman/gateway/internal/api"
	"github.com/keyhmoham/aseman/gateway/internal/config"
	"github.com/keyhmoham/aseman/gateway/internal/hub"
	"github.com/keyhmoham/aseman/gateway/internal/identity"
	"github.com/keyhmoham/aseman/gateway/internal/matrix"
	"github.com/keyhmoham/aseman/gateway/internal/platform"
	"github.com/keyhmoham/aseman/gateway/internal/plugins"
	"github.com/keyhmoham/aseman/gateway/internal/store"
	gatewayplugins "github.com/keyhmoham/aseman/gateway/plugins"
)

func main() {
	if len(os.Args) > 1 {
		switch os.Args[1] {
		case "healthcheck":
			os.Exit(healthcheck())
		case "platforms":
			if err := printPlatforms(os.Stdout); err != nil {
				fmt.Fprintln(os.Stderr, err)
				os.Exit(1)
			}
			return
		}
	}
	log := slog.New(slog.NewJSONHandler(os.Stderr, nil))
	if err := run(log); err != nil {
		log.Error("the gateway stopped", "error", err)
		os.Exit(1)
	}
}

// printPlatforms writes the platforms a container can run: the one table the
// image build and the container's entrypoint both read, so the pinned versions,
// build commands and ports live only in internal/platform.
func printPlatforms(w io.Writer) error {
	type row struct {
		ID       string   `json:"id"`
		Name     string   `json:"name"`
		Protocol string   `json:"protocol"`
		Support  string   `json:"support"`
		Repo     string   `json:"repo"`
		Ref      string   `json:"ref"`
		Cmd      string   `json:"cmd"`
		Bin      string   `json:"bin"`
		Port     int      `json:"port"`
		Requires []string `json:"requires"`
	}
	rows := []row{}
	for _, a := range platform.All() {
		s := a.Spec()
		if s.Support == platform.Unsupported {
			continue
		}
		bin := "mautrix-" + s.ID
		if s.Build.Cmd != "" {
			bin = path.Base(s.Build.Cmd)
		}
		req := s.Requires
		if req == nil {
			req = []string{}
		}
		rows = append(rows, row{ID: s.ID, Name: s.Name, Protocol: s.Protocol, Support: string(s.Support), Repo: s.Build.Repo,
			Ref: s.Build.Ref, Cmd: s.Build.Cmd, Bin: bin, Port: s.Build.Port, Requires: req})
	}
	enc := json.NewEncoder(w)
	enc.SetIndent("", "  ")
	return enc.Encode(rows)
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
	plug, err := plugins.Load(gatewayplugins.FS)
	if err != nil {
		return fmt.Errorf("the plugins: %w", err)
	}
	srv := api.New(&api.Server{
		Plugins:  plug,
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
		err := httpSrv.Shutdown(shutdown)
		h.Wait() // the sync loops stop with ctx; let any state write finish
		return err
	}
	return nil
}
