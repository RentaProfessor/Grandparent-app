import XCTest
import Foundation
@testable import GrandparentAI

/// Unit tests for WorkOrderStore
final class WorkOrderStoreTests: XCTestCase {
    var workOrderStore: WorkOrderStore!
    var mockPhotoStore: MockPhotoStore!
    var tempDirectory: URL!
    
    override func setUpWithError() throws {
        try super.setUpWithError()
        
        // Create temporary directory for testing
        tempDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("WorkOrderStoreTests")
            .appendingPathComponent(UUID().uuidString)
        
        try FileManager.default.createDirectory(
            at: tempDirectory,
            withIntermediateDirectories: true
        )
        
        // Create mock photo store
        mockPhotoStore = MockPhotoStore()
        
        // Create work order store with test configuration
        workOrderStore = WorkOrderStore(
            documentsDirectory: tempDirectory,
            photoStore: mockPhotoStore
        )
    }
    
    override func tearDownWithError() throws {
        // Clean up temporary directory
        try? FileManager.default.removeItem(at: tempDirectory)
        
        workOrderStore = nil
        mockPhotoStore = nil
        tempDirectory = nil
        
        try super.tearDownWithError()
    }
    
    // MARK: - Test Work Order Creation
    
    func testAddWorkOrder() async throws {
        // Given
        let workOrder = WorkOrder(
            title: "Test Request",
            details: "This is a test request"
        )
        
        // When
        await workOrderStore.addWorkOrder(workOrder)
        
        // Then
        XCTAssertEqual(workOrderStore.workOrders.count, 1)
        XCTAssertEqual(workOrderStore.workOrders.first?.title, "Test Request")
        XCTAssertEqual(workOrderStore.workOrders.first?.details, "This is a test request")
        XCTAssertEqual(workOrderStore.workOrders.first?.status, .pending)
    }
    
    func testAddMultipleWorkOrders() async throws {
        // Given
        let workOrder1 = WorkOrder(title: "First Request", details: "First details")
        let workOrder2 = WorkOrder(title: "Second Request", details: "Second details")
        
        // When
        await workOrderStore.addWorkOrder(workOrder1)
        await workOrderStore.addWorkOrder(workOrder2)
        
        // Then
        XCTAssertEqual(workOrderStore.workOrders.count, 2)
        XCTAssertEqual(workOrderStore.workOrders[0].title, "First Request")
        XCTAssertEqual(workOrderStore.workOrders[1].title, "Second Request")
    }
    
    // MARK: - Test Work Order Updates
    
    func testUpdateWorkOrder() async throws {
        // Given
        let workOrder = WorkOrder(title: "Original Title", details: "Original details")
        await workOrderStore.addWorkOrder(workOrder)
        
        var updatedWorkOrder = workOrder
        updatedWorkOrder.title = "Updated Title"
        updatedWorkOrder.status = .inProgress
        
        // When
        await workOrderStore.updateWorkOrder(updatedWorkOrder)
        
        // Then
        XCTAssertEqual(workOrderStore.workOrders.count, 1)
        XCTAssertEqual(workOrderStore.workOrders.first?.title, "Updated Title")
        XCTAssertEqual(workOrderStore.workOrders.first?.status, .inProgress)
    }
    
    func testUpdateNonExistentWorkOrder() async throws {
        // Given
        let nonExistentWorkOrder = WorkOrder(
            id: UUID(),
            title: "Non-existent",
            details: "This doesn't exist"
        )
        
        // When
        await workOrderStore.updateWorkOrder(nonExistentWorkOrder)
        
        // Then
        XCTAssertEqual(workOrderStore.workOrders.count, 0)
    }
    
    // MARK: - Test Work Order Deletion
    
