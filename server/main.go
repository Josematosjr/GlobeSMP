// Globe Server runs a Globe world: the backend for the launchers and the game server, with backups, updates and a way
// back, so that nobody has to handle files. See README.md.
package main

import (
	"archive/tar"
	"archive/zip"
	"bufio"
	"compress/gzip"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"
	"time"
)

const usage = `Globe Server

Just start it. It updates to the version in its folder if that is newer, and runs Globe until you type stop.

  Globe-Server update <kit.zip or kit.tar.gz>   update from a downloaded kit, also while it runs as a service
  Globe-Server update [now]                     look for a new version right away (needs update_from in settings.json)
  Globe-Server status | backup | backups | stop
  Globe-Server restore [name]                   go back to a backup, the newest one if you name none
  Globe-Server return                           go back to the version before the last update, with its data
  Globe-Server import <folder>                  take over the world of an old test kit
  Globe-Server user promote <name>              make an account an admin (also demote, ban, unban, list)

Options: --home <folder>  --service (no window, for systemd)  --again (retry a version that failed)
         --empty (first start without looking for old data)  --no-run (only update)
`

type options struct {
	home                         string
	service, again, empty, noRun bool
	cmd                          []string
}

func parse(args []string) (o options, err error) {
	for i := 0; i < len(args); i++ {
		switch a := args[i]; a {
		case "--home":
			if i++; i == len(args) {
				return o, errors.New("--home needs a folder")
			}
			o.home = args[i]
		case "--service":
			o.service = true
		case "--again":
			o.again = true
		case "--empty":
			o.empty = true
		case "--no-run":
			o.noRun = true
		default:
			if strings.HasPrefix(a, "--") {
				return o, fmt.Errorf("unknown option %s\n\n%s", a, usage)
			}
			o.cmd = append(o.cmd, a)
		}
	}
	if len(o.cmd) == 0 {
		o.cmd = []string{"run"}
	}
	if o.home == "" {
		o.home, err = defaultHome()
	}
	if err == nil {
		o.home, err = filepath.Abs(o.home)
	}
	return o, err
}

func main() {
	o, err := parse(os.Args[1:])
	noFreeze()
	if err == nil {
		err = run(o)
	}
	if err != nil && !errors.Is(err, errStopped) {
		fmt.Fprintln(os.Stderr, "\nGlobe Server stopped:", err)
	}
	if ownWindow() && err != nil && !errors.Is(err, errStopped) {
		fmt.Println("\nPress Enter to close this window.")
		bufio.NewReader(os.Stdin).ReadString('\n')
	}
	if err != nil && !errors.Is(err, errStopped) {
		os.Exit(1)
	}
}

// Program is this one run of the program.
type Program struct {
	*Home
	o      options
	kit    *Kit // the version in the folder we were started from, if any
	exe    string
	ctx    context.Context // ends when we are asked to stop
	end    context.CancelFunc
	next   string // another program that takes over from us
	lines  chan request
	active bool // someone played since the last backup
	joined chan struct{}

	found   chan *fresh // new versions from the web, see online.go
	askLook chan struct{}
	coming  *Coming
	later   string // a version that didn't go in and isn't tried again before laterAt
	laterAt time.Time
	silent  int // checks in a row that a program did not answer
}
type request struct {
	line  string
	reply chan string // nil if typed in the window
}

