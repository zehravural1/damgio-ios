# Damgio — Dijital Damga Kartı

Damgio, kafe ve benzeri işletmeler için geliştirilen NFC/QR tabanlı dijital sadakat kartı uygulamasıdır.

## Proje Amacı

Kâğıt damga kartlarını dijital ortama taşıyarak müşterilerin damgalarını ve ödüllerini kolayca takip etmelerini sağlamak.

## Hedef Kullanıcılar

- **Customer:** Dijital kartlarını ve ödüllerini görüntüler.
- **Cashier:** Müşterilere damga ekler ve ödül kullanımını yönetir.
- **Admin:** İşletme ve sadakat programlarını yönetir.

## Planlanan Teknolojiler

- Swift
- SwiftUI
- Core Data veya SwiftData
- QR kod okuma
- Mümkün olması hâlinde NFC desteği

## Geliştirme Durumu

| Hafta | Durum |
|---|---|
| 1 | Xcode projesi, SwiftUI iskelet, rol modeli ✅ |
| 2 | SwiftData modeli (Shop, Program, StampCard), örnek veri ✅ |
| 3 | Giriş ekranı, Admin paneli, Shop/Program ekleme-düzenleme ✅ |
| 4 | Müşteri kart cüzdanı, damga ekleme, ödül döngüsü ✅ |
| 6 | StampEvent geçmişi, kasiyer yetki ekranları, QR ile kart bulma ✅ — ayrıntılar: [Hafta06-Notlar.md](Hafta06-Notlar.md) |
| 7 | NFC okuma/yazma, QR akışının cilası (çerçeve, fener, hatalı QR uyarısı, son okutulanlar), bildirimler, geri bildirim UX (banner, geri al, onay) ✅ — ayrıntılar: [Hafta07-Notlar.md](Hafta07-Notlar.md) |
| 8 | Damgio Portal API entegrasyonu: JWT giriş (Keychain), müşteri kartları ve geçmişi, QR ile damga alma, kasiyer damga/ödül işlemleri ✅ — ayrıntılar: [Hafta08-Notlar.md](Hafta08-Notlar.md) |

### Demo hesapları

Sunucu modu (Hafta 8, portal seed): `musteri@damgio.com` / `Musteri123*`, `kasiyer@damgio.com` / `Kasiyer123*`, `admin@damgio.com` / `Admin123*`. Kurulum: [Hafta08-Notlar.md](Hafta08-Notlar.md).

Çevrimdışı demo:


- Müşteri: `demo@damgio.app`
- Kasiyer (tüm yetkiler): `kasa@damgio.app`
- Kasiyer (sadece damga): `stajyer@damgio.app`
- İşletme Sahibi: herhangi bir e-posta

Kamera ile QR okuma için target ayarlarına `NSCameraUsageDescription` eklenmelidir.
NFC için `NFCReaderUsageDescription` ve "Near Field Communication Tag Reading" yeteneği gerekir (ücretli geliştirici hesabı; yoksa NFC düğmeleri pasif kalır).

### Proje kaynakları