    func testDeleteWorkOrder() async throws {
        // Given
        let workOrder = WorkOrder(title: "To Delete", details: "Will be deleted")
        await workOrderStore.addWorkOrder(workOrder)
        
        XCTAssertEqual(workOrderStore.workOrders.count, 1)
        
        // When
        await workOrderStore.deleteWorkOrder(workOrder)
        
        // Then
        XCTAssertEqual(workOrderStore.workOrders.count, 0)
    }
    
    func testDeleteWorkOrderWithPhoto() async throws {
        // Given
        let workOrder = WorkOrder(
            title: "With Photo",
            details: "Has a photo",
            photoFilename: "test-photo.jpg"
        )
        await workOrderStore.addWorkOrder(workOrder)
        
        // When
        await workOrderStore.deleteWorkOrder(workOrder)
        
        // Then
        XCTAssertEqual(workOrderStore.workOrders.count, 0)
        XCTAssertTrue(mockPhotoStore.deleteImageCalled)
        XCTAssertEqual(mockPhotoStore.deletedImageName, "test-photo.jpg")
    }
    
    // MARK: - Test Photo Attachment
    
    func testAttachPhoto() async throws {
        // Given
        let workOrder = WorkOrder(title: "Test", details: "Test details")
        await workOrderStore.addWorkOrder(workOrder)
        
        let testImage = createTestImage()
        let imageName = "test-image.jpg"
        mockPhotoStore.mockSaveResult = imageName
        
        // When
        await workOrderStore.attachPhoto(to: workOrder, image: testImage)
        
        // Then
        XCTAssertTrue(mockPhotoStore.saveImageCalled)
        XCTAssertEqual(mockPhotoStore.savedImageName, imageName)
        
        let updatedWorkOrder = workOrderStore.workOrders.first
        XCTAssertEqual(updatedWorkOrder?.photoFilename, imageName)
    }
    
    func testDeletePhoto() async throws {
        // Given
        let workOrder = WorkOrder(
            title: "With Photo",
            details: "Has photo",
            photoFilename: "existing-photo.jpg"
        )
        await workOrderStore.addWorkOrder(workOrder)
        
        // When
        await workOrderStore.deletePhoto(from: workOrder)
        
        // Then
        XCTAssertTrue(mockPhotoStore.deleteImageCalled)
        XCTAssertEqual(mockPhotoStore.deletedImageName, "existing-photo.jpg")
        
        let updatedWorkOrder = workOrderStore.workOrders.first
        XCTAssertNil(updatedWorkOrder?.photoFilename)
    }
    
    // MARK: - Test Persistence
    
    func testSaveAndLoadWorkOrders() async throws {
        // Given
        let workOrder1 = WorkOrder(title: "First", details: "First details")
        let workOrder2 = WorkOrder(title: "Second", details: "Second details")
        
        await workOrderStore.addWorkOrder(workOrder1)
        await workOrderStore.addWorkOrder(workOrder2)
        
        // When - Create new store instance to test loading
        let newPhotoStore = MockPhotoStore()
        let newWorkOrderStore = WorkOrderStore(
            documentsDirectory: tempDirectory,
            photoStore: newPhotoStore
        )
        
        await newWorkOrderStore.loadWorkOrders()
        
        // Then
        XCTAssertEqual(newWorkOrderStore.workOrders.count, 2)
        XCTAssertEqual(newWorkOrderStore.workOrders[0].title, "First")
        XCTAssertEqual(newWorkOrderStore.workOrders[1].title, "Second")
    }
    
    func testLoadEmptyStore() async throws {
        // When
        await workOrderStore.loadWorkOrders()
        
        // Then
        XCTAssertEqual(workOrderStore.workOrders.count, 0)
        XCTAssertFalse(workOrderStore.isLoading)
    }
    
    // MARK: - Test Sorting
    
