import AVFoundation
import Combine
import Foundation

// queue-backed ObservableObject: AVFoundation session/capture work stays on
// sessionQueue/captureQueue, while SwiftUI-observed state is published on main.
final class CameraService: NSObject, ObservableObject {
    @Published private(set) var authorizationStatus: AVAuthorizationStatus
    @Published private(set) var isRunning = false
    @Published private(set) var sessionState: CameraSessionState

    let session = AVCaptureSession()
    var onSampleBuffer: ((CMSampleBuffer, Int) -> Void)?

    private let captureQueue = DispatchQueue(label: "PostureCoach.camera.capture", qos: .userInitiated)
    private let sessionQueue = DispatchQueue(label: "PostureCoach.camera.session", qos: .userInitiated)
    private let videoOutput = AVCaptureVideoDataOutput()
    private var currentInput: AVCaptureDeviceInput?
    @Published private(set) var currentPosition: AVCaptureDevice.Position = .back
    private var configuredPosition: AVCaptureDevice.Position = .back

    override init() {
        authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
        sessionState = authorizationStatus == .notDetermined ? .notDetermined : .stopped
        super.init()
        observeSessionNotifications()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    func requestPermission() async -> Bool {
        let granted = await AVCaptureDevice.requestAccess(for: .video)
        await MainActor.run {
            authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
            sessionState = granted ? .stopped : .denied
        }
        return granted
    }

    func configureIfNeeded() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.inputs.isEmpty else { return }
            self.publishState(.configuring)
            self.configureSession(position: self.configuredPosition)
        }
    }

    func start() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        guard status == .authorized else {
            publishAuthorization(status, state: status == .notDetermined ? .notDetermined : .denied)
            return
        }

        configureIfNeeded()
        sessionQueue.async { [weak self] in
            guard let self, !self.session.isRunning else { return }
            self.session.startRunning()
            self.publishRunning(true, state: .running)
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
            self.publishRunning(false, state: .stopped)
        }
    }

    func switchCamera() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            let nextPosition: AVCaptureDevice.Position = self.configuredPosition == .back ? .front : .back
            self.configuredPosition = nextPosition
            self.publishCurrentPosition(nextPosition)
            self.configureSession(position: nextPosition)
        }
    }

    private func configureSession(position: AVCaptureDevice.Position) {
        session.beginConfiguration()
        session.sessionPreset = .high

        if let currentInput {
            session.removeInput(currentInput)
        }

        guard
            let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
            let input = try? AVCaptureDeviceInput(device: device),
            session.canAddInput(input)
        else {
            publishState(.failed("Camera is unavailable on this device. Use a physical iPhone for live coaching."))
            session.commitConfiguration()
            return
        }

        session.addInput(input)
        currentInput = input

        if session.outputs.isEmpty {
            videoOutput.alwaysDiscardsLateVideoFrames = true
            videoOutput.videoSettings = [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
            ]
            videoOutput.setSampleBufferDelegate(self, queue: captureQueue)
            if session.canAddOutput(videoOutput) {
                session.addOutput(videoOutput)
            }
        }

        if let connection = videoOutput.connection(with: .video), connection.isVideoRotationAngleSupported(90) {
            connection.videoRotationAngle = 90
        }
        session.commitConfiguration()
    }

    private func publishState(_ state: CameraSessionState) {
        DispatchQueue.main.async { [weak self] in
            self?.sessionState = state
        }
    }

    private func publishAuthorization(_ status: AVAuthorizationStatus, state: CameraSessionState) {
        DispatchQueue.main.async { [weak self] in
            self?.authorizationStatus = status
            self?.sessionState = state
        }
    }

    private func publishRunning(_ running: Bool, state: CameraSessionState) {
        DispatchQueue.main.async { [weak self] in
            self?.isRunning = running
            self?.sessionState = state
        }
    }

    private func publishCurrentPosition(_ position: AVCaptureDevice.Position) {
        DispatchQueue.main.async { [weak self] in
            self?.currentPosition = position
        }
    }

    private func observeSessionNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(sessionWasInterrupted(_:)),
            name: AVCaptureSession.wasInterruptedNotification,
            object: session
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(sessionInterruptionEnded(_:)),
            name: AVCaptureSession.interruptionEndedNotification,
            object: session
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(sessionRuntimeError(_:)),
            name: AVCaptureSession.runtimeErrorNotification,
            object: session
        )
    }

    @objc private func sessionWasInterrupted(_ notification: Notification) {
        publishState(.interrupted("Camera session was interrupted."))
    }

    @objc private func sessionInterruptionEnded(_ notification: Notification) {
        publishState(session.isRunning ? .running : .stopped)
    }

    @objc private func sessionRuntimeError(_ notification: Notification) {
        let error = notification.userInfo?[AVCaptureSessionErrorKey] as? AVError
        publishState(.failed(error?.localizedDescription ?? "Camera session failed."))
    }
}

extension CameraService: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        LocalSignpostLogger.cameraFrameReceived()
        let timestamp = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        let timestampMs = Int(CMTimeGetSeconds(timestamp) * 1_000)
        onSampleBuffer?(sampleBuffer, timestampMs)
    }
}
