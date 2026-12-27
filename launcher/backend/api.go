package main

import (
	"crypto/x509"
	"database/sql"
	"encoding/base64"
	"encoding/json"
	"encoding/pem"
	"errors"
	"log/slog"
	"net"
	"net/http"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"time"
)

type apiError struct {
	status    int
	code, msg string
}

func (e *apiError) Error() string { return e.code + ": " + e.msg }

func bad(msg string) error { return &apiError{400, "bad_request", msg} }

type API struct {
	st         *Store
	lim        *limiter
	trustProxy bool
	known      known
}

const (
	cellBlocks = 64
	tileBytes  = 16 * 16 * 3
	pageTiles  = 1000
)

var idRe = regexp.MustCompile(`^[a-z0-9_-]{1,40}$`)

type handler func(w http.ResponseWriter, r *http.Request) (any, error)

func (a *API) routes() http.Handler {
	m := http.NewServeMux()
	h := func(pat string, limit int64, f handler) { m.HandleFunc(pat, a.wrap(limit, f)) }
	const small, big = 16 << 10, 1 << 20
	h("GET /v1/health", 0, func(http.ResponseWriter, *http.Request) (any, error) {
		var one int
		return map[string]string{"status": "ok"}, a.st.r.QueryRow(`SELECT 1`).Scan(&one)
	})
	h("GET /v1/news", 0, a.news)
	h("GET /v1/servers", 0, a.servers)
	h("GET /v1/releases/{product}/{platform}", 0, a.release)
	h("GET /v1/universe", 0, a.getUniverse)
	h("GET /v1/links", 0, a.getLinks)
	h("GET /v1/community", 0, a.community)
	m.HandleFunc("GET /v1/files/{sha}", a.file)
	m.HandleFunc("GET /v1/orbits/{sha}", a.orbitImage)
	m.HandleFunc("GET /orbit/{file}", func(w http.ResponseWriter, r *http.Request) { // where the launcher keeps the same pictures
		r.SetPathValue("sha", strings.TrimSuffix(r.PathValue("file"), ".png"))
		a.orbitImage(w, r)
	})
	m.HandleFunc("GET /{$}", a.page)
	for _, p := range []string{"/page/", "/fonts/", "/space/", "/ships/", "/worlds/", "/style.css", "/icon.png"} {
		m.HandleFunc("GET "+p, siteFile)
	}
	m.HandleFunc("GET /favicon.ico", func(w http.ResponseWriter, r *http.Request) { http.Redirect(w, r, "/icon.png", http.StatusFound) })
	m.HandleFunc("GET /download/{platform}", a.download)

	h("POST /v1/auth/register", small, a.register)
	h("POST /v1/auth/login", small, a.login)
	h("POST /v1/auth/recover", small, a.recover)
	h("POST /v1/auth/refresh", small, a.refresh)

	user := func(pat string, f func(*http.Request, *principal) (any, error)) {
		h(pat, small, func(_ http.ResponseWriter, r *http.Request) (any, error) {
			p, err := a.st.authAccess(bearer(r))
			if err != nil {
				return nil, err
			}
			return f(r, p)
		})
	}
	user("POST /v1/auth/logout", a.logout)
	user("POST /v1/auth/logout-all", a.logoutAll)
	user("POST /v1/play", a.play)
	user("GET /v1/me", a.me)
	user("GET /v1/me/map", a.myWorlds)
	user("GET /v1/me/map/{world}", a.myMap)

	srvLimit := func(pat string, limit int64, f func(*http.Request, string) (any, error)) {
		h(pat, limit, func(_ http.ResponseWriter, r *http.Request) (any, error) {
			id, err := a.st.authServer(bearer(r))
			if err != nil {
				return nil, err
			}
			return f(r, id)
		})
	}
	srv := func(pat string, f func(*http.Request, string) (any, error)) { srvLimit(pat, big, f) }
	srv("POST /v1/server/redeem", a.redeem)
	srv("POST /v1/server/heartbeat", a.heartbeat)
	srv("PUT /v1/server/cert", a.putCert)
	srv("PUT /v1/server/universe", a.putUniverse)
	srv("PUT /v1/server/worlds/{world}", a.putWorld)
	srvLimit("PUT /v1/server/worlds/{world}/orbit", maxOrbitImage, a.putPicture("orbit"))
	srvLimit("PUT /v1/server/worlds/{world}/glow", maxOrbitImage, a.putPicture("glow"))
	srv("POST /v1/server/worlds/{world}/tiles", a.putTiles)
	srv("POST /v1/server/players/{player}/discoveries", a.discover)
	srv("PUT /v1/server/players/{player}/summary", a.summary)
	srv("PUT /v1/server/land", a.keepHolders)
	srv("PUT /v1/server/land/{holder}", a.putLand)
	return m
}

