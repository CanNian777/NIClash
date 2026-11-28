<div align="center">

<img src=".github/assets/logo.png" alt="NIClash" width="96">

# NIClash

An **iOS / macOS 26 Liquid Glass** multi-platform proxy client for **Windows** and **Android**, powered by the Clash.Meta (mihomo) core — clean, open-source, and ad-free.

[简体中文](README.md) · **English**

[![Release](https://img.shields.io/github/v/release/CanNian777/NIClash?style=flat-square&label=release&color=007AFF)](https://github.com/CanNian777/NIClash/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/CanNian777/NIClash/total?style=flat-square&logo=github)](https://github.com/CanNian777/NIClash/releases)
[![License](https://img.shields.io/github/license/CanNian777/NIClash?style=flat-square)](LICENSE)

[Download](#download) · [Changelog](CHANGELOG.md) · [Usage](#usage) · [Build from source](#build-from-source)

</div>

---

## Features

- **iOS / macOS 26 Liquid Glass Design**: Continuous superellipse corners, layered translucent glass cards, ambient aurora backdrop, circular specular power orb, luminous capsule meters, recessed mode segmented control, light/dark themes, and Windows 11 Mica translucency.
- **Redesigned Desktop Workspace (Windows)**: Replaces the legacy desktop grid with a floating Liquid Glass sidebar (brand header + live throughput & one-tap power dock) and an asymmetric dual-stage dashboard — Left Command & Proxy Groups Stage paired with Right Telemetry & Connections Workspace — plus 4-state tray icons (Idle / Active / TUN / Safe Mode) and a custom glass title bar.
- **mihomo (Clash.Meta) Core**: Full support for Rule / Global / Direct routing, System Proxy & TUN takeover, proxy groups, latency testing, per-app proxy (Access Control), rule overrides, and script extensions.
- **Customizable Mobile Dashboard (Android)**: Ships with a clean 4-card default layout (Status, Outbound Mode, Network Speed, Current Profile) and full drag-and-drop editing synchronized 1:1 with the dashboard view.
- **Flexible Profile Management**: Import via subscription URL, QR code, local file, custom builder, or `niclash://` deep links (also compatible with `clash://`, `clashmeta://`, and `flclash://`).
- **Live Observability**: Inspect active connections, requests, DNS queries, and logs; back up and restore via WebDAV or local archives.
- **In-App Self-Update**: Fetches releases directly from [CanNian777/NIClash](https://github.com/CanNian777/NIClash/releases) with SHA-256 verification on both Windows installer builds and Android.
- **Open-Source & Private**: Licensed under GPL-3.0 with zero telemetry or ads.

## Download

Download the latest release from [GitHub Releases](https://github.com/CanNian777/NIClash/releases/latest):

| Platform | Asset | Notes |
| --- | --- | --- |
| Windows (`x64` Installer) | `NIClash-<version>-windows-amd64-setup.exe` | Recommended: Start Menu shortcuts, URL scheme handler, and in-app auto-update |
| Windows (`x64` Portable) | `NIClash-<version>-windows-amd64-portable.zip` | Extract and run without installation |
| Android (`arm64-v8a`) | `NIClash-<version>-android-arm64.apk` | For modern 64-bit ARM Android phones and tablets |
| Checksums | `NIClash-<version>-SHA256SUMS` | SHA-256 integrity manifest |

Existing NIClash installs (Windows installer / Android) can upgrade directly inside the app via **Tools → About → Check for updates**.

## Usage

### Import a Subscription via URL Scheme

```text
niclash://install-config?url=<URL-encoded subscription URL>
```

`clash://`, `clashmeta://`, and `flclash://` are also supported.

### Android Automation

Trigger proxy control from Tasker, MacroDroid, or `adb`:

```text
io.niclash.proxy.action.START
io.niclash.proxy.action.STOP
io.niclash.proxy.action.TOGGLE
```

```bash
adb shell am start -a io.niclash.proxy.action.TOGGLE
```

## Build from Source

Requires [Flutter](https://docs.flutter.dev/get-started/install) `3.50.1`, [Go](https://go.dev/dl/) `1.27+`, [Rust](https://rustup.rs/) (`x86_64-pc-windows-msvc` / `aarch64-linux-android`), and LLVM (`LIBCLANG_PATH`).
- **Windows**: Visual Studio 2022 C++ Build Tools + Windows SDK; [Inno Setup 6](https://jrsoftware.org/isinfo.php) for `.exe` installer packaging.
- **Android**: JDK `17` and Android SDK/NDK.

```bash
git clone https://github.com/CanNian777/NIClash.git
cd NIClash
flutter pub get

# Build Windows Release
flutter build windows --release --dart-define=APP_ENV=stable

# Build Android ARM64 Release
flutter build apk --release --split-per-abi --target-platform android-arm64 --dart-define=APP_ENV=stable
```

## Feedback

If you have any questions or issues, please contact [cannian984@gmail.com](mailto:cannian984@gmail.com).

## License & Acknowledgments

- Released under the [GPL-3.0 License](LICENSE).
- Powered by the [mihomo (Clash.Meta)](https://github.com/MetaCubeX/mihomo) core.
- NIClash is a local proxy client tool only and does not provide any proxy servers, nodes, or subscription services.
