import SwiftData
import XCTest
@testable import Damgio

/// Damga kurallarını arayüz açmadan, bellekteki geçici veritabanında dener.
@MainActor
final class StampCardServiceTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext { container.mainContext }
    private var shop: Shop!
    private var program: Program!

    override func setUp() async throws {
        container = try ModelContainer(
            for: Shop.self, Program.self, StampCard.self, StampEvent.self, ShopMember.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        shop = Shop(name: "Test Kafe", address: "Ankara")
        program = Program(name: "Test", requiredStamps: 3, reward: "Kahve", shop: shop)
        context.insert(shop)
        context.insert(program)
        try context.save()
    }

    private func makeCard(stamps: Int = 0, code: String = "DMG-TEST") -> StampCard {
        let card = StampCard(customerName: "Deneme", stampCount: stamps, program: program, cardCode: code)
        context.insert(card)
        return card
    }

    func testOdulDongusu() throws {
        let card = makeCard()
        for _ in 1...3 { try StampCardService.addStamp(to: card, context: context) }

        XCTAssertEqual(card.availableRewards, 1)
        XCTAssertThrowsError(try StampCardService.addStamp(to: card, context: context))

        try StampCardService.redeemReward(for: card, context: context)
        XCTAssertEqual(card.stampCount, 0)
        XCTAssertEqual(card.availableRewards, 0)
        XCTAssertEqual(card.lifetimeStamps, 3)
        XCTAssertEqual(card.events.count, 4)
    }

    func testOdulYokkenKullanilamaz() {
        let card = makeCard(stamps: 2)
        XCTAssertThrowsError(try StampCardService.redeemReward(for: card, context: context))
    }

    func testYetkisizVePasifKasiyer() {
        let card = makeCard()
        let limited = ShopMember(name: "A", email: "a@x.com", canAddStamp: false, shop: shop)
        let passive = ShopMember(name: "B", email: "b@x.com", isActive: false, shop: shop)
        context.insert(limited)
        context.insert(passive)

        XCTAssertThrowsError(try StampCardService.addStamp(to: card, by: limited, context: context))
        XCTAssertThrowsError(try StampCardService.addStamp(to: card, by: passive, context: context))
        XCTAssertEqual(card.stampCount, 0)
    }

    func testBaskaSubeninKarti() throws {
        _ = makeCard()
        let other = Shop(name: "Diğer", address: "İzmir")
        let member = ShopMember(name: "C", email: "c@x.com", shop: other)
        context.insert(other)
        context.insert(member)
        try context.save()

        XCTAssertThrowsError(try StampCardService.findCard(code: "DMG-TEST", for: member, context: context))
    }

    /// 8. haftada bulunan hata: hedef düşürülünce kart kilitleniyordu.
    func testHedefDusunceKartKilitlenmez() throws {
        let card = makeCard(stamps: 2)
        program.requiredStamps = 2
        try StampCardService.applyRequirementChange(for: program, context: context)

        XCTAssertEqual(card.availableRewards, 1)
        try StampCardService.redeemReward(for: card, context: context)
        XCTAssertEqual(card.stampCount, 0)
    }

    func testKodTanima() {
        XCTAssertEqual(StampCard.scannedCode(from: "damgio://card/DMG-1001"), "DMG-1001")
        XCTAssertEqual(StampCard.scannedCode(from: " dmg-1001 "), "DMG-1001")
        XCTAssertNil(StampCard.scannedCode(from: "https://ornek.com/DMG-1001"))
        XCTAssertNil(StampCard.scannedCode(from: "merhaba"))
    }

    func testBildirimMetni() {
        XCTAssertEqual(NotificationService.message(stampCount: 9, requiredStamps: 10, reward: "Kahve").title, "Son 1 damga!")
        XCTAssertEqual(NotificationService.message(stampCount: 10, requiredStamps: 10, reward: "Kahve").title, "Ödül kazandın 🎉")
    }

    // MARK: - Performans

    func testBinKarttaArama() throws {
        for index in 0..<1000 { _ = makeCard(code: "DMG-\(10_000 + index)") }
        try context.save()

        let start = Date()
        for index in stride(from: 0, to: 1000, by: 20) {
            _ = try StampCardService.findCard(code: "DMG-\(10_000 + index)", context: context)
        }
        let average = Date().timeIntervalSince(start) / 50 * 1000
        print(String(format: "OLCUM 1000 kartta ortalama arama: %.2f ms", average))
        XCTAssertLessThan(average, 200)
    }

    func testQROnbellek() {
        func milliseconds(_ work: () -> Void) -> Double {
            let start = Date()
            work()
            return Date().timeIntervalSince(start) * 1000
        }

        let text = "damgio://card/\(UUID().uuidString)"
        _ = QRCodeGenerator.image(for: "isinma")
        let first = milliseconds { _ = QRCodeGenerator.image(for: text) }
        let second = milliseconds { _ = QRCodeGenerator.image(for: text) }
        print(String(format: "OLCUM QR ilk uretim: %.2f ms, onbellekten: %.3f ms", first, second))

        XCTAssertTrue(QRCodeGenerator.image(for: text) === QRCodeGenerator.image(for: text))
    }
}