func run(o options) error {
	p := &Program{Home: &Home{dir: o.home, log: &Log{}}, o: o, lines: make(chan request), joined: make(chan struct{}, 1), found: make(chan *fresh), askLook: make(chan struct{}, 1)}
	var err error
	if p.exe, err = os.Executable(); err != nil {
		return err
	}
	if e, err := filepath.EvalSymlinks(p.exe); err == nil {
		p.exe = e
	}
	switch o.cmd[0] {
	case "help":
		fmt.Print(usage)
		return nil
	case "update":
		if len(o.cmd) == 2 && o.cmd[1] != "now" {
			return p.updateFrom(o.cmd[1])
		} else if len(o.cmd) > 2 {
			return errors.New("name the downloaded kit: update <kit.zip or kit.tar.gz>")
		}
	}
	for _, d := range []string{"", "data", "app", "backups", "control", "scratch"} {
		if err := os.MkdirAll(p.path(d), 0o700); err != nil {
			return err
		}
	}
	if o.cmd[0] == "run" {
		k, err := loadKit(filepath.Join(filepath.Dir(p.exe), "app"))
		if err == nil {
			p.kit = k
		} else if !os.IsNotExist(err) {
			return err
		}
	}
	lock, mine, err := p.lock()
	if err != nil {
		return err
	}
	if !mine {
		if o.cmd[0] != "run" {
			return p.askRunning(strings.Join(o.cmd, " "))
		}
		if lock, err = p.takeOver(); err != nil || lock == nil {
			return err
		}
	}
	defer lock.Close()
	p.log.path = p.path("server.log")
	p.ctx, p.end = context.WithCancel(context.Background())
	defer p.end()
	sig := make(chan os.Signal, 4)
	watchSignals(sig)
	go func() { <-sig; p.end() }()

	isNew, err := p.load()
	if err != nil {
		if o.cmd[0] != "restore" {
			return err
		}
		p.say("%v", err)
		if err := p.rebuildState(); err != nil {
			return err
		}
	}
	if o.cmd[0] != "run" {
		if isNew {
			return errors.New("Globe Server was never started on this computer")
		}
		p.tidy()
		_, err := p.command(strings.Join(o.cmd, " "), nil)
		return err
	}
	if p.State.Format > stateFormat { // an older program was started by hand: let the installed one do it
		lock.Close()
		return p.handOver(p.path("app", p.State.App, exeName("Globe-Server")))
	}
	writeControl(p.path("control", "running.json"), running{os.Getpid(), o.service, p.State.App})
	defer os.Remove(p.path("control", "running.json"))
	p.tidy()
	go p.listen()
	if err := p.bringUp(isNew); err != nil {
		return err
	}
	if o.noRun {
		return nil
	}
	if p.kit != nil && p.kit.id() != p.State.App { // it did not go in, perhaps for lack of space
		p.later, p.laterAt = p.kit.id(), time.Now().Add(6*time.Hour)
	}
	p.clearIncoming()
	if p.Set.UpdateFrom != "" {
		go p.follow()
	}
	err = p.serve()
	if p.next != "" {
		lock.Close()
		return p.handOver(p.next)
	}
	return err
}

// bringUp sets up a new home, or updates to the kit we were started from if it is newer.
func (p *Program) bringUp(isNew bool) error {
	if isNew {
		if p.kit == nil {
			return errors.New("the app folder is missing beside this program. Unzip the whole kit and start it from there")
		}
		if err := p.setup(p.ctx, p.kit, "", p.o.empty); err != nil {
			return err
		}
	} else if p.kit != nil && p.kit.id() != p.State.App {
		have, err := p.app(p.State.App)
		r := p.refused(p.kit)
		switch {
		case err == nil && p.kit.Made <= have.Made:
			p.say("This folder holds the older version %s. Version %s stays in use.", p.kit.Version, have.Version)
		case r != nil && !p.o.again:
			p.say("%s", r)
			p.say("Version %s stays in use. A newer kit is used by itself. To try this one again, type: again", versionOf(p.State.App))
		default:
			if err := p.update(p.ctx, p.kit); err != nil {
				if errors.Is(err, errStopped) {
					return err
				}
				p.say("THE UPDATE DID NOT WORK: %v", err)
				p.say("Nothing was lost. Version %s keeps running with its data as it was.", versionOf(p.State.App))
			}
		}
	}
	p.keepProgram()
	return nil
}

