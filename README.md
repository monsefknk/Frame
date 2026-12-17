# Frame — turn raw App Store screenshots into framed marketing images, from the command line

[![CI](https://github.com/monsefknk/Frame/actions/workflows/ci.yml/badge.svg)](https://github.com/monsefknk/Frame/actions/workflows/ci.yml)
![Swift 6](https://img.shields.io/badge/Swift-6-orange)
![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue)
![License: MIT](https://img.shields.io/badge/license-MIT-green)

Give Frame your screenshots and a caption. It draws the device around each one (Dynamic Island, notch, home button or iPad, in black or silver), adds a gradient and a caption that sizes itself, and writes images App Store Connect accepts as they are: the right pixel size, and no alpha channel to get the upload rejected. The devices are drawn in code, so there's no artwork to download and nothing to license.

| | |
|---|---|
| ![iPhone screenshot in a black frame with a caption on a green gradient](screenshots/01-today.jpg) | ![iPhone screenshot in a silver frame running off the bottom edge](screenshots/02-plant.jpg) |

![iPad screenshot in landscape on a dark blue gradient](screenshots/03-ipad.jpg)

<sub>The app in these images is made up. `swift Examples/make-samples.swift` renders its screens at real App Store sizes.</sub>

<!-- GIF placeholder: a folder of raw screenshots → `frame screens/ -c captions.txt` → the framed set -->

## Features

- **One small binary**, no dependencies: no Ruby, no ImageMagick, no device frames to download.
- **Devices drawn in code**: Dynamic Island and notch iPhones, home-button iPhones, and iPads with or without a home button. Choose black, silver or any colour for the band, or `--frame none` for rounded corners and a shadow. Landscape screenshots get a turned device.
- **Knows App Store sizes.** The device shape comes from the screenshot's pixel size, matched against App Store Connect's table of accepted sizes (iPhone Duo included).
- **Captions that fit.** The title shrinks until it fits, never breaks inside a word, and lines are balanced so no word sits alone.
- **Readable text**: white or near-black, chosen by WCAG contrast against your background, or set it with `--text-color`.
- **Upload-ready output**: the same size as the input (or `--size`), with no alpha channel, as PNG or JPEG.
- **`frame check`** catches wrong sizes and transparency before you upload, and exits with an error code so it can run in CI.
- **`frame sizes`** lists every accepted size and the devices it covers.
- **Batches**: a folder in, a folder out, captions from a text file.

## Install

With [Homebrew](https://brew.sh):

```bash
brew install monsefknk/tap/frame
```

Or download `frame-macos-universal.tar.gz` from the [latest release](https://github.com/monsefknk/Frame/releases/latest), then:

```bash
tar -xzf frame-macos-universal.tar.gz
sudo mv frame /usr/local/bin/
```

If macOS refuses to run it (it isn't notarized), clear the download flag with `xattr -d com.apple.quarantine /usr/local/bin/frame`. You can also [build from source](#build-from-source).

## Usage

```bash
# One screenshot, one caption
frame shot.png -t "Never forget to water again" -s "Sprout tells you which plants are thirsty" -b 34D399,065F46

# A whole folder, one caption per line, written to ./framed
frame screens/ -c captions.txt

# Silver device on a light background, running off the bottom edge
frame shot.png -t "Every plant on its own schedule" -b F5F5F4,D6D3D1 -f silver --bleed

# Check a folder before uploading
frame check framed/
```

A captions file has one line per screenshot, in file-name order:

```
# Title | Subtitle
Never forget to water again | Sprout tells you which plants are thirsty
Every plant on its own schedule
-
Your whole jungle at a glance | Rooms, reminders and history on iPad
```

`-` leaves a screenshot without a caption, and `\n` breaks a line.

| Option | |
|---|---|
| `-t`, `--title` | Caption (`\n` for a line break) |
| `-s`, `--subtitle` | A smaller line under the title |
| `-c`, `--captions <file>` | One `Title \| Subtitle` line per screenshot |
| `-b`, `--background <hex>` | A colour, or several for a top-to-bottom gradient: `4F46E5,1E1B4B` |
| `--text-color <hex>` | Default: white or black, whichever reads better |
| `-f`, `--frame <colour>` | `black` (default), `silver`, a hex colour, or `none` |
| `--style <shape>` | `island`, `notch`, `home`, `ipad`, `ipad-home` or `plain` (default: from the screenshot's size) |
| `--font <name>` | Font family or PostScript name (default: the system font, bold) |
| `--size <WxH>` | Output size (default: the screenshot's own size) |
| `--bleed` | Let the device run off the bottom edge |
| `--jpeg` | Write JPEG instead of PNG |
| `-o`, `--out <folder>` | Where to write (default: `./framed`) |

`frame check` prints one line per file:

```
✓ 01-today.png  1320×2868  iPhone · Dynamic Island (large)
✓ 03-ipad.png   2752×2064  iPad · 13-inch, landscape
✗ icon.png      1024×1024  not an App Store screenshot size
```

## How it works

Everything lives in **FrameKit**, a small Swift library on Core Graphics, Core Text and ImageIO:

- `AppStore.classes` lists each screenshot slot and every size Apple accepts for it.
- `DeviceStyle` holds each device's proportions as fractions of the screen's short side. It draws the body with its shadow, the band, the glass and the side buttons, then the screenshot clipped to the screen's corner radius, then the Dynamic Island, notch or home button on top. A landscape device is the same drawing turned a quarter.
- `FittedCaption` lays the caption out with Core Text. It shrinks the type 6% at a time until the text fits and the widest word fits on a line, then narrows the box for as long as the line count stays the same, which balances the lines.
- `Composer` renders into a bitmap with no alpha channel and encodes it with ImageIO.

```bash
swift test   # 14 tests: sizes, colours, captions, layout and rendered pixels
```

## Build from source

```bash
swift build -c release
sudo cp .build/release/frame /usr/local/bin/
```

Needs macOS 13 or later and Xcode 16 or later.

## Roadmap

- Per-screenshot backgrounds and colours in the captions file
- Background images, and one panorama spread across several screenshots
- A captions file per language, for localized sets
- Apple Watch and Mac screenshots

## Known limitations

- **macOS only.** Drawing uses Core Graphics and Core Text, which Linux doesn't have.
- The devices are clean drawings, not photographs of real hardware.
- The release binary isn't notarized; see [Install](#install) for the one-line fix.
- The size table follows Apple's [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/screenshot-specifications/) page as of December 2026. Apple changes which sizes are required, so check that page before a release.

## Contributing

Bug reports and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md). New device shapes should come with a layout test and an example image.

## License

MIT © Monsef Kounka
