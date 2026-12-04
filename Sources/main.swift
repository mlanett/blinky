import AppKit

@MainActor
final class Blinky: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private static let segments = 6
    private static let sampleInterval: TimeInterval = 1
    private let cpuKinds = readCPUKinds()
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var sampler = CPUSampler()
    private var timer: Timer?
    private var utilization: [Double] = []
    private var displayed: [Double] = []
    private var lastLevels: [Int] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        statusItem.button?.setAccessibilityLabel("Blinky CPU activity")

        draw(Array(repeating: 0, count: ProcessInfo.processInfo.processorCount))
        refresh()

        let timer = Timer(timeInterval: Self.sampleInterval, target: self,
                          selector: #selector(refresh), userInfo: nil, repeats: true)
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    @objc private func refresh() {
        guard let sample = sampler.sample() else { return }
        utilization = sample

        if displayed.count == sample.count {
            displayed = zip(sample, displayed).map { max($0, $1 * 0.18) }
        } else {
            displayed = sample
        }
        draw(displayed.map { Int(($0 * Double(Self.segments)).rounded()) })
    }

    private func draw(_ levels: [Int]) {
        guard levels != lastLevels else { return }
        lastLevels = levels

        let ledHeight: CGFloat = 2
        let rowSpacing: CGFloat = 3.5
        let outline: CGFloat = 0.5
        let gap: CGFloat = 2
        let widths: [CGFloat] = levels.indices.map { cpuKinds[$0] == .efficiency ? 2 : 3 }
        let size = NSSize(width: widths.reduce(0, +) + CGFloat(levels.count - 1) * gap + 2 * outline,
                          height: CGFloat(Self.segments - 1) * rowSpacing + ledHeight + 2 * outline)

        let image = NSImage(size: size, flipped: false) { _ in
            let active = NSColor(srgbRed: 0.23, green: 0.80, blue: 0.36, alpha: 1)
            let top = NSColor(srgbRed: 0.69, green: 0.95, blue: 0.38, alpha: 1)
            let inactive = NSColor(srgbRed: 0.30, green: 0.55, blue: 0.34, alpha: 1)
            let border = NSColor(srgbRed: 0.05, green: 0.10, blue: 0.06, alpha: 0.55)
            var x = outline
            for (level, width) in zip(levels, widths) {
                for row in 0..<Self.segments {
                    let isPeak = row == level - 1
                    let color = row >= level ? inactive : (isPeak ? top : active)
                    let rect = NSRect(x: x, y: outline + CGFloat(row) * rowSpacing,
                                      width: width, height: ledHeight)
                    if isPeak {
                        let borderRect = rect.insetBy(dx: -outline, dy: -outline)
                        border.setFill()
                        NSBezierPath(roundedRect: borderRect, xRadius: 1, yRadius: 1).fill()
                    }
                    color.setFill()
                    NSBezierPath(roundedRect: rect, xRadius: 0.5, yRadius: 0.5).fill()
                }
                x += width + gap
            }
            return true
        }
        image.isTemplate = false
        statusItem.button?.image = image
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if utilization.isEmpty {
            menu.addItem(withTitle: "Collecting CPU activity…", action: nil, keyEquivalent: "")
        } else {
            for (index, usage) in utilization.enumerated() {
                let percent = (usage * 100).formatted(.number.precision(.fractionLength(1)))
                let type = cpuKinds[index].map { " (\($0.rawValue))" } ?? ""
                menu.addItem(withTitle: "CPU \(index + 1)\(type)   \(percent)%",
                             action: nil, keyEquivalent: "")
            }
        }
        menu.addItem(.separator())
        let quit = menu.addItem(withTitle: "Quit Blinky",
                                action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
    }
}

let app = NSApplication.shared
let delegate = Blinky()
app.delegate = delegate
app.run()
