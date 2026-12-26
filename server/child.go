package main

import (
	"bufio"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"time"
)

// Problem is what the game server or the backend says when it can't use its data (GLOBE-ERROR).
type Problem struct {
	Code    string `json:"code"`
	Message string `json:"message"`
}

type child struct {
	name    string
	cmd     *exec.Cmd
	in      io.WriteCloser
	done    chan struct{}
	err     error
	problem *Problem
}

// start runs a program whose output goes to onLine. When we end for whatever reason its input closes, and it saves and ends too.
func start(name, exe string, args, env []string, onLine func(string)) (*child, error) {
	c := &child{name: name, cmd: exec.Command(exe, args...), done: make(chan struct{})}
	c.cmd.Dir = filepath.Dir(exe)
	c.cmd.Env = append(os.Environ(), env...)
	apart(c.cmd)
	r, w, err := os.Pipe()
	if err != nil {
		return nil, err
	}
	c.cmd.Stdout, c.cmd.Stderr = w, w
	if c.in, err = c.cmd.StdinPipe(); err == nil {
		err = c.cmd.Start()
	}
	w.Close()
	if err != nil {
		r.Close()
		return nil, fmt.Errorf("start the %s: %w", name, err)
	}
	read := make(chan struct{})
	go func() {
		defer close(read)
		b := bufio.NewReader(r)
		for {
			l, err := b.ReadString('\n')
			if l = strings.TrimRight(l, "\r\n"); l != "" {
				if j, ok := strings.CutPrefix(l, "GLOBE-ERROR "); ok {
					c.problem = &Problem{}
					json.Unmarshal([]byte(j), c.problem)
				} else {
					onLine(l)
				}
			}
			if err != nil {
				return
			}
		}
	}()
	go func() {
		c.err = c.cmd.Wait()
		select { // the last lines
		case <-read:
		case <-time.After(2 * time.Second):
		}
		r.Close()
		close(c.done)
	}()
	return c, nil
}

func (c *child) running() bool {
	select {
	case <-c.done:
		return false
	default:
		return true
	}
}

// stop lets the program save and end by itself. Returns false if it had to be killed or ended badly.
func (c *child) stop(patience time.Duration) bool {
	if c == nil {
		return true
	}
	c.in.Close()
	select {
	case <-c.done:
		return c.err == nil
	case <-time.After(patience):
		c.cmd.Process.Kill()
		<-c.done
		return false
	}
}

func (c *child) why() string {
	if c.problem != nil {
		return c.problem.Message
	}
	if c.err != nil {
		return "the " + c.name + " ended by itself (" + c.err.Error() + ")"
	}
	return "the " + c.name + " ended by itself"
}

// Pair of running programs.
type servers struct{ backend, game *child }

func (s *servers) stop() bool {
	g := s.game.stop(60 * time.Second) // the world first, it may still tell the backend something
	return s.backend.stop(20*time.Second) && g
}

type startOpts struct {
	set, addr string
	port      int
	kit       *Kit
	onLine    func(from, line string)
	proxy     bool
	build     int
}

func startServers(ctx context.Context, o startOpts) (*servers, error) {
	s := &servers{}
	fail := func(err error) (*servers, error) { s.stop(); return s, err }
	backend := filepath.Join(o.set, "backend")
	args := []string{"--data", backend, "serve", "--managed", "--addr", o.addr}
	if o.proxy {
		args = append(args, "--trust-proxy")
	}
	var err error
	if s.backend, err = start("backend", o.kit.backend(), args, nil, func(l string) { o.onLine("backend", l) }); err != nil {
		return fail(err)
	}
	if err := waitFor(ctx, s.backend, 30*time.Second, func() bool { return healthy(o.addr) }); err != nil {
		return fail(err)
	}
	key, err := os.ReadFile(filepath.Join(backend, serverKey))
	if err != nil {
		return fail(err)
	}
	ready := make(chan struct{})
	opened := false
	args = []string{"--headless", "--", "--server", "--managed", "--port", fmt.Sprint(o.port), "--data", filepath.Join(o.set, "world")}
	env := []string{"GLOBE_BACKEND_URL=http://" + o.addr, "GLOBE_SERVER_KEY=" + strings.TrimSpace(string(key)), fmt.Sprintf("GLOBE_BUILD=%d", o.build)}
	s.game, err = start("game server", o.kit.game(), args, env, func(l string) {
		if !opened && strings.Contains(l, " ready on port ") {
			opened = true
			close(ready)
		}
		o.onLine("game", l)
	})
	if err != nil {
		return fail(err)
	}
	isReady := func() bool {
		select {
		case <-ready:
			return true
		default:
			return false
		}
	}
	if err := waitFor(ctx, s.game, 5*time.Minute, isReady); err != nil {
		return fail(err)
	}
	return s, nil
}

var errStopped = errors.New("stopped")

