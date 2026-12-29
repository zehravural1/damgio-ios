import XCTest

/// Arayüz testlerinin ortak giriş, arama ve bekleme adımları.
class DamgioUITestCase: XCTestCase {
    let app = XCUIApplication()

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    /// Hata anındaki ekranı kaydeder (sistem pencereleri dahil).
    override func tearDown() {
        if let testRun, testRun.totalFailureCount > 0 {
            let test = name.split(separator: " ").last.map { $0.replacingOccurrences(of: "]", with: "") } ?? "test"
            shot("90-hata-\(test)")
        }
        super.tearDown()
    }

    // MARK: - Yardımcılar

    /// iOS "Parolayı kaydet" ve kamera izni pencerelerini kapatır; açık kalırlarsa dokunuşları engellerler.
    @discardableResult
    func dismissSystemAlerts(timeout: TimeInterval = 1) -> Bool {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let labels = NSPredicate(format: "label IN %@", [
            "Not Now", "Şimdi Değil", "Don\u{2019}t Allow", "Don't Allow", "İzin Verme"
        ])
        for source in [springboard, app] {
            let button = source.buttons.matching(labels).firstMatch
            if button.waitForExistence(timeout: timeout) {
                button.tap()
                return true
            }
        }
        return false
    }

    func login(email: String, role: String, reset: Bool = false, extraArguments: [String] = []) {
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-bannerSeconds", "20"
        ] + (reset ? ["-resetData", "YES"] : []) + extraArguments
        app.launch()
        // Uygulama yeni açılırken ilk dokunuş boşa gidebilir; giriş ekranı gelene kadar dene.
        let emailField = app.textFields["E-posta adresi"]
        waitFor(app.buttons["Çevrimdışı demo"])
        for _ in 0..<4 {
            app.buttons["Çevrimdışı demo"].firstMatch.tap()
            if emailField.waitForExistence(timeout: 8) { break }
        }
        focus(emailField)
        emailField.typeText(email)

        let passwordField = app.secureTextFields["Şifre"]
        focus(passwordField)
        passwordField.typeText("1234\n")

        // Klavye kapanırken ilk dokunuş boşa gidebilir; rol listesi gelmezse tekrar dene.
        let roleText = app.staticTexts[role].firstMatch
        for _ in 0..<3 {
            app.buttons["Devam et"].firstMatch.tap()
            if roleText.waitForExistence(timeout: 6) { break }
            dismissSystemAlerts()
        }
        dismissSystemAlerts(timeout: 4)
        tapText(role)
    }

    /// Kasiyer panelinden kart bulma ekranını açar; kaçan dokunuşta tekrar dener.
    func openFindCard() {
        let link = app.staticTexts["QR / NFC ile Kart Bul"].firstMatch
        waitFor(link)
        for _ in 0..<3 {
            link.tap()
            if app.textFields.firstMatch.waitForExistence(timeout: 8) { return }
        }
        XCTFail("Kart bulma ekranı açılmadı")
    }

    func find(code: String) {
        let field = app.textFields.firstMatch
        focus(field)
        if let old = field.value as? String, old.hasPrefix("DMG-") {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
        }
        field.typeText(code + "\n")
    }

    /// Yavaş makinede ilk dokunuş klavyeyi açmayabilir; odak gelene kadar tekrar dener.
    func focus(_ field: XCUIElement) {
        waitFor(field)
        let hasFocus = NSPredicate(format: "hasKeyboardFocus == true")
        for _ in 0..<4 {
            field.tap()
            let focused = XCTNSPredicateExpectation(predicate: hasFocus, object: field)
            if XCTWaiter().wait(for: [focused], timeout: 5) == .completed { return }
            dismissSystemAlerts()
        }
        XCTFail("Alan odaklanamadı: \(field)")
    }

    func tapText(_ text: String) {
        let element = app.staticTexts[text].firstMatch
        waitFor(element)
        if !element.isHittable { dismissSystemAlerts() }
        element.tap()
    }

    func allowNotifications() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for title in ["Allow", "İzin Ver"] {
            let button = springboard.buttons[title]
            if button.waitForExistence(timeout: 5) {
                button.tap()
                return
            }
        }
    }

    func waitFor(_ element: XCUIElement, timeout: TimeInterval = 30, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "Bulunamadı: \(element)", file: file, line: line)
    }

    func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 1)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// StampProgressView tek erişilebilirlik öğesidir; damga sayısı değerinde okunur.
    func waitForStamps(_ text: String) {
        waitFor(app.descendants(matching: .any)
            .matching(NSPredicate(format: "value == %@", "\(text) damga")).firstMatch)
    }

    func waitForBanner(_ title: String) {
        waitFor(app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch)
    }

    func goBack() {
        app.navigationBars.buttons.firstMatch.tap()
    }
}
