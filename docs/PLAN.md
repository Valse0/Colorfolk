# Colorfolk: oyun planı ve kurallar (v0.1)

**Hazırlayan:** Claude · **Durum:** Planlama. Oyun kodu henüz yok.
**Gerekçeler ve diğer görüşlerin değerlendirmesi:** [CLAUDE_GORUSU.md](CLAUDE_GORUSU.md)

## 1. Tek cümle

Rengi solmuş bir mahallenin çevresindeki yolda yürüyen renkli insanlar evlerine girer, her giren bir pencereyi yakar ve mahalle canlanır.

Temel: [Tint Town](https://github.com/Valse0/Tint-Town). Aynı döngü yol ve aynı bulmaca omurgası.

| | Tint Town | Colorfolk |
|---|---|---|
| Yol | Döngü | Döngü (aynı) |
| Gezen | Araba + boya miktarı | Renkli insan grubu; her kişi 1 birim |
| Ortası | Tek hücreli binalar | 1-4 hücreli, farklı şekilli evler |
| Izgara | 8×8 - 22×22 | 6×6 - 10×10 |
| Bank (cep) | 5 | 4 (jokerle 5) |
| Bölüm ödülü | Resim / kartpostal | Canlanan mahalle |

## 2. Karar verilen kurallar

1. **Amaç:** mahalledeki bütün evleri doldurmak.
2. Her evin tek rengi vardır. Boş ev soluk görünür; istediği rengi çatısı ve sembolü gösterir.
3. Meydanda **3 sıra** vardır. Yalnızca öndeki grup gönderilir. Banktaki gruplar da tekrar gönderilebilir.
4. Bir grup tek renklidir ve **2-8 kişidir**. Ekranda kaç kişi görüyorsan o kadar birimdir.
5. Gönderilen grup yolda **bir tur** atar.
6. Grup her görüş noktasından içeri dik bakar. Gördüğü **ilk dolmamış ev** kendi rengindeyse bir kişi ayrılıp o eve girer. Değilse kimse girmez; o evin arkasına bakılmaz.
7. Ev, hücre sayısı kadar kişi alır. **Tamamen dolana kadar bütün hücreleriyle arkasını kapatır.** Dolunca kemeri açılır ve görüş içinden geçer.
8. Boş arsa ve bahçe görüşü kapatmaz.
9. Grubun herkesi yerleşirse grup biter. Kalanlar turu tamamlayıp **banka** oturur.
10. Bankta **4 yer** vardır. Yoldaki her grubun bankta yeri ayrılıdır; boş yer yoksa sıradan yeni grup çıkamaz.
11. **Kaybetme:** bank dolu, yol boş ve banktaki hiçbir grup kimseyi yerleştiremiyor.
12. Her renkte toplam kişi sayısı, o renkteki toplam ev hücresine eşittir.
13. **Yıldız:** bankta aynı anda en çok 0-1 grup beklediyse 3, 2-3 grup ise 2, daha çoksa 1.
14. Zamanlayıcı ve can sistemi yoktur.

Yoldaki gruplar için mantık sırası yol sırasıdır: öndeki grup önce bakar.

### Ev şekilleri

| Ev | Şekil | Kişi |
|----|-------|------|
| Kulübe | 1×1 | 1 |
| İkiz ev | 1×2 | 2 |
| Sıra ev | 1×3 | 3 |
| Köşe ev | L (3 hücre) | 3 |
| Konak | 2×2 | 4 |

Şekiller döndürülebilir. Kapasite için sayı yazılmaz: **karanlık pencere sayısı = beklenen kişi sayısı**.

### Jokerler

| Joker | Etki |
|-------|------|
| Ek Bank | O bölümde +1 yer (bir kez) |
| Çağır | Sıranın arkasındaki görünen gruplardan birini gönder |
| Parti | Banktaki bir grup, kendi rengindeki evlere en içten başlayarak girer |
| Gözcü | Bir grubu basılı tutunca hangi evlere gireceğini gösterir (ilk 3 bölümde bedava) |

### Sonradan açılan mekanikler (her biri tek başına, sırayla)

| Bölüm | Mekanik | Kural |
|-------|---------|-------|
| 11+ | Kapılı ev | Yalnızca kapının baktığı kenardan girilir; diğer kenarlardan sadece görüşü kapatır |
| 21+ | El ele gruplar | Yan yana iki sıranın önündeki iki grup birlikte çıkar; bankta 2 boş yer ister |
| 31+ | Kapüşonlu grup | Rengi sıranın önüne gelince belli olur |

Dikkat: iki kapılı ev birbirinin tek kapısını kapatırsa bölüm çözülemez. Her bölüm çözücüden geçmek zorundadır.

### Kural denemesi

[`sim/`](sim/) içindeki küçük betikler oyun kodu değildir. Kural 7'yi Tint Town tarzı "hücre hücre açılma" ile karşılaştırır. Gruplar tek tek döndürülür ve bölüm sırası elle ayarlanmaz, bu yüzden sayılar yalnızca kıyas içindir.

| Şehir | Izgara / bank / en büyük grup | Hücre hücre | Bütün ev |
|-------|------------------------------|-------------|----------|
| Katmanlı | 8×8 / 5 / 6 | %98 | %97 |
| Katmanlı | 8×8 / 4 / 6 | %93 | %91 |
| Katmanlı | 10×10 / 4 / 6 | %79 | %79 |

(Yüzde: uygun hamleler arasından rastgele seçen oyuncunun kazanma oranı.)

- Denenen bütün şehirlerde çözüm bulundu (rastgele renkli 1440, katmanlı 720 deneme).
- Bütün ev kuralı zorluğu belirgin değiştirmiyor. Seçilme nedeni okunabilirlik ve "ev tamamlandı" hissi.
- Küçük ızgara kendiliğinden kolay. Bank 4'e indirildi; asıl zorluk bölüm tasarımı ve sıra aramasıyla verilmeli.

### Zorluk hedefi (ilk denemede kazanma)

Tint Town'daki hedefler korunur: 1-3. bölüm %90+, 4-10 %40-70, 11 ve sonrası %20-50. "Hızlı hızlı dokunan bot" testi ilk günden kurulur.

## 3. Karakterler

Referans: parlak, tek renk, yuvarlak başlı oyuncak insanlar. Colorfolk kendi siluetini çizer; başka oyunun modeli alınmaz.

- **Boy:** referansa göre yaklaşık 1,4 kat boy, 1,15 kat en. Düz 1,5 kat sürümü de yan yana denenir.
- **Biçim:** damla / fasulye gövde, ayrı yuvarlak baş, iki nokta göz, küçük ayaklar.
- **Ayırt etme:** her renge bir başlık (ponpon, kep, yaprak, bere, anten). Aynı sembol evde de bulunur; renk körü oyuncu da oynar.
- **Maliyet:** karakter başına en çok ~700 üçgen, tek ortak model, renk kopya başına verilir.
- **Hareket:** zıplayarak yürüme ve ezilip uzama kodla yapılır; iskelet animasyonu gerekmez.
- **Anlar:** gruptan ayrılma, kapıda el sallama, pencerede belirme, bankta oturup bekleme.
- **Kalabalık sınırı:** yolda en çok 4 grup × 8 kişi = 32 kişi, çift sıra yürürler.

## 4. Görünüm

- Dikey ekran. Düz (ortografik) kamera, yaklaşık 60° eğim.
- Ev yüksekliği en çok 1 hücre: yüksek ev arkadaki yolu ve insanları saklar.
- Başlangıç soluk, biten canlı. Dolan ev bir kez zıplar, kemeri açılır.
- Bölüm sonu: kamera geri çekilir, pencereler yanar, çamaşır, çiçek ve el sallayanlar görünür. Bu sahne albüme fotoğraf olarak girer.
- 10×10 ızgara resim çizmeye yetmez; Tint Town'ın "gizli resim" ödülü taşınmaz.

## 5. Teknik

| Araç | Görevi |
|------|--------|
| **Godot 4.7 (kararlı), GDScript** | Oyunun kendisi; Android APK ve web çıktısı |
| **Blender** | Karakter, ev, yol modelleri (betikle üretilir, glTF olarak aktarılır) |
| **three.js** | Oyunda kullanılmaz. Yalnızca Godot web çıktısı telefonda yetersiz kalırsa yedek plan |

- Oyun mantığı çizimden ayrı ve testlidir (Tint Town'daki `game.rs` / `solver.rs` düzeni). Sonuç anında hesaplanır, animasyon arkadan yetişir.
- Bölümler veri dosyasıdır; her biri çözücü ve bot testinden geçer.
- Kalabalık `MultiMeshInstance3D` ile çizilir.
- Godot 4.8 şu an sürüm adayı; kararlı çıkmadan geçilmez.

## 6. Referans oyunu inceleme (APK)

Amaç **ölçmek ve öğrenmek**; kopyalamak değil.

**Gerekenler:** oyunun adı ve Android APK'sı (kendi cihazından alınmış), mümkünse 30-60 saniyelik ekran kaydı.

**Cevap aranan sorular**

1. Karakterde kaç üçgen var, iskelet var mı?
2. Yürüme ve binme animasyonu nasıl yapılmış, kaç saniye sürüyor?
3. Parlak oyuncak görünümü hangi malzeme yöntemiyle verilmiş?
4. Kalabalık nasıl çiziliyor?
5. Bölüm verisinde zorluk nasıl kuruluyor?
6. Dokunma geri bildirimi, ses ve titreşim zamanlaması nasıl?

**Araçlar**

| Araç | Kullanım |
|------|----------|
| [REA](https://github.com/morluto/rea) (`rea-agents`) | **Seçilen.** APK'nın Java katmanını JADX ile statik inceler |
| [UnityPy](https://pypi.org/project/UnityPy/) | Oyun Unity ise model, doku ve animasyon sayılarını ölçmek için |
| Ekran kaydı kare analizi | APK gerektirmez; hareket ve zamanlama için en hızlı yol |
| [Craft Anything](https://github.com/storytold/craft-anything) | Kullanılacaksa yalnızca varsayılan "clean room" kipinde. Asıl işi hedefin bir benzerini yeniden kurmaktır |

Araçların hiçbiri henüz bu projede çalıştırılmadı. Referans oyunun Unity olup olmadığı bilinmiyor.

**Değişmez sınırlar**

- Bu repo **herkese açık**: APK ve içinden çıkan hiçbir dosya buraya konmaz.
- Model, doku, ses, kod, isim ve bölüm kopyalanmaz. Repoya yalnızca kendi notlarımız ve sayılar girer.
- Oyunların kullanım şartları çoğu zaman tersine mühendisliği yasaklar; APK incelemesinden önce şartlara bakılır. (Bu hukuki görüş değildir.)

Çıktı: `docs/REFERANS_NOTLARI.md`.

## 7. Aşamalar

| Aşama | İş | Geçiş ölçütü |
|-------|----|--------------|
| **M0 Görünüm denemesi** | Blender'da 2-3 karakter ve 5 ev; Godot'ta sabit sahne; 32 kişilik yürüyüş | Telefonda karakter ve ev rengi net; akıcı; web çıktısı hedef telefonda açılıyor |
| **M1 Kural çekirdeği** | Mantık, testler, çözücü, bot testi | 10 bölüm çözülebilir ve zorluk hedefinde |
| **M2 Oynanabilir dilim** | 5 bölüm, 3 renk, 5 ev şekli, animasyon, ses | Yardım almayan 5 kişiden 4'ü kuralı anlıyor ve tekrar oynamak istiyor |
| **M3 İçerik** | 30 bölüm, kapılı ev, albüm, kayıt, diller | Bölüm başı deneme sayıları hedefte |
| **M4 Yayın** | itch.io web + APK; sonra reklam ve mağaza | Gerçek cihazlarda çökmeden çalışıyor |

M2 geçilmeden mağaza, para sistemi ve ek mod yapılmaz.

## 8. Açık konular

1. **Gemini görüşü repoda yok.** `docs/` altında yalnızca ChatGPT belgesi vardı. Eklenince bu plan yeniden karşılaştırılır.
2. Referans oyunun adı, APK'sı veya ekran kaydı.
3. Test telefonu iPhone mu Android mi? iPhone ise APK kurulamaz, testler web çıktısından yapılır.
4. Tema önerisi: küçük kurgusal mahalleler (sahil, çarşı, bahçe). Tint Town'ın İstanbul'u tekrarlanmaz.
5. Ad: hızlı bir web aramasında aynı adlı bir oyun görülmedi. Yayından önce mağazalarda ve marka kayıtlarında ayrıca bakılmalı.