// keepProgram puts this program in the home as well, so that it can be started without the unzipped kit.
func (p *Program) keepProgram() {
	src := p.path("app", p.State.App, exeName("Globe-Server"))
	dst := p.path(exeName("Globe-Server"))
	if p.exe == dst || p.kit == nil || p.kit.id() != p.State.App {
		return
	}
	a, err := sumFile(src)
	if b, _ := sumFile(dst); err != nil || a == b {
		return
	}
	if err := copyFile(src, dst+".new", 0o755); err != nil {
		os.Remove(dst + ".new")
		return
	}
	os.Remove(dst + ".old")
	os.Rename(dst, dst+".old") // Windows can't replace a running program, but can rename it
	if err := os.Rename(dst+".new", dst); err != nil {
		os.Rename(dst+".old", dst)
	}
	os.Remove(dst + ".old")
}

var strangerRe = regexp.MustCompile(`TLS handshake error|_do_handshake|^mbedtls error`)
var joinedRe = regexp.MustCompile(`^\[[0-9:]+\] .+ joined$`)

// serve keeps both programs running until we are asked to stop.
func (p *Program) serve() error {
	crashes := []time.Time{}
	for {
		if err := p.waitForPorts(p.ctx, "Another program uses Globe's port. Close other Globe servers on this computer. I am waiting."); err != nil {
			return nil
		}
		k, err := p.app(p.State.App)
		if err != nil {
			return err
		}
		p.say("Starting Globe %s ...", k.Version)
		if a := p.Set.PublicAddress; a != "" {
			if o, err := exec.Command(k.backend(), "--data", p.data(p.State.Data, "backend"), "server", "address", "main", a).CombinedOutput(); err != nil {
				p.say("WARNING: the address %s could not be set: %s", a, strings.TrimSpace(string(o)))
			}
		}
		s, err := startServers(p.ctx, startOpts{set: p.data(p.State.Data), addr: p.Set.Backend, port: p.Set.GamePort, proxy: p.Set.TrustProxy, players: p.Set.MaxPlayers, kit: k, build: p.State.Build, onLine: p.heard})
		if err == nil {
			p.say("Globe %s is running. Players open the launcher and press Play. Type help for commands, stop to save and close.", k.Version)
			err = p.watch(s)
			if err == errAgain {
				continue
			}
		}
		if p.ctx.Err() != nil || err == nil {
			p.say("Saving and closing ...")
			if !s.stop() {
				p.say("WARNING: the game server did not close cleanly. The world is as it was at the last save.")
			}
			p.say("Globe is closed.")
			return nil
		}
		s.stop()
		p.say("PROBLEM: %v", err)
		problem := &Problem{}
		for _, c := range []*child{s.game, s.backend} {
			if c != nil && c.problem != nil {
				problem = c.problem
			}
		}
		now := time.Now()
		for len(crashes) > 0 && now.Sub(crashes[0]) > 10*time.Minute {
			crashes = crashes[1:]
		}
		crashes = append(crashes, now)
		select {
		case <-p.joined:
			p.played()
		default:
		}
		canReturn := false
		if p.State.Prev != nil && !p.State.Played {
			to, err := p.app(p.State.Prev.App)
			canReturn = err == nil && p.wayBack(to) == nil
		}
		switch {
		case problem.Code == "damaged":
			if err := p.rescue(p.ctx); err != nil {
				return err
			}
			crashes = nil
		case canReturn && problem.Code != "no_access" && (len(crashes) >= 3 || problem.Code == "newer" || problem.Code == "content" || problem.Code == "upgrade"):
			if err := p.goBack(p.ctx, "the new version kept stopping ("+err.Error()+")"); err != nil {
				return err
			}
			crashes = nil
		case problem.Code == "newer" || problem.Code == "content" || problem.Code == "upgrade":
			return err
		default:
			wait := min(time.Second<<len(crashes), time.Minute)
			if len(crashes) == 4 && p.State.Prev != nil {
				p.say("It keeps stopping. Type return to go back to %s. What players did since the update would then only be in a backup.", versionOf(p.State.Prev.App))
			}
			p.say("Starting again in %d seconds.", int(wait.Seconds()))
			for t := time.After(wait); t != nil; {
				select {
				case <-p.ctx.Done():
					return nil
				case <-t:
					t = nil
				case f := <-p.found: // perhaps it repairs what is wrong
					p.next = f.exe
					p.say("Updating to version %s now.", versionOf(f.id))
					return nil
				case r := <-p.lines:
					p.answer(r, nil)
				}
			}
		}
	}
}

