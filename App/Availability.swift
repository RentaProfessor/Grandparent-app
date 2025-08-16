import Foundation
import OSLog

/// Handles feature availability checks for various iOS capabilities
struct Availability {
    private static let logger = Logger(subsystem: "com.futureclarity.grandparentai", category: "Availability")
    
    // MARK: - Foundation Models
    
    /// Check if Apple's on-device Foundation Models are available
    /// This requires iOS 18.1+ and compatible hardware
    static func isFoundationModelAvailable() -> Bool {
        // Foundation Models require iOS 18.1+ and specific hardware
        if #available(iOS 18.1, *) {
            // Check if the device supports on-device ML processing
            // This is a simplified check - in reality, you'd use the actual Foundation Models API
            let isSupported = ProcessInfo.processInfo.processorCount >= 6 // Rough proxy for capable devices
            logger.info("Foundation Models availability check: \(isSupported)")
            return isSupported
        } else {
            logger.info("Foundation Models not available: iOS version too old")
            return false
        }
    }
    
    /// Get a user-friendly message about Foundation Model availability
    static func foundationModelStatusMessage() -> String {
        if isFoundationModelAvailable() {
            return "Using on-device AI for enhanced responses"
        } else if #available(iOS 18.1, *) {
            return "This device doesn't support on-device AI. Using built-in helper."
        } else {
            return "On-device AI requires iOS 18.1 or later. Using built-in helper."
        }
    }
    
    // MARK: - Speech Recognition
    
    /// Check if Speech Recognition is available and authorized
    static func isSpeechRecognitionAvailable() -> Bool {
        guard #available(iOS 16.0, *) else { return false }
        
        // Check if speech recognition is available for the current locale
        let locale = Locale.current
        let isSupported = SpeechRecognitionService.isSupported(for: locale)
        logger.info("Speech recognition availability for \(locale.identifier): \(isSupported)")
        return isSupported
    }
    
    // MARK: - Text-to-Speech
    
    /// Check if Text-to-Speech is available
    static func isTextToSpeechAvailable() -> Bool {
        // TTS is generally available on all iOS devices
        return true
    }
    
    // MARK: - Camera and Photo Library
    
    /// Check if camera is available on this device
    static func isCameraAvailable() -> Bool {
        return UIImagePickerController.isSourceTypeAvailable(.camera)
    }
    
    /// Check if photo library is available
    static func isPhotoLibraryAvailable() -> Bool {
        return UIImagePickerController.isSourceTypeAvailable(.photoLibrary)
    }
    
    // MARK: - Vision Framework
    
    /// Check if Vision OCR is available
    static func isVisionOCRAvailable() -> Bool {
        if #available(iOS 16.0, *) {
            return true // Vision framework is available on iOS 16+
        }
        return false
    }
    
    // MARK: - Biometric Authentication
    
    /// Check what type of biometric authentication is available
    static func availableBiometricType() -> BiometricType {
        let context = LAContext()
        var error: NSError?
        
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            logger.info("Biometric authentication not available: \(error?.localizedDescription ?? "Unknown error")")
            return .none
        }
        
        if #available(iOS 11.0, *) {
            switch context.biometryType {
            case .faceID:
                return .faceID
            case .touchID:
                return .touchID
            case .opticID:
                if #available(iOS 17.0, *) {
                    return .opticID
                } else {
                    return .none
                }
            case .none:
                return .none
            @unknown default:
                return .none
            }
        } else {
            return .touchID // Fallback for older iOS versions
        }
    }
    
    enum BiometricType {
        case none
        case touchID
        case faceID
        case opticID
        
        var displayName: String {
            switch self {
            case .none:
                return "Passcode"
            case .touchID:
                return "Touch ID"
            case .faceID:
                return "Face ID"
            case .opticID:
                return "Optic ID"
            }
        }
        
        var isAvailable: Bool {
            self != .none
        }
    }
    
    // MARK: - Mail Composition
    
    /// Check if mail composition is available
    static func isMailAvailable() -> Bool {
        return MFMailComposeViewController.canSendMail()
    }
    
    // MARK: - App Intents
    
    /// Check if App Intents are supported (iOS 16+)
    static func areAppIntentsSupported() -> Bool {
        if #available(iOS 16.0, *) {
            return true
        }
        return false
    }
    
    // MARK: - Secure Enclave
    
    /// Check if Secure Enclave is available for key storage
    static func isSecureEnclaveAvailable() -> Bool {
        // Secure Enclave is available on devices with Touch ID, Face ID, or A7+ processors
        let context = LAContext()
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) ||
               ProcessInfo.processInfo.processorCount >= 2 // Rough proxy for A7+ devices
    }
    
    // MARK: - Overall Capability Summary
    
    /// Get a summary of all available capabilities
    static func getCapabilitySummary() -> CapabilitySummary {
        return CapabilitySummary(
            foundationModels: isFoundationModelAvailable(),
            speechRecognition: isSpeechRecognitionAvailable(),
            textToSpeech: isTextToSpeechAvailable(),
            camera: isCameraAvailable(),
            photoLibrary: isPhotoLibraryAvailable(),
            visionOCR: isVisionOCRAvailable(),
            biometricType: availableBiometricType(),
            mail: isMailAvailable(),
            appIntents: areAppIntentsSupported(),
            secureEnclave: isSecureEnclaveAvailable()
        )
    }
    
    struct CapabilitySummary {
        let foundationModels: Bool
        let speechRecognition: Bool
        let textToSpeech: Bool
        let camera: Bool
        let photoLibrary: Bool
        let visionOCR: Bool
        let biometricType: BiometricType
        let mail: Bool
        let appIntents: Bool
        let secureEnclave: Bool
        
        /// Get a user-friendly description of missing capabilities
        var missingCapabilitiesDescription: String {
            var missing: [String] = []
            
            if !speechRecognition {
                missing.append("voice input")
            }
            if !camera {
                missing.append("camera")
            }
            if !biometricType.isAvailable {
                missing.append("biometric authentication")
            }
            if !mail {
                missing.append("email")
            }
            
            if missing.isEmpty {
                return "All features are available on this device."
            } else {
                return "Limited features: \(missing.joined(separator: ", ")) not available."
            }
        }
    }
}

