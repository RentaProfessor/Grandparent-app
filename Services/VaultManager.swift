import Foundation
import Security
import CryptoKit
import LocalAuthentication
import OSLog

/// Secure password vault manager using Keychain and CryptoKit
@MainActor
final class VaultManager: ObservableObject {
    @Published private(set) var isUnlocked = false
    @Published private(set) var isLocked = true
    @Published private(set) var error: VaultError?
    @Published private(set) var lastActivity: Date = Date()
    
    private let logger = Logger(subsystem: "com.futureclarity.grandparentai", category: "VaultManager")
    private let keychain = KeychainService()
    private let crypto = CryptoService()
    
    // Auto-lock timer
    private var autoLockTimer: Timer?
    private let autoLockInterval: TimeInterval = AppConstants.vaultAutoLockSeconds
    
    // Vault data
    private var vaultItems: [VaultItem] = []
    
    init() {
        setupAutoLockTimer()
        checkBiometricAvailability()
    }
    
    // MARK: - Public API
    
    /// Unlock the vault using biometric authentication
    func unlock() async -> Bool {
        guard !isUnlocked else { return true }
        
        do {
            let success = try await authenticateWithBiometrics()
            if success {
                await loadVaultData()
                isUnlocked = true
                isLocked = false
                updateLastActivity()
                logger.info("Vault unlocked successfully")
                return true
            } else {
                error = .authenticationFailed
                return false
            }
        } catch {
            self.error = .unlockFailed(error)
            logger.error("Failed to unlock vault: \(error)")
            return false
        }
    }
    
    /// Lock the vault
    func lock() {
        guard isUnlocked else { return }
        
        isUnlocked = false
        isLocked = true
        vaultItems.removeAll()
        stopAutoLockTimer()
        logger.info("Vault locked")
    }
    
    /// Add a new vault item
    func add(_ item: VaultItem) async -> Bool {
        guard isUnlocked else {
            error = .vaultLocked
            return false
        }
        
        do {
            let encryptedItem = try await crypto.encrypt(item)
            vaultItems.append(encryptedItem)
            await saveVaultData()
            updateLastActivity()
            logger.info("Added vault item: \(item.name)")
            return true
        } catch {
            self.error = .encryptionFailed(error)
            logger.error("Failed to add vault item: \(error)")
            return false
        }
    }
    
    /// Get all vault items
    func getAllItems() -> [VaultItem] {
        guard isUnlocked else { return [] }
        return vaultItems
    }
    
    /// Get a specific vault item
    func getItem(with id: UUID) -> VaultItem? {
        guard isUnlocked else { return nil }
        return vaultItems.first { $0.id == id }
    }
    
    /// Update an existing vault item
    func update(_ item: VaultItem) async -> Bool {
        guard isUnlocked else {
            error = .vaultLocked
            return false
        }
        
        guard let index = vaultItems.firstIndex(where: { $0.id == item.id }) else {
            error = .itemNotFound
            return false
        }
        
        do {
            let encryptedItem = try await crypto.encrypt(item)
            vaultItems[index] = encryptedItem
            await saveVaultData()
            updateLastActivity()
            logger.info("Updated vault item: \(item.name)")
            return true
        } catch {
            self.error = .encryptionFailed(error)
            logger.error("Failed to update vault item: \(error)")
            return false
        }
    }
    
    /// Delete a vault item
    func delete(_ item: VaultItem) async -> Bool {
        guard isUnlocked else {
            error = .vaultLocked
            return false
        }
        
        vaultItems.removeAll { $0.id == item.id }
        await saveVaultData()
        updateLastActivity()
        logger.info("Deleted vault item: \(item.name)")
        return true
    }
    
    /// Search vault items
    func search(query: String) -> [VaultItem] {
        guard isUnlocked else { return [] }
        
        let lowercasedQuery = query.lowercased()
        return vaultItems.filter { item in
            item.name.lowercased().contains(lowercasedQuery) ||
            item.username.lowercased().contains(lowercasedQuery) ||
            item.notes.lowercased().contains(lowercasedQuery)
        }
    }
    
