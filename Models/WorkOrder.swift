import Foundation

/// Represents a work order or help request from a grandparent
struct WorkOrder: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var details: String
    let createdAt: Date
    var status: Status
    var photoFilename: String?
    var notes: [Note]
    
    enum Status: String, CaseIterable, Codable {
        case pending = "pending"
        case inProgress = "in_progress"
        case done = "done"
        
        var displayName: String {
            switch self {
            case .pending:
                return "Pending"
            case .inProgress:
                return "In Progress"
            case .done:
                return "Done"
            }
        }
        
        var color: String {
            switch self {
            case .pending:
                return "orange"
            case .inProgress:
                return "blue"
            case .done:
                return "green"
            }
        }
    }
    
    struct Note: Identifiable, Codable, Equatable {
        let id: UUID
        let text: String
        let addedAt: Date
        
        init(text: String) {
            self.id = UUID()
            self.text = text
            self.addedAt = Date()
        }
    }
    
    init(title: String, details: String) {
        self.id = UUID()
        self.title = title
        self.details = details
        self.createdAt = Date()
        self.status = .pending
        self.photoFilename = nil
        self.notes = []
    }
    
    /// Add a note to this work order
    mutating func addNote(_ text: String) {
        notes.append(Note(text: text))
    }
    
    /// Update the status and optionally add a note
    mutating func updateStatus(_ newStatus: Status, note: String? = nil) {
        status = newStatus
        if let note = note, !note.isEmpty {
            addNote(note)
        }
    }
    
    /// Check if this work order has a photo attached
    var hasPhoto: Bool {
        photoFilename != nil && !photoFilename!.isEmpty
    }
    
    /// Get the most recent note, if any
    var latestNote: Note? {
        notes.sorted { $0.addedAt > $1.addedAt }.first
    }
}

// MARK: - Convenience Extensions

extension WorkOrder {
    /// Create a work order from AI tech helper handoff
    static func fromTechHelperHandoff(title: String, details: String) -> WorkOrder {
        var order = WorkOrder(title: title, details: details)
        order.addNote("Created from Tech Helper recommendation")
        return order
    }
}

extension WorkOrder.Status {
    /// Get the next logical status in the workflow
    var nextStatus: WorkOrder.Status? {
        switch self {
        case .pending:
            return .inProgress
        case .inProgress:
            return .done
        case .done:
            return nil
        }
    }
    
    /// Check if this status can transition to another status
    func canTransitionTo(_ newStatus: WorkOrder.Status) -> Bool {
        switch (self, newStatus) {
        case (.pending, .inProgress), (.pending, .done):
            return true
        case (.inProgress, .done), (.inProgress, .pending):
            return true
        case (.done, .pending), (.done, .inProgress):
            return true
        default:
            return false
        }
    }
}