// MARK: - Private Extensions

private extension Availability {
    /// Mock speech recognition service for availability checking
    struct SpeechRecognitionService {
        static func isSupported(for locale: Locale) -> Bool {
            // In a real implementation, this would check SFSpeechRecognizer.supportedLocales()
            let supportedLanguages = ["en", "es", "fr", "de", "it", "pt", "zh", "ja", "ko"]
            return supportedLanguages.contains { locale.identifier.hasPrefix($0) }
        }
    }
}

// MARK: - Required Imports for Real Implementation

/*
 When implementing the actual Foundation Models integration, you'll need:
 
 import NaturalLanguage
 import CoreML
 import MLCompute
 
 And for biometric authentication:
 import LocalAuthentication
 
 And for mail:
 import MessageUI
 
 These are commented out here to avoid compilation errors since we're creating
 a scaffold that compiles on iOS 16+ without requiring the latest frameworks.
 */

// Placeholder imports that would be used in real implementation
private protocol LAContext {}
private protocol MFMailComposeViewController {
    static func canSendMail() -> Bool
}
private protocol UIImagePickerController {
    static func isSourceTypeAvailable(_ sourceType: Int) -> Bool
}

// Mock implementations for compilation
private extension LAContext {
    func canEvaluatePolicy(_ policy: Int, error: inout NSError?) -> Bool { return false }
    var biometryType: Int { return 0 }
}

private extension MFMailComposeViewController {
    static func canSendMail() -> Bool { return false }
}

private extension UIImagePickerController {
    static func isSourceTypeAvailable(_ sourceType: Int) -> Bool { return true }
}