func waitFor(ctx context.Context, c *child, long time.Duration, ok func() bool) error {
	end := time.After(long)
	for !ok() {
		select {
		case <-ctx.Done():
			return errStopped
		case <-c.done:
			if ok() {
				return nil
			}
			return errors.New(c.why())
		case <-end:
			return fmt.Errorf("the %s did not get ready", c.name)
		case <-time.After(50 * time.Millisecond):
		}
	}
	return nil
}

func healthy(addr string) bool {
	c := http.Client{Timeout: 2 * time.Second, Transport: &http.Transport{Proxy: nil, DisableKeepAlives: true}}
	r, err := c.Get("http://" + local(addr) + "/v1/health")
	if err != nil {
		return false
	}
	defer r.Body.Close()
	return r.StatusCode == 200
}

// local turns an address to listen on, such as ":8787", into one to connect to.
func local(addr string) string {
	h, p, err := net.SplitHostPort(addr)
	if err == nil && (h == "" || h == "0.0.0.0" || h == "::") {
		return net.JoinHostPort("127.0.0.1", p)
	}
	return addr
}

func freeTCP() (string, error) {
	l, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		return "", err
	}
	defer l.Close()
	return l.Addr().String(), nil
}
func freeUDP() (int, error) {
	l, err := net.ListenPacket("udp", ":0")
	if err != nil {
		return 0, err
	}
	defer l.Close()
	return l.LocalAddr().(*net.UDPAddr).Port, nil
}

// portsFree tells which of our two ports another program is using.
func portsFree(addr string, port int) error {
	l, err := net.Listen("tcp", addr)
	if err != nil {
		return fmt.Errorf("port %s is in use", addr)
	}
	l.Close()
	u, err := net.ListenPacket("udp", fmt.Sprintf(":%d", port))
	if err != nil {
		return fmt.Errorf("port %d is in use", port)
	}
	return u.Close()
}

// Checked is the answer of a program's own check (GLOBE-CHECK).
type Checked struct {
	OK      bool           `json:"ok"`
	Code    string         `json:"code"`
	Message string         `json:"message"`
	Format  int            `json:"format"`
	Raw     map[string]any `json:"counts"`
	Notes   []string       `json:"notes"`
	Key     bool           `json:"key"`
}

func runCheck(ctx context.Context, exe string, args ...string) (*Checked, error) {
	out := &Checked{}
	found := false
	tail := []string{}
	c, err := start("check", exe, args, nil, func(l string) {
		if j, ok := strings.CutPrefix(l, "GLOBE-CHECK "); ok {
			found = json.Unmarshal([]byte(j), out) == nil
		} else if tail = append(tail, l); len(tail) > 8 {
			tail = tail[1:]
		}
	})
	if err != nil {
		return nil, err
	}
	select {
	case <-c.done:
	case <-ctx.Done():
		c.cmd.Process.Kill()
		<-c.done
		return nil, errStopped
	case <-time.After(20 * time.Minute):
		c.cmd.Process.Kill()
		<-c.done
		return nil, errors.New("the check took too long")
	}
	if !found {
		return nil, fmt.Errorf("the check ended without an answer: %s", strings.Join(tail, " / "))
	}
	return out, nil
}

// checkSet lets a version open, update and read a complete set of player data.
func checkSet(ctx context.Context, k *Kit, set string) (Counts, []string, error) {
	out, notes := Counts{}, []string{}
	add := func(prefix string, m map[string]any) {
		for n, v := range m {
			switch v := v.(type) {
			case float64:
				out[prefix+n] = int64(v)
			case map[string]any:
				for x, y := range v {
					if f, ok := y.(float64); ok {
						out[prefix+n+"."+x] = int64(f)
					}
				}
			}
		}
	}
	b := filepath.Join(set, "backend")
	c, err := runCheck(ctx, k.backend(), "--data", b, "check")
	if err != nil {
		return nil, nil, err
	}
	if !c.OK {
		return nil, nil, &DataProblem{"accounts", Problem{c.Code, c.Message}}
	}
	add("accounts.", c.Raw)
	delete(out, "accounts.sessions")
	if !c.Key { // for example accounts copied without the file beside them
		if o, err := exec.CommandContext(ctx, k.backend(), "--data", b, "server", "save-new-key", "main").CombinedOutput(); err != nil {
			return nil, nil, fmt.Errorf("make a key for the game server: %s", o)
		}
		notes = append(notes, "Made a new key for the game server.")
	}
	w := filepath.Join(set, "world")
	if _, err := os.Stat(filepath.Join(w, worldDB)); err == nil {
		c, err := runCheck(ctx, k.game(), "--headless", "--", "--check", "--data", w)
		if err != nil {
			return nil, nil, err
		}
		if !c.OK {
			return nil, nil, &DataProblem{"world", Problem{c.Code, c.Message}}
		}
		add("world.", c.Raw)
		delete(out, "world.kept_differs")
		notes = append(notes, c.Notes...)
	}
	return out, notes, nil
}

// DataProblem says which part of the data a version refused, and why.
type DataProblem struct {
	Part string
	Problem
}

func (p *DataProblem) Error() string { return p.Message }
