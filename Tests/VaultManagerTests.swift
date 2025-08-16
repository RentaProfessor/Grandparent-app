import XCTest
import Foundation
@testable import GrandparentAI

/// Unit tests for VaultManager
final class VaultManagerTests: XCTestCase {
    var vaultManager: VaultManager!
    var mockKeychainService: MockKeychainService!
    var mockCryptoService: MockCryptoService!
    
    override func setUpWithError() throws {
        try super.setUpWithError()
        
        // Create mock services
        mockKeychainService = MockKeychainService()
        mockCryptoService = MockCryptoService()
        
        // Create vault manager with mock dependencies
        vaultManager = VaultManager(
            keychainService: mockKeychainService,
            cryptoService: mockCryptoService
        )
    }
    
    override func tearDownWithError() throws {
        vaultManager = nil
        mockKeychainService = nil
        mockCryptoService = nil
        
        try super.tearDownWithError()
    }
    
    // MARK: - Test Vault Unlock
    
    func testUnlockVaultSuccess() async throws {
        // Given
        mockKeychainService.mockBiometricResult = true
        mockKeychainService.mockVaultData = createMockVaultData()
        
        // When
        let result = await vaultManager.unlock()
        
        // Then
        XCTAssertTrue(result)
        XCTAssertTrue(vaultManager.isUnlocked)
        XCTAssertFalse(vaultManager.isLocked)
    }
    
    func testUnlockVaultBiometricFailure() async throws {
        // Given
        mockKeychainService.mockBiometricResult = false
        
        // When
        let result = await vaultManager.unlock()
        
        // Then
        XCTAssertFalse(result)
        XCTAssertFalse(vaultManager.isUnlocked)
        XCTAssertTrue(vaultManager.isLocked)
    }
    
    func testUnlockVaultNoData() async throws {
        // Given
        mockKeychainService.mockBiometricResult = true
        mockKeychainService.mockVaultData = nil
        
        // When
        let result = await vaultManager.unlock()
        
        // Then
        XCTAssertTrue(result) // Should succeed for first-time setup
        XCTAssertTrue(vaultManager.isUnlocked)
        XCTAssertTrue(vaultManager.isEmpty)
    }
    
    // MARK: - Test Vault Lock
    
    func testLockVault() async throws {
        // Given
        mockKeychainService.mockBiometricResult = true
        await vaultManager.unlock()
        XCTAssertTrue(vaultManager.isUnlocked)
        
        // When
        vaultManager.lock()
        
        // Then
        XCTAssertFalse(vaultManager.isUnlocked)
        XCTAssertTrue(vaultManager.isLocked)
    }
    
    // MARK: - Test Add Vault Items
    
    func testAddVaultItem() async throws {
        // Given
        await unlockVault()
        let vaultItem = VaultItem(
            name: "Test Account",
            username: "test@example.com",
            password: "securepassword123"
        )
        
        // When
        await vaultManager.add(vaultItem)
        
        // Then
        XCTAssertEqual(vaultManager.getAllItems().count, 1)
        let addedItem = vaultManager.getAllItems().first
        XCTAssertEqual(addedItem?.name, "Test Account")
        XCTAssertEqual(addedItem?.username, "test@example.com")
        XCTAssertEqual(addedItem?.password, "securepassword123")
    }
    
    func testAddMultipleVaultItems() async throws {
        // Given
        await unlockVault()
        let item1 = VaultItem(name: "First", username: "first@test.com", password: "pass1")
        let item2 = VaultItem(name: "Second", username: "second@test.com", password: "pass2")
        
        // When
        await vaultManager.add(item1)
        await vaultManager.add(item2)
        
        // Then
        XCTAssertEqual(vaultManager.getAllItems().count, 2)
        let items = vaultManager.getAllItems()
        XCTAssertEqual(items[0].name, "First")
        XCTAssertEqual(items[1].name, "Second")
    }
    
    func testAddVaultItemWhenLocked() async throws {
        // Given
        let vaultItem = VaultItem(name: "Test", username: "test", password: "test")
        
        // When
        await vaultManager.add(vaultItem)
        
        // Then - Should not add when locked
        XCTAssertEqual(vaultManager.getAllItems().count, 0)
    }
    
    // MARK: - Test Update Vault Items
    
