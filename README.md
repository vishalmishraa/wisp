[![Wisp floating above a checklist, playing an animated mountain sunset](docs/wisp.webp)](https://github.com/vishalmishraa/wisp/releases/latest/download/Wisp-demo.mp4)

# Wisp

**186 KB app · 84 KB DMG download** · [v0.2.0](https://github.com/vishalmishraa/wisp/releases/tag/v0.2.0)

Watch a tutorial over your editor, dim the video, and click through it to keep typing. Wisp is an open-source video player for **Apple Silicon Macs running macOS 13 or later**.

[**Download Wisp for Mac**](https://github.com/vishalmishraa/wisp/releases/latest/download/Wisp.dmg) · [Guided installer](https://github.com/vishalmishraa/wisp/releases/latest/download/Wisp.pkg) · [ZIP](https://github.com/vishalmishraa/wisp/releases/latest/download/Wisp.zip) · [22-second demo](https://github.com/vishalmishraa/wisp/releases/latest/download/Wisp-demo.mp4)

[![macOS build](https://github.com/vishalmishraa/wisp/actions/workflows/macos.yml/badge.svg?branch=main)](https://github.com/vishalmishraa/wisp/actions/workflows/macos.yml)
[![Latest release](https://img.shields.io/github/v/release/vishalmishraa/wisp?color=3c8068)](https://github.com/vishalmishraa/wisp/releases/latest)
[![MIT license](https://img.shields.io/badge/license-MIT-3c8068)](LICENSE)

## Get started

1. Open **Wisp.dmg**, drag Wisp to **Applications**, then eject the disk image. If you prefer a guided installation, open **Wisp.pkg** instead.
2. Drop a movie onto Wisp or press **⌘V** to paste a link.
3. Press **⌘P** to float the video. Drag the top grip to move it, resize from the edges, or double-click the grip to return.

> **About this build**  
> Wisp is ad-hoc signed and sandboxed. The installers are unsigned and the release is not notarized. macOS may block downloaded copies. Review [Apple’s guidance](https://support.apple.com/en-us/102445) or [build locally](#build-locally). Checksums are available with [each release](https://github.com/vishalmishraa/wisp/releases).

## Work underneath the video

![Animated preview of switching to PiP, reducing opacity and ticking off items behind the video](docs/preview.webp)

Move the pointer over the mini-player to reveal the controls.

- **Adjust opacity.** Click the half-filled circle. Drag between 20% and 100%, then click the checkmark. Wisp remembers the setting for PiP and keeps the main window opaque.
- **Click through.** Click the cursor icon. Clicks, dragging and scrolling now reach the window behind the video.
- **Get the controls back.** Press **⌃⌥⌘P**, click the Wisp menu bar icon, or choose **Restore PiP Controls** in Wisp’s Dock menu. The shortcut is global while PiP is open if available. Leaving PiP turns click-through off.

The floating window follows you across Spaces. System overlays and higher-level windows can still appear above it.

## What plays

| Source | How to open it |
| --- | --- |
| Local video | Drop a movie or press **⌘O**. H.264 MP4 and compatible MOV files work well. |
| Direct stream | Paste an HTTPS media URL, including an HLS playlist such as a `.m3u8` link. |
| YouTube | Paste a watch, Shorts, live, embed or youtu.be link. Start times are supported. |

Playback depends on the Mac’s built-in codecs. Wisp cannot play every web page, DRM service or video with embedding disabled. YouTube has its own controls. Wisp places its buttons above the embedded player.

## Shortcuts

| Action | Keys |
| --- | --- |
| Open file · Open link · Paste | ⌘O · ⌘L · ⌘V |
| Toggle Picture in Picture | P or ⌘P |
| Smaller · Larger | ⌘− · ⌘= |
| Decrease · Increase · Reset opacity | ⌘[ · ⌘] · ⌘0 |
| Toggle click-through in PiP | ⌃⌥⌘P |
| Full screen | F or ⌘F |
| Play or pause | Space or K |
| Seek 5 seconds · 30 seconds | ← or → · hold Shift |
| Adjust volume · Mute | ↑ or ↓ · M |
| Leave the current mode · Close video | Esc · ⌘W |

## How it stays small

The published v0.2.0 app bundle totals **186,249 bytes** before compression. Its [DMG](https://github.com/vishalmishraa/wisp/releases/download/v0.2.0/Wisp.dmg) is 84 KB, the PKG is 78 KB and the ZIP is 75 KB. Sizes are rounded to the nearest 1,000 bytes.

Rust handles links, keyboard commands, playback limits and window placement. The release binary uses Rust core. The Objective-C bridge uses AppKit, AVKit and WebKit, so Wisp ships without its own codecs or browser runtime. There are no third-party Rust crates.

The App Sandbox allows read-only access to user-selected files and outbound network connections. Wisp has no analytics or history database. Direct streams contact their hosts. YouTube playback uses an ephemeral WebKit session and sends the video ID and start time to YouTube.

## Build locally

Use a recent stable Rust toolchain with the 2024 edition and Xcode command line tools with the macOS 15 SDK or newer.

```sh
git clone https://github.com/vishalmishraa/wisp.git
cd wisp
scripts/cargo test --locked
scripts/build
open dist/Wisp.app
```

Run `scripts/package` after building to generate both installers. It verifies the disk image checksum and compares the extracted package with the built app.

## Contribute

[Report a bug](https://github.com/vishalmishraa/wisp/issues/new) with your macOS version, Mac model, Wisp version, steps to reproduce and the media format. Please remove private file names, signed URLs and access tokens. For code changes, run `scripts/cargo fmt --check` and the tests before opening a pull request.

Pull requests and pushes to main run the [macOS workflow](https://github.com/vishalmishraa/wisp/actions/workflows/macos.yml). Successful builds include downloadable installers, a ZIP, the demo and SHA-256 checksums. Maintainers can follow the [release guide](RELEASING.md) to publish a version.

[MIT license](LICENSE) · Built by [Vishal Mishra](https://github.com/vishalmishraa).
