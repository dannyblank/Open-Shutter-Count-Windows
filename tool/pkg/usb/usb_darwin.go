//go:build darwin

package usb

import (
	"context"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"slices"

	"github.com/ebitengine/purego"
)

// The macOS half of the libusb backend in libusb.go: where libusb is found,
// its log callback, and how ptpcamerad, the system camera service, is asked
// to let go.

// bundledLibusbNames are looked for next to the executable first, so a copy
// of libusb shipped alongside the binary (see tool/mac/) works without Homebrew.
var bundledLibusbNames = []string{"libusb-1.0.dylib", "libusb-1.0.0.dylib"}

// libusbSearchPath is every place libusb is looked for, in order: beside the
// executable, then the system-wide candidates below.
func libusbSearchPath() []string {
	var paths []string

	if exe, err := os.Executable(); err == nil {
		if resolved, err := filepath.EvalSymlinks(exe); err == nil {
			exe = resolved
		}

		for _, name := range bundledLibusbNames {
			paths = append(paths, filepath.Join(filepath.Dir(exe), name))
		}
	}

	return append(paths, libusbCandidates...)
}

// libusbCandidates are searched in order. The first entry lets dyld apply its
// own search rules; the rest cover Homebrew on Apple silicon, Homebrew on
// Intel, and MacPorts.
var libusbCandidates = []string{
	"libusb-1.0.0.dylib",
	"/opt/homebrew/lib/libusb-1.0.0.dylib",
	"/usr/local/lib/libusb-1.0.0.dylib",
	"/opt/local/lib/libusb-1.0.0.dylib",
	"libusb-1.0.dylib",
}

// openLibusb dlopens the first libusb found on the search path.
func openLibusb() (uintptr, error) {
	var err error

	for _, candidate := range libusbSearchPath() {
		var handle uintptr
		if handle, err = purego.Dlopen(candidate, purego.RTLD_NOW|purego.RTLD_GLOBAL); err == nil {
			return handle, nil
		}
	}

	return 0, fmt.Errorf("libusb-1.0 could not be loaded (%w); install it with: brew install libusb", err)
}

// logCallback makes a.logged into libusb's log callback.
func logCallback(a *libusbAPI) uintptr { return purego.NewCallback(a.logged) }

// platformError has nothing to add on macOS: libusb's own codes say it all.
func platformError(_ int32) error { return nil }

// releaseSystemCameraDaemon stops ptpcamerad, the macOS daemon that claims
// cameras as soon as they appear and stops anything else opening them.
//
// It asks with SIGTERM, which ptpcamerad can ignore: on macOS 26.6.2 it kept
// the camera (issue #34). With force it sends SIGKILL instead, which it can't.
func releaseSystemCameraDaemon(ctx context.Context, force bool) error {
	args := []string{"ptpcamerad"}
	if force {
		args = []string{"-9", "ptpcamerad"}
	}

	return exec.CommandContext(ctx, "killall", args...).Run()
}

// deviceOwners asks ioreg which processes have the device open, leaving out
// this one: libusb may have the device open even when claiming it failed.
func deviceOwners(ctx context.Context, info DeviceInfo) ([]Owner, string, error) {
	out, err := exec.CommandContext(ctx, "ioreg", "-r", "-c", "IOUSBHostDevice", "-l", "-w0").Output()
	if err != nil {
		return nil, "", fmt.Errorf("running ioreg: %w", err)
	}

	owners, block := ParseIORegOwners(string(out), info.VendorID, info.ProductID)

	return slices.DeleteFunc(owners, func(o Owner) bool { return o.PID == os.Getpid() }), block, nil
}
