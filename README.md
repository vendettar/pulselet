# Pulselet

Apple Silicon Mac 菜单栏资源监视器。Rust 后台采集，SwiftUI 原生界面，中文布局，无遥测。目标系统 macOS 13+。

```sh
brew install --cask vendettar/pulselet/pulselet
```

默认显示 CPU。点击查看 CPU、内存、GPU、下载、上传的 60 个采样点和启动盘容量。设置支持切换常驻指标、纯图标模式、登录启动和 1/2/5 秒刷新。选中的百分比指标达到 81% 时显示警告图标，磁盘可用空间低于 10 GB 时进度条变橙。

网络只统计 en 加数字的接口，按实际采样间隔计算。上下行曲线各自缩放，休眠超过 30 秒后重置速率。GPU 不可用时显示横线。磁盘用量基于 Data 卷。

首版使用本地临时签名，未公证。系统可能阻止首次启动。可在信任源码的前提下自行构建。

## 本机构建

需要 Apple Silicon、Rust 和带 macOS SDK 的 Swift 工具链。

```sh
cargo test --locked
bash build.sh
open target/Pulselet.app
```

## 致谢

基于 [Better Resource Monitor](https://github.com/alexx855/better-resource-monitor/tree/9ef1b551e439b74c4d2c239c84bca7770ef7b774) 的 macOS GPU 采集模块独立开发，保留 Alex Pedersen 的 MIT 许可。其余采样逻辑和界面独立实现。
