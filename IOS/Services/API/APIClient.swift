import Foundation

/// API çağrılarında oluşabilecek hatalar. Mesajlar kullanıcıya doğrudan gösterilir.
enum APIError: LocalizedError {
    case invalidBaseURL
    case offline
    case unauthorized(String)
    case server(code: String, message: String, status: Int)
    case decoding
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .invalidBaseURL:
            return "Sunucu adresi geçersiz. Ayarlardan kontrol et."
        case .offline:
            return "Sunucuya ulaşılamadı. Portal çalışıyor mu ve adres doğru mu?"
        case .unauthorized(let message):
            return message
        case .server(_, let message, _):
            return message
        case .decoding:
            return "Sunucudan beklenmeyen bir yanıt geldi."
        case .unknown(let message):
            return message
        }
    }

    /// API hata kodu (COOLDOWN, PERMISSION_DENIED, NOT_FOUND …).
    var code: String? {
        switch self {
        case .server(let code, _, _): return code
        case .unauthorized: return "UNAUTHENTICATED"
        default: return nil
        }
    }
}

/// Damgio Portal `/api/v1` istemcisi. Her istekte Bearer token eklenir.
struct APIClient {
    var token: String?
    var baseURL: URL? = APIConfig.baseURL
    var session: URLSession = .shared

    // MARK: - Uç noktalar

    func login(email: String, password: String) async throws -> TokenResponse {
        try await send("POST", "api/v1/auth/token", body: TokenRequest(email: email, password: password))
    }

    func me() async throws -> CurrentUserDTO {
        try await send("GET", "api/v1/auth/me")
    }

    func myCards() async throws -> [CustomerCardDTO] {
        try await send("GET", "api/v1/me/cards")
    }

    func myCardEvents(cardId: Int, page: Int = 1) async throws -> StampEventPageDTO {
        try await send("GET", "api/v1/me/cards/\(cardId)/events", query: ["page": "\(page)", "pageSize": "100"])
    }

    func tap(slug: String, key: String) async throws -> TapResponseDTO {
        try await send("POST", "api/v1/tap", body: TapRequest(slug: slug, key: key))
    }

    func deskShops() async throws -> [DeskShopDTO] {
        try await send("GET", "api/v1/desk/shops")
    }

    func deskSearch(shopId: Int, query: String) async throws -> [DeskCardDTO] {
        try await send("GET", "api/v1/desk/shops/\(shopId)/cards", query: ["query": query])
    }

    func deskStamp(shopId: Int, cardId: Int) async throws -> DeskActionResponse {
        try await send("POST", "api/v1/desk/shops/\(shopId)/cards/\(cardId)/stamp")
    }

    func deskRedeem(shopId: Int, cardId: Int) async throws -> DeskActionResponse {
        try await send("POST", "api/v1/desk/shops/\(shopId)/cards/\(cardId)/redeem")
    }

    func deskEvents(shopId: Int, cardId: Int) async throws -> StampEventPageDTO {
        try await send("GET", "api/v1/desk/shops/\(shopId)/cards/\(cardId)/events", query: ["page": "1", "pageSize": "100"])
    }

    /// Yalnızca yönetici: sistemdeki tüm damga kartları.
    func allCards() async throws -> [AdminCardDTO] {
        try await send("GET", "api/v1/stampcards")
    }

    // MARK: - İstek altyapısı

    private struct Empty: Encodable {}

    private func send<Response: Decodable>(
        _ method: String,
        _ path: String,
        query: [String: String] = [:]
    ) async throws -> Response {
        try await send(method, path, query: query, body: Optional<Empty>.none)
    }

    private func send<Body: Encodable, Response: Decodable>(
        _ method: String,
        _ path: String,
        query: [String: String] = [:],
        body: Body?
    ) async throws -> Response {
        guard let baseURL,
              var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false) else {
            throw APIError.invalidBaseURL
        }
        if !query.isEmpty {
            components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        guard let url = components.url else { throw APIError.invalidBaseURL }

        var request = URLRequest(url: url, timeoutInterval: 15)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(body)
        } else if method == "POST" {
            request.httpBody = Data()
        }