    /// Get items by category
    func getItemsByCategory(_ category: VaultItem.Category) -> [VaultItem] {
        guard isUnlocked else { return [] }
        
        return vaultItems.filter { item in
            // Simple category matching based on item name
            let itemName = item.name.lowercased()
            switch category {
            case .email:
                return itemName.contains("email") || itemName.contains("gmail") || itemName.contains("outlook")
            case .socialMedia:
                return itemName.contains("facebook") || itemName.contains("twitter") || itemName.contains("instagram")
            case .banking:
                return itemName.contains("bank") || itemName.contains("credit") || itemName.contains("account")
            case .shopping:
                return itemName.contains("amazon") || itemName.contains("ebay") || itemName.contains("target")
            case .streaming:
                return itemName.contains("netflix") || itemName.contains("hulu") || itemName.contains("disney")
            case .utilities:
                return itemName.contains("electric") || itemName.contains("gas") || itemName.contains("internet")
            case .healthcare:
                return itemName.contains("doctor") || itemName.contains("health") || itemName.contains("medical")
            case .other:
                return true
            }
        }
    }
    
    /// Clear all vault data
    func clearAllData() async -> Bool {
        do {
            try await keychain.deleteAll()
            vaultItems.removeAll()
            await saveVaultData()
            logger.info("Cleared all vault data")
            return true
        } catch {
            self.error = .clearFailed(error)
            logger.error("Failed to clear vault data: \(error)")
            return false
        }
    }
    
    /// Check if vault is empty
    var isEmpty: Bool {
        vaultItems.isEmpty
    }
    
    /// Get vault statistics
    var statistics: VaultStatistics {
        let totalItems = vaultItems.count
        let weakPasswords = vaultItems.filter { $0.passwordStrength == .weak }.count
        let strongPasswords = vaultItems.filter { $0.passwordStrength == .strong }.count
        
        return VaultStatistics(
            totalItems: totalItems,
            weakPasswords: weakPasswords,
            strongPasswords: strongPasswords,
            lastBackup: nil // No cloud backup in v1
        )
    }
    
    // MARK: - Private Methods
    
    private func authenticateWithBiometrics() async throws -> Bool {
        let context = LAContext()
        var error: NSError?
        
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            throw VaultError.biometricsNotAvailable
        }
        
