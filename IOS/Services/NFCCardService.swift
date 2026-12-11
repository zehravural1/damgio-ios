import Foundation
import CoreNFC

/// Hafta 7: NFC etiketten kart kodu okuma ve boş etikete kart kodu yazma.
///
/// Etikete `damgio://card/DMG-1001` biçiminde bir URI kaydı yazılır; okurken
/// `StampCard.normalizeCode` ile "DMG-1001" elde edilir (QR ile aynı içerik).
///
/// Gerekli ayarlar (ayrıntı: Hafta07-Notlar.md):
/// - Signing & Capabilities → "Near Field Communication Tag Reading"
///   (ücretli Apple Developer hesabı gerektirir)
/// - Info → "Privacy - NFC Scan Usage Description" (NFCReaderUsageDescription)
/// Simülatörde NFC yoktur; `isAvailable` false döner ve ekranlar QR / kod girişine yönlendirir.
final class NFCCardService: NSObject, NFCNDEFReaderSessionDelegate {
    private enum Mode {
        case read
        case write(String)
    }

    static var isAvailable: Bool {
        NFCNDEFReaderSession.readingAvailable
    }

    static let unavailableMessage =
        "Bu cihaz NFC okumayı desteklemiyor (ör. Simülatör). QR okut veya kart kodunu gir."

    private var session: NFCNDEFReaderSession?
    private var mode: Mode = .read
    private var finished = false
    private var onCode: ((String) -> Void)?
    private var onWritten: (() -> Void)?
    private var onError: ((String) -> Void)?

    // MARK: - Dışarıya açık işlemler

    /// Müşterinin NFC etiketini okur, içindeki kart kodunu döndürür.
    func read(
        onCode: @escaping (String) -> Void,
        onError: @escaping (String) -> Void
    ) {
        start(
            mode: .read,
            alert: "Müşterinin Damgio etiketini iPhone'un üst kısmına yaklaştır.",
            onCode: onCode,
            onWritten: nil,
            onError: onError
        )
    }

    /// Boş (yazılabilir) bir NFC etiketine kart kodunu yazar.
    func write(
        code: String,
        onWritten: @escaping () -> Void,
        onError: @escaping (String) -> Void
    ) {
        start(
            mode: .write(code),
            alert: "Boş NFC etiketi iPhone'un üst kısmına yaklaştır.",
            onCode: nil,
            onWritten: onWritten,
            onError: onError
        )
    }

    private func start(
        mode: Mode,
        alert: String,
        onCode: ((String) -> Void)?,
        onWritten: (() -> Void)?,
        onError: @escaping (String) -> Void
    ) {
        guard Self.isAvailable else {
            onError(Self.unavailableMessage)
            return
        }

        self.mode = mode
        self.finished = false
        self.onCode = onCode
        self.onWritten = onWritten
        self.onError = onError

        // Etiket işlemlerinin sonuçları ana kuyrukta gelsin; arayüz doğrudan güncellenebilir.
        let session = NFCNDEFReaderSession(
            delegate: self,
            queue: .main,
            invalidateAfterFirstRead: false
        )
        session.alertMessage = alert
        self.session = session
        session.begin()
    }

    /// Etiketteki kayıtlardan Damgio kart kodunu bulur.
    static func cardCode(in message: NFCNDEFMessage) -> String? {
        var candidates: [String] = []

        for record in message.records {
            if let url = record.wellKnownTypeURIPayload() {
                candidates.append(url.absoluteString)
            }

            let (text, _) = record.wellKnownTypeTextPayload()
            if let text {
                candidates.append(text)
            }

            if let raw = String(data: record.payload, encoding: .utf8) {
                candidates.append(raw)
            }
        }

        return candidates
            .map(StampCard.normalizeCode)
            .first { $0.hasPrefix("DMG-") }
    }

