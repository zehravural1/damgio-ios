import SwiftUI
import AVFoundation
import UIKit

struct QRScannerView: UIViewControllerRepresentable {
    let onCodeScanned: (String) -> Void

    func makeUIViewController(context: Context) -> QRScannerViewController {
        let controller = QRScannerViewController()
        controller.onCodeScanned = onCodeScanned
        return controller
    }

    func updateUIViewController(
        _ uiViewController: QRScannerViewController,
        context: Context
    ) {
        uiViewController.onCodeScanned = onCodeScanned
    }
}

final class QRScannerViewController: UIViewController,
                                     AVCaptureMetadataOutputObjectsDelegate {

    var onCodeScanned: ((String) -> Void)?

    private let captureSession = AVCaptureSession()
    private let sessionQueue = DispatchQueue(
        label: "app.damgio.qr-camera-session"
    )

    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var hasScanned = false
    private var isConfigured = false
    private var isVisible = false

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .black
        checkCameraPermission()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        isVisible = true
        startSessionIfReady()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)

        isVisible = false

        sessionQueue.async { [weak self] in
            guard let self = self else { return }

            if self.captureSession.isRunning {
                self.captureSession.stopRunning()
            }
        }
    }

    private func checkCameraPermission() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureCamera()

        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    if granted {
                        self?.configureCamera()
                    } else {
                        self?.showCameraError()
                    }
                }
            }

        case .denied, .restricted:
            showCameraError()

        @unknown default:
            showCameraError()
        }
    }

    private func configureCamera() {
        sessionQueue.async { [weak self] in
            guard let self = self, !self.isConfigured else {
                return
            }

            guard let camera = AVCaptureDevice.default(for: .video) else {
                DispatchQueue.main.async {
                    self.showCameraError()
                }
                return
            }

            guard let input = try? AVCaptureDeviceInput(device: camera) else {
                DispatchQueue.main.async {
                    self.showCameraError()
                }
                return
            }

            let metadataOutput = AVCaptureMetadataOutput()

            self.captureSession.beginConfiguration()

            guard self.captureSession.canAddInput(input) else {
                self.captureSession.commitConfiguration()

                DispatchQueue.main.async {
                    self.showCameraError()
                }
                return
            }

            self.captureSession.addInput(input)

            guard self.captureSession.canAddOutput(metadataOutput) else {
                self.captureSession.commitConfiguration()

                DispatchQueue.main.async {
                    self.showCameraError()
                }
                return
            }

            self.captureSession.addOutput(metadataOutput)

            metadataOutput.setMetadataObjectsDelegate(
                self,
                queue: DispatchQueue.main
            )

            if metadataOutput.availableMetadataObjectTypes.contains(.qr) {
                metadataOutput.metadataObjectTypes = [.qr]
            } else {
                self.captureSession.commitConfiguration()

                DispatchQueue.main.async {
                    self.showCameraError()
                }
                return
            }

            self.captureSession.commitConfiguration()
            self.isConfigured = true

            DispatchQueue.main.async {
                guard self.isVisible else { return }

                let layer = AVCaptureVideoPreviewLayer(
                    session: self.captureSession
                )

                layer.videoGravity = .resizeAspectFill
                layer.frame = self.view.bounds

                self.view.layer.addSublayer(layer)
                self.previewLayer = layer

                self.startSessionIfReady()
            }
        }
    }

    private func startSessionIfReady() {
        guard isVisible,
              previewLayer != nil,
              !hasScanned else {
            return
        }

        sessionQueue.async { [weak self] in
            guard let self = self,
                  self.isConfigured,
                  !self.captureSession.isRunning else {
                return
            }

            self.captureSession.startRunning()
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard !hasScanned,
              let object = metadataObjects.first
                as? AVMetadataMachineReadableCodeObject,
              object.type == .qr,
              let value = object.stringValue else {
            return
        }

        hasScanned = true

        sessionQueue.async { [weak self] in
            guard let self = self else { return }

            if self.captureSession.isRunning {
                self.captureSession.stopRunning()
            }
        }

        onCodeScanned?(value)
    }

    private func showCameraError() {
        let label = UILabel()

        label.text = "Kamera açılamadı. Kamera iznini ve cihaz desteğini kontrol et."
        label.textColor = .white
        label.textAlignment = .center
        label.numberOfLines = 0
        label.frame = view.bounds.insetBy(dx: 24, dy: 24)

        label.autoresizingMask = [
            .flexibleWidth,
            .flexibleHeight
        ]

        view.addSubview(label)
    }
}
