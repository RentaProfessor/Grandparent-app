import Foundation
import OSLog

/// Service for providing tech help using on-device AI or fallback rules
@MainActor
final class TechHelperService: ObservableObject {
    @Published private(set) var isProcessing = false
    @Published private(set) var lastAnswer: TechAnswer?
    @Published private(set) var error: TechHelperError?
    @Published private(set) var processingMode: ProcessingMode = .unknown
    
    private let logger = Logger(subsystem: "com.futureclarity.grandparentai", category: "TechHelperService")
    
    // Settings
    @Published var preferOnDeviceAI: Bool {
        didSet {
            UserDefaults.standard.set(preferOnDeviceAI, forKey: .preferOnDeviceAIKey)
        }
    }
    
    init() {
        self.preferOnDeviceAI = UserDefaults.standard.bool(forKey: .preferOnDeviceAIKey)
    }
    
    // MARK: - Public API
    
    /// Get tech help answer for a question
    func answer(for question: String, ocrText: String? = nil) async -> TechAnswer? {
        guard !question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            error = .emptyQuestion
            return nil
        }
        
        isProcessing = true
        error = nil
        
        // Combine question with OCR text if available
        let fullPrompt = combinePrompt(question: question, ocrText: ocrText)
        
        do {
            let answer: TechAnswer
            
            if preferOnDeviceAI && Availability.isFoundationModelAvailable() {
                processingMode = .onDevice
                answer = try await getOnDeviceAnswer(for: fullPrompt)
            } else {
                processingMode = .fallback
                answer = getFallbackAnswer(for: fullPrompt)
            }
            
            lastAnswer = answer
            logger.info("Generated answer using \(processingMode.rawValue) mode")
            return answer
            
        } catch {
            self.error = .processingFailed(error)
            logger.error("Failed to generate answer: \(error)")
            return nil
        } finally {
            isProcessing = false
        }
    }
    
    /// Clear the last answer and error
    func clearAnswer() {
        lastAnswer = nil
        error = nil
    }
    
    // MARK: - On-Device AI Processing
    
    private func getOnDeviceAnswer(for prompt: String) async throws -> TechAnswer {
        // This would integrate with Apple's Foundation Models API
        // For now, we'll simulate the behavior with a structured response
        
        logger.info("Using on-device AI for: \(prompt.prefix(100))...")
        
        // Simulate processing delay
        try await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
        
        // Parse the prompt to determine the type of help needed
        let mode = determineMode(from: prompt)
        let steps = generateOnDeviceSteps(for: mode, prompt: prompt)
        let caution = generateCaution(for: mode)
        let needsHandoff = shouldHandoff(for: mode, prompt: prompt)
        
        return TechAnswer(
            mode: mode,
            steps: steps,
            caution: caution,
            needsHandoff: needsHandoff,
            handoffPayload: needsHandoff ? generateHandoffPayload(for: mode, prompt: prompt) : nil
        )
    }
    
    // MARK: - Fallback Processing
    
    private func getFallbackAnswer(for prompt: String) -> TechAnswer {
        logger.info("Using fallback rules for: \(prompt.prefix(100))...")
        
        let mode = determineMode(from: prompt)
        let steps = getFallbackSteps(for: mode)
        let caution = getFallbackCaution(for: mode)
        let needsHandoff = shouldHandoff(for: mode, prompt: prompt)
        
        return TechAnswer(
            mode: mode,
            steps: steps,
            caution: caution,
            needsHandoff: needsHandoff,
            handoffPayload: needsHandoff ? generateHandoffPayload(for: mode, prompt: prompt) : nil
        )
    }
    
    // MARK: - Mode Detection
    
    private func determineMode(from prompt: String) -> TechAnswer.Mode {
        let lowercased = prompt.lowercased()
        
        // Check for specific patterns
        if lowercased.contains("wifi") || lowercased.contains("internet") || lowercased.contains("network") {
            return .wifiFix
        }
        
        if lowercased.contains("email") || lowercased.contains("mail") {
            return .emailHelp
        }
        
        if lowercased.contains("update") || lowercased.contains("ios") || lowercased.contains("software") {
            return .iosUpdate
        }
        
        if lowercased.contains("scam") || lowercased.contains("text") || lowercased.contains("link") || lowercased.contains("password") {
            return .scamCheck
        }
        
        if lowercased.contains("help") || lowercased.contains("assist") || lowercased.contains("support") {
            return .handoffRequest
        }
        
        return .qaBasic
    }
    
    // MARK: - Step Generation
    
    private func generateOnDeviceSteps(for mode: TechAnswer.Mode, prompt: String) -> [String] {
        // This would use the Foundation Model to generate steps
        // For now, return enhanced versions of fallback steps
        let fallbackSteps = getFallbackSteps(for: mode)
        
        // Enhance steps based on the specific prompt
        switch mode {
        case .wifiFix:
            return enhanceWiFiSteps(fallbackSteps, prompt: prompt)
        case .emailHelp:
            return enhanceEmailSteps(fallbackSteps, prompt: prompt)
        case .iosUpdate:
            return enhanceUpdateSteps(fallbackSteps, prompt: prompt)
        case .scamCheck:
            return enhanceScamSteps(fallbackSteps, prompt: prompt)
        case .handoffRequest:
            return ["I understand you need help. Let me create a work order so someone can assist you."]
        case .qaBasic:
            return enhanceBasicSteps(fallbackSteps, prompt: prompt)
        }
    }
    
    private func getFallbackSteps(for mode: TechAnswer.Mode) -> [String] {
        switch mode {
        case .wifiFix:
            return [
                "Turn the router off and back on.",
                "On iPhone: Settings → Wi-Fi → pick your home network.",
                "Enter the password from the router label.",
                "Toggle Airplane Mode off then on.",
                "Restart the iPhone if it still doesn't connect."
            ]
        case .emailHelp:
            return [
                "Open the Mail app on your iPhone.",
                "Tap the compose button (pencil icon).",
                "Enter the email address in the 'To' field.",
                "Type your subject and message.",
                "Tap the send button (paper airplane)."
            ]
        case .iosUpdate:
            return [
                "Go to Settings → General → Software Update.",
                "If an update is available, tap 'Download and Install'.",
                "Plug in your iPhone and connect to Wi-Fi.",
                "Wait for the download and installation to complete.",
                "Your iPhone will restart automatically."
            ]
        case .scamCheck:
            return [
                "Do not tap any links in suspicious texts or emails.",
                "Open the official app directly from your home screen.",
                "If you're unsure, ask a trusted family member for help.",
                "Never share passwords or personal information.",
                "Report suspicious messages to your phone carrier."
            ]
        case .handoffRequest:
            return [
                "I'll create a work order for you.",
                "Someone will contact you to help with this issue.",
                "You can check the status in 'Past Requests'."
            ]
        case .qaBasic:
            return [
                "I understand your question.",
                "Let me provide some general guidance.",
                "If you need more specific help, try asking about a particular app or feature."
            ]
        }
    }
    
    // MARK: - Step Enhancement
    
    private func enhanceWiFiSteps(_ baseSteps: [String], prompt: String) -> [String] {
        var enhanced = baseSteps
        
        if prompt.lowercased().contains("password") {
            enhanced.insert("Check the router label for the Wi-Fi password.", at: 2)
        }
        
        if prompt.lowercased().contains("slow") {
            enhanced.append("If the connection is slow, try moving closer to the router.")
        }
        
        return enhanced
    }
    
    private func enhanceEmailSteps(_ baseSteps: [String], prompt: String) -> [String] {
        var enhanced = baseSteps
        
        if prompt.lowercased().contains("attachment") {
            enhanced.append("To add a photo: tap the paperclip icon, then choose 'Photo or Video'.")
        }
        
        if prompt.lowercased().contains("delete") {
            enhanced = [
                "To delete an email: swipe left on the email.",
                "Tap the red 'Trash' button that appears.",
                "Or tap 'Edit' at the top, select emails, then tap 'Trash'."
            ]
        }
        
        return enhanced
    }
    
    private func enhanceUpdateSteps(_ baseSteps: [String], prompt: String) -> [String] {
        var enhanced = baseSteps
        
        if prompt.lowercased().contains("storage") {
            enhanced.insert("Check available storage: Settings → General → iPhone Storage.", at: 1)
        }
        
        return enhanced
    }
    
    private func enhanceScamSteps(_ baseSteps: [String], prompt: String) -> [String] {
        var enhanced = baseSteps
        
        if prompt.lowercased().contains("netflix") || prompt.lowercased().contains("amazon") {
            enhanced.insert("Open the official app directly from your home screen.", at: 1)
            enhanced.append("If the app shows the same message, it might be legitimate.")
        }
        
        return enhanced
    }
    
    private func enhanceBasicSteps(_ baseSteps: [String], prompt: String) -> [String] {
        // Provide more specific guidance based on the question
        if prompt.lowercased().contains("volume") {
            return [
                "Use the volume buttons on the side of your iPhone.",
                "Or go to Settings → Sounds & Haptics.",
                "Drag the slider to adjust the volume.",
                "You can also use Control Center: swipe down from top-right corner."
            ]
        }
        
        if prompt.lowercased().contains("battery") {
            return [
                "Check battery level in the top-right corner of your screen.",
                "To save battery: Settings → Battery → Low Power Mode.",
                "Close apps you're not using: swipe up from bottom, then swipe up on apps.",
                "Charge your iPhone when the battery gets low."
            ]
        }
        
        return baseSteps
    }
    
    // MARK: - Caution Generation
    
    private func generateCaution(for mode: TechAnswer.Mode) -> String {
        switch mode {
        case .wifiFix:
            return "Only connect to your home network. Don't use public Wi-Fi for sensitive information."
        case .emailHelp:
            return "Be careful with email attachments. Don't open files from unknown senders."
        case .iosUpdate:
            return "Make sure your iPhone is plugged in and has enough storage before updating."
        case .scamCheck:
            return "When in doubt, don't click links or share information. Ask for help."
        case .handoffRequest:
            return "Someone will contact you to help with this issue."
        case .qaBasic:
            return "If you're unsure about any step, ask for help from a trusted person."
        }
    }
    
    private func getFallbackCaution(for mode: TechAnswer.Mode) -> String {
        return generateCaution(for: mode)
    }
    
    // MARK: - Handoff Logic
    
    private func shouldHandoff(for mode: TechAnswer.Mode, prompt: String) -> Bool {
        switch mode {
        case .scamCheck:
            return prompt.lowercased().contains("text") || prompt.lowercased().contains("link")
        case .handoffRequest:
            return true
        case .wifiFix, .emailHelp, .iosUpdate, .qaBasic:
            return prompt.lowercased().contains("help") || prompt.lowercased().contains("assist")
        }
    }
    
    private func generateHandoffPayload(for mode: TechAnswer.Mode, prompt: String) -> TechAnswer.HandoffPayload {
        switch mode {
        case .scamCheck:
            return TechAnswer.HandoffPayload(
                title: "Possible scam detected",
                details: "User received suspicious message: \(prompt.prefix(100))"
            )
        case .handoffRequest:
            return TechAnswer.HandoffPayload(
                title: "Help request",
                details: prompt
            )
        default:
            return TechAnswer.HandoffPayload(
                title: "Tech support needed",
                details: prompt
            )
        }
    }
    
    // MARK: - Utility Methods
    
    private func combinePrompt(question: String, ocrText: String?) -> String {
        if let ocrText = ocrText, !ocrText.isEmpty {
            return "Question: \(question)\n\nScanned text: \(ocrText)"
        }
        return question
    }
    
    // MARK: - Types
    
    enum ProcessingMode: String {
        case onDevice = "On-Device AI"
        case fallback = "Fallback Helper"
        case unknown = "Unknown"
    }
    
    enum TechHelperError: LocalizedError {
        case emptyQuestion
        case processingFailed(Error)
        
        var errorDescription: String? {
            switch self {
            case .emptyQuestion:
                return "Please enter a question"
            case .processingFailed(let error):
                return "Failed to process request: \(error.localizedDescription)"
            }
        }
        
        var recoverySuggestion: String? {
            switch self {
            case .emptyQuestion:
                return "Type or speak your question"
            case .processingFailed:
                return "Try again or rephrase your question"
            }
        }
    }
}

