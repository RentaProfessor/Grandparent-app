import SwiftUI
import PhotosUI

/// AI-powered tech support view with voice input, OCR scanning, and read-aloud
struct TechHelperView: View {
    @EnvironmentObject var speechService: SpeechService
    @EnvironmentObject var ttsService: TTSService
    @Environment(\.dismiss) private var dismiss
    
    @StateObject private var techHelperService = TechHelperService()
    
    @State private var question = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var photoImage: UIImage?
    @State private var ocrText = ""
    @State private var showingCreateWorkOrder = false
    @State private var showingHandoffAlert = false
    @State private var handoffTitle = ""
    @State private var handoffDetails = ""
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    headerSection
                    
                    // Question input
                    questionSection
                    
                    // OCR section
                    ocrSection
                    
                    // Processing banner
                    if techHelperService.isProcessing {
                        LoadingBanner(message: "Analyzing your question...")
                    }
                    
                    // Answer section
                    if let answer = techHelperService.lastAnswer {
                        answerSection(answer)
                    }
                    
                    // Error banner
                    if let error = techHelperService.error {
                        ErrorBanner(error: error, onDismiss: {
                            techHelperService.clearError()
                        })
                    }
                    
                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle("Tech Helper")
            .navigationBarTitleDisplayMode(.large)
            .background(Color.primaryBackground)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                    .accessibilityLabel("Close tech helper")
                }
            }
        }
        .onReceive(speechService.$transcribedText) { transcribedText in
            if !transcribedText.isEmpty {
                question = speechService.appendToText(question)
                speechService.clearTranscribedText()
            }
        }
        .onChange(of: selectedPhoto) { _ in
            Task {
                if let data = try? await selectedPhoto?.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    photoImage = image
                    await performOCR(on: image)
                }
            }
        }
        .alert("Create Work Order?", isPresented: $showingCreateWorkOrder) {
            Button("Cancel", role: .cancel) { }
            Button("Create") {
                createWorkOrder()
            }
        } message: {
            Text("Would you like to create a work order for this issue? Someone will contact you to help.")
        }
        .alert("Work Order Created", isPresented: $showingHandoffAlert) {
            Button("OK") { }
        } message: {
            Text("A work order has been created. You can check its status in 'Past Requests'.")
        }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "questionmark.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.green)
                .accessibilityHidden(true)
            
            Text("Ask for Tech Help")
                .font(.title2)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            
            Text("Describe your problem and I'll provide step-by-step instructions to help you solve it.")
                .font(.body)
                .foregroundColor(.secondaryText)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 20)
    }
    
    // MARK: - Question Section
    
    private var questionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("What's the problem?")
                    .font(.headline)
                    .foregroundColor(.primaryText)
                
                Spacer()
                
                // Voice input button
                Button(action: toggleRecording) {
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
                .accessibilityLabel(speechService.isRecording ? "Stop recording" : "Start voice input")
            }
            
            TextEditor(text: $question)
                .frame(minHeight: 100)
                .padding(8)
                .background(Color(.systemGray6))
                .cornerRadius(AppConstants.cornerRadius)
                .overlay(
                    RoundedRectangle(cornerRadius: AppConstants.cornerRadius)
                        .stroke(Color(.systemGray4), lineWidth: 1)
                )
                .overlay(
                    Group {
                        if question.isEmpty {
                            Text("Describe your tech problem here...")
                                .foregroundColor(.secondaryText)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .allowsHitTesting(false)
                        }
                    },
                    alignment: .topLeading
                )
                .accessibilityLabel("Question text editor")
                .accessibilityHint("Enter your tech problem or use voice input")
            
            // Recording indicator
            if speechService.isRecording {
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                        .scaleEffect(speechService.isRecording ? 1.2 : 1.0)
                        .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: speechService.isRecording)
                    
                    Text("Recording question...")
                        .font(.caption)
                        .foregroundColor(.red)
                }
                .accessibilityLabel("Recording in progress")
            }
            
            // Ask button
            ActionButton(
                title: "Ask for Help",
                icon: "questionmark.circle.fill",
                color: .green
            ) {
                askForHelp()
            }
            .disabled(question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || techHelperService.isProcessing)
            .accessibilityHint("Get step-by-step help for your problem")
        }
    }
    
    // MARK: - OCR Section
    
    private var ocrSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Scan Text (Optional)")
                .font(.headline)
                .foregroundColor(.primaryText)
            
            Text("Take a photo of error messages, router labels, or other text to help me understand your problem better.")
                .font(.subheadline)
                .foregroundColor(.secondaryText)
                .multilineTextAlignment(.leading)
            
            if let photoImage = photoImage {
                // Display scanned image
                VStack(spacing: 12) {
                    Image(uiImage: photoImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxHeight: 150)
                        .cornerRadius(AppConstants.cornerRadius)
                        .accessibilityLabel("Scanned image")
                    
                    if !ocrText.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Scanned Text:")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.primaryText)
                            
                            Text(ocrText)
                                .font(.caption)
                                .foregroundColor(.secondaryText)
                                .padding()
                                .background(Color.tertiaryBackground)
                                .cornerRadius(AppConstants.cornerRadius)
                        }
                    }
                    
                    HStack {
                        Button("Remove") {
                            self.photoImage = nil
                            self.selectedPhoto = nil
                            self.ocrText = ""
                        }
                        .foregroundColor(.red)
                        .accessibilityLabel("Remove scanned image")
                        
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
                    
                    Text(photoImage == nil ? "Scan Text" : "Change Photo")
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
            .accessibilityLabel(photoImage == nil ? "Scan text" : "Change scanned image")
            .accessibilityHint("Take a photo to scan text for better help")
        }
    }
    
    // MARK: - Answer Section
    
    private func answerSection(_ answer: TechAnswer) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // Processing mode banner
            BannerView(mode: techHelperService.processingMode)
            
            // Mode indicator
            HStack {
                Image(systemName: answer.mode.icon)
                    .font(.title2)
                    .foregroundColor(.blue)
                
                Text(answer.mode.displayName)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primaryText)
                
                Spacer()
            }
            
            // Steps
            VStack(alignment: .leading, spacing: 12) {
                Text("Steps to solve:")
                    .font(.headline)
                    .foregroundColor(.primaryText)
                
                ForEach(Array(answer.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 12) {
                        Text("\(index + 1)")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .frame(width: 28, height: 28)
                            .background(Color.blue)
                            .clipShape(Circle())
                            .accessibilityHidden(true)
                        
                        Text(step)
                            .font(.body)
                            .foregroundColor(.primaryText)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Step \(index + 1): \(step)")
                }
            }
            
            // Caution
            if !answer.caution.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                        
                        Text("Important:")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.primaryText)
                    }
                    
                    Text(answer.caution)
                        .font(.subheadline)
                        .foregroundColor(.primaryText)
                        .multilineTextAlignment(.leading)
                }
                .padding()
                .background(Color.orange.opacity(0.1))
                .cornerRadius(AppConstants.cornerRadius)
                .overlay(
                    RoundedRectangle(cornerRadius: AppConstants.cornerRadius)
                        .stroke(Color.orange.opacity(0.3), lineWidth: 1)
                )
            }
            
            // Action buttons
            HStack(spacing: 12) {
                // Read aloud button
                ActionButton(
                    title: ttsService.isSpeaking ? "Stop Reading" : "Read Aloud",
                    icon: ttsService.isSpeaking ? "stop.fill" : "speaker.wave.2.fill",
                    color: .purple
                ) {
                    if ttsService.isSpeaking {
                        ttsService.stopSpeaking()
                    } else {
                        ttsService.speakTechResponse(steps: answer.steps, caution: answer.caution)
                    }
                }
                .accessibilityHint("Have the instructions read aloud")
                
                // Create work order button (if needed)
                if answer.needsHandoff {
                    ActionButton(
                        title: "Get Help",
                        icon: "person.2.fill",
                        color: .orange
                    ) {
                        if let payload = answer.handoffPayload {
                            handoffTitle = payload.title
                            handoffDetails = payload.details
                        }
                        showingCreateWorkOrder = true
                    }
                    .accessibilityHint("Create a work order for additional help")
                }
            }
        }
        .padding()
        .background(Color.secondaryBackground)
        .cornerRadius(AppConstants.cornerRadius)
    }
    
    // MARK: - Actions
    
    private func toggleRecording() {
        if speechService.isRecording {
            speechService.stopRecording()
        } else {
            startRecording()
        }
    }
    
    private func startRecording() {
        guard speechService.isEnabled else {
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
    
    private func askForHelp() {
        guard !question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        Task {
            await techHelperService.answer(
                for: question.trimmingCharacters(in: .whitespacesAndNewlines),
                ocrText: ocrText.isEmpty ? nil : ocrText
            )
        }
    }
    
    private func performOCR(on image: UIImage) async {
        let ocrService = OCRService()
        let result = await ocrService.extractTextWithPreprocessing(from: image)
        ocrText = result.text
    }
    
    private func createWorkOrder() {
        let workOrder = WorkOrder(
            title: handoffTitle.isEmpty ? "Tech Helper Request" : handoffTitle,
            details: handoffDetails.isEmpty ? question : handoffDetails
        )
        
        // In a real app, this would be passed to the work order store
        // For now, we'll just show the success alert
        showingHandoffAlert = true
    }
}

// MARK: - Preview

struct TechHelperView_Previews: PreviewProvider {
    static var previews: some View {
        TechHelperView()
            .environmentObject(SpeechService.preview())
            .environmentObject(TTSService.preview())
    }
}
