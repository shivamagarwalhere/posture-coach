import Foundation

enum ExerciseRegistry {
    static let all: [ExerciseDefinition] = [
        ExerciseDefinition(
            id: ExerciseID.squat,
            displayName: "Squat",
            category: .lowerBody,
            supportedViews: [.side, .front],
            requiredEquipment: [.bodyweight],
            difficulty: "Beginner",
            isBeta: false,
            validationLevel: .syntheticTested,
            validationNotes: "Primary side-view squat logic has synthetic fixture coverage; real-device tuning is still required.",
            shortDescription: "Bodyweight squat feedback from side or front view.",
            setupInstructions: ["Place the phone so your full body is visible.", "Choose side view for depth and torso feedback, or front view for tracking symmetry."],
            safetyDisclaimer: RequiredCopy.formFeedbackDisclaimer,
            supportedAnalyzerIds: ["squat-side", "squat-front"],
            supportedCalibrationTypes: [.standingBaseline, .sideViewLowerBody, .frontViewLowerBody],
            primaryLandmarks: [.leftShoulder, .rightShoulder, .leftHip, .rightHip, .leftKnee, .rightKnee, .leftAnkle, .rightAnkle],
            limitations: ["Single-camera feedback can be affected by camera angle, lighting, clothing, and occlusion."]
        ),
        ExerciseDefinition(
            id: ExerciseID.pushUp,
            displayName: "Push-up",
            category: .upperBody,
            supportedViews: [.side],
            requiredEquipment: [.bodyweight, .mat],
            difficulty: "Beginner",
            isBeta: true,
            validationLevel: .scaffold,
            validationNotes: "Beta movement feedback foundation pending real-device validation.",
            shortDescription: "Side-view push-up rep and line feedback.",
            setupInstructions: ["Use a side view with shoulders, hips, knees, ankles, elbows, and hands visible."],
            safetyDisclaimer: RequiredCopy.formFeedbackDisclaimer,
            supportedAnalyzerIds: ["push-up-side"],
            supportedCalibrationTypes: [.pushupBaseline, .sideViewUpperBody],
            primaryLandmarks: [.leftShoulder, .leftElbow, .leftWrist, .leftHip, .leftKnee, .leftAnkle],
            limitations: ["Elbow flare and hand pressure are not evaluated from this MVP view."]
        ),
        ExerciseDefinition(
            id: ExerciseID.plank,
            displayName: "Plank",
            category: .core,
            supportedViews: [.side],
            requiredEquipment: [.bodyweight, .mat],
            difficulty: "Beginner",
            isBeta: true,
            validationLevel: .scaffold,
            validationNotes: "Beta hold feedback foundation pending real-device validation.",
            shortDescription: "Side-view plank hold feedback.",
            setupInstructions: ["Use a side view with shoulders, hips, knees, ankles, and elbows or hands visible."],
            safetyDisclaimer: RequiredCopy.formFeedbackDisclaimer,
            supportedAnalyzerIds: ["plank-side"],
            supportedCalibrationTypes: [.plankBaseline],
            primaryLandmarks: [.leftShoulder, .leftElbow, .leftWrist, .leftHip, .leftKnee, .leftAnkle],
            limitations: ["Hold quality depends on full-body visibility."]
        ),
        ExerciseDefinition(
            id: ExerciseID.lunge,
            displayName: "Lunge",
            category: .lowerBody,
            supportedViews: [.side],
            requiredEquipment: [.bodyweight],
            difficulty: "Intermediate",
            isBeta: true,
            validationLevel: .scaffold,
            validationNotes: "Beta movement feedback foundation pending real-device validation.",
            shortDescription: "Conservative side-view lunge feedback.",
            setupInstructions: ["Use a side view and keep both legs visible throughout the movement."],
            safetyDisclaimer: RequiredCopy.formFeedbackDisclaimer,
            supportedAnalyzerIds: ["lunge-side"],
            supportedCalibrationTypes: [.sideViewLowerBody],
            primaryLandmarks: [.leftShoulder, .leftHip, .leftKnee, .leftAnkle, .rightKnee, .rightAnkle],
            limitations: ["Single-camera lunge analysis is sensitive to stance angle."]
        ),
        ExerciseDefinition(
            id: ExerciseID.hipHinge,
            displayName: "Hip Hinge",
            category: .hinge,
            supportedViews: [.side],
            requiredEquipment: [.bodyweight, .optionalExternalLoad],
            difficulty: "Intermediate",
            isBeta: true,
            validationLevel: .scaffold,
            validationNotes: "Beta movement feedback foundation pending real-device validation.",
            shortDescription: "Side-view hip hinge pattern feedback.",
            setupInstructions: ["Use a side view with shoulders, hips, knees, ankles, heels, and toes visible."],
            safetyDisclaimer: RequiredCopy.formFeedbackDisclaimer,
            supportedAnalyzerIds: ["hip-hinge-side"],
            supportedCalibrationTypes: [.hingeBaseline, .sideViewLowerBody],
            primaryLandmarks: [.leftShoulder, .leftHip, .leftKnee, .leftAnkle, .leftHeel, .leftFootIndex],
            limitations: ["This mode does not evaluate spinal curvature or heavy-load technique."]
        ),
        ExerciseDefinition(
            id: ExerciseID.overheadPress,
            displayName: "Overhead Press",
            category: .upperBody,
            supportedViews: [.front],
            requiredEquipment: [.dumbbell, .barbell, .optionalExternalLoad],
            difficulty: "Intermediate",
            isBeta: true,
            validationLevel: .scaffold,
            validationNotes: "Beta movement feedback foundation pending real-device validation.",
            shortDescription: "Front-view overhead press path and symmetry feedback.",
            setupInstructions: ["Face the camera and keep hands, elbows, shoulders, and hips in frame."],
            safetyDisclaimer: RequiredCopy.formFeedbackDisclaimer,
            supportedAnalyzerIds: ["overhead-press-front"],
            supportedCalibrationTypes: [.frontViewUpperBody],
            primaryLandmarks: [.leftShoulder, .rightShoulder, .leftElbow, .rightElbow, .leftWrist, .rightWrist, .leftHip, .rightHip],
            limitations: ["Load selection and shoulder comfort are not evaluated."]
        ),
        ExerciseDefinition(
            id: ExerciseID.bicepsCurl,
            displayName: "Biceps Curl",
            category: .upperBody,
            supportedViews: [.side],
            requiredEquipment: [.dumbbell, .optionalExternalLoad],
            difficulty: "Beginner",
            isBeta: true,
            validationLevel: .scaffold,
            validationNotes: "Beta movement feedback foundation pending real-device validation.",
            shortDescription: "Simple side-view curl control feedback.",
            setupInstructions: ["Use a side view with shoulder, elbow, wrist, and hip visible."],
            safetyDisclaimer: RequiredCopy.formFeedbackDisclaimer,
            supportedAnalyzerIds: ["biceps-curl-side"],
            supportedCalibrationTypes: [.sideViewUpperBody],
            primaryLandmarks: [.leftShoulder, .leftElbow, .leftWrist, .leftHip],
            limitations: ["Grip, load, and wrist comfort are not evaluated."]
        )
    ]

    static func definition(for exerciseId: String) -> ExerciseDefinition? {
        all.first { $0.id == exerciseId }
    }

    static func groupedByCategory() -> [(ExerciseCategory, [ExerciseDefinition])] {
        ExerciseCategory.allCases.compactMap { category in
            let exercises = all.filter { $0.category == category }
            return exercises.isEmpty ? nil : (category, exercises)
        }
    }
}