func bearer(r *http.Request) string {
	t, ok := strings.CutPrefix(r.Header.Get("Authorization"), "Bearer ")
	if !ok {
		return ""
	}
	return t
}

func (a *API) wrap(limit int64, f handler) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		r.Body = http.MaxBytesReader(w, r.Body, limit)
		out, err := f(w, r)
		status := 200
		if err != nil {
			var ae *apiError
			if !errors.As(err, &ae) {
				slog.Error("request failed", "path", r.URL.Path, "err", err)
				ae = &apiError{500, "server_error", "Something broke on Globe's side. Try again in a minute."}
			}
			status = ae.status
			out = map[string]any{"error": map[string]string{"code": ae.code, "message": ae.msg}}
		}
		w.Header().Set("Content-Type", "application/json")
		w.Header().Set("Cache-Control", "no-store")
		w.WriteHeader(status)
		json.NewEncoder(w).Encode(out)
		slog.Debug("request", "method", r.Method, "path", r.URL.Path, "status", status, "ms", time.Since(start).Milliseconds())
	}
}

func read(r *http.Request, v any) error {
	if err := json.NewDecoder(r.Body).Decode(v); err != nil {
		var tooBig *http.MaxBytesError
		if errors.As(err, &tooBig) {
			return &apiError{413, "too_big", "That request is too large."}
		}
		return bad("The request isn't valid JSON for this call.")
	}
	return nil
}

func (a *API) ip(r *http.Request) string {
	if a.trustProxy {
		// The last entry is the one our own proxy added; earlier ones can be made up by the caller.
		if f := strings.Split(r.Header.Get("X-Forwarded-For"), ","); strings.TrimSpace(f[len(f)-1]) != "" {
			return strings.TrimSpace(f[len(f)-1])
		}
	}
	host, _, _ := net.SplitHostPort(r.RemoteAddr)
	return host
}

type creds struct {
	Username     string `json:"username"`
	Password     string `json:"password"`
	RecoveryCode string `json:"recovery_code"`
	NewPassword  string `json:"new_password"`
	RefreshToken string `json:"refresh_token"`
}

func (a *API) guarded(r *http.Request, action, user string, f func() (*tokens, error)) (any, error) {
	acct, ip := action+":u:"+strings.ToLower(user), a.ip(r)
	if err := a.lim.take(action+":ip:"+ip, 40, 10*time.Minute); err != nil {
		return nil, err
	}
	if action != "register" {
		if err := a.lim.take(acct, 6, 5*time.Minute); err != nil {
			return nil, err
		}
	}
	k, err := f()
	var ae *apiError
	outcome := "ok"
	if errors.As(err, &ae) {
		outcome = ae.code
	} else if err != nil {
		outcome = "error"
	}
	logged := user
	if !usernameRe.MatchString(user) {
		logged = "(invalid)" // people sometimes type a password into the name box
	}
	slog.Info("auth", "action", action, "user", logged, "ip", ip, "outcome", outcome)
	if err != nil {
		return nil, err
	}
	a.lim.reset(acct)
	return k, nil
}

func (a *API) register(_ http.ResponseWriter, r *http.Request) (any, error) {
	var c creds
	if err := read(r, &c); err != nil {
		return nil, err
	}
	return a.guarded(r, "register", c.Username, func() (*tokens, error) { return a.st.register(c.Username, c.Password) })
}

func (a *API) login(_ http.ResponseWriter, r *http.Request) (any, error) {
	var c creds
	if err := read(r, &c); err != nil {
		return nil, err
	}
	if !usernameRe.MatchString(c.Username) || len(c.Password) > 256 {
		return nil, errBadLogin
	}
	return a.guarded(r, "login", c.Username, func() (*tokens, error) { return a.st.login(c.Username, c.Password) })
}

