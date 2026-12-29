import XCTest

/// 9. hafta: uygulama gerçek Damgio Portal sunucusuna karşı denenir.
/// Portal http://localhost:5282 adresinde çalışmıyorsa sunucu testleri atlanır.
final class Hafta09UITests: DamgioUITestCase {
    private let portal = URL(string: "http://localhost:5282/api/v1/")!
    private let shopName = "Kadıköy Damgio Cafe"

    // MARK: - Sunucu testleri

    /// Müşteri QR ile damga alır, soğuma kuralına takılır, oturumu yeniden açılışta sürer.
    func testMusteriSunucudanDamgaAlir() throws {
        try deleteAllCards()

        connect(account: "musteri@damgio.com", reset: true)
        waitFor(app.staticTexts["Henüz kartın yok"])
        shot("30-sunucu-kart-yok")

        tapShop()
        waitForBanner("Damga alındı")
        shot("31-sunucu-damga-alindi")

        tapShop()
        waitForBanner("Damga alınamadı")
        shot("32-sunucu-soguma")

        connect(account: nil)
        waitFor(app.staticTexts[shopName])
        tapText(shopName)
        waitForStamps("1/7")
        shot("33-sunucu-kart-detayi")
    }

    /// Kasiyer müşteriyi arar, ödülünü verir; yönetici kartı listede görür.
    func testKasiyerVeYoneticiSunucuda() throws {
        try deleteAllCards()
        try createCard(for: "admin@damgio.com", stamps: 0)
        try createCard(for: "musteri@damgio.com", stamps: 7) // Hedefe ulaşınca ödül oluşur.

        connect(account: "kasiyer@damgio.com", reset: true)
        search("Sistem")
        tapText("Sistem Yöneticisi")
        let stamp = app.buttons["Damga ekle"]
        waitFor(stamp)
        stamp.tap()
        waitForBanner("Damga eklendi")
        waitForStamps("1/7")
        shot("34-sunucu-kasa-damga")
        goBack()

        search("Demo Müşteri")
        tapText("Demo Müşteri")
        let redeem = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Ödülü kullandır'")).firstMatch
        waitFor(redeem)
        redeem.tap()
        waitFor(app.buttons["Ödülü ver"])
        app.buttons["Ödülü ver"].firstMatch.tap()
        waitForBanner("Ödül kullanıldı")
        shot("35-sunucu-odul")

        connect(account: "admin@damgio.com", reset: true)
        tapText("Tüm Kartlar")
        waitFor(app.staticTexts["Demo Müşteri"])
        waitFor(app.staticTexts["Sistem Yöneticisi"])
        shot("36-sunucu-yonetici")
    }

    /// Yanlış adreste uygulama takılmaz, anlaşılır mesaj gösterir.
    func testSunucuyaUlasilamazsa() {
        connect(account: "musteri@damgio.com", reset: true, serverIsDown: true)
        waitFor(app.staticTexts["Sunucuya ulaşılamadı. Portal çalışıyor mu ve adres doğru mu?"])
        shot("37-sunucu-yok")
    }

    /// En büyük yazı boyutlarından birinde ana ekranlar kullanılabilir kalmalı.
    func testBuyukYazi() {
        let large = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]

