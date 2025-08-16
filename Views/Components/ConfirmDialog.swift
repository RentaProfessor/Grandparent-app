import SwiftUI

/// Reusable confirmation dialog component
struct ConfirmDialog: View {
    let title: String
    let message: String
    let confirmTitle: String
    let cancelTitle: String
    let isDestructive: Bool
    let onConfirm: () -> Void
    let onCancel: () -> Void
    
    @Binding var isPresented: Bool
    
    init(
        title: String,
        message: String,
        confirmTitle: String = "Confirm",
        cancelTitle: String = "Cancel",
        isDestructive: Bool = false,
        isPresented: Binding<Bool>,
        onConfirm: @escaping () -> Void,
        onCancel: @escaping () -> Void = {}
    ) {
        self.title = title
        self.message = message
        self.confirmTitle = confirmTitle
        self.cancelTitle = cancelTitle
        self.isDestructive = isDestructive
        self._isPresented = isPresented
        self.onConfirm = onConfirm
        self.onCancel = onCancel
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // Icon
            Image(systemName: iconName)
                .font(.system(size: 50))
                .foregroundColor(iconColor)
                .accessibilityHidden(true)
            
            // Title
            Text(title)
                .font(.title2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            
            // Message
            Text(message)
                .font(.body)
                .foregroundColor(.secondaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            
            // Buttons
            VStack(spacing: 12) {
                // Confirm button
                Button(action: {
                    onConfirm()
                    isPresented = false
                }) {
                    Text(confirmTitle)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: AppConstants.largeButtonHeight)
                        .background(isDestructive ? Color.destructiveButton : Color.primaryButton)
                        .cornerRadius(AppConstants.cornerRadius)
                }
                .accessibilityLabel(confirmTitle)
                .accessibilityAddTraits(.isButton)
                
                // Cancel button
                Button(action: {
                    onCancel()
                    isPresented = false
                }) {
                    Text(cancelTitle)
                        .font(.headline)
                        .fontWeight(.medium)
                        .foregroundColor(.primaryText)
                        .frame(maxWidth: .infinity)
                        .frame(height: AppConstants.largeButtonHeight)
                        .background(Color.secondaryBackground)
                        .cornerRadius(AppConstants.cornerRadius)
                        .overlay(
                            RoundedRectangle(cornerRadius: AppConstants.cornerRadius)
                                .stroke(Color(.systemGray4), lineWidth: 1)
                        )
                }
                .accessibilityLabel(cancelTitle)
                .accessibilityAddTraits(.isButton)
            }
        }
        .padding(24)
        .background(Color.primaryBackground)
        .cornerRadius(AppConstants.cornerRadius)
        .shadow(radius: 10)
        .padding(.horizontal, 40)
    }
    
    // MARK: - Computed Properties
    
    private var iconName: String {
        if isDestructive {
            return "exclamationmark.triangle.fill"
        } else {
            return "questionmark.circle.fill"
        }
    }
    
    private var iconColor: Color {
        if isDestructive {
            return .red
        } else {
            return .blue
        }
    }
}

// MARK: - Sheet Presentation

struct ConfirmDialogSheet: ViewModifier {
    let title: String
    let message: String
    let confirmTitle: String
    let cancelTitle: String
    let isDestructive: Bool
    let onConfirm: () -> Void
    let onCancel: () -> Void
    
    @Binding var isPresented: Bool
    
    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $isPresented) {
                ZStack {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                        .onTapGesture {
                            isPresented = false
                        }
                    
                    ConfirmDialog(
                        title: title,
                        message: message,
                        confirmTitle: confirmTitle,
                        cancelTitle: cancelTitle,
                        isDestructive: isDestructive,
                        isPresented: $isPresented,
                        onConfirm: onConfirm,
                        onCancel: onCancel
                    )
                }
                .background(Color.clear)
            }
    }
}

// MARK: - Alert Presentation

struct ConfirmDialogAlert: ViewModifier {
    let title: String
    let message: String
    let confirmTitle: String
    let cancelTitle: String
    let isDestructive: Bool
    let onConfirm: () -> Void
    let onCancel: () -> Void
    
    @Binding var isPresented: Bool
    
    func body(content: Content) -> some View {
        content
            .alert(title, isPresented: $isPresented) {
                Button(confirmTitle, role: isDestructive ? .destructive : .none) {
                    onConfirm()
                }
                Button(cancelTitle, role: .cancel) {
                    onCancel()
                }
            } message: {
                Text(message)
            }
    }
}