    func testUpdateVaultItem() async throws {
        // Given
        await unlockVault()
        let originalItem = VaultItem(name: "Original", username: "original", password: "original")
        await vaultManager.add(originalItem)
        
        var updatedItem = originalItem
        updatedItem.name = "Updated"
        updatedItem.password = "newpassword"
        
        // When
        await vaultManager.update(updatedItem)
        
        // Then
        let items = vaultManager.getAllItems()
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.name, "Updated")
        XCTAssertEqual(items.first?.password, "newpassword")
    }
    
    func testUpdateNonExistentItem() async throws {
        // Given
        await unlockVault()
        let nonExistentItem = VaultItem(
            id: UUID(),
            name: "Non-existent",
            username: "test",
            password: "test"
        )
        
        // When
        await vaultManager.update(nonExistentItem)
        
        // Then - Should not add non-existent item
        XCTAssertEqual(vaultManager.getAllItems().count, 0)
    }
    
    // MARK: - Test Delete Vault Items
    
    func testDeleteVaultItem() async throws {
        // Given
        await unlockVault()
        let vaultItem = VaultItem(name: "To Delete", username: "delete", password: "delete")
        await vaultManager.add(vaultItem)
        
        XCTAssertEqual(vaultManager.getAllItems().count, 1)
        
        // When
        await vaultManager.delete(vaultItem)
        
        // Then
        XCTAssertEqual(vaultManager.getAllItems().count, 0)
    }
    
    func testDeleteNonExistentItem() async throws {
        // Given
        await unlockVault()
        let nonExistentItem = VaultItem(
            id: UUID(),
            name: "Non-existent",
            username: "test",
            password: "test"
        )
        
        // When
        await vaultManager.delete(nonExistentItem)
        
        // Then - Should handle gracefully
        XCTAssertEqual(vaultManager.getAllItems().count, 0)
    }
    
    // MARK: - Test Search
    
    func testSearchVaultItems() async throws {
        // Given
        await unlockVault()
        let item1 = VaultItem(name: "Gmail Account", username: "user@gmail.com", password: "pass1")
        let item2 = VaultItem(name: "Netflix", username: "user@netflix.com", password: "pass2")
        let item3 = VaultItem(name: "Bank Account", username: "user@bank.com", password: "pass3")
        
        await vaultManager.add(item1)
        await vaultManager.add(item2)
        await vaultManager.add(item3)
        
        // When
        let gmailResults = vaultManager.search(query: "gmail")
        let netflixResults = vaultManager.search(query: "netflix")
        let bankResults = vaultManager.search(query: "bank")
        let noResults = vaultManager.search(query: "nonexistent")
        
        // Then
        XCTAssertEqual(gmailResults.count, 1)
        XCTAssertEqual(gmailResults.first?.name, "Gmail Account")
        
        XCTAssertEqual(netflixResults.count, 1)
        XCTAssertEqual(netflixResults.first?.name, "Netflix")
        
        XCTAssertEqual(bankResults.count, 1)
        XCTAssertEqual(bankResults.first?.name, "Bank Account")
        
        XCTAssertEqual(noResults.count, 0)
    }
    
    func testSearchCaseInsensitive() async throws {
        // Given
        await unlockVault()
        let item = VaultItem(name: "Gmail Account", username: "user@gmail.com", password: "pass")
        await vaultManager.add(item)
        
        // When
        let results = vaultManager.search(query: "GMAIL")
        
        // Then
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.name, "Gmail Account")
    }
    
    // MARK: - Test Statistics
    
    func testVaultStatistics() async throws {
        // Given
        await unlockVault()
        let weakPassword = VaultItem(name: "Weak", username: "weak", password: "123")
        let mediumPassword = VaultItem(name: "Medium", username: "medium", password: "password123")
        let strongPassword = VaultItem(name: "Strong", username: "strong", password: "SecurePass123!")
        
        await vaultManager.add(weakPassword)
        await vaultManager.add(mediumPassword)
        await vaultManager.add(strongPassword)
        
        // When
        let statistics = vaultManager.statistics
        
        // Then
        XCTAssertNotNil(statistics)
        XCTAssertEqual(statistics?.totalItems, 3)
        XCTAssertEqual(statistics?.weakPasswords, 1)
        XCTAssertEqual(statistics?.mediumPasswords, 1)
        XCTAssertEqual(statistics?.strongPasswords, 1)
        XCTAssertEqual(statistics?.securityScore, 67) // (1*33 + 1*67 + 1*100) / 3
    }
    
    func testVaultStatisticsEmpty() async throws {
        // Given
        await unlockVault()
        
        // When
        let statistics = vaultManager.statistics
        
        // Then
        XCTAssertNotNil(statistics)
        XCTAssertEqual(statistics?.totalItems, 0)
        XCTAssertEqual(statistics?.securityScore, 0)
    }
    
    // MARK: - Test Persistence
    
    func testSaveAndLoadVaultData() async throws {
        // Given
        await unlockVault()
        let item1 = VaultItem(name: "First", username: "first", password: "pass1")
        let item2 = VaultItem(name: "Second", username: "second", password: "pass2")
        
        await vaultManager.add(item1)
        await vaultManager.add(item2)
        
        // When - Create new vault manager to test loading
        let newKeychainService = MockKeychainService()
        let newCryptoService = MockCryptoService()
        newKeychainService.mockBiometricResult = true
        newKeychainService.mockVaultData = mockKeychainService.savedVaultData
        
        let newVaultManager = VaultManager(
            keychainService: newKeychainService,
            cryptoService: newCryptoService
        )
        
        await newVaultManager.unlock()
        
        // Then
        XCTAssertEqual(newVaultManager.getAllItems().count, 2)
        let items = newVaultManager.getAllItems()
        XCTAssertEqual(items[0].name, "First")
        XCTAssertEqual(items[1].name, "Second")
    }
    
    func testClearAllData() async throws {
        // Given
        await unlockVault()
        let item1 = VaultItem(name: "First", username: "first", password: "pass1")
        let item2 = VaultItem(name: "Second", username: "second", password: "pass2")
        
        await vaultManager.add(item1)
        await vaultManager.add(item2)
        
        XCTAssertEqual(vaultManager.getAllItems().count, 2)
        
        // When
        await vaultManager.clearAllData()
        
        // Then
        XCTAssertEqual(vaultManager.getAllItems().count, 0)
        XCTAssertTrue(mockKeychainService.clearAllDataCalled)
    }
    
    // MARK: - Test Error Handling
    
    func testUnlockWithCorruptedData() async throws {
        // Given
        mockKeychainService.mockBiometricResult = true
        mockKeychainService.mockVaultData = "corrupted data".data(using: .utf8)
        
        // When
        let result = await vaultManager.unlock()
        
        // Then - Should handle gracefully and start fresh
        XCTAssertTrue(result)
        XCTAssertTrue(vaultManager.isUnlocked)
        XCTAssertTrue(vaultManager.isEmpty)
    }
    
    func testAddItemWithEncryptionFailure() async throws {
        // Given
        await unlockVault()
        mockCryptoService.mockEncryptResult = nil // Simulate encryption failure
        
        let vaultItem = VaultItem(name: "Test", username: "test", password: "test")
        
        // When
        await vaultManager.add(vaultItem)
        
        // Then - Should handle gracefully
        XCTAssertEqual(vaultManager.getAllItems().count, 0)
    }
    
    // MARK: - Helper Methods
    
    private func unlockVault() async {
        mockKeychainService.mockBiometricResult = true
        mockKeychainService.mockVaultData = createMockVaultData()
        await vaultManager.unlock()
    }
    
    private func createMockVaultData() -> Data {
        // Create mock encrypted vault data
        let mockItems: [VaultItem] = []
        let mockVaultData = VaultData(items: mockItems, lastModified: Date())
        
        do {
            return try JSONEncoder().encode(mockVaultData)
        } catch {
            return Data()
        }
    }
}

