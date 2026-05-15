import AppKit

final class RecordingOverlay {
    private var panel: NSPanel?
    private let label = NSTextField(labelWithString: "Recording...")

    func show(_ text: String) {
        if panel == nil {
            let panel = NSPanel(
                contentRect: NSRect(x: 0, y: 0, width: 260, height: 72),
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.level = .floating
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]

            let view = NSVisualEffectView(frame: panel.contentView?.bounds ?? .zero)
            view.autoresizingMask = [.width, .height]
            view.material = .hudWindow
            view.blendingMode = .behindWindow
            view.state = .active
            view.wantsLayer = true
            view.layer?.cornerRadius = 14
            view.layer?.masksToBounds = true

            label.font = .systemFont(ofSize: 18, weight: .semibold)
            label.textColor = .white
            label.alignment = .center
            label.frame = NSRect(x: 16, y: 22, width: 228, height: 28)
            view.addSubview(label)

            panel.contentView = view
            self.panel = panel
        }

        label.stringValue = text
        if let screen = NSScreen.main, let panel {
            let frame = screen.visibleFrame
            panel.setFrameOrigin(NSPoint(
                x: frame.midX - panel.frame.width / 2,
                y: frame.maxY - panel.frame.height - 80
            ))
        }
        panel?.orderFrontRegardless()
    }

    func hide() {
        panel?.orderOut(nil)
    }
}
