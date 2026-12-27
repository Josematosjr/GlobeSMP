package main

import (
	"context"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"slices"
	"strings"
	"time"
)

// versionError means that a version doesn't work with this data, as opposed to a full disk or being stopped.
type versionError struct{ error }

func (e versionError) Unwrap() error { return e.error }

// prepare makes a complete new set of data for a version, out of src (or empty), without touching src or the data in
// use: copy, update the copy, compare it with before, publish the game to it, and really run it once on other ports.
// Nothing uses the new set until switchTo.
func (h *Home) prepare(ctx context.Context, src string, k *Kit, before Counts) (gen string, err error) {
	if err := h.room(dbSize(src)*3 + treeSize(k.dir)); err != nil {
		return "", err
	}
	if gen, err = h.newGen(); err != nil {
		return "", err
	}
	set := h.data(gen)
	defer func() {
		if err == nil {
			return
		}
		free, e := freeSpace(h.dir) // before the half made set makes room again
		os.RemoveAll(set)
		if errors.Is(err, errStopped) || ctx.Err() != nil {
			err = errStopped
		} else if e == nil && free < 50<<20 {
			err = fmt.Errorf("the disk is full (%v)", err)
		}
	}()
	had := Counts{}
	for n, v := range before {
		had[n] = v
	}
	if src != "" {
		h.say("  Copying the player data ...")
		if err := copySet(src, set); err != nil {
			return "", err
		}
		r, err := rows(set)
		if err != nil {
			return "", err
		}
		if l := lost(before, r, nil); len(l) > 0 {
			return "", fmt.Errorf("the copy is not complete: %s", strings.Join(l, ", "))
		}
		for n, v := range r {
			had[n] = v
		}
	}
	os.MkdirAll(filepath.Join(set, "backend"), 0o700)
	os.MkdirAll(filepath.Join(set, "world"), 0o700)
	h.say("  Updating and checking the copy ...")
	now, notes, err := checkSet(ctx, k, set)
	if err != nil {
		return "", versionError{err}
	}
	r, err := rows(set)
	if err != nil {
		return "", versionError{err}
	}
	for n, v := range r {
		now[n] = v
	}
	if l := lost(had, now, k.Fewer); len(l) > 0 {
		return "", versionError{fmt.Errorf("something would get lost: %s", strings.Join(l, ", "))}
	}
	for _, n := range notes {
		h.say("  %s", n)
	}
	if err := h.publish(ctx, k, gen); err != nil {
		return "", versionError{err}
	}
	h.say("  Trying it out ...")
	clearedBefore := clearedLand(set)
	if err := h.trial(ctx, k, set); err != nil {
		return "", versionError{fmt.Errorf("the trial start failed: %w", err)}
	}
	if r, err = rows(set); err != nil {
		return "", versionError{err}
	}
	// Time goes on in the trial start too: leaves fall and mined asteroids drift on. The game counts what it clears.
	r["world.chunks"] += clearedLand(set) - clearedBefore
	few := Counts{}
	for _, n := range []string{"accounts.players", "world.players", "world.chunks"} {
		few[n] = now[n]
	}
	if l := lost(few, r, nil); len(l) > 0 {
		return "", versionError{fmt.Errorf("something got lost in the trial start: %s", strings.Join(l, ", "))}
	}
	return gen, syncDir(h.path("data"))
}

// publish puts out the version's game as the newest release for the launchers.
func (h *Home) publish(ctx context.Context, k *Kit, gen string) error {
	build := h.State.Build + 1
	if k.Key != "" {
		build = 0
		for _, r := range k.Releases {
			b, err := signedBuild(filepath.Join(k.signedFor(k.id()), signedName(r)))
			if err != nil {
				return err
			}
			build = max(build, b)
		}
	}
	h.State.Build = max(build, h.State.Build) // before it is used, and never given back
	if h.State.Data != "" {
		if err := h.save(); err != nil {
			return err
		}
	}
	os.MkdirAll(h.data(gen, "backend", "news"), 0o700)
	news, _ := filepath.Glob(filepath.Join(k.dir, "news", "*.md"))
	for _, n := range news {
		to := h.data(gen, "backend", "news", filepath.Base(n))
		if _, err := os.Stat(to); err != nil {
			if err := copyFile(n, to, 0o600); err != nil {
				return err
			}
		}
	}
	for _, r := range k.Releases {
		args := []string{"--data", h.data(gen, "backend"), "release", "--dir", filepath.Join(k.dir, filepath.FromSlash(r.Dir))}
		if k.Key != "" {
			args = append(args, "--signed", filepath.Join(k.signedFor(k.id()), signedName(r)), "--trust", k.Key)
		} else {
			args = append(args, "--product", r.Product, "--platform", r.Platform, "--version", r.Version, "--exe", r.Exe, "--notes", k.Notes,
				"--build", fmt.Sprint(build), "--key", h.path("release-signing.key"))
		}
		o, err := exec.CommandContext(ctx, k.backend(), args...).CombinedOutput()
		h.quiet("%s", strings.TrimSpace(string(o)))
		if err != nil {
			return fmt.Errorf("publish the %s for %s: %s", r.Product, r.Platform, strings.TrimSpace(string(o)))
		}
	}
	return nil
}

