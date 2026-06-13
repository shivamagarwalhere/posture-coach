import Foundation

enum AppDataSchemaVersion {
    static let current = 1
    static let rulesVersion = RulesVersion.current
    static let modelVersion = ModelManifestLoader.load().modelVersion
}