    // MARK: - NFCNDEFReaderSessionDelegate

    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        // `didDetect tags` uygulandığı için sistem bu metodu çağırmaz; protokol gereği boş bırakıldı.
    }

    func readerSession(_ session: NFCNDEFReaderSession, didDetect tags: [NFCNDEFTag]) {
        guard tags.count == 1, let tag = tags.first else {
            session.alertMessage = "Birden fazla etiket algılandı. Tek etiket yaklaştır."
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                session.restartPolling()
            }
            return
        }

        session.connect(to: tag) { error in
            if error != nil {
                self.fail("Etikete bağlanılamadı. Tekrar dene.", session: session)
                return
            }

            tag.queryNDEFStatus { status, _, error in
                if error != nil {
                    self.fail("Etiket okunamadı. Tekrar dene.", session: session)
                    return
                }

                switch self.mode {
                case .read:
                    self.readCode(from: tag, status: status, session: session)
                case .write(let code):
                    self.writeCode(code, to: tag, status: status, session: session)
                }
            }
        }
    }

    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        defer { self.session = nil }

        guard !finished else { return }
        finished = true

        if let nfcError = error as? NFCReaderError {
            switch nfcError.code {
            case .readerSessionInvalidationErrorUserCanceled,
                 .readerSessionInvalidationErrorFirstNDEFTagRead:
                // Kullanıcı "Vazgeç" dedi: hata göstermeye gerek yok.
                return
            case .readerSessionInvalidationErrorSessionTimeout:
                report("Süre doldu, etiket algılanmadı. Tekrar dene.")
                return
            case .readerSessionInvalidationErrorSecurityViolation:
                report("NFC izni yok. Xcode'da 'NFC Tag Reading' yeteneğini ve NFCReaderUsageDescription ayarını kontrol et.")
                return
            default:
                break
            }
        }

        report("NFC okuması tamamlanamadı: \(error.localizedDescription)")
    }

    // MARK: - Okuma / yazma

    private func readCode(from tag: NFCNDEFTag, status: NFCNDEFStatus, session: NFCNDEFReaderSession) {
        guard status != .notSupported else {
            fail("Bu etiket NDEF biçimini desteklemiyor.", session: session)
            return
        }

        tag.readNDEF { message, error in
            guard error == nil, let message, let code = Self.cardCode(in: message) else {
                self.fail("Bu etikette Damgio kart kodu yok.", session: session)
                return
            }

            self.finished = true
            session.alertMessage = "Kart bulundu: \(code)"
            session.invalidate()
            self.onCode?(code)
        }
    }

    private func writeCode(_ code: String, to tag: NFCNDEFTag, status: NFCNDEFStatus, session: NFCNDEFReaderSession) {
        switch status {
        case .notSupported:
            fail("Bu etiket NDEF biçimini desteklemiyor.", session: session)

        case .readOnly:
            fail("Bu etiket kilitli (salt okunur). Boş bir etiket kullan.", session: session)

        case .readWrite:
            guard let payload = NFCNDEFPayload.wellKnownTypeURIPayload(string: "damgio://card/\(code)") else {
                fail("Kart kodu etikete uygun biçime çevrilemedi.", session: session)
                return
            }

            tag.writeNDEF(NFCNDEFMessage(records: [payload])) { error in
                if let error {
                    self.fail("Etikete yazılamadı: \(error.localizedDescription)", session: session)
                    return
                }

                self.finished = true
                session.alertMessage = "\(code) etikete yazıldı ✓"
                session.invalidate()
                self.onWritten?()
            }

        @unknown default:
            fail("Etiket durumu anlaşılamadı.", session: session)
        }
    }

    // MARK: - Yardımcılar

    /// Hatayı hem NFC sayfasında hem uygulamada gösterir.
    private func fail(_ message: String, session: NFCNDEFReaderSession) {
        finished = true
        session.invalidate(errorMessage: message)
        onError?(message)
    }

    private func report(_ message: String) {
        onError?(message)
    }
}
