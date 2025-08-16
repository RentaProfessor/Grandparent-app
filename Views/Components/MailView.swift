import SwiftUI
import MessageUI

/// Mail composer wrapper for sending emails
struct MailView: UIViewControllerRepresentable {
    let toRecipients: [String]
    let subject: String
    let body: String
    let attachments: [EmailAttachment]
    let onResult: (Result<Void, Error>) -> Void
    
    init(
        toRecipients: [String],
        subject: String,
        body: String,
        attachments: [EmailAttachment] = [],
        onResult: @escaping (Result<Void, Error>) -> Void
    ) {
        self.toRecipients = toRecipients
        self.subject = subject
        self.body = body
        self.attachments = attachments
        self.onResult = onResult
    }
    
    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let composer = MFMailComposeViewController()
        composer.mailComposeDelegate = context.coordinator
        
        // Set recipients
        composer.setToRecipients(toRecipients)
        composer.setSubject(subject)
        composer.setMessageBody(body, isHTML: false)
        
        // Add attachments
        for attachment in attachments {
            if let imageData = attachment.image.jpegData(compressionQuality: 0.8) {
                composer.addAttachmentData(imageData, mimeType: "image/jpeg", fileName: attachment.filename)
            }
        }
        
        return composer
    }
    
    func updateUIViewController(_ uiViewController: MFMailComposeViewController, context: Context) {
        // No updates needed
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(onResult: onResult)
    }
    
    class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let onResult: (Result<Void, Error>) -> Void
        
        init(onResult: @escaping (Result<Void, Error>) -> Void) {
            self.onResult = onResult
        }
        
        func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
            switch result {
            case .cancelled:
                onResult(.failure(MailError.cancelled))
            case .saved:
                onResult(.success(()))
            case .sent:
                onResult(.success(()))
            case .failed:
                onResult(.failure(error ?? MailError.sendFailed))
            @unknown default:
                onResult(.failure(MailError.unknown))
            }
            
            controller.dismiss(animated: true)
        }
    }
    
    enum MailError: LocalizedError {
        case cancelled
        case sendFailed
        case unknown
        
        var errorDescription: String? {
            switch self {
            case .cancelled:
                return "Email composition was cancelled"
            case .sendFailed:
                return "Failed to send email"
            case .unknown:
                return "An unknown error occurred"
            }
        }
    }
}

// MARK: - Email Attachment

struct EmailAttachment {
    let image: UIImage
    let filename: String
    
    init(image: UIImage, filename: String) {
        self.image = image
        self.filename = filename
    }
}

// MARK: - Mail Button

struct MailButton: View {
    let toRecipients: [String]
    let subject: String
    let body: String
    let attachments: [EmailAttachment]
    let title: String
    let icon: String
    let color: Color
    let onResult: (Result<Void, Error>) -> Void
    
    @State private var showingMailComposer = false
    @State private var showingMailNotAvailable = false
    
    init(
        toRecipients: [String],
        subject: String,
        body: String,
        attachments: [EmailAttachment] = [],
        title: String = "Send Email",
        icon: String = "envelope.fill",
        color: Color = .blue,
        onResult: @escaping (Result<Void, Error>) -> Void
    ) {
        self.toRecipients = toRecipients
        self.subject = subject
        self.body = body
        self.attachments = attachments
        self.title = title
        self.icon = icon
        self.color = color
        self.onResult = onResult
    }
    
    var body: some View {
        Button(action: sendEmail) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3)
                    .fontWeight(.semibold)
                
                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: AppConstants.largeButtonHeight)
            .background(color)
            .cornerRadius(AppConstants.cornerRadius)
        }
        .accessibilityLabel(title)
        .accessibilityHint("Send email to \(toRecipients.joined(separator: ", "))")
        .sheet(isPresented: $showingMailComposer) {
            MailView(
                toRecipients: toRecipients,
                subject: subject,
                body: body,
                attachments: attachments,
                onResult: onResult
            )
        }
        .alert("Email Not Available", isPresented: $showingMailNotAvailable) {
            Button("OK") { }
        } message: {
            Text("No email account is configured on this device. Please set up an email account in Settings.")
        }
    }
    
    private func sendEmail() {
        if MFMailComposeViewController.canSendMail() {
            showingMailComposer = true
        } else {
            showingMailNotAvailable = true
        }
    }
}

