import Foundation
import MessageUI
import UIKit
import OSLog

/// Service for composing and sending emails with fallback to mailto: URLs
@MainActor
final class EmailSender: NSObject, ObservableObject {
    @Published private(set) var isMailAvailable = false
    @Published private(set) var isPresenting = false
    @Published private(set) var error: EmailError?
    
    private let logger = Logger(subsystem: "com.futureclarity.grandparentai", category: "EmailSender")
    
    override init() {
        super.init()
        checkMailAvailability()
    }
    
    // MARK: - Availability
    
    private func checkMailAvailability() {
        isMailAvailable = MFMailComposeViewController.canSendMail()
        logger.info("Mail availability: \(self.isMailAvailable)")
    }
    
    // MARK: - Email Composition
    
    /// Send a work order via email
    func sendWorkOrder(_ workOrder: WorkOrder, to email: String, photo: UIImage? = nil) {
        let subject = "Help Request: \(workOrder.title)"
        let body = formatWorkOrderBody(workOrder)
        
        if isMailAvailable {
            presentMailComposer(to: email, subject: subject, body: body, attachments: photo.map { [EmailAttachment(image: $0, filename: "photo.jpg")] } ?? [])
        } else {
            openMailtoURL(to: email, subject: subject, body: body)
        }
    }
    
    /// Send tech helper response via email
    func sendTechHelperResponse(steps: [String], caution: String?, to email: String) {
        let subject = "Tech Helper Instructions"
        let body = formatTechHelperBody(steps: steps, caution: caution)
        
        if isMailAvailable {
            presentMailComposer(to: email, subject: subject, body: body)
        } else {
            openMailtoURL(to: email, subject: subject, body: body)
        }
    }
    
    /// Send a custom email
    func sendEmail(to email: String, subject: String, body: String, attachments: [EmailAttachment] = []) {
        if isMailAvailable {
            presentMailComposer(to: email, subject: subject, body: body, attachments: attachments)
        } else {
            openMailtoURL(to: email, subject: subject, body: body)
        }
    }
    
    // MARK: - Mail Composer
    
    private func presentMailComposer(to email: String, subject: String, body: String, attachments: [EmailAttachment] = []) {
        guard isMailAvailable else {
            error = .mailNotAvailable
            return
        }
        
        let composer = MFMailComposeViewController()
        composer.mailComposeDelegate = self
        composer.setToRecipients([email])
        composer.setSubject(subject)
        composer.setMessageBody(body, isHTML: false)
        
        // Add attachments
        for attachment in attachments {
            if let imageData = attachment.image.jpegData(compressionQuality: 0.8) {
                composer.addAttachmentData(imageData, mimeType: "image/jpeg", fileName: attachment.filename)
                logger.info("Added image attachment: \(attachment.filename)")
            }
        }
        
        // Present the composer
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first,
           let rootViewController = window.rootViewController {
            
            // Find the topmost view controller
            var topController = rootViewController
            while let presentedController = topController.presentedViewController {
                topController = presentedController
            }
            
            topController.present(composer, animated: true)
            isPresenting = true
            logger.info("Presenting mail composer")
        } else {
            error = .presentationFailed
            logger.error("Failed to find root view controller for mail composer")
        }
    }
    
    // MARK: - Mailto Fallback
    
    private func openMailtoURL(to email: String, subject: String, body: String) {
        guard let encodedEmail = email.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let encodedSubject = subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let encodedBody = body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            error = .encodingFailed
            logger.error("Failed to encode email components")
            return
        }
        
        let mailtoString = "mailto:\(encodedEmail)?subject=\(encodedSubject)&body=\(encodedBody)"
        
        guard let mailtoURL = URL(string: mailtoString) else {
            error = .urlCreationFailed
            logger.error("Failed to create mailto URL")
            return
        }
        
        if UIApplication.shared.canOpenURL(mailtoURL) {
            UIApplication.shared.open(mailtoURL) { success in
                DispatchQueue.main.async {
                    if success {
                        self.logger.info("Opened mailto URL successfully")
                    } else {
                        self.error = .mailtoFailed
                        self.logger.error("Failed to open mailto URL")
                    }
                }
            }
        } else {
            error = .noEmailApp
            logger.warning("No email app available to handle mailto URL")
        }
    }
    
    // MARK: - Body Formatting
    
    private func formatWorkOrderBody(_ workOrder: WorkOrder) -> String {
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
    
    private func formatTechHelperBody(steps: [String], caution: String?) -> String {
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
    
    // MARK: - Error Handling
    
    func clearError() {
        error = nil
    }
    
    // MARK: - Types
    
    struct EmailAttachment {
        let image: UIImage
        let filename: String
    }
    
    enum EmailError: LocalizedError {
        case mailNotAvailable
        case presentationFailed
        case encodingFailed
        case urlCreationFailed
        case mailtoFailed
        case noEmailApp
        case sendFailed
        case cancelled
        
        var errorDescription: String? {
            switch self {
            case .mailNotAvailable:
                return "Mail is not available on this device"
            case .presentationFailed:
                return "Failed to open email composer"
            case .encodingFailed:
                return "Failed to prepare email content"
            case .urlCreationFailed:
                return "Failed to create email link"
            case .mailtoFailed:
                return "Failed to open default email app"
            case .noEmailApp:
                return "No email app is configured on this device"
            case .sendFailed:
                return "Failed to send email"
            case .cancelled:
                return "Email sending was cancelled"
            }
        }
        
        var recoverySuggestion: String? {
            switch self {
            case .mailNotAvailable, .noEmailApp:
                return "Set up an email account in the Settings app, or install an email app from the App Store."
            case .presentationFailed, .sendFailed:
                return "Try again. If the problem persists, restart the app."
            case .encodingFailed, .urlCreationFailed, .mailtoFailed:
                return "The email content may contain special characters. Try simplifying the message."
            case .cancelled:
                return "You can try sending the email again."
            }
        }
    }
}

// MARK: - MFMailComposeViewControllerDelegate

extension EmailSender: MFMailComposeViewControllerDelegate {
    func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
        isPresenting = false
        
        switch result {
        case .cancelled:
            logger.info("Email composition cancelled")
            self.error = .cancelled
        case .saved:
            logger.info("Email saved to drafts")
        case .sent:
            logger.info("Email sent successfully")
        case .failed:
            logger.error("Email sending failed: \(error?.localizedDescription ?? "Unknown error")")
            self.error = .sendFailed
        @unknown default:
            logger.warning("Unknown email composition result")
        }
        
        controller.dismiss(animated: true)
    }
}

// MARK: - Preview Support

extension EmailSender {
    static func preview() -> EmailSender {
        let sender = EmailSender()
        sender.isMailAvailable = true
        return sender
    }
}