// heard gets every line the two programs print.
func (p *Program) heard(from, l string) {
	if from == "backend" {
		if strings.Contains(l, " ERROR ") || strings.HasPrefix(l, "Error:") {
			p.say("backend: %s", l)
		} else {
			p.quiet("backend: %s", l)
		}
		return
	}
	if strangerRe.MatchString(l) {
		return // anybody on the internet can send something to the port, and must not fill the log with it
	}
	p.say("%s", l)
	if joinedRe.MatchString(l) {
		select {
		case p.joined <- struct{}{}:
		default:
		}
	}
}

var errAgain = errors.New("start again")

// watch waits for something to happen while both programs run. nil means stop.
func (p *Program) watch(s *servers) error {
	tick := time.NewTicker(minute)
	defer tick.Stop()
	often := time.NewTicker(5 * time.Second)
	defer often.Stop()
	p.silent = 0
	p.backupIfDue()
	for {
		select {
		case <-p.ctx.Done():
			return nil
		case <-s.game.done:
			if s.game.err == nil { // an admin closed it from inside the game
				return nil
			}
			return errors.New(s.game.why())
		case <-s.backend.done:
			return errors.New(s.backend.why())
		case <-tick.C:
			if who := p.hangs(s); who != "" {
				return errors.New("the " + who + " does not answer any more")
			}
			p.backupIfDue()
		case f := <-p.found:
			p.comes(f)
		case <-often.C:
			if p.updateNow(s) {
				return nil
			}
		case <-p.joined:
			p.played()
		case r := <-p.lines:
			if p.answer(r, s) {
				return errAgain
			}
		}
	}
}

// hangs names the program that runs but has not answered for three checks in a row, a minute apart. The game server
// writes to the backend every 15 seconds. A computer that slept is given the same time to come back.
func (p *Program) hangs(s *servers) string {
	who := ""
	if !healthy(p.Set.Backend) {
		who = "backend"
	} else if db, err := openDB(filepath.Join(p.data(p.State.Data), "backend", accountsDB), "rw"); err == nil {
		var last int64
		if db.QueryRow(`SELECT max(last_heartbeat) FROM servers`).Scan(&last) == nil && time.Now().Unix()-last > 60 { // it writes every 15
			who = "game server"
		}
		db.Close()
	}
	if who == "" {
		p.silent = 0
	} else if p.silent++; p.silent >= 3 {
		return who
	}
	return ""
}

func (p *Program) backupIfDue() {
	last, tested := time.Time{}, time.Time{}
	for _, b := range backups(p.path("backups")) {
		if b.At.After(last) {
			last = b.At
		}
		if b.Tested && b.At.After(tested) {
			tested = b.At
		}
	}
	age := time.Since(last)
	if age < backupEvery || (!p.active && !p.online() && age < testEvery) {
		return
	}
	b, err := p.backup(p.ctx, "auto", time.Since(tested) > testEvery)
	if err != nil {
		if p.ctx.Err() == nil {
			p.say("WARNING: the backup did not work: %v", err)
		}
		return
	}
	p.active = false
	p.quiet("Backup %s, tested %v", b.name, b.Tested)
}

// online asks the accounts, where the game server reports how many are playing.
func (p *Program) online() bool {
	db, err := openDB(filepath.Join(p.data(p.State.Data), "backend", accountsDB), "rw")
	if err != nil {
		return true
	}
	defer db.Close()
	var n int
	return db.QueryRow(`SELECT coalesce(sum(players),0) FROM servers`).Scan(&n) != nil || n > 0
}

// played remembers that someone joined. From then on the program never goes back to an earlier version by itself.
func (p *Program) played() {
	p.active = true
	if !p.State.Played {
		p.State.Played = true
		if err := p.save(); err != nil {
			p.say("WARNING: %v", err)
		}
	}
}

