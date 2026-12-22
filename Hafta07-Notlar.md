# Hafta 7 — NFC okuma, QR akışının cilası, bildirim ve geri bildirim

| Plan maddesi | Yapılan | Dosyalar |
|---|---|---|
| NFC okuma (mümkünse) | Kasiyer, NFC etiketindeki `damgio://card/DMG-1001` içeriğini Core NFC ile okur; kart QR'daki servisle bulunur. NFC yoksa buton yerine "NFC bu cihazda kullanılamıyor" yazar. | `Services/NFCCardReader.swift`, `Views/CashierFindCardView.swift` |
| QR akışının cilası | Tarama çerçevesi, fener, yabancı QR uyarısı (ekran kapanmadan taramaya devam eder), kamera izni kapalıysa Ayarlar kısayolu, müşteride tam ekran ve parlak QR. | `Views/QRScannerSheet.swift`, `Views/QRScannerView.swift`, `Views/QRFullScreenView.swift`, `Models/StampCard.swift` |
| Bildirim | Müşteri bildirimi açınca izin istenir. Damga, "son 1 damga", ödül kazanma ve ödül kullanma için yerel bildirim gösterilir. | `Services/NotificationService.swift`, `Views/CustomerCardDetailView.swift`, `DamgioApp.swift` |
| Geri bildirim UX | Uyarı penceresi yerine 3,5 saniyelik bant ve titreşim; ödül kullanmadan önce onay; müşteriye "son bakışından beri N yeni damga" mesajı. | `Views/FeedbackBanner.swift`, `Views/CashierCardDetailView.swift` |

Tarayıcı prototipi: `Preview/dashboard_week7.html`

## Çalıştırma

- **Mac'te:** `Damgio.xcodeproj` dosyasını Xcode 15 veya üstüyle aç, bir iPhone simülatörü seç, Run'a bas. Kamera izni açıklaması projede tanımlı.
- **Gerçek iPhone'da:** Target → Signing & Capabilities → Team bölümünde kendi Apple hesabını seç.
- **Mac olmadan:** Her push'ta GitHub Actions uygulamayı derler, `DamgioUITests` akışını simülatörde çalıştırır. Actions çıktısındaki `Damgio-simulator.zip` Appetize'a yüklenebilir.
- Yeni Swift dosyası eklenince `python Tools/proje_olustur.py` proje dosyasını günceller.

NFC'yi açmak için: Signing & Capabilities → **Near Field Communication Tag Reading** (ücretli Apple Developer hesabı ister) ve Info → `NFCReaderUsageDescription`. İkisi eklenmediği sürece uygulama "NFC bu cihazda kullanılamıyor" gösterir.

## Sınırlar

- NFC ve kamera simülatörde çalışmaz; kart kodu elle girilir.
- Bildirimler yereldir: işlemin yapıldığı cihazda görünür. Müşterinin ayrı telefonuna göndermek için sunucu ve APNs gerekir.
- NFC ve kamerayla QR okuma gerçek cihazda henüz denenmedi.
