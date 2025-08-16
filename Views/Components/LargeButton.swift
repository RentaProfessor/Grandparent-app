import SwiftUI

/// Large, high-contrast button designed for elderly users with accessibility features
struct LargeButton: View {
    let title: String
    let subtitle: String?
    let icon: String
    let color: Color
    let action: () -> Void
    
    init(
        title: String,
        subtitle: String? = nil,
        icon: String,
        color: Color,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.color = color
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                // Icon
                Image(systemName: icon)
                    .font(.title)
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(color)
                    .clipShape(Circle())
                    .accessibilityHidden(true)
                
                // Text content
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.primaryText)
                        .multilineTextAlignment(.leading)
                    
                    if let subtitle = subtitle {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundColor(.secondaryText)
                            .multilineTextAlignment(.leading)
                    }
                }
                
                Spacer()
                
                // Chevron
                Image(systemName: "chevron.right")
                    .font(.title3)
                    .foregroundColor(.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(Color.secondaryBackground)
            .cornerRadius(AppConstants.cornerRadius)
            .overlay(
                RoundedRectangle(cornerRadius: AppConstants.cornerRadius)
                    .stroke(color.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(LargeButtonStyle())
        .frame(minHeight: AppConstants.largeButtonHeight)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(subtitle ?? "")")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Button Style

struct LargeButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Secondary Button Variant

struct SecondaryLargeButton: View {
    let title: String
    let subtitle: String?
    let icon: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                // Icon
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(.primaryText)
                    .frame(width: 40, height: 40)
                    .background(Color.tertiaryBackground)
                    .clipShape(Circle())
                    .accessibilityHidden(true)
                
                // Text content
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .fontWeight(.medium)
                        .foregroundColor(.primaryText)
                        .multilineTextAlignment(.leading)
                    
                    if let subtitle = subtitle {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundColor(.secondaryText)
                            .multilineTextAlignment(.leading)
                    }
                }
                
                Spacer()
                
                // Chevron
                Image(systemName: "chevron.right")
                    .font(.title3)
                    .foregroundColor(.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(Color.tertiaryBackground)
            .cornerRadius(AppConstants.cornerRadius)
        }
        .buttonStyle(LargeButtonStyle())
        .frame(minHeight: AppConstants.largeButtonHeight)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(subtitle ?? "")")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Action Button Variant

struct ActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let isDestructive: Bool
    let action: () -> Void
    
    init(
        title: String,
        icon: String,
        color: Color = .blue,
        isDestructive: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.color = color
        self.isDestructive = isDestructive
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title3)
                    .fontWeight(.semibold)
                
                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: AppConstants.largeButtonHeight)
            .background(isDestructive ? Color.destructiveButton : color)
            .cornerRadius(AppConstants.cornerRadius)
        }
        .buttonStyle(ActionButtonStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Action Button Style

struct ActionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Icon Button Variant

struct IconButton: View {
    let icon: String
    let color: Color
    let size: CGFloat
    let action: () -> Void
    
    init(
        icon: String,
        color: Color = .blue,
        size: CGFloat = 44,
        action: @escaping () -> Void
    ) {
        self.icon = icon
        self.color = color
        self.size = size
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: size, height: size)
                .background(color.opacity(0.1))
                .clipShape(Circle())
        }
        .buttonStyle(IconButtonStyle())
        .accessibilityLabel(icon)
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Icon Button Style

struct IconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.9 : 1.0)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Preview

struct LargeButton_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
            LargeButton(
                title: "Request Help",
                subtitle: "Submit a work order",
                icon: "plus.circle.fill",
                color: .blue
            ) {
                print("Request Help tapped")
            }
            
            SecondaryLargeButton(
                title: "Settings",
                subtitle: "Configure app preferences",
                icon: "gearshape.fill"
            ) {
                print("Settings tapped")
            }
            
            ActionButton(
                title: "Submit",
                icon: "checkmark.circle.fill",
                color: .green
            ) {
                print("Submit tapped")
            }
            
            ActionButton(
                title: "Delete",
                icon: "trash.fill",
                color: .red,
                isDestructive: true
            ) {
                print("Delete tapped")
            }
            
            HStack {
                IconButton(icon: "mic.fill", color: .blue) {
                    print("Mic tapped")
                }
                
                IconButton(icon: "camera.fill", color: .green) {
                    print("Camera tapped")
                }
                
                IconButton(icon: "eye.fill", color: .orange) {
                    print("Eye tapped")
                }
            }
        }
        .padding()
        .background(Color.primaryBackground)
    }
}