// answer runs a typed line and reports whether the programs were stopped for it and have to start again.
func (p *Program) answer(r request, s *servers) (again bool) {
	if r.reply != nil {
		p.log.listen(true)
	}
	again, err := p.command(r.line, s)
	if errors.Is(err, errStopped) {
		p.say("Stopped before that was done. Nothing was changed.")
	} else if err != nil {
		p.say("That did not work: %v", err)
	}
	if r.reply != nil {
		r.reply <- p.log.listen(false)
	}
	return again
}

// command runs one of our own commands. Everything else goes to the game server.
func (p *Program) command(line string, s *servers) (again bool, err error) {
	word, rest, _ := strings.Cut(strings.TrimSpace(line), " ")
	rest = strings.Trim(strings.TrimSpace(rest), `"`)
	// These replace the data, so both programs have to be stopped.
	stopped := func(f func() error) (bool, error) {
		if s != nil {
			p.say("Saving and stopping for a moment ...")
			s.stop()
		}
		return s != nil, f()
	}
	switch strings.ToLower(word) {
	case "":
	case "stop":
		if p.end != nil {
			p.end()
		}
	case "status":
		p.status()
	case "update":
		if p.Set.UpdateFrom == "" {
			return false, errors.New("this server has no place to look for updates, see update_from in README.md")
		}
		if s == nil {
			return false, errors.New("Globe isn't running right now. Once it runs, it looks for new versions by itself")
		}
		if p.coming != nil && rest == "now" {
			p.coming.at = time.Now()
			p.say("Version %s goes in now.", versionOf(p.coming.id))
			break
		}
		if p.coming != nil {
			p.say("Version %s is ready and goes in within %d minutes. To do it at once, type: update now", versionOf(p.coming.id), int(time.Until(p.coming.at)/minute)+1)
			break
		}
		select {
		case p.askLook <- struct{}{}:
		default:
		}
		p.say("Looking for a new version. If there is one, it goes in by itself. The state is in: status")
	case "backup":
		b, err := p.backup(p.ctx, "asked", true)
		if err != nil {
			return false, err
		}
		p.say("Backup %s written, restored to a test folder and checked.", b.name)
	case "backups":
		for _, b := range backups(p.path("backups")) {
			p.say("  %s   Globe %s, accounts: %d, blocks: %d", b.name, versionOf(b.App), b.Counts["accounts.players"], b.Counts["world.blocks"])
		}
		p.say("They are in %s. To use one, type: restore <name>", p.path("backups"))
	case "restore":
		if rest == "" {
			return stopped(func() error { return p.rescue(p.ctx) })
		}
		for _, b := range backups(p.path("backups")) {
			if b.name == rest {
				return stopped(func() error { return p.restore(p.ctx, b) })
			}
		}
		return false, errors.New("there is no such backup. Type backups to see them")
	case "return":
		if p.State.Prev == nil {
			return false, errors.New("there is no earlier version to return to")
		}
		return stopped(func() error { return p.goBack(p.ctx, "you went back to the version before it") })
	case "again":
		if p.kit == nil || p.kit.id() == p.State.App {
			return false, errors.New("there is no other version in the folder this was started from")
		}
		return stopped(func() error { return p.update(p.ctx, p.kit) })
	case "import":
		if rest == "" {
			return false, errors.New("name the folder of the old kit: import <folder>")
		}
		return stopped(func() error { return p.importOld(p.ctx, rest) })
	case "user", "server":
		k, err := p.app(p.State.App)
		if err != nil {
			return false, err
		}
		o, _ := exec.Command(k.backend(), append([]string{"--data", p.data(p.State.Data, "backend"), strings.ToLower(word)}, strings.Fields(rest)...)...).CombinedOutput()
		p.say("%s", strings.TrimSpace(string(o)))
	default:
		if s == nil {
			return false, fmt.Errorf("the game server isn't running, so it can't take %q", line)
		}
		if strings.ToLower(word) == "help" {
			p.say("Globe Server: status, backup, backups, restore [name], return, import <folder>, user promote <name>, stop")
			p.say("The game server:")
		}
		_, err := io.WriteString(s.game.in, line+"\n")
		return false, err
	}
	return false, nil
}

