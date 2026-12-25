import SwiftUI
import ServiceManagement

func speed(_ n: Double) -> String {
    if n >= 1e6 { return String(format:"%.1f MB/s", n/1e6) }
    return String(format:"%.0f KB/s", n/1000)
}

struct Reading {
    let raw: [Double]
    var values: [Double] {
        [raw[0], raw[2] > 0 ? raw[1]*100/raw[2] : -1, raw[3], raw[6], raw[7]]
    }
    func label(_ i: Int) -> String {
        let n = values[i]
        if n < 0 { return "—" }
        return i < 3 ? String(format:"%.0f%%",n) : speed(n)
    }
}

final class Meter: ObservableObject {
    @Published var login = SMAppService.mainApp.status == .enabled
    @Published var problem = ""
    @Published var samples: [Reading] = []
    init() {
        Thread.detachNewThread { [weak self] in
            var data = Array(repeating:0.0,count:8)
            pulse_read(&data)
            Thread.sleep(forTimeInterval:0.5)
            while self != nil {
                pulse_read(&data)
                let reading = Reading(raw:data)
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    self.samples = Array(self.samples.suffix(59)) + [reading]
                }
                Thread.sleep(forTimeInterval:Double(max(1, UserDefaults.standard.integer(forKey:"interval"))))
            }
        }
    }
}

struct Trend: View {
    let data: [Double]
    let color: Color
    let scale: Double
    var body: some View {
        Canvas { ctx,size in
            let step = size.width/59
            var line = Path()
            let first = CGFloat(60-data.count)*step
            for (i,v) in data.enumerated() {
                let p = CGPoint(x:first+CGFloat(i)*step,y:size.height*(1-min(1,max(0,v/scale))))
                if i == 0 { line.move(to:p) } else { line.addLine(to:p) }
            }
            guard let end = line.currentPoint else { return }
            var area = line
            area.addLine(to:CGPoint(x:size.width,y:size.height))
            area.addLine(to:CGPoint(x:first,y:size.height))
            area.closeSubpath()
            ctx.fill(area,with:.linearGradient(Gradient(colors:[color.opacity(0.35),color.opacity(0.03)]),startPoint:.zero,endPoint:CGPoint(x:0,y:size.height)))
            ctx.stroke(line,with:.color(color),lineWidth:1.6)
            ctx.fill(Path(ellipseIn:CGRect(x:end.x-2,y:end.y-2,width:4,height:4)),with:.color(color))
        }
    }
}

let names = ["CPU","内存","GPU","下载","上传"]
let icons = ["cpu","memorychip","square.3.layers.3d","arrow.down","arrow.up"]
let colors: [Color] = [.teal,.indigo,.orange,.blue,.pink]

struct Panel: View {
    @ObservedObject var meter: Meter
    @AppStorage("interval") var interval = 1
    @AppStorage("metric") var metric = 0
    @AppStorage("compact") var compact = false
    @AppStorage("alerts") var alerts = true
    var body: some View {
        VStack(spacing:16) {
            HStack {
                Image(systemName:"waveform.path.ecg").foregroundStyle(.teal)
                Text("Pulselet").font(.system(size:17,weight:.bold,design:.rounded))
                Spacer()
                Text("每 \(interval) 秒 · 最近 60 次").font(.caption).foregroundStyle(.secondary)
            }
            if let current = meter.samples.last {
                ForEach(0..<5,id:\.self) { i in
                    HStack(spacing:10) {
                        Image(systemName:icons[i]).foregroundColor(colors[i]).frame(width:18)
                        Text(names[i]).frame(width:36,alignment:.leading)
                        let points = meter.samples.map { $0.values[i] }
                        Trend(data:points,color:colors[i],scale:i<3 ? 100 : max(1000,points.max() ?? 0)).frame(height:30)
                        Text(current.label(i)).font(.system(size:14,weight:.semibold,design:.rounded)).monospacedDigit().frame(width:99,alignment:.trailing)
                    }
                }
                Divider()
                let v = current.raw
                if v[5] > 0 {
                    HStack {
                        Label("启动磁盘",systemImage:"internaldrive")
                        Spacer()
                        Text(String(format:"可用 %.1f / %.1f GB",v[4]/1e9,v[5]/1e9)).monospacedDigit()
                    }
                    ProgressView(value:min(1,max(0,1-v[4]/v[5]))).tint(alerts && v[4]<1e10 ? .orange : .teal)
                }
            } else { Text("正在采样…") }
            if !meter.problem.isEmpty { Text(meter.problem).foregroundStyle(.orange) }
            HStack {
                Menu {
                    Picker("菜单栏指标",selection:$metric) {
                        ForEach(0..<5,id:\.self) { Text(names[$0]).tag($0) }
                    }
                    Toggle("只显示图标",isOn:$compact)
                    Toggle("高负载提醒",isOn:$alerts)
                    Picker("刷新间隔",selection:$interval) {
                        ForEach([1,2,5],id:\.self) { Text("\($0) 秒").tag($0) }
                    }
                    Toggle("登录时启动",isOn:Binding(get:{meter.login},set:{on in
                        do {
                            if on { try SMAppService.mainApp.register() }
                            else { try SMAppService.mainApp.unregister() }
                            meter.login = SMAppService.mainApp.status == .enabled
                            meter.problem = on && !meter.login ? "请在系统设置中允许登录项" : ""
                        } catch { meter.problem = error.localizedDescription }
                    }))
                } label: { Label("设置",systemImage:"gearshape") }.fixedSize()
                Spacer()
                Button("活动监视器") { NSWorkspace.shared.open(URL(fileURLWithPath:"/System/Applications/Utilities/Activity Monitor.app")) }
                Button("退出") { NSApp.terminate(nil) }
            }.controlSize(.small)
        }.padding(20).frame(width:360)
    }
}

@main struct Pulselet: App {
    @StateObject var meter = Meter()
    @AppStorage("metric") var metric = 0
    @AppStorage("compact") var compact = false
    @AppStorage("alerts") var alerts = true
    var body: some Scene {
        MenuBarExtra {
            Panel(meter:meter)
        } label: {
            let sample = meter.samples.last
            let warn = alerts && metric < 3 && (sample?.values[metric] ?? 0) >= 81
            Image(systemName:warn ? "exclamationmark.triangle.fill" : icons[metric])
            if !compact { Text(sample?.label(metric) ?? "…").monospacedDigit() }
        }.menuBarExtraStyle(.window)
    }
}
