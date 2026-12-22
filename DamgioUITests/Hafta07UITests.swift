import XCTest

/// 7. hafta akışını simülatörde baştan sona gezer ve her adımda ekran görüntüsü alır.
final class Hafta07UITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
    }

    func testHafta07Akisi() {
        // 1) Müşteri bildirimleri açar ve QR'ı büyütür.
        login(email: "demo@damgio.app", role: "Müşteri")
        tapText("Coffee House")
        waitFor(app.staticTexts["DMG-1001"])
        shot("01-musteri-karti")

        app.buttons["QR'ı büyüt"].tap()
        waitFor(app.buttons["Kapat"])
        shot("02-buyuk-qr")
        app.buttons["Kapat"].tap()

        let toggle = app.switches["Damga ve ödül bildirimleri"].firstMatch
        for _ in 0..<4 where !toggle.isHittable { app.swipeUp() }
        waitFor(toggle)
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        allowNotifications()
        XCTAssertEqual(toggle.value as? String, "1")
        shot("03-bildirim-acik")

        // 2) Kasiyer yanlış kodda hata görür, doğru kodla kartı bulup damga ekler.
        login(email: "kasa@damgio.app", role: "Kasiyer")
        shot("04-kasiyer-paneli")
        tapText("QR / NFC ile Kart Bul")
        find(code: "DMG-9999")
        waitFor(app.staticTexts["Bu koda ait bir sadakat kartı bulunamadı."])
        shot("05-hatali-kod")

        find(code: "DMG-1001")
        waitFor(app.buttons["Damga ekle"])
        app.buttons["Damga ekle"].tap()
        let banner = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Damga eklendi · 4/10")).firstMatch
        print("BANT gorundu: \(banner.waitForExistence(timeout: 5))")
        waitFor(app.staticTexts["4/10"].firstMatch)
        shot("06-damga-eklendi")

        // 3) Mert 9/10: ödül kazanır, onaydan sonra kart sıfırlanır.
        app.navigationBars.buttons.firstMatch.tap()
        find(code: "DMG-1002")
        waitFor(app.staticTexts["9/10"].firstMatch)
        app.buttons["Damga ekle"].tap()
        waitFor(app.staticTexts["10/10"].firstMatch)
        shot("07-odul-kazanildi")

        app.buttons["Ödülü kullan"].firstMatch.tap()
        waitFor(app.staticTexts["Ödül kullanılsın mı?"])
        shot("08-odul-onayi")
        // Aynı adlı iki düğme var; yalnızca onay penceresindeki tıklanabilir.
        let confirm = app.buttons.matching(identifier: "Ödülü kullan").allElementsBoundByIndex
            .first { $0.isHittable }
        XCTAssertNotNil(confirm)
        confirm?.tap()
        waitFor(app.staticTexts["0/10"].firstMatch)
        shot("09-odul-kullanildi")

        // 4) Müşteri geri döndüğünde yeni damgayı görür.
        login(email: "demo@damgio.app", role: "Müşteri")
        tapText("Coffee House")
        waitFor(app.staticTexts["DMG-1001"])
        shot("10-yeni-damga-mesaji")
    }

    // MARK: - Yardımcılar

    private func login(email: String, role: String) {
        app.launch()
        app.buttons["Devam et"].tap()

        let emailField = app.textFields["E-posta adresi"]
        focus(emailField)
        emailField.typeText(email)

        let passwordField = app.secureTextFields["Şifre"]
        focus(passwordField)
        passwordField.typeText("1234\n")

        app.buttons["Devam et"].firstMatch.tap()
        tapText(role)
    }

    private func find(code: String) {
        let field = app.textFields.firstMatch
        focus(field)
        if let old = field.value as? String, old.hasPrefix("DMG-") {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
        }
        field.typeText(code + "\n")
    }

    /// Yavaş makinede ilk dokunuş klavyeyi açmayabilir; odak gelene kadar tekrar dener.
    private func focus(_ field: XCUIElement) {
        waitFor(field)
        let hasFocus = NSPredicate(format: "hasKeyboardFocus == true")
        for _ in 0..<4 {
            field.tap()
            let focused = XCTNSPredicateExpectation(predicate: hasFocus, object: field)
            if XCTWaiter().wait(for: [focused], timeout: 5) == .completed { return }
        }
        XCTFail("Alan odaklanamadı: \(field)")
    }

    private func tapText(_ text: String) {
        let element = app.staticTexts[text].firstMatch
        waitFor(element)
        element.tap()
    }

    private func allowNotifications() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for title in ["Allow", "İzin Ver"] {
            let button = springboard.buttons[title]
            if button.waitForExistence(timeout: 5) {
                button.tap()
                return
            }
        }
    }

    private func waitFor(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 15), "Bulunamadı: \(element)", file: file, line: line)
    }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 1)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
