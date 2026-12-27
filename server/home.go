package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"regexp"
	"runtime"
	"strings"
	"sync"
	"time"
)

// Everything lives in one home folder outside the unzipped kits, so no new kit can touch it:
//
//	state.json     which data and which version are in use. Changed only by replacing the whole file.
//	settings.json  optional choices, see README.md
//	data/g-0007/   one complete set of player data: backend/ (accounts) and world/
//	app/<id>/      an installed version
//	backups/       see backup.go
//	set-aside/     damaged data, never deleted by this program
//	incoming/      downloaded versions, see online.go
//	scratch/       emptied at every start
type Home struct {
	dir   string
	log   *Log
	State State
	Set   Settings
}

const stateFormat = 1

type State struct {
	Format  int       `json:"format"`
	Data    string    `json:"data"` // folder name in data/
	App     string    `json:"app"`  // folder name in app/
	Prev    *Pair     `json:"previous,omitempty"`
	Build   int       `json:"build"` // highest release number ever used. Launchers ignore lower ones.
	Changed time.Time `json:"changed"`
	Played  bool      `json:"played"` // someone joined since Changed, so going back would lose what they did
	Refused []Refusal `json:"refused,omitempty"`
}
type Pair struct {
	Data string `json:"data"`
	App  string `json:"app"`
}

// Refusal is a version that failed here. The same kit isn't tried again by itself.
type Refusal struct {
	App string    `json:"app"`
	At  time.Time `json:"at"`
	Why string    `json:"why"`
}

func (r *Refusal) String() string {
	return fmt.Sprintf("Version %s is set aside since %s: %s", versionOf(r.App), r.At.Local().Format("Jan 2, 15:04"), r.Why)
}

type Settings struct {
	Backend      string `json:"backend_address"`
	GamePort     int    `json:"game_port"`
	TrustProxy   bool   `json:"trust_proxy"`
	BackupCopyTo string `json:"backup_copy_to"`

	PublicAddress string `json:"public_address"` // where players' games connect, such as play.example.com:24565
	MaxPlayers    int    `json:"max_players"`    // 0 leaves it to the game
	UpdateFrom    string `json:"update_from"`    // web folder with globe-release.json and the kits, "" for no updates by itself
	UpdateKey     string `json:"update_key"`     // public key that has to have signed them
	UpdateWarning int    `json:"update_warning"` // minutes that players get to finish what they are doing
}

func defaultHome() (string, error) {
	if runtime.GOOS == "windows" {
		if d := os.Getenv("LOCALAPPDATA"); d != "" {
			return filepath.Join(d, "Globe Server"), nil
		}
	}
	if d := os.Getenv("XDG_DATA_HOME"); d != "" && filepath.IsAbs(d) {
		return filepath.Join(d, "globe-server"), nil
	}
	h, err := os.UserHomeDir()
	if err != nil {
		return "", err
	}
	return filepath.Join(h, ".local", "share", "globe-server"), nil
}

func (h *Home) path(p ...string) string { return filepath.Join(append([]string{h.dir}, p...)...) }
func (h *Home) data(g string, p ...string) string {
	return filepath.Join(append([]string{h.dir, "data", g}, p...)...)
}

// load reads state and settings. A home without state.json is new.
func (h *Home) load() (isNew bool, err error) {
	h.Set = Settings{Backend: "127.0.0.1:8787", GamePort: 24565, UpdateWarning: 10}
	if err := readJSON(h.path("settings.json"), &h.Set); err != nil && !errors.Is(err, fs.ErrNotExist) {
		return false, fmt.Errorf("settings.json can't be read: %w", err)
	}
	h.State = State{}
	err = readJSON(h.path("state.json"), &h.State)
	if errors.Is(err, fs.ErrNotExist) {
		// Never mistake a home that lost its state for a new one.
		if g, _ := filepath.Glob(h.path("data", "g-*")); len(g) > 0 && !h.halfMade() {
			return false, fmt.Errorf("there is player data in %s, but state.json is missing. Nothing was changed. Use \"restore\" to go back to a backup", h.path("data"))
		}
		return true, nil
	}
	if err != nil {
		return false, fmt.Errorf("state.json can't be read: %w", err)
	}
	if _, err := os.Stat(h.data(h.State.Data)); err != nil {
		return false, fmt.Errorf("the player data folder %s is missing: %w", h.data(h.State.Data), err)
	}
	return false, nil
}

// halfMade tells whether the very first setup was interrupted before its data was put to use.
func (h *Home) halfMade() bool { _, err := os.Stat(h.path("first-setup")); return err == nil }

func (h *Home) save() error {
	h.State.Format = stateFormat
	b, _ := json.MarshalIndent(h.State, "", "  ")
	return writeAtomic(h.path("state.json"), append(b, '\n'))
}

