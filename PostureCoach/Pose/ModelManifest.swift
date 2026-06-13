import CryptoKit
import Foundation
import os

struct ModelManifest: Decodable, Equatable {
    let modelFileName: String
    let expectedBundleResourceName: String
    let expectedBundleResourceExtension: String
    let modelVersion: String
    let sha256: String?

    static let fallback = ModelManifest(
        modelFileName: "pose_landmarker_lite.task",
        expectedBundleResourceName: "pose_landmarker_lite",
        expectedBundleResourceExtension: "task",
        modelVersion: "unknown",
        sha256: nil
    )
}

struct ModelManifestStatus: Equatable {
    let manifest: ModelManifest
    let modelPath: String?
    let isPresent: Bool
    let hashStatus: String
}

enum ModelManifestLoader {
    private static let logger = Logger(subsystem: "PostureCoach", category: "ModelManifest")

    static func load(bundle: Bundle = .main) -> ModelManifest {
        guard
            let url = bundle.url(forResource: "ModelManifest", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let manifest = try? JSONDecoder().decode(ModelManifest.self, from: data)
        else {
            logger.warning("Model manifest is unavailable; using fallback metadata.")
            return .fallback
        }
        return manifest
    }

    static func status(bundle: Bundle = .main) -> ModelManifestStatus {
        let manifest = load(bundle: bundle)
        let modelPath = bundle.path(
            forResource: manifest.expectedBundleResourceName,
            ofType: manifest.expectedBundleResourceExtension
        )

        guard let modelPath else {
            return ModelManifestStatus(
                manifest: manifest,
                modelPath: nil,
                isPresent: false,
                hashStatus: "missing"
            )
        }

        let expectedHash = manifest.sha256?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !expectedHash.isEmpty else {
            logger.info("Model SHA256 is not set in ModelManifest.json.")
            return ModelManifestStatus(
                manifest: manifest,
                modelPath: modelPath,
                isPresent: true,
                hashStatus: "not configured"
            )
        }

        guard let actualHash = sha256Hex(filePath: modelPath) else {
            logger.warning("Model SHA256 could not be calculated.")
            return ModelManifestStatus(
                manifest: manifest,
                modelPath: modelPath,
                isPresent: true,
                hashStatus: "unavailable"
            )
        }

        let matches = actualHash.caseInsensitiveCompare(expectedHash) == .orderedSame
        if !matches {
            logger.warning("Model SHA256 does not match ModelManifest.json.")
        }

        return ModelManifestStatus(
            manifest: manifest,
            modelPath: modelPath,
            isPresent: true,
            hashStatus: matches ? "matched" : "mismatched"
        )
    }

    private static func sha256Hex(filePath: String) -> String? {
        guard let handle = FileHandle(forReadingAtPath: filePath) else { return nil }
        defer { try? handle.close() }

        var hasher = SHA256()
        while autoreleasepool(invoking: {
            let data = handle.readData(ofLength: 1024 * 1024)
            guard !data.isEmpty else { return false }
            hasher.update(data: data)
            return true
        }) {}

        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
