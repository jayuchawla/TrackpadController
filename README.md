# Trackpad Controller

<p align="center">
  <img src="docs/image.png"
       alt="Trackpad Controller gesture map"
       width="750">
</p>

A lightweight macOS menu-bar utility that turns trackpad edge gestures into system controls.

## Gestures

| Trackpad Edge | Gesture | Action |
|---|---|---|
| Left | Vertical movement | Adjust screen brightness |
| Right | Vertical movement | Adjust system volume |
| Bottom | Horizontal movement | Seek video backward or forward |
| Top | Touch | Show Desktop |

## Features

- Native Swift macOS application.
- Runs as a menu-bar utility without a Dock icon.
- Edge-based gesture controls.
- Video seeking support for VLC and supported browsers.
- Lightweight application with no complicated configuration.

## Installation

1. Download `TrackpadController-1.0.0-arm64.dmg` from the GitHub Releases page.
2. Open the downloaded DMG.
3. Drag Trackpad Controller into Applications.
4. Launch the application.

### First launch

This application is currently unsigned and not notarized by Apple.

If macOS blocks the application, use Finder to right-click the app and select Open. Follow the prompts to approve launching it.

### Permissions

Depending on your macOS configuration, the application may require:

- Input Monitoring: to detect trackpad gestures.
- Accessibility: to perform certain system actions.

You can review these permissions under:

System Settings → Privacy & Security.

## Compatibility

- macOS 13 or later.
- Apple Silicon (arm64) release build.

The application uses low-level, undocumented macOS multitouch APIs. Future macOS updates may change or break this functionality.

## Building from source

Requirements:
- macOS
- Xcode Command Line Tools
- Swift 6.2 or compatible toolchain

Clone the repository:

```bash
git clone https://github.com/jayuchawla/TrackpadController.git
cd TrackpadController