func (p *Program) status() {
	p.say("Globe %s since %s. Everything is in %s", versionOf(p.State.App), p.State.Changed.Local().Format("Jan 2, 15:04"), p.dir)
	if all := backups(p.path("backups")); len(all) > 0 {
		p.say("Backups: %d, the newest from %s.", len(all), all[0].At.Local().Format("Jan 2, 15:04"))
	} else {
		p.say("Backups: none yet.")
	}
	if p.State.Prev != nil {
		p.say("Before that: %s. Type return to go back to it.", versionOf(p.State.Prev.App))
	}
	if p.coming != nil {
		p.say("Version %s is ready and goes in within %d minutes.", versionOf(p.coming.id), int(time.Until(p.coming.at)/minute)+1)
	} else if p.Set.UpdateFrom != "" {
		p.say("New versions go in by themselves.")
	}
	for _, r := range p.State.Refused {
		p.say("%s", &r)
	}
	if free, err := freeSpace(p.dir); err == nil {
		p.say("Free disk space: %s.", mb(free))
	}
}

// rebuildState makes a new state.json for a home that lost it, so that a backup can be restored.
func (p *Program) rebuildState() error {
	es, _ := os.ReadDir(p.path("app"))
	var newest *Kit
	for _, e := range es {
		if k, err := p.app(e.Name()); err == nil && !strings.HasPrefix(e.Name(), "new-") && (newest == nil || k.Made > newest.Made) {
			newest = k
		}
	}
	gens, _ := filepath.Glob(p.path("data", "g-*"))
	if newest == nil || len(gens) == 0 {
		return errors.New("start the newest kit instead")
	}
	build := 0
	for _, b := range backups(p.path("backups")) {
		build = max(build, b.Build)
	}
	for _, g := range gens[:len(gens)-1] { // nobody knows any more what they are, so keep them out of the way of tidy
		if err := os.MkdirAll(p.path("set-aside"), 0o700); err != nil {
			return err
		}
		if err := os.Rename(g, p.path("set-aside", filepath.Base(g))); err != nil {
			return err
		}
	}
	p.State = State{Data: filepath.Base(gens[len(gens)-1]), App: newest.id(), Build: build + 100, Played: true}
	return nil
}

// ---------------------------------------------------------------- one running program per home

type running struct {
	Pid     int    `json:"pid"`
	Service bool   `json:"service"`
	App     string `json:"app"`
}
type ask struct {
	Do    string `json:"do"` // leave, take or line
	Exe   string `json:"exe,omitempty"`
	Line  string `json:"line,omitempty"`
	Again bool   `json:"again,omitempty"`
}

func (p *Program) lock() (*os.File, bool, error) {
	f, err := os.OpenFile(p.path("lock"), os.O_RDWR|os.O_CREATE, 0o600)
	if err != nil {
		return nil, false, err
	}
	ok, err := tryLock(f)
	if !ok || err != nil {
		f.Close()
		return nil, false, err
	}
	return f, true, nil
}

func writeControl(path string, v any) error {
	b, _ := json.Marshal(v)
	return writeAtomic(path, b)
}

// takeOver is for a second start. A newer kit gets the first one to leave. No lock means there is nothing left to do.
func (p *Program) takeOver() (*os.File, error) {
	var r running
	readJSON(p.path("control", "running.json"), &r)
	p.load()
	if p.kit == nil || p.kit.id() == p.State.App {
		fmt.Println("Globe Server is already running.")
		return nil, nil
	}
	if have, err := p.app(p.State.App); err == nil && have.Made >= p.kit.Made {
		fmt.Printf("Globe Server is already running with the newer version %s.\n", have.Version)
		return nil, nil
	}
	if ref := p.refused(p.kit); ref != nil && !p.o.again {
		fmt.Printf("%s\nVersion %s keeps running.\n", ref, versionOf(p.State.App))
		return nil, nil
	}
	if r.Service {
		return nil, p.followService()
	}
	fmt.Println("Closing the Globe Server that is running, to update it ...")
	if err := writeControl(p.path("control", "ask.json"), ask{Do: "leave"}); err != nil {
		return nil, err
	}
	for range 360 {
		time.Sleep(500 * time.Millisecond)
		if f, ok, err := p.lock(); ok || err != nil {
			return f, err
		}
	}
	return nil, errors.New("the running Globe Server did not close. Close its window and start this again")
}