// trial starts the backend and the game server where nobody can join, waits until the game has signed in at the
// backend, and stops both.
func (h *Home) trial(ctx context.Context, k *Kit, set string) error {
	addr, err := freeTCP()
	if err != nil {
		return err
	}
	port, err := bindUDP(0)
	if err != nil {
		return err
	}
	since := time.Now().Unix()
	s, err := startServers(ctx, startOpts{set: set, addr: addr, port: port, kit: k, build: h.State.Build, onLine: func(from, l string) { h.quiet("trial %s: %s", from, l) }})
	if err != nil {
		return err
	}
	signedIn := func() bool {
		db, err := openDB(filepath.Join(set, "backend", accountsDB), "rw")
		if err != nil {
			return false
		}
		defer db.Close()
		var t int64
		return db.QueryRow(`SELECT max(last_heartbeat) FROM servers`).Scan(&t) == nil && t >= since
	}
	err = waitFor(ctx, s.game, 45*time.Second, signedIn)
	if errors.Is(err, errTooLong) {
		err = errors.New("the game server did not sign in at the backend")
	}
	if err == nil { // a moment more, for programs that fall over right after starting
		select {
		case <-ctx.Done():
			err = errStopped
		case <-time.After(3 * time.Second):
		case <-s.game.done:
			err = errors.New(s.game.why())
		case <-s.backend.done:
			err = errors.New(s.backend.why())
		}
	}
	if !s.stop() && err == nil {
		err = errors.New("it did not close cleanly")
	}
	return err
}

// switchTo is the one moment that counts: before it everything is as it was, after it the new set is in use.
func (h *Home) switchTo(next State) error {
	was := h.State
	next.Changed = time.Now().UTC().Truncate(time.Second)
	next.Build = max(next.Build, h.State.Build)
	h.State = next
	if err := h.save(); err != nil {
		// Whether the new or the old file is there now, ask the disk.
		var there State
		if readJSON(h.path("state.json"), &there) != nil || there.Data != next.Data {
			h.State = was
			return err
		}
	}
	os.Remove(h.path("first-setup"))
	h.tidy()
	return nil
}

func (h *Home) refused(k *Kit) *Refusal {
	for i := range h.State.Refused {
		if h.State.Refused[i].App == k.id() {
			return &h.State.Refused[i]
		}
	}
	return nil
}

func (h *Home) refuse(app, why string) {
	h.State.Refused = slices.DeleteFunc(h.State.Refused, func(r Refusal) bool { return r.App == app })
	h.State.Refused = append(h.State.Refused, Refusal{app, time.Now().UTC().Truncate(time.Second), why})
	if n := len(h.State.Refused); n > 10 {
		h.State.Refused = h.State.Refused[n-10:]
	}
}

func versionOf(id string) string { v, _, _ := strings.Cut(id, "-"); return v }

// update moves to a new version. On any error the old version and its data are as they were.
func (h *Home) update(ctx context.Context, kit *Kit) error {
	h.say("Updating from %s to %s. This takes about a minute.", versionOf(h.State.App), kit.Version)
	if err := h.room(treeSize(kit.dir)*2 + dbSize(h.data(h.State.Data))*4); err != nil {
		return err
	}
	k, err := h.install(kit)
	if err != nil {
		return err
	}
	h.say("  Making a backup and testing it ...")
	b, err := h.backup(ctx, "update", true)
	if err != nil {
		return fmt.Errorf("no backup could be made, so nothing was updated: %w", err)
	}
	g, err := h.prepare(ctx, h.data(h.State.Data), k, b.Counts)
	if err != nil {
		if errors.As(err, new(versionError)) {
			h.refuse(k.id(), err.Error())
			h.save()
		}
		return err
	}
	next := h.State
	next.Prev = &Pair{h.State.Data, h.State.App}
	next.Data, next.App, next.Played = g, k.id(), false
	if err := h.switchTo(next); err != nil {
		return err
	}
	h.say("Updated to %s. Players' launchers now get this version.", k.Version)
	return nil
}

