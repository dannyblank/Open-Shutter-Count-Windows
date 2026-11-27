# Open Shutter Count for Windows

Reads a Canon camera's shutter count over USB, on 64-bit Windows 10 or 11.

This is an unofficial Windows port of
[Open Shutter Count](https://github.com/DigitalN/Open-Shutter-Count) by DigitalN,
which is a Mac app. It uses the same camera code as the Mac version. It only
**reads** from the camera and never sends commands that write to it.

> **Tested on one camera only: the Canon EOS R7.**
> On Windows, this port has only been run on a Canon EOS R7. Its result was
> checked against
> [Canon R Shutter Checker](https://4eloveek.github.io/canon-r-shutter-checker/),
> which reads the frame counter from a photo file instead of from the camera.
> The two tools gave a similar total shutter count. Other cameras on the
> upstream project's tested list (R3, R5 Mark II, R6 Mark II, R8, 5D Mark IV)
> should work, because the camera code is the same, but nobody has tried them
> on Windows yet. If you try one, please open an issue and say whether it
> worked.

<img width="955" height="479" alt="image" src="https://github.com/user-attachments/assets/dc6825d3-7545-4056-8085-fdc6bda7aee0" />


## Download

Everything you need is in [`tool/windows/`](tool/windows):

| File | What it is |
|---|---|
| `Read Shutter Count.bat` | Double-click this to read the camera |
| `openshuttercount.exe` | The tool itself (version 0.5.8) |
| `libusb-1.0.dll` | libusb 1.0.30, which the tool uses for USB. Keep it next to the .exe |
| `libusb-1.0.30.tar.bz2` | libusb's source code (LGPL-2.1). You don't need it to run anything |

Keep all four files in the same folder.

---

## Step 1: Switch the camera to the WinUSB driver (one-time)

By default, Windows uses its own photo-import (MTP) driver for a Canon camera,
and this tool can't talk to the camera through that driver. You have to switch
the camera to the **WinUSB** driver once, using
[Zadig](https://zadig.akeo.ie). Zadig is a small, free tool from the author of
Rufus.

**Changing the driver only affects this camera model on this PC.** You can
switch it back at any time (see Step 3).

1. Set the camera up as described in Step 2 below: USB connection set to
   **Photo Import/Remote Control**, Wi-Fi and Bluetooth off, a card in.
   Connect it straight to the PC with a data cable and switch it on.
2. Download Zadig from [zadig.akeo.ie](https://zadig.akeo.ie) and run it. Click
   **Yes** if Windows asks whether to allow it to make changes.
3. In the menu, click **Options** and tick **List All Devices**.
4. In the drop-down, choose your camera. It is listed by name, for example
   **Canon EOS R7**.
   - **Check the USB ID box. The first part must read `04A9`**, which is
     Canon's ID. If you pick the wrong device, Zadig will replace the driver
     of something else, such as your mouse or keyboard.
5. Look at the **Driver** row. The left side shows the current driver (often
   `usbccgp` or `WUDFWpdMtp`, or it may be blank). Use the small arrows on the
   right side until it says **WinUSB**.
6. Click **Replace Driver** (or **Install Driver**). This can take a minute or
   two. Wait for the message that it worked.
7. Close Zadig. Unplug the camera and plug it back in.

**While the camera is on WinUSB,** File Explorer, Windows Photos and Canon EOS
Utility **won't** see it. To copy photos, use a card reader, or switch the
driver back (Step 3).

---

## Step 2: Read the shutter count

1. On the camera:
   - **MENU › Setup (wrench) › Choose USB connection app › Photo
     Import/Remote Control**
   - Wi-Fi and Bluetooth **off**
   - A memory card in, and the camera switched **on**
2. Plug it straight into the PC with a **data** cable, not through a USB hub.
3. Close EOS Utility, Lightroom, Windows Photos and any other camera app,
   including any running in the system tray.
4. Double-click **`Read Shutter Count.bat`** and answer `y` when it asks
   whether the camera is set up.

Windows may show **"Windows protected your PC"** (SmartScreen), because the
tool isn't code-signed. Click **More info**, then **Run anyway**.

From a terminal (PowerShell or Command Prompt, in the same folder):

```
openshuttercount.exe read            read the count
openshuttercount.exe read --json     the result as JSON
openshuttercount.exe list            show what's connected
openshuttercount.exe --help          everything else
```

### What the numbers mean

R-series cameras store their counters in thousands, so the result is a
range, such as *15,001 to 16,000*. Where the camera reports them, you get
**mechanical** and **electronic** shutter counts separately. Only the
mechanical count reflects wear on the shutter.

If you compare the result with
[Canon R Shutter Checker](https://4eloveek.github.io/canon-r-shutter-checker/),
compare it with this tool's **total**, not the mechanical count. That checker
reports one shared frame count that includes electronic and EFCS shutter use,
and says itself that it isn't a measure of mechanical shutter wear. It also
needs an original, unedited JPEG or CR3 straight from the camera.

---

## Step 3: Switch the driver back (uninstall and delete WinUSB)

Do this when you're finished, so File Explorer, Windows Photos and EOS Utility
can see the camera again.

1. Connect the camera and switch it on.
2. Right-click the **Start** button and choose **Device Manager**.
3. Expand **Universal Serial Bus devices**. Your camera (for example
   **Canon EOS R7**) is listed there while it uses WinUSB.
   - If you can't find it, click **View › Show hidden devices**.
4. Right-click the camera and choose **Uninstall device**.
5. In the dialog, **tick the box** to remove the driver:
   - Windows 11: **Attempt to remove the driver for this device**
   - Windows 10: **Delete the driver software for this device**
<img width="539" height="263" alt="image" src="https://github.com/user-attachments/assets/8b7a08bd-d63d-405a-a39f-f1fbecf0cbca" />

6. Click **Uninstall**.
7. Unplug the camera, wait a few seconds, and plug it back in. Windows installs
   its own driver again. The camera should now appear under **Portable
   Devices** in Device Manager and show up in File Explorer.

### If the camera still comes back as WinUSB

That means Zadig's driver package is still in Windows' driver store. Delete
it by hand:

1. Unplug the camera.
2. Right-click **Start** and choose **Terminal (Admin)** (on Windows 10:
   **Windows PowerShell (Admin)**).
3. List the installed driver packages:

   ```
   pnputil /enum-drivers
   ```

4. Look for an entry whose **Provider Name** is **`libwdi`** and whose
   **Original Name** mentions your camera. Zadig creates these. Note its
   **Published Name**, for example `oem42.inf`.
5. Delete it, using the name you noted:

   ```
   pnputil /delete-driver oem42.inf /uninstall
   ```

6. Plug the camera back in. Windows will use its own driver.

Only delete entries with the provider `libwdi`. Other `oem…inf` packages
belong to other devices.

---

## If it doesn't work

- **"Windows is using its own camera driver"**: do Step 1.
- **"Another program has the camera open"**: close every camera app,
  including any in the system tray, then unplug and reconnect the camera.
- **"no camera found"**: check that the cable is a data cable, Wi-Fi is off,
  and the camera is on. Try a USB 2 port.
- **"libusb-1.0.dll could not be loaded"**: keep the .dll in the same folder
  as the .exe.

If the camera shows **Err 70** or freezes, switch it off, take the battery out
for a few seconds, and put it back. Upstream's notes only describe this
happening with malformed factory commands, which this tool doesn't send.
Please report it if it happens.

## Source code and building

The Windows port's source code is in this repository, next to the Mac code
it shares. The .exe is built from exactly this code.

| File | What it does |
|---|---|
| [`tool/pkg/usb/libusb.go`](tool/pkg/usb/libusb.go) | Talks to the camera over USB through libusb. Shared by the Mac and Windows builds |
| [`tool/pkg/usb/usb_windows.go`](tool/pkg/usb/usb_windows.go) | The Windows part: loads `libusb-1.0.dll` from the .exe's folder, and spots a camera that doesn't have the WinUSB driver yet |
| [`tool/pkg/usb/usb_darwin.go`](tool/pkg/usb/usb_darwin.go) | The Mac part. Reworked to share `libusb.go` with Windows, but not tested on a Mac in this fork. Mac users should use the [original app](https://github.com/DigitalN/Open-Shutter-Count) |
| [`tool/internal/cmd/utils.go`](tool/internal/cmd/utils.go) | The Windows error messages and what to do about them |
| [`tool/windows/build.sh`](tool/windows/build.sh) | Builds the Windows files |

To rebuild, run `bash tool/windows/build.sh` on macOS or Linux with
[Go](https://go.dev/dl/) installed (on Windows, use WSL). It uses Go 1.27.0,
the version the upstream project pins. It builds `openshuttercount.exe`,
downloads libusb's official Windows build and source, checks both against
pinned SHA-256 hashes, and puts everything in `tool/windows/`. It also makes a
release zip in `tool/windows/dist/`.

## Mac

For the Mac app, use the original project:
[DigitalN/Open-Shutter-Count](https://github.com/DigitalN/Open-Shutter-Count).
Its README is kept here as [docs/README-mac.md](docs/README-mac.md).

## Credit

All of the camera protocol work is from
[Open Shutter Count](https://github.com/DigitalN/Open-Shutter-Count) by
DigitalN, which started from Maxime Visonneau's openshuttercounter. Earlier
work is credited in [docs/PROTOCOL.md](docs/PROTOCOL.md#prior-work). USB access
on Windows uses [libusb](https://libusb.info) (LGPL-2.1). The WinUSB driver is
installed with [Zadig](https://zadig.akeo.ie). Bundled components and their
licenses are listed in [THIRD-PARTY-NOTICES](docs/THIRD-PARTY-NOTICES).

## License

Copyright (C) 2026 DigitalN, and the contributors to this Windows port.

This is free software, under the GNU General Public License, version 3 or (at
your option) any later version, the same as the original. It comes with **no
warranty**: you use it, and change your camera's driver, at your own risk. See
[LICENSE](LICENSE).
