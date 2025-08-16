import SwiftUI

/// Detail view for displaying and managing work orders
struct OrderDetailView: View {
    @EnvironmentObject var workOrderStore: WorkOrderStore
    @Environment(\.dismiss) private var dismiss
    
    let workOrder: WorkOrder
    
    @State private var currentWorkOrder: WorkOrder
    @State private var photoImage: UIImage?
    @State private var showingStatusPicker = false
    @State private var showingAddNote = false
    @State private var newNoteText = ""
    @State private var showingDeleteAlert = false
    @State private var showingEmailAlert = false
    @State private var isUpdating = false
    
    @AppStorage(.userEmailKey) private var userEmail = ""
    
    init(workOrder: WorkOrder) {
        self.workOrder = workOrder
        self._currentWorkOrder = State(initialValue: workOrder)
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Header with status
                    headerSection
                    
                    // Details
                    detailsSection
                    
                    // Photo section
                    if currentWorkOrder.hasPhoto {
                        photoSection
                    }
                    
                    // Notes section
                    if !currentWorkOrder.notes.isEmpty {
                        notesSection
                    }
                    
                    // Action buttons
                    actionButtonsSection
                    
                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle("Request Details")
            .navigationBarTitleDisplayMode(.large)
            .background(Color.primaryBackground)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Back") {
                        dismiss()
                    }
                    .accessibilityLabel("Go back to requests list")
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("Update Status") {
                            showingStatusPicker = true
                        }
                        
                        Button("Add Note") {
                            showingAddNote = true
                        }
                        
                        if !userEmail.isEmpty {
                            Button("Email Details") {
                                showingEmailAlert = true
                            }
                        }
                        