// MARK: - Work Order Email Button

struct WorkOrderEmailButton: View {
    let workOrder: WorkOrder
    let userEmail: String
    let onResult: (Result<Void, Error>) -> Void
    
    @State private var showingMailComposer = false
    @State private var showingMailNotAvailable = false
    
    var body: some View {
        MailButton(
            toRecipients: [userEmail],
            subject: "Help Request: \(workOrder.title)",
            body: formatWorkOrderEmail(),
            title: "Email Work Order",
            icon: "envelope.fill",
            color: .blue,
            onResult: onResult
        )
    }
    
    private func formatWorkOrderEmail() -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .short
        
        var body = """
        Help Request Details
        
        Title: \(workOrder.title)
        
        Description:
        \(workOrder.details)
        
        Status: \(workOrder.status.displayName)
        Created: \(dateFormatter.string(from: workOrder.createdAt))
        """
        
        if !workOrder.notes.isEmpty {
            body += "\n\nNotes:"
            for note in workOrder.notes.sorted(by: { $0.addedAt < $1.addedAt }) {
                body += "\n- \(note.text) (\(dateFormatter.string(from: note.addedAt)))"
            }
        }
        
        if workOrder.hasPhoto {
            body += "\n\nNote: Photo attached"
        }
        
        body += "\n\nSent from GrandparentAI"
        
        return body
    }
}

// MARK: - Tech Helper Email Button

struct TechHelperEmailButton: View {
    let steps: [String]
    let caution: String?
    let userEmail: String
    let onResult: (Result<Void, Error>) -> Void
    
    var body: some View {
        MailButton(
            toRecipients: [userEmail],
            subject: "Tech Helper Instructions",
            body: formatTechHelperEmail(),
            title: "Email Instructions",
            icon: "envelope.fill",
            color: .green,
            onResult: onResult
        )
    }
    
    private func formatTechHelperEmail() -> String {
        var body = "Tech Helper Instructions\n\n"
        
        for (index, step) in steps.enumerated() {
            body += "\(index + 1). \(step)\n\n"
        }
        
        if let caution = caution, !caution.isEmpty {
            body += "⚠️ Important: \(caution)\n\n"
        }
        
        body += "These instructions were generated by GrandparentAI to help solve your technical issue.\n\n"
        body += "Sent from GrandparentAI"
        
        return body
    }
}

// MARK: - Preview

struct MailView_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
            MailButton(
                toRecipients: ["test@example.com"],
                subject: "Test Email",
                body: "This is a test email body.",
                title: "Send Test Email",
                onResult: { result in
                    switch result {
                    case .success:
                        print("Email sent successfully")
                    case .failure(let error):
                        print("Email failed: \(error)")
                    }
                }
            )
            
            WorkOrderEmailButton(
                workOrder: WorkOrder(title: "Test Work Order", details: "This is a test work order"),
                userEmail: "test@example.com",
                onResult: { result in
                    switch result {
                    case .success:
                        print("Work order email sent")
                    case .failure(let error):
                        print("Work order email failed: \(error)")
                    }
                }
            )
            
            TechHelperEmailButton(
                steps: [
                    "Step 1: Turn off the device",
                    "Step 2: Wait 10 seconds",
                    "Step 3: Turn on the device"
                ],
                caution: "Make sure to save your work before turning off the device",
                userEmail: "test@example.com",
                onResult: { result in
                    switch result {
                    case .success:
                        print("Tech helper email sent")
                    case .failure(let error):
                        print("Tech helper email failed: \(error)")
                    }
                }
            )
        }
        .padding()
        .background(Color.primaryBackground)
    }
}
