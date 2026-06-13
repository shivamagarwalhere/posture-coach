import AVFoundation
import SwiftUI

struct CameraPermissionView: View {
    @ObservedObject var cameraService: CameraService
    @State private var isRequesting = false

    var body: some View {
        VStack(spacing: 22) {
            Image(systemName: "camera.viewfinder")
                .font(.system(size: 48, weight: .semibold))
                .foregroundStyle(.blue)

            VStack(spacing: 8) {
                Text("Camera Access")
                    .font(.title.bold())
                Text(RequiredCopy.cameraUsage)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }

            if cameraService.authorizationStatus == .denied || cameraService.authorizationStatus == .restricted {
                Text("Camera access is disabled. Enable it in Settings to use live form feedback.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            } else {
                Button {
                    isRequesting = true
                    Task {
                        _ = await cameraService.requestPermission()
                        isRequesting = false
                    }
                } label: {
                    Label(isRequesting ? "Requesting" : "Allow Camera", systemImage: "camera")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(isRequesting)
            }
        }
        .padding(28)
    }
}
