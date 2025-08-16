import SwiftUI

/// Main content view with navigation to all app features
struct ContentView: View {
    @EnvironmentObject var workOrderStore: WorkOrderStore
    @EnvironmentObject var vaultManager: VaultManager
    @EnvironmentObject var speechService: SpeechService
    @EnvironmentObject var ttsService: TTSService
    
    @State private var showingRequestHelp = false
    @State private var showingTechHelper = false
    @State private var showingPastRequests = false
    @State private var showingSettings = false
    @State private var showingVault = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: AppConstants.defaultPadding) {
                    // Header
                    headerSection
                    
                    // Main buttons
                    mainButtonsSection
                    
                    // Optional call grandson button
                    callGrandsonSection
                    
                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle("GrandparentAI")
            .navigationBarTitleDisplayMode(.large)
            .background(Color.primaryBackground)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(isPresented: $showingRequestHelp) {
            RequestHelpView()
                .environmentObject(workOrderStore)
                .environmentObject(speechService)
        }
        .sheet(isPresented: $showingTechHelper) {
            TechHelperView()
                .environmentObject(speechService)
                .environmentObject(ttsService)
        }
        .sheet(isPresented: $showingPastRequests) {
            NavigationView {
                OrdersListView()
                    .environmentObject(workOrderStore)
            }
        }
        .sheet(isPresented: $showingVault) {
            NavigationView {
                VaultListView()
                    .environmentObject(vaultManager)
            }
        }
        .sheet(isPresented: $showingSettings) {
            NavigationView {
                SettingsView()
                    .environmentObject(workOrderStore)
                    .environmentObject(vaultManager)
                    .environmentObject(speechService)
                    .environmentObject(ttsService)
            }
        }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: 8) {
            Image(systemName: "heart.fill")
                .font(.system(size: 60))
                .foregroundColor(.red)
                .accessibilityHidden(true)
            
            Text("How can I help you today?")
                .font(.title2)
                .fontWeight(.medium)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.vertical, 20)
    }
    
    // MARK: - Main Buttons Section
    
    private var mainButtonsSection: some View {
        VStack(spacing: 16) {
            // Request Help
            LargeButton(
                title: "Request Help",
                subtitle: "Submit a work order",
                icon: "plus.circle.fill",
                color: .blue
            ) {
                showingRequestHelp = true
            }
            .accessibilityHint("Create a new help request with title, details, and optional photo")
            
            // Ask Tech Helper
            LargeButton(
                title: "Ask Tech Helper",
                subtitle: "Get step-by-step guidance",
                icon: "questionmark.circle.fill",
                color: .green
            ) {
                showingTechHelper = true
            }
            .accessibilityHint("Ask for technical help with voice or text input")
            
            // Past Requests
            LargeButton(
                title: "Past Requests",
                subtitle: "View your help requests",
                icon: "list.bullet.circle.fill",
                color: .orange
            ) {
                showingPastRequests = true
            }
            .accessibilityHint("View and manage your previous help requests")
            
            // Password Vault
            LargeButton(
                title: "Password Vault",
                subtitle: "Secure password storage",
                icon: "lock.shield.fill",
                color: .purple
            ) {
                showingVault = true
            }
            .accessibilityHint("Securely store and manage your passwords")
        }
    }
    
    // MARK: - Call Grandson Section
    
    private var callGrandsonSection: some View {
        VStack(spacing: 12) {
            Divider()
                .padding(.vertical, 8)
            
            Text("Need immediate help?")
                .font(.headline)
                .foregroundColor(.secondaryText)
            
            Button(action: callGrandson) {
                HStack {
                    Image(systemName: "phone.fill")
                        .font(.title2)
                    Text("Call Grandson")
                        .font(.headline)
                        .fontWeight(.semibold)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: AppConstants.largeButtonHeight)
                .background(Color.destructiveButton)
                .cornerRadius(AppConstants.cornerRadius)
            }
            .accessibilityHint("Call your grandson for immediate assistance")
        }
    }
    
    // MARK: - Actions
    
    private func callGrandson() {
        // In a real app, this would call a stored phone number
        // For now, we'll use a placeholder
        let phoneNumber = "tel:+1234567890"
        if let url = URL(string: phoneNumber),
           UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        }
    }
}

// MARK: - Settings Button

extension ContentView {
    var settingsButton: some View {
        Button(action: { showingSettings = true }) {
            Image(systemName: "gearshape.fill")
                .font(.title2)
                .foregroundColor(.primaryText)
        }
        .accessibilityLabel("Settings")
        .accessibilityHint("Configure app settings and preferences")
    }
}

// MARK: - Preview

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(WorkOrderStore.preview())
            .environmentObject(VaultManager.preview())
            .environmentObject(SpeechService.preview())
            .environmentObject(TTSService.preview())
    }
}
