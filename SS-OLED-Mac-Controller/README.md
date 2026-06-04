# SS-OLED-Mac-Controller

**SteelSeries OLED Controller** is a native macOS menu bar app for SteelSeries OLED displays.

Using direct USB HID protocol, it does not require SteelSeries GG to be running or installed.

Small note: While this app should be compatible with all SteelSeries OLED displays, I've only tested this to work with GameDAC Gen 2. Be sure to open an issue though if there are issues with other displays.

## Features

- Direct USB HID display control with no SteelSeries GG dependency
- Lives in the menubar and most controls are there. Some more advanced controls can be found from the "Open Window"
- Support for Apex keyboard OLEDs, legacy GameDAC displays, and GameDAC Gen 2 / Nova-style 128x64 displays
- Clock, system stats, audio visualizer, static image, and animated GIF modes
- The audio visualizer has many options such as system stat overlay, 2 second delay for AirPlay devices, gain, animation attack and release controls.
- Image / GIF mode has options for zoom, contrast, invert, and dithering
- App Shortcuts actions for switching modes

## Supported Devices

The app targets SteelSeries OLED devices that expose compatible USB HID interfaces:

- Apex keyboard 128x40 OLED displays:
  - Apex 5
  - Apex 7 / Apex 7 TKL
  - Apex Pro / Apex Pro TKL
  - Apex Pro 2023 / Apex Pro TKL 2023
- Legacy 128x52 GameDAC displays:
  - GameDAC
  - Arctis Pro + GameDAC
- Nova / GameDAC Gen 2 128x64 displays:
  - GameDAC Gen 2
  - Arctis Nova Pro wireless devices

Device names reported by macOS can be generic or headset-family based. For example, a GameDAC Gen 2 may identify itself as `Arctis Nova Pro`; the app uses the HID interface capabilities rather than only the marketing name.

## How It Works

The direct USB implementation is based on the protocol approach used by [pozitronik/steelclock-go](https://github.com/pozitronik/steelclock-go).

- Apex-style displays use a `0x61` HID feature report with row-major MSB-packed pixels.
- Nova / GameDAC Gen 2-style displays use report ID `0x06`, command `0x93`, 64-pixel strips, and column-major LSB-packed pixels.
- Nova-style devices are selected by HID report capabilities, including the smaller feature report size used by some GameDAC Gen 2 interfaces.

No local GameSense server, SteelSeries GG install, or SteelSeries background process is needed.

## Display Modes

### Off

Clears the OLED once and stops sending frames.

### Clock

Shows a large `HH:mm` clock with an optional date line.

### System

Shows a clock plus system metrics:

- CPU usage
- GPU usage when macOS exposes it through accelerator statistics
- RAM usage using a macOS-style used-memory calculation

### Visualizer

Shows a 12-band audio visualizer from system audio or a selected microphone.

Controls include:

- Gain percentage
- Attack time in milliseconds
- Release time in milliseconds
- Optional 2 second AirPlay delay
- Optional CPU/GPU/RAM metric overlay
- Optional Unix-style CPU percentage display

The visualizer targets a fast 60 Hz display cadence and smooths bar motion with adjustable attack/release interpolation.

### Media

Displays a still image or animated GIF on the OLED.

Controls include:

- Contrast
- Zoom
- Invert
- Dithering

## App Shortcuts

The app exports App Shortcuts actions for:

- `Turn OLED Off`
- `Show Clock`
- `Show System`
- `Show Visualizer`
- `Show Media`

## Requirements

- macOS 13 or newer
- A supported SteelSeries OLED device connected over USB
- Screen Recording permission for system audio capture on macOS versions that require it
- Microphone permission when using microphone visualizer input

SteelSeries GG is not required. If GG or another process has exclusive access to the HID interface, quit that process and use `Reconnect` in this app.

## Build

Build the Swift package:

```bash
swift build
```

Build the standalone macOS app bundle:

```bash
scripts/build-app.sh
```

Output:

```bash
dist/SteelSeries OLED Controller.app
```

## Run

From source:

```bash
swift run
```

Or launch the built app bundle:

```bash
open "dist/SteelSeries OLED Controller.app"
```

The bundled app is an `LSUIElement` menu bar app, so it stays out of the Dock by default.

## Troubleshooting

### The app does not connect

- Make sure the device is connected over USB.
- Quit SteelSeries GG, SteelSeries Engine, or any app that might have opened the same HID interface.
- Click `Reconnect`.
- Unplug and replug the device if macOS keeps the old HID handle around.

### The device name looks wrong

macOS sometimes reports a USB interface using the headset/base-station family name instead of the exact product name. The app displays the HID product name, report sizes, and interface details in the endpoint description to make this easier to diagnose.

### Visualizer feels too jumpy or too slow

Use the visualizer `Attack` and `Release` fields:

- Lower attack values make bars rise faster.
- Higher attack values make rises softer.
- Lower release values make bars fall faster.
- Higher release values make bars glide down more slowly.

## Project Name

- Repository/package name: `SS-OLED-Mac-Controller`
- App name: `SteelSeries OLED Controller`
