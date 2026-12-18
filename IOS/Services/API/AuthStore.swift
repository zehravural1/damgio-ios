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

    var isSignedIn: Bool { token != nil && user != nil }

    var client: APIClient {
        APIClient(token: token)
    }

    init() {
        token = KeychainStore.read(Self.tokenKey)
    }

    func signIn(email: String, password: String) async throws {
        let response = try await APIClient().login(
            email: email.trimmingCharacters(in: .whitespacesAndNewlines),
            password: password
        )
        KeychainStore.save(response.accessToken, for: Self.tokenKey)
        token = response.accessToken
        user = response.user
    }

    /// Kayıtlı token varsa kullanıcıyı sunucudan yeniden okur; geçersizse oturumu kapatır.
    func restore() async {
        guard token != nil, user == nil else { return }
        isRestoring = true
        defer { isRestoring = false }

        do {
            user = try await client.me()
        } catch APIError.unauthorized {
            signOut()
        } catch {
            // Sunucuya ulaşılamadı: token'ı silme, giriş ekranında tekrar denenebilir.
        }
    }

    func signOut() {
        KeychainStore.delete(Self.tokenKey)
        token = nil
        user = nil
    }

    /// Ekranlardan gelen hataları tek yerden ele alır; 401'de oturumu kapatır.
    func handle(_ error: Error) -> String {
        if let apiError = error as? APIError, case .unauthorized = apiError {
            signOut()
        }
        return error.localizedDescription
    }
}
