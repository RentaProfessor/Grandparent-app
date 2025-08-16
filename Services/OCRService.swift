import Foundation
import Vision
import UIKit
import OSLog

/// Service for optical character recognition using Vision framework
final class OCRService {
    private let logger = Logger(subsystem: "com.futureclarity.grandparentai", category: "OCRService")
    
    // MARK: - Public API
    
    /// Extract text from an image using Vision OCR
    func extractText(from image: UIImage) async -> OCRResult {
        guard let cgImage = image.cgImage else {
            logger.error("Failed to get CGImage from UIImage")
            return OCRResult(text: "", confidence: 0.0, error: .imageProcessingFailed)
        }
        
        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error = error {
                    self.logger.error("OCR request failed: \(error)")
                    continuation.resume(returning: OCRResult(text: "", confidence: 0.0, error: .recognitionFailed))
                    return
                }
                
                let result = self.processOCRResults(request.results)
                continuation.resume(returning: result)
            }
            
            // Configure request for better accuracy
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            
            // Support multiple languages if available
            if #available(iOS 16.0, *) {
                request.automaticallyDetectsLanguage = true
            }
            
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            
            do {
                try handler.perform([request])
            } catch {
                self.logger.error("Failed to perform OCR request: \(error)")
                continuation.resume(returning: OCRResult(text: "", confidence: 0.0, error: .requestFailed))
            }
        }
    }
    
    /// Extract text from image with preprocessing for better results
    func extractTextWithPreprocessing(from image: UIImage) async -> OCRResult {
        // Preprocess image for better OCR results
        let preprocessedImage = preprocessImage(image)
        return await extractText(from: preprocessedImage)
    }
    
    // MARK: - Private Methods
    
    private func processOCRResults(_ results: [Any]?) -> OCRResult {
        guard let observations = results as? [VNRecognizedTextObservation] else {
            logger.warning("No text observations found")
            return OCRResult(text: "", confidence: 0.0, error: nil)
        }
        
        var recognizedStrings: [String] = []
        var totalConfidence: Float = 0.0
        var observationCount = 0
        
        for observation in observations {
            guard let topCandidate = observation.topCandidates(1).first else { continue }
            
            recognizedStrings.append(topCandidate.string)
            totalConfidence += topCandidate.confidence
            observationCount += 1
            
            logger.debug("Recognized: '\(topCandidate.string)' (confidence: \(topCandidate.confidence))")
        }
        
        let combinedText = recognizedStrings.joined(separator: " ")
        let averageConfidence = observationCount > 0 ? totalConfidence / Float(observationCount) : 0.0
        
        logger.info("OCR completed: \(combinedText.count) characters, \(averageConfidence) average confidence")
        
        return OCRResult(text: combinedText, confidence: averageConfidence, error: nil)
    }
    
    private func preprocessImage(_ image: UIImage) -> UIImage {
        // Convert to grayscale and enhance contrast for better OCR
        guard let cgImage = image.cgImage else { return image }
        
        let colorSpace = CGColorSpaceCreateDeviceGray()
        let width = cgImage.width
        let height = cgImage.height
        
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else {
            return image
        }
        
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        guard let processedCGImage = context.makeImage() else { return image }
        
        return UIImage(cgImage: processedCGImage)
    }
    
    // MARK: - Result Types
    
    struct OCRResult {
        let text: String
        let confidence: Float
        let error: OCRError?
        
        var isSuccessful: Bool {
            error == nil && !text.isEmpty
        }
        
        var hasText: Bool {
            !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        
        var confidenceDescription: String {
            switch confidence {
            case 0.9...1.0:
                return "Very High"
            case 0.7..<0.9:
                return "High"
            case 0.5..<0.7:
                return "Medium"
            case 0.3..<0.5:
                return "Low"
            default:
                return "Very Low"
            }
        }
        
        var cleanedText: String {
            text.trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "\n\n+", with: "\n", options: .regularExpression)
                .replacingOccurrences(of: "  +", with: " ", options: .regularExpression)
        }
    }
    
    enum OCRError: LocalizedError {
        case imageProcessingFailed
        case recognitionFailed
        case requestFailed
        
        var errorDescription: String? {
            switch self {
            case .imageProcessingFailed:
                return "Failed to process the image"
            case .recognitionFailed:
                return "Text recognition failed"
            case .requestFailed:
                return "OCR request failed"
            }
        }
        
        var recoverySuggestion: String? {
            switch self {
            case .imageProcessingFailed:
                return "Try taking a clearer photo"
            case .recognitionFailed:
                return "Make sure the text is clearly visible and try again"
            case .requestFailed:
                return "Try again or restart the app"
            }
        }
    }
}

