//go:build windows

package usb

import (
	"errors"
	"testing"

	"github.com/stretchr/testify/assert"
)

// A camera still on Windows' own driver is how libusb's Windows backend
// answers NOT_SUPPORTED or NOT_FOUND, and it has to come out as ErrNoDriver
// so the CLI can point at Zadig rather than say the camera is busy.
func TestPlatformErrorWindows(t *testing.T) {
	assert.ErrorIs(t, platformError(libusbErrorNotSupport), ErrNoDriver)
	assert.ErrorIs(t, platformError(libusbErrorNotFound), ErrNoDriver)
	assert.NoError(t, platformError(libusbErrorBusy))
	assert.NoError(t, platformError(libusbErrorTimeout))
	assert.False(t, errors.Is(platformError(libusbErrorAccess), ErrNoDriver))
}
