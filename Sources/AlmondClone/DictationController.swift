import AVFoundation
import Speech

enum DictationError: LocalizedError {
    case speechRecognizerUnavailable
    case recorderUnavailable
    case noActiveRecording
    case permissionDenied

    var errorDescription: String? {
        switch self {
        case .speechRecognizerUnavailable:
            return "Speech recognizer is unavailable"
        case .recorderUnavailable:
            return "Audio recorder could not be created"
        case .noActiveRecording:
            return "No active recording"
        case .permissionDenied:
            return "Required permission was denied"
        }
    }
}

final class DictationController: NSObject, AVAudioRecorderDelegate {
    private var recorder: AVAudioRecorder?
    private var recordingURL: URL?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en_US"))

    func startRecording(onError: @escaping (Error?) -> Void) {
        recognitionTask?.cancel()
        recognitionTask = nil

        guard AVCaptureDevice.authorizationStatus(for: .audio) == .authorized,
              SFSpeechRecognizer.authorizationStatus() == .authorized else {
            onError(DictationError.permissionDenied)
            return
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("almond-clone-\(UUID().uuidString)")
            .appendingPathExtension("m4a")

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        do {
            let recorder = try AVAudioRecorder(url: url, settings: settings)
            recorder.delegate = self
            recorder.isMeteringEnabled = true
            recorder.prepareToRecord()
            guard recorder.record() else {
                onError(DictationError.recorderUnavailable)
                return
            }

            self.recorder = recorder
            self.recordingURL = url
            onError(nil)
        } catch {
            onError(error)
        }
    }

    func stopAndTranscribe(completion: @escaping (Result<String, Error>) -> Void) {
        guard let recorder, let recordingURL else {
            completion(.failure(DictationError.noActiveRecording))
            return
        }

        recorder.stop()
        self.recorder = nil
        self.recordingURL = nil

        transcribe(url: recordingURL) { result in
            try? FileManager.default.removeItem(at: recordingURL)
            completion(result)
        }
    }

    private func transcribe(url: URL, completion: @escaping (Result<String, Error>) -> Void) {
        guard let recognizer, recognizer.isAvailable else {
            completion(.failure(DictationError.speechRecognizerUnavailable))
            return
        }

        let request = SFSpeechURLRecognitionRequest(url: url)
        request.shouldReportPartialResults = false
        request.requiresOnDeviceRecognition = true

        var didFinish = false
        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            if let error, !didFinish {
                didFinish = true
                self?.recognitionTask = nil
                completion(.failure(error))
                return
            }

            guard let result, result.isFinal, !didFinish else { return }

            didFinish = true
            self?.recognitionTask = nil
            let text = TextCleaner.clean(result.bestTranscription.formattedString)
            completion(.success(text))
        }
    }
}
