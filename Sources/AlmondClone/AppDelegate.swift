import AppKit
import AVFoundation
import Speech

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let dictation = DictationController()
    private let overlay = RecordingOverlay()
    private var hotkeyMonitor: HotkeyMonitor?
    private var statusItem: NSStatusItem?
    private var statusMenuItem: NSMenuItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusMenu()
        requestCorePermissions()

        hotkeyMonitor = HotkeyMonitor(
            onBegin: { [weak self] in self?.startDictation() },
            onEnd: { [weak self] in self?.stopDictation() },
            onUnavailable: { [weak self] message in
                DispatchQueue.main.async {
                    self?.setIdleIcon(systemName: "mic.slash", tint: .systemRed)
                    self?.overlay.show("Keyboard permission needed")
                    self?.refreshStatus(message)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        self?.overlay.hide()
                    }
                }
            }
        )
        hotkeyMonitor?.start()
        Diagnostics.log("Application launched")
        refreshStatus("Ready: hold fn, or Cmd+Shift+Space")
    }

    private func setupStatusMenu() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "mic", accessibilityDescription: "Almond Clone")
        item.button?.imagePosition = .imageOnly

        let menu = NSMenu()
        let status = NSMenuItem(title: "Ready", action: nil, keyEquivalent: "")
        menu.addItem(status)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Request Permissions", action: #selector(requestPermissionsFromMenu), keyEquivalent: "p"))
        menu.addItem(NSMenuItem(title: "Open Accessibility Settings", action: #selector(openAccessibilitySettings), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Open Input Monitoring Settings", action: #selector(openInputMonitoringSettings), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q"))

        item.menu = menu
        statusItem = item
        statusMenuItem = status
    }

    @objc private func requestPermissionsFromMenu() {
        requestCorePermissions()
        hotkeyMonitor?.start()
    }

    @objc private func openAccessibilitySettings() {
        openSettingsPane("x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
    }

    @objc private func openInputMonitoringSettings() {
        openSettingsPane("x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")
    }

    private func openSettingsPane(_ urlString: String) {
        guard let url = URL(string: urlString) else { return }
        NSWorkspace.shared.open(url)
    }

    private func requestCorePermissions() {
        Permissions.requestAccessibility()
        Permissions.requestMicrophone { granted in
            DispatchQueue.main.async {
                if !granted {
                    self.refreshStatus("Microphone permission needed")
                }
            }
        }
        Permissions.requestSpeech { status in
            DispatchQueue.main.async {
                if status != .authorized {
                    self.refreshStatus("Speech Recognition permission needed")
                }
            }
        }
    }

    private func startDictation() {
        DispatchQueue.main.async {
            self.refreshStatus("Recording...")
            self.setIdleIcon(systemName: "mic.fill", tint: .systemRed)
            self.overlay.show("Recording...")
            self.dictation.startRecording { [weak self] error in
                DispatchQueue.main.async {
                    if let error {
                        self?.overlay.show(error.localizedDescription)
                        self?.refreshStatus("Recording failed: \(error.localizedDescription)")
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                            self?.overlay.hide()
                            self?.setIdleIcon(systemName: "mic.slash", tint: .systemRed)
                        }
                    }
                }
            }
        }
    }

    private func stopDictation() {
        DispatchQueue.main.async {
            self.refreshStatus("Transcribing...")
            self.setIdleIcon(systemName: "waveform", tint: .systemOrange)
            self.overlay.show("Transcribing...")
            self.dictation.stopAndTranscribe { [weak self] result in
                DispatchQueue.main.async {
                    switch result {
                    case .success(let text):
                        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                            self?.overlay.show("No speech detected")
                            self?.refreshStatus("No speech detected")
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                                self?.overlay.hide()
                                self?.setIdleIcon(systemName: "mic", tint: nil)
                            }
                            return
                        }

                        TextInjector.paste(text)
                        self?.overlay.hide()
                        self?.setIdleIcon(systemName: "mic", tint: nil)
                        self?.refreshStatus("Inserted \(text.count) chars")
                    case .failure(let error):
                        self?.overlay.show(error.localizedDescription)
                        self?.refreshStatus("Transcription failed: \(error.localizedDescription)")
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                            self?.overlay.hide()
                            self?.setIdleIcon(systemName: "mic", tint: nil)
                        }
                    }
                }
            }
        }
    }

    private func refreshStatus(_ text: String) {
        Diagnostics.log(text)
        statusMenuItem?.title = text
        statusItem?.button?.toolTip = text
    }

    private func setIdleIcon(systemName: String, tint: NSColor?) {
        statusItem?.button?.image = NSImage(systemSymbolName: systemName, accessibilityDescription: "Almond Clone")
        statusItem?.button?.contentTintColor = tint
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }
}
