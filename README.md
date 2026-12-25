# Pulselet

Apple Silicon Mac 菜单栏资源监视器。Rust 后台采集，SwiftUI 原生界面，中文布局，无遥测。目标系统 macOS 13+。

```sh
brew install --cask vendettar/pulselet/pulselet
```

默认显示 CPU。可在面板中独立启用 CPU、内存、GPU 和网络，启用项各自显示在菜单栏。网络上下行合并为一个两行模块，上行在上、下行在下。点击可查看各指标 60 个采样点和启动盘容量。在面板上直接点击 1、2 或 5 秒切换刷新间隔。常驻指标、纯图标模式和登录启动均在面板内直接切换。菜单栏按百分比、网速和纯图标三种模式分别固定为 74、116、32 点。选中的百分比指标达到 81% 时显示警告图标，磁盘可用空间低于 10 GB 时进度条变橙。

运行时间指系统开机时长。内存显示已用量、总量和 Swap。流量累计从应用启动后的首次采样开始，忽略新接入接口的初始计数。

网络只统计 en 加数字的接口，按实际采样间隔计算。上下行曲线各自缩放，休眠超过 30 秒后重置速率。GPU 不可用时显示横线。磁盘用量基于 Data 卷。

当前版本使用本地临时签名，未公证。系统可能阻止首次启动。可在信任源码的前提下自行构建。

## 本机构建

需要 Apple Silicon、Rust 和带 macOS SDK 的 Swift 工具链。

```sh
bash check.sh
open target/Pulselet.app
```

## 致谢

基于 [Better Resource Monitor](https://github.com/alexx855/better-resource-monitor/tree/9ef1b551e439b74c4d2c239c84bca7770ef7b774) 的 macOS GPU 采集模块独立开发，保留 Alex Pedersen 的 MIT 许可。其余采样逻辑和界面独立实现。

## 目录与质量检查

- `src/` 负责 Rust 采集，网络速率与磁盘读取各有独立模块。`include/Pulse.h` 声明 Swift 桥接接口。
- `app/Model/` 放指标计算、格式化和设置定义。`app/Services/` 管理采样线程与登录项。`app/Views/` 负责显示和交互。
- `tests/` 从 Swift 调用 Rust 静态库。`scripts/` 放项目检查和检查器回归测试，仅需要 Python 3 标准库。

在仓库根目录运行以下命令。使用 Rust stable、Clippy、rustfmt、Swift 6 和 swift format。

| 命令 | 用途 |
| --- | --- |
| `make hooks` | 为当前克隆启用版本库内的 Git 钩子 |
| `make fmt` | 格式化 Rust 与 Swift |
| `make contracts` | 检查桥接字段、版本、偏好键和 Swift 分层 |
| `make tools` | 运行检查脚本的正反例测试 |
| `make lint` | 加上两种语言的静态检查和脚本语法检查 |
| `make check` | 执行静态检查、实机采样、打包、签名验证、归档检查和桥接测试 |

提交前根据暂存区的文件路径选择检查，推送前在临时目录验证将要推送的提交。快照构建会重新编译依赖。新克隆需执行一次 `make hooks`。CI 独立运行 `make check`。

桥接检查只支持当前的扁平 f64 结构体和每行一个 double 的头文件格式。Swift 分层检查按源码行匹配常见违规调用，不能覆盖所有别名和多行写法。新增规则时请同步添加回归样例。

### 改动与验证

- 桥接字段在 `src/lib.rs` 修改，运行 `make generate` 更新头文件。CI 会重新生成并核对 Git 差异。
- 文案集中在 `app/Model/Copy.swift`。检查器会报告散落的中文、未引用的文案、视图中的同步读取和部分集合临时分配。
- AppKit 常驻状态项独立更新，关闭弹窗时释放面板视图。运行 `make ui` 在图形会话中打开真实弹窗，验证按钮宽度和指标、间隔选择在多轮采样后保持稳定。使用独立偏好域，不操作桌面鼠标。
- Rust 采集代码接受 Clippy 复杂度与嵌套检查。每个 unsafe 块需说明有效期、指针或所有权条件。
- CI 先在 Linux 检查契约、脚本和生成文件。纯文档改动跳过 macOS。其他改动再运行 macOS 检查和原生控件测试。
- `scripts/verify-package.sh` 解开最终 ZIP，核对二进制、Info.plist、签名、arm64 架构和动态库来源。
