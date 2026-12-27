# Proje Kuralları (AGENTS.md)

## Amaç ve Yığın
- Telefon, tablet ve Windows PC tarayıcılarında çalışan 3B roket kalkış ve uçuş simülatörü.
- Yığın: TypeScript, Vite, Three.js (WebGL2). Tüm paket ve addon sürümlerini `package.json` içinde sabit tut.
- Üç cihaz uyumu: Responsive canvas, mobilde `devicePixelRatio` üst sınırı, PC için klavye/fare ve mobil/tablet için dokunmatik kontroller aynı girdi katmanına bağlansın.
- Görünür hata bildirimi: Mobilde DevTools olmadığı için çalışma zamanı ve WebGL hatalarını ekranda kısa, kapatılabilir bir hata kutusuyla göster.

## Fizik ve Kod Hijyeni
- SI birimleri (`m`, `kg`, `s`, `N`) ve sabit zaman adımlı (`fixed timestep`, `dt` clamp'li) fizik kullan; `NaN`/`Infinity` koruması ekle.
- En basit çalışan çözümü yaz; istenmeyen soyutlama, erken refactoring ve kapsam dışı özellik ekleme.
- Kod temizliği: Kullanılmayan import/değişken, ölü kod, yorum satırına alınmış eski blok, geçici test artığı ve placeholder bırakma. Bir mantığı değiştirirken eskisini sil.

## Kota, Plan ve Doğrulama Disiplini
- Kapsam ve aşama sırası `PLAN.md`, güncel durum ve kararlar `MEMORY.md` dosyasındadır. Göreve başlamadan önce yalnızca bu dosyaları ve ilgili kaynak dosyaları oku.
- Belirsiz veya mimariyi etkileyen eksik karar varsa kod yazmadan önce en fazla 3 kısa soru sor.
- Her görevde yalnızca tek bir küçük adım yap ve ilgisiz çalışan dosyaları değiştirme.
- Değişiklikten sonra `npm run build` (ve varsa testleri) çalıştır. Çıktıda kısaca yaz: (1) Değişen dosyalar, (2) Çalıştırılan kontrol, (3) Cihazda nasıl test edilir, (4) Bilinen sınırlar.
- Bir sorun 2 denemede çözülemiyorsa yama üstüne yama ekleme; durumu `MEMORY.md` için özetle ve yeni temiz görev öner.
