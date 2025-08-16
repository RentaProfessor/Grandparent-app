import SwiftUI

/// Edit view for adding and editing password entries
struct VaultEditView: View {
    @EnvironmentObject var vaultManager: VaultManager
    @Environment(\.dismiss) private var dismiss
    
    enum Mode {
        case add
        case edit(VaultItem)
    }
    
    let mode: Mode
    
    @State private var name = ""
    @State private var username = ""
    @State private var password = ""
    @State private var notes = ""
    @State private var category: VaultItem.Category = .other
    @State private var showingPassword = false
    @State private var showingDiscardAlert = false
    @State private var showingSaveAlert = false
    @State private var isSaving = false
    
    private var isEditing: Bool {
        if case .edit = mode { return true }
        return false
    }
    
    private var hasChanges: Bool {
        if case .edit(let item) = mode {
            return name != item.name ||
                   username != item.username ||
                   password != item.password ||
                   notes != item.notes ||
                   category != item.category
        }
        return !name.isEmpty || !username.isEmpty || !password.isEmpty || !notes.isEmpty
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    headerSection
                    
                    // Form fields
                    formSection
                    
                    // Security info
                    securitySection
                    
                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle(isEditing ? "Edit Password" : "Add Password")
            .navigationBarTitleDisplayMode(.large)
            .background(Color.primaryBackground)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        if hasChanges {
                            showingDiscardAlert = true
                        } else {
                            dismiss()
                        }
                    }
                    .accessibilityLabel("Cancel changes")
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(isEditing ? "Save" : "Add") {
                        savePassword()
                    }
                    .disabled(!isValid || isSaving)
                    .accessibilityLabel(isEditing ? "Save changes" : "Add password")
                }
            }
        }
        .onAppear {
            loadExistingData()
        }
        .alert("Discard Changes?", isPresented: $showingDiscardAlert) {
            Button("Discard", role: .destructive) {
                dismiss()
            }
            Button("Keep Editing", role: .cancel) { }
        } message: {
            Text("Are you sure you want to discard your changes?")
        }
        .alert("Password Saved", isPresented: $showingSaveAlert) {
            Button("OK") {
                dismiss()
            }
        } message: {
            Text("Your password has been saved securely.")
        }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: isEditing ? "pencil.circle.fill" : "plus.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.blue)
                .accessibilityHidden(true)
            
            Text(isEditing ? "Edit Password" : "Add New Password")
                .font(.title2)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            
            Text("Your password will be encrypted and stored securely.")
                .font(.body)
                .foregroundColor(.secondaryText)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 20)
    }
    
    // MARK: - Form Section
    
    private var formSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Password Information")
                .font(.headline)
                .foregroundColor(.primaryText)
            
            // Name field
            VStack(alignment: .leading, spacing: 8) {
                Text("Name")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primaryText)
                
                TextField("e.g., Gmail, Netflix, Bank Account", text: $name)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .accessibilityLabel("Password name")
                    .accessibilityHint("Enter a friendly name for this password")
            }
            
            // Category field
            VStack(alignment: .leading, spacing: 8) {
                Text("Category")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primaryText)
                
                Picker("Category", selection: $category) {
                    ForEach(VaultItem.Category.allCases, id: \.self) { category in
                        HStack {
                            Image(systemName: category.icon)
                            Text(category.rawValue)
                        }
                        .tag(category)
                    }
                }
                .pickerStyle(MenuPickerStyle())
                .accessibilityLabel("Password category")
            }
            
            // Username field
            VStack(alignment: .leading, spacing: 8) {
                Text("Username or Email")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primaryText)
                
                TextField("Enter username or email", text: $username)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .accessibilityLabel("Username or email")
                    .accessibilityHint("Enter the username or email for this account")
            }
            
            // Password field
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
                }
                
                HStack {
                    if showingPassword {
                        TextField("Enter password", text: $password)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .font(.system(.body, design: .monospaced))
                    } else {
                        SecureField("Enter password", text: $password)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .font(.system(.body, design: .monospaced))
                    }
                    
                    Button("Generate") {
                        password = generateSecurePassword()
                    }
                    .font(.caption)
                    .foregroundColor(.green)
                    .accessibilityLabel("Generate secure password")
                }
                .accessibilityLabel("Password field")
                .accessibilityHint("Enter or generate a secure password")
            }
            
            // Notes field
            VStack(alignment: .leading, spacing: 8) {
                Text("Notes (Optional)")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primaryText)
                
                TextEditor(text: $notes)
                    .frame(minHeight: 80)
                    .padding(8)
                    .background(Color(.systemGray6))
                    .cornerRadius(AppConstants.cornerRadius)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppConstants.cornerRadius)
                            .stroke(Color(.systemGray4), lineWidth: 1)
                    )
                    .overlay(
                        Group {
                            if notes.isEmpty {
                                Text("Add any additional notes...")
                                    .foregroundColor(.secondaryText)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .allowsHitTesting(false)
                            }
                        },
                        alignment: .topLeading
                    )
                    .accessibilityLabel("Notes field")
                    .accessibilityHint("Add optional notes about this password")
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
            if !password.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Password Strength")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.primaryText)
                        
                        Spacer()
                        
                        let strength = VaultItem.passwordStrength(for: password)
                        HStack(spacing: 4) {
                            Circle()
                                .fill(strength.color)
                                .frame(width: 12, height: 12)
                            
                            Text(strength.rawValue)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(strength.color)
                        }
                    }
                    
                    // Strength bar
                    HStack(spacing: 4) {
                        ForEach(0..<4, id: \.self) { index in
                            Rectangle()
                                .fill(strengthColor(for: index, strength: VaultItem.passwordStrength(for: password)))
                                .frame(height: 4)
                                .cornerRadius(2)
                        }
                    }
                }
            }
            
            // Security tips
            VStack(alignment: .leading, spacing: 8) {
                Text("Security Tips")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primaryText)
                
                VStack(alignment: .leading, spacing: 4) {
                    SecurityTip(icon: "checkmark.circle.fill", text: "Use at least 8 characters")
                    SecurityTip(icon: "checkmark.circle.fill", text: "Include uppercase and lowercase letters")
                    SecurityTip(icon: "checkmark.circle.fill", text: "Add numbers and symbols")
                    SecurityTip(icon: "checkmark.circle.fill", text: "Avoid common words or patterns")
                }
            }
        }
        .padding()
        .background(Color.secondaryBackground)
        .cornerRadius(AppConstants.cornerRadius)
    }
    
    // MARK: - Actions
    
    private func loadExistingData() {
        if case .edit(let item) = mode {
            name = item.name
            username = item.username
            password = item.password
            notes = item.notes
            category = item.category
        }
    }
    
    private func savePassword() {
        guard isValid else { return }
        
        isSaving = true
        
        Task {
            if case .edit(let item) = mode {
                let updatedItem = VaultItem(
                    id: item.id,
                    name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                    username: username.trimmingCharacters(in: .whitespacesAndNewlines),
                    password: password,
                    notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                    category: category,
                    createdAt: item.createdAt,
                    lastModified: Date()
                )
                
                await vaultManager.update(updatedItem)
            } else {
                let newItem = VaultItem(
                    name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                    username: username.trimmingCharacters(in: .whitespacesAndNewlines),
                    password: password,
                    notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                    category: category
                )
                
                await vaultManager.add(newItem)
            }
            
            await MainActor.run {
                isSaving = false
                showingSaveAlert = true
            }
        }
    }
    
    private func generateSecurePassword() -> String {
        let length = 16
        let characters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#$%^&*"
        return String((0..<length).map { _ in characters.randomElement()! })
    }
    
    private func strengthColor(for index: Int, strength: VaultItem.PasswordStrength) -> Color {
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
    
    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !password.isEmpty
    }
}

// MARK: - Security Tip View

struct SecurityTip: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(.green)
            
            Text(text)
                .font(.caption)
                .foregroundColor(.secondaryText)
        }
    }
}

// MARK: - Preview

struct VaultEditView_Previews: PreviewProvider {
    static var previews: some View {
        VaultEditView(mode: .add)
            .environmentObject(VaultManager.preview())
    }
}
