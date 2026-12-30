import Foundation
import Photos
import UIKit
import Vision

enum ScreenshotOCRError: LocalizedError {
    case fullAccessRequired
    case photoAccessDenied
    case noScreenshot
    case imageUnavailable
    case noTextFound

    var errorDescription: String? {
        switch self {
        case .fullAccessRequired:
            return "Turn on Allow Full Access for Cupidz in iPhone Settings → General → Keyboard → Keyboards to use screenshots."
        case .photoAccessDenied:
            return "Cupidz needs Photos access to read your latest screenshot. Allow it in iPhone Settings → Privacy & Security → Photos."
        case .noScreenshot:
            return "No screenshot found yet. Take a screenshot of the profile or chat, then try again."
        case .imageUnavailable:
            return "That screenshot could not be loaded. Try taking it again."
        case .noTextFound:
            return "No readable text was found in the latest screenshot."
        }
    }
}

/// Reads text from the most recent screenshot entirely on-device.
/// The image never leaves the phone; only extracted text the user confirms
/// is sent to the backend, and only on an explicit "Get ideas" tap.
enum ScreenshotOCRService {
    static func latestScreenshotText(hasFullAccess: Bool) async throws -> String {
        guard hasFullAccess else { throw ScreenshotOCRError.fullAccessRequired }
        try await ensurePhotoAccess()
        guard let asset = latestScreenshotAsset() else {
            throw ScreenshotOCRError.noScreenshot
        }
        let image = try await loadImage(for: asset)
        let text = try await recognizeText(in: image)
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ScreenshotOCRError.noTextFound }
        return String(trimmed.prefix(4000))
    }

    private static func ensurePhotoAccess() async throws {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        switch status {
        case .authorized, .limited:
            return
        case .notDetermined:
            let granted = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            guard granted == .authorized || granted == .limited else {
                throw ScreenshotOCRError.photoAccessDenied
            }
        default:
            throw ScreenshotOCRError.photoAccessDenied
        }
    }

    private static func latestScreenshotAsset() -> PHAsset? {
        let options = PHFetchOptions()
        options.predicate = NSPredicate(
            format: "mediaType == %d",
            PHAssetMediaType.image.rawValue
        )
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        // Look through recent images for the newest screenshot; a plain
        // fetchLimit of 1 could return a newer non-screenshot photo.
        options.fetchLimit = 200
        var latest: PHAsset?
        PHAsset.fetchAssets(with: options).enumerateObjects { asset, _, stop in
            if asset.mediaSubtypes.contains(.photoScreenshot) {
                latest = asset
                stop.pointee = true
            }
        }
        return latest
    }

    private static func loadImage(for asset: PHAsset) async throws -> UIImage {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .exact
        options.isNetworkAccessAllowed = false
        options.isSynchronous = false

        return try await withCheckedThrowingContinuation { continuation in
            var resumed = false
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: CGSize(width: 1600, height: 1600),
                contentMode: .aspectFit,
                options: options
            ) { image, info in
                guard !resumed else { return }
                // Ignore degraded preview callbacks; wait for the final image.
                if let isDegraded = info?[PHImageResultIsDegradedKey] as? Bool, isDegraded {
                    return
                }
                resumed = true
                if let image {
                    continuation.resume(returning: image)
                } else {
                    continuation.resume(throwing: ScreenshotOCRError.imageUnavailable)
                }
            }
        }
    }

    private static func recognizeText(in image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage else {
            throw ScreenshotOCRError.imageUnavailable
        }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)
        return try await withCheckedThrowingContinuation { continuation in
            let resumeOnce = ResumeOnce(continuation)
            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    resumeOnce.resume(throwing: error)
                    return
                }
                let observations = (request.results as? [VNRecognizedTextObservation]) ?? []
                let lines = observations.compactMap { $0.topCandidates(1).first?.string }
                resumeOnce.resume(returning: lines.joined(separator: "\n"))
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["en-US"]

            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])
                } catch {
                    resumeOnce.resume(throwing: error)
                }
            }
        }
    }
}

private extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}


/// Thread-safe one-shot wrapper so a Vision completion handler and a thrown
/// perform() error can never resume the same continuation twice.
private final class ResumeOnce {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<String, Error>?

    init(_ continuation: CheckedContinuation<String, Error>) {
        self.continuation = continuation
    }

    func resume(returning value: String) {
        lock.lock()
        let pending = continuation
        continuation = nil
        lock.unlock()
        pending?.resume(returning: value)
    }

    func resume(throwing error: Error) {
        lock.lock()
        let pending = continuation
        continuation = nil
        lock.unlock()
        pending?.resume(throwing: error)
    }
}
