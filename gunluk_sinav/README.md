# Günlük İngilizce Sınavı (Flutter)

TOEFL 400 kelime + gramer soruları ile günlük sınav uygulaması.
Kullanıcı girişi ve tüm veriler cihazdaki **SQLite** veritabanında (sqflite) tutulur.

## Kurulum
```bash
cd gunluk_sinav
flutter create . --platforms=android,ios   # android/ ve ios/ klasörlerini üretir, lib/ dokunulmaz
flutter pub get
flutter run
```
Gereken: Flutter 3.27 veya üstü. sqflite yalnızca Android/iOS/macOS'ta çalışır (web ve Windows/Linux masaüstünde çalışmaz).

## Yapı
```
lib/
  main.dart                 uygulama, tema, giriş kontrolü
  colors.dart               renkler
  data/content.dart         assets/data.json -> 400 kelime, 118 gramer sorusu
  data/db.dart              SQLite: users, progress, history, session tabloları
  logic/app_state.dart      oturumdaki kullanıcı + ilerleme (ChangeNotifier)
  logic/quiz.dart           soru üretimi, günlük sınav, tekrar önceliği
  screens/login_screen.dart giriş / kayıt
  screens/home_shell.dart   Bugün, Kelime, Gramer, Liste sekmeleri
  screens/quiz_screen.dart  soru ekranı, sonuç ekranı, sesli okuma
```

## Veritabanı
| Tablo | Ne tutar |
|---|---|
| users | kullanıcı adı (benzersiz, büyük/küçük harf duyarsız), görünen ad, tuzlu parola özeti |
| progress | kullanıcı başına her sorunun Leitner kutusu, tekrar günü, doğru/yanlış sayısı |
| history | kullanıcı başına günlük sınav puanları |
| session | açık oturum (uygulama yeniden açılınca otomatik giriş) |

Parolalar düz metin saklanmaz: rastgele tuz + 10.000 tur SHA-256.
Hesap silinince ilerleme ve geçmiş de silinir (ON DELETE CASCADE).

## Tekrar sistemi
Doğru cevapta soru bir üst kutuya geçer ve 1, 2, 4, 8, 16, 32 gün sonra tekrar gelir; yanlışta kutu 0'a döner.
Günlük sınav (10 kelime + 5 gramer) önce zamanı gelmiş, sonra hiç görülmemiş soruları seçer; aynı gün içinde aynı kullanıcıya aynı set gelir.

## İçerik
Kelime listesi "400 Must-Have Words for the TOEFL", gramer konu sırası ODTÜ "Practice Your Grammar 1" esas alınarak hazırlandı; tanımlar, Türkçe karşılıklar ve sorular uygulama için yeniden yazıldı.