// MARK: - Convenience Extensions

extension OCRService {
    /// Extract text specifically formatted for router labels
    func extractRouterInfo(from image: UIImage) async -> RouterInfo {
        let result = await extractTextWithPreprocessing(from: image)
        
        let text = result.cleanedText.lowercased()
        
        // Look for common router label patterns
        let ssidPattern = #"(?:ssid|network|wifi)[:\s]*([^\s\n]+)"#
        let passwordPattern = #"(?:password|pass|key|pwd)[:\s]*([^\s\n]+)"#
        
        let ssid = extractUsingPattern(ssidPattern, from: text)
        let password = extractUsingPattern(passwordPattern, from: text)
        
        return RouterInfo(
            ssid: ssid,
            password: password,
            rawText: result.text,
            confidence: result.confidence
        )
    }
    
    /// Extract text specifically for error messages
    func extractErrorInfo(from image: UIImage) async -> ErrorInfo {
        let result = await extractTextWithPreprocessing(from: image)
        
        let text = result.cleanedText
        
        // Look for common error patterns
        let errorPatterns = [
            #"error[:\s]*(\d+)"#,
            #"code[:\s]*(\d+)"#,
            #"(failed|error|problem|issue)[:\s]*([^\n]+)"#
        ]
        
        var foundErrors: [String] = []
        
        for pattern in errorPatterns {
            if let match = extractUsingPattern(pattern, from: text.lowercased()) {
                foundErrors.append(match)
            }
        }
        
        return ErrorInfo(
            errors: foundErrors,
            fullText: result.text,
            confidence: result.confidence
        )
    }
    
    private func extractUsingPattern(_ pattern: String, from text: String) -> String? {
        do {
            let regex = try NSRegularExpression(pattern: pattern, options: .caseInsensitive)
            let range = NSRange(text.startIndex..., in: text)
            
            if let match = regex.firstMatch(in: text, options: [], range: range) {
                if match.numberOfRanges > 1 {
                    let matchRange = Range(match.range(at: 1), in: text)!
                    return String(text[matchRange])
                }
            }
        } catch {
            logger.error("Regex pattern failed: \(pattern)")
        }
        
        return nil
    }
    
    struct RouterInfo {
        let ssid: String?
        let password: String?
        let rawText: String
        let confidence: Float
        
        var hasWiFiInfo: Bool {
            ssid != nil || password != nil
        }
        
        var description: String {
            var parts: [String] = []
            if let ssid = ssid { parts.append("Network: \(ssid)") }
            if let password = password { parts.append("Password: \(password)") }
            return parts.joined(separator: "\n")
        }
    }
    
    struct ErrorInfo {
        let errors: [String]
        let fullText: String
        let confidence: Float
        
        var hasErrors: Bool {
            !errors.isEmpty
        }
        
        var description: String {
            if errors.isEmpty {
                return fullText
            } else {
                return errors.joined(separator: "\n")
            }
        }
    }
}

// MARK: - Preview Support

extension OCRService {
    static func preview() -> OCRService {
        return OCRService()
    }
    
    static func mockResult(text: String = "Sample OCR text", confidence: Float = 0.85) -> OCRResult {
        return OCRResult(text: text, confidence: confidence, error: nil)
    }
}
