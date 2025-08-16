import Foundation
import UIKit
import OSLog

/// Manages photo storage for work orders in the app's Documents directory
actor PhotoStore {
    private let logger = Logger(subsystem: "com.futureclarity.grandparentai", category: "PhotoStore")
    
    private let photosDirectory: URL
    
    init() {
        // Create photos directory in Documents
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        photosDirectory = documentsPath.appendingPathComponent("Photos")
        
        // Create directory if it doesn't exist
        try? FileManager.default.createDirectory(at: photosDirectory, withIntermediateDirectories: true)
        logger.info("PhotoStore initialized with directory: \(self.photosDirectory.path)")
    }
    
    // MARK: - Public API
    
    /// Save a photo for a work order and return the filename
    func savePhoto(_ image: UIImage, for workOrderId: UUID) -> String? {
        let filename = "\(workOrderId.uuidString).jpg"
        let fileURL = photosDirectory.appendingPathComponent(filename)
        
        // Compress image to JPEG
        guard let imageData = image.jpegData(compressionQuality: AppConstants.photoCompressionQuality) else {
            logger.error("Failed to convert image to JPEG data")
            return nil
        }
        
        // Check size limit
        if imageData.count > AppConstants.maxPhotoSizeBytes {
            logger.warning("Photo size (\(imageData.count) bytes) exceeds limit (\(AppConstants.maxPhotoSizeBytes) bytes)")
            
            // Try with lower compression
            guard let compressedData = image.jpegData(compressionQuality: 0.5) else {
                logger.error("Failed to compress image")
                return nil
            }
            
            if compressedData.count > AppConstants.maxPhotoSizeBytes {
                logger.error("Even compressed image is too large")
                return nil
            }
            
            // Save compressed version
            do {
                try compressedData.write(to: fileURL)
                logger.info("Saved compressed photo: \(filename)")
                return filename
            } catch {
                logger.error("Failed to save compressed photo: \(error)")
                return nil
            }
        }
        
        // Save original quality
        do {
            try imageData.write(to: fileURL)
            logger.info("Saved photo: \(filename) (\(imageData.count) bytes)")
            return filename
        } catch {
            logger.error("Failed to save photo: \(error)")
            return nil
        }
    }
    
    /// Load a photo by filename
    func loadPhoto(filename: String) -> UIImage? {
        let fileURL = photosDirectory.appendingPathComponent(filename)
        
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            logger.warning("Photo file not found: \(filename)")
            return nil
        }
        
        guard let image = UIImage(contentsOfFile: fileURL.path) else {
            logger.error("Failed to load photo: \(filename)")
            return nil
        }
        
        logger.debug("Loaded photo: \(filename)")
        return image
    }
    
    /// Delete a photo by filename
    func deletePhoto(filename: String) {
        let fileURL = photosDirectory.appendingPathComponent(filename)
        
        do {
            try FileManager.default.removeItem(at: fileURL)
            logger.info("Deleted photo: \(filename)")
        } catch CocoaError.fileNoSuchFile {
            logger.debug("Photo file already deleted: \(filename)")
        } catch {
            logger.error("Failed to delete photo: \(filename), error: \(error)")
        }
    }
    
    /// Check if a photo exists
    func photoExists(filename: String) -> Bool {
        let fileURL = photosDirectory.appendingPathComponent(filename)
        return FileManager.default.fileExists(atPath: fileURL.path)
    }
    
    /// Get the file size of a photo
    func photoSize(filename: String) -> Int64? {
        let fileURL = photosDirectory.appendingPathComponent(filename)
        
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: fileURL.path)
            return attributes[.size] as? Int64
        } catch {
            logger.error("Failed to get photo size: \(filename), error: \(error)")
            return nil
        }
    }
    
    /// Get all photo filenames
    func getAllPhotoFilenames() -> [String] {
        do {
            let contents = try FileManager.default.contentsOfDirectory(atPath: photosDirectory.path)
            let photoFiles = contents.filter { $0.hasSuffix(".jpg") || $0.hasSuffix(".jpeg") }
            logger.debug("Found \(photoFiles.count) photo files")
            return photoFiles
        } catch {
            logger.error("Failed to list photos directory: \(error)")
            return []
        }
    }
    
    /// Calculate total storage used by photos
    func getTotalStorageUsed() -> Int64 {
        let filenames = getAllPhotoFilenames()
        return filenames.compactMap { photoSize(filename: $0) }.reduce(0, +)
    }
    
    /// Clean up orphaned photos (photos without corresponding work orders)
    func cleanupOrphanedPhotos(validWorkOrderIds: Set<UUID>) {
        let allPhotos = getAllPhotoFilenames()
        var deletedCount = 0
        
        for filename in allPhotos {
            // Extract UUID from filename
            let nameWithoutExtension = (filename as NSString).deletingPathExtension
            guard let uuid = UUID(uuidString: nameWithoutExtension) else {
                // Invalid filename format, delete it
                deletePhoto(filename: filename)
                deletedCount += 1
                continue
            }
            
            // Check if work order still exists
            if !validWorkOrderIds.contains(uuid) {
                deletePhoto(filename: filename)
                deletedCount += 1
            }
        }
        
        if deletedCount > 0 {
            logger.info("Cleaned up \(deletedCount) orphaned photos")
        }
    }
    
    // MARK: - Storage Info
    
    /// Get storage information for the photos directory
    func getStorageInfo() -> StorageInfo {
        let totalUsed = getTotalStorageUsed()
        let photoCount = getAllPhotoFilenames().count
        
        return StorageInfo(
            totalPhotos: photoCount,
            totalSizeBytes: totalUsed,
            averageSizeBytes: photoCount > 0 ? totalUsed / Int64(photoCount) : 0
        )
    }
    
    struct StorageInfo {
        let totalPhotos: Int
        let totalSizeBytes: Int64
        let averageSizeBytes: Int64
        
        var totalSizeMB: Double {
            Double(totalSizeBytes) / (1024 * 1024)
        }
        
        var averageSizeMB: Double {
            Double(averageSizeBytes) / (1024 * 1024)
        }
        
        var formattedTotalSize: String {
            if totalSizeBytes < 1024 {
                return "\(totalSizeBytes) bytes"
            } else if totalSizeBytes < 1024 * 1024 {
                return String(format: "%.1f KB", Double(totalSizeBytes) / 1024)
            } else {
                return String(format: "%.1f MB", totalSizeMB)
            }
        }
    }
}

// MARK: - Image Processing Extensions

extension PhotoStore {
    /// Resize image if it's too large
    private func resizeImageIfNeeded(_ image: UIImage, maxDimension: CGFloat = 1920) -> UIImage {
        let size = image.size
        let maxCurrentDimension = max(size.width, size.height)
        
        if maxCurrentDimension <= maxDimension {
            return image
        }
        
        let ratio = maxDimension / maxCurrentDimension
        let newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
        
        UIGraphicsBeginImageContextWithOptions(newSize, false, 0.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let resizedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return resizedImage ?? image
    }
    
    /// Save photo with automatic resizing if needed
    func savePhotoWithResize(_ image: UIImage, for workOrderId: UUID) -> String? {
        let resizedImage = resizeImageIfNeeded(image)
        return savePhoto(resizedImage, for: workOrderId)
    }
}

// MARK: - Preview Support

extension PhotoStore {
    /// Create a store for previews with mock data
    static func preview() -> PhotoStore {
        return PhotoStore()
    }
}
