import Foundation
import Observation

/// Oturum durumu: JWT token (Keychain), giriş yapan kullanıcı ve rolleri.
/// Uygulama açılışında kayıtlı token `/auth/me` ile doğrulanır.
@MainActor
@Observable
final class AuthStore {
    private static let tokenKey = "accessToken"

    private(set) var user: CurrentUserDTO?
    private(set) var token: String?
    private(set) var isRestoring = false
    /// Giriş ekranında gösterilecek açıklama (oturum bitti, sunucuya ulaşılamadı).
    private(set) var notice: String?
    /// Token duruyor ama sunucuya ulaşılamadı; tekrar denenebilir.
    var canRetryRestore: Bool { token != nil && user == nil && !isRestoring }

    var isSignedIn: Bool { token != nil && user != nil }

    var client: APIClient {
        APIClient(token: token)
    }

    init() {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "resetData") {
            KeychainStore.delete(Self.tokenKey)
        }
        #endif
        token = KeychainStore.read(Self.tokenKey)
        // Kayıtlı oturum varken giriş ekranı bir an görünüp kaybolmasın.
        isRestoring = token != nil
    }

    func signIn(email: String, password: String) async throws {
        let response = try await APIClient().login(
            email: email.trimmingCharacters(in: .whitespacesAndNewlines),
            password: password
        )
        KeychainStore.save(response.accessToken, for: Self.tokenKey)
        token = response.accessToken
        user = response.user
        notice = nil
    }

    /// Kayıtlı token varsa kullanıcıyı sunucudan yeniden okur; geçersizse oturumu kapatır.
    func restore() async {
        guard token != nil, user == nil else {
            isRestoring = false
            return
        }
        isRestoring = true
        notice = nil
        defer { isRestoring = false }

        do {
            user = try await client.me()
        } catch APIError.unauthorized {
            expire()
        } catch is CancellationError {
            return
        } catch {
            // Token silinmez; bağlantı gelince aynı oturumla devam edilir.
            notice = error.localizedDescription
        }
    }

    func signOut() {
        KeychainStore.delete(Self.tokenKey)
        token = nil
        user = nil
        notice = nil
    }

    private func expire() {
        signOut()
        notice = "Oturumun sona erdi. Lütfen yeniden giriş yap."
    }

    /// Ekranlardan gelen hataları tek yerden ele alır; 401'de oturumu kapatır.
    /// İptal edilen isteklerde nil döner.
    func handle(_ error: Error) -> String? {
        if error is CancellationError { return nil }
        if let apiError = error as? APIError, case .unauthorized = apiError {
            expire()
        }
        return error.localizedDescription
    }
}