func (h *Home) wayBack(to *Kit) error {
	from, err := h.app(h.State.App)
	if err != nil {
		return err
	}
	return from.wayBack(to)
}

// goBack returns to the version and the data from before the last update.
func (h *Home) goBack(ctx context.Context, why string) error {
	if h.State.Prev == nil {
		return errors.New("there is no earlier version to return to")
	}
	k, err := h.app(h.State.Prev.App)
	if err != nil {
		return err
	}
	if err := h.wayBack(k); err != nil {
		return err
	}
	h.say("Returning from %s to %s: %s", versionOf(h.State.App), k.Version, why)
	if err := h.saveCurrent(ctx, "return"); err != nil {
		return err
	}
	// Launchers never go to a lower number, so the old game is published again with a higher one. From now on that is
	// its number.
	if k.Key != "" {
		from, err := h.app(h.State.App)
		if err != nil {
			return err
		}
		for _, r := range k.Releases {
			b, err := os.ReadFile(filepath.Join(from.signedFor(k.id()), signedName(r)))
			if err == nil {
				err = writeAtomic(filepath.Join(k.signedFor(k.id()), signedName(r)), b)
			}
			if err != nil {
				return err
			}
		}
	}
	if err := h.publish(ctx, k, h.State.Prev.Data); err != nil {
		return err
	}
	h.refuse(h.State.App, why)
	next := h.State
	next.Data, next.App, next.Prev, next.Played = h.State.Prev.Data, h.State.Prev.App, nil, true
	if err := h.switchTo(next); err != nil {
		return err
	}
	h.say("Version %s is in use again, with the data from before the update.", k.Version)
	return nil
}

// saveCurrent keeps the data in use before something else takes its place: as a backup, or as it is if it is damaged.
func (h *Home) saveCurrent(ctx context.Context, kind string) error {
	b, err := h.backup(ctx, kind, false)
	if err == nil {
		h.say("  The data until now is kept in the backup %s.", b.name)
		return nil
	}
	if ctx.Err() != nil {
		return errStopped
	}
	to := h.path("set-aside", h.State.Data+"-"+time.Now().UTC().Format("20060102-150405"))
	set := h.data(h.State.Data)
	for _, p := range []string{filepath.Join("backend", accountsDB), filepath.Join("world", worldDB)} {
		if e := rawCopy(filepath.Join(set, p), filepath.Join(to, p)); e != nil && !os.IsNotExist(e) {
			return fmt.Errorf("the data in use can't be kept (%v), so nothing was changed", e)
		}
	}
	h.say("  The data until now can't be backed up (%v). Its files are kept in %s.", err, to)
	return nil
}

// restore puts a backup to use. The data until now is kept.
func (h *Home) restore(ctx context.Context, b *Backup) error {
	k, err := h.app(h.State.App)
	if err != nil {
		return err
	}
	h.say("Restoring the backup of %s ...", b.At.Local().Format("Jan 2, 15:04"))
	src := h.path("scratch", "restore")
	os.RemoveAll(src)
	defer os.RemoveAll(src)
	if err := unpack(h.path("backups", b.name), b, src); err != nil {
		return err
	}
	if _, err := os.Stat(h.path("release-signing.key")); err != nil {
		copyFile(filepath.Join(src, "release-signing.key"), h.path("release-signing.key"), 0o600)
	}
	h.State.Build = max(h.State.Build, b.Build)
	if err := h.saveCurrent(ctx, "restore"); err != nil {
		return err
	}
	g, err := h.prepare(ctx, src, k, b.Counts)
	if err != nil {
		return err
	}
	next := h.State
	next.Data, next.Played = g, true
	if err := h.switchTo(next); err != nil {
		return err
	}
	h.say("Restored. Everything is as it was on %s.", b.At.Local().Format("Jan 2, 15:04"))
	return nil
}

// rescue restores the newest backup that works.
func (h *Home) rescue(ctx context.Context) error {
	for _, b := range backups(h.path("backups")) {
		err := h.restore(ctx, b)
		if err == nil {
			return nil
		}
		if errors.Is(err, errStopped) {
			return err
		}
		h.say("  The backup %s could not be used: %v", b.name, err)
	}
	return errors.New("no backup could be restored. Nothing was deleted")
}

