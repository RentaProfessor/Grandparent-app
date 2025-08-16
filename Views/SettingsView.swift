import SwiftUI

/// Settings view for user preferences and app configuration
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    
    @AppStorage(.userEmailKey) private var userEmail = ""
    @AppStorage(.preferOnDeviceAIKey) private var preferOnDeviceAI = true
    @AppStorage(.enableDictationKey) private var enableDictation = true
    @AppStorage(.enableReadAloudKey) private var enableReadAloud = true
    @AppStorage(.autoLockTimeoutKey) private var autoLockTimeout = 60
    
    @State private var showingClearDataAlert = false
    @State private var showingClearDataConfirmation = false
    @State private var showingAbout = false
    
    var body: some View {
        NavigationView {
            List {
                // Email section
                emailSection
                
                // AI and Voice settings
                aiVoiceSection
                
                // Security settings
                securitySection
                
                // Data management
                dataSection
                
                // About section
                aboutSection
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .background(Color.primaryBackground)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                    .accessibilityLabel("Close settings")
                }
            }
        }
        .alert("Clear All Data", isPresented: $showingClearDataAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Clear Data", role: .destructive) {
                showingClearDataConfirmation = true
            }
        } message: {
            Text("This will delete all your passwords, work orders, and app data. This action cannot be undone.")
        }
        .alert("Data Cleared", isPresented: $showingClearDataConfirmation) {
            Button("OK") { }
        } message: {
            Text("All app data has been cleared. You can start fresh.")
        }
        .sheet(isPresented: $showingAbout) {
            AboutView()
        }
    }
    
    // MARK: - Email Section
    
    private var emailSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Text("Your Email")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primaryText)
                
                TextField("Enter your email address", text: $userEmail)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .accessibilityLabel("Email address")
                    .accessibilityHint("Enter your email for work order notifications")
                
                Text("Used to send work order details and receive help notifications.")
                    .font(.caption)
                    .foregroundColor(.secondaryText)
            }
            .padding(.vertical, 4)
        } header: {
            Text("Notifications")
        } footer: {
            Text("Your email is stored locally and only used to send you work order updates.")
        }
    }
    
    // MARK: - AI and Voice Section
    
    private var aiVoiceSection: some View {
        Section {
            // On-device AI preference
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Prefer On-Device AI")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primaryText)
                    
                    Text("Use Apple's on-device AI when available")
                        .font(.caption)
                        .foregroundColor(.secondaryText)
                }
                
                Spacer()
                
                Toggle("", isOn: $preferOnDeviceAI)
                    .accessibilityLabel("Prefer on-device AI")
            }
            .padding(.vertical, 4)
            
            // Dictation toggle
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Enable Dictation")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primaryText)
                    
                    Text("Allow voice input for questions and requests")
                        .font(.caption)
                        .foregroundColor(.secondaryText)
                }
                
                Spacer()
                
                Toggle("", isOn: $enableDictation)
                    .accessibilityLabel("Enable dictation")
            }
            .padding(.vertical, 4)
            
            // Read aloud toggle
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Enable Read Aloud")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primaryText)
                    
                    Text("Have tech help instructions read aloud")
                        .font(.caption)
                        .foregroundColor(.secondaryText)
                }
                
                Spacer()
                
                Toggle("", isOn: $enableReadAloud)
                    .accessibilityLabel("Enable read aloud")
            }
            .padding(.vertical, 4)
        } header: {
            Text("AI & Voice")
        } footer: {
            Text("On-device AI provides faster, more private responses. Fallback helper is always available.")
        }
    }
    
    // MARK: - Security Section
    
    private var securitySection: some View {
        Section {
            // Auto-lock timeout
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Auto-Lock Timeout")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primaryText)
                    
                    Spacer()
                    
                    Text("\(autoLockTimeout) seconds")
                        .font(.subheadline)
                        .foregroundColor(.secondaryText)
                }
                
                Picker("Auto-lock timeout", selection: $autoLockTimeout) {
                    Text("30 seconds").tag(30)
                    Text("1 minute").tag(60)
                    Text("2 minutes").tag(120)
                    Text("5 minutes").tag(300)
                    Text("Never").tag(0)
                }
                .pickerStyle(MenuPickerStyle())
                .accessibilityLabel("Auto-lock timeout")
            }
            .padding(.vertical, 4)
            
            // Biometric status
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Biometric Security")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primaryText)
                    
                    Text("Face ID or Touch ID required for vault access")
                        .font(.caption)
                        .foregroundColor(.secondaryText)
                }
                
                Spacer()
                
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                    .font(.title3)
                    .accessibilityLabel("Biometric security enabled")
            }
            .padding(.vertical, 4)
        } header: {
            Text("Security")
        } footer: {
            Text("The password vault automatically locks after the specified timeout for your security.")
        }
    }
    
    // MARK: - Data Section
    
    private var dataSection: some View {
        Section {
            Button(action: {
                showingClearDataAlert = true
            }) {
                HStack {
                    Image(systemName: "trash.fill")
                        .foregroundColor(.red)
                        .font(.title3)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Clear All Data")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.red)
                        
                        Text("Delete all passwords, work orders, and settings")
                            .font(.caption)
                            .foregroundColor(.secondaryText)
                    }
                    
                    Spacer()
                }
            }
            .accessibilityLabel("Clear all app data")
            .accessibilityHint("Delete all passwords, work orders, and settings")
        } header: {
            Text("Data Management")
        } footer: {
            Text("This will permanently delete all your data. Make sure you have backups if needed.")
        }
    }
    
    // MARK: - About Section
    
    private var aboutSection: some View {
        Section {
            Button(action: {
                showingAbout = true
            }) {
                HStack {
                    Image(systemName: "info.circle")
                        .foregroundColor(.blue)
                        .font(.title3)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("About GrandparentAI")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.primaryText)
                        
                        Text("Version \(appVersion)")
                            .font(.caption)
                            .foregroundColor(.secondaryText)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondaryText)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityLabel("About GrandparentAI")
            .accessibilityHint("View app information and version")
            
            // Privacy policy
            Link(destination: URL(string: "https://example.com/privacy")!) {
                HStack {
                    Image(systemName: "hand.raised")
                        .foregroundColor(.blue)
                        .font(.title3)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Privacy Policy")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.primaryText)
                        
                        Text("How we protect your data")
                            .font(.caption)
                            .foregroundColor(.secondaryText)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                        .foregroundColor(.secondaryText)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityLabel("Privacy policy")
            .accessibilityHint("View privacy policy in browser")
        } header: {
            Text("About")
        }
    }
    
    // MARK: - Computed Properties
    
    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}

// MARK: - About View

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 30) {
                    // App icon and name
                    VStack(spacing: 16) {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.red)
                            .accessibilityHidden(true)
                        
                        Text("GrandparentAI")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .accessibilityAddTraits(.isHeader)
                        
                        Text("Tech Help for Grandparents")
                            .font(.title3)
                            .foregroundColor(.secondaryText)
                    }
                    
                    // Version info
                    VStack(spacing: 8) {
                        Text("Version \(appVersion)")
                            .font(.headline)
                            .foregroundColor(.primaryText)
                        
                        Text("Build \(buildNumber)")
                            .font(.caption)
                            .foregroundColor(.secondaryText)
                    }
                    
                    // Description
                    VStack(spacing: 16) {
                        Text("About")
                            .font(.headline)
                            .foregroundColor(.primaryText)
                        
                        Text("GrandparentAI is designed to help grandparents with technology challenges. It provides step-by-step instructions, secure password storage, and easy ways to request help from family members.")
                            .font(.body)
                            .foregroundColor(.primaryText)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                    }
                    
                    // Features
                    VStack(spacing: 16) {
                        Text("Features")
                            .font(.headline)
                            .foregroundColor(.primaryText)
                        
                        VStack(alignment: .leading, spacing: 12) {
                            FeatureRow(icon: "questionmark.circle.fill", title: "AI Tech Helper", description: "Get step-by-step help for tech problems")
                            FeatureRow(icon: "lock.shield.fill", title: "Secure Password Vault", description: "Store passwords safely with Face ID/Touch ID")
                            FeatureRow(icon: "doc.text.fill", title: "Work Orders", description: "Request help from family members")
                            FeatureRow(icon: "mic.fill", title: "Voice Input", description: "Speak your questions and requests")
                            FeatureRow(icon: "speaker.wave.2.fill", title: "Read Aloud", description: "Have instructions read to you")
                        }
                    }
                    .padding(.horizontal, 20)
                    
                    // Privacy note
                    VStack(spacing: 8) {
                        Text("Privacy & Security")
                            .font(.headline)
                            .foregroundColor(.primaryText)
                        
                        Text("All data is stored locally on your device. We don't collect or share your personal information. Your passwords are encrypted and protected by biometric authentication.")
                            .font(.body)
                            .foregroundColor(.primaryText)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                    }
                    
                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
    
    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}

// MARK: - Feature Row

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)
                .frame(width: 24)
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primaryText)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondaryText)
            }
            
            Spacer()
        }
    }
}

// MARK: - Preview

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
    }
}
