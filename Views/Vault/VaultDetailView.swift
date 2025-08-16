import SwiftUI

/// Detail view for displaying password information with reveal/copy functionality
struct VaultDetailView: View {
    @EnvironmentObject var vaultManager: VaultManager
    @Environment(\.dismiss) private var dismiss
    
    let vaultItem: VaultItem
    
    @State private var showingPassword = false
    @State private var showingEdit = false
    @State private var showingDeleteAlert = false
    @State private var showingCopyAlert = false
    @State private var copiedField = ""
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Header with icon
                    headerSection
                    
                    // Password details
                    detailsSection
                    
                    // Security info
                    securitySection
                    
                    // Action buttons
                    actionButtonsSection
                    
                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle("Password Details")
            .navigationBarTitleDisplayMode(.large)
            .background(Color.primaryBackground)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Back") {
                        dismiss()
                    }
                    .accessibilityLabel("Go back to password list")
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("Edit") {
                            showingEdit = true
                        }
                        
                        Button("Copy Username") {
                            copyToClipboard(vaultItem.username, field: "username")
                        }
                        
                        Button("Copy Password") {
                            copyToClipboard(vaultItem.password, field: "password")
                        }
                        
                        Button("Delete", role: .destructive) {
                            showingDeleteAlert = true
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.title2)
                            .foregroundColor(.primaryText)
                    }
                    .accessibilityLabel("More options")
                }
            }
        }
        .sheet(isPresented: $showingEdit) {
            VaultEditView(mode: .edit(vaultItem))
                .environmentObject(vaultManager)
        }
        .alert("Delete Password", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deletePassword()
            }
        } message: {
            Text("Are you sure you want to delete this password? This action cannot be undone.")
        }
        .alert("Copied to Clipboard", isPresented: $showingCopyAlert) {
            Button("OK") { }
        } message: {
            Text("\(copiedField) has been copied to your clipboard.")
        }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: 16) {
            // Icon with initials
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.2))
                    .frame(width: 80, height: 80)
                
                Text(vaultItem.initials)
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.blue)
            }
            .accessibilityHidden(true)
            
            // Name
            Text(vaultItem.name)
                .font(.title2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            
            // Category
            if let category = vaultItem.category {
                HStack(spacing: 6) {
                    Image(systemName: category.icon)
                        .font(.caption)
                        .foregroundColor(.blue)
                    
                    Text(category.rawValue)
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(12)
            }
        }
        .padding()
        .background(Color.secondaryBackground)
        .cornerRadius(AppConstants.cornerRadius)
    }
    
    // MARK: - Details Section
    
    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Login Information")
                .font(.headline)
                .foregroundColor(.primaryText)
            
            // Username
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Username")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primaryText)
                    
                    Spacer()
                    
                    Button("Copy") {
                        copyToClipboard(vaultItem.username, field: "Username")
                    }
                    .font(.caption)
                    .foregroundColor(.blue)
                    .accessibilityLabel("Copy username")
                }
                
                Text(vaultItem.username)
                    .font(.body)
                    .foregroundColor(.primaryText)
                    .padding()
                    .background(Color.tertiaryBackground)
                    .cornerRadius(AppConstants.cornerRadius)
                    .contextMenu {
                        Button("Copy") {
                            copyToClipboard(vaultItem.username, field: "Username")
                        }
                    }
            }
            
            // Password
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Password")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primaryText)
                    
                    Spacer()
                    
                    Button(showingPassword ? "Hide" : "Show") {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showingPassword.toggle()
                        }
                    }
                    .font(.caption)
                    .foregroundColor(.blue)
                    .accessibilityLabel(showingPassword ? "Hide password" : "Show password")
                    
                    Button("Copy") {
                        copyToClipboard(vaultItem.password, field: "Password")
                    }
                    .font(.caption)
                    .foregroundColor(.blue)
                    .accessibilityLabel("Copy password")
                }
                
                HStack {
                    Text(showingPassword ? vaultItem.password : String(repeating: "•", count: vaultItem.password.count))
                        .font(.body)
                        .foregroundColor(.primaryText)
                        .fontFamily(.monospaced)
                    
                    Spacer()
                }
                .padding()
                .background(Color.tertiaryBackground)
                .cornerRadius(AppConstants.cornerRadius)
                .contextMenu {
                    Button(showingPassword ? "Hide" : "Show") {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showingPassword.toggle()
                        }
                    }
                    
                    Button("Copy") {
                        copyToClipboard(vaultItem.password, field: "Password")
                    }
                }
            }
            
            // Notes (if any)
            if !vaultItem.notes.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Notes")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primaryText)
                    
                    Text(vaultItem.notes)
                        .font(.body)
                        .foregroundColor(.primaryText)
                        .multilineTextAlignment(.leading)
                        .padding()
                        .background(Color.tertiaryBackground)
                        .cornerRadius(AppConstants.cornerRadius)
                }
            }
        }
        .padding()
        .background(Color.secondaryBackground)
        .cornerRadius(AppConstants.cornerRadius)
    }
    
    // MARK: - Security Section
    
    private var securitySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Security Information")
                .font(.headline)
                .foregroundColor(.primaryText)
            
            // Password strength
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Password Strength")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primaryText)
                    
                    Spacer()
                    
                    HStack(spacing: 4) {
                        Circle()
                            .fill(vaultItem.passwordStrength.color)
                            .frame(width: 12, height: 12)
                        
                        Text(vaultItem.passwordStrength.rawValue)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(vaultItem.passwordStrength.color)
                    }
                }
                
                // Strength bar
                HStack(spacing: 4) {
                    ForEach(0..<4, id: \.self) { index in
                        Rectangle()
                            .fill(strengthColor(for: index))
                            .frame(height: 4)
                            .cornerRadius(2)
                    }
                }
            }
            
            // Creation date
            VStack(alignment: .leading, spacing: 8) {
                Text("Created")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primaryText)
                
                Text(formatDate(vaultItem.createdAt))
                    .font(.body)
                    .foregroundColor(.secondaryText)
            }
            
            // Last modified
            VStack(alignment: .leading, spacing: 8) {
                Text("Last Modified")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primaryText)
                
                Text(formatDate(vaultItem.lastModified))
                    .font(.body)
                    .foregroundColor(.secondaryText)
            }
        }
        .padding()
        .background(Color.secondaryBackground)
        .cornerRadius(AppConstants.cornerRadius)
    }
    
    // MARK: - Action Buttons Section
    
    private var actionButtonsSection: some View {
        VStack(spacing: 12) {
            // Edit button
            ActionButton(
                title: "Edit Password",
                icon: "pencil",
                color: .blue
            ) {
                showingEdit = true
            }
            .accessibilityHint("Edit this password")
            
            // Copy username button
            ActionButton(
                title: "Copy Username",
                icon: "doc.on.doc",
                color: .green
            ) {
                copyToClipboard(vaultItem.username, field: "Username")
            }
            .accessibilityHint("Copy username to clipboard")
            
            // Copy password button
            ActionButton(
                title: "Copy Password",
                icon: "lock.doc",
                color: .purple
            ) {
                copyToClipboard(vaultItem.password, field: "Password")
            }
            .accessibilityHint("Copy password to clipboard")
            
            // Delete button
            ActionButton(
                title: "Delete Password",
                icon: "trash.fill",
                color: .red,
                isDestructive: true
            ) {
                showingDeleteAlert = true
            }
            .accessibilityHint("Delete this password permanently")
        }
    }
    
    // MARK: - Actions
    
    private func copyToClipboard(_ text: String, field: String) {
        UIPasteboard.general.string = text
        copiedField = field
        showingCopyAlert = true
    }
    
    private func deletePassword() {
        Task {
            await vaultManager.delete(vaultItem)
            await MainActor.run {
                dismiss()
            }
        }
    }
    
    private func strengthColor(for index: Int) -> Color {
        let strength = vaultItem.passwordStrength
        let maxBars: Int
        
        switch strength {
        case .weak:
            maxBars = 1
        case .medium:
            maxBars = 2
        case .strong:
            maxBars = 4
        case .unknown:
            maxBars = 0
        }
        
        if index < maxBars {
            return strength.color
        } else {
            return Color(.systemGray5)
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Preview

struct VaultDetailView_Previews: PreviewProvider {
    static var previews: some View {
        VaultDetailView(vaultItem: VaultItem(
            name: "Gmail",
            username: "grandma@gmail.com",
            password: "securepassword123",
            notes: "Personal email account"
        ))
        .environmentObject(VaultManager.preview())
    }
}