                        Button("Delete Request", role: .destructive) {
                            showingDeleteAlert = true
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.title2)
                            .foregroundColor(.primaryText)
                    }
                    .accessibilityLabel("More options")
                }
            }
        }
        .task {
            await loadPhoto()
        }
        .onChange(of: currentWorkOrder) { _ in
            Task {
                await updateWorkOrder()
            }
        }
        .sheet(isPresented: $showingStatusPicker) {
            StatusPickerView(
                currentStatus: currentWorkOrder.status,
                onStatusSelected: { newStatus in
                    currentWorkOrder.status = newStatus
                    showingStatusPicker = false
                }
            )
        }
        .alert("Add Note", isPresented: $showingAddNote) {
            TextField("Enter note", text: $newNoteText, axis: .vertical)
                .lineLimit(3...6)
            
            Button("Cancel", role: .cancel) {
                newNoteText = ""
            }
            
            Button("Add") {
                if !newNoteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    currentWorkOrder.addNote(newNoteText.trimmingCharacters(in: .whitespacesAndNewlines))
                    newNoteText = ""
                }
            }
        } message: {
            Text("Add a note to track progress or provide additional information.")
        }
        .alert("Delete Request", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deleteWorkOrder()
            }
        } message: {
            Text("Are you sure you want to delete this help request? This action cannot be undone.")
        }
        .alert("Email Details", isPresented: $showingEmailAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Send Email") {
                sendEmail()
            }
        } message: {
            Text("Send the details of this request to \(userEmail)?")
        }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: 16) {
            // Title
            Text(currentWorkOrder.title)
                .font(.title2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            
            // Status and date
            HStack {
                StatusChip(status: currentWorkOrder.status)
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Created")
                        .font(.caption)
                        .foregroundColor(.secondaryText)
                    
                    Text(formatDate(currentWorkOrder.createdAt))
                        .font(.caption)
                        .foregroundColor(.primaryText)
                }
            }
        }
        .padding()
        .background(Color.secondaryBackground)
        .cornerRadius(AppConstants.cornerRadius)
    }
    
    // MARK: - Details Section
    
    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Description")
                .font(.headline)
                .foregroundColor(.primaryText)
            
            Text(currentWorkOrder.details)
                .font(.body)
                .foregroundColor(.primaryText)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .background(Color.secondaryBackground)
        .cornerRadius(AppConstants.cornerRadius)
    }
    
    // MARK: - Photo Section
    
    private var photoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Photo")
                .font(.headline)
                .foregroundColor(.primaryText)
            
            if let photoImage = photoImage {
                Image(uiImage: photoImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 300)
                    .cornerRadius(AppConstants.cornerRadius)
                    .accessibilityLabel("Attached photo")
            } else {
                HStack {
                    ProgressView()
                        .scaleEffect(0.8)
                    
                    Text("Loading photo...")
                        .font(.subheadline)
                        .foregroundColor(.secondaryText)
                }
                .frame(height: 100)
                .frame(maxWidth: .infinity)
                .background(Color.tertiaryBackground)
                .cornerRadius(AppConstants.cornerRadius)
            }
        }
        .padding()
        .background(Color.secondaryBackground)
        .cornerRadius(AppConstants.cornerRadius)
    }
    
    // MARK: - Notes Section
    
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Notes")
                .font(.headline)
                .foregroundColor(.primaryText)
            
            ForEach(currentWorkOrder.notes.sorted(by: { $0.addedAt < $1.addedAt })) { note in
                VStack(alignment: .leading, spacing: 4) {
                    Text(note.text)
                        .font(.body)
                        .foregroundColor(.primaryText)
                        .multilineTextAlignment(.leading)
                    
                    Text(formatDate(note.addedAt))
                        .font(.caption)
                        .foregroundColor(.secondaryText)
                }
                .padding()
                .background(Color.tertiaryBackground)
                .cornerRadius(AppConstants.cornerRadius)
            }
        }
        .padding()
        .background(Color.secondaryBackground)
        .cornerRadius(AppConstants.cornerRadius)
    }
    
    // MARK: - Action Buttons Section
    
    private var actionButtonsSection: some View {
        VStack(spacing: 12) {
            // Update status button
            ActionButton(
                title: "Update Status",
                icon: "arrow.clockwise",
                color: .blue
            ) {
                showingStatusPicker = true
            }
            .accessibilityHint("Change the status of this request")
            
            // Add note button
            ActionButton(
                title: "Add Note",
                icon: "note.text.badge.plus",
                color: .orange
            ) {
                showingAddNote = true
            }
            .accessibilityHint("Add a note to this request")
            
            // Email button (if email configured)
            if !userEmail.isEmpty {
                ActionButton(
                    title: "Email Details",
                    icon: "envelope.fill",
                    color: .green
                ) {
                    showingEmailAlert = true
                }
                .accessibilityHint("Send email with request details")
            }
            
            // Delete button
            ActionButton(
                title: "Delete Request",
                icon: "trash.fill",
                color: .red,
                isDestructive: true
            ) {
                showingDeleteAlert = true
            }
            .accessibilityHint("Delete this request permanently")
        }
    }
    
    // MARK: - Actions
    
    private func loadPhoto() async {
        if currentWorkOrder.hasPhoto {
            photoImage = await workOrderStore.getPhoto(for: currentWorkOrder)
        }
    }
    
    private func updateWorkOrder() async {
        isUpdating = true
        await workOrderStore.updateWorkOrder(currentWorkOrder)
        isUpdating = false
    }
    
    private func deleteWorkOrder() {
        Task {
            await workOrderStore.deleteWorkOrder(currentWorkOrder)
            await MainActor.run {
                dismiss()
            }
        }
    }
    
    private func sendEmail() {
        let emailSender = EmailSender()
        
        if let photoImage = photoImage {
            emailSender.sendWorkOrder(currentWorkOrder, to: userEmail, photo: photoImage)
        } else {
            emailSender.sendWorkOrder(currentWorkOrder, to: userEmail)
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Status Picker View

struct StatusPickerView: View {
    @Environment(\.dismiss) private var dismiss
    
    let currentStatus: WorkOrder.Status
    let onStatusSelected: (WorkOrder.Status) -> Void
    
    var body: some View {
        NavigationView {
            List {
                ForEach(WorkOrder.Status.allCases, id: \.self) { status in
                    Button(action: {
                        onStatusSelected(status)
                    }) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(status.displayName)
                                    .font(.headline)
                                    .foregroundColor(.primaryText)
                                
                                Text(statusDescription(for: status))
                                    .font(.caption)
                                    .foregroundColor(.secondaryText)
                            }
                            
                            Spacer()
                            
                            if status == currentStatus {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                                    .font(.title3)
                            }
                        }
                    }
                    .accessibilityLabel("\(status.displayName): \(statusDescription(for: status))")
                    .accessibilityAddTraits(status == currentStatus ? .isSelected : [])
                }
            }
            .navigationTitle("Update Status")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func statusDescription(for status: WorkOrder.Status) -> String {
        switch status {
        case .pending:
            return "Waiting for someone to help"
        case .inProgress:
            return "Someone is working on this"
        case .done:
            return "Request has been completed"
        }
    }
}

// MARK: - Preview

struct OrderDetailView_Previews: PreviewProvider {
    static var previews: some View {
        OrderDetailView(workOrder: WorkOrder(title: "Test Request", details: "This is a test request with some details."))
            .environmentObject(WorkOrderStore.preview())
    }
}
