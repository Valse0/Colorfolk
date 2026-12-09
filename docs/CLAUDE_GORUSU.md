# Colorfolk: Claude'un görüşü

Kurallar ve aşamalar [PLAN.md](PLAN.md) içindedir. Bu belge nedenleri anlatır.

Okuduklarım: bu repodaki `README.md` ve [DESIGN_PERSPECTIVE.md](DESIGN_PERSPECTIVE.md) (ChatGPT), Tint Town'ın tasarım belgesi ve oyun, üretici, çözücü kodları. **Gemini'ye ait bir belge repoda bulamadım** (tek dal, tek commit), bu yüzden onu değerlendirmedim.

## Genel kanaat

Fikir devam etmeye değer. Güçlü yanı, Tint Town'da soyut olan şeyi somutlaştırması: arabanın üstündeki "boya sayısı" yerine gözle sayılan bir kalabalık var, "boyanan bina" yerine içine insan giren bir ev var. Oyuncu kuralı yazı okumadan görebilir.

En büyük tehlike bunun yalnızca bir görünüm değişikliği olarak kalması veya tersine, yeni mekanikler yığılıp Tint Town'da işleyen bulmacanın bozulması.

## ChatGPT belgesi

**Katıldıklarım**

- Kalbi solmuş yerin canlanmasıdır; yeni her şey bunu güçlendirmeli.
- Kurallar deterministik ve tahmin edilebilir olmalı.
- Renk tek bilgi kanalı olmamalı (sembol, başlık).
- Önce küçük ve cilalı bir mahalle; para sistemi ve büyük içerik sonra.
- Kamera ve motor tahminle değil, gerçek cihazda denemeyle kesinleşmeli.

**Ayrıldıklarım ve eksik bulduklarım**

| Konu | ChatGPT | Benim görüşüm |
|------|---------|---------------|
| Tint Town | Hiç geçmiyor; oyun sıfırdan tasarlanıyor | İstek "Tint Town'ın gelişmiş hali". Temel kurallar hazır ve denenmiş |
| Oyuncunun kararı | Açık soru: renk, zamanlama, parti boyu, kavşak | Cevap belli: sıradan veya banktan hangi grubu göndereceğin |
| Yol | Dallanma, kavşak, köprü olabilir | Döngü kalır. Dallanma "yol aynı" isteğine aykırı ve ekranı karıştırır |
| Eve giriş | "Karşılaştığı ilk uygun ev" | Yetersiz tanım. İçeri dik bakılır; ilk dolmamış ev farklı renkse arkasındakine geçilmez. Bulmaca bu kuraldan doğar |
| Başarısızlık | Açık soru | Bank dolarsa kaybedilir; yoldaki gruba yer ayrılır |
| Zorluk | Ölçme yöntemi yok | Tint Town'da gerçek bir oyuncu hızlı dokunarak 6-7 bölüm geçti. Bot testi ilk günden gerekli |
| Otobüs, dükkan gibi nesneler | İleride eklenebilir | Şimdilik hayır. Ev tek hedef kalsın |

## Aldığım kararların nedenleri

**Bütün ev dolunca açılır.** Hücre hücre açılsaydı farklı ev şekilleri büyük ölçüde süs olarak kalırdı ve yarım konağın içinden yürümek tuhaf görünürdü. Denemede zorluğu belirgin değiştirmedi; yani bu bir his ve okunabilirlik kararı, zorluk aracı değil.

**Kapasite = hücre sayısı.** Gizli sayı yok; büyük ev daha çok kişi ister. Her rengin toplam kişisi hücre sayısına eşit olduğu için Tint Town'ın çözücü mantığı uyarlanabilir.

**Küçük ızgara, 4 yerlik bank.** Büyük karakterler 22×22'ye sığmaz. Referans ekran görüntüsünden kaba tahminim: kişi ekran eninin yaklaşık %4'ü; büyütülmüş hali 10×10 ızgarada bir hücreye yakın. Küçük ızgara kolaylaştığı için bank 5'ten 4'e indi. Gerçek değer M1'de ölçülmeli.

**Kapılı ev ilk yeni mekanik.** Evin kapısı olması doğal bir şey; arabayla anlatılamayan bir yön kuralı getiriyor.

**Godot.** Telefonda 3B kalabalık, APK ve web çıktısını tek projeden verebiliyor; Tint Town'da eksik kalan Android sesi de hazır geliyor. Karşı görüş: ana kanal itch.io web ise three.js daha hafif olur. Bu yüzden web çıktısı M0'da telefonda denenir.

**APK için REA, Craft Anything değil.** Bize gereken "nasıl yapılmış" bilgisi. Craft Anything'in asıl akışı hedefin benzerini kurup aslıyla karşılaştırmak; bu bizi kopyaya iter. Ayrıca erken (alfa) aşamada.

## En çok denetlenmesi gereken varsayımlar

1. İnsanların eve girişini izlemek, turlar kısa ve hızlandırılabilir olunca sıkmaz.
2. Oyuncu "dolu evin içinden görülür, yarım evin içinden görülmez" kuralını kemer görseliyle anlar. Anlamazsa kural 7 yeniden düşünülür.
3. 32 yürüyen kişi telefon ekranında karmaşa yaratmaz.
4. Farklı şekilli evlerle yeterince zor bölüm kurulabilir. Denemem bunu **kanıtlamadı**; yalnızca kilitlenme çıkmadığını ve küçük ızgaranın kolay olduğunu gösterdi.

Gemini, ChatGPT veya başka bir katkıcı bu dört maddeye itiraz ederse özellikle duymak isterim.
