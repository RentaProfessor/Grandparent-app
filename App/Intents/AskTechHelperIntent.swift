import AppIntents
import Foundation

/// App Intent for asking the tech helper via Siri or Shortcuts
struct AskTechHelperIntent: AppIntent {
    static var title: LocalizedStringResource = "Ask Tech Helper"
    static var description: IntentDescription = IntentDescription(
        "Get step-by-step tech help for a problem",
        categoryName: "Tech Support",
        searchKeywords: ["help", "tech", "support", "problem", "fix"]
    )
    
    @Parameter(title: "Question", description: "Describe your tech problem")
    var question: String
    
    @Parameter(title: "Use On-Device AI", description: "Prefer on-device AI when available", default: true)
    var preferOnDeviceAI: Bool
    
    init() {
        self.question = ""
        self.preferOnDeviceAI = true
    }
    
    init(question: String, preferOnDeviceAI: Bool = true) {
        self.question = question
        self.preferOnDeviceAI = preferOnDeviceAI
    }
    
    func perform() async throws -> some IntentResult {
        // In a real implementation, this would:
        // 1. Initialize the TechHelperService
        // 2. Call the service with the question
        // 3. Return the result
        
        // For now, we'll return a success message
        let response = "I'll help you with: \(question). Open the app to see detailed instructions."
        
        return .result(value: response)
    }
}

/// App Intent for getting quick tech help
struct QuickTechHelpIntent: AppIntent {
    static var title: LocalizedStringResource = "Quick Tech Help"
    static var description: IntentDescription = IntentDescription(
        "Get quick help for common tech problems",
        categoryName: "Tech Support"
    )
    
    @Parameter(title: "Problem Type", description: "Type of tech problem")
    var problemType: TechProblemType
    
    enum TechProblemType: String, AppEnum {
        case wifi = "wifi"
        case email = "email"
        case update = "update"
        case scam = "scam"
        case general = "general"
        
        static var typeDisplayRepresentation: TypeDisplayRepresentation = "Problem Type"
        static var caseDisplayRepresentations: [TechProblemType: DisplayRepresentation] = [
            .wifi: "Wi-Fi Issues",
            .email: "Email Problems",
            .update: "Software Updates",
            .scam: "Scam Check",
            .general: "General Help"
        ]
    }
    
    init() {
        self.problemType = .general
    }
    
    init(problemType: TechProblemType) {
        self.problemType = problemType
    }
    
    func perform() async throws -> some IntentResult {
        let response: String
        
        switch problemType {
        case .wifi:
            response = "For Wi-Fi issues: 1) Restart your router, 2) Go to Settings → Wi-Fi, 3) Select your network and enter the password from the router label."
        case .email:
            response = "For email help: 1) Open the Mail app, 2) Tap the compose button (pencil), 3) Enter the email address and message, 4) Tap send."
        case .update:
            response = "To update iOS: 1) Go to Settings → General → Software Update, 2) Tap 'Download and Install', 3) Plug in your iPhone and connect to Wi-Fi."
        case .scam:
            response = "If you received a suspicious message: 1) Don't tap any links, 2) Open the official app directly, 3) If unsure, ask a trusted family member for help."
        case .general:
            response = "For general tech help, open the GrandparentAI app and ask your specific question for detailed step-by-step instructions."
        }
        
        return .result(value: response)
    }
}

/// App Intent for opening the tech helper
struct OpenTechHelperIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Tech Helper"
    static var description: IntentDescription = IntentDescription(
        "Open the tech helper in GrandparentAI",
        categoryName: "Navigation"
    )
    
    func perform() async throws -> some IntentResult {
        // This would open the app to the tech helper view
        return .result(value: "Opening Tech Helper...")
    }
}

/// App Intent for checking work order status
struct CheckWorkOrdersIntent: AppIntent {
    static var title: LocalizedStringResource = "Check Work Orders"
    static var description: IntentDescription = IntentDescription(
        "Check the status of your help requests",
        categoryName: "Work Orders"
    )
    
    func perform() async throws -> some IntentResult {
        // In a real implementation, this would:
        // 1. Load work orders from the store
        // 2. Count pending/in progress/done
        // 3. Return a summary
        
        let response = "You have 2 pending requests and 1 completed request. Open the app to see details."
        
        return .result(value: response)
    }
}

/// App Intent for opening the password vault
struct OpenVaultIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Password Vault"
    static var description: IntentDescription = IntentDescription(
        "Open the secure password vault",
        categoryName: "Security"
    )
    
    func perform() async throws -> some IntentResult {
        // This would open the app to the vault view
        return .result(value: "Opening Password Vault...")
    }
}

/// App Intent for generating a secure password
struct GeneratePasswordIntent: AppIntent {
    static var title: LocalizedStringResource = "Generate Password"
    static var description: IntentDescription = IntentDescription(
        "Generate a secure password",
        categoryName: "Security"
    )
    
    @Parameter(title: "Length", description: "Password length", default: 16)
    var length: Int
    
    @Parameter(title: "Include Symbols", description: "Include special characters", default: true)
    var includeSymbols: Bool
    
    init() {
        self.length = 16
        self.includeSymbols = true
    }
    
    init(length: Int, includeSymbols: Bool = true) {
        self.length = length
        self.includeSymbols = includeSymbols
    }
    
    func perform() async throws -> some IntentResult {
        let characters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        let symbols = includeSymbols ? "!@#$%^&*" : ""
        let allCharacters = characters + symbols
        
        let password = String((0..<length).map { _ in allCharacters.randomElement()! })
        
        return .result(value: password)
    }
}

// MARK: - App Shortcuts

struct GrandparentAIShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AskTechHelperIntent(),
            phrases: [
                "Ask \(.applicationName) for help with \(\.$question)",
                "Get tech help for \(\.$question)",
                "Help me with \(\.$question)"
            ],
            shortTitle: "Ask Tech Helper",
            systemImageName: "questionmark.circle"
        )
        
        AppShortcut(
            intent: QuickTechHelpIntent(),
            phrases: [
                "Quick tech help for \(\.$problemType)",
                "Get help with \(\.$problemType) problems"
            ],
            shortTitle: "Quick Help",
            systemImageName: "bolt"
        )
        
        AppShortcut(
            intent: OpenTechHelperIntent(),
            phrases: [
                "Open tech helper",
                "Open \(.applicationName) tech helper"
            ],
            shortTitle: "Open Tech Helper",
            systemImageName: "questionmark.circle.fill"
        )
        
        AppShortcut(
            intent: CheckWorkOrdersIntent(),
            phrases: [
                "Check my work orders",
                "Check help requests",
                "Status of my requests"
            ],
            shortTitle: "Check Requests",
            systemImageName: "doc.text"
        )
        
        AppShortcut(
            intent: OpenVaultIntent(),
            phrases: [
                "Open password vault",
                "Open secure vault",
                "Show my passwords"
            ],
            shortTitle: "Open Vault",
            systemImageName: "lock.shield"
        )
        
        AppShortcut(
            intent: GeneratePasswordIntent(),
            phrases: [
                "Generate password",
                "Create secure password",
                "New password"
            ],
            shortTitle: "Generate Password",
            systemImageName: "key"
        )
    }
}
