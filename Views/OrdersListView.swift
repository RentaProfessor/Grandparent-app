import SwiftUI

/// List view for displaying work order history
struct OrdersListView: View {
    @EnvironmentObject var workOrderStore: WorkOrderStore
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedWorkOrder: WorkOrder?
    @State private var showingDetail = false
    @State private var isRefreshing = false
    
    var body: some View {
        NavigationView {
            Group {
                if workOrderStore.isLoading {
                    loadingView
                } else if workOrderStore.workOrders.isEmpty {
                    emptyStateView
                } else {
                    ordersList
                }
            }
            .navigationTitle("Past Requests")
            .navigationBarTitleDisplayMode(.large)
            .background(Color.primaryBackground)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                    .accessibilityLabel("Close past requests")
                }
            }
            .refreshable {
                await refreshOrders()
            }
            .sheet(isPresented: $showingDetail) {
                if let workOrder = selectedWorkOrder {
                    OrderDetailView(workOrder: workOrder)
                        .environmentObject(workOrderStore)
                }
            }
        }
    }
    
    // MARK: - Loading View
    
    private var loadingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
            
            Text("Loading your requests...")
                .font(.headline)
                .foregroundColor(.secondaryText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.primaryBackground)
    }
    
    // MARK: - Empty State View
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "doc.text")
                .font(.system(size: 80))
                .foregroundColor(.secondaryText)
                .accessibilityHidden(true)
            
            Text("No Help Requests Yet")
                .font(.title2)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            
            Text("When you submit help requests, they'll appear here so you can track their progress.")
                .font(.body)
                .foregroundColor(.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            ActionButton(
                title: "Request Help",
                icon: "plus.circle.fill",
                color: .blue
            ) {
                dismiss()
            }
            .padding(.top, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.primaryBackground)
    }
    
    // MARK: - Orders List
    
    private var ordersList: some View {
        List {
            ForEach(workOrderStore.sortedWorkOrders) { workOrder in
                OrderRowView(workOrder: workOrder)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        selectedWorkOrder = workOrder
                        showingDetail = true
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(workOrder.title), \(workOrder.status.displayName), created \(formatDate(workOrder.createdAt))")
                    .accessibilityHint("Tap to view details")
            }
        }
        .listStyle(PlainListStyle())
        .refreshable {
            await refreshOrders()
        }
    }
    
    // MARK: - Actions
    
    private func refreshOrders() async {
        isRefreshing = true
        await workOrderStore.loadWorkOrders()
        isRefreshing = false
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Order Row View

struct OrderRowView: View {
    let workOrder: WorkOrder
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header with title and status
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(workOrder.title)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.primaryText)
                        .lineLimit(2)
                    
                    Text(formatDate(workOrder.createdAt))
                        .font(.caption)
                        .foregroundColor(.secondaryText)
                }
                
                Spacer()
                
                // Status chip
                StatusChip(status: workOrder.status)
            }
            
            // Preview of details
            if !workOrder.details.isEmpty {
                Text(workOrder.details)
                    .font(.subheadline)
                    .foregroundColor(.secondaryText)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            
            // Photo indicator
            if workOrder.hasPhoto {
                HStack(spacing: 4) {
                    Image(systemName: "photo.fill")
                        .font(.caption)
                        .foregroundColor(.blue)
                    
                    Text("Photo attached")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            }
            
            // Latest note indicator
            if let latestNote = workOrder.latestNote {
                HStack(spacing: 4) {
                    Image(systemName: "note.text")
                        .font(.caption)
                        .foregroundColor(.orange)
                    
                    Text("Latest note: \(latestNote.text)")
                        .font(.caption)
                        .foregroundColor(.orange)
                        .lineLimit(1)
                }
            }
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Status Chip

struct StatusChip: View {
    let status: WorkOrder.Status
    
    var body: some View {
        Text(status.displayName)
            .font(.caption)
            .fontWeight(.medium)
            .foregroundColor(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(statusColor)
            .cornerRadius(12)
            .accessibilityLabel("Status: \(status.displayName)")
    }
    
    private var statusColor: Color {
        switch status {
        case .pending:
            return .orange
        case .inProgress:
            return .blue
        case .done:
            return .green
        }
    }
}

// MARK: - Preview

struct OrdersListView_Previews: PreviewProvider {
    static var previews: some View {
        OrdersListView()
            .environmentObject(WorkOrderStore.preview())
    }
}
