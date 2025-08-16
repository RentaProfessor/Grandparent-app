import Foundation
import AVFoundation
import OSLog

/// Service for text-to-speech functionality
@MainActor
final class TTSService: NSObject, ObservableObject {
    @Published private(set) var isSpeaking = false
    @Published private(set) var isPaused = false
    @Published private(set) var error: TTSError?
    
    private let synthesizer = AVSpeechSynthesizer()
    private let logger = Logger(subsystem: "com.futureclarity.grandparentai", category: "TTSService")
    
    // Settings
    @Published var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: .enableReadAloudKey)
            if !isEnabled && isSpeaking {
                stopSpeaking()
            }
        }
    }
    
    @Published var speechRate: Float = 0.5 {
        didSet {
            // Ensure rate is within valid bounds
            speechRate = max(AVSpeechUtteranceMinimumSpeechRate, min(AVSpeechUtteranceMaximumSpeechRate, speechRate))
            UserDefaults.standard.set(speechRate, forKey: "tts_speech_rate")
        }
    }
    
    @Published var voicePitch: Float = 1.0 {
        didSet {
            voicePitch = max(0.5, min(2.0, voicePitch))
            UserDefaults.standard.set(voicePitch, forKey: "tts_voice_pitch")
        }
    }
    
    override init() {
        self.isEnabled = UserDefaults.standard.bool(forKey: .enableReadAloudKey)
        self.speechRate = UserDefaults.standard.object(forKey: "tts_speech_rate") as? Float ?? 0.5
        self.voicePitch = UserDefaults.standard.object(forKey: "tts_voice_pitch") as? Float ?? 1.0
        
        super.init()
        
        synthesizer.delegate = self
        configureAudioSession()
    }
    
    // MARK: - Configuration
    
    private func configureAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            logger.error("Failed to configure audio session: \(error)")
        }
    }
    
    // MARK: - Speech Control
    
    func speak(_ text: String) {
        guard isEnabled else {
            error = .readAloudDisabled
            return
        }
        
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            error = .emptyText
            return
        }
        
        // Stop any current speech
        stopSpeaking()
        
        let utterance = createUtterance(from: text)
        synthesizer.speak(utterance)
        
        logger.info("Started speaking text: \(text.prefix(50))...")
    }
    
    func speakSteps(_ steps: [String]) {
        guard isEnabled else {
            error = .readAloudDisabled
            return
        }
        
        guard !steps.isEmpty else {
            error = .emptyText
            return
        }
        
        // Stop any current speech
        stopSpeaking()
        
        // Create introduction
        let introduction = "Here are your step-by-step instructions:"
        let introUtterance = createUtterance(from: introduction)
        synthesizer.speak(introUtterance)
        
        // Speak each step with step number
        for (index, step) in steps.enumerated() {
            let stepText = "Step \(index + 1): \(step)"
            let stepUtterance = createUtterance(from: stepText)
            synthesizer.speak(stepUtterance)
        }
        
        logger.info("Started speaking \(steps.count) steps")
    }
    
    func pauseSpeaking() {
        guard isSpeaking && !isPaused else { return }
        
        synthesizer.pauseSpeaking(at: .immediate)
        isPaused = true
        logger.info("Paused speech")
    }
    
    func resumeSpeaking() {
        guard isSpeaking && isPaused else { return }
        
        synthesizer.continueSpeaking()
        isPaused = false
        logger.info("Resumed speech")
    }
    
    func stopSpeaking() {
        guard isSpeaking else { return }
        
        synthesizer.stopSpeaking(at: .immediate)
        logger.info("Stopped speech")
    }
    
    // MARK: - Utterance Creation
    
    private func createUtterance(from text: String) -> AVSpeechUtterance {
        let utterance = AVSpeechUtterance(string: text)
        
        // Apply settings
        utterance.rate = speechRate
        utterance.pitchMultiplier = voicePitch
        utterance.volume = 1.0
        
        // Use preferred voice for current locale
        if let voice = getPreferredVoice() {
            utterance.voice = voice
        }
        
        return utterance
    }
    
    private func getPreferredVoice() -> AVSpeechSynthesisVoice? {
        let currentLanguage = Locale.current.languageCode ?? "en"
        
        // Try to get a high-quality voice for the current language
        let voices = AVSpeechSynthesisVoice.speechVoices()
        
        // Prefer enhanced/premium voices
        let enhancedVoices = voices.filter { 
            $0.language.hasPrefix(currentLanguage) && 
            $0.quality == .enhanced 
        }
        
        if let enhancedVoice = enhancedVoices.first {
            return enhancedVoice
        }
        
        // Fall back to default voice for language
        return AVSpeechSynthesisVoice(language: currentLanguage)
    }
    
    // MARK: - Voice Information
    
    func getAvailableVoices() -> [VoiceInfo] {
        let currentLanguage = Locale.current.languageCode ?? "en"
        return AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix(currentLanguage) }
            .map { VoiceInfo(voice: $0) }
            .sorted { $0.quality.rawValue > $1.quality.rawValue }
    }
    
    struct VoiceInfo: Identifiable {
        let id = UUID()
        let name: String
        let language: String
        let quality: AVSpeechSynthesisVoiceQuality
        let identifier: String
        
        init(voice: AVSpeechSynthesisVoice) {
            self.name = voice.name
            self.language = voice.language
            self.quality = voice.quality
            self.identifier = voice.identifier
        }
        
        var qualityDescription: String {
            switch quality {
            case .default:
                return "Standard"
            case .enhanced:
                return "Enhanced"
            @unknown default:
                return "Unknown"
            }
        }
    }
    
    // MARK: - Settings Presets
    
    func applySlowSpeechPreset() {
        speechRate = AVSpeechUtteranceMinimumSpeechRate + 0.1
        voicePitch = 1.0
    }
    
    func applyNormalSpeechPreset() {
        speechRate = AVSpeechUtteranceDefaultSpeechRate
        voicePitch = 1.0
    }
    
    func applyFastSpeechPreset() {
        speechRate = AVSpeechUtteranceDefaultSpeechRate + 0.2
        voicePitch = 1.0
    }
    
    // MARK: - Error Handling
    
    func clearError() {
        error = nil
    }
    
    // MARK: - Types
    
    enum TTSError: LocalizedError {
        case readAloudDisabled
        case emptyText
        case speechFailed
        
        var errorDescription: String? {
            switch self {
            case .readAloudDisabled:
                return "Read aloud is disabled"
            case .emptyText:
                return "No text to read"
            case .speechFailed:
                return "Failed to read text aloud"
            }
        }
        
        var recoverySuggestion: String? {
            switch self {
            case .readAloudDisabled:
                return "Enable read aloud in Settings"
            case .emptyText:
                return "Add some text to read"
            case .speechFailed:
                return "Try again or check your device's volume settings"
            }
        }
    }
}

