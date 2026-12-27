// globe-backend: accounts, player data, news, map tiles and signed releases for the Globe launcher.
package main

import (
	"context"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"path/filepath"
	"strings"
	"syscall"
	"time"
)

const usage = `globe-backend [--data folder] <command>

  serve [--addr 127.0.0.1:8787] [--trust-proxy]   run the backend (default)
  check                                           update and check the accounts, without running the backend
  release --platform windows|linux --version 0.1.0 --exe Globe.exe --dir folder [--notes "..."] [--product game|launcher] [--build N]
  release --signed FILE --trust PUBLICKEY --dir folder     the same with a release that was signed elsewhere
  sign --out FILE [the same options as release]            sign a release without putting it out
  renumber --in FILE --out FILE --build N         sign an earlier release again with a higher number
  sign-kit --in FILE --out FILE                   sign the note about a kit
  public-key                                      show the key the launcher must trust
  user list | promote NAME | demote NAME | ban NAME | unban NAME
  server list | address ID HOST:PORT | new-key ID | save-new-key ID

serve --managed is for the server program (server/), which stops the backend by closing its input.

News: put files named like 2026-12-25-welcome.md in the data folder's news folder.
`

func main() {
	if err := run(os.Args[1:]); err != nil {
		fmt.Fprintln(os.Stderr, "Error:", err)
		var p *problem
		if errors.As(err, &p) {
			b, _ := json.Marshal(p)
			fmt.Println("GLOBE-ERROR " + string(b))
			os.Exit(3)
		}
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
	case "check":
		return check(*data)
	case "release", "sign", "renumber", "sign-kit":
		f := flag.NewFlagSet(cmd, flag.ExitOnError)
		o := releaseOpts{}
		in, out := f.String("in", "", ""), f.String("out", "", "")
		signed, trust := f.String("signed", "", ""), f.String("trust", "", "")
		f.StringVar(&o.product, "product", "game", "game or launcher")
		f.StringVar(&o.platform, "platform", "", "windows or linux")
		f.StringVar(&o.version, "version", "", "for example 0.1.0")
		f.StringVar(&o.exe, "exe", "", "program to run, relative to --dir")
		f.StringVar(&o.dir, "dir", "", "exported folder")
		f.StringVar(&o.notes, "notes", "", "what changed")
		f.StringVar(&o.key, "key", key, "signing key file")
		f.IntVar(&o.build, "build", 0, "build number, one higher than the last one if left out")
		f.Parse(rest)
		var m *manifest
		var err error
		switch {
		case cmd != "release" && *out == "":
			return errors.New("--out is required")
		case cmd == "sign":
			m, err = signRelease(o, *out)
		case cmd == "renumber":
			m, err = renumber(*in, *out, o.build, o.key)
		case cmd == "sign-kit":
			return signNote(*in, *out, o.key)
		case *signed != "":
			m, err = publishSigned(*data, *signed, o.dir, *trust)
		default:
			m, err = publishRelease(*data, o)
		}
		if err == nil && cmd != "release" {
			fmt.Printf("Signed %s %s for %s as build %d.\n", m.Product, m.Version, m.Platform, m.Build)
		} else if err == nil {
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
	managed := f.Bool("managed", false, "stop when the input closes")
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
	if *managed {
		go func() { io.Copy(io.Discard, os.Stdin); stop() }()
	}
	drained := make(chan struct{})
	go func() {
		defer close(drained)
		<-ctx.Done()
		c, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()
		srv.Shutdown(c)
	}()
	slog.Info("Globe backend is running", "address", "http://"+*addr, "data", data, "server_key_file", st.keyPath("main"))
	if err := srv.ListenAndServe(); !errors.Is(err, http.ErrServerClosed) {
		return err
	}
	<-drained // requests that were running are finished and saved
	return nil
}

// check opens the accounts as serve would and prints what is in them. Exit code 0 means they are fine.
func check(data string) error {
	out := struct {
		OK      bool           `json:"ok"`
		Code    string         `json:"code"`
		Message string         `json:"message"`
		Format  int            `json:"format"`
		Counts  map[string]int `json:"counts"`
		Key     bool           `json:"key"` // whether the game server's key file belongs to these accounts
	}{Counts: map[string]int{}}
	st, err := openStore(data)
	if err == nil {
		defer st.Close()
		err = func() error {
			for _, t := range []string{"players", "sessions", "servers", "worlds", "discoveries", "places"} {
				var n int
				if err := st.r.QueryRow("SELECT count(*) FROM " + t).Scan(&n); err != nil {
					return err
				}
				out.Counts[t] = n
			}
			var fine string
			if err := st.r.QueryRow(`PRAGMA integrity_check(1)`).Scan(&fine); err != nil || fine != "ok" {
				return fmt.Errorf("%s %v", fine, err)
			}
			var lost int
			if err := st.r.QueryRow(`SELECT count(*) FROM pragma_foreign_key_check`).Scan(&lost); err != nil || lost > 0 {
				return fmt.Errorf("%d rows belong to something that is gone %v", lost, err)
			}
			if k, err := os.ReadFile(st.keyPath("main")); err == nil {
				var n int
				st.r.QueryRow(`SELECT count(*) FROM servers WHERE id='main' AND key_hash=?`, hashToken(strings.TrimSpace(string(k)))).Scan(&n)
				out.Key = n == 1
			}
			return st.r.QueryRow(`PRAGMA user_version`).Scan(&out.Format)
		}()
		if err != nil {
			err = &problem{"damaged", "The accounts are not complete: " + err.Error()}
		}
	}
	var p *problem
	if errors.As(err, &p) {
		out.Code, out.Message = p.Code, p.Message
	} else if err != nil {
		out.Code, out.Message = "no_access", err.Error()
	}
	out.OK = err == nil
	b, _ := json.Marshal(out)
	fmt.Println("GLOBE-CHECK " + string(b))
	if err != nil {
		os.Exit(1)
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
	case len(a) == 3 && a[0] == "address", len(a) == 2 && (a[0] == "new-key" || a[0] == "save-new-key"):
		q, v := `UPDATE servers SET address=? WHERE id=?`, ""
		if a[0] == "address" {
			v = a[2]
		} else {
			k := newToken("gsk_")
			q, v = `UPDATE servers SET key_hash=? WHERE id=?`, hashToken(k)
			if a[0] == "save-new-key" {
				if !idRe.MatchString(a[1]) {
					return fmt.Errorf("no server is called %s", a[1])
				}
				if err := os.WriteFile(st.keyPath(a[1]), []byte(k), 0o600); err != nil {
					return err
				}
			} else {
				defer fmt.Println("New key:", k)
			}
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
	return errors.New("use: server list | address ID HOST:PORT | new-key ID | save-new-key ID")
}