// MARK: - TechAnswer Model

struct TechAnswer: Codable, Equatable {
    let mode: Mode
    let steps: [String]
    let caution: String
    let needsHandoff: Bool
    let handoffPayload: HandoffPayload?
    
    enum Mode: String, CaseIterable, Codable {
        case qaBasic = "qa_basic"
        case wifiFix = "wifi_fix"
        case emailHelp = "email_help"
        case iosUpdate = "ios_update"
        case scamCheck = "scam_check"
        case handoffRequest = "handoff_request"
        
        var displayName: String {
            switch self {
            case .qaBasic:
                return "General Help"
            case .wifiFix:
                return "Wi-Fi Help"
            case .emailHelp:
                return "Email Help"
            case .iosUpdate:
                return "iOS Update"
            case .scamCheck:
                return "Scam Check"
            case .handoffRequest:
                return "Get Help"
            }
        }
        
        var icon: String {
            switch self {
            case .qaBasic:
                return "questionmark.circle"
            case .wifiFix:
                return "wifi"
            case .emailHelp:
                return "envelope"
            case .iosUpdate:
                return "arrow.clockwise"
            case .scamCheck:
                return "exclamationmark.triangle"
            case .handoffRequest:
                return "person.2"
            }
        }
    }
    
    struct HandoffPayload: Codable, Equatable {
        let title: String
        let details: String
    }
}

// MARK: - Preview Support

extension TechHelperService {
    static func preview() -> TechHelperService {
        let service = TechHelperService()
        service.lastAnswer = TechAnswer(
            mode: .wifiFix,
            steps: [
                "Turn the router off and back on.",
                "On iPhone: Settings → Wi-Fi → pick your home network.",
                "Enter the password from the router label."
            ],
            caution: "Only connect to your home network.",
            needsHandoff: false,
            handoffPayload: nil
        )
        return service
    }
}
