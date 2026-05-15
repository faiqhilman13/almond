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
            onEnd: { [weak self] in self?.stopDictation() }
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
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q"))

        item.menu = menu
        statusItem = item
        statusMenuItem = status
    }

    @objc private func requestPermissionsFromMenu() {
        requestCorePermissions()
        hotkeyMonitor?.start()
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
            self.overlay.show("Recording...")
            self.dictation.startRecording { [weak self] error in
                DispatchQueue.main.async {
                    if let error {
                        self?.overlay.show(error.localizedDescription)
                        self?.refreshStatus("Recording failed: \(error.localizedDescription)")
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                            self?.overlay.hide()
                        }
                    }
                }
            }
        }
    }

    private func stopDictation() {
        DispatchQueue.main.async {
            self.refreshStatus("Transcribing...")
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
                            }
                            return
                        }

                        TextInjector.paste(text)
                        self?.overlay.hide()
                        self?.refreshStatus("Inserted \(text.count) chars")
                    case .failure(let error):
                        self?.overlay.show(error.localizedDescription)
                        self?.refreshStatus("Transcription failed: \(error.localizedDescription)")
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                            self?.overlay.hide()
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

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }
}