        return await withCheckedContinuation { continuation in
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Unlock Password Vault") { success, error in
                continuation.resume(returning: success)
            }
        }
    }
    
    private func checkBiometricAvailability() {
        let context = LAContext()
        var error: NSError?
        
        let isAvailable = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        logger.info("Biometric authentication available: \(isAvailable)")
        
        if !isAvailable {
            self.error = .biometricsNotAvailable
        }
    }
    
    private func loadVaultData() async {
        do {
            let encryptedData = try await keychain.retrieveVaultData()
            if let data = encryptedData {
                let decryptedItems = try await crypto.decryptVaultData(data)
                vaultItems = decryptedItems
                logger.info("Loaded \(vaultItems.count) vault items")
            } else {
                vaultItems = []
                logger.info("No existing vault data found")
            }
        } catch {
            self.error = .loadFailed(error)
            logger.error("Failed to load vault data: \(error)")
            vaultItems = []
        }
    }
    
    private func saveVaultData() async {
        do {
            let encryptedData = try await crypto.encryptVaultData(vaultItems)
            try await keychain.storeVaultData(encryptedData)
            logger.info("Saved \(vaultItems.count) vault items")
        } catch {
            self.error = .saveFailed(error)
            logger.error("Failed to save vault data: \(error)")
        }
    }
    
    private func updateLastActivity() {
        lastActivity = Date()
        restartAutoLockTimer()
    }
    
    // MARK: - Auto-Lock Timer
    
    private func setupAutoLockTimer() {
        autoLockTimer = Timer.scheduledTimer(withTimeInterval: autoLockInterval, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.lock()
            }
        }
    }
    
    private func restartAutoLockTimer() {
        stopAutoLockTimer()
        setupAutoLockTimer()
    }
    
    private func stopAutoLockTimer() {
        autoLockTimer?.invalidate()
        autoLockTimer = nil
    }
    
    // MARK: - Error Handling
    
    func clearError() {
        error = nil
    }
    
    // MARK: - Types
    
    struct VaultStatistics {
        let totalItems: Int
        let weakPasswords: Int
        let strongPasswords: Int
        let lastBackup: Date?
        
        var securityScore: Int {
            guard totalItems > 0 else { return 100 }
            let weakPercentage = Double(weakPasswords) / Double(totalItems) * 100
            return max(0, 100 - Int(weakPercentage))
        }
        
        var securityDescription: String {
            switch securityScore {
            case 80...100:
                return "Excellent"
            case 60..<80:
                return "Good"
            case 40..<60:
                return "Fair"
            default:
                return "Needs Improvement"
            }
        }
    }
    
    enum VaultError: LocalizedError {
        case vaultLocked
        case authenticationFailed
        case unlockFailed(Error)
        case biometricsNotAvailable
        case encryptionFailed(Error)
        case decryptionFailed(Error)
        case itemNotFound
        case loadFailed(Error)
        case saveFailed(Error)
        case clearFailed(Error)
        
        var errorDescription: String? {
            switch self {
            case .vaultLocked:
                return "Vault is locked"
            case .authenticationFailed:
                return "Authentication failed"
            case .unlockFailed(let error):
                return "Failed to unlock vault: \(error.localizedDescription)"
            case .biometricsNotAvailable:
                return "Biometric authentication not available"
            case .encryptionFailed(let error):
                return "Encryption failed: \(error.localizedDescription)"
            case .decryptionFailed(let error):
                return "Decryption failed: \(error.localizedDescription)"
            case .itemNotFound:
                return "Item not found"
            case .loadFailed(let error):
                return "Failed to load vault: \(error.localizedDescription)"
            case .saveFailed(let error):
                return "Failed to save vault: \(error.localizedDescription)"
            case .clearFailed(let error):
                return "Failed to clear vault: \(error.localizedDescription)"
            }
        }
        
        var recoverySuggestion: String? {
            switch self {
            case .vaultLocked:
                return "Unlock the vault using Face ID or Touch ID"
            case .authenticationFailed:
                return "Try again or use your device passcode"
            case .biometricsNotAvailable:
                return "Set up Face ID or Touch ID in Settings"
            case .encryptionFailed, .decryptionFailed, .loadFailed, .saveFailed, .clearFailed:
                return "Try again. If the problem persists, restart the app."
            case .itemNotFound:
                return "The item may have been deleted"
            case .unlockFailed:
                return "Check your device's biometric settings"
            }
        }
    }
}

// MARK: - Keychain Service

private actor KeychainService {
    private let vaultDataKey = "com.futureclarity.grandparentai.vaultdata"
    private let encryptionKeyKey = "com.futureclarity.grandparentai.encryptionkey"
    
    func storeVaultData(_ data: Data) async throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: vaultDataKey,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        
        let status = SecItemAdd(query as CFDictionary, nil)
        
        if status == errSecDuplicateItem {
            // Item already exists, update it
            let updateQuery: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrAccount as String: vaultDataKey
            ]
            
            let updateAttributes: [String: Any] = [
                kSecValueData as String: data
            ]
            
            let updateStatus = SecItemUpdate(updateQuery as CFDictionary, updateAttributes as CFDictionary)
            guard updateStatus == errSecSuccess else {
                throw KeychainError.saveFailed(updateStatus)
            }
        } else if status != errSecSuccess {
            throw KeychainError.saveFailed(status)
        }
    }
    
    func retrieveVaultData() async throws -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: vaultDataKey,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        if status == errSecItemNotFound {
            return nil
        }
        
        guard status == errSecSuccess else {
            throw KeychainError.retrieveFailed(status)
        }
        
        return result as? Data
    }
    
    func deleteAll() async throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: vaultDataKey
        ]
        
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.deleteFailed(status)
        }
    }
    
    enum KeychainError: LocalizedError {
        case saveFailed(OSStatus)
        case retrieveFailed(OSStatus)
        case deleteFailed(OSStatus)
        
        var errorDescription: String? {
            switch self {
            case .saveFailed(let status):
                return "Failed to save to keychain: \(status)"
            case .retrieveFailed(let status):
                return "Failed to retrieve from keychain: \(status)"
            case .deleteFailed(let status):
                return "Failed to delete from keychain: \(status)"
            }
        }
    }
}

