import XCTest

/// 8. hafta: müşteri + kasiyer + işletme sahibi uçtan uca ve erişilebilirlik denetimi.
final class Hafta08UITests: DamgioUITestCase {
    /// Kasiyerin eklediği damga müşteride ve işletme sahibinin geçmişinde görünmeli.
    func testUctanUcaUcRol() {
        login(email: "kasa@damgio.app", role: "Kasiyer", reset: true)
        tapText("QR / NFC ile Kart Bul")
        find(code: "DMG-1001")
        waitFor(app.buttons["Damga ekle"])
        app.buttons["Damga ekle"].tap()
        waitForStamps("4/10")
        shot("20-kasiyer-damga")

        login(email: "demo@damgio.app", role: "Müşteri")
        tapText("Coffee House")
        waitForStamps("4/10")
        shot("21-musteri-gordu")

        login(email: "sahip@damgio.app", role: "İşletme Sahibi")
        tapText("İşlem Geçmişi")
        // Satır tek öğe olarak okunur: tür, müşteri, kasiyer, saat ve damga sayısı.
        waitFor(app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", "Zehra", "4/10")).firstMatch)
        shot("22-yonetici-gecmis")
        goBack()

        // Yeni işletme ekle.
        tapText("İşletmeler")
        app.buttons["İşletme ekle"].tap()
        focus(app.textFields["İşletme adı"])
        app.textFields["İşletme adı"].typeText("Kampus Kafe")
        focus(app.textFields["Adres"])
        app.textFields["Adres"].typeText("Ankara")
        app.buttons["İşletmeyi Kaydet"].tap()
        waitFor(app.staticTexts["Kampus Kafe"])
        shot("23-yeni-isletme")
        goBack()

        tapText("Kasiyer Yetkileri")
        waitFor(app.staticTexts["Can (Stajyer)"])
        shot("24-kasiyer-yetkileri")
    }

    /// Stajyer damga ekler ama ödül kullandıramaz; kayıtsız e-posta panele giremez.
    func testYetkiSinirlari() {
        login(email: "stajyer@damgio.app", role: "Kasiyer", reset: true)
        waitFor(app.staticTexts["İşlem Geçmişi (yetkin yok)"])
        tapText("QR / NFC ile Kart Bul")
        find(code: "DMG-1002")
        waitFor(app.buttons["Damga ekle"])
        app.buttons["Damga ekle"].tap()
        waitForStamps("10/10")
        XCTAssertFalse(app.buttons["Ödülü kullan"].exists)
        shot("25-stajyer-kilitli")

        login(email: "yabanci@damgio.app", role: "Kasiyer")
        waitFor(app.staticTexts["Kasiyer yetkin yok"])
        shot("26-yetkisiz-giris")
    }

    /// Apple'ın erişilebilirlik denetimi. Etiketsiz öğe testi düşürür, diğer bulgular raporlanır.
    func testErisilebilirlikDenetimi() throws {
        continueAfterFailure = true

        app.launchArguments = ["-AppleLanguages", "(tr)"]
        app.launch()
        waitFor(app.buttons["Devam et"])
        _ = app.wait(for: .runningForeground, timeout: 15)
        try audit("Karşılama")

        login(email: "demo@damgio.app", role: "Müşteri", reset: true)
        tapText("Coffee House")
        waitFor(app.staticTexts["DMG-1001"])
        try audit("Müşteri kartı")

        login(email: "kasa@damgio.app", role: "Kasiyer")
        waitFor(app.staticTexts["Ayşe (Kasa)"])
        try audit("Kasiyer paneli")
        tapText("QR / NFC ile Kart Bul")
        find(code: "DMG-1002")
        waitFor(app.buttons["Damga ekle"])
        try audit("Kasiyer kart detayı")
    }

    private func audit(_ screen: String) throws {
        try app.performAccessibilityAudit { issue in
            print("DENETIM \(screen) | \(issue.compactDescription) | \(issue.element?.label ?? "-")")
            // false dönmek bulguyu test hatası sayar.
            return issue.auditType != .sufficientElementDescription
        }
        print("DENETIM \(screen) | tamamlandi")
    }
}
