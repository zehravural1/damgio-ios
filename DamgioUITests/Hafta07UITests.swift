import XCTest

/// 7. hafta akışını simülatörde baştan sona gezer ve her adımda ekran görüntüsü alır.
final class Hafta07UITests: DamgioUITestCase {
    func testHafta07Akisi() {
        // 1) Müşteri bildirimleri açar ve QR'ı büyütür.
        login(email: "demo@damgio.app", role: "Müşteri", reset: true)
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
        let isOn = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == '1'"), object: toggle)
        XCTAssertEqual(XCTWaiter().wait(for: [isOn], timeout: 10), .completed)
        shot("03-bildirim-acik")

        // 2) Kasiyer yanlış kodda hata görür, doğru kodla kartı bulup damga ekler.
        login(email: "kasa@damgio.app", role: "Kasiyer")
        shot("04-kasiyer-paneli")
        openFindCard()
        find(code: "DMG-9999")
        waitFor(app.staticTexts["Bu koda ait bir sadakat kartı bulunamadı."])
        shot("05-hatali-kod")

        find(code: "DMG-1001")
        waitFor(app.buttons["Damga ekle"])
        app.buttons["Damga ekle"].tap()
        waitForBanner("Damga eklendi · 4/10")
        waitForStamps("4/10")
        shot("06-damga-eklendi")

        // 3) Mert 9/10: ödül kazanır, onaydan sonra kart sıfırlanır.
        for _ in 0..<3 where !app.textFields.firstMatch.exists {
            goBack()
            _ = app.textFields.firstMatch.waitForExistence(timeout: 8)
        }
        find(code: "DMG-1002")
        waitForStamps("9/10")
        app.buttons["Damga ekle"].tap()
        waitForStamps("10/10")
        shot("07-odul-kazanildi")

        app.buttons["Ödülü kullan"].firstMatch.tap()
        waitFor(app.staticTexts["Ödül kullanılsın mı?"])
        shot("08-odul-onayi")
        // Aynı adlı iki düğme var; yalnızca onay penceresindeki tıklanabilir.
        let confirm = app.buttons.matching(identifier: "Ödülü kullan").allElementsBoundByIndex
            .first { $0.isHittable }
        XCTAssertNotNil(confirm)
        confirm?.tap()
        waitForStamps("0/10")
        shot("09-odul-kullanildi")

        // 4) Müşteri geri döndüğünde yeni damgayı görür.
        login(email: "demo@damgio.app", role: "Müşteri")
        tapText("Coffee House")
        waitFor(app.staticTexts["DMG-1001"])
        shot("10-yeni-damga-mesaji")
    }
}