// Old is player data that an unzipped 0.1.x test kit made.
type Old struct {
	dir, backend, world string
	accounts            int64
	at                  time.Time
}

func (o *Old) String() string {
	return fmt.Sprintf("%s (last used %s, accounts: %d)", o.dir, o.at.Local().Format("Jan 2, 15:04"), o.accounts)
}

// lookAt tells whether a folder is such a kit with data in it. It only reads.
func (h *Home) lookAt(dir string) *Old {
	o := &Old{dir: dir, backend: filepath.Join(dir, "globe-data")}
	if _, err := os.Stat(filepath.Join(o.backend, accountsDB)); err != nil {
		return nil
	}
	newest := func(p string) (t time.Time) {
		for _, end := range []string{"", "-wal"} {
			if i, err := os.Stat(p + end); err == nil && i.Size() > 0 && i.ModTime().After(t) {
				t = i.ModTime()
			}
		}
		return t
	}
	o.at = newest(filepath.Join(o.backend, accountsDB))
	var last time.Time
	for _, w := range []string{"server-data", "server_data", filepath.Join("game", "server_data")} {
		if t := newest(filepath.Join(dir, w, worldDB)); t.After(last) {
			o.world, last = filepath.Join(dir, w), t
		}
	}
	if last.After(o.at) {
		o.at = last
	}
	// Opening a database can write beside it, so count in a copy.
	tmp := h.path("scratch", "look")
	defer os.RemoveAll(tmp)
	if rawCopy(filepath.Join(o.backend, accountsDB), filepath.Join(tmp, "backend", accountsDB)) == nil {
		if r, err := rows(tmp); err == nil {
			o.accounts = r["accounts.players"]
		}
	}
	return o
}

// findOld looks where people unzip things: around the new kit and in the usual folders.
func (h *Home) findOld(kitDir string) (out []*Old) {
	roots := []string{}
	if kitDir != "" {
		up := filepath.Dir(filepath.Dir(kitDir)) // app -> kit -> the folder it was unzipped in
		roots = append(roots, up)
		if f := filepath.Base(up); strings.HasPrefix(f, "Globe") { // zip tools like to add a folder
			roots = append(roots, filepath.Dir(up))
		}
	}
	if u, err := os.UserHomeDir(); err == nil {
		for _, d := range []string{"Downloads", "Desktop", "Documents", "Games", "OneDrive/Desktop", "OneDrive/Documents", ""} {
			roots = append(roots, filepath.Join(u, filepath.FromSlash(d)))
		}
	}
	seen := map[string]bool{}
	end := time.Now().Add(20 * time.Second)
	var walk func(d string, depth int)
	walk = func(d string, depth int) {
		if seen[d] || time.Now().After(end) {
			return
		}
		seen[d] = true
		if o := h.lookAt(d); o != nil {
			out = append(out, o)
			return
		}
		es, err := os.ReadDir(d)
		if err != nil || depth == 0 {
			return
		}
		for _, e := range es {
			n := e.Name()
			if e.IsDir() && n[0] != '.' && n[0] != '$' && n != "node_modules" && n != "AppData" && filepath.Join(d, n) != h.dir {
				walk(filepath.Join(d, n), depth-1)
			}
		}
	}
	for i, r := range roots {
		if i == len(roots)-1 {
			walk(r, 1) // the user folder itself is big
		} else {
			walk(r, 3)
		}
	}
	// Data that has accounts wins over a kit that was only started once, then the latest one.
	slices.SortStableFunc(out, func(a, b *Old) int {
		if (a.accounts > 0) != (b.accounts > 0) {
			if a.accounts > 0 {
				return -1
			}
			return 1
		}
		return b.at.Compare(a.at)
	})
	return out
}