// MARK: - AVSpeechSynthesizerDelegate

extension TTSService: AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        isSpeaking = true
        isPaused = false
        error = nil
        logger.debug("Started speaking utterance")
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didPause utterance: AVSpeechUtterance) {
        isPaused = true
        logger.debug("Paused speaking utterance")
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didContinue utterance: AVSpeechUtterance) {
        isPaused = false
        logger.debug("Continued speaking utterance")
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        // Only update state if this was the last utterance in the queue
        if synthesizer.isSpeaking == false {
            isSpeaking = false
            isPaused = false
            logger.debug("Finished speaking all utterances")
        }
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        isSpeaking = false
        isPaused = false
        logger.debug("Cancelled speaking utterance")
    }
}

// MARK: - Convenience Extensions

extension TTSService {
    /// Speak a work order's details
    func speakWorkOrder(_ workOrder: WorkOrder) {
        let text = """
        Work order: \(workOrder.title).
        Details: \(workOrder.details).
        Status: \(workOrder.status.displayName).
        Created on \(DateFormatter.localizedString(from: workOrder.createdAt, dateStyle: .medium, timeStyle: .none)).
        """
        speak(text)
    }
    
    /// Speak a tech helper response
    func speakTechResponse(steps: [String], caution: String?) {
        var allText = "Here's how to solve your problem. "
        
        for (index, step) in steps.enumerated() {
            allText += "Step \(index + 1): \(step). "
        }
        
        if let caution = caution, !caution.isEmpty {
            allText += "Important note: \(caution)"
        }
        
        speak(allText)
    }
}

// MARK: - Preview Support

extension TTSService {
    static func preview() -> TTSService {
        let service = TTSService()
        service.isEnabled = true
        return service
    }
}
