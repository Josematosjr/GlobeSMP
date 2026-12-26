// globe-backend: accounts, player data, news, map tiles and signed releases for the Globe launcher.
package main

import (
	"context"
	"errors"
	"flag"
	"fmt"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"path/filepath"
	"syscall"
	"time"
)

const usage = `globe-backend [--data folder] <command>

  serve [--addr 127.0.0.1:8787] [--trust-proxy]   run the backend (default)
  release --platform windows|linux --version 0.1.0 --exe Globe.exe --dir folder [--notes "..."] [--product game|launcher]
  public-key                                      show the key the launcher must trust
  user list | promote NAME | demote NAME | ban NAME | unban NAME
  server list | address ID HOST:PORT | new-key ID

News: put files named like 2026-12-25-welcome.md in the data folder's news folder.
`

func main() {
	if err := run(os.Args[1:]); err != nil {
		fmt.Fprintln(os.Stderr, "Error:", err)
		os.Exit(1)
	}
}

func run(args []string) error {
	top := flag.NewFlagSet("globe-backend", flag.ExitOnError)
	top.Usage = func() { fmt.Fprint(os.Stderr, usage) }
	data := top.String("data", "globe-data", "")
	top.Parse(args)
	cmd, rest := "serve", top.Args()
	if len(rest) > 0 {
		cmd, rest = rest[0], rest[1:]
	}
	key := filepath.Join(*data, "release-signing.key")
	if err := os.MkdirAll(*data, 0o700); err != nil {
		return err
	}
	switch cmd {
	case "serve":
		return serve(*data, rest)
	case "release":
		f := flag.NewFlagSet("release", flag.ExitOnError)
		o := releaseOpts{}
		f.StringVar(&o.product, "product", "game", "game or launcher")
		f.StringVar(&o.platform, "platform", "", "windows or linux")
		f.StringVar(&o.version, "version", "", "for example 0.1.0")
		f.StringVar(&o.exe, "exe", "", "program to run, relative to --dir")
		f.StringVar(&o.dir, "dir", "", "exported folder")
		f.StringVar(&o.notes, "notes", "", "what changed")
		f.StringVar(&o.key, "key", key, "signing key file")
		f.Parse(rest)
		m, err := publishRelease(*data, o)
		if err == nil {
			fmt.Printf("Published %s %s for %s as build %d (%d files).\n", m.Product, m.Version, m.Platform, m.Build, len(m.Files))
		}
		return err
	case "public-key":
		k, err := loadSigningKey(key, true)
		if err == nil {
			fmt.Println(publicKeyText(k))
		}
		return err
	case "user", "server":
		st, err := openStore(*data)
		if err != nil {
			return err
		}
		defer st.Close()
		if cmd == "user" {
			return userCmd(st, rest)
		}
		return serverCmd(st, rest)
	}
	top.Usage()
	return fmt.Errorf("unknown command %q", cmd)
}

func serve(data string, args []string) error {
	f := flag.NewFlagSet("serve", flag.ExitOnError)
	addr := f.String("addr", "127.0.0.1:8787", "address to listen on")
	proxy := f.Bool("trust-proxy", false, "read player addresses from X-Forwarded-For (only behind your own proxy)")
	verbose := f.Bool("verbose", false, "log every request")
	f.Parse(args)
	if *verbose {
		slog.SetLogLoggerLevel(slog.LevelDebug)
	}
	st, err := openStore(data)
	if err != nil {
		return err
	}
	defer st.Close()
	os.MkdirAll(filepath.Join(data, "news"), 0o755)
	srv := &http.Server{Addr: *addr, Handler: (&API{st: st, lim: newLimiter(), trustProxy: *proxy}).routes(),
		ReadHeaderTimeout: 5 * time.Second, ReadTimeout: 30 * time.Second, WriteTimeout: 60 * time.Second, IdleTimeout: 2 * time.Minute}
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	go func() {
		<-ctx.Done()
		c, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()
		srv.Shutdown(c)
	}()
	slog.Info("Globe backend is running", "address", "http://"+*addr, "data", data, "server_key_file", st.keyPath("main"))
	if err := srv.ListenAndServe(); !errors.Is(err, http.ErrServerClosed) {
		return err
	}
	return nil
}

func userCmd(st *Store, a []string) error {
	if len(a) == 1 && a[0] == "list" {
		rows, err := st.r.Query(`SELECT username,role,banned,id FROM players ORDER BY created_at`)
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var n, r, id string
			var b bool
			if err := rows.Scan(&n, &r, &b, &id); err != nil {
				return err
			}
			if b {
				r += ", banned"
			}
			fmt.Printf("%-17s %-15s %s\n", n, r, id)
		}
		return rows.Err()
	}
	set := map[string]string{"promote": "role='admin'", "demote": "role='player'", "ban": "banned=1", "unban": "banned=0"}
	if len(a) != 2 || set[a[0]] == "" {
		return errors.New("use: user list | promote NAME | demote NAME | ban NAME | unban NAME")
	}
	res, err := st.w.Exec(`UPDATE players SET `+set[a[0]]+` WHERE username=?`, a[1])
	if err != nil {
		return err
	}
	if n, _ := res.RowsAffected(); n == 0 {
		return fmt.Errorf("no account is called %s", a[1])
	}
	if a[0] == "ban" {
		if _, err := st.w.Exec(`DELETE FROM sessions WHERE player_id=(SELECT id FROM players WHERE username=?)`, a[1]); err != nil {
			return err
		}
	}
	fmt.Println("Done.")
	return nil
}

func serverCmd(st *Store, a []string) error {
	switch {
	case len(a) == 1 && a[0] == "list":
		rows, err := st.r.Query(`SELECT id,name,address FROM servers`)
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			var i, n, d string
			if err := rows.Scan(&i, &n, &d); err != nil {
				return err
			}
			fmt.Println(i, n, d)
		}
		return rows.Err()
	case len(a) == 3 && a[0] == "address", len(a) == 2 && a[0] == "new-key":
		q, v := `UPDATE servers SET address=? WHERE id=?`, ""
		if a[0] == "address" {
			v = a[2]
		} else {
			k := newToken("gsk_")
			q, v = `UPDATE servers SET key_hash=? WHERE id=?`, hashToken(k)
			defer fmt.Println("New key:", k)
		}
		res, err := st.w.Exec(q, v, a[1])
		if err != nil {
			return err
		}
		if n, _ := res.RowsAffected(); n == 0 {
			return fmt.Errorf("no server is called %s", a[1])
		}
		fmt.Println("Done.")
		return nil
	}
	return errors.New("use: server list | address ID HOST:PORT | new-key ID")
}
