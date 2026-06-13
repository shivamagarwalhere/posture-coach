import Foundation

struct CueCatalogEntry: Equatable {
    let id: String
    let exerciseId: String
    let message: String
    let severity: FeedbackSeverity
    let priority: Int
    let bodyRegion: String?
}

enum CueCatalog {
    static let entries: [CueCatalogEntry] = [
        CueCatalogEntry(id: "squat-front-knee-tracking", exerciseId: ExerciseID.squat, message: "Keep your knees tracking in line with your toes.", severity: .warning, priority: 80, bodyRegion: "knees"),
        CueCatalogEntry(id: "squat-front-hip-shift", exerciseId: ExerciseID.squat, message: "Keep your hips centered as you move.", severity: .warning, priority: 70, bodyRegion: "hips"),
        CueCatalogEntry(id: "squat-front-asymmetry", exerciseId: ExerciseID.squat, message: "Try to move evenly through both legs.", severity: .warning, priority: 60, bodyRegion: "legs"),
        CueCatalogEntry(id: "squat-front-foot-movement", exerciseId: ExerciseID.squat, message: "Keep your feet planted.", severity: .warning, priority: 65, bodyRegion: "feet"),
        CueCatalogEntry(id: "squat-front-wrong-view", exerciseId: ExerciseID.squat, message: "Use a front view for this mode.", severity: .info, priority: 100, bodyRegion: nil),
        CueCatalogEntry(id: "push-up-hip-sag", exerciseId: ExerciseID.pushUp, message: "Keep your hips in line with your shoulders and ankles.", severity: .warning, priority: 80, bodyRegion: "hips"),
        CueCatalogEntry(id: "push-up-pike", exerciseId: ExerciseID.pushUp, message: "Lower your hips slightly to keep a straighter line.", severity: .warning, priority: 75, bodyRegion: "hips"),
        CueCatalogEntry(id: "push-up-shallow", exerciseId: ExerciseID.pushUp, message: "Lower a little more if comfortable.", severity: .warning, priority: 60, bodyRegion: "arms"),
        CueCatalogEntry(id: "push-up-fast-descent", exerciseId: ExerciseID.pushUp, message: "Slow down the lowering phase.", severity: .warning, priority: 70, bodyRegion: "tempo"),
        CueCatalogEntry(id: "push-up-incomplete-top", exerciseId: ExerciseID.pushUp, message: "Return to a strong top position before the next rep.", severity: .warning, priority: 50, bodyRegion: "arms"),
        CueCatalogEntry(id: "plank-hip-sag", exerciseId: ExerciseID.plank, message: "Lift your hips slightly to keep a straighter line.", severity: .info, priority: 80, bodyRegion: "hips"),
        CueCatalogEntry(id: "plank-pike", exerciseId: ExerciseID.plank, message: "Lower your hips slightly to align your body.", severity: .info, priority: 75, bodyRegion: "hips"),
        CueCatalogEntry(id: "plank-shoulder-stack", exerciseId: ExerciseID.plank, message: "Stack your shoulders more directly over your elbows or hands.", severity: .info, priority: 60, bodyRegion: "shoulders"),
        CueCatalogEntry(id: "plank-hold-steady", exerciseId: ExerciseID.plank, message: "Hold steady and keep breathing.", severity: .info, priority: 20, bodyRegion: nil),
        CueCatalogEntry(id: "lunge-shallow", exerciseId: ExerciseID.lunge, message: "Lower a little more if comfortable.", severity: .warning, priority: 70, bodyRegion: "legs"),
        CueCatalogEntry(id: "lunge-torso-lean", exerciseId: ExerciseID.lunge, message: "Keep your torso a little taller.", severity: .warning, priority: 75, bodyRegion: "torso"),
        CueCatalogEntry(id: "lunge-front-foot", exerciseId: ExerciseID.lunge, message: "Keep your front foot planted.", severity: .warning, priority: 80, bodyRegion: "feet"),
        CueCatalogEntry(id: "lunge-fast-descent", exerciseId: ExerciseID.lunge, message: "Slow down the lowering phase.", severity: .warning, priority: 60, bodyRegion: "tempo"),
        CueCatalogEntry(id: "lunge-incomplete-return", exerciseId: ExerciseID.lunge, message: "Return to a stable starting position before the next rep.", severity: .warning, priority: 50, bodyRegion: "legs"),
        CueCatalogEntry(id: "hinge-squat-pattern", exerciseId: ExerciseID.hipHinge, message: "Push your hips back more and keep the movement hinge-focused.", severity: .warning, priority: 85, bodyRegion: "hips"),
        CueCatalogEntry(id: "hinge-too-little", exerciseId: ExerciseID.hipHinge, message: "Hinge from your hips and send them back.", severity: .warning, priority: 75, bodyRegion: "hips"),
        CueCatalogEntry(id: "hinge-foot-movement", exerciseId: ExerciseID.hipHinge, message: "Keep your feet planted.", severity: .warning, priority: 65, bodyRegion: "feet"),
        CueCatalogEntry(id: "hinge-fast-descent", exerciseId: ExerciseID.hipHinge, message: "Slow down the lowering phase.", severity: .warning, priority: 60, bodyRegion: "tempo"),
        CueCatalogEntry(id: "hinge-incomplete-top", exerciseId: ExerciseID.hipHinge, message: "Return to a tall standing position before the next rep.", severity: .warning, priority: 50, bodyRegion: "hips"),
        CueCatalogEntry(id: "press-uneven", exerciseId: ExerciseID.overheadPress, message: "Press both arms evenly.", severity: .warning, priority: 80, bodyRegion: "arms"),
        CueCatalogEntry(id: "press-incomplete-top", exerciseId: ExerciseID.overheadPress, message: "Finish with your arms fully overhead if comfortable.", severity: .warning, priority: 75, bodyRegion: "arms"),
        CueCatalogEntry(id: "press-fast-lowering", exerciseId: ExerciseID.overheadPress, message: "Lower the weight with control.", severity: .warning, priority: 65, bodyRegion: "tempo"),
        CueCatalogEntry(id: "press-path-drift", exerciseId: ExerciseID.overheadPress, message: "Keep the press path steady.", severity: .warning, priority: 60, bodyRegion: "arms"),
        CueCatalogEntry(id: "curl-shoulder-swing", exerciseId: ExerciseID.bicepsCurl, message: "Keep your upper arm steadier.", severity: .warning, priority: 80, bodyRegion: "arms"),
        CueCatalogEntry(id: "curl-torso-swing", exerciseId: ExerciseID.bicepsCurl, message: "Keep your torso steady.", severity: .warning, priority: 75, bodyRegion: "torso"),
        CueCatalogEntry(id: "curl-partial-range", exerciseId: ExerciseID.bicepsCurl, message: "Complete a fuller curl if comfortable.", severity: .warning, priority: 65, bodyRegion: "arms"),
        CueCatalogEntry(id: "curl-fast-lowering", exerciseId: ExerciseID.bicepsCurl, message: "Lower with control.", severity: .warning, priority: 60, bodyRegion: "tempo")
    ]
}
