package main

import (
	"errors"
	"os"
	"os/exec"
	"os/signal"
	"syscall"
	"unsafe"

	"golang.org/x/sys/windows"
)

func freeSpace(dir string) (int64, error) {
	p, err := windows.UTF16PtrFromString(dir)
	if err != nil {
		return 0, err
	}
	var free uint64
	err = windows.GetDiskFreeSpaceEx(p, &free, nil, nil)
	return int64(free), err
}

func tryLock(f *os.File) (bool, error) {
	err := windows.LockFileEx(windows.Handle(f.Fd()), windows.LOCKFILE_EXCLUSIVE_LOCK|windows.LOCKFILE_FAIL_IMMEDIATELY, 0, 1, 0, &windows.Overlapped{})
	if errors.Is(err, windows.ERROR_LOCK_VIOLATION) || errors.Is(err, windows.ERROR_IO_PENDING) {
		return false, nil
	}
	return err == nil, err
}

func syncDir(string) error { return nil } // Windows has no such thing; renames are journaled

// apart gives the child no window, so closing ours or Ctrl+C doesn't reach it: we stop it ourselves, in the right order.
func apart(c *exec.Cmd) {
	c.SysProcAttr = &syscall.SysProcAttr{HideWindow: true, CreationFlags: windows.CREATE_NO_WINDOW}
}

// Closing the window arrives as SIGTERM. Windows then gives us about five seconds. If that is too short, the game
// server still finishes saving by itself, because its input closes.
func watchSignals(ch chan os.Signal) { signal.Notify(ch, os.Interrupt, syscall.SIGTERM) }

func become(string, []string) error {
	return errors.New("not possible on Windows")
}

// ownWindow tells whether the window was opened just for us by a double click and will vanish when we end.
func ownWindow() bool {
	var ids [2]uint32
	n, _, _ := windows.NewLazySystemDLL("kernel32.dll").NewProc("GetConsoleProcessList").Call(uintptr(unsafe.Pointer(&ids[0])), 2)
	return n == 1
}

// noFreeze turns off selecting text with the mouse, because Windows halts a program whose window has a selection.
func noFreeze() {
	in := windows.Handle(os.Stdin.Fd())
	var m uint32
	if windows.GetConsoleMode(in, &m) == nil {
		windows.SetConsoleMode(in, m&^windows.ENABLE_QUICK_EDIT_MODE|windows.ENABLE_EXTENDED_FLAGS)
	}
}

// bindUDP tries a port, or any free one for 0, and gives it back. Go's own UDP needs something Wine lacks, where we test.
func bindUDP(port int) (int, error) {
	var d windows.WSAData
	if err := windows.WSAStartup(0x202, &d); err != nil {
		return 0, err
	}
	defer windows.WSACleanup()
	s, err := windows.Socket(windows.AF_INET, windows.SOCK_DGRAM, 0)
	if err != nil {
		return 0, err
	}
	defer windows.Closesocket(s)
	if err := windows.Bind(s, &windows.SockaddrInet4{Port: port}); err != nil {
		return 0, err
	}
	a, err := windows.Getsockname(s)
	if err != nil {
		return 0, err
	}
	return a.(*windows.SockaddrInet4).Port, nil
}
