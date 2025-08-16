import SwiftUI

/// Password vault list view with biometric authentication
struct VaultListView: View {
    @EnvironmentObject var vaultManager: VaultManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedVaultItem: VaultItem?
    @State private var showingDetail = false
    @State private var showingAdd = false
    @State private var showingUnlockAlert = false
    @State private var isUnlocking = false
    @State private var searchText = ""
    
    var body: some View {
        NavigationView {
            Group {
                if vaultManager.isLocked {
                    lockScreen
                } else {
                    vaultContent
                }
            }
            .navigationTitle("Password Vault")
            .navigationBarTitleDisplayMode(.large)
            .background(Color.primaryBackground)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                    .accessibilityLabel("Close password vault")
                }
                
                if vaultManager.isUnlocked {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Add") {
                            showingAdd = true
                        }
                        .accessibilityLabel("Add new password")
                    }
                }
            }
        }
        .task {
            await unlockVault()
        }
        .sheet(isPresented: $showingDetail) {
            if let vaultItem = selectedVaultItem {
                VaultDetailView(vaultItem: vaultItem)
                    .environmentObject(vaultManager)
            }
        }
        .sheet(isPresented: $showingAdd) {
            VaultEditView(mode: .add)
                .environmentObject(vaultManager)
        }
        .alert("Unlock Vault", isPresented: $showingUnlockAlert) {
            Button("Try Again") {
                Task {
                    await unlockVault()
                }
            }
            Button("Cancel") {
                dismiss()
            }
        } message: {
            Text("Please use Face ID or Touch ID to unlock your password vault.")
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
            // Auto-lock when app goes to background
            vaultManager.lock()
        }
    }
    
    // MARK: - Lock Screen
    
    private var lockScreen: some View {
        VStack(spacing: 30) {
            // Lock icon
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 80))
                .foregroundColor(.red)
                .accessibilityHidden(true)
            
            // Title
            Text("Password Vault Locked")
                .font(.title)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            
            // Description
            Text("Use Face ID or Touch ID to unlock your secure password vault.")
                .font(.body)
                .foregroundColor(.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            // Unlock button
            ActionButton(
                title: isUnlocking ? "Unlocking..." : "Unlock Vault",
                icon: isUnlocking ? "hourglass" : "faceid",
                color: .blue
            ) {
                Task {
                    await unlockVault()
                }
            }
            .disabled(isUnlocking)
            .accessibilityHint("Use biometric authentication to unlock vault")
            
            // Statistics (if available)
            if let statistics = vaultManager.statistics {
                VStack(spacing: 8) {
                    Text("Vault Statistics")
                        .font(.headline)
                        .foregroundColor(.primaryText)
                    
                    HStack(spacing: 20) {
                        VStack {
                            Text("\(statistics.totalItems)")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                            Text("Passwords")
                                .font(.caption)
                                .foregroundColor(.secondaryText)
                        }
                        
                        VStack {
                            Text("\(statistics.securityScore)%")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(statistics.securityScore >= 80 ? .green : .orange)
                            Text("Security")
                                .font(.caption)
                                .foregroundColor(.secondaryText)
                        }
                    }
                }
                .padding()
                .background(Color.secondaryBackground)
                .cornerRadius(AppConstants.cornerRadius)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.primaryBackground)
    }
    
    // MARK: - Vault Content
    
    private var vaultContent: some View {
        VStack(spacing: 0) {
            // Search bar
            searchBar
            
            // Content
            if vaultManager.isEmpty {
                emptyStateView
            } else {
                vaultList
            }
        }
    }
    
    // MARK: - Search Bar
    
    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondaryText)
            
            TextField("Search passwords...", text: $searchText)
                .textFieldStyle(PlainTextFieldStyle())
                .accessibilityLabel("Search passwords")
        }
        .padding()
        .background(Color.secondaryBackground)
        .cornerRadius(AppConstants.cornerRadius)
        .padding(.horizontal)
        .padding(.bottom, 10)
    }
    
    // MARK: - Empty State
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.shield")
                .font(.system(size: 80))
                .foregroundColor(.secondaryText)
                .accessibilityHidden(true)
            
            Text("No Passwords Yet")
                .font(.title2)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            
            Text("Add your first password to get started. Your passwords are encrypted and secure.")
                .font(.body)
                .foregroundColor(.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            ActionButton(
                title: "Add Password",
                icon: "plus.circle.fill",
                color: .blue
            ) {
                showingAdd = true
            }
            .padding(.top, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.primaryBackground)
    }
    
    // MARK: - Vault List
    
    private var vaultList: some View {
        List {
            let filteredItems = searchText.isEmpty ? 
                vaultManager.getAllItems() : 
                vaultManager.search(query: searchText)
            
            ForEach(filteredItems) { vaultItem in
                VaultRowView(vaultItem: vaultItem)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        selectedVaultItem = vaultItem
                        showingDetail = true
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(vaultItem.name), username: \(vaultItem.username)")
                    .accessibilityHint("Tap to view password details")
            }
        }
        .listStyle(PlainListStyle())
        .refreshable {
            // Refresh vault data
        }
    }
    
    // MARK: - Actions
    
    private func unlockVault() async {
        isUnlocking = true
        
        let success = await vaultManager.unlock()
        
        await MainActor.run {
            isUnlocking = false
            
            if !success {
                showingUnlockAlert = true
            }
        }
    }
}

// MARK: - Vault Row View

struct VaultRowView: View {
    let vaultItem: VaultItem
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon with initials
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Text(vaultItem.initials)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.blue)
            }
            .accessibilityHidden(true)
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(vaultItem.name)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primaryText)
                    .lineLimit(1)
                
                Text(vaultItem.username)
                    .font(.subheadline)
                    .foregroundColor(.secondaryText)
                    .lineLimit(1)
                
                HStack(spacing: 8) {
                    // Password strength indicator
                    HStack(spacing: 4) {
                        Circle()
                            .fill(vaultItem.passwordStrength.color)
                            .frame(width: 8, height: 8)
                        
                        Text(vaultItem.passwordStrength.rawValue)
                            .font(.caption)
                            .foregroundColor(.secondaryText)
                    }
                    
                    // Last modified
                    Text("Updated \(formatDate(vaultItem.lastModified))")
                        .font(.caption)
                        .foregroundColor(.secondaryText)
                }
            }
            
            Spacer()
            
            // Chevron
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondaryText)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}

// MARK: - Preview

struct VaultListView_Previews: PreviewProvider {
    static var previews: some View {
        VaultListView()
            .environmentObject(VaultManager.preview())
    }
}
