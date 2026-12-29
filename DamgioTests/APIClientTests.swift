import XCTest
@testable import Damgio

/// Portal API istemcisini sunucu olmadan, sahte yanıtlarla dener.
final class APIClientTests: XCTestCase {
    private func client(token: String? = nil, status: Int = 200, json: String) -> APIClient {
        StubProtocol.status = status
        StubProtocol.body = Data(json.utf8)
        StubProtocol.lastRequest = nil
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubProtocol.self]
        return APIClient(
            token: token,
            baseURL: URL(string: "http://localhost:5282"),
            session: URLSession(configuration: configuration)
        )
    }

    func testKartlarVeTokenBasligi() async throws {
        let api = client(token: "abc", json: """
        [{"cardId":3,"shopId":1,"shopName":"Kafe","shopSlug":"kafe","programId":1,"programName":"P",
          "rewardName":"Kahve","currentStamps":2,"requiredStamps":7,"lifetimeStamps":9,
          "lastStampAt":"2026-12-29T09:15:30.1234567Z","canStampNow":false,"cooldownSeconds":180}]
        """)
        let cards = try await api.myCards()

        XCTAssertEqual(cards.first?.cardId, 3)
        XCTAssertNotNil(cards.first?.lastStampAt)
        XCTAssertEqual(StubProtocol.lastRequest?.value(forHTTPHeaderField: "Authorization"), "Bearer abc")
        XCTAssertEqual(StubProtocol.lastRequest?.url?.path, "/api/v1/me/cards")
    }

    func testSogumaHatasiSunucuMesajiniGosterir() async {
        let api = client(token: "abc", status: 429, json: #"{"code":"COOLDOWN","message":"90 saniye bekleyin."}"#)
        do {
            _ = try await api.deskStamp(shopId: 1, cardId: 2)
            XCTFail("Hata bekleniyordu")
        } catch {
            XCTAssertEqual((error as? APIError)?.code, "COOLDOWN")
            XCTAssertEqual(error.localizedDescription, "90 saniye bekleyin.")
        }
    }

    func testGecersizToken() async {
        let api = client(token: "eski", status: 401, json: "")
        do {
            _ = try await api.me()
            XCTFail("Hata bekleniyordu")
        } catch {
            XCTAssertEqual((error as? APIError)?.code, "UNAUTHENTICATED")
        }
    }

    func testQRIcerikleri() {
        XCTAssertEqual(DamgioQR.cardId(from: "damgio://card/12"), 12)
        XCTAssertEqual(DamgioQR.cardId(from: " 12 "), 12)
        XCTAssertNil(DamgioQR.cardId(from: "https://ornek.com/12"))
        XCTAssertNil(DamgioQR.cardId(from: "DMG-1001"))

        let target = DamgioQR.tapTarget(from: "http://localhost:5282/s/kafe/tap?k=gizli")
        XCTAssertEqual(target?.slug, "kafe")
        XCTAssertEqual(target?.key, "gizli")
        XCTAssertNil(DamgioQR.tapTarget(from: "http://localhost:5282/s/kafe"))
    }

    func testOdulSayisiGecmistenHesaplanir() throws {
        func page(total: Int) throws -> StampEventPageDTO {
            func event(_ id: Int, _ type: String) -> String {
                #"{"id":\#(id),"stampCardId":1,"type":"\#(type)","source":"Manual","typeLabel":"","sourceLabel":"","createdAt":"2026-12-29T09:00:00Z"}"#
            }
            let items = [event(3, "RewardEarned"), event(2, "RewardUsed"), event(1, "RewardEarned")].joined(separator: ",")
            let json = #"{"stampCardId":1,"page":1,"pageSize":100,"totalCount":\#(total),"items":[\#(items)]}"#
            return try APIClient.decoder.decode(StampEventPageDTO.self, from: Data(json.utf8))
        }

        XCTAssertEqual(try page(total: 3).availableRewards, 1)
        XCTAssertNil(try page(total: 250).availableRewards)
    }
}

private final class StubProtocol: URLProtocol {
    static var status = 200
    static var body = Data()
    static var lastRequest: URLRequest?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.lastRequest = request
        let response = HTTPURLResponse(url: request.url!, statusCode: Self.status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Self.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() { }
}
