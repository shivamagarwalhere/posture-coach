import Foundation

enum CameraSessionState: Equatable {
    case notDetermined
    case denied
    case configuring
    case running
    case interrupted(String?)
    case failed(String)
    case stopped

    var message: String? {
        switch self {
        case .notDetermined:
            return "Camera permission has not been requested."
        case .denied:
            return "Camera access is disabled. Enable camera access in Settings."
        case .configuring:
            return "Preparing camera."
        case .running:
            return nil
        case .interrupted(let reason):
            return reason ?? "Camera session was interrupted."
        case .failed(let message):
            return message
        case .stopped:
            return "Camera is stopped."
        }
    }
}
