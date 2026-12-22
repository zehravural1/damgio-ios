import Foundation
import CoreNFC

enum NFCReadError: LocalizedError {
    case notAvailable
    case notDamgioTag
    case sessionFailed

    var errorDescription: String? {
        switch self {
        case .notAvailable:
            return "Bu cihazda NFC okuma kullanılamıyor. QR okut veya kart kodunu gir."
        case .notDamgioTag:
            return "Bu NFC etiketi bir Damgio kartı değil."
        case .sessionFailed:
            return "NFC okunamadı. Tekrar dene veya QR okut."
        }
    }
}

/// NFC etiketinden kart kodunu okur. Etikette QR ile aynı içerik bulunur:
/// "damgio://card/DMG-1001" (URI veya düz metin NDEF kaydı).
///
/// Gerekli ayarlar: "Near Field Communication Tag Reading" yetkisi ve
/// Info → "Privacy - NFC Scan Usage Description" (NFCReaderUsageDescription).
final class NFCCardReader: NSObject, NFCNDEFReaderSessionDelegate {
    typealias Completion = (Result<String, NFCReadError>) -> Void

    private var session: NFCNDEFReaderSession?
    private var completion: Completion?

    /// Simülatörde ve NFC'siz cihazlarda false döner. Info.plist açıklaması
    /// yoksa iOS uygulamayı kapatacağı için o durumda da NFC kapalı sayılır.
    static var isAvailable: Bool {
        NFCNDEFReaderSession.readingAvailable &&
        Bundle.main.object(forInfoDictionaryKey: "NFCReaderUsageDescription") != nil
    }

    func begin(completion: @escaping Completion) {
        guard Self.isAvailable else {
            completion(.failure(.notAvailable))
            return
        }

        self.completion = completion

        let session = NFCNDEFReaderSession(
            delegate: self,
            queue: .main,
            invalidateAfterFirstRead: false
        )
        session.alertMessage = "Müşterinin Damgio kartını telefonun üst kısmına yaklaştır."
        self.session = session
        session.begin()
    }

    // MARK: - NFCNDEFReaderSessionDelegate

    func readerSessionDidBecomeActive(_ session: NFCNDEFReaderSession) { }

    func readerSession(
        _ session: NFCNDEFReaderSession,
        didDetectNDEFs messages: [NFCNDEFMessage]
    ) {
        let texts = messages.flatMap(\.records).compactMap(Self.text(from:))

        if let code = texts.lazy.compactMap(StampCard.scannedCode(from:)).first {
            session.alertMessage = "Kart okundu: \(code)"
            session.invalidate()
            finish(.success(code))
        } else {
            session.invalidate(errorMessage: "Bu etiket bir Damgio kartı değil.")
            finish(.failure(.notDamgioTag))
        }
    }

    func readerSession(
        _ session: NFCNDEFReaderSession,
        didInvalidateWithError error: Error
    ) {
        // Kasiyer "Vazgeç" dediyse hata gösterme.
        if (error as? NFCReaderError)?.code == .readerSessionInvalidationErrorUserCanceled {
            completion = nil
            self.session = nil
            return
        }

        finish(.failure(.sessionFailed))
    }

    // MARK: - Yardımcılar

    /// Sonucu yalnızca bir kez bildirir; oturum kapanırken gelen ikinci çağrı yok sayılır.
    private func finish(_ result: Result<String, NFCReadError>) {
        let completion = self.completion
        self.completion = nil
        session = nil
        completion?(result)
    }

    private static func text(from record: NFCNDEFPayload) -> String? {
        record.wellKnownTypeURIPayload()?.absoluteString
            ?? record.wellKnownTypeTextPayload().0
    }
}
