# Hafta 7 — NFC okuma, QR akışının cilası, bildirim ve geri bildirim

| Plan maddesi | Yapılan | Dosyalar |
|---|---|---|
| NFC okuma (mümkünse) | Kasiyer, NFC etiketindeki `damgio://card/DMG-1001` içeriğini Core NFC ile okur; kart QR'daki servisle bulunur. NFC yoksa buton yerine "NFC bu cihazda kullanılamıyor" yazar. | `Services/NFCCardReader.swift`, `Views/CashierFindCardView.swift` |
| QR akışının cilası | Tarama çerçevesi, fener, yabancı QR uyarısı (ekran kapanmadan taramaya devam eder), kamera izni kapalıysa Ayarlar kısayolu, müşteride tam ekran ve parlak QR. | `Views/QRScannerSheet.swift`, `Views/QRScannerView.swift`, `Views/QRFullScreenView.swift`, `Models/StampCard.swift` |
| Bildirim | Müşteri bildirimi açınca izin istenir. Damga, "son 1 damga", ödül kazanma ve ödül kullanma için yerel bildirim gösterilir. | `Services/NotificationService.swift`, `Views/CustomerCardDetailView.swift`, `DamgioApp.swift` |
| Geri bildirim UX | Uyarı penceresi yerine 3,5 saniyelik bant ve titreşim; ödül kullanmadan önce onay; müşteriye "son bakışından beri N yeni damga" mesajı. | `Views/FeedbackBanner.swift`, `Views/CashierCardDetailView.swift` |

Tarayıcı prototipi: `Preview/dashboard_week7.html`

## Xcode'da yapılacaklar

1. Yeni 5 Swift dosyasını target'a ekle.
2. Target → Info: `NSCameraUsageDescription` ve `NFCReaderUsageDescription` ("Müşteri kartındaki NFC etiketini okumak için kullanılır.").
3. Signing & Capabilities → **Near Field Communication Tag Reading**. Bu yetki ücretli Apple Developer hesabı ister.

## Sınırlar

- NFC simülatörde çalışmaz; NFC destekli iPhone ve NDEF yazılmış etiket gerekir.
- Bildirimler yereldir: işlemin yapıldığı cihazda görünür. Müşterinin ayrı telefonuna göndermek için sunucu ve APNs gerekir.
- Swift kodu henüz Xcode'da derlenip gerçek cihazda denenmedi.
