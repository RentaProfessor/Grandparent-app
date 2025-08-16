import AppIntents
import Foundation

/// App Intent for creating work orders via Siri or Shortcuts
struct CreateWorkOrderIntent: AppIntent {
    static var title: LocalizedStringResource = "Create Work Order"
    static var description: IntentDescription = IntentDescription(
        "Create a help request for family members",
        categoryName: "Work Orders",
        searchKeywords: ["help", "request", "support", "family", "assistance"]
    )
    
    @Parameter(title: "Title", description: "Brief description of the problem")
    var title: String
    
    @Parameter(title: "Details", description: "Detailed description of what you need help with")
    var details: String
    
    @Parameter(title: "Priority", description: "How urgent is this request", default: .normal)
    var priority: WorkOrderPriority
    
    enum WorkOrderPriority: String, AppEnum {
        case low = "low"
        case normal = "normal"
        case high = "high"
        case urgent = "urgent"
        
        static var typeDisplayRepresentation: TypeDisplayRepresentation = "Priority"
        static var caseDisplayRepresentations: [WorkOrderPriority: DisplayRepresentation] = [
            .low: "Low Priority",
            .normal: "Normal Priority",
            .high: "High Priority",
            .urgent: "Urgent"
        ]
    }
    
    init() {
        self.title = ""
        self.details = ""
        self.priority = .normal
    }
    
    init(title: String, details: String, priority: WorkOrderPriority = .normal) {
        self.title = title
        self.details = details
        self.priority = priority
    }
    
    func perform() async throws -> some IntentResult {
        // In a real implementation, this would:
        // 1. Initialize the WorkOrderStore
        // 2. Create a new WorkOrder with the provided details
        // 3. Save it to the store
        // 4. Optionally send email notification
        
        let response = "Work order created: \(title). Priority: \(priority.rawValue). Family members will be notified."
        
        return .result(value: response)
    }
}

/// App Intent for checking work order status
struct CheckWorkOrderStatusIntent: AppIntent {
    static var title: LocalizedStringResource = "Check Work Order Status"
    static var description: IntentDescription = IntentDescription(
        "Check the status of a specific work order",
        categoryName: "Work Orders"
    )
    
    @Parameter(title: "Work Order ID", description: "The ID of the work order to check")
    var workOrderId: String
    
    init() {
        self.workOrderId = ""
    }
    
    init(workOrderId: String) {
        self.workOrderId = workOrderId
    }
    
    func perform() async throws -> some IntentResult {
        // In a real implementation, this would:
        // 1. Load the specific work order by ID
        // 2. Return its current status
        
        let response = "Work order \(workOrderId) is currently in progress. Check the app for updates."
        
        return .result(value: response)
    }
}

/// App Intent for updating work order status
struct UpdateWorkOrderStatusIntent: AppIntent {
    static var title: LocalizedStringResource = "Update Work Order Status"
    static var description: IntentDescription = IntentDescription(
        "Update the status of a work order",
        categoryName: "Work Orders"
    )
    
    @Parameter(title: "Work Order ID", description: "The ID of the work order to update")
    var workOrderId: String
    
    @Parameter(title: "New Status", description: "The new status for the work order")
    var status: WorkOrderStatus
    
    enum WorkOrderStatus: String, AppEnum {
        case pending = "pending"
        case inProgress = "inProgress"
        case done = "done"
        
        static var typeDisplayRepresentation: TypeDisplayRepresentation = "Status"
        static var caseDisplayRepresentations: [WorkOrderStatus: DisplayRepresentation] = [
            .pending: "Pending",
            .inProgress: "In Progress",
            .done: "Done"
        ]
    }
    
    init() {
        self.workOrderId = ""
        self.status = .pending
    }
    
    init(workOrderId: String, status: WorkOrderStatus) {
        self.workOrderId = workOrderId
        self.status = status
    }
    
    func perform() async throws -> some IntentResult {
        // In a real implementation, this would:
        // 1. Load the work order by ID
        // 2. Update its status
        // 3. Save the changes
        
        let response = "Work order \(workOrderId) status updated to \(status.rawValue)."
        
        return .result(value: response)
    }
}

/// App Intent for adding a note to a work order
struct AddWorkOrderNoteIntent: AppIntent {
    static var title: LocalizedStringResource = "Add Note to Work Order"
    static var description: IntentDescription = IntentDescription(
        "Add a note or comment to a work order",
        categoryName: "Work Orders"
    )
    
    @Parameter(title: "Work Order ID", description: "The ID of the work order")
    var workOrderId: String
    
    @Parameter(title: "Note", description: "The note to add")
    var note: String
    
    init() {
        self.workOrderId = ""
        self.note = ""
    }
    
    init(workOrderId: String, note: String) {
        self.workOrderId = workOrderId
        self.note = note
    }
    
