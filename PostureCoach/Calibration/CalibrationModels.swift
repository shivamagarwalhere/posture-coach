import CoreGraphics
import Foundation

struct SquatCalibration: Codable, Equatable {
    var createdAt: Date
    var isDefault: Bool
    var standingHipY: Double
    var standingKneeAngle: Double
    var standingTorsoLean: Double
    var standingFootHeel: CGPoint
    var standingFootIndex: CGPoint
    var torsoLength: Double
    var comfortableBottomDepth: Double
    var comfortableBottomTorsoLean: Double
    var appVersion: String
    var rulesVersion: String

    static let conservativeDefault = SquatCalibration(
        createdAt: Date(timeIntervalSince1970: 0),
        isDefault: true,
        standingHipY: 0.48,
        standingKneeAngle: 172,
        standingTorsoLean: 5,
        standingFootHeel: CGPoint(x: 0.46, y: 0.95),
        standingFootIndex: CGPoint(x: 0.58, y: 0.95),
        torsoLength: 0.25,
        comfortableBottomDepth: 0.0,
        comfortableBottomTorsoLean: 25,
        appVersion: AppBuildInfo.appVersion,
        rulesVersion: RulesVersion.current
    )
}
