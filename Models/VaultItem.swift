import Foundation

/// Represents a password vault item for secure storage
struct VaultItem: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var username: String
    var password: String
    var notes: String
    let createdAt: Date
    var lastModified: Date
    
    init(name: String, username: String, password: String, notes: String = "") {
        self.id = UUID()
        self.name = name
        self.username = username
        self.password = password
        self.notes = notes
        self.createdAt = Date()
        self.lastModified = Date()
    }
    
    /// Update the vault item and refresh the lastModified date
    mutating func update(name: String? = nil, username: String? = nil, password: String? = nil, notes: String? = nil) {
        if let name = name { self.name = name }
        if let username = username { self.username = username }
        if let password = password { self.password = password }
        if let notes = notes { self.notes = notes }
        self.lastModified = Date()
    }
    
    /// Check if this item has any empty required fields
    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !password.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    /// Get a display-friendly version with masked password
    var displayVersion: VaultItem {
        var copy = self
        copy.password = String(repeating: "•", count: max(6, password.count))
        return copy
    }
    
    /// Get initials for display (first letter of each word in name)
    var initials: String {
        let words = name.components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
        
        if words.isEmpty {
            return "?"
        }
        
        let firstLetters = words.compactMap { $0.first?.uppercased() }
        return String(firstLetters.prefix(2).joined())
    }
}

// MARK: - Predefined Categories

extension VaultItem {
    /// Common vault item categories for quick creation
    enum Category: String, CaseIterable {
        case email = "Email"
        case socialMedia = "Social Media"
        case banking = "Banking"
        case shopping = "Shopping"
        case streaming = "Streaming"
        case utilities = "Utilities"
        case healthcare = "Healthcare"
        case other = "Other"
        
        var icon: String {
            switch self {
            case .email:
                return "envelope.fill"
            case .socialMedia:
                return "person.2.fill"
            case .banking:
                return "creditcard.fill"
            case .shopping:
                return "cart.fill"
            case .streaming:
                return "tv.fill"
            case .utilities:
                return "house.fill"
            case .healthcare:
                return "cross.fill"
            case .other:
                return "folder.fill"
            }
        }
        
        var suggestedNames: [String] {
            switch self {
            case .email:
                return ["Gmail", "Yahoo Mail", "Outlook", "iCloud Mail"]
            case .socialMedia:
                return ["Facebook", "Twitter", "Instagram", "LinkedIn"]
            case .banking:
                return ["Bank Account", "Credit Card", "Investment Account"]
            case .shopping:
                return ["Amazon", "eBay", "Target", "Walmart"]
            case .streaming:
                return ["Netflix", "Hulu", "Disney+", "Apple TV+", "Prime Video"]
            case .utilities:
                return ["Electric Company", "Gas Company", "Internet Provider", "Phone Company"]
            case .healthcare:
                return ["Doctor Portal", "Insurance", "Pharmacy", "Health App"]
            case .other:
                return []
            }
        }
    }
    
    /// Create a vault item from a category template
    static func fromCategory(_ category: Category, name: String? = nil) -> VaultItem {
        let itemName = name ?? category.suggestedNames.first ?? category.rawValue
        return VaultItem(name: itemName, username: "", password: "")
    }
}

// MARK: - Security Extensions

extension VaultItem {
    /// Check password strength (basic validation for elderly users)
    var passwordStrength: PasswordStrength {
        let length = password.count
        let hasNumbers = password.rangeOfCharacter(from: .decimalDigits) != nil
        let hasLetters = password.rangeOfCharacter(from: .letters) != nil
        let hasSpecialChars = password.rangeOfCharacter(from: CharacterSet(charactersIn: "!@#$%^&*()_+-=[]{}|;:,.<>?")) != nil
        
        if length < 6 {
            return .weak
        } else if length >= 8 && hasNumbers && hasLetters {
            return hasSpecialChars ? .strong : .medium
        } else {
            return .weak
        }
    }
    
    enum PasswordStrength: String, CaseIterable {
        case weak = "Weak"
        case medium = "Medium"
        case strong = "Strong"
        
        var color: String {
            switch self {
            case .weak:
                return "red"
            case .medium:
                return "orange"
            case .strong:
                return "green"
            }
        }
        
        var description: String {
            switch self {
            case .weak:
                return "Consider using a longer password with numbers and letters"
            case .medium:
                return "Good password! Consider adding special characters for extra security"
            case .strong:
                return "Excellent password strength!"
            }
        }
    }
}
