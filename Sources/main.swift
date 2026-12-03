import AppKit

@MainActor
final class Blinky: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private static let segments = 6
    private static let sampleInterval: TimeInterval = 0.25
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
        timer.tolerance = 0.025
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    @objc private func refresh() {
        guard let sample = sampler.sample() else { return }
        utilization = sample

        if displayed.count == sample.count {
            displayed = zip(sample, displayed).map { max($0, $1 * 0.65) }
        } else {
            displayed = sample
        }
        draw(displayed.map { Int(($0 * Double(Self.segments)).rounded()) })
    }

    private func draw(_ levels: [Int]) {
        guard levels != lastLevels else { return }
        lastLevels = levels

        let columnWidth: CGFloat = 3
        let columnSpacing: CGFloat = 5
        let ledHeight: CGFloat = 2
        let rowSpacing: CGFloat = 3
        let size = NSSize(width: CGFloat(levels.count) * columnSpacing - 2,
                          height: CGFloat(Self.segments - 1) * rowSpacing + ledHeight)

        let image = NSImage(size: size, flipped: false) { _ in
            let active = NSColor(srgbRed: 0.23, green: 0.80, blue: 0.36, alpha: 1)
            let top = NSColor(srgbRed: 0.69, green: 0.95, blue: 0.38, alpha: 1)
            let inactive = NSColor(srgbRed: 0.30, green: 0.55, blue: 0.34, alpha: 0.50)
            for (column, level) in levels.enumerated() {
                for row in 0..<Self.segments {
                    let color = row >= level ? inactive : (row == level - 1 ? top : active)
                    color.setFill()
                    let rect = NSRect(x: CGFloat(column) * columnSpacing,
                                      y: CGFloat(row) * rowSpacing,
                                      width: columnWidth, height: ledHeight)
                    NSBezierPath(roundedRect: rect, xRadius: 0.5, yRadius: 0.5).fill()
                }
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
                menu.addItem(withTitle: "CPU \(index + 1)   \(percent)%",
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