    func testSortedWorkOrders() async throws {
        // Given
        let workOrder1 = WorkOrder(
            id: UUID(),
            title: "First",
            details: "First",
            createdAt: Date().addingTimeInterval(-3600) // 1 hour ago
        )
        let workOrder2 = WorkOrder(
            id: UUID(),
            title: "Second",
            details: "Second",
            createdAt: Date() // Now
        )
        
        await workOrderStore.addWorkOrder(workOrder1)
        await workOrderStore.addWorkOrder(workOrder2)
        
        // When
        let sorted = workOrderStore.sortedWorkOrders
        
        // Then - Should be sorted by creation date, newest first
        XCTAssertEqual(sorted.count, 2)
        XCTAssertEqual(sorted[0].title, "Second") // Newest first
        XCTAssertEqual(sorted[1].title, "First")  // Oldest last
    }
    
    // MARK: - Test Notes
    
    func testAddNoteToWorkOrder() async throws {
        // Given
        let workOrder = WorkOrder(title: "Test", details: "Test")
        await workOrderStore.addWorkOrder(workOrder)
        
        // When
        var updatedWorkOrder = workOrder
        updatedWorkOrder.addNote("Test note")
        await workOrderStore.updateWorkOrder(updatedWorkOrder)
        
        // Then
        let loadedWorkOrder = workOrderStore.workOrders.first
        XCTAssertEqual(loadedWorkOrder?.notes.count, 1)
        XCTAssertEqual(loadedWorkOrder?.notes.first?.text, "Test note")
    }
    
    func testLatestNote() async throws {
        // Given
        let workOrder = WorkOrder(title: "Test", details: "Test")
        await workOrderStore.addWorkOrder(workOrder)
        
        // When
        var updatedWorkOrder = workOrder
        updatedWorkOrder.addNote("First note")
        updatedWorkOrder.addNote("Second note")
        await workOrderStore.updateWorkOrder(updatedWorkOrder)
        
        // Then
        let loadedWorkOrder = workOrderStore.workOrders.first
        XCTAssertEqual(loadedWorkOrder?.notes.count, 2)
        XCTAssertEqual(loadedWorkOrder?.latestNote?.text, "Second note")
    }
    
    // MARK: - Test Error Handling
    
    func testLoadWorkOrdersWithCorruptedData() async throws {
        // Given - Create corrupted JSON file
        let corruptedData = "invalid json data".data(using: .utf8)!
        let fileURL = tempDirectory.appendingPathComponent("work_orders.json")
        try corruptedData.write(to: fileURL)
        
        // When
        await workOrderStore.loadWorkOrders()
        
        // Then - Should handle gracefully and have empty array
        XCTAssertEqual(workOrderStore.workOrders.count, 0)
        XCTAssertFalse(workOrderStore.isLoading)
    }
    
    // MARK: - Helper Methods
    
    private func createTestImage() -> UIImage {
        let size = CGSize(width: 100, height: 100)
        UIGraphicsBeginImageContextWithOptions(size, false, 0)
        UIColor.red.setFill()
        UIRectFill(CGRect(origin: .zero, size: size))
        let image = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()
        return image
    }
}

// MARK: - Mock Photo Store

class MockPhotoStore: PhotoStoreProtocol {
    var saveImageCalled = false
    var savedImageName: String?
    var mockSaveResult: String?
    
    var deleteImageCalled = false
    var deletedImageName: String?
    
    var loadImageCalled = false
    var loadImageName: String?
    var mockLoadResult: UIImage?
    
    func saveImage(_ image: UIImage) async -> String? {
        saveImageCalled = true
        savedImageName = mockSaveResult ?? "mock-saved-image.jpg"
        return savedImageName
    }
    
    func loadImage(named filename: String) async -> UIImage? {
        loadImageCalled = true
        loadImageName = filename
        return mockLoadResult
    }
    
    func deleteImage(named filename: String) async {
        deleteImageCalled = true
        deletedImageName = filename
    }
}

// MARK: - WorkOrderStore Test Extension

extension WorkOrderStore {
    convenience init(documentsDirectory: URL, photoStore: PhotoStoreProtocol) {
        self.init()
        self.documentsDirectory = documentsDirectory
        self.photoStore = photoStore
    }
}
