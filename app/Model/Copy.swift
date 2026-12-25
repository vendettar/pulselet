// All Chinese user-facing copy lives here, including variable labels.
enum Copy {
  static let memory = "内存"
  static let network = "网络"
  static let download = "下载"
  static let upload = "上传"
  static let uptime = "系统已运行"
  static let traffic = "本次流量"
  static let swap = "交换空间"
  static let duration = "%d 天 %02d 小时 %02d 分"
  static let disk = "启动磁盘"
  static let loading = "正在采样…"
  static let metric = "菜单栏指标"
  static let iconOnly = "只显示图标"
  static let alerts = "高负载提醒"
  static let login = "登录时启动"
  static let loginHelp = "请在系统设置中允许登录项"
  static let activity = "活动监视器"
  static let quit = "退出"
  static let interval = "刷新间隔"
  static let space = "可用 %.1f / %.1f GB"

  static func seconds(_ value: Int) -> String { "\(value) 秒" }
  static func summary(_ interval: Int) -> String {
    "每 \(seconds(Sampling.interval(interval))) · 最近 \(Sampling.capacity) 次"
  }
}
