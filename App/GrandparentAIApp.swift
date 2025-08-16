import SwiftUI

@main
struct GrandparentAIApp: App {
    // Shared stores and services
    @StateObject private var workOrderStore = WorkOrderStore()
    @StateObject private var vaultManager = VaultManager()
    @StateObject private var speechService = SpeechService()
    @StateObject private var ttsService = TTSService()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(workOrderStore)
                .environmentObject(vaultManager)
                .environmentObject(speechService)
                .environmentObject(ttsService)
                .task {
                    // Load data on app startup
                    await workOrderStore.loadWorkOrders()
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
                    // Lock vault when app goes to background
                    vaultManager.lock()
                }
        }
    }
}

// MARK: - App Storage Keys

extension String {
    // Settings keys
    static let userEmailKey = "user_email"
    static let preferOnDeviceAIKey = "prefer_on_device_ai"
    static let enableDictationKey = "enable_dictation"
    static let enableReadAloudKey = "enable_read_aloud"
    
    // Internal keys
    static let hasCompletedOnboardingKey = "has_completed_onboarding"
    static let lastVaultAccessKey = "last_vault_access"
}

// MARK: - App Constants

enum AppConstants {
    static let appName = "GrandparentAI"
    static let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    static let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    static let versionString = "Version \(version) (\(build))"
    
    // UI Constants
    static let largeButtonHeight: CGFloat = 68
    static let minimumTouchTarget: CGFloat = 48
    static let cornerRadius: CGFloat = 12
    static let defaultPadding: CGFloat = 16
    
    // Security Constants
    static let vaultAutoLockSeconds: TimeInterval = 60
    static let maxPasswordAttempts = 3
    
    // Speech Constants
    static let speechTimeoutSeconds: TimeInterval = 30
    static let maxSpeechDurationSeconds: TimeInterval = 60
    
    // Photo Constants
    static let maxPhotoSizeBytes = 5 * 1024 * 1024 // 5MB
    static let photoCompressionQuality: CGFloat = 0.8
}

// MARK: - Color Extensions

extension Color {
    // App-specific colors for accessibility
    static let primaryButton = Color.blue
    static let secondaryButton = Color.gray
    static let destructiveButton = Color.red
    static let successButton = Color.green
    
    static let primaryBackground = Color(.systemBackground)
    static let secondaryBackground = Color(.secondarySystemBackground)
    static let tertiaryBackground = Color(.tertiarySystemBackground)
    
    static let primaryText = Color(.label)
    static let secondaryText = Color(.secondaryLabel)
    static let tertiaryText = Color(.tertiaryLabel)
    
    // Status colors
    static let pendingStatus = Color.orange
    static let inProgressStatus = Color.blue
    static let doneStatus = Color.green
    
    // Vault colors
    static let vaultLocked = Color.red
    static let vaultUnlocked = Color.green
}

// MARK: - Font Extensions

extension Font {
    // App-specific fonts that scale with Dynamic Type
    static let largeTitle = Font.largeTitle.weight(.bold)
    static let title = Font.title.weight(.semibold)
    static let headline = Font.headline.weight(.medium)
    static let body = Font.body
    static let caption = Font.caption
    
    // Button fonts
    static let buttonLarge = Font.title2.weight(.semibold)
    static let buttonMedium = Font.headline.weight(.medium)
    static let buttonSmall = Font.body.weight(.medium)
}
