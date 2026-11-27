<div align="center">

<img src="assets/images/icon.png?raw=true&v=1.0.6" alt="NIClash" width="96">

# NIClash

基于 Clash.Meta (mihomo) 内核打造的 **iOS 26 Liquid Glass（液态玻璃）** 质感代理客户端，开源、简洁、无广告。

**简体中文** · [English](README_en.md)

[![Release](https://img.shields.io/github/v/release/CanNian777/NIClash?style=flat-square&label=release&color=007AFF)](https://github.com/CanNian777/NIClash/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/CanNian777/NIClash/total?style=flat-square&logo=github)](https://github.com/CanNian777/NIClash/releases)
[![License](https://img.shields.io/github/license/CanNian777/NIClash?style=flat-square)](LICENSE)

[下载安装](#下载安装) · [更新日志](CHANGELOG.md) · [使用说明](#使用说明) · [源码构建](#源码构建)

</div>

---

## 核心特性

- **iOS 26 Liquid Glass 设计语言**：采用连续超椭圆圆角、多层通透液态玻璃卡片、环境光晕背景、圆形液态玻璃电源球、发光胶囊进度条与极简分段模式切换器，兼顾深浅双色主题。
- **mihomo (Clash.Meta) 内核**：完整支持规则 / 全局 / 直连模式切换、策略组与节点测速、分应用代理、规则覆写与脚本扩展。
- **可自定义首页仪表盘**：默认呈现主控状态、出站模式、实时网速与当前配置 4 张核心卡片，可在「编辑仪表盘」中自由拖拽排序或增删卡片（代理组、VPN、连接统计、内存等），普通页与编辑页 100% 同步。
- **订阅与配置管理**：支持链接导入、二维码扫描、本地文件、自定义配置、`niclash://`（并兼容 `clash://`、`clashmeta://`、`flclash://`）一键唤起导入。
- **实时观测与诊断**：内置实时连接、请求与 DNS 查询记录、日志过滤与导出，以及 WebDAV / 本地备份恢复。
- **应用内自动检查更新**：直连本仓库 [GitHub Releases](https://github.com/CanNian777/NIClash/releases)，自动校验 SHA-256 并在应用内一键下载安装。
- **完全开源无广告**：基于 GPL-3.0 协议发布，不收集、不上传任何订阅链接、节点配置或流量日志。

## 下载安装

前往 [GitHub Releases](https://github.com/CanNian777/NIClash/releases/latest) 下载最新正式版安装包：

| 平台 | 文件 | 说明 |
| --- | --- | --- |
| Android (`arm64-v8a`) | `NIClash-<version>-android-arm64.apk` | 适用于绝大多数现代安卓手机和平板 |
| SHA-256 校验 | `NIClash-<version>-SHA256SUMS` | 用于验证安装包完整性 |

已安装 NIClash 的设备，可在应用内前往 **「工具 → 关于 → 检查更新」** 直接在线升级。

## 使用说明

### 通过协议链接一键导入订阅

浏览器或第三方订阅页面打开如下格式的链接，即可直接唤起 NIClash 导入配置（同时兼容 `clash://`、`clashmeta://`、`flclash://`）：

```text
niclash://install-config?url=<经过 URL 编码的订阅链接>
```

### Android 自动化控制

可通过 Tasker、MacroDroid 或 `adb` 发送以下 Action 启动、停止或切换代理：

```text
io.niclash.proxy.action.START
io.niclash.proxy.action.STOP
io.niclash.proxy.action.TOGGLE
```

示例（通过 `adb` 切换代理开关）：

```bash
adb shell am start -a io.niclash.proxy.action.TOGGLE
```

## 源码构建

构建环境要求：[Flutter](https://docs.flutter.dev/get-started/install) `3.50.1`、[Go](https://go.dev/dl/) `1.27+`、[Rust](https://rustup.rs/)（含 `aarch64-linux-android` target）、JDK `17` 以及 Android SDK / NDK（Windows 下另需安装 LLVM 并配置 `LIBCLANG_PATH`）。

```bash
git clone https://github.com/CanNian777/NIClash.git
cd NIClash
flutter pub get
flutter build apk --release --target-platform android-arm64 --dart-define=APP_ENV=stable
```

构建过程中会自动交叉编译 Go mihomo 核心（`libclash.so`）与 Rust 原生库（`librust_api.so`）。

## 问题反馈

如遇到软件缺陷或有功能建议，请直接前往 [GitHub Issues](https://github.com/CanNian777/NIClash/issues) 提交反馈。

## 开源协议与致谢

- NIClash 采用 [GPL-3.0](LICENSE) 开源协议发布。
- 本项目基于 [mihomo (Clash.Meta)](https://github.com/MetaCubeX/mihomo) 内核及开源项目 [FlClash](https://github.com/chen08209/FlClash) 进行界面重构与功能定制。
- 本软件仅作为本地网络代理工具使用，不提供任何代理服务器、节点或订阅服务。
