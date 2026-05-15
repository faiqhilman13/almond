import AppKit
import AVFoundation
import Speech

enum Permissions {
    static func requestAccessibility() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options = [key: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func requestMicrophone(_ completion: @escaping (Bool) -> Void) {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            completion(true)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .audio, completionHandler: completion)
        default:
            completion(false)
        }
    }

    static func requestSpeech(_ completion: @escaping (SFSpeechRecognizerAuthorizationStatus) -> Void) {
        let status = SFSpeechRecognizer.authorizationStatus()
        guard status == .notDetermined else {
            completion(status)
            return
        }

        SFSpeechRecognizer.requestAuthorization(completion)
    }
}
