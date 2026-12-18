import SwiftUI
import AVFoundation

/// Kamera ile QR okuma. Simülatörde kamera olmadığı için `onError` çağrılır;
/// bu durumda kasiyer kart kodunu elle girebilir.
///
/// Gerekli ayar: Target → Info → "Privacy - Camera Usage Description"
/// (NSCameraUsageDescription) = "Müşteri kartındaki QR kodu okumak için kamera kullanılır."
///
/// Hafta 7: Damgio kartı olmayan QR kodlar reddedilir ve tarama sürer (`onInvalid`);
/// fener açılıp kapatılabilir (`torchOn`).
struct QRScannerView: UIViewControllerRepresentable {
    var onCode: (String) -> Void
    var onError: (String) -> Void
    var onInvalid: (String) -> Void = { _ in }
    var torchOn = false
    /// Hafta 8: hangi QR içeriklerinin kabul edileceği. Varsayılan: çevrimdışı Damgio kartı (DMG-…).
    /// Sunucu modu kart numarası ve tokmak adresi için kendi kontrolünü verir.
    var accepts: (String) -> Bool = QRScannerViewController.isOfflineCardCode

    func makeUIViewController(context: Context) -> QRScannerViewController {
        let controller = QRScannerViewController()
        controller.onCode = onCode
        controller.onError = onError
        controller.onInvalid = onInvalid
        controller.accepts = accepts
        return controller
    }

    func updateUIViewController(_ uiViewController: QRScannerViewController, context: Context) {
        uiViewController.setTorch(torchOn)
    }

    /// Cihazda fener (flaş) var mı? Simülatörde yok.
    static var hasTorch: Bool {
        AVCaptureDevice.default(for: .video)?.hasTorch ?? false
    }
}

final class QRScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onCode: ((String) -> Void)?
    var onError: ((String) -> Void)?
    var onInvalid: ((String) -> Void)?
    var accepts: (String) -> Bool = QRScannerViewController.isOfflineCardCode

    nonisolated static func isOfflineCardCode(_ value: String) -> Bool {
        StampCard.normalizeCode(value).hasPrefix("DMG-")
    }

    private let session = AVCaptureSession()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var didReportCode = false
    private var lastInvalidValue: String?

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
            onError?("Kamera izni kapalı. Ayarlar'dan izin ver veya kart kodunu elle gir.")
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        setTorch(false)
        if session.isRunning {
            session.stopRunning()
        }
    }

    private func configureSession() {
        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input)
        else {
            onError?("Bu cihazda kamera kullanılamıyor (ör. Simülatör). Kart kodunu elle gir.")
            return
        }

        session.addInput(input)

        let output = AVCaptureMetadataOutput()
        guard session.canAddOutput(output) else {
            onError?("QR okuyucu başlatılamadı.")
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

        // Damgio kartı olmayan QR (ör. bir web sitesi) okunduysa uyar, taramaya devam et.
        guard accepts(value) else {
            if value != lastInvalidValue {
                lastInvalidValue = value
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
                onInvalid?(value)
            }
            return
        }

        didReportCode = true
        setTorch(false)
        session.stopRunning()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        onCode?(value)
    }

    /// Feneri açar / kapatır. Fener yoksa sessizce hiçbir şey yapmaz.
    func setTorch(_ on: Bool) {
        guard let device = AVCaptureDevice.default(for: .video),
              device.hasTorch,
              (device.torchMode == .on) != on
        else {
            return
        }

        do {
            try device.lockForConfiguration()
            device.torchMode = on ? .on : .off
            device.unlockForConfiguration()
        } catch {
            onError?("Fener açılamadı.")
        }
    }
}