// MARK: - Convenience Extensions

extension View {
    func confirmDialog(
        title: String,
        message: String,
        confirmTitle: String = "Confirm",
        cancelTitle: String = "Cancel",
        isDestructive: Bool = false,
        isPresented: Binding<Bool>,
        onConfirm: @escaping () -> Void,
        onCancel: @escaping () -> Void = {}
    ) -> some View {
        modifier(ConfirmDialogSheet(
            title: title,
            message: message,
            confirmTitle: confirmTitle,
            cancelTitle: cancelTitle,
            isDestructive: isDestructive,
            onConfirm: onConfirm,
            onCancel: onCancel,
            isPresented: isPresented
        ))
    }
    
    func confirmAlert(
        title: String,
        message: String,
        confirmTitle: String = "Confirm",
        cancelTitle: String = "Cancel",
        isDestructive: Bool = false,
        isPresented: Binding<Bool>,
        onConfirm: @escaping () -> Void,
        onCancel: @escaping () -> Void = {}
    ) -> some View {
        modifier(ConfirmDialogAlert(
            title: title,
            message: message,
            confirmTitle: confirmTitle,
            cancelTitle: cancelTitle,
            isDestructive: isDestructive,
            onConfirm: onConfirm,
            onCancel: onCancel,
            isPresented: isPresented
        ))
    }
}

// MARK: - Common Dialog Types

extension ConfirmDialog {
    /// Delete confirmation dialog
    static func delete(
        itemName: String,
        isPresented: Binding<Bool>,
        onConfirm: @escaping () -> Void
    ) -> ConfirmDialog {
        ConfirmDialog(
            title: "Delete \(itemName)?",
            message: "This action cannot be undone. Are you sure you want to delete this \(itemName.lowercased())?",
            confirmTitle: "Delete",
            cancelTitle: "Cancel",
            isDestructive: true,
            isPresented: isPresented,
            onConfirm: onConfirm
        )
    }
    
    /// Clear all data confirmation dialog
    static func clearAllData(
        isPresented: Binding<Bool>,
        onConfirm: @escaping () -> Void
    ) -> ConfirmDialog {
        ConfirmDialog(
            title: "Clear All Data?",
            message: "This will permanently delete all your work orders, passwords, and settings. This action cannot be undone.",
            confirmTitle: "Clear All Data",
            cancelTitle: "Cancel",
            isDestructive: true,
            isPresented: isPresented,
            onConfirm: onConfirm
        )
    }
    
    /// Discard changes confirmation dialog
    static func discardChanges(
        isPresented: Binding<Bool>,
        onConfirm: @escaping () -> Void
    ) -> ConfirmDialog {
        ConfirmDialog(
            title: "Discard Changes?",
            message: "You have unsaved changes. Are you sure you want to discard them?",
            confirmTitle: "Discard",
            cancelTitle: "Keep Editing",
            isDestructive: true,
            isPresented: isPresented,
            onConfirm: onConfirm
        )
    }
    
    /// Create work order confirmation dialog
    static func createWorkOrder(
        title: String,
        isPresented: Binding<Bool>,
        onConfirm: @escaping () -> Void
    ) -> ConfirmDialog {
        ConfirmDialog(
            title: "Create Work Order?",
            message: "This will create a new work order titled \"\(title)\" and someone will contact you to help.",
            confirmTitle: "Create",
            cancelTitle: "Cancel",
            isDestructive: false,
            isPresented: isPresented,
            onConfirm: onConfirm
        )
    }
}

// MARK: - Preview

struct ConfirmDialog_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
            ConfirmDialog(
                title: "Delete Work Order?",
                message: "This action cannot be undone. Are you sure you want to delete this work order?",
                confirmTitle: "Delete",
                cancelTitle: "Cancel",
                isDestructive: true,
                isPresented: .constant(true)
            ) {
                print("Confirmed delete")
            }
            
            ConfirmDialog(
                title: "Save Changes?",
                message: "Do you want to save your changes?",
                confirmTitle: "Save",
                cancelTitle: "Don't Save",
                isDestructive: false,
                isPresented: .constant(true)
            ) {
                print("Confirmed save")
            }
        }
        .padding()
        .background(Color.primaryBackground)
    }
}
