import Foundation

/// Sunucu adresi ayarı. Simülatörde Mac'teki portal `localhost` ile erişilebilir;
/// gerçek iPhone'da Mac'in yerel ağ IP'si yazılmalıdır (ör. http://192.168.1.20:5282).
enum APIConfig {
    static let defaultBaseURL = "http://localhost:5282"
    private static let storageKey = "damgio.api.baseURL"

    static var baseURLString: String {
        get { UserDefaults.standard.string(forKey: storageKey) ?? defaultBaseURL }
        set {
            let trimmed = newValue
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            UserDefaults.standard.set(trimmed.isEmpty ? defaultBaseURL : trimmed, forKey: storageKey)
        }
    }

    static var baseURL: URL? {
        URL(string: baseURLString)
    }

    #if DEBUG
    /// Portal seed verisindeki demo hesaplar (DbSeeder.cs). Yayın sürümüne girmez.
    static let demoAccounts: [(title: String, email: String, password: String)] = [
        ("Müşteri", "musteri@damgio.com", "Musteri123*"),
        ("Kasiyer", "kasiyer@damgio.com", "Kasiyer123*"),
        ("Yönetici", "admin@damgio.com", "Admin123*")
    ]
    #endif
}
