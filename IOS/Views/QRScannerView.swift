import SwiftUI
import AVFoundation

/// Kamera ile QR okuma. Simülatörde kamera olmadığı için `onError` çağrılır;
/// bu durumda kasiyer kart kodunu elle girebilir.
///
/// Gerekli ayar: Target → Info → "Privacy - Camera Usage Description"
/// (NSCameraUsageDescription) = "Müşteri kartındaki QR kodu okumak için kamera kullanılır."
struct QRScannerView: UIViewControllerRepresentable {
    var isTorchOn = false
    /// Kod kabul edildiyse true döner; false dönerse tarama devam eder.
    var onCode: (String) -> Bool
    var onError: (String) -> Void

    func makeUIViewController(context: Context) -> QRScannerViewController {
        let controller = QRScannerViewController()
        controller.onCode = onCode
        controller.onError = onError
        return controller
    }

    func updateUIViewController(_ uiViewController: QRScannerViewController, context: Context) {
        uiViewController.setTorch(isTorchOn)
    }
}

final class QRScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onCode: ((String) -> Bool)?
    var onError: ((String) -> Void)?

    private let session = AVCaptureSession()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var didReportCode = false
    private var lastRejected: (value: String, date: Date)?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureSession()

        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted {
                        self.configureSession()
                    } else {
                        self.onError?("Kamera izni verilmedi. Kart kodunu elle girebilirsin.")
                    }
                }
            }

        default:
            report("Kamera izni kapalı. Ayarlar'dan izin ver veya kart kodunu elle gir.")
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if session.isRunning {
            session.stopRunning()
        }
    }

    /// Hata, SwiftUI ekranı çizerken state değiştirmemek için bir sonraki turda bildirilir.
    private func report(_ message: String) {
        DispatchQueue.main.async {
            self.onError?(message)
        }
    }

    func setTorch(_ isOn: Bool) {
        guard let device = AVCaptureDevice.default(for: .video),
              device.hasTorch,
              session.isRunning,
              (device.torchMode == .on) != isOn,
              (try? device.lockForConfiguration()) != nil
        else {
            return
        }

        device.torchMode = isOn ? .on : .off
        device.unlockForConfiguration()
    }

    private func configureSession() {
        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input)
        else {
            report("Bu cihazda kamera kullanılamıyor (ör. Simülatör). Kart kodunu elle gir.")
            return
        }

        session.addInput(input)

        let output = AVCaptureMetadataOutput()
        guard session.canAddOutput(output) else {
            report("QR okuyucu başlatılamadı.")
            return
        }

        session.addOutput(output)
        output.setMetadataObjectsDelegate(self, queue: .main)
        output.metadataObjectTypes = [.qr]

        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        layer.frame = view.bounds
        view.layer.addSublayer(layer)
        previewLayer = layer

        let session = self.session
        DispatchQueue.global(qos: .userInitiated).async {
            session.startRunning()
        }
    }

    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard !didReportCode,
              let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let value = object.stringValue
        else {
            return
        }

        // Reddedilen kod kameranın önünde kaldıkça aynı uyarıyı sürekli tekrarlama.
        if let lastRejected,
           lastRejected.value == value,
           Date.now.timeIntervalSince(lastRejected.date) < 3 {
            return
        }

        let feedback = UINotificationFeedbackGenerator()

        if onCode?(value) == true {
            didReportCode = true
            session.stopRunning()
            feedback.notificationOccurred(.success)
        } else {
            lastRejected = (value, .now)
            feedback.notificationOccurred(.error)
        }
    }
}