// followService lets the running service become the new version, and shows its log until that is done.
func (p *Program) followService() error {
	size := int64(0)
	if i, err := os.Stat(p.path("server.log")); err == nil {
		size = i.Size()
	}
	if err := writeControl(p.path("control", "ask.json"), ask{Do: "take", Exe: p.exe, Again: p.o.again}); err != nil {
		return err
	}
	fmt.Println("The Globe service is updating itself ...")
	for range 1800 {
		time.Sleep(time.Second)
		if f, err := os.Open(p.path("server.log")); err == nil {
			f.Seek(size, io.SeekStart)
			b, _ := io.ReadAll(f)
			f.Close()
			size += int64(len(b))
			os.Stdout.Write(b)
		}
		var s State
		if readJSON(p.path("state.json"), &s) == nil {
			if s.App == p.kit.id() {
				fmt.Printf("The service now runs version %s.\n", p.kit.Version)
				return nil
			}
			for _, r := range s.Refused {
				if r.App == p.kit.id() && time.Since(r.At) < 30*time.Minute && r.Why != "" {
					return fmt.Errorf("version %s did not work, so the service keeps version %s: %s", p.kit.Version, versionOf(s.App), r.Why)
				}
			}
		}
	}
	return errors.New("no answer from the service")
}

// askRunning passes a command to the program that is running and prints its answer.
func (p *Program) askRunning(line string) error {
	answer := p.path("control", "answer.txt")
	os.Remove(answer)
	if err := writeControl(p.path("control", "ask.json"), ask{Do: "line", Line: line}); err != nil {
		return err
	}
	for range 3600 {
		time.Sleep(200 * time.Millisecond)
		if b, err := os.ReadFile(answer); err == nil {
			os.Remove(answer)
			fmt.Print(string(b))
			return nil
		}
	}
	return errors.New("no answer from the running Globe Server")
}

// listen takes lines from the window and requests from other starts of this program.
func (p *Program) listen() {
	if !p.o.service {
		go func() {
			in := bufio.NewScanner(os.Stdin)
			for in.Scan() {
				if strings.EqualFold(strings.TrimSpace(in.Text()), "stop") {
					p.end() // also in the middle of an update, which then changes nothing
					return
				}
				p.lines <- request{line: in.Text()}
			}
		}()
	}
	path := p.path("control", "ask.json")
	os.Remove(path)
	for p.ctx.Err() == nil {
		time.Sleep(300 * time.Millisecond)
		var a ask
		if readJSON(path, &a) != nil {
			continue
		}
		os.Remove(path)
		switch a.Do {
		case "leave":
			p.say("A newer version was started and takes over.")
			p.end()
		case "take":
			p.next = a.Exe
			p.o.again = a.Again
			p.end()
		case "line":
			if strings.EqualFold(a.Line, "stop") {
				writeAtomic(p.path("control", "answer.txt"), []byte("Saving and closing.\n"))
				p.end()
				return
			}
			r := request{a.Line, make(chan string, 1)}
			p.lines <- r
			writeAtomic(p.path("control", "answer.txt"), []byte(<-r.reply))
		}
	}
}

func (p *Program) handOver(exe string) error {
	args := []string{"run", "--home", p.dir}
	if p.o.service {
		args = append(args, "--service")
	}
	if p.o.again {
		args = append(args, "--again")
	}
	err := become(exe, args)
	if p.next == "" { // Windows: run it inside our window
		c := exec.Command(exe, args...)
		c.Stdin, c.Stdout, c.Stderr = os.Stdin, os.Stdout, os.Stderr
		return c.Run()
	}
	return err
}

// ---------------------------------------------------------------- update <file>

