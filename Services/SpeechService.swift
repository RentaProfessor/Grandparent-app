import Foundation
import Speech
import AVFoundation
import OSLog

/// Service for handling speech recognition and microphone access
@MainActor
final class SpeechService: NSObject, ObservableObject {
    @Published private(set) var isRecording = false
    @Published private(set) var isAuthorized = false
    @Published private(set) var transcribedText = ""
    @Published private(set) var error: SpeechError?
    @Published private(set) var permissionStatus: PermissionStatus = .notDetermined
    
    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var audioEngine = AVAudioEngine()
    
    private let logger = Logger(subsystem: "com.futureclarity.grandparentai", category: "SpeechService")
    
    // Settings
    @Published var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: .enableDictationKey)
            if !isEnabled && isRecording {
                stopRecording()
            }
        }
    }
    
    override init() {
        self.isEnabled = UserDefaults.standard.bool(forKey: .enableDictationKey)
        super.init()
        
        setupSpeechRecognizer()
        checkPermissions()
    }
    
    // MARK: - Setup
    
    private func setupSpeechRecognizer() {
        speechRecognizer = SFSpeechRecognizer(locale: Locale.current)
        speechRecognizer?.delegate = self
        
        if speechRecognizer == nil {
            logger.warning("Speech recognizer not available for current locale")
            permissionStatus = .unavailable
        }
    }
    
    // MARK: - Permissions
    
    func requestPermissions() async {
        await withCheckedContinuation { continuation in
            requestSpeechPermission { [weak self] speechGranted in
                if speechGranted {
                    self?.requestMicrophonePermission { micGranted in
                        DispatchQueue.main.async {
                            self?.isAuthorized = speechGranted && micGranted
                            self?.permissionStatus = self?.isAuthorized == true ? .authorized : .denied
                            continuation.resume()
                        }
                    }
                } else {
                    DispatchQueue.main.async {
                        self?.isAuthorized = false
                        self?.permissionStatus = .denied
                        continuation.resume()
                    }
                }
            }
        }
    }
    
    private func requestSpeechPermission(completion: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                switch status {
                case .authorized:
                    completion(true)
                case .denied, .restricted, .notDetermined:
                    completion(false)
                @unknown default:
                    completion(false)
                }
            }
        }
    }
    
    private func requestMicrophonePermission(completion: @escaping (Bool) -> Void) {
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            completion(granted)
        }
    }
    
    private func checkPermissions() {
        let speechStatus = SFSpeechRecognizer.authorizationStatus()
        let microphoneStatus = AVAudioSession.sharedInstance().recordPermission
        
        let speechAuthorized = speechStatus == .authorized
        let microphoneAuthorized = microphoneStatus == .granted
        
        isAuthorized = speechAuthorized && microphoneAuthorized
        
        if speechStatus == .notDetermined || microphoneStatus == .undetermined {
            permissionStatus = .notDetermined
        } else if isAuthorized {
            permissionStatus = .authorized
        } else {
            permissionStatus = .denied
        }
        
        logger.info("Speech permission: \(speechStatus.rawValue), Microphone permission: \(microphoneStatus.rawValue)")
    }
    
    // MARK: - Recording
    
    func startRecording() {
        guard isEnabled else {
            error = .dictationDisabled
            return
        }
        
        guard isAuthorized else {
            error = .permissionDenied
            return
        }
        
        guard !isRecording else {
            logger.warning("Already recording")
            return
        }
        
        // Stop any existing task
        recognitionTask?.cancel()
        recognitionTask = nil
        
        // Configure audio session
        do {
            try configureAudioSession()
        } catch {
            self.error = .audioSessionFailed
            logger.error("Failed to configure audio session: \(error)")
            return
        }
        
        // Create recognition request
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else {
            self.error = .recognitionFailed
            return
        }
        
        recognitionRequest.shouldReportPartialResults = true
        recognitionRequest.requiresOnDeviceRecognition = true // Prefer on-device processing
        
        // Get audio input node
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        
        // Install tap
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
            recognitionRequest.append(buffer)
        }
        
        // Start audio engine
        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            self.error = .audioEngineFailed
            logger.error("Failed to start audio engine: \(error)")
            return
        }
        
        // Start recognition
        recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            DispatchQueue.main.async {
                if let result = result {
                    self?.transcribedText = result.bestTranscription.formattedString
                    
                    if result.isFinal {
                        self?.stopRecording()
                    }
                }
                
                if let error = error {
                    self?.logger.error("Speech recognition error: \(error)")
                    self?.error = .recognitionFailed
                    self?.stopRecording()
                }
            }
        }
        
        isRecording = true
        transcribedText = ""
        error = nil
        logger.info("Started speech recognition")
        
        // Auto-stop after timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + AppConstants.speechTimeoutSeconds) { [weak self] in
            if self?.isRecording == true {
                self?.logger.info("Speech recognition timed out")
                self?.stopRecording()
            }
        }
    }
    
    func stopRecording() {
        guard isRecording else { return }
        
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        
        recognitionRequest = nil
        recognitionTask = nil
        
        isRecording = false
        logger.info("Stopped speech recognition")
    }
    
    private func configureAudioSession() throws {
        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
    }
    
    // MARK: - Text Management
    
    func clearTranscribedText() {
        transcribedText = ""
    }
    
    func appendToText(_ existingText: String) -> String {
        if existingText.isEmpty {
            return transcribedText
        } else if transcribedText.isEmpty {
            return existingText
        } else {
            return existingText + " " + transcribedText
        }
    }
    
    // MARK: - Error Handling
    
    func clearError() {
        error = nil
    }
    
    // MARK: - Types
    
    enum PermissionStatus {
        case notDetermined
        case authorized
        case denied
        case unavailable
        
        var description: String {
            switch self {
            case .notDetermined:
                return "Not yet requested"
            case .authorized:
                return "Authorized"
            case .denied:
                return "Access denied"
            case .unavailable:
                return "Not available on this device"
            }
        }
    }
    
    enum SpeechError: LocalizedError {
        case permissionDenied
        case dictationDisabled
        case audioSessionFailed
        case audioEngineFailed
        case recognitionFailed
        
        var errorDescription: String? {
            switch self {
            case .permissionDenied:
                return "Microphone and speech recognition permissions are required"
            case .dictationDisabled:
                return "Voice input is disabled. Enable it in Settings."
            case .audioSessionFailed:
                return "Failed to set up audio recording"
            case .audioEngineFailed:
                return "Failed to start audio engine"
            case .recognitionFailed:
                return "Speech recognition failed"
            }
        }
        
        var recoverySuggestion: String? {
            switch self {
            case .permissionDenied:
                return "Go to Settings > Privacy & Security > Speech Recognition and Microphone to grant permission."
            case .dictationDisabled:
                return "Enable voice input in the app settings."
            case .audioSessionFailed, .audioEngineFailed, .recognitionFailed:
                return "Try again. If the problem persists, restart the app."
            }
        }
    }
}

// MARK: - SFSpeechRecognizerDelegate

extension SpeechService: SFSpeechRecognizerDelegate {
    func speechRecognizer(_ speechRecognizer: SFSpeechRecognizer, availabilityDidChange available: Bool) {
        DispatchQueue.main.async {
            if !available && self.isRecording {
                self.stopRecording()
                self.error = .recognitionFailed
            }
            self.logger.info("Speech recognizer availability changed: \(available)")
        }
    }
}

// MARK: - Preview Support

extension SpeechService {
    static func preview() -> SpeechService {
        let service = SpeechService()
        service.isAuthorized = true
        service.permissionStatus = .authorized
        return service
    }
}
