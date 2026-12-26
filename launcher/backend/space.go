package main

import (
	"bytes"
	"crypto/sha256"
	"database/sql"
	"encoding/hex"
	"encoding/json"
	"errors"
	"image/png"
	"io"
	"math"
	"net/http"
	"os"
	"path/filepath"
	"regexp"
	"time"
)

// The solar system as the default game server describes it. The launcher draws it behind every page,
// so nothing here says what a player has or hasn't discovered.

type body struct {
	ID         string     `json:"id"`
	Name       string     `json:"name"`
	Kind       string     `json:"kind"`
	Parent     *string    `json:"parent"`
	Radius     float64    `json:"radius"`
	Pos        [3]float64 `json:"pos"`
	DayMinutes float64    `json:"day_minutes"`
	Air        string     `json:"air,omitempty"`
	Tagline    string     `json:"tagline,omitempty"`
}
type universe struct {
	Sun    [3]float64 `json:"sun"`
	Bodies []body     `json:"bodies"`
}

const maxOrbitImage = 6 << 20

var colourRe = regexp.MustCompile(`^#[0-9a-f]{6}$`)

func (u *universe) check() error {
	if len(u.Bodies) == 0 || len(u.Bodies) > 64 {
		return bad("Send 1 to 64 bodies.")
	}
	if math.Hypot(math.Hypot(u.Sun[0], u.Sun[1]), u.Sun[2]) < 1e-6 {
		return bad("The sun needs a direction.")
	}
	kinds := map[string]string{}
	for _, b := range u.Bodies {
		if !idRe.MatchString(b.ID) || kinds[b.ID] != "" || b.Name == "" || len(b.Name) > 60 || len(b.Tagline) > 200 {
			return bad("Every body needs its own lowercase id and a name.")
		}
		if b.Kind != "planet" && b.Kind != "moon" && b.Kind != "station" {
			return bad("A body is a planet, a moon or a station.")
		}
		if b.Radius <= 0 || b.Radius > 1e9 || b.DayMinutes < 0 || (b.Air != "" && !colourRe.MatchString(b.Air)) {
			return bad("A body's radius, day length or air colour is out of range.")
		}
		for _, v := range b.Pos {
			if math.Abs(v) > 1e12 {
				return bad("A body is too far away.")
			}
		}
		kinds[b.ID] = b.Kind
	}
	for _, b := range u.Bodies {
		if b.Kind == "moon" && b.Parent == nil || b.Parent != nil && kinds[*b.Parent] != "planet" {
			return bad("A moon's parent has to be one of the planets.")
		}
	}
	return nil
}

func (a *API) putUniverse(r *http.Request, server string) (any, error) {
	var in universe
	if err := read(r, &in); err != nil {
		return nil, err
	}
	if err := in.check(); err != nil {
		return nil, err
	}
	b, err := json.Marshal(in)
	if err != nil {
		return nil, err
	}
	_, err = a.st.w.Exec(`UPDATE servers SET universe=? WHERE id=?`, string(b), server)
	return okay, err
}

func (a *API) orbitPath(sha string) string { return filepath.Join(a.st.dir, "orbits", sha+".png") }

// putPicture takes a raw PNG wrapped around a world seen from space. column is "orbit" for the ground
// or "glow" for what shines by itself at night.
func (a *API) putPicture(column string) func(*http.Request, string) (any, error) {
	return func(r *http.Request, _ string) (any, error) {
		b, err := io.ReadAll(r.Body)
		if err != nil {
			var tooBig *http.MaxBytesError
			if errors.As(err, &tooBig) {
				return nil, &apiError{413, "too_big", "That image is over 6 MB."}
			}
			return nil, bad("The image didn't arrive whole.")
		}
		c, err := png.DecodeConfig(bytes.NewReader(b))
		if err != nil || c.Width != 2*c.Height || c.Width < 64 || c.Width > 2048 {
			return nil, bad("Send a PNG twice as wide as it is high, at most 2048 by 1024.")
		}
		if _, err := png.Decode(bytes.NewReader(b)); err != nil {
			return nil, bad("That PNG is damaged.")
		}
		sum := sha256.Sum256(b)
		sha, world := hex.EncodeToString(sum[:]), r.PathValue("world")
		if err := os.MkdirAll(filepath.Join(a.st.dir, "orbits"), 0o755); err != nil {
			return nil, err
		}
		if err := writeFileAtomic(a.orbitPath(sha), b); err != nil {
			return nil, err
		}
		var old sql.NullString
		err = a.st.tx(func(t *sql.Tx) error {
			if _, _, err := worldCells(t, world); err != nil {
				return err
			}
			if err := t.QueryRow(`SELECT `+column+` FROM worlds WHERE id=?`, world).Scan(&old); err != nil {
				return err
			}
			_, err := t.Exec(`UPDATE worlds SET `+column+`=? WHERE id=?`, sha, world)
			return err
		})
		if err != nil {
			return nil, err
		}
		if old.Valid && old.String != sha {
			var n int
			if a.st.r.QueryRow(`SELECT count(*) FROM worlds WHERE orbit=? OR glow=?`, old.String, old.String).Scan(&n) == nil && n == 0 {
				os.Remove(a.orbitPath(old.String))
			}
		}
		return map[string]string{"sha256": sha}, nil
	}
}

func writeFileAtomic(path string, b []byte) error {
	f, err := os.CreateTemp(filepath.Dir(path), ".new-*")
	if err != nil {
		return err
	}
	defer os.Remove(f.Name())
	if _, err = f.Write(b); err == nil {
		err = f.Sync()
	}
	if e := f.Close(); err == nil {
		err = e
	}
	if err != nil {
		return err
	}
	return os.Rename(f.Name(), path)
}

func (a *API) orbitImage(w http.ResponseWriter, r *http.Request) {
	sha := r.PathValue("sha")
	if !shaRe.MatchString(sha) {
		http.NotFound(w, r)
		return
	}
	f, err := os.Open(a.orbitPath(sha))
	if err != nil {
		http.NotFound(w, r)
		return
	}
	defer f.Close()
	w.Header().Set("Content-Type", "image/png")
	w.Header().Set("Cache-Control", "public, max-age=31536000, immutable")
	http.ServeContent(w, r, "", time.Time{}, f)
}

// getUniverse is open to everyone, so the sign-in page can show it too.
func (a *API) getUniverse(http.ResponseWriter, *http.Request) (any, error) {
	var u sql.NullString
	var t sql.NullFloat64
	var at, beat int64
	err := a.st.r.QueryRow(`SELECT universe,game_time,game_time_ms,last_heartbeat FROM servers ORDER BY is_default DESC,id LIMIT 1`).Scan(&u, &t, &at, &beat)
	if err != nil {
		return nil, err
	}
	out := map[string]any{"universe": nil, "time": nil}
	if u.Valid {
		out["universe"] = json.RawMessage(u.String)
	}
	if t.Valid {
		s := t.Float64
		if beat > now()-45 { // the worlds only turn while the server runs
			s += float64(time.Now().UnixMilli()-at) / 1000
		}
		out["time"] = s
	}
	rows, err := a.st.r.Query(`SELECT id,orbit,glow FROM worlds`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	orbits, glows := map[string]string{}, map[string]string{}
	for rows.Next() {
		var id string
		var orbit, glow sql.NullString
		if err := rows.Scan(&id, &orbit, &glow); err != nil {
			return nil, err
		}
		if orbit.Valid {
			orbits[id] = orbit.String
		}
		if glow.Valid {
			glows[id] = glow.String
		}
	}
	out["orbits"], out["glows"] = orbits, glows
	return out, rows.Err()
}
