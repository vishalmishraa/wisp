# Wisp

Wisp is a small video player for Apple Silicon Macs running macOS 13 or later.

## Install

Quit Wisp first if it is running. Choose one installer.

- **Wisp.dmg** — Open the disk image and drag Wisp to the Applications shortcut. Eject the Wisp volume and open Wisp from Applications.
- **Wisp.pkg** — Open the package, follow the Installer prompts, and authorize installation in Applications. Open Wisp from there.

For a local build you can also open **dist/Wisp.app** directly. No Rust toolchain or separate playback engine is required.

The app is locally ad-hoc signed with the hardened runtime and App Sandbox. The installers are unsigned and the release has not been notarized. macOS may block downloaded copies. See [Apple’s guidance on opening Mac apps](https://support.apple.com/en-us/102445). For public distribution, sign with the appropriate Developer ID certificates and notarize the release.

## Playback

Drop a movie onto the home screen, choose **Open File**, or paste a link with **⌘V**. For direct playback, use HTTPS URLs pointing to media such as an MP4 or an HLS playlist. Wisp also accepts individual YouTube watch, Shorts, live, embed and youtu.be links, including start times.

File and direct stream support depends on the codecs available through AVFoundation. H.264 MP4 and compatible MOV files are good starting points. Arbitrary web pages, DRM services and YouTube videos that disallow embedding may not play. Wisp only sends YouTube video IDs and start times to the embedded player. The player connects to YouTube through an ephemeral WebKit session. Other direct streams connect to their respective hosts. Wisp has no analytics or history database.

| Action | Shortcut |
| --- | --- |
| Open a file or link | ⌘O or ⌘L |
| Toggle Picture in Picture | P or ⌘P |
| Resize PiP | ⌘= or ⌘− |
| Decrease or increase PiP opacity | ⌘[ or ⌘] |
| Restore full opacity | ⌘0 |
| Toggle click-through while PiP is open | ⌃⌥⌘P |
| Toggle full screen | F or ⌘F |
| Leave PiP or full screen, then close video | Esc |
| Close video | ⌘W |
| Play or pause | Space or K |
| Seek 5 seconds, or 30 with Shift | ← or → |
| Adjust volume or mute | ↑ or ↓, M |

Move the pointer over the video for playback controls. YouTube provides its own playback controls and shortcuts. In PiP, drag the gray grip to move the window. Double-click the grip to return. Resize with the edges or the minus and plus buttons. PiP uses a floating panel across Spaces. System overlays and higher-level windows can still appear above it.

### Floating controls

Move the pointer over the mini-player to reveal the controls. Click the half-filled circle and adjust opacity from 20% to 100%. Use the curved arrow to reset, then click the checkmark or press Esc. Wisp remembers the percentage. The main window stays fully opaque.

Click the cursor icon to let clicks, scrolling and dragging reach the app behind the mini-player. To restore interaction, click the temporary Wisp icon in the macOS menu bar or choose **Restore PiP Controls** from Wisp’s Dock menu. **⌃⌥⌘P** also works from other apps while PiP is open if the shortcut is available. Leaving PiP turns off click-through.

Native video fills the mini-player. For YouTube, Wisp keeps its controls above the embedded player on a transparent background.

## Build and test

Install a stable Rust toolchain supporting edition 2024 and the Xcode command line tools with a macOS 15 SDK or newer. The wrapper prefers a project-local installation in `.tools/rust` when present. No third-party crates, browser runtime or codecs are bundled.

```sh
scripts/cargo test
scripts/build
scripts/package
open dist/Wisp.app
```

The build produces the app and **dist/Wisp.zip**. The packaging step creates **dist/Wisp.dmg** and **dist/Wisp.pkg** from that same app, verifies the disk image checksum and compares the extracted package contents with the app. Only the app is needed to run Wisp. The ignored development toolchain and Cargo build artifacts are separate.

Rust handles source validation, YouTube parsing, keyboard actions, seek and volume limits, and floating-window geometry. The release binary uses Rust core without the standard runtime. The Objective-C bridge in `macos/` owns the AppKit windows, AVPlayerView, and WKWebView. A single media view moves between the main window and PiP.

For a playback smoke test, open a local MP4 and check pause, seek, PiP resizing and restoration. Open an HTTPS HLS playlist and check that its playhead advances. Open an embeddable YouTube link and switch to PiP. Finally, verify that a plain HTTP link is refused before loading.