func (a *API) recover(_ http.ResponseWriter, r *http.Request) (any, error) {
	var c creds
	if err := read(r, &c); err != nil {
		return nil, err
	}
	return a.guarded(r, "recover", c.Username, func() (*tokens, error) {
		return a.st.recover(c.Username, c.RecoveryCode, c.NewPassword)
	})
}

func (a *API) refresh(_ http.ResponseWriter, r *http.Request) (any, error) {
	var c creds
	if err := read(r, &c); err != nil {
		return nil, err
	}
	return a.st.refresh(c.RefreshToken)
}

var okay = map[string]bool{"ok": true}

func (a *API) logout(_ *http.Request, p *principal) (any, error) {
	_, err := a.st.w.Exec(`DELETE FROM sessions WHERE id=?`, p.sessionID)
	return okay, err
}

func (a *API) logoutAll(_ *http.Request, p *principal) (any, error) {
	_, err := a.st.w.Exec(`DELETE FROM sessions WHERE player_id=?`, p.playerID)
	slog.Info("auth", "action", "logout-all", "user", p.username)
	return okay, err
}

func (a *API) play(r *http.Request, p *principal) (any, error) {
	var in struct {
		ServerID string `json:"server_id"`
	}
	if err := read(r, &in); err != nil {
		return nil, err
	}
	var id, addr, cert string
	err := a.st.r.QueryRow(`SELECT id,address,cert FROM servers WHERE id=? OR (?='' AND is_default=1)`, in.ServerID, in.ServerID).Scan(&id, &addr, &cert)
	if errors.Is(err, sql.ErrNoRows) {
		return nil, &apiError{404, "no_server", "That server doesn't exist."}
	} else if err != nil {
		return nil, err
	}
	tok := newToken("gp_")
	err = a.st.tx(func(t *sql.Tx) error {
		if _, err := t.Exec(`DELETE FROM play_tokens WHERE expires<?`, now()); err != nil {
			return err
		}
		_, err := t.Exec(`INSERT INTO play_tokens (hash,session_id,player_id,server_id,expires) VALUES (?,?,?,?,?)`,
			hashToken(tok), p.sessionID, p.playerID, id, now()+playTTL)
		return err
	})
	return map[string]any{"play_token": tok, "server_id": id, "address": addr, "cert": cert, "player_id": p.playerID, "username": p.username}, err
}

func (a *API) me(_ *http.Request, p *principal) (any, error) {
	var o struct {
		ID        string           `json:"id"`
		Username  string           `json:"username"`
		Role      string           `json:"role"`
		CreatedAt int64            `json:"created_at"`
		Playtime  int64            `json:"playtime_s"`
		World     *string          `json:"world"`
		WorldName *string          `json:"world_name"`
		Globe     *string          `json:"globe"` // the last planet or moon, even when the player is on a station now
		Ship      *json.RawMessage `json:"ship"`  // the ship they left the game in, or null
		Credits   *int64           `json:"credits"`
		Nation    *string          `json:"nation"`
		LastSeen  *int64           `json:"last_seen"`
		Cells     int64            `json:"cells"`
		Places    int64            `json:"places"`
		Homes     map[string]*spot `json:"homes"` // bed, plot and nation: where they are, or null
	}
	var ship sql.NullString
	err := a.st.r.QueryRow(`SELECT id,username,role,created_at,playtime_s,world,(SELECT name FROM worlds WHERE id=p.world),
		coalesce(globe,(SELECT d.world FROM discoveries d JOIN worlds w ON w.id=d.world AND w.wraps_x=1 WHERE d.player_id=p.id ORDER BY d.rev DESC LIMIT 1)),ship,credits,nation,last_seen,
		(SELECT count(*) FROM discoveries WHERE player_id=p.id),(SELECT count(*) FROM places WHERE player_id=p.id)
		FROM players p WHERE id=?`, p.playerID).
		Scan(&o.ID, &o.Username, &o.Role, &o.CreatedAt, &o.Playtime, &o.World, &o.WorldName, &o.Globe, &ship, &o.Credits, &o.Nation, &o.LastSeen, &o.Cells, &o.Places)
	if ship.Valid {
		raw := json.RawMessage(ship.String)
		o.Ship = &raw
	}
	if err == nil {
		o.Homes, err = a.st.homes(p.playerID)
	}
	return o, err
}

