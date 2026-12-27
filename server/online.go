package main

import (
	"context"
	"crypto/ed25519"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"time"
)

// A server that settings.json gives a web folder (update_from) looks there for new versions by itself. The folder has
// globe-release.json, the signed note about the newest kit, and that kit. Neither the web folder nor the way there has
// to be trusted: nothing is unpacked that the key in settings.json didn't sign.

const (
	noteName    = "globe-release.json"
	noteContext = "globe-kit-v1\n"
)

// minute is how long the program takes a minute to be. test_server.py is in a hurry.
var minute = func() time.Duration {
	if d, err := time.ParseDuration(os.Getenv("GLOBE_TEST_MINUTE")); err == nil && d > 0 {
		return d
	}
	return time.Minute
}()

// Note is what globe-release.json says, written by server/make_kit.py.
type Note struct {
	Version string `json:"version"`
	Made    int64  `json:"made"`
	File    string `json:"file"`
	Size    int64  `json:"size"`
	SHA256  string `json:"sha256"`
}

func (n *Note) id() string { return (&Kit{Version: n.Version, Made: n.Made}).id() }

func openNote(b []byte, key string) (*Note, error) {
	pub, err := base64.StdEncoding.DecodeString(key)
	if err != nil || len(pub) != ed25519.PublicKeySize {
		return nil, errors.New("update_key in settings.json is not a public key")
	}
	var e struct{ Payload, Signature []byte }
	if err := json.Unmarshal(b, &e); err != nil {
		return nil, fmt.Errorf("the note about the newest version can't be read: %w", err)
	}
	if !ed25519.Verify(pub, append([]byte(noteContext), e.Payload...), e.Signature) {
		return nil, errors.New("the newest version is not signed with Globe's key, so it is left alone")
	}
	n := &Note{}
	if err := json.Unmarshal(e.Payload, n); err != nil {
		return nil, err
	}
	if !kitVersionRe.MatchString(n.Version) || n.Made <= 0 || n.Size <= 0 || filepath.Base(n.File) != n.File || !filepath.IsLocal(n.File) {
		return nil, errors.New("the note about the newest version is not complete")
	}
	return n, nil
}

// fresh is a new version that lies ready in incoming/.
type fresh struct{ id, exe string }

var webClient = &http.Client{Transport: &http.Transport{Proxy: http.ProxyFromEnvironment, ResponseHeaderTimeout: 30 * time.Second, TLSHandshakeTimeout: 15 * time.Second}}

func get(ctx context.Context, url string, from int64) (*http.Response, error) {
	r, err := http.NewRequestWithContext(ctx, "GET", url, nil)
	if err != nil {
		return nil, err
	}
	r.Header.Set("User-Agent", "Globe-Server")
	if from > 0 {
		r.Header.Set("Range", fmt.Sprintf("bytes=%d-", from))
	}
	a, err := webClient.Do(r)
	if err == nil && a.StatusCode != 200 && !(from > 0 && a.StatusCode == 206) {
		a.Body.Close()
		err = &statusError{a.StatusCode}
	}
	return a, err
}

type statusError struct{ code int }

func (e *statusError) Error() string { return fmt.Sprintf("the answer was %d", e.code) }

// look asks for the newest version and fetches it if it is new here. nil means there is nothing to do.
func (p *Program) look(ctx context.Context) (*fresh, error) {
	short, cancel := context.WithTimeout(ctx, time.Minute)
	defer cancel()
	base := strings.TrimSuffix(p.Set.UpdateFrom, "/") + "/"
	a, err := get(short, base+noteName, 0)
	if err != nil {
		if s := (*statusError)(nil); errors.As(err, &s) && s.code == 404 {
			return nil, nil // nothing is released yet
		}
		return nil, err
	}
	b, err := io.ReadAll(io.LimitReader(a.Body, 64<<10))
	a.Body.Close()
	if err != nil {
		return nil, err
	}
	n, err := openNote(b, p.Set.UpdateKey)
	if err != nil {
		return nil, err
	}
	h := Home{dir: p.dir} // the program changes its own state meanwhile, so read what is on the disk
	if err := readJSON(h.path("state.json"), &h.State); err != nil {
		return nil, err
	}
	if n.id() == h.State.App {
		return nil, nil
	}
	if have, err := h.app(h.State.App); err == nil && have.Made >= n.Made {
		return nil, nil
	}
	if h.refused(&Kit{Version: n.Version, Made: n.Made}) != nil {
		return nil, nil
	}
	if n.id() == p.later && time.Now().Before(p.laterAt) {
		return nil, nil
	}
	return p.fetch(ctx, base, n)
}

