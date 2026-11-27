//go:build windows

package usb

import (
	"context"
	"fmt"
	"os"
	"path/filepath"
	"syscall"

	"github.com/ebitengine/purego"
)

// The Windows half of the libusb backend in libusb.go.
//
// Windows gives a camera in Photo Import/Remote Control mode to its own MTP
// driver (WpdMtp), which libusb can't talk through. libusb needs the WinUSB
// driver on the camera instead, installed once with Zadig
// (https://zadig.akeo.ie). Until then the camera is listed but can't be
// opened, which platformError turns into ErrNoDriver so the CLI can say what
// to do. The swap is per device and undone from Device Manager.

// libusbDLL is the file name of libusb's Windows build.
const libusbDLL = "libusb-1.0.dll"

// openLibusb loads libusb-1.0.dll from the executable's own folder.
//
// Only that folder is tried, by full path, and never the DLL search path: a
// library of the same name dropped into the working directory or anywhere on
// PATH is not picked up instead of the one shipped with the tool.
func openLibusb() (uintptr, error) {
	exe, err := os.Executable()
	if err != nil {
		return 0, fmt.Errorf("finding the executable's folder to load %s: %w", libusbDLL, err)
	}

	if resolved, err := filepath.EvalSymlinks(exe); err == nil {
		exe = resolved
	}

	path := filepath.Join(filepath.Dir(exe), libusbDLL)

	dll, err := syscall.LoadDLL(path)
	if err != nil {
		return 0, fmt.Errorf("%s could not be loaded from %s (%w); keep it in the same folder as %s",
			libusbDLL, filepath.Dir(path), err, filepath.Base(exe))
	}

	return uintptr(dll.Handle), nil
}

// logCallback makes a.logged into libusb's log callback. Windows callbacks
// made by purego must return a pointer-sized value; libusb ignores it, since
// its callback returns void.
func logCallback(a *libusbAPI) uintptr {
	return purego.NewCallback(func(ctx uintptr, level int32, message *byte) uintptr {
		a.logged(ctx, level, message)

		return 0
	})
}

// platformError recognises the codes libusb's Windows backend returns for a
// camera that still has Windows' own driver rather than WinUSB.
func platformError(rc int32) error {
	switch rc {
	case libusbErrorNotSupport, libusbErrorNotFound:
		return ErrNoDriver
	default:
		return nil
	}
}

// releaseSystemCameraDaemon has nothing to stop on Windows: once the camera
// is on WinUSB, Windows' camera service doesn't hold it.
func releaseSystemCameraDaemon(_ context.Context, _ bool) error { return nil }

// deviceOwners can't tell which process has a device open on Windows.
func deviceOwners(_ context.Context, _ DeviceInfo) ([]Owner, string, error) { return nil, "", nil }
