// Command buddy-gateway is the unified messenger API of a Buddy container.
//
//	buddy-gateway              run the gateway
//	buddy-gateway healthcheck  exit 0 when a running gateway answers
//	buddy-gateway platforms    print the bridges the container can run, as JSON
//	buddy-gateway dbsetup NAME…   make a role and a schema in the database for each service; print how to connect, as JSON
//	buddy-gateway kv get|set|random NAME   a secret kept in the database (set reads the value from stdin)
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
	"strings"
	"syscall"
	"time"

	"github.com/keyhmoham/buddy/gateway/internal/api"
	"github.com/keyhmoham/buddy/gateway/internal/balepay"
	"github.com/keyhmoham/buddy/gateway/internal/config"
	"github.com/keyhmoham/buddy/gateway/internal/dbsetup"
	"github.com/keyhmoham/buddy/gateway/internal/hub"
	"github.com/keyhmoham/buddy/gateway/internal/identity"
	"github.com/keyhmoham/buddy/gateway/internal/matrix"
	"github.com/keyhmoham/buddy/gateway/internal/platform"
	"github.com/keyhmoham/buddy/gateway/internal/plugins"
	"github.com/keyhmoham/buddy/gateway/internal/store"
	gatewayplugins "github.com/keyhmoham/buddy/gateway/plugins"
)

func main() {
	// Deployments from before the rename (Aseman → Buddy) still set ASEMAN_* variables.
	if old := config.ImportLegacyEnv(); len(old) > 0 {
		fmt.Fprintf(os.Stderr, "buddy-gateway: using the old ASEMAN_* names of %s; rename them to BUDDY_*\n", strings.Join(old, ", "))
	}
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
		case "dbsetup":
			os.Exit(dbSetupCmd(os.Args[2:]))
		case "kv":
			os.Exit(kvCmd(os.Args[2:]))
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
	addr := os.Getenv("BUDDY_GATEWAY_ADDR")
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
	st, err := store.Open(context.Background(), cfg.DatabaseURL, filepath.Join(cfg.DataDir, "state.json"))
	if err != nil {
		return fmt.Errorf("state: %w", err)
	}
	defer st.Close()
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

	// Selling credits through a Bale bot is off unless the operator set its secrets.
	// (Assign only a real service: a nil *Service in the interface would read as "on".)
	payDone := make(chan struct{})
	if cfg.BalePay != nil {
		pay := balepay.New(cfg.BalePay, balepay.Deps{Store: st, DecillionURL: cfg.DecillionURL, Log: log})
		srv.BalePay = pay
		go func() { defer close(payDone); pay.Run(ctx) }()
	} else {
		close(payDone)
	}

	httpSrv := &http.Server{
		Addr: cfg.Addr, Handler: srv.Handler(),
		ReadHeaderTimeout: 10 * time.Second, IdleTimeout: 2 * time.Minute,
		// No write timeout: /events streams for as long as the client stays.
	}
	errc := make(chan error, 1)
	go func() { errc <- httpSrv.ListenAndServe() }()
	log.Info("the gateway is up", "addr", cfg.Addr, "bridges", live.Enabled(), "node", cfg.DecillionURL, "bale_payments", cfg.BalePay != nil)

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
		<-payDone
		return err
	}
	return nil
}

// dbSetupCmd makes the roles and schemas and prints, for the entrypoint, how each
// service connects. The administrator's URL comes from the environment.
func dbSetupCmd(names []string) int {
	c, err := dbsetup.FromEnv(os.Getenv)
	if err != nil {
		fmt.Fprintln(os.Stderr, "[buddy] ERROR:", err)
		return 1
	}
	logf := func(f string, a ...any) { fmt.Fprintf(os.Stderr, "[buddy] "+f+"\n", a...) }
	res, err := dbsetup.Setup(context.Background(), c, names, logf)
	if err != nil {
		fmt.Fprintln(os.Stderr, "[buddy] ERROR:", err)
		return 1
	}
	enc := json.NewEncoder(os.Stdout)
	enc.SetIndent("", "  ")
	if err := enc.Encode(res); err != nil {
		fmt.Fprintln(os.Stderr, err)
		return 1
	}
	return 0
}

// kvCmd reads and writes the secrets kept in the database. Exit status 3 means
// "get" found nothing.
func kvCmd(args []string) int {
	if len(args) != 2 {
		fmt.Fprintln(os.Stderr, "usage: buddy-gateway kv get|set|random NAME")
		return 2
	}
	c, err := dbsetup.FromEnv(os.Getenv)
	if err != nil {
		fmt.Fprintln(os.Stderr, "[buddy] ERROR:", err)
		return 1
	}
	ctx := context.Background()
	db, err := c.Dial(ctx)
	if err != nil {
		fmt.Fprintln(os.Stderr, "[buddy] ERROR:", err)
		return 1
	}
	defer db.Close(ctx)
	name := args[1]
	var out string
	switch args[0] {
	case "get":
		v, ok, err := dbsetup.KVGet(ctx, db, name)
		if err != nil {
			fmt.Fprintln(os.Stderr, "[buddy] ERROR:", err)
			return 1
		}
		if !ok {
			return 3
		}
		out = v
	case "set":
		in, err := io.ReadAll(io.LimitReader(os.Stdin, 1<<20))
		if err != nil {
			fmt.Fprintln(os.Stderr, err)
			return 1
		}
		if out, err = dbsetup.KVSet(ctx, db, name, strings.TrimRight(string(in), "\n")); err != nil {
			fmt.Fprintln(os.Stderr, "[buddy] ERROR:", err)
			return 1
		}
	case "random":
		if out, err = dbsetup.KVRandom(ctx, db, name); err != nil {
			fmt.Fprintln(os.Stderr, "[buddy] ERROR:", err)
			return 1
		}
	default:
		fmt.Fprintln(os.Stderr, "usage: buddy-gateway kv get|set|random NAME")
		return 2
	}
	fmt.Println(out)
	return 0
}