        login(email: "demo@damgio.app", role: "Müşteri", reset: true, extraArguments: large)
        shot("38-buyuk-yazi-kartlarim")
        tapText("Coffee House")
        waitFor(app.staticTexts["DMG-1001"])
        for _ in 0..<2 { app.swipeUp() }
        shot("39-buyuk-yazi-gecmis")
    }

    // MARK: - Ekran adımları

    /// `account` nil ise kayıtlı oturumla devam edilir.
    private func connect(account: String?, reset: Bool = false, serverIsDown: Bool = false) {
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-bannerSeconds", "20"]
            + (reset ? ["-resetData", "YES"] : [])
            + (serverIsDown ? ["-damgio.api.baseURL", "http://localhost:1"] : [])
        app.launch()

        let start = app.buttons["Sunucuya bağlan"].firstMatch
        waitFor(start)
        for _ in 0..<4 {
            dismissSystemAlerts()
            start.tap()
            if start.waitForNonExistence(timeout: 8) { break }
        }

        guard let account else { return }
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", account)).firstMatch
        waitFor(row)
        for _ in 0..<3 where !row.isHittable { app.swipeUp() }
        row.tap()
        let signIn = app.buttons["Giriş yap"].firstMatch
        waitFor(signIn)
        for _ in 0..<3 where !signIn.isHittable { app.swipeDown() }
        // Yavaş makinede istek zaman aşımına uğrayabilir; giriş ekranı kapanana kadar yeniden dene.
        for _ in 0..<(serverIsDown ? 1 : 4) {
            if signIn.exists && signIn.isHittable { signIn.tap() }
            if serverIsDown || row.waitForNonExistence(timeout: 20) { break }
            dismissSystemAlerts()
        }
        dismissSystemAlerts(timeout: 4)
    }

    /// Simülatörde kamera olmadığı için kasadaki QR'ın adresi elle yazılır.
    private func tapShop() {
        let scan = app.buttons["QR okutup damga al"].firstMatch
        waitFor(scan)
        let field = app.textFields.firstMatch
        for _ in 0..<3 {
            scan.tap()
            if field.waitForExistence(timeout: 8) { break }
        }
        dismissSystemAlerts(timeout: 3)
        focus(field)
        field.typeText("http://localhost:5282/s/kadikoy-damgio-cafe/tap?k=damgio-tokmak-secret-2026\n")
    }

    private func search(_ text: String) {
        let field = app.textFields.firstMatch
        focus(field)
        if let old = field.value as? String, old != field.placeholderValue {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
        }
        field.typeText(text + "\n")
    }

    // MARK: - Test verisi (portal API'si üzerinden)

    private func deleteAllCards() throws {
        for card in try adminCards() {
            _ = try call("DELETE", "stampcards/\(card["id"] as! Int)")
        }
    }

    private func adminCards() throws -> [[String: Any]] {
        try call("GET", "stampcards") as? [[String: Any]] ?? []
    }

    private func createCard(for email: String, stamps: Int) throws {
        let user = try signIn(email)["user"] as? [String: Any]
        let created = try call("POST", "stampcards", ["userId": user?["id"] ?? "", "programId": 1]) as? [String: Any]
        let id = try XCTUnwrap(created?["id"] as? Int)
        if stamps > 0 {
            _ = try call("PUT", "stampcards/\(id)", ["currentStamps": stamps])
        }
    }

    private func signIn(_ email: String) throws -> [String: Any] {
        let passwords = [
            "admin@damgio.com": "Admin123*",
            "musteri@damgio.com": "Musteri123*"
        ]
        let response = try request("POST", "auth/token", ["email": email, "password": passwords[email] ?? ""], token: nil)
        return try XCTUnwrap(response as? [String: Any])
    }

    private func call(_ method: String, _ path: String, _ body: [String: Any]? = nil) throws -> Any? {
        let token = try signIn("admin@damgio.com")["accessToken"] as? String
        return try request(method, path, body, token: token)
    }

    private func request(_ method: String, _ path: String, _ body: [String: Any]?, token: String?) throws -> Any? {
        var request = URLRequest(url: URL(string: path, relativeTo: portal)!, timeoutInterval: 30)
        request.httpMethod = method
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }

        var result: (Data?, URLResponse?, Error?)
        let done = expectation(description: path)
        URLSession.shared.dataTask(with: request) {
            result = ($0, $1, $2)
            done.fulfill()
        }.resume()
        wait(for: [done], timeout: 40)

        if let error = result.2 {
            throw XCTSkip("Portal çalışmıyor: \(error.localizedDescription)")
        }
        let status = (result.1 as? HTTPURLResponse)?.statusCode ?? 0
        XCTAssertTrue((200..<300).contains(status), "\(method) \(path) → \(status)")
        guard let data = result.0, !data.isEmpty else { return nil }
        return try JSONSerialization.jsonObject(with: data)
    }
}