var genRe = regexp.MustCompile(`^g-[0-9]{4,}$`)

func (h *Home) newGen() (string, error) {
	max := 0
	for _, d := range []string{"data", "set-aside"} {
		es, _ := os.ReadDir(h.path(d))
		for _, e := range es {
			var n int
			if fmt.Sscanf(e.Name(), "g-%d", &n); n > max {
				max = n
			}
		}
	}
	g := fmt.Sprintf("g-%04d", max+1)
	return g, os.MkdirAll(h.data(g), 0o700)
}

// tidy removes what an interrupted update left behind and versions no longer in use.
// It only ever deletes folders this program names itself, and never the data in use or the data before it.
func (h *Home) tidy() {
	os.RemoveAll(h.path("scratch"))
	os.MkdirAll(h.path("scratch"), 0o700)
	if h.State.Data == "" {
		return
	}
	keep := map[string]bool{h.State.Data: true, h.State.App: true}
	if h.State.Prev != nil {
		keep[h.State.Prev.Data], keep[h.State.Prev.App] = true, true
	}
	es, _ := os.ReadDir(h.path("data"))
	for _, e := range es {
		if genRe.MatchString(e.Name()) && !keep[e.Name()] {
			os.RemoveAll(h.data(e.Name()))
		}
	}
	es, _ = os.ReadDir(h.path("app"))
	for _, e := range es {
		if !keep[e.Name()] {
			os.RemoveAll(h.path("app", e.Name()))
		}
	}
	es, _ = os.ReadDir(h.path("backups"))
	for _, e := range es {
		if len(e.Name()) > 4 && e.Name()[:4] == "new-" {
			os.RemoveAll(h.path("backups", e.Name()))
		}
	}
}

func readJSON(path string, v any) error {
	b, err := os.ReadFile(path)
	if err != nil {
		return err
	}
	return json.Unmarshal(b, v)
}

// writeAtomic leaves either the old or the new file, also after a power cut.
func writeAtomic(path string, b []byte) error {
	tmp := path + ".tmp"
	f, err := os.OpenFile(tmp, os.O_WRONLY|os.O_CREATE|os.O_TRUNC, 0o600)
	if err != nil {
		return err
	}
	_, err = f.Write(b)
	if err == nil {
		err = f.Sync()
	}
	if e := f.Close(); err == nil {
		err = e
	}
	if err != nil {
		os.Remove(tmp)
		return err
	}
	if err := os.Rename(tmp, path); err != nil {
		return err
	}
	return syncDir(filepath.Dir(path))
}

func copyFile(src, dst string, mode os.FileMode) error {
	in, err := os.Open(src)
	if err != nil {
		return err
	}
	defer in.Close()
	if err := os.MkdirAll(filepath.Dir(dst), 0o700); err != nil {
		return err
	}
	out, err := os.OpenFile(dst, os.O_WRONLY|os.O_CREATE|os.O_TRUNC, mode)
	if err != nil {
		return err
	}
	_, err = io.Copy(out, in)
	if err == nil {
		err = out.Sync()
	}
	if e := out.Close(); err == nil {
		err = e
	}
	return err
}

// Log writes to the window and to server.log, which starts over at 5 MB and keeps two older ones.
type Log struct {
	mu   sync.Mutex
	path string
	f    *os.File
	n    int64
	tee  *strings.Builder // what is said while a request from another window is answered
}

func (l *Log) listen(on bool) (heard string) {
	l.mu.Lock()
	defer l.mu.Unlock()
	if l.tee != nil {
		heard = l.tee.String()
	}
	l.tee = nil
	if on {
		l.tee = &strings.Builder{}
	}
	return heard
}

func (l *Log) write(show bool, line string) {
	l.mu.Lock()
	defer l.mu.Unlock()
	if show {
		fmt.Println(line)
		if l.tee != nil {
			l.tee.WriteString(line + "\n")
		}
	}
	if l.path == "" {
		return
	}
	if l.f == nil || l.n > 5<<20 {
		if l.f != nil {
			l.f.Close()
			os.Rename(l.path+".1", l.path+".2")
			os.Rename(l.path, l.path+".1")
		}
		f, err := os.OpenFile(l.path, os.O_WRONLY|os.O_CREATE|os.O_APPEND, 0o600)
		if err != nil {
			l.f = nil
			return
		}
		l.f = f
		l.n, _ = f.Seek(0, io.SeekEnd)
	}
	n, _ := l.f.WriteString(time.Now().Format("2006-01-02 15:04:05 ") + line + "\n")
	l.n += int64(n)
}

func (h *Home) say(f string, a ...any)   { h.log.write(true, fmt.Sprintf(f, a...)) }
func (h *Home) quiet(f string, a ...any) { h.log.write(false, fmt.Sprintf(f, a...)) }