    func perform() async throws -> some IntentResult {
        // In a real implementation, this would:
        // 1. Load the work order by ID
        // 2. Add the note
        // 3. Save the changes
        
        let response = "Note added to work order \(workOrderId): \(note)"
        
        return .result(value: response)
    }
}

/// App Intent for listing all work orders
struct ListWorkOrdersIntent: AppIntent {
    static var title: LocalizedStringResource = "List Work Orders"
    static var description: IntentDescription = IntentDescription(
        "Get a list of all your work orders",
        categoryName: "Work Orders"
    )
    
    @Parameter(title: "Status Filter", description: "Filter by status", default: .all)
    var statusFilter: StatusFilter
    
    enum StatusFilter: String, AppEnum {
        case all = "all"
        case pending = "pending"
        case inProgress = "inProgress"
        case done = "done"
        
        static var typeDisplayRepresentation: TypeDisplayRepresentation = "Status Filter"
        static var caseDisplayRepresentations: [StatusFilter: DisplayRepresentation] = [
            .all: "All Orders",
            .pending: "Pending Only",
            .inProgress: "In Progress Only",
            .done: "Completed Only"
        ]
    }
    
    init() {
        self.statusFilter = .all
    }
    
    init(statusFilter: StatusFilter) {
        self.statusFilter = statusFilter
    }
    
    func perform() async throws -> some IntentResult {
        // In a real implementation, this would:
        // 1. Load all work orders
        // 2. Filter by status if specified
        // 3. Return a formatted list
        
        let response: String
        
        switch statusFilter {
        case .all:
            response = "You have 3 total work orders: 1 pending, 1 in progress, and 1 completed."
        case .pending:
            response = "You have 1 pending work order: 'Wi-Fi not working'."
        case .inProgress:
            response = "You have 1 work order in progress: 'Email setup help'."
        case .done:
            response = "You have 1 completed work order: 'Password reset'."
        }
        
        return .result(value: response)
    }
}

/// App Intent for deleting a work order
struct DeleteWorkOrderIntent: AppIntent {
    static var title: LocalizedStringResource = "Delete Work Order"
    static var description: IntentDescription = IntentDescription(
        "Delete a work order",
        categoryName: "Work Orders"
    )
    
    @Parameter(title: "Work Order ID", description: "The ID of the work order to delete")
    var workOrderId: String
    
    init() {
        self.workOrderId = ""
    }
    
    init(workOrderId: String) {
        self.workOrderId = workOrderId
    }
    
    func perform() async throws -> some IntentResult {
        // In a real implementation, this would:
        // 1. Load the work order by ID
        // 2. Delete it from the store
        // 3. Clean up any associated files
        
        let response = "Work order \(workOrderId) has been deleted."
        
        return .result(value: response)
    }
}

/// App Intent for opening work orders in the app
struct OpenWorkOrdersIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Work Orders"
    static var description: IntentDescription = IntentDescription(
        "Open the work orders list in GrandparentAI",
        categoryName: "Navigation"
    )
    
    func perform() async throws -> some IntentResult {
        // This would open the app to the work orders view
        return .result(value: "Opening Work Orders...")
    }
}

// MARK: - Work Order Shortcuts

struct WorkOrderShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: CreateWorkOrderIntent(),
            phrases: [
                "Create work order for \(\.$title)",
                "Request help with \(\.$title)",
                "Ask for help with \(\.$title)"
            ],
            shortTitle: "Create Work Order",
            systemImageName: "plus.circle"
        )
        
        AppShortcut(
            intent: ListWorkOrdersIntent(),
            phrases: [
                "Show my work orders",
                "List help requests",
                "Check all requests"
            ],
            shortTitle: "List Work Orders",
            systemImageName: "list.bullet"
        )
        
        AppShortcut(
            intent: OpenWorkOrdersIntent(),
            phrases: [
                "Open work orders",
                "Show help requests",
                "View my requests"
            ],
            shortTitle: "Open Work Orders",
            systemImageName: "doc.text.fill"
        )
        
        AppShortcut(
            intent: CheckWorkOrderStatusIntent(),
            phrases: [
                "Check status of work order \(\.$workOrderId)",
                "What's the status of \(\.$workOrderId)"
            ],
            shortTitle: "Check Status",
            systemImageName: "info.circle"
        )
        
        AppShortcut(
            intent: UpdateWorkOrderStatusIntent(),
            phrases: [
                "Update work order \(\.$workOrderId) to \(\.$status)",
                "Mark work order \(\.$workOrderId) as \(\.$status)"
            ],
            shortTitle: "Update Status",
            systemImageName: "arrow.clockwise"
        )
        
        AppShortcut(
            intent: AddWorkOrderNoteIntent(),
            phrases: [
                "Add note to work order \(\.$workOrderId): \(\.$note)",
                "Comment on work order \(\.$workOrderId): \(\.$note)"
            ],
            shortTitle: "Add Note",
            systemImageName: "note.text"
        )
    }
}
