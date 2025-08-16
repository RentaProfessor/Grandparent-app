import Foundation
import OSLog

/// Store for managing work orders with local JSON persistence
@MainActor
final class WorkOrderStore: ObservableObject {
    @Published private(set) var workOrders: [WorkOrder] = []
    @Published private(set) var isLoading = false
    @Published private(set) var error: StoreError?
    
    private let photoStore = PhotoStore()
    private let logger = Logger(subsystem: "com.futureclarity.grandparentai", category: "WorkOrderStore")
    
    private let fileURL: URL
    
    init() {
        // Store work orders in Documents directory
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        fileURL = documentsPath.appendingPathComponent("workorders.json")
        logger.info("WorkOrderStore initialized with file: \(self.fileURL.path)")
    }
    
    // MARK: - Public API
    
    /// Load work orders from disk
    func loadWorkOrders() async {
        isLoading = true
        error = nil
        
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            workOrders = try decoder.decode([WorkOrder].self, from: data)
            logger.info("Loaded \(self.workOrders.count) work orders")
        } catch CocoaError.fileReadNoSuchFile {
            // File doesn't exist yet, start with empty array
            workOrders = []
            logger.info("No existing work orders file found, starting fresh")
        } catch {
            self.error = .loadFailed(error)
            logger.error("Failed to load work orders: \(error)")
        }
        
        isLoading = false
    }
    
    /// Save work orders to disk
    func saveWorkOrders() async {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(workOrders)
            try data.write(to: fileURL)
            logger.info("Saved \(self.workOrders.count) work orders")
        } catch {
            self.error = .saveFailed(error)
            logger.error("Failed to save work orders: \(error)")
        }
    }
    
    /// Add a new work order
    func addWorkOrder(_ workOrder: WorkOrder) async {
        workOrders.insert(workOrder, at: 0) // Insert at beginning for recency
        await saveWorkOrders()
        logger.info("Added work order: \(workOrder.title)")
    }
    
    /// Update an existing work order
    func updateWorkOrder(_ workOrder: WorkOrder) async {
        guard let index = workOrders.firstIndex(where: { $0.id == workOrder.id }) else {
            error = .workOrderNotFound(workOrder.id)
            return
        }
        
        workOrders[index] = workOrder
        await saveWorkOrders()
        logger.info("Updated work order: \(workOrder.title)")
    }
    
    /// Delete a work order and its associated photo
    func deleteWorkOrder(_ workOrder: WorkOrder) async {
        guard let index = workOrders.firstIndex(where: { $0.id == workOrder.id }) else {
            error = .workOrderNotFound(workOrder.id)
            return
        }
        
        // Delete associated photo if it exists
        if let photoFilename = workOrder.photoFilename {
            await photoStore.deletePhoto(filename: photoFilename)
        }
        
        workOrders.remove(at: index)
        await saveWorkOrders()
        logger.info("Deleted work order: \(workOrder.title)")
    }
    
    /// Attach a photo to a work order
    func attachPhoto(to workOrderId: UUID, image: UIImage) async -> Bool {
        guard let index = workOrders.firstIndex(where: { $0.id == workOrderId }) else {
            error = .workOrderNotFound(workOrderId)
            return false
        }
        
        // Delete old photo if it exists
        if let oldPhotoFilename = workOrders[index].photoFilename {
            await photoStore.deletePhoto(filename: oldPhotoFilename)
        }
        
        // Save new photo
        let filename = await photoStore.savePhoto(image, for: workOrderId)
        guard let filename = filename else {
            error = .photoSaveFailed
            return false
        }
        
        workOrders[index].photoFilename = filename
        await saveWorkOrders()
        logger.info("Attached photo to work order: \(workOrders[index].title)")
        return true
    }
    
    /// Remove photo from a work order
    func removePhoto(from workOrderId: UUID) async {
        guard let index = workOrders.firstIndex(where: { $0.id == workOrderId }) else {
            error = .workOrderNotFound(workOrderId)
            return
        }
        
        if let photoFilename = workOrders[index].photoFilename {
            await photoStore.deletePhoto(filename: photoFilename)
            workOrders[index].photoFilename = nil
            await saveWorkOrders()
            logger.info("Removed photo from work order: \(workOrders[index].title)")
        }
    }
    
    /// Get photo for a work order
    func getPhoto(for workOrder: WorkOrder) async -> UIImage? {
        guard let photoFilename = workOrder.photoFilename else { return nil }
        return await photoStore.loadPhoto(filename: photoFilename)
    }
    
    // MARK: - Convenience Methods
    
    /// Get work orders sorted by creation date (newest first)
    var sortedWorkOrders: [WorkOrder] {
        workOrders.sorted { $0.createdAt > $1.createdAt }
    }
    
    /// Get work orders filtered by status
    func workOrders(with status: WorkOrder.Status) -> [WorkOrder] {
        workOrders.filter { $0.status == status }
    }
    
    /// Get count of work orders by status
    func count(for status: WorkOrder.Status) -> Int {
        workOrders.filter { $0.status == status }.count
    }
    
    /// Find work order by ID
    func workOrder(with id: UUID) -> WorkOrder? {
        workOrders.first { $0.id == id }
    }
    
    /// Clear error state
    func clearError() {
        error = nil
    }
    
    // MARK: - Error Types
    
    enum StoreError: LocalizedError {
        case loadFailed(Error)
        case saveFailed(Error)
        case workOrderNotFound(UUID)
        case photoSaveFailed
        
        var errorDescription: String? {
            switch self {
            case .loadFailed(let error):
                return "Failed to load work orders: \(error.localizedDescription)"
            case .saveFailed(let error):
                return "Failed to save work orders: \(error.localizedDescription)"
            case .workOrderNotFound(let id):
                return "Work order not found: \(id)"
            case .photoSaveFailed:
                return "Failed to save photo"
            }
        }
        
        var recoverySuggestion: String? {
            switch self {
            case .loadFailed, .saveFailed:
                return "Please try again. If the problem persists, restart the app."
            case .workOrderNotFound:
                return "The work order may have been deleted. Please refresh the list."
            case .photoSaveFailed:
                return "Please try taking the photo again or choose a different image."
            }
        }
    }
}

// MARK: - Preview Support

extension WorkOrderStore {
    /// Create a store with sample data for previews
    static func preview() -> WorkOrderStore {
        let store = WorkOrderStore()
        store.workOrders = [
            WorkOrder(title: "Wi-Fi not working", details: "The internet stopped working this morning. The router lights are blinking."),
            WorkOrder(title: "Email problems", details: "Can't send emails from my iPhone. They just sit in the outbox."),
            WorkOrder(title: "Netflix login issue", details: "Netflix says my password is wrong but I'm sure it's correct.")
        ]
        
        // Set different statuses for preview
        store.workOrders[1].status = .inProgress
        store.workOrders[2].status = .done
        
        return store
    }
}

// MARK: - Required Import Placeholders

// These would be real imports in the actual implementation
private protocol UIImage {}
extension UIImage {
    // Placeholder for UIImage in actual implementation
}