// myWorlds lists only worlds this player has set foot on.
func (a *API) myWorlds(_ *http.Request, p *principal) (any, error) {
	type world struct {
		ID     string `json:"id"`
		Name   string `json:"name"`
		Width  int    `json:"width"`
		Depth  int    `json:"depth"`
		WrapsX bool   `json:"wraps_x"`
		Cells  int    `json:"cells"`
	}
	rows, err := a.st.r.Query(`SELECT w.id,w.name,w.width,w.depth,w.wraps_x,c.n FROM worlds w JOIN
		(SELECT world,count(*) n FROM discoveries WHERE player_id=? GROUP BY world) c ON c.world=w.id ORDER BY w.ord,w.id`, p.playerID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []world{}
	for rows.Next() {
		var w world
		if err := rows.Scan(&w.ID, &w.Name, &w.Width, &w.Depth, &w.WrapsX, &w.Cells); err != nil {
			return nil, err
		}
		out = append(out, w)
	}
	return map[string]any{"worlds": out, "cell_blocks": cellBlocks}, rows.Err()
}

type tile struct {
	X   int    `json:"x"`
	Z   int    `json:"z"`
	RGB []byte `json:"rgb"`
}
type place struct {
	ID   string `json:"id"`
	Name string `json:"name"`
	Kind string `json:"kind"`
	X    int    `json:"x"`
	Z    int    `json:"z"`
}

func (a *API) myMap(r *http.Request, p *principal) (any, error) {
	since, _ := strconv.ParseInt(r.URL.Query().Get("since"), 10, 64)
	world := r.PathValue("world")
	rows, err := a.st.r.Query(`SELECT d.x,d.z,t.rgb,max(d.rev,t.rev) r FROM discoveries d
		JOIN tiles t ON t.world=d.world AND t.x=d.x AND t.z=d.z
		WHERE d.player_id=? AND d.world=? AND (d.rev>? OR t.rev>?) ORDER BY r LIMIT ?`, p.playerID, world, since, since, pageTiles)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	tiles := []tile{}
	for rows.Next() {
		var t tile
		if err := rows.Scan(&t.X, &t.Z, &t.RGB, &since); err != nil {
			return nil, err
		}
		tiles = append(tiles, t)
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}
	pr, err := a.st.r.Query(`SELECT id,name,kind,x,z FROM places WHERE player_id=? AND world=? ORDER BY found_at LIMIT 2000`, p.playerID, world)
	if err != nil {
		return nil, err
	}
	defer pr.Close()
	places := []place{}
	for pr.Next() {
		var q place
		if err := pr.Scan(&q.ID, &q.Name, &q.Kind, &q.X, &q.Z); err != nil {
			return nil, err
		}
		places = append(places, q)
	}
	var you any
	var x, z sql.NullInt64
	if err := a.st.r.QueryRow(`SELECT x,z FROM players WHERE id=? AND world=?`, p.playerID, world).Scan(&x, &z); err == nil && x.Valid && z.Valid {
		you = map[string]int64{"x": x.Int64, "z": z.Int64}
	} else if err != nil && !errors.Is(err, sql.ErrNoRows) {
		return nil, err
	}
	out := map[string]any{"tiles": tiles, "cursor": since, "more": len(tiles) == pageTiles, "places": places, "you": you}
	if len(tiles) < pageTiles { // the last page carries the land, unless the launcher has it already
		land, stamp, err := a.st.landFor(p.playerID, world)
		if err != nil {
			return nil, err
		}
		if out["stamp"] = stamp; stamp != r.URL.Query().Get("stamp") {
			out["land"] = land
		}
	}
	return out, pr.Err()
}

func (a *API) servers(http.ResponseWriter, *http.Request) (any, error) {
	type server struct {
		ID         string `json:"id"`
		Name       string `json:"name"`
		Default    bool   `json:"default"`
		Online     bool   `json:"online"`
		Players    int    `json:"players"`
		MaxPlayers int    `json:"max_players"`
	}
	rows, err := a.st.r.Query(`SELECT id,name,is_default,last_heartbeat>?,players,max_players FROM servers ORDER BY is_default DESC,id`, now()-45)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []server{}
	for rows.Next() {
		var s server
		if err := rows.Scan(&s.ID, &s.Name, &s.Default, &s.Online, &s.Players, &s.MaxPlayers); err != nil {
			return nil, err
		}
		if !s.Online {
			s.Players = 0
		}
		out = append(out, s)
	}
	return map[string]any{"servers": out}, rows.Err()
}

var newsName = regexp.MustCompile(`^(\d{4}-\d{2}-\d{2})-[A-Za-z0-9_-]+\.md$`)

// news reads data/news/2026-12-25-some-name.md. The first "# " line is the title.
func (a *API) news(http.ResponseWriter, *http.Request) (any, error) {
	type post struct {
		ID    string `json:"id"`
		Date  string `json:"date"`
		Title string `json:"title"`
		Body  string `json:"body"`
	}
	out := []post{}
	ents, err := os.ReadDir(filepath.Join(a.st.dir, "news"))
	if err != nil && !errors.Is(err, os.ErrNotExist) {
		return nil, err
	}
	sort.Slice(ents, func(i, j int) bool { return ents[i].Name() > ents[j].Name() })
	for _, e := range ents {
		m := newsName.FindStringSubmatch(e.Name())
		if m == nil || !e.Type().IsRegular() {
			continue
		}
		b, err := os.ReadFile(filepath.Join(a.st.dir, "news", e.Name()))
		if err != nil {
			return nil, err
		}
		text := strings.TrimSpace(strings.TrimPrefix(strings.ReplaceAll(string(b), "\r\n", "\n"), "\ufeff"))
		title := strings.TrimSuffix(e.Name(), ".md")
		if first, rest, _ := strings.Cut(text, "\n"); strings.HasPrefix(first, "# ") {
			title, text = strings.TrimSpace(first[2:]), strings.TrimSpace(rest)
		}
		if out = append(out, post{strings.TrimSuffix(e.Name(), ".md"), m[1], title, text}); len(out) == 30 {
			break
		}
	}
	return map[string]any{"posts": out}, nil
}

func (a *API) release(_ http.ResponseWriter, r *http.Request) (any, error) {
	pr, pl := r.PathValue("product"), r.PathValue("platform")
	none := &apiError{404, "no_release", "Nothing has been released for this system yet."}
	if !productRe.MatchString(pr) || !platRe.MatchString(pl) {
		return nil, none
	}
	b, err := os.ReadFile(filepath.Join(a.st.dir, "releases", pr+"-"+pl+".json"))
	if errors.Is(err, os.ErrNotExist) {
		return nil, none
	}
	return json.RawMessage(b), err
}

func (a *API) file(w http.ResponseWriter, r *http.Request) {
	sha := r.PathValue("sha")
	if !shaRe.MatchString(sha) {
		http.NotFound(w, r)
		return
	}
	f, err := os.Open(filepath.Join(a.st.dir, "releases", "files", sha))
	if err != nil {
		http.NotFound(w, r)
		return
	}
	defer f.Close()
	http.NewResponseController(w).SetWriteDeadline(time.Now().Add(2 * time.Hour))
	w.Header().Set("Content-Type", "application/octet-stream")
	w.Header().Set("ETag", `"`+sha+`"`)
	w.Header().Set("Cache-Control", "public, max-age=31536000, immutable")
	http.ServeContent(w, r, "", time.Time{}, f)
}

// ---- game server calls ----

func (a *API) redeem(r *http.Request, server string) (any, error) {
	var in struct {
		Token string `json:"token"`
	}
	if err := read(r, &in); err != nil {
		return nil, err
	}
	p, err := a.st.redeem(server, in.Token)
	if err != nil {
		slog.Info("join refused", "server", server, "why", err.Error())
		return nil, err
	}
	slog.Info("join", "server", server, "player", p.playerID, "user", p.username)
	return map[string]string{"player_id": p.playerID, "username": p.username, "role": p.role}, nil
}

// putCert keeps the certificate of the game server's encrypted connections. Players get it with every play token.
func (a *API) putCert(r *http.Request, server string) (any, error) {
	var in struct {
		PEM string `json:"pem"`
	}
	if err := read(r, &in); err != nil {
		return nil, err
	}
	b, _ := pem.Decode([]byte(in.PEM))
	if b == nil || b.Type != "CERTIFICATE" || len(in.PEM) > 8<<10 {
		return nil, bad("Send one certificate as PEM text.")
	}
	if _, err := x509.ParseCertificate(b.Bytes); err != nil {
		return nil, bad("That certificate can't be read.")
	}
	_, err := a.st.w.Exec(`UPDATE servers SET cert=? WHERE id=?`, string(pem.EncodeToMemory(&pem.Block{Type: b.Type, Bytes: b.Bytes})), server)
	return okay, err
}

func (a *API) heartbeat(r *http.Request, server string) (any, error) {
	var in struct {
		Players    int      `json:"players"`
		MaxPlayers int      `json:"max_players"`
		Time       *float64 `json:"time"` // the seconds that turn the worlds
	}
	if err := read(r, &in); err != nil {
		return nil, err
	}
	if in.Players < 0 || in.MaxPlayers < 0 || (in.Time != nil && *in.Time < 0) {
		return nil, bad("Player counts and time can't be negative.")
	}
	_, err := a.st.w.Exec(`UPDATE servers SET players=?,max_players=?,last_heartbeat=?,game_time_ms=iif(? IS NULL,game_time_ms,?),game_time=coalesce(?,game_time) WHERE id=?`,
		in.Players, in.MaxPlayers, now(), in.Time, time.Now().UnixMilli(), in.Time, server)
	return okay, err
}

func (a *API) putWorld(r *http.Request, _ string) (any, error) {
	var in struct {
		Name   string `json:"name"`
		Width  int    `json:"width"`
		Depth  int    `json:"depth"`
		WrapsX bool   `json:"wraps_x"`
		Order  int    `json:"order"`
	}
	if err := read(r, &in); err != nil {
		return nil, err
	}
	id := r.PathValue("world")
	if !idRe.MatchString(id) || in.Name == "" || len(in.Name) > 60 || in.Width < 64 || in.Depth < 64 || in.Width > 1<<20 || in.Depth > 1<<20 {
		return nil, bad("A world needs a lowercase id, a name, and a width and depth from 64 to 1048576.")
	}
	_, err := a.st.w.Exec(`INSERT INTO worlds (id,name,width,depth,wraps_x,ord) VALUES (?,?,?,?,?,?) ON CONFLICT(id) DO UPDATE
		SET name=excluded.name,width=excluded.width,depth=excluded.depth,wraps_x=excluded.wraps_x,ord=excluded.ord`,
		id, in.Name, in.Width, in.Depth, in.WrapsX, in.Order)
	return okay, err
}

func worldCells(t *sql.Tx, id string) (cx, cz int, err error) {
	err = t.QueryRow(`SELECT (width+63)/64,(depth+63)/64 FROM worlds WHERE id=?`, id).Scan(&cx, &cz)
	if errors.Is(err, sql.ErrNoRows) {
		err = &apiError{404, "no_world", "Register the world first."}
	}
	return
}

func (a *API) putTiles(r *http.Request, _ string) (any, error) {
	var in struct {
		Tiles []struct {
			X   int    `json:"x"`
			Z   int    `json:"z"`
			RGB string `json:"rgb"`
		} `json:"tiles"`
	}
	if err := read(r, &in); err != nil {
		return nil, err
	}
	if len(in.Tiles) == 0 || len(in.Tiles) > 256 {
		return nil, bad("Send 1 to 256 tiles.")
	}
	world := r.PathValue("world")
	return okay, a.st.tx(func(t *sql.Tx) error {
		cx, cz, err := worldCells(t, world)
		if err != nil {
			return err
		}
		rev, err := reserveRevs(t, len(in.Tiles))
		if err != nil {
			return err
		}
		for i, q := range in.Tiles {
			b, err := base64.StdEncoding.DecodeString(q.RGB)
			if err != nil || len(b) != tileBytes {
				return bad("Each tile needs 768 bytes of base64 colour.")
			}
			if q.X < 0 || q.X >= cx || q.Z < 0 || q.Z >= cz {
				return bad("A tile is outside its world.")
			}
			if _, err := t.Exec(`INSERT INTO tiles (world,x,z,rgb,rev) VALUES (?,?,?,?,?) ON CONFLICT DO UPDATE
				SET rgb=excluded.rgb,rev=excluded.rev WHERE rgb<>excluded.rgb`, world, q.X, q.Z, b, rev+int64(i)); err != nil {
				return err
			}
		}
		return nil
	})
}

func needPlayer(t *sql.Tx, id string) error {
	var one int
	err := t.QueryRow(`SELECT 1 FROM players WHERE id=?`, id).Scan(&one)
	if errors.Is(err, sql.ErrNoRows) {
		return &apiError{404, "no_player", "No player has that id."}
	}
	return err
}

func (a *API) discover(r *http.Request, _ string) (any, error) {
	var in struct {
		World  string   `json:"world"`
		Cells  [][2]int `json:"cells"`
		Places []place  `json:"places"`
	}
	if err := read(r, &in); err != nil {
		return nil, err
	}
	if len(in.Cells) > 1024 || len(in.Places) > 256 {
		return nil, bad("Send at most 1024 cells and 256 places.")
	}
	player := r.PathValue("player")
	return okay, a.st.tx(func(t *sql.Tx) error {
		if err := needPlayer(t, player); err != nil {
			return err
		}
		cx, cz, err := worldCells(t, in.World)
		if err != nil {
			return err
		}
		rev, err := reserveRevs(t, len(in.Cells))
		if err != nil {
			return err
		}
		for i, c := range in.Cells {
			if c[0] < 0 || c[0] >= cx || c[1] < 0 || c[1] >= cz {
				return bad("A cell is outside its world.")
			}
			if _, err := t.Exec(`INSERT INTO discoveries (player_id,world,x,z,rev) VALUES (?,?,?,?,?) ON CONFLICT DO NOTHING`,
				player, in.World, c[0], c[1], rev+int64(i)); err != nil {
				return err
			}
		}
		for _, p := range in.Places {
			if p.ID == "" || len(p.ID) > 60 || p.Name == "" || len(p.Name) > 80 || len(p.Kind) > 40 {
				return bad("A place needs an id and a name.")
			}
			if _, err := t.Exec(`INSERT INTO places (player_id,world,id,name,kind,x,z,found_at) VALUES (?,?,?,?,?,?,?,?)
				ON CONFLICT DO UPDATE SET name=excluded.name,kind=excluded.kind,x=excluded.x,z=excluded.z`,
				player, in.World, p.ID, p.Name, p.Kind, p.X, p.Z, now()); err != nil {
				return err
			}
		}
		return nil
	})
}

func (a *API) summary(r *http.Request, _ string) (any, error) {
	var in struct {
		World    *string         `json:"world"`
		X        *int64          `json:"x"`
		Z        *int64          `json:"z"`
		Credits  *int64          `json:"credits"`
		Nation   *string         `json:"nation"`
		Playtime *int64          `json:"playtime_s"`
		Ship     json.RawMessage `json:"ship"` // left out: as before; null: not flying
		NationID *string         `json:"nation_id"`
		Bed      json.RawMessage `json:"bed"` // left out: as before; null: none
	}
	if err := read(r, &in); err != nil {
		return nil, err
	}
	if (in.World != nil && len(*in.World) > 40) || (in.Nation != nil && len(*in.Nation) > 80) || (in.Playtime != nil && *in.Playtime < 0) || (in.NationID != nil && len(*in.NationID) > 64) {
		return nil, bad("A summary field is out of range.")
	}
	ship, err := flight(in.Ship)
	if err != nil {
		return nil, err
	}
	bed, err := sleeps(in.Bed)
	if err != nil {
		return nil, err
	}
	player := r.PathValue("player")
	return okay, a.st.tx(func(t *sql.Tx) error {
		if err := needPlayer(t, player); err != nil {
			return err
		}
		_, err := t.Exec(`UPDATE players SET ship=CASE WHEN ? THEN ? ELSE ship END,bed=CASE WHEN ? THEN ? ELSE bed END,nation_id=coalesce(?,nation_id),world=coalesce(?,world),x=coalesce(?,x),z=coalesce(?,z),credits=coalesce(?,credits),
			globe=coalesce((SELECT id FROM worlds WHERE id=? AND wraps_x=1),globe),nation=coalesce(?,nation),playtime_s=coalesce(?,playtime_s),last_seen=? WHERE id=?`,
			in.Ship != nil, ship, in.Bed != nil, bed, in.NationID, in.World, in.X, in.Z, in.Credits, in.World, in.Nation, in.Playtime, now(), player)
		return err
	})
}