// takeIn copies old data to a scratch folder as it is. The old folder stays exactly as it was.
func (h *Home) takeIn(o *Old) (string, error) {
	src := h.path("scratch", "import")
	os.RemoveAll(src)
	if err := rawCopy(filepath.Join(o.backend, accountsDB), filepath.Join(src, "backend", accountsDB)); err != nil {
		return "", err
	}
	if o.world != "" {
		if err := rawCopy(filepath.Join(o.world, worldDB), filepath.Join(src, "world", worldDB)); err != nil {
			return "", err
		}
	}
	for _, n := range []string{serverKey, "news"} { // the test kits had nothing else worth keeping
		if err := copyTree(filepath.Join(o.backend, n), filepath.Join(src, "backend", n)); err != nil && !os.IsNotExist(err) {
			return "", err
		}
	}
	// Launchers that were used with the old kit only trust its key.
	if _, err := os.Stat(h.path("release-signing.key")); err != nil {
		if err := copyFile(filepath.Join(o.backend, "release-signing.key"), h.path("release-signing.key"), 0o600); err != nil && !os.IsNotExist(err) {
			return "", err
		}
	}
	// and never go below the release they have.
	old, _ := filepath.Glob(filepath.Join(o.backend, "releases", "*.json"))
	for _, p := range old {
		var e struct{ Payload string }
		var m struct{ Build int }
		if readJSON(p, &e) == nil {
			if b, err := base64.StdEncoding.DecodeString(e.Payload); err == nil && json.Unmarshal(b, &m) == nil && m.Build < 1<<30 {
				h.State.Build = max(h.State.Build, m.Build)
			}
		}
	}
	return src, nil
}

// setup is the first start on this computer: it takes over the data of an old test kit, or begins an empty world.
func (h *Home) setup(ctx context.Context, kit *Kit, from string, empty bool) error {
	if err := writeAtomic(h.path("first-setup"), []byte("The first setup is not finished. Whatever is in data/ is only a copy.\n")); err != nil {
		return err
	}
	es, _ := os.ReadDir(h.path("data"))
	for _, e := range es {
		os.RemoveAll(h.data(e.Name())) // copies of an interrupted first setup, see halfMade
	}
	h.State = State{Build: 9} // the test kits used 1 and 2
	k, err := h.install(kit)
	if err != nil {
		return err
	}
	var old *Old
	if from != "" {
		if old = h.lookAt(from); old == nil {
			return fmt.Errorf("there is no Globe data in %s. It should contain a globe-data folder", from)
		}
	} else if !empty {
		h.say("Looking for a world from an earlier test kit ...")
		found := h.findOld(kit.dir)
		if len(found) > 0 {
			old = found[0]
		}
		for _, o := range found[min(1, len(found)):] {
			h.say("  Also found, but not used: %s. To use it instead, type: import %s", o, o.dir)
		}
	}
	src := ""
	if old != nil {
		h.say("Taking over your world and accounts from %s", old)
		if err := h.waitForPorts(ctx, "The old Globe windows are still open. Type stop in the game server window and close both. I am waiting."); err != nil {
			return err
		}
		if src, err = h.takeIn(old); err != nil {
			return err
		}
	} else {
		h.say("Starting with a new, empty world.")
	}
	if _, err := os.Stat(h.path("release-signing.key")); err != nil {
		if err := copyFile(filepath.Join(k.dir, "release-signing.key"), h.path("release-signing.key"), 0o600); err != nil && !os.IsNotExist(err) {
			return err
		}
	}
	g, err := h.prepare(ctx, src, k, nil)
	if err != nil {
		if old != nil {
			return fmt.Errorf("the old data could not be taken over, and nothing in %s was changed: %w", old.dir, err)
		}
		return err
	}
	if err := h.switchTo(State{Data: g, App: k.id(), Build: h.State.Build, Played: true}); err != nil {
		return err
	}
	if old != nil {
		h.say("Done. Everything is copied. The old folder is unchanged and no longer needed.")
	}
	return nil
}

// importOld replaces the data in use with that of an old kit.
func (h *Home) importOld(ctx context.Context, from string) error {
	old := h.lookAt(from)
	if old == nil {
		return fmt.Errorf("there is no Globe data in %s. It should contain a globe-data folder", from)
	}
	k, err := h.app(h.State.App)
	if err != nil {
		return err
	}
	h.say("Taking over the world and accounts from %s", old)
	src, err := h.takeIn(old)
	if err != nil {
		return err
	}
	if err := h.saveCurrent(ctx, "import"); err != nil {
		return err
	}
	g, err := h.prepare(ctx, src, k, nil)
	if err != nil {
		return err
	}
	next := h.State
	next.Data, next.Played = g, true
	return h.switchTo(next)
}

// waitForPorts waits for programs of an earlier run to end.
func (h *Home) waitForPorts(ctx context.Context, msg string) error {
	for i := 0; ; i++ {
		err := portsFree(h.Set.Backend, h.Set.GamePort)
		if err == nil {
			return nil
		}
		if i%60 == 6 { // they may just be ending
			h.say("%s (%v)", msg, err)
		}
		select {
		case <-ctx.Done():
			return errStopped
		case <-time.After(500 * time.Millisecond):
		}
	}
}
