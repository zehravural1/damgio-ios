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
| 7 | NFC okuma, QR akışının cilası, bildirim ve geri bildirim ✅ (simülatörde test edildi) — ayrıntılar: [Hafta07-Notlar.md](Hafta07-Notlar.md) |
| 8 | Uçtan uca test (müşteri + kasiyer + admin), erişilebilirlik, performans ✅ — ayrıntılar: [Hafta08-Notlar.md](Hafta08-Notlar.md) |
| 9 | Damgio Portal API entegrasyonu, yönetici kart listesi, kontrast ve büyük yazı, uygulama ikonu ✅ — ayrıntılar: [Hafta09-Notlar.md](Hafta09-Notlar.md) |

### Demo hesapları

Çevrimdışı demo:

- Müşteri: `demo@damgio.app`
- Kasiyer (tüm yetkiler): `kasa@damgio.app`
- Kasiyer (sadece damga): `stajyer@damgio.app`
- İşletme Sahibi: herhangi bir e-posta

Sunucu modu: giriş ekranındaki demo hesaplara dokun. Portalın çalışıyor olması gerekir ([kurulum](Hafta09-Notlar.md#çalıştırma)).

### Çalıştırma

`Damgio.xcodeproj` dosyasını Xcode 15 veya üstüyle aç, bir iPhone simülatörü seç ve Run'a bas. Kamera izni açıklaması projede tanımlıdır.

### Proje kaynakları