func (p *Program) updateFrom(from string) error {
	dir := from
	if i, err := os.Stat(from); err != nil {
		return err
	} else if !i.IsDir() {
		if es, err := os.ReadDir(p.path("incoming")); err == nil { // left by an update that was cut off
			for _, e := range es {
				if i, err := e.Info(); err == nil && time.Since(i.ModTime()) > 2*time.Hour {
					os.RemoveAll(p.path("incoming", e.Name()))
				}
			}
		}
		dir = p.path("incoming", time.Now().UTC().Format("20060102-150405"))
		if err := os.MkdirAll(dir, 0o700); err != nil {
			return err
		}
		fmt.Println("Unpacking", filepath.Base(from), "...")
		if err := unpackKit(from, dir); err != nil {
			os.RemoveAll(dir)
			return fmt.Errorf("%s can't be unpacked: %w", filepath.Base(from), err)
		}
		defer os.RemoveAll(dir) // the new version has copied what it needs by the time it answers
	}
	found, _ := filepath.Glob(filepath.Join(dir, "*", "app", "app.json"))
	if _, err := os.Stat(filepath.Join(dir, "app", "app.json")); err == nil {
		found = []string{filepath.Join(dir, "app", "app.json")}
	}
	if len(found) != 1 {
		return fmt.Errorf("%s is not a Globe Server kit", from)
	}
	exe := filepath.Join(filepath.Dir(filepath.Dir(found[0])), exeName("Globe-Server"))
	args := []string{"run", "--home", p.dir}
	for on, f := range map[string]bool{"--again": p.o.again, "--no-run": p.o.noRun, "--service": p.o.service, "--empty": p.o.empty} {
		if f {
			args = append(args, on)
		}
	}
	c := exec.Command(exe, args...)
	c.Stdin, c.Stdout, c.Stderr = os.Stdin, os.Stdout, os.Stderr
	sig := make(chan os.Signal, 4)
	watchSignals(sig) // the child gets Ctrl+C too and decides
	if err := c.Run(); err != nil {
		return errors.New("the update was not done, see above")
	}
	return nil
}

func unpackKit(file, dir string) error {
	put := func(name string, folder bool, mode os.FileMode, r io.Reader) error {
		name = filepath.FromSlash(strings.TrimSuffix(name, "/"))
		if !filepath.IsLocal(name) {
			return fmt.Errorf("it has a file outside its folder: %s", name)
		}
		to := filepath.Join(dir, name)
		if folder {
			return os.MkdirAll(to, 0o700)
		}
		if err := os.MkdirAll(filepath.Dir(to), 0o700); err != nil {
			return err
		}
		if b := filepath.Base(to); b == "Globe-Server" || b == "globe-backend" {
			mode |= 0o700
		}
		f, err := os.OpenFile(to, os.O_WRONLY|os.O_CREATE|os.O_EXCL, mode.Perm()|0o600)
		if err != nil {
			return err
		}
		_, err = io.Copy(f, r)
		return errors.Join(err, f.Close())
	}
	if strings.HasSuffix(strings.ToLower(file), ".zip") {
		z, err := zip.OpenReader(file)
		if err != nil {
			return err
		}
		defer z.Close()
		for _, f := range z.File {
			if !f.Mode().IsDir() && !f.Mode().IsRegular() {
				return fmt.Errorf("it has a link: %s", f.Name)
			}
			r, err := f.Open()
			if err != nil {
				return err
			}
			err = put(f.Name, f.Mode().IsDir(), f.Mode(), r)
			r.Close()
			if err != nil {
				return err
			}
		}
		return nil
	}
	f, err := os.Open(file)
	if err != nil {
		return err
	}
	defer f.Close()
	g, err := gzip.NewReader(f)
	if err != nil {
		return err
	}
	t := tar.NewReader(g)
	for {
		e, err := t.Next()
		if err == io.EOF {
			return nil
		}
		if err != nil {
			return err
		}
		if e.Typeflag != tar.TypeDir && e.Typeflag != tar.TypeReg {
			return fmt.Errorf("it has a link: %s", e.Name)
		}
		if err := put(e.Name, e.Typeflag == tar.TypeDir, os.FileMode(e.Mode), t); err != nil {
			return err
		}
	}
}
