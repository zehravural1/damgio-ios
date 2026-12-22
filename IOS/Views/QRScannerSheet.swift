import SwiftUI
import AVFoundation

/// Tarama ekranı: çerçeve, yönlendirme metni, fener ve hata mesajları.
/// Damgio'ya ait olmayan bir QR okunursa ekran kapanmaz, taramaya devam eder.
struct QRScannerSheet: View {
    let onCard: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var isTorchOn = false
    @State private var scannerError: String?
    @State private var warning: String?

    private var hasTorch: Bool {
        AVCaptureDevice.default(for: .video)?.hasTorch ?? false
    }

    private var isPermissionDenied: Bool {
        AVCaptureDevice.authorizationStatus(for: .video) == .denied
    }

    var body: some View {
        NavigationStack {
            ZStack {
                QRScannerView(
                    isTorchOn: isTorchOn,
                    onCode: handle,
                    onError: { scannerError = $0 }
                )
                .ignoresSafeArea()

                if let scannerError {
                    errorView(scannerError)
                } else {
                    scanOverlay
                }
            }
            .navigationTitle("QR Okut")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") {
                        dismiss()
                    }
                }

                if hasTorch && scannerError == nil {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            isTorchOn.toggle()
                        } label: {
                            Image(systemName: isTorchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                        }
                        .accessibilityLabel(isTorchOn ? "Feneri kapat" : "Feneri aç")
                    }
                }
            }
            .task(id: warning) {
                guard warning != nil else { return }
                try? await Task.sleep(for: .seconds(2.5))
                guard !Task.isCancelled else { return }
                warning = nil
            }
        }
    }

    private var scanOverlay: some View {
        VStack(spacing: 24) {
            RoundedRectangle(cornerRadius: 24)
                .stroke(warning == nil ? Color.white : Color.red, lineWidth: 4)
                .frame(width: 240, height: 240)
                .accessibilityHidden(true)

            Text(warning ?? "Müşterinin QR kodunu çerçeveye getir")
                .font(.callout.weight(.medium))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.thinMaterial, in: Capsule())
        }
        .padding()
        .animation(.easeInOut(duration: 0.2), value: warning)
    }

    private func errorView(_ message: String) -> some View {
        VStack(spacing: 14) {
            Text(message)
                .font(.callout)
                .multilineTextAlignment(.center)

            if isPermissionDenied, let url = URL(string: UIApplication.openSettingsURLString) {
                Button("Ayarları Aç") {
                    openURL(url)
                }
                .buttonStyle(.borderedProminent)
            }

            Button("Kodu elle gir") {
                dismiss()
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .padding()
    }

    /// Kod Damgio'ya aitse true döner ve tarama durur.
    private func handle(_ value: String) -> Bool {
        guard let code = StampCard.scannedCode(from: value) else {
            warning = "Bu bir Damgio kartı değil"
            return false
        }

        onCard(code)
        dismiss()
        return true
    }
}