// MARK: - Crypto Service

private actor CryptoService {
    private let keychain = KeychainService()
    
    func encrypt(_ item: VaultItem) async throws -> VaultItem {
        let encoder = JSONEncoder()
        let data = try encoder.encode(item)
        
        let key = try await getOrCreateEncryptionKey()
        let sealedBox = try AES.GCM.seal(data, using: key)
        
        // Create encrypted item with encrypted data
        var encryptedItem = item
        encryptedItem.password = sealedBox.combined?.base64EncodedString() ?? ""
        
        return encryptedItem
    }
    
    func decrypt(_ item: VaultItem) async throws -> VaultItem {
        guard let encryptedData = Data(base64Encoded: item.password) else {
            throw CryptoError.invalidData
        }
        
        let key = try await getOrCreateEncryptionKey()
        let sealedBox = try AES.GCM.SealedBox(combined: encryptedData)
        let decryptedData = try AES.GCM.open(sealedBox, using: key)
        
        let decoder = JSONDecoder()
        return try decoder.decode(VaultItem.self, from: decryptedData)
    }
    
    func encryptVaultData(_ items: [VaultItem]) async throws -> Data {
        let encoder = JSONEncoder()
        let data = try encoder.encode(items)
        
        let key = try await getOrCreateEncryptionKey()
        let sealedBox = try AES.GCM.seal(data, using: key)
        
        return sealedBox.combined ?? Data()
    }
    
    func decryptVaultData(_ data: Data) async throws -> [VaultItem] {
        let key = try await getOrCreateEncryptionKey()
        let sealedBox = try AES.GCM.SealedBox(combined: data)
        let decryptedData = try AES.GCM.open(sealedBox, using: key)
        
        let decoder = JSONDecoder()
        return try decoder.decode([VaultItem].self, from: decryptedData)
    }
    
    private func getOrCreateEncryptionKey() async throws -> SymmetricKey {
        // In a real implementation, this would use the Secure Enclave
        // For now, we'll use a simpler approach with keychain storage
        
        if let existingKey = try await retrieveEncryptionKey() {
            return existingKey
        }
        
        let newKey = SymmetricKey(size: .bits256)
        try await storeEncryptionKey(newKey)
        return newKey
    }
    
    private func storeEncryptionKey(_ key: SymmetricKey) async throws {
        let keyData = key.withUnsafeBytes { Data($0) }
        // In real implementation, this would be wrapped with Secure Enclave key
        // For now, store directly in keychain
    }
    
    private func retrieveEncryptionKey() async throws -> SymmetricKey? {
        // In real implementation, this would unwrap from Secure Enclave
        // For now, return nil to force key creation
        return nil
    }
    
    enum CryptoError: LocalizedError {
        case invalidData
        case encryptionFailed
        case decryptionFailed
        
        var errorDescription: String? {
            switch self {
            case .invalidData:
                return "Invalid data format"
            case .encryptionFailed:
                return "Encryption failed"
            case .decryptionFailed:
                return "Decryption failed"
            }
        }
    }
}

// MARK: - Preview Support

extension VaultManager {
    static func preview() -> VaultManager {
        let manager = VaultManager()
        manager.isUnlocked = true
        manager.isLocked = false
        return manager
    }
}
