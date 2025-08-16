import SwiftUI

/// Speech control component for voice input with microphone button
struct SpeechControls: View {
    @EnvironmentObject var speechService: SpeechService
    
    let placeholder: String
    let onTextReceived: (String) -> Void
    
    @State private var showingPermissionAlert = false
    @State private var showingErrorAlert = false
    
    var body: some View {
        HStack(spacing: 12) {
            // Microphone button
            Button(action: toggleRecording) {
                HStack(spacing: 8) {
                    Image(systemName: speechService.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                        .font(.title2)
                        .foregroundColor(speechService.isRecording ? .red : .blue)
                    
                    Text(speechService.isRecording ? "Stop" : "Voice Input")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(speechService.isRecording ? .red : .blue)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: AppConstants.cornerRadius)
                        .fill(speechService.isRecording ? Color.red.opacity(0.1) : Color.blue.opacity(0.1))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppConstants.cornerRadius)
                        .stroke(speechService.isRecording ? Color.red.opacity(0.3) : Color.blue.opacity(0.3), lineWidth: 1)
                )
            }
            .disabled(!speechService.isEnabled)
            .accessibilityLabel(speechService.isRecording ? "Stop recording" : "Start voice input")
            .accessibilityHint("Tap to \(speechService.isRecording ? "stop" : "start") voice recording")
            
            // Status indicator
            if speechService.isRecording {
                HStack(spacing: 4) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                        .scaleEffect(speechService.isRecording ? 1.2 : 1.0)
                        .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: speechService.isRecording)
                    
                    Text("Recording...")
                        .font(.caption)
                        .foregroundColor(.red)
                }
                .accessibilityLabel("Recording in progress")
            }
            
            Spacer()
        }
        .onReceive(speechService.$transcribedText) { text in
            if !text.isEmpty {
                onTextReceived(text)
                speechService.clearTranscribedText()
            }
        }
        .onReceive(speechService.$error) { error in
            if error != nil {
                showingErrorAlert = true
            }
        }
        .alert("Microphone Permission Required", isPresented: $showingPermissionAlert) {
            Button("Settings") {
                openSettings()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Voice input requires microphone access. Please enable it in Settings.")
        }
        .alert("Voice Input Error", isPresented: $showingErrorAlert) {
            Button("OK") {
                speechService.clearError()
            }
        } message: {
            if let error = speechService.error {
                Text(error.localizedDescription)
            }
        }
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
            showingPermissionAlert = true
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
    
    private func openSettings() {
        if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(settingsUrl)
        }
    }
}

// MARK: - Speech Input Field

struct SpeechInputField: View {
    @Binding var text: String
    @EnvironmentObject var speechService: SpeechService
    
    let placeholder: String
    let title: String
    
    @State private var showingPermissionAlert = false
    @State private var showingErrorAlert = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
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
                .accessibilityHint("Tap to \(speechService.isRecording ? "stop" : "start") voice recording for \(title)")
            }
            
            // Text field
            TextField(placeholder, text: $text, axis: .vertical)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .lineLimit(3...6)
                .accessibilityLabel("\(title) text field")
                .accessibilityHint("Enter \(title.lowercased()) or use voice input")
            
            // Recording indicator
            if speechService.isRecording {
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                        .scaleEffect(speechService.isRecording ? 1.2 : 1.0)
                        .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: speechService.isRecording)
                    
                    Text("Recording \(title.lowercased())...")
                        .font(.caption)
                        .foregroundColor(.red)
                }
                .accessibilityLabel("Recording in progress")
            }
        }
        .onReceive(speechService.$transcribedText) { transcribedText in
            if !transcribedText.isEmpty {
                text = speechService.appendToText(text)
                speechService.clearTranscribedText()
            }
        }
        .onReceive(speechService.$error) { error in
            if error != nil {
                showingErrorAlert = true
            }
        }
        .alert("Microphone Permission Required", isPresented: $showingPermissionAlert) {
            Button("Settings") {
                openSettings()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Voice input requires microphone access. Please enable it in Settings.")
        }
        .alert("Voice Input Error", isPresented: $showingErrorAlert) {
            Button("OK") {
                speechService.clearError()
            }
        } message: {
            if let error = speechService.error {
                Text(error.localizedDescription)
            }
        }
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
            showingPermissionAlert = true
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
    
    private func openSettings() {
        if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(settingsUrl)
        }
    }
}

// MARK: - Speech Text Editor

struct SpeechTextEditor: View {
    @Binding var text: String
    @EnvironmentObject var speechService: SpeechService
    
    let placeholder: String
    let title: String
    
    @State private var showingPermissionAlert = false
    @State private var showingErrorAlert = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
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
                .accessibilityHint("Tap to \(speechService.isRecording ? "stop" : "start") voice recording for \(title)")
            }
            
            // Text editor
            TextEditor(text: $text)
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
                        if text.isEmpty {
                            Text(placeholder)
                                .foregroundColor(.secondaryText)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .allowsHitTesting(false)
                        }
                    },
                    alignment: .topLeading
                )
                .accessibilityLabel("\(title) text editor")
                .accessibilityHint("Enter \(title.lowercased()) or use voice input")
            
            // Recording indicator
            if speechService.isRecording {
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                        .scaleEffect(speechService.isRecording ? 1.2 : 1.0)
                        .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: speechService.isRecording)
                    
                    Text("Recording \(title.lowercased())...")
                        .font(.caption)
                        .foregroundColor(.red)
                }
                .accessibilityLabel("Recording in progress")
            }
        }
        .onReceive(speechService.$transcribedText) { transcribedText in
            if !transcribedText.isEmpty {
                text = speechService.appendToText(text)
                speechService.clearTranscribedText()
            }
        }
        .onReceive(speechService.$error) { error in
            if error != nil {
                showingErrorAlert = true
            }
        }
        .alert("Microphone Permission Required", isPresented: $showingPermissionAlert) {
            Button("Settings") {
                openSettings()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Voice input requires microphone access. Please enable it in Settings.")
        }
        .alert("Voice Input Error", isPresented: $showingErrorAlert) {
            Button("OK") {
                speechService.clearError()
            }
        } message: {
            if let error = speechService.error {
                Text(error.localizedDescription)
            }
        }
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
            showingPermissionAlert = true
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
    
    private func openSettings() {
        if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(settingsUrl)
        }
    }
}

// MARK: - Preview

struct SpeechControls_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
            SpeechControls(placeholder: "Ask for help...") { text in
                print("Received: \(text)")
            }
            .environmentObject(SpeechService.preview())
            
            SpeechInputField(
                text: .constant(""),
                placeholder: "Enter title",
                title: "Title"
            )
            .environmentObject(SpeechService.preview())
            
            SpeechTextEditor(
                text: .constant(""),
                placeholder: "Enter details...",
                title: "Details"
            )
            .environmentObject(SpeechService.preview())
        }
        .padding()
        .background(Color.primaryBackground)
    }
}
