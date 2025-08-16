import SwiftUI

/// Banner view for showing processing status and mode information
struct BannerView: View {
    let mode: TechHelperService.ProcessingMode
    let isVisible: Bool
    
    init(mode: TechHelperService.ProcessingMode, isVisible: Bool = true) {
        self.mode = mode
        self.isVisible = isVisible
    }
    
    var body: some View {
        if isVisible {
            HStack(spacing: 12) {
                // Icon
                Image(systemName: iconName)
                    .font(.title3)
                    .foregroundColor(iconColor)
                
                // Text
                VStack(alignment: .leading, spacing: 2) {
                    Text(mode.rawValue)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.primaryText)
                    
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondaryText)
                        .multilineTextAlignment(.leading)
                }
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(bannerColor.opacity(0.1))
            .overlay(
                RoundedRectangle(cornerRadius: AppConstants.cornerRadius)
                    .stroke(bannerColor.opacity(0.3), lineWidth: 1)
            )
            .cornerRadius(AppConstants.cornerRadius)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(mode.rawValue): \(description)")
        }
    }
    
    // MARK: - Computed Properties
    
    private var iconName: String {
        switch mode {
        case .onDevice:
            return "brain.head.profile"
        case .fallback:
            return "gear"
        case .unknown:
            return "questionmark.circle"
        }
    }
    
    private var iconColor: Color {
        switch mode {
        case .onDevice:
            return .green
        case .fallback:
            return .orange
        case .unknown:
            return .gray
        }
    }
    
    private var bannerColor: Color {
        switch mode {
        case .onDevice:
            return .green
        case .fallback:
            return .orange
        case .unknown:
            return .gray
        }
    }
    
    private var description: String {
        switch mode {
        case .onDevice:
            return "Using advanced on-device AI for enhanced responses"
        case .fallback:
            return "Using built-in helper with step-by-step guidance"
        case .unknown:
            return "Processing mode not determined"
        }
    }
}

// MARK: - Status Banner

struct StatusBanner: View {
    let status: Status
    let isVisible: Bool
    
    enum Status {
        case success(String)
        case warning(String)
        case error(String)
        case info(String)
        
        var color: Color {
            switch self {
            case .success:
                return .green
            case .warning:
                return .orange
            case .error:
                return .red
            case .info:
                return .blue
            }
        }
        
        var icon: String {
            switch self {
            case .success:
                return "checkmark.circle.fill"
            case .warning:
                return "exclamationmark.triangle.fill"
            case .error:
                return "xmark.circle.fill"
            case .info:
                return "info.circle.fill"
            }
        }
        
        var message: String {
            switch self {
            case .success(let message), .warning(let message), .error(let message), .info(let message):
                return message
            }
        }
    }
    
    init(status: Status, isVisible: Bool = true) {
        self.status = status
        self.isVisible = isVisible
    }
    
    var body: some View {
        if isVisible {
            HStack(spacing: 12) {
                Image(systemName: status.icon)
                    .font(.title3)
                    .foregroundColor(status.color)
                
                Text(status.message)
                    .font(.subheadline)
                    .foregroundColor(.primaryText)
                    .multilineTextAlignment(.leading)
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(status.color.opacity(0.1))
            .overlay(
                RoundedRectangle(cornerRadius: AppConstants.cornerRadius)
                    .stroke(status.color.opacity(0.3), lineWidth: 1)
            )
            .cornerRadius(AppConstants.cornerRadius)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(status.message)
        }
    }
}

// MARK: - Loading Banner

struct LoadingBanner: View {
    let message: String
    let isVisible: Bool
    
    init(message: String = "Processing...", isVisible: Bool = true) {
        self.message = message
        self.isVisible = isVisible
    }
    
    var body: some View {
        if isVisible {
            HStack(spacing: 12) {
                ProgressView()
                    .scaleEffect(0.8)
                    .progressViewStyle(CircularProgressViewStyle(tint: .blue))
                
                Text(message)
                    .font(.subheadline)
                    .foregroundColor(.primaryText)
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.blue.opacity(0.1))
            .overlay(
                RoundedRectangle(cornerRadius: AppConstants.cornerRadius)
                    .stroke(Color.blue.opacity(0.3), lineWidth: 1)
            )
            .cornerRadius(AppConstants.cornerRadius)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Loading: \(message)")
        }
    }
}

// MARK: - Error Banner

struct ErrorBanner: View {
    let error: LocalizedError?
    let isVisible: Bool
    let onDismiss: (() -> Void)?
    
    init(error: LocalizedError?, isVisible: Bool = true, onDismiss: (() -> Void)? = nil) {
        self.error = error
        self.isVisible = isVisible
        self.onDismiss = onDismiss
    }
    
    var body: some View {
        if isVisible, let error = error {
            HStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.title3)
                    .foregroundColor(.red)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(error.localizedDescription)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primaryText)
                        .multilineTextAlignment(.leading)
                    
                    if let recoverySuggestion = error.recoverySuggestion {
                        Text(recoverySuggestion)
                            .font(.caption)
                            .foregroundColor(.secondaryText)
                            .multilineTextAlignment(.leading)
                    }
                }
                
                Spacer()
                
                if onDismiss != nil {
                    Button(action: { onDismiss?() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundColor(.secondaryText)
                    }
                    .accessibilityLabel("Dismiss error")
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.red.opacity(0.1))
            .overlay(
                RoundedRectangle(cornerRadius: AppConstants.cornerRadius)
                    .stroke(Color.red.opacity(0.3), lineWidth: 1)
            )
            .cornerRadius(AppConstants.cornerRadius)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Error: \(error.localizedDescription)")
        }
    }
}

// MARK: - Success Banner

struct SuccessBanner: View {
    let message: String
    let isVisible: Bool
    let onDismiss: (() -> Void)?
    
    init(message: String, isVisible: Bool = true, onDismiss: (() -> Void)? = nil) {
        self.message = message
        self.isVisible = isVisible
        self.onDismiss = onDismiss
    }
    
    var body: some View {
        if isVisible {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundColor(.green)
                
                Text(message)
                    .font(.subheadline)
                    .foregroundColor(.primaryText)
                    .multilineTextAlignment(.leading)
                
                Spacer()
                
                if onDismiss != nil {
                    Button(action: { onDismiss?() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundColor(.secondaryText)
                    }
                    .accessibilityLabel("Dismiss success message")
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.green.opacity(0.1))
            .overlay(
                RoundedRectangle(cornerRadius: AppConstants.cornerRadius)
                    .stroke(Color.green.opacity(0.3), lineWidth: 1)
            )
            .cornerRadius(AppConstants.cornerRadius)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Success: \(message)")
        }
    }
}

// MARK: - Preview

struct BannerView_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 16) {
            BannerView(mode: .onDevice)
            BannerView(mode: .fallback)
            StatusBanner(status: .success("Work order submitted successfully"))
            StatusBanner(status: .warning("Please check your input"))
            StatusBanner(status: .error("Failed to save data"))
            StatusBanner(status: .info("Processing your request"))
            LoadingBanner(message: "Analyzing your question...")
            ErrorBanner(error: NSError(domain: "Test", code: 1, userInfo: [NSLocalizedDescriptionKey: "Test error"]))
            SuccessBanner(message: "Password saved successfully")
        }
        .padding()
        .background(Color.primaryBackground)
    }
}