// MARK: - Mock Keychain Service

class MockKeychainService: KeychainServiceProtocol {
    var mockBiometricResult = true
    var mockVaultData: Data?
    var savedVaultData: Data?
    var clearAllDataCalled = false
    
    func authenticateWithBiometrics() async -> Bool {
        return mockBiometricResult
    }
    
    func saveVaultData(_ data: Data) async throws {
        savedVaultData = data
    }
    
    func loadVaultData() async throws -> Data? {
        return mockVaultData
    }
    
    func clearAllData() async throws {
        clearAllDataCalled = true
        savedVaultData = nil
    }
}

// MARK: - Mock Crypto Service

class MockCryptoService: CryptoServiceProtocol {
    var mockEncryptResult: Data?
    var mockDecryptResult: Data?
    
    func encrypt(_ data: Data) async throws -> Data {
        if let result = mockEncryptResult {
            return result
        }
        // Return mock encrypted data
        return data
    }
    
    func decrypt(_ data: Data) async throws -> Data {
        if let result = mockDecryptResult {
            return result
        }
        // Return mock decrypted data
        return data
    }
}

// MARK: - VaultManager Test Extension

extension VaultManager {
    convenience init(keychainService: KeychainServiceProtocol, cryptoService: CryptoServiceProtocol) {
        self.init()
        self.keychainService = keychainService
        self.cryptoService = cryptoService
    }
}

// MARK: - VaultData Structure for Testing

struct VaultData: Codable {
    let items: [VaultItem]
    let lastModified: Date
}