        let result: (Data, URLResponse)
        do {
            result = try await session.data(for: request)
        } catch let error as URLError {
            switch error.code {
            case .cancelled:
                // Ekran kapandı ya da yenileme yarıda kesildi; kullanıcıya hata gösterilmez.
                throw CancellationError()
            case .notConnectedToInternet, .cannotConnectToHost, .cannotFindHost, .timedOut, .networkConnectionLost:
                throw APIError.offline
            default:
                throw APIError.unknown(error.localizedDescription)
            }
        }

        let (data, response) = result
        guard let http = response as? HTTPURLResponse else {
            throw APIError.unknown("Geçersiz yanıt.")
        }

        guard (200..<300).contains(http.statusCode) else {
            let body = try? Self.decoder.decode(APIErrorBody.self, from: data)
            let message = Self.message(for: body, status: http.statusCode)
            if http.statusCode == 401 {
                throw APIError.unauthorized(message)
            }
            throw APIError.server(code: body?.code ?? "HTTP_\(http.statusCode)", message: message, status: http.statusCode)
        }

        do {
            return try Self.decoder.decode(Response.self, from: data)
        } catch {
            #if DEBUG
            print("Damgio API decode hatası (\(path)):", error)
            #endif
            throw APIError.decoding
        }
    }

    private static func message(for body: APIErrorBody?, status: Int) -> String {
        if let body {
            // Doğrulama hatalarında alan mesajlarını da göster.
            if let details = body.details, !details.isEmpty {
                let fields = details.values.flatMap { $0 }.joined(separator: "\n")
                return "\(body.message)\n\(fields)"
            }
            return body.message
        }
        switch status {
        case 401: return "Oturumun sona erdi. Lütfen yeniden giriş yap."
        case 403: return "Bu işlem için yetkin yok."
        case 404: return "Kayıt bulunamadı."
        default: return "Sunucu hatası (\(status))."
        }
    }

    /// .NET tarihleri 7 haneye kadar kesirli saniye içerir ve bazen saat dilimi eki olmaz.
    /// Kesirli kısım atılır, ek yoksa UTC kabul edilir.
    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]

        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let raw = try container.decode(String.self)

            var text = raw.replacingOccurrences(of: #"\.\d+"#, with: "", options: .regularExpression)
            let hasZone = text.hasSuffix("Z") || text.range(of: #"[+-]\d{2}:\d{2}$"#, options: .regularExpression) != nil
            if !hasZone { text += "Z" }

            if let date = formatter.date(from: text) {
                return date
            }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Tarih okunamadı: \(raw)")
        }
        return decoder
    }()
}

// MARK: - QR içerikleri

enum DamgioQR {
    /// Müşteri kartı QR'ı: "damgio://card/12" → 12. Sadece sayı da kabul edilir.
    static func cardId(from text: String) -> Int? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let prefix = "damgio://card/"
        let number = trimmed.lowercased().hasPrefix(prefix) ? String(trimmed.dropFirst(prefix.count)) : trimmed
        // "https://ornek.com/12" gibi yabancı adresler kart numarası sayılmaz.
        guard let id = Int(number), id > 0 else { return nil }
        return id
    }

    /// İşletme tokmak QR/NFC adresi: ".../s/{slug}/tap?k=..." → (slug, key)
    static func tapTarget(from text: String) -> (slug: String, key: String)? {
        guard let components = URLComponents(string: text.trimmingCharacters(in: .whitespacesAndNewlines)),
              let key = components.queryItems?.first(where: { $0.name == "k" })?.value,
              !key.isEmpty else {
            return nil
        }
        let parts = components.path.split(separator: "/").map(String.init)
        guard let sIndex = parts.firstIndex(of: "s"), sIndex + 1 < parts.count else {
            return nil
        }
        return (parts[sIndex + 1], key)
    }
}