func (p *Program) fetch(ctx context.Context, base string, n *Note) (*fresh, error) {
	dir := p.path("incoming", n.id())
	exe := func() (*fresh, error) {
		found, _ := filepath.Glob(filepath.Join(dir, "*", "app", "app.json"))
		if len(found) != 1 {
			return nil, errors.New("the new version is not a Globe Server kit")
		}
		app := filepath.Dir(found[0])
		if k, err := loadKit(app); err != nil {
			return nil, err
		} else if k.id() != n.id() {
			return nil, fmt.Errorf("the kit is version %s, but %s was announced", k.id(), n.id())
		}
		return &fresh{n.id(), filepath.Join(filepath.Dir(app), exeName("Globe-Server"))}, nil
	}
	if _, err := os.Stat(dir); err == nil {
		return exe() // the folder gets its name only when it is complete
	}
	if err := os.MkdirAll(p.path("incoming"), 0o700); err != nil {
		return nil, err
	}
	if err := p.room(n.Size * 4); err != nil {
		return nil, err
	}
	p.say("Version %s is out. Downloading it ...", n.Version)
	file := p.path("incoming", n.id()+"-"+n.File)
	if err := download(ctx, base+n.File, file, n); err != nil {
		return nil, fmt.Errorf("download version %s: %w", n.Version, err)
	}
	tmp := p.path("incoming", "new-"+n.id())
	os.RemoveAll(tmp)
	err := os.MkdirAll(tmp, 0o700)
	if err == nil {
		err = unpackKit(file, tmp)
	}
	if err == nil {
		err = os.Rename(tmp, dir)
	}
	if err != nil {
		os.RemoveAll(tmp)
		return nil, fmt.Errorf("unpack version %s: %w", n.Version, err)
	}
	os.Remove(file)
	return exe()
}

// download goes on where an earlier try stopped, and leaves only a file with the right checksum.
func download(ctx context.Context, url, file string, n *Note) error {
	f, err := os.OpenFile(file, os.O_RDWR|os.O_CREATE, 0o600)
	if err != nil {
		return err
	}
	defer f.Close()
	have, err := f.Seek(0, io.SeekEnd)
	if err != nil {
		return err
	}
	if have > n.Size {
		have = 0
	}
	if have < n.Size {
		c, cancel := context.WithTimeout(ctx, time.Hour)
		defer cancel()
		a, err := get(c, url, have)
		if err != nil {
			return err
		}
		defer a.Body.Close()
		if a.StatusCode == 200 {
			have = 0
		}
		if _, err := f.Seek(have, io.SeekStart); err != nil {
			return err
		}
		if err := f.Truncate(have); err != nil {
			return err
		}
		got, err := io.Copy(f, io.LimitReader(a.Body, n.Size-have+1))
		if err != nil {
			return err
		}
		if have+got != n.Size {
			err = errors.New("the file has another size than announced")
			if have+got > n.Size {
				os.Remove(file)
			}
			return err
		}
	}
	sum := sha256.New()
	if _, err := f.Seek(0, io.SeekStart); err != nil {
		return err
	}
	if _, err := io.Copy(sum, f); err != nil {
		return err
	}
	if hex.EncodeToString(sum.Sum(nil)) != n.SHA256 {
		os.Remove(file)
		return errors.New("the file is damaged or was changed, so it was thrown away")
	}
	return f.Sync()
}

// follow looks for new versions until the program ends, and hands over what it finds.
func (p *Program) follow() {
	said := ""
	for {
		f, err := p.look(p.ctx)
		if p.ctx.Err() != nil {
			return
		}
		switch {
		case err != nil && err.Error() != said: // once, not every five minutes
			said = err.Error()
			p.say("Looking for a new version did not work: %v. I keep trying.", err)
		case err == nil:
			said = ""
		}
		if f != nil {
			select {
			case p.found <- f:
			case <-p.ctx.Done():
				return
			}
		}
		select {
		case <-p.ctx.Done():
			return
		case <-p.askLook:
			said, p.later = "", ""
		case <-time.After(5 * minute):
		}
	}
}

// clearIncoming removes downloads that are installed or were refused, and what is older than a day.
func (p *Program) clearIncoming() {
	es, _ := os.ReadDir(p.path("incoming"))
	for _, e := range es {
		done := e.Name() == p.State.App
		for _, r := range p.State.Refused {
			done = done || r.App == e.Name()
		}
		if i, err := e.Info(); done || err == nil && time.Since(i.ModTime()) > 24*time.Hour {
			os.RemoveAll(p.path("incoming", e.Name()))
		}
	}
}

// Coming is an update that waits until nobody plays or everybody was warned.
type Coming struct {
	*fresh
	at     time.Time
	warned int // minutes left at the last warning
}

func (p *Program) comes(f *fresh) {
	if p.coming == nil || p.coming.id != f.id {
		wait := time.Duration(max(0, p.Set.UpdateWarning)) * minute
		p.coming = &Coming{f, time.Now().Add(wait), 1 << 30}
		p.say("Version %s is ready. It goes in as soon as nobody plays, at the latest in %d minutes.", versionOf(f.id), p.Set.UpdateWarning)
	}
}

// updateNow tells whether it is time, and warns the players until then.
func (p *Program) updateNow(s *servers) bool {
	c := p.coming
	if c == nil {
		return false
	}
	left := time.Until(c.at)
	if left <= 0 || !p.online() {
		p.next = c.exe
		p.say("Updating to version %s now.", versionOf(c.id))
		return true
	}
	mins := int((left + minute/2) / minute)
	for _, m := range []int{10, 5, 2, 1} {
		if mins <= m && c.warned > m && s != nil {
			c.warned = m
			when := fmt.Sprintf("%d minutes", max(mins, 1))
			if mins <= 1 {
				when = "one minute"
			}
			io.WriteString(s.game.in, "say Globe updates in "+when+". Your progress is saved. Start the launcher again a few minutes later.\n")
			break
		}
	}
	return false
}
