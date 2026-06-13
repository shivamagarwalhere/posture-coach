import Foundation

enum ExerciseID {
    static let squat = "squat"
    static let pushUp = "push-up"
    static let plank = "plank"
    static let lunge = "lunge"
    static let hipHinge = "hip-hinge"
    static let overheadPress = "overhead-press"
    static let bicepsCurl = "biceps-curl"
}

enum ExerciseCategory: String, CaseIterable, Codable {
    case lowerBody
    case upperBody
    case core
    case hinge
    case fullBody

    var displayName: String {
        switch self {
        case .lowerBody: return "Lower Body"
        case .upperBody: return "Upper Body"
        case .core: return "Core"
        case .hinge: return "Hinge"
        case .fullBody: return "Full Body"
        }
    }
}

enum CameraViewMode: String, CaseIterable, Codable {
    case side
    case front
    case either
    case unsupported

    var displayName: String {
        switch self {
        case .side: return "Side"
        case .front: return "Front"
        case .either: return "Either"
        case .unsupported: return "Unsupported"
        }
    }
}

enum ExerciseEquipment: String, CaseIterable, Codable {
    case bodyweight
    case dumbbell
    case barbell
    case bench
    case mat
    case optionalExternalLoad

    var displayName: String {
        switch self {
        case .bodyweight: return "Bodyweight"
        case .dumbbell: return "Dumbbell"
        case .barbell: return "Barbell"
        case .bench: return "Bench"
        case .mat: return "Mat"
        case .optionalExternalLoad: return "Optional load"
        }
    }
}

enum CalibrationType: String, CaseIterable, Codable {
    case standingBaseline
    case sideViewLowerBody
    case frontViewLowerBody
    case sideViewUpperBody
    case frontViewUpperBody
    case plankBaseline
    case pushupBaseline
    case hingeBaseline
}

enum ExerciseValidationLevel: String, CaseIterable, Codable {
    case scaffold
    case syntheticTested
    case deviceSmokeTested
    case betaValidated
    case productionReady

    var displayName: String {
        switch self {
        case .scaffold: return "Needs device validation"
        case .syntheticTested: return "Synthetic tested"
        case .deviceSmokeTested: return "Device smoke tested"
        case .betaValidated: return "Beta validated"
        case .productionReady: return "Production ready"
        }
    }
}

struct ExerciseDefinition: Identifiable, Equatable {
    let id: String
    let displayName: String
    let category: ExerciseCategory
    let supportedViews: [CameraViewMode]
    let requiredEquipment: [ExerciseEquipment]
    let difficulty: String
    let isBeta: Bool
    let validationLevel: ExerciseValidationLevel
    let validationNotes: String
    let shortDescription: String
    let setupInstructions: [String]
    let safetyDisclaimer: String
    let supportedAnalyzerIds: [String]
    let supportedCalibrationTypes: [CalibrationType]
    let primaryLandmarks: [BodyLandmark]
    let limitations: [String]

    func supports(_ viewMode: CameraViewMode) -> Bool {
        supportedViews.contains(viewMode) || supportedViews.contains(.either)
    }
}
