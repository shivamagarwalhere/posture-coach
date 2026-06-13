import Foundation
import UIKit

final class FeedbackPresenter {
    var hapticsEnabled = false
    private(set) var presentationCount = 0
    private var lastCueId: String?
    private var lastPresentedAtMs: Int?
    private let cooldownMs: Int

    init(cooldownMs: Int = 1_500) {
        self.cooldownMs = cooldownMs
    }

    func present(_ cue: FeedbackCue?) {
        guard let cue else { return }
        let canPresent = lastPresentedAtMs.map { cue.createdAtMs - $0 >= cooldownMs } ?? true
        guard cue.id != lastCueId || canPresent else { return }
        lastCueId = cue.id
        lastPresentedAtMs = cue.createdAtMs
        presentationCount += 1

        if hapticsEnabled {
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(cue.severity == .critical ? .warning : .success)
        }
    }
}
