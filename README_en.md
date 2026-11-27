<div align="center">

<img src="assets/images/icon.png?raw=true&v=1.0.6" alt="NIClash" width="96">

# NIClash

An **iOS 26 Liquid Glass** proxy client powered by the Clash.Meta (mihomo) core — clean, open-source, and ad-free.

[简体中文](README.md) · **English**

[![Release](https://img.shields.io/github/v/release/CanNian777/NIClash?style=flat-square&label=release&color=007AFF)](https://github.com/CanNian777/NIClash/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/CanNian777/NIClash/total?style=flat-square&logo=github)](https://github.com/CanNian777/NIClash/releases)
[![License](https://img.shields.io/github/license/CanNian777/NIClash?style=flat-square)](LICENSE)

[Download](#download) · [Changelog](CHANGELOG.md) · [Usage](#usage) · [Build from source](#build-from-source)

</div>

---

## Features

- **iOS 26 Liquid Glass UI**: Continuous superellipse corners, layered translucent glass cards, ambient glow backdrop, circular liquid-glass power toggle, luminous capsule meters, and refined light/dark themes.
- **mihomo (Clash.Meta) Core**: Full support for Rule / Global / Direct routing, proxy groups, latency testing, per-app proxy (Access Control), rule overrides, and script extensions.
- **Customizable Mobile Dashboard**: Ships with a clean 4-card default layout (Status, Outbound Mode, Network Speed, Current Profile) and full drag-and-drop editing synchronized 1:1 with the dashboard view.
- **Flexible Profile Management**: Import via subscription URL, QR code, local file, custom builder, or `niclash://` deep links (also compatible with `clash://`, `clashmeta://`, and `flclash://`).
- **Live Observability**: Inspect active connections, requests, DNS queries, and logs; back up and restore via WebDAV or local archives.
- **In-App Self-Update**: Fetches releases directly from [CanNian777/NIClash](https://github.com/CanNian777/NIClash/releases) with SHA-256 verification.
- **Open-Source & Private**: Licensed under GPL-3.0 with zero telemetry or ads.

## Download

Download the latest release from [GitHub Releases](https://github.com/CanNian777/NIClash/releases/latest):

| Platform | Asset | Notes |
| --- | --- | --- |
| Android (`arm64-v8a`) | `NIClash-<version>-android-arm64.apk` | For modern 64-bit ARM Android phones and tablets |
| Checksums | `NIClash-<version>-SHA256SUMS` | SHA-256 integrity manifest |

Existing NIClash installs can upgrade directly inside the app via **Tools → About → Check for updates**.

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

Requires [Flutter](https://docs.flutter.dev/get-started/install) `3.50.1`, [Go](https://go.dev/dl/) `1.27+`, [Rust](https://rustup.rs/) (with `aarch64-linux-android`), JDK `17`, and Android SDK/NDK (plus LLVM with `LIBCLANG_PATH` on Windows).

```bash
git clone https://github.com/CanNian777/NIClash.git
cd NIClash
flutter pub get
flutter build apk --release --target-platform android-arm64 --dart-define=APP_ENV=stable
```

## License & Acknowledgments

- Released under the [GPL-3.0 License](LICENSE).
- Built upon the [mihomo (Clash.Meta)](https://github.com/MetaCubeX/mihomo) core and derived from [FlClash](https://github.com/chen08209/FlClash).
- NIClash is a local proxy client tool only and does not provide any proxy servers, nodes, or subscription services.
