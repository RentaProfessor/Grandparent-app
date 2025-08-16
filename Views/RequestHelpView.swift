import SwiftUI
import PhotosUI

/// View for creating and submitting work orders
struct RequestHelpView: View {
    @EnvironmentObject var workOrderStore: WorkOrderStore
    @EnvironmentObject var speechService: SpeechService
    
    @Environment(\.dismiss) private var dismiss
    
    @State private var title = ""
    @State private var details = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var photoImage: UIImage?
    @State private var isSubmitting = false
    @State private var showingSuccessAlert = false
    @State private var showingErrorAlert = false
    @State private var showingEmailAlert = false
    @State private var showingDiscardAlert = false
    
    @AppStorage(.userEmailKey) private var userEmail = ""
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    headerSection
                    
                    // Title input
                    titleSection
                    
                    // Details input
                    detailsSection
                    
                    // Photo section
                    photoSection
                    
                    // Submit button
                    submitSection
                    
                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle("Request Help")
            .navigationBarTitleDisplayMode(.large)
            .background(Color.primaryBackground)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        if hasChanges {
                            showingDiscardAlert = true
                        } else {
                            dismiss()
                        }
                    }
                    .accessibilityLabel("Cancel and discard changes")
                }
            }
        }
        .alert("Work Order Submitted", isPresented: $showingSuccessAlert) {
            Button("OK") {
                dismiss()
            }
        } message: {
            Text("Your help request has been submitted successfully. Someone will contact you soon.")
        }
        .alert("Submission Error", isPresented: $showingErrorAlert) {
            Button("OK") { }
        } message: {
            Text("Failed to submit work order. Please try again.")
        }
        .alert("Email Not Configured", isPresented: $showingEmailAlert) {
            Button("OK") { }
            Button("Settings") {
                openSettings()
            }
        } message: {
            Text("To receive email notifications, please configure an email account in Settings.")
        }
        .confirmAlert(
            title: "Discard Changes?",
            message: "You have unsaved changes. Are you sure you want to discard them?",
            confirmTitle: "Discard",
            cancelTitle: "Keep Editing",
            isDestructive: true,
            isPresented: $showingDiscardAlert
        ) {
            dismiss()
        }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "plus.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.blue)
                .accessibilityHidden(true)
            
            Text("Submit a Help Request")
                .font(.title2)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            
            Text("Describe your problem and we'll help you get it resolved.")
                .font(.body)
                .foregroundColor(.secondaryText)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 20)
    }
    
    // MARK: - Title Section
    
    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Title")
                    .font(.headline)
                    .foregroundColor(.primaryText)
                
                Spacer()
                
                // Voice input button
                Button(action: toggleTitleRecording) {
                    Image(systemName: speechService.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                        .font(.title2)
                        .foregroundColor(speechService.isRecording ? .red : .blue)
                        .frame(width: 44, height: 44)
                        .background(
                            Circle()
                                .fill(speechService.isRecording ? Color.red.opacity(0.1) : Color.blue.opacity(0.1))
                        )
                }
                .disabled(!speechService.isEnabled)
                .accessibilityLabel(speechService.isRecording ? "Stop recording title" : "Start voice input for title")
            }
            
            TextField("Brief description of the problem", text: $title, axis: .vertical)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .lineLimit(2...4)
                .accessibilityLabel("Title text field")
                .accessibilityHint("Enter a brief description of your problem or use voice input")
            
            // Recording indicator
            if speechService.isRecording {
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                        .scaleEffect(speechService.isRecording ? 1.2 : 1.0)
                        .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: speechService.isRecording)
                    
                    Text("Recording title...")
                        .font(.caption)
                        .foregroundColor(.red)
                }
                .accessibilityLabel("Recording in progress")
            }
        }
        .onReceive(speechService.$transcribedText) { transcribedText in
            if !transcribedText.isEmpty {
                title = speechService.appendToText(title)
                speechService.clearTranscribedText()
            }
        }
    }
    
    // MARK: - Details Section
    
    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Details")
                    .font(.headline)
                    .foregroundColor(.primaryText)
                
                Spacer()
                
                // Voice input button
                Button(action: toggleDetailsRecording) {
                    Image(systemName: speechService.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                        .font(.title2)
                        .foregroundColor(speechService.isRecording ? .red : .blue)
                        .frame(width: 44, height: 44)
                        .background(
                            Circle()
                                .fill(speechService.isRecording ? Color.red.opacity(0.1) : Color.blue.opacity(0.1))
                        )
                }
                .disabled(!speechService.isEnabled)
                .accessibilityLabel(speechService.isRecording ? "Stop recording details" : "Start voice input for details")
            }
            
            TextEditor(text: $details)
                .frame(minHeight: 120)
                .padding(8)
                .background(Color(.systemGray6))
                .cornerRadius(AppConstants.cornerRadius)
                .overlay(
                    RoundedRectangle(cornerRadius: AppConstants.cornerRadius)
                        .stroke(Color(.systemGray4), lineWidth: 1)
                )
                .overlay(
                    Group {
                        if details.isEmpty {
                            Text("Describe the problem in detail...")
                                .foregroundColor(.secondaryText)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .allowsHitTesting(false)
                        }
                    },
                    alignment: .topLeading
                )
                .accessibilityLabel("Details text editor")
                .accessibilityHint("Enter detailed description of your problem or use voice input")
            
            // Recording indicator
            if speechService.isRecording {
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                        .scaleEffect(speechService.isRecording ? 1.2 : 1.0)
                        .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: speechService.isRecording)
                    
                    Text("Recording details...")
                        .font(.caption)
                        .foregroundColor(.red)
                }
                .accessibilityLabel("Recording in progress")
            }
        }
        .onReceive(speechService.$transcribedText) { transcribedText in
            if !transcribedText.isEmpty {
                details = speechService.appendToText(details)
                speechService.clearTranscribedText()
            }
        }
    }
    
    // MARK: - Photo Section
    
    private var photoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Photo (Optional)")
                .font(.headline)
                .foregroundColor(.primaryText)
            
            if let photoImage = photoImage {
                // Display selected photo
                VStack(spacing: 12) {
                    Image(uiImage: photoImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxHeight: 200)
                        .cornerRadius(AppConstants.cornerRadius)
                        .accessibilityLabel("Selected photo")
                    
                    HStack {
                        Button("Remove Photo") {
                            self.photoImage = nil
                            self.selectedPhoto = nil
                        }
                        .foregroundColor(.red)
                        .accessibilityLabel("Remove photo")
                        
                        Spacer()
                        
                        Text("Tap to change")
                            .font(.caption)
                            .foregroundColor(.secondaryText)
                    }
                }
            }
            
            // Photo picker
            PhotosPicker(
                selection: $selectedPhoto,
                matching: .images,
                photoLibrary: .shared()
            ) {
                HStack {
                    Image(systemName: photoImage == nil ? "camera.fill" : "photo.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                    
                    Text(photoImage == nil ? "Add Photo" : "Change Photo")
                        .font(.headline)
                        .fontWeight(.medium)
                        .foregroundColor(.blue)
                }
                .frame(maxWidth: .infinity)
                .frame(height: AppConstants.largeButtonHeight)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(AppConstants.cornerRadius)
                .overlay(
                    RoundedRectangle(cornerRadius: AppConstants.cornerRadius)
                        .stroke(Color.blue.opacity(0.3), lineWidth: 1)
                )
            }
            .accessibilityLabel(photoImage == nil ? "Add photo" : "Change photo")
            .accessibilityHint("Select a photo to attach to your help request")
        }
        .onChange(of: selectedPhoto) { _ in
            Task {
                if let data = try? await selectedPhoto?.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    photoImage = image
                }
            }
        }
    }
    
    // MARK: - Submit Section
    
    private var submitSection: some View {
        VStack(spacing: 16) {
            // Submit button
            ActionButton(
                title: isSubmitting ? "Submitting..." : "Submit Request",
                icon: isSubmitting ? "hourglass" : "paperplane.fill",
                color: .blue
            ) {
                submitWorkOrder()
            }
            .disabled(!isValid || isSubmitting)
            .accessibilityLabel(isSubmitting ? "Submitting request" : "Submit help request")
            .accessibilityHint("Submit your help request for assistance")
            
            // Email notification info
            if !userEmail.isEmpty {
                HStack {
                    Image(systemName: "envelope.fill")
                        .foregroundColor(.green)
                    
                    Text("You'll receive email updates at \(userEmail)")
                        .font(.caption)
                        .foregroundColor(.secondaryText)
                }
            } else {
                HStack {
                    Image(systemName: "info.circle.fill")
                        .foregroundColor(.orange)
                    
                    Text("Add your email in Settings to receive updates")
                        .font(.caption)
                        .foregroundColor(.secondaryText)
                }
            }
        }
    }
    
    // MARK: - Computed Properties
    
    private var hasChanges: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        !details.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        photoImage != nil
    }
    
    private var isValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !details.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    // MARK: - Actions
    
    private func toggleTitleRecording() {
        if speechService.isRecording {
            speechService.stopRecording()
        } else {
            startRecording()
        }
    }
    
    private func toggleDetailsRecording() {
        if speechService.isRecording {
            speechService.stopRecording()
        } else {
            startRecording()
        }
    }
    
    private func startRecording() {
        guard speechService.isEnabled else {
            // Show permission alert
            return
        }
        
        guard speechService.isAuthorized else {
            Task {
                await speechService.requestPermissions()
            }
            return
        }
        
        speechService.startRecording()
    }
    
    private func submitWorkOrder() {
        guard isValid else { return }
        
        isSubmitting = true
        
        Task {
            do {
                // Create work order
                let workOrder = WorkOrder(
                    title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                    details: details.trimmingCharacters(in: .whitespacesAndNewlines)
                )
                
                // Add to store
                await workOrderStore.addWorkOrder(workOrder)
                
                // Add photo if present
                if let photoImage = photoImage {
                    await workOrderStore.attachPhoto(to: workOrder.id, image: photoImage)
                }
                
                // Send email if configured
                if !userEmail.isEmpty {
                    await sendEmailNotification(for: workOrder)
                }
                
                await MainActor.run {
                    isSubmitting = false
                    showingSuccessAlert = true
                }
                
            } catch {
                await MainActor.run {
                    isSubmitting = false
                    showingErrorAlert = true
                }
            }
        }
    }
    
    private func sendEmailNotification(for workOrder: WorkOrder) async {
        let emailSender = EmailSender()
        
        if let photoImage = photoImage {
            emailSender.sendWorkOrder(workOrder, to: userEmail, photo: photoImage)
        } else {
            emailSender.sendWorkOrder(workOrder, to: userEmail)
        }
    }
    
    private func openSettings() {
        if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(settingsUrl)
        }
    }
}

// MARK: - Preview

struct RequestHelpView_Previews: PreviewProvider {
    static var previews: some View {
        RequestHelpView()
            .environmentObject(WorkOrderStore.preview())
            .environmentObject(SpeechService.preview())
    }
}
