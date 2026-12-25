# Değişiklik Günlüğü

Yumak [Semantic Versioning](https://semver.org/lang/tr/) kullanır. Geliştirme
serisi `0.y.z` biçimindedir ve **0.1.1** ile başlar:

- `0.y.0` (`MINOR`, örnek `0.2.0`): büyük değişiklik — yeni dünya/bölüm grubu,
  yeni mekanik, ana ekran/mola gibi büyük arayüz yenilemesi, kayıt formatı veya
  geniş görsel yenileme.
- `0.y.z` (`PATCH`, örnek `0.1.2`): küçük düzeltme ve iyileştirme — hata, denge,
  metin, küçük görsel/konum düzeltmesi.
- `1.0.0` (`MAJOR`): yalnızca nihai sürüm onaylandığında kullanılır. `1.0.0`
  sonrasında standart SemVer geçerlidir: kırılım `2.0.0`, yeni içerik `1.1.0`,
  düzeltme `1.0.1`.
- `0.0.x` kullanılmaz. Build numarası pazarlama sürümünden bağımsızdır ve her
  değişiklikte tek yönlü artar (şu an build **110**).

`version.json` tek kaynaktır. Xcode `MARKETING_VERSION` ve
`CURRENT_PROJECT_VERSION` değerleri `node scripts/version.mjs sync` ile bu
dosyadan güncellenir. App Store/TestFlight yüklemelerinde build numarası her
zaman artmalıdır.

> **Numaralandırma sıfırlaması (2026-12-25):** Proje `0.1.1` sürümüyle yeni
> SemVer geliştirme serisine geçti. Aşağıdaki `1.18.0` ve daha eski `1.x`
> kayıtları önceki numaralandırma dönemine ait arşivdir; `0.1.1` bu çalışma
> ağacını başlangıç noktası olarak alır.

## [0.6.0] - 2026-12-25

### Tüm bölümler kendi temposu ve kimliğiyle yeniden kurgulandı

- **50 bölüm yeniden mimarilendi:** Aynı blokların sırayla tekrarlandığı uzun
  şeritler bırakıldı; her bölüm tek bir baskın fikir etrafında kurgulandı.
  Bölüm genişlikleri 57–329 karo arasında değişiyor; kısa öğretici bölümlerden
  uzun trial/final parkurlarına kadar belirgin tempo farkı var.
  - Dünya 1: kısa öğretici adımlar; iğne basamakları, makas bahçesi, yay
    basamakları, köprü bahçesi, salıncak bahçesi, kombo koşusu.
  - Dünya 2: trambolin kulesi, yay çayırı, düğme köprüsü, bahçe merdiveni,
    çiçek koşusu, ikiz yay, bahçe sundurması.
  - Dünya 3: asansör kulesi, katwalk ağı, makara şaftı, iplik çukuru, köprü
    geçişi, makara merdiveni.
  - Dünya 4: pres koridoru, dişli köprüsü, pres kulesi, pres koşusu, hurda
    avlusu, dişli çukuru.
  - Dünya 5: gökyüzü kemeri, bulut basamakları, gökyüzü köprüsü, süzülme vadisi,
    bayrak koşusu, yüzen adalar.
  Gizli düğmeler yeni düzenlere göre yeniden seçildi; Dünya 5'te 10/10 gizli
  düğme yalnızca paraşütle ulaşılabilir.
- **Bölümler kartları düzeltildi:** Bölüm karoları artık bulunduğu dünyanın
  rengiyle uyumlu; tamamlanan, oynanabilir, şu anki ve kilitli durumlar net
  ayrışıyor. Ustalık turları taç simgesiyle işaretleniyor; 16 ve 17 gibi
  tamamlanan bölümler doğru renk, yıldız ve durumla görünüyor.
- **Denge ve doğrulama:** 50/50 bölüm hatasız/uyarısız, 21/21 yay inişi, 11/11
  trambolin inişi, 7/7 günlük etap, 50/50 Swift eşleşmesi, Swift sözdizimi,
  sürüm senkronu ve kod hijyeni temiz geçti.
- **Dokümanlar:** README, mağaza metni, bölüm haritası ve sürüm geçmişi 0.6.0
  ile güncellendi.

## [0.5.0] - 2026-12-25 (tarihsel)

### Modern katmanlı sahne arka planları ve preslerde uyarısız zamanlama

- **Arka planlar düz renkten kurtarıldı:** Her dünyada beş farklı, katmanlı ve
  modern kompozisyon hazırlandı; 5 paletle birleşerek aynı dünyadaki 10 bölümün
  her birine farklı bir sahne veriyor:
  - Yün Atölyesi: güneşli kemerler, kiriş salonu, makara kütüphanesi, gül
    atölyesi, nane serası;
  - Düğmeler Diyarı: çiçekli tepeler, cam sera, düğme kemerleri, taç yaprağı
    vadisi, limon korusu;
  - İplik Fabrikası: katedral pencereleri, iplik salonu, dişli atriyumu, makara
    kuleleri, dokuma galerisi;
  - Dev Makine: ocak salonu, dişli duvarı, döküm köprüsü, kazan dairesi, dövme
    atriyumu;
  - Büyük Sepet: atkı ufku, bulut denizi, gökyüzü adaları, şafak kemeri, balon
    ufku.
  Katmanlı gökyüzü gradyanları, gradyanlı pencereler, ışık huzmeleri, büyük
  siluetler, yumuşak bulutlar ve zengin renkli sahneler eklendi; oyun hattının
  arkasındaki okunabilirlik bandı güçlendirildi.
- **Pres uyarısı kaldırıldı:** Preslerin üstündeki “!” elması, uyarı sesi ve
  titreşimi kaldırıldı. Presler kendi ritminde düzenli olarak inip kalkıyor;
  oyuncu zamanlamayı kendisi ayarlıyor. Işık yalnızca pres hareket ettikçe
  güçleniyor.
- **Denge ve doğrulama:** 50/50 bölüm hatasız/uyarısız, 23/23 yay inişi, 15/15
  trambolin inişi, 7/7 günlük etap, 50/50 Swift eşleşmesi, Swift sözdizimi,
  sürüm senkronu ve kod hijyeni temiz geçti.
- **Dokümanlar:** README, mağaza metni, bölüm haritası ve sürüm geçmişi 0.5.0
  ile güncellendi.

## [0.4.0] - 2026-12-25 (tarihsel)

### Tüm bölümler ve arka planlar yeniden ele alındı

- **50 bölüm baştan aşağı yeniden düzenlendi:** Aynı blok dizisinin renk/palet
  değişimiyle tekrarlanması bitti. Her bölüm kendi blok sırası, genişliği,
  tehlike ritmi ve set parçalarıyla farklı bir parkur oldu. Dünya 1 kademeli
  öğretici sırasını korur; Dünya 2 trambolin/yay bahçelerini, Dünya 3
  asansör/köprü/sundurma kulelerini, Dünya 4 pres/dişli salonlarını, Dünya 5
  paraşütlü gökyüzü adalarını kendi içinde farklı bölüm temalarıyla işler.
- **30'dan fazla yeni set parçası eklendi:** iğne basamakları, makas bahçesi,
  yay basamakları, köprü bahçesi, salıncak bahçesi, kombo koşusu, trambolin
  kulesi, bahçe çukuru, düğme köprüsü, çiçek koşusu, bahçe merdiveni, ikiz yay,
  bahçe sundurması, makara şaftı, katwalk köprüsü, iplik çukuru, makara koşusu,
  asansör kulesi, katwalk koşusu, makara merdiveni, pres koridoru, dişli
  merdiveni, dişli köprüsü, hurda avlusu, pres kulesi, pres koşusu, dişli
  çukuru, gökyüzü kemeri, bulut basamakları, gökyüzü köprüsü, kelebek göğü,
  süzülme vadisi, bayrak koşusu ve gökyüzü merdiveni.
- **Gizli düğmeler yeniden seçildi:** 50 bölümün tamamı için yeni gizli düğme
  konumları doğrulayıcıyla seçildi; Dünya 5'te 10/10 gizli düğme yalnızca
  paraşütle ulaşılabilir.
- **Arka planlar oyun akışından ayrıldı:** Her dünyada üç farklı statik
  kompozisyon kullanılıyor (atölye: kemerli pencereler / kiriş salonu / makara
  çatı katı; bahçe: tepeler / sera kemerleri / çiçek korusu; fabrika: yüksek
  pencereler / iplik salonu / dişli atölyesi; Dev Makine: ocak salonu / dişli
  duvarı / döküm köprüsü; Büyük Sepet: atkı ufku / bulut denizi / gökyüzü
  adaları). Tüm şekiller büyük, düşük kontrastlı ve hareketsiz; oyun hattının
  arkasına güçlendirilmiş okunabilirlik bandı eklendi. Hareketli kurdeleler,
  dönen ışıklar, hedef kemerleri, yön okları, süs bayrakları ve küçük parlak
  objeler kaldırıldı; yalnızca çok hafif toz/lifler kalıyor.
- **Denge ve doğrulama:** 50/50 bölüm hatasız/uyarısız, 23/23 yay inişi, 15/15
  trambolin inişi, 7/7 günlük etap, 50/50 Swift eşleşmesi, Swift sözdizimi,
  sürüm senkronu ve kod hijyeni temiz geçti.
- **Dokümanlar:** README, mağaza metni, bölüm haritası ve sürüm geçmişi 0.4.0
  ile güncellendi.

## [0.3.0] - 2026-12-25 (tarihsel)

### Kompakt Bölümler sayfası, cilalı ana ekran, “Devam Et” ve yeni görev türleri

- **Bölümler sayfası kompakt düzene döndü:** Kocaman koyu kartlar kaldırıldı;
  açık kâğıt zemin, beş dünya şeridi ve her dünyada tek sırada 10 kompakt bölüm
  karosu geri geldi. Başlık istatistikleri renkli çiplere dönüştü; devam kartı
  yıldızlar, hız hedefi, sıradaki bölümün görevi ve altın **Oyna** hapıyla
  yenilendi; haftalık hedefler çip satırı oldu. Seçili dünya şeridi renkli kenar
  çizgisi, çerçeve ve yumuşak gölgeyle öne çıkıyor; arka plana hafif nane,
  lavanta ve altın ışımaları eklendi.
- **Ana ekran daha da cilalandı:** Eski editorial düzen korunarak sol panele
  dünya simgeli etiket kapsülü, ince altın halka desenleri ve dünya rengine göre
  yumuşak ışıma eklendi; sağdaki “Mırmır’ın Dünyaları” kartında aktif dünya
  noktası o dünyanın rengini alıyor.
- **Mola birincil düğmesi “Devam Et” oldu:** Ortadaki koyu cam mola kartında
  “Sürdür” yerine **Devam Et** yazıyor; **Baştan** ve **Çıkış** aralığı korundu.
- **Dört yeni görev türü eklendi:** **Kusursuz** (tüm yünü topla, hiç düşme),
  **8'li kombo**, **Mıknatısla 5 yün** ve **Havada 3 saniye kal**. Görev ataması
  artık bölümün mekaniğine ve uzunluğuna göre dönüşümlü seçiliyor: trambolin/yay
  bölümlerinde havada kalma, uzun bölümlerde mıknatısla 5 yün, sakin uzun
  bölümlerde 8'li kombo, ustalık turlarında kusursuz veya 8'li kombo gibi.
  Hava süresi sahne içinde ölçülüyor; yeni tamamlanan görev sonuç ekranındaki
  altın ödül kartında kutlanıyor ve sıradaki bölüm kartı bölümün görevini ve
  tamam durumunu gösteriyor. “Nasıl oynanır?” görev kartı yeni türlerle
  güncellendi.
- **Denge ve doğrulama:** 50/50 bölüm hatasız/uyarısız, 25/25 yay inişi, 16/16
  trambolin inişi, 7/7 günlük etap, 50/50 Swift eşleşmesi, Swift sözdizimi,
  sürüm senkronu ve kod hijyeni temiz geçti.
- **Dokümanlar:** README, mağaza metni, bölüm haritası ve sürüm geçmişi 0.3.0
  ile güncellendi.

## [0.2.0] - 2026-12-25 (tarihsel)

### Arayüz ve bölüm hissi cilalandı: ortada mola kartı, eski ana ekran düzeni, yeni Bölümler sayfası ve ferah yün ritmi

- **Mola kartı artık ortada:** Sağ kenara yaslanan dock kaldırıldı; oyunun
  ortasında, ekranı kaplamayan kompakt koyu cam bir kart açılıyor. Altın
  **Sürdür** ana düğmesi, normal aralıkla yan yana **Baştan** ve **Çıkış**
  düğmeleri, bölüm görevi, kısa Mırmır notu ve yumuşak ölçek/açılış animasyonu
  var. Telefon, küçük telefon ve iPad yükseklikleri için sıkı düzenler korunur.
- **Ana ekran beğenilen eski düzenine döndü:** Sol tarafta dünya etiketiyle
  zenginleştirilmiş “Kendi yolunu ör.” editorial paneli (devam kartı, ilerleme
  şeridi, haftalık satır), sağda “Mırmır’ın Dünyaları” sanat kartı ve altında
  Günün Oyunu kartı yeniden ana düzendi. Eski sıcak teal atmosfer, marka kilidi
  ve üst gezinme korunarak ufak tipografi, etiket ve kontrast dokunuşları
  yapıldı.
- **Bölümler sayfası yeniden tasarlandı:** Koyu teal zemin, cam istatistik
  çipleri, altın “Kaldığın yer” şeridi (bölüm rozeti, yıldızlar, hız hedefi,
  Oyna düğmesi ve ilerleme çubuğu), beş dünya sekmesi, her dünya için simge,
  slogan, ilerleme çubuğu ve yıldız özeti taşıyan büyük kart ile 5×2 düzeninde
  büyük bölüm karoları geldi. Karolarda yıldızlar, oynat/kilit/tamam durumu ve
  gizli düğme işareti bulunur; haftalık hedefler sayfanın altında cam karttır.
- **Yünler ferahladı ve toplama çeşitlendi:** 50 bölümün tamamında yün
  yerleşimi yeniden yazıldı; iki karo arayla dizilen sık yün sıraları
  kaldırıldı. Yerine seyrek zemin toplayıcıları, üç yünlük zıplama kemerleri,
  tehlike üstünde yükselen toplamalar, yay ve trambolin fırlatma yünleri,
  asansör/iskele dizileri, çukur ve paraşüt boşluklarında süzülen yünler geldi.
  Aynı blok türü farklı tohumlarda farklı ritim seçer; aynı satırda iki karo
  içinde yün veya çapraz bitişik yün çifti yoktur. Toplam yün sayısı sadeleşti,
  her yün ulaşılabilirlik ve toplama mesafesi doğrulayıcısından geçti.
- **Denge ve doğrulama:** 50/50 bölüm hatasız/uyarısız, 25/25 yay inişi, 16/16
  trambolin inişi, 7/7 günlük etap, 50/50 Swift eşleşmesi, Swift sözdizimi,
  sürüm senkronu ve kod hijyeni temiz geçti.
- **Dokümanlar:** README, mağaza metni, bölüm haritası ve sürüm geçmişi 0.2.0
  ile güncellendi.

## [0.1.2] - 2026-12-25 (tarihsel)

### IPA çıktı adı sadeleştirildi

- **IPA artık `Yumak-<sürüm>.ipa`:** `scripts/build-unsigned-ipa.sh` çıktısı
  `Yumak-0.1.2.ipa` oldu; dosya adındaki `-unsigned` eki kaldırıldı. Yanında
  `Yumak-<sürüm>-build-info.txt` üretilmeye devam ediyor.
- **GitHub Actions:** Artifact adı `Yumak-<sürüm>-ipa`; workflow adı
  **iOS IPA (manual)** oldu ve `artifacts/ios/Yumak-*.ipa` dosyalarını yüklüyor.
- **Codemagic:** Workflow adı **Yumak IPA (manual)** oldu; artifact deseni
  `artifacts/ios/Yumak-*.ipa` olarak güncellendi.
- **Build mirror:** `Yumak-Artifact` içindeki workflow ve README aynı adlarla
  güncellendi; push tetikleyicisi korunuyor.
- **Sürüm:** `0.1.2`, build **105**.

## [0.1.1] - 2026-12-25

### Yeni semantik sürümleme başlangıcı

- **Sürümleme sıfırlandı:** Pazarlama sürümü `0.1.1` oldu; build numarası
  teknik sayaç olarak `104`ten devam ediyor. Bundan sonra büyük değişiklikler
  `0.2.0`, `0.3.0`…; küçük düzeltmeler `0.1.2`, `0.1.3`…; nihai beğenilen sürüm
  `1.0.0` olacak.
- **İçerik tabanı:** Bu sürüm, önceki `1.18.0` çalışma ağacını (gerçek oyun
  açılış ekranı, sağ kenar cam mola paneli, statik sahne arka planları, zorlu
  gizli düğme konumları, dünya bazlı bölüm akışları ve halkasız tehlikeler)
  başlangıç noktası olarak korur.
- **Araçlar ve dokümanlar:** `scripts/version.mjs` artık `0.0.x` sürümlerini
  reddediyor; `VERSIONING.md`, `README.md` ve mağaza metni yeni `0.y.z`
  akışına göre güncellendi.

## [1.18.0] - 2026-12-25 (önceki numaralandırma arşivi)

### Gerçek oyun menüsü, sinematik mola paneli, sakin sahne arka planları ve zorlu gizli düğmeler

- **Ana ekran yeniden tasarlandı:** Kart/dashboard düzeni kaldırıldı; oyunun
  kendi ana görseli üzerine kurulu bir açılış ekranı geldi. Solda dünya etiketi,
  büyük serif “Kendi yolunu ör.” başlığı, kısa slogan ve tek parça altın
  **Devam Et** kartı (bölüm rozeti, bölüm adı, dünya bilgisi, oynat oku) var.
  Altında ince yolculuk ilerleme çizgisi, Günün Oyunu kartı ve haftalık satır
  duruyor. Sağda tam boy Mırmır + Yumak ana görseli, ay ışıklı kemerli pencere
  ve atkı kurdelesiyle çerçeveleniyor. Büyük Oyna düğmesi ekranın altında değil.
- **Mola ekranı yeniden tasarlandı:** Ekranı kaplayan krem popup kaldırıldı.
  Oyun donmuş hâlde görünürken sağ kenara yaslanan koyu cam bir mola paneli
  açılıyor: “MOLA” etiketi, bölüm/dünya başlığı, görev kartı, altın **Sürdür**
  düğmesi, **Baştan** ve **Çıkış** cam düğmeleri, küçük Yumak anısı. Panel
  yumuşak bir kayma ile giriyor; arka plan yalnızca sağa doğru hafifçe
  kararıyor. Telefon ve iPad ölçüleri için sıkılaştırılmış düzenler var.
- **Arka planlardan kavram karıştıran hareketli süsler kaldırıldı:** Dekoratif
  dört delikli düğmeler, kasnaklar, balonlar, sepetler, dönen gökyüzü düğmeleri,
  sallanan fenerler, dönen dişliler, pistonlar, sallanan iplikler, yıldız
  parıltıları ve benzeri dokunulabilir görünen süsler oyun içi arka planlardan
  çıkarıldı. Eski jenerik katmanların (editorial, signature, motif, world
  scenery, level surprise, living stage) çağrıları kaldırıldı.
- **Yeni statik sahne sanatı:** Her dünyaya özel büyük ölçekli ara katman
  resimleri eklendi:
  - Yün Atölyesi: kemerli ışıklı pencereler, ahşap tavan kirişleri, sarkan
    kumaşlar, raflar, dev makara sütunları;
  - Düğmeler Diyarı: katmanlı pastel tepeler, cam sera kemerleri, dev yaprak ve
    çiçek siluetleri, yumuşak bulutlar;
  - İplik Fabrikası: yüksek cam fabrika pencereleri, tavandan sarkan iplik
    demetleri, dev makara sütunları, statik dişliler, ışıklı ampuller;
  - Dev Makine: ocak kemerleri, dev statik dişliler, çelik makas kirişler,
    köprüler, borular ve ocak parıltıları;
  - Büyük Sepet: gökyüzünü kaplayan dev atkı kurdelesi, bulut denizi, yumuşak
    bulut kümeleri, gün doğumu parıltısı.
  Oyun içi hareket yalnızca uzaktaki yumuşak gökyüzü şeritleri ve minik
  toz/ipek liflerinde kaldı. Hedef süslemesindeki nabız atan hale ve yıldız
  parıltıları da sabitlendi/kaldırıldı; günlük mod süsü statik.
- **Gizli Düğme konumları zorlaştırıldı ve çeşitlendirildi:** 50 bölümün
  tamamında gizli düğme konumu yeniden yazıldı. Dünya 1’de tepe/çukur/yay
  inişlerinde bilinçli zıplama; Dünya 2’de trambolin ve yay yaylarının tepesinde;
  Dünya 3’te asansör/şaft/yüksek sundurma üstlerinde; Dünya 4’te pres köprüleri
  ve yüksek iskelelerde; Dünya 5’te geniş gökyüzü boşluklarının ortasında —
  yalnızca paraşütle süzülerek ulaşılabilir. Doğrulayıcı 50/50 bölümü
  hatasız/uyarısız geçti; 10/10 Dünya 5 gizli düğmesinin paraşütsüz ulaşılamaz
  olduğu ayrıca doğrulandı.
- **Denge ve doğrulama:** 50/50 bölüm, 25/25 yay inişi, 16/16 trambolin inişi,
  50/50 Swift eşleşmesi, 7/7 günlük etap, Swift sözdizimi, sürüm senkronu ve
  kod hijyeni temiz geçti.
- **Dokümanlar:** README, mağaza metni, bölüm haritası ve sürüm geçmişi 1.18.0
  ile güncellendi.

## [1.17.0] - 2026-12-24

### Dünyalar baştan aşağı farklı: yeni bölüm akışları, zengin sahneler ve halkasız tehlikeler

- **Tehlikelerden yuvarlak hale kaldırıldı:** İğnelerin oval ışıması, dönen
  makasların yuvarlak halesi ve dönüş yayları, sarmal kelebeklerin oval
  halesi ve dev makasın altın halkası kaldırıldı. Pres başlığındaki oval
  ışıma yuvarlatılmış dikdörtgen bir auraya, presin “!” uyarı rozeti mercan
  bir elmasa dönüştü; uç parıltıları yuvarlak nokta yerine yıldız oldu.
  Tehlikeler ortak koyu-mercan çizgili tabanını, mercan gövde ışımasını ve
  keskin parıltılarını korur; yuvarlak halkalar artık yalnızca toplanabilir
  dili temsil eder.
- **Dünya 2 — Zıplayan Bahçe:** Bölümler artık iğne/kelebek/makas/pres
  zinciri değil; trambolinler, yaylı teraslar, düğme çiçeği sundurmaları,
  yüzen tahta adalar ve bahçe köprüleriyle kurgulanıyor. Makas neredeyse
  yok, iğne sayısı çok düşük; imza düğme trambolini ve zıplama ritmi.
- **Dünya 3 — Makara Kuleleri:** Katmanlı fabrika bölümleri için çift katlı
  asansörler (H0→H2→H4), yükselen platformlar, iplik merdivenleri, çatı
  sundurmaları ve asansör-köprü geçişleri eklendi. Trambolin, pres ve salıncak
  bu dünyada yok; bölüm başına birden çok asansör katmanı kullanılıyor.
- **Dünya 4 — Pres Salonları:** Pres odaklı ama tek kalıp olmayan bölümler:
  pres koridorları, dişli terasları, iskele presleri, köprü geçişleri ve
  hurda koşuları. Pres sayısı 89’dan 33’e indirildi; bölümler dişli, makas ve
  kelebek çeşitliliğiyle nefes alıyor.
- **Dünya 5 — Bütün Gökyüzü Adaları:** 41–50 arası bütün bölümler paraşüt
  süzülmesi gerektiren geniş boşluklar içeriyor. Yüzen tahta adalar, yüksekte
  gizli düğmeler, kelebek bahçeleri ve geniş gökyüzü boşluklarıyla tek bir
  “gökyüzü ada” dünyası; 50. bölüm 281 karoluk final.
- **Dünya paletleri ve ara katman sahne sanatı:** Her dünyanın beş kendi
  paleti ve manzara ailesi var. Sahne boyunca ritimli tekrarlanan yeni ara
  katman set parçaları eklendi:
  - Yün Atölyesi: raflar, iplik makaraları, düğme kavanozları, düğme
    salkımları ve nakış kasnakları;
  - Düğmeler Diyarı: dev düğme çiçekleri, dönen gökyüzü düğmeleri, yapraklar
    ve nakış bulutları;
  - İplik Fabrikası: iplik makarası kuleleri, tavan borusu, sarkan iplik
    perdeleri, dişliler, iplik salkımları ve ışıyan ampuller;
  - Dev Makine: çelik makas kirişler, dönen dişliler, pistonlar, ocak
    parıltıları, zincir lambalar ve kancalar;
  - Büyük Sepet: gökyüzünü boydan boya saran dev atkı kurdelesi, sıcak hava
    balonları, bulut kümeleri ve yüzen sepet siluetleri.
  Oyun alanını solduran kalın beyaz örtü azaltıldı; koyu dünyalar için ışıklı
  sahne bandı kullanılıyor.
- **Denge ve doğrulama:** İlk on bölümün öğretici akışı korundu. Normal
  bölümler ortalama 164 karo (88–281): Dünya 2 139–213, Dünya 3 129–186,
  Dünya 4 137–198, Dünya 5 142–281. Toplam 25 yay, 16 trambolin, 33 pres,
  9 asansör bölümü. 50/50 bölüm hatasız/uyarısız; 25/25 yay inişi, 16/16
  trambolin inişi güvenli; 50/50 Swift eşleşmesi, 10/10 paraşüt bölümü
  süzülme gerektiriyor.
- **Dokümanlar:** README, mağaza metni, `design/level-map.md` ve sürüm geçmişi
  yeni bölüm akışları, paletler ve sahne sanatıyla güncellendi.

## [1.16.3] - 2026-12-24

### Dünya dersleri, belirgin ödül kutlaması ve okunaklı ana ekran

- **Dünya ilk karşılaşma ipuçları:** İlk on bölümdeki kısa ders ipuçları
  sonraki dört dünyanın ilk bölümüne eklendi: 11. bölümde düğme trambolini,
  21. bölümde makara asansörü, 31. bölümde pres, 41. bölümde yün paraşütü.
  İpucu birkaç saniye görünür ve bölüm bir kez bitince tekrar gösterilmez.
- **Pres uyarısı:** Pres kafası inmeden önce başının üstünde kırmızı-amber bir
  “!” rozeti nabız gibi atar; oyuncu yakındayken kısa bir uyarı sesi ve hafif
  titreşim verir.
- **Asansör ve paraşüt geri bildirimi:** Makara asansörüne binildiğinde
  yükselme sesi ve hafif titreşim çalar. Yün paraşütünün havadaki “ZIPLA”
  rozeti büyütüldü; paraşüt açılınca kendine özgü yumuşak süzülme sesi çalar.
- **Ödül şeridi:** Sonuç ekranındaki tek satırlık ödül çipi yerine altın bir
  ödül şeridi geldi. Aynı turda açılan tüm Yumaklar, rozetler, haftalık hedef
  tamamlaması ve gizli düğme ilerlemesi birlikte listelenir; yeni Yumak
  açıldığında şeritte Yumağın küçük bir önizlemesi görünür. Ödül olan turlarda
  görev çipi geri çekilir, böylece kutlama kartı taşmadan öne çıkar.
- **Haftalık hedef ve gizli düğme geri bildirimi:** Haftalık hedefler
  tamamlanınca ana ekranın haftalık satırı altın “tamam” durumuna döner.
  Gizli Düğme toplanınca dünyada “GİZLİ DÜĞME 4/50” ilerleme yazısı belirir;
  sonuç ekranında da güncel ilerleme gösterilir.
- **Ana ekran okunaklılığı:** Küçük yardımcı etiketler büyütüldü; üstteki
  “YOLCULUK” satırı ve uzun açıklama kaldırıldı. Sol kart artık serif başlık,
  kısa slogan, tek parça devam kartı, üçlü istatistik şeridi ve haftalık
  satırdan oluşuyor. Devam kartı altın bölüm rozeti, bölüm adı, dünya ve
  ilerleme bilgisiyle daha büyük, rahat dokunulan altın **Oyna** hapını taşır.
  Mırmır'ın Dünyaları ve Günün Oyunu kartlarındaki yardımcı yazılar da büyüdü.
- **Dokümanlar:** README, mağaza metni ve sürüm geçmişi yeni ders, geri bildirim
  ve ödül kutlamasıyla eşitlendi.
- **Doğrulama:** 50/50 bölüm, günlük etaplar, 65 yay ve 11 trambolin güvenlik
  kontrolleri, Swift sözdizimi, sürüm senkronu ve kod hijyeni temiz geçti.

## [1.16.2] - 2026-12-24

### Yeni ana ekran, net Gizli Düğme dili ve dengelenen ilk 10 bölüm

- **Ana ekran yeniden tasarlandı:** Alttaki kocaman Oyna düğmesi kaldırıldı.
  Sol kartta serif başlığın hemen altında; bölüm rozeti, kalan bölüm bilgisi
  ve kompakt altın Oyna hapını taşıyan tek parça devam kartı var. Altında
  ilerleme çizgili tek istatistik şeridi (Bölüm, Yıldız, Gizli düğme) ve
  haftalık mini ilerleme satırı duruyor. Sağdaki Mırmır kartına 5 dünya
  ilerleme noktası ve "Şu an" etiketi, Günün Oyunu kartına daha okunaklı
  hiyerarşi ve belirgin oynat/tekrar düğmesi eklendi.
- **"Dokuma ipi" adı kaldırıldı:** Gizli toplanabilir her yerde **Gizli
  Düğme** oldu. Dünyada dört delikli altın düğme görseli, toplama yazısı
  "GİZLİ DÜĞME", "Gizli Düğme Avcısı" rozeti, Lavanta koşulu "15 gizli düğme",
  ana ekran sayacı ve bölüm seçiminde bulunan düğmeler için altın nokta eklendi.
  Görev, sepet ve paylaşım metinleri sadeleştirildi.
- **İlk 10 bölüm zorluk dengesi:** Öğretici bölümler kısa kalıyor ama artık boş
  değil. Genişlikler 88–200 karo (önce 74–146; ortalama 146). Bölümler
  ilerledikçe iğne, kelebek, makas, yay ve hareketli köprü yoğunluğu artıyor;
  2. bölüme tepe iğneleri, 7. bölüme iki hareketli platformlu 181 karoluk
  ustalık tekrarı, 8. bölüme salıncaklı engelli parkur, 9. bölüme yoğun
  mıknatıs/kombo parkuru ve 10. bölüme 200 karoluk Dev Makas karşılaşması
  geldi. Üç can, kontrol noktaları ve kısa ders ipuçları korunuyor.
- **Dokümanlar:** README, mağaza metni ve `design/level-map.md` yeni ana ekran,
  Gizli Düğme dili ve güncel ilk on bölümle yenilendi.
- **Doğrulama:** 50/50 bölüm hatasız/uyarısız, 65 yay + 11 trambolin güvenli
  iniş, 50/50 Swift eşleşmesi, 7/7 günlük etap, Swift sözdizimi, sürüm senkronu
  ve kod hijyeni temiz geçti.

## [1.16.1] - 2026-12-23

### Game Center ve iCloud kaldırıldı; kayıt tamamen yerel

- **Game Center kaldırıldı:** `GameKit` bağlantısı, oturum açma akışı, skor
  gönderimi, skor tablosu satırı ve ilgili yardımcı görünüm kaldırıldı.
  Ayarlar yeniden sadece ses, titreşim ve kontrol düzeniyle ilgileniyor.
- **iCloud yedeği kaldırıldı:** İlerleme, yıldızlar, görevler, rozetler,
  puanlar ve haftalık hedefler yalnızca cihazdaki `UserDefaults` kaydında
  saklanır. `App.entitlements`, `CODE_SIGN_ENTITLEMENTS` ve Xcode yetkileri
  kaldırıldı; ek imza veya App Store Connect kurulumu gerekmez.
- **Doküman ve mağaza metni:** README, mağaza metni, sürüm geçmişi ve bölüm
  haritası yerel kayda göre güncellendi. Rozetler, açılan Yumaklar, haftalık
  hedefler, günlük seri ve tüm 1.16.0 oynanış değişiklikleri korunuyor.
- **Doğrulama:** 50/50 bölüm, 62 yay + 11 trambolin, 7/7 günlük etap, Swift
  sözdizimi, sürüm senkronu ve kod hijyeni temiz geçti.

## [1.16.0] - 2026-12-23

### Kademeli öğretici, dünya imzaları ve ödül döngüsü

- **İlk on bölüm kademeli öğretici:** Yün Atölyesi'nin ilk on bölümü kısaltıldı
  (74–146 karo) ve affedileştirildi; her bölüm tek bir yeni fikir öğretiyor:
  temel hareket, iğneler, kelebekler, dönen makaslar, yaylar, hareketli köprü,
  ustalık tekrarı, ip salıncağı, mıknatıs/kombo ve Dev Makas. İlk on bölümün
  başında kısa bir ders ipucu birkaç saniye görünüp kaybolur; ilk bölümdeki
  etkileşimli öğretici korunur. Bu bölümlere uygun görevler seçildi.
- **Dünyaların imza mekanikleri:** Yün Atölyesi'nde ip salıncağı (artık yalnız
  bu dünyada), Düğmeler Diyarı'nda düğme trambolini (`d`), İplik Fabrikası'nda
  adım atınca yükselen makara asansörü (`.elevator`), Dev Makine'de kırmızı
  ışıyıp inen pres (`p`) ve Büyük Sepet'te yün paraşütü (41, 44, 45, 47, 49)
  var. Paraşüt dışındaki dünyalardaki salıncak halkaları kaldırıldı; her dünya
  kendi mekaniğiyle ayrışıyor.
- **Farklı dev engel davranışları:** Dev Makas'ın çekirdeği sağa sola
  süzülüyor, Düğme Örümceği'nin çekirdeği yukarı aşağı zıplıyor, Makara
  Canavarı'nın çekirdeği dönüyor, Atölye Robotu'nun çekirdeği iki nokta
  arasında ışınlanıyor. Çekirdek ortaya çıkınca kısa bir davranış ipucu
  gösteriliyor.
- **Rozetler ve açılan Yumaklar:** 13 başarım (İlk İlmek'ten Yıldızlı Atkı'ya)
  eklendi. Klasik ve Pembe başlangıçta açık; Kırmızı (Yün Atölyesi 10 bölüm),
  Lavanta (15 dokuma ipi), Gece (40 yıldız), Ponpon (5 Ustalık Turu) ve Ahşap
  (50 bölüm) rozetlerle açılıyor. Yumak ekranına rozet şeridi, kilitli görünüm
  koşulları ve sonuç ekranına yeni rozet/Yumak bildirimi eklendi.
- **Haftalık hedefler:** Bölümler ekranında üç haftalık hedef (6 bölüm,
  50 yün, 4 kelebek) ve ilerleme çipleri gösteriliyor; hafta değişince
  sıfırlanıyor. Tamamlanan hafta “Haftanın Yıldızı” rozetini açıyor.
- **Game Center ve iCloud kaydı:** Toplam puan ve günün en iyi puanı Game
  Center'a gönderiliyor; Ayarlar'a “Skor tablosu” satırı eklendi. İlerleme,
  görevler, rozet sayaçları ve haftalık hedefler iCloud anahtar-değer deposuna
  yedekleniyor ve cihazlar arasında birleştiriliyor. `App.entitlements` ve
  Xcode yetkileri eklendi.
- **Doküman ve mağaza senkronu:** Nasıl Oynanır kartları, README, mağaza
  metni, tanıtım görseli ve bölüm haritası yeni mekanikler ve ödüllerle
  güncellendi.
- **Doğrulama:** 50/50 bölüm hatasız/uyarısız, 62 yay + 11 trambolin güvenli
  iniş, 50/50 Swift eşleşmesi, 7/7 günlük etap, Swift sözdizimi ve kod hijyeni
  temiz geçti.

## [1.15.1] - 2026-12-23

### Nasıl Oynanır ve tüm dokümanlar Mıknatıs'a senkronlandı

- **Nasıl oynanır on karta çıkarıldı:** “Yün topla” kartı sadeleştirildi;
  ayrı bir **Mıknatıs** kartı eklendi (her 3 yün 4 saniye Mıknatıs açar,
  yakındaki yünler sana gelir, hız/zıplama değişmez, süre uzatılamaz ve açıkken
  toplanan yünler sayacı doldurmaz). Yeni **Bölüm görevleri** kartı değişen
  isteğe bağlı görevleri anlatıyor. Kartlar 01–10 olarak yeniden numaralandı ve
  Mıknatıs ile görev kartlarına özel illüstrasyonlar eklendi.
- **README oynanış bölümü güncellendi:** Hız/kalkan/çifte zıplama ifadeleri
  kaldırıldı; Mıknatıs, bölüm görevleri, güncel paraşüt bölümleri, kontrol
  noktaları ve mola ekranı anlatımı gerçek oyunla eşitlendi. Ana ekran ve dünya
  onarımı bölümleri mevcut tasarıma göre yenilendi.
- **Mağaza metni ve görseli senkronlandı:** Kafa Dağıt turları ve eski İp Gücü
  hız desteği metinleri kaldırıldı; Mıknatıs gücü ve bölüm görevleri eklendi.
  Tanıtım hero görseli güncellenmiş HTML’den yeniden üretildi.
- **Doğrulama:** 50/50 bölüm hatasız/uyarısız, 50/50 Swift eşleşmesi, 73/73 yay
  yörüngesi, 7/7 günlük etap, Swift sözdizimi ve kod hijyeni temiz geçti.

## [1.15.0] - 2026-12-23

### Yün Topu yerine Mıknatıs: hız yok, sade güç

- **Yün Topu kaldırıldı:** Otomatik tehlike avı, top fırlatma ve ilgili tüm
  görseller kaldırıldı. Yumak artık hızlanmıyor, zıplaması değişmiyor.
- **Mıknatıs gücü:** 3 yün (Altın İp rüyasında 2 yün) bir Mıknatıs başlatır.
  4 saniye boyunca yakındaki yünler yumuşakça Yumak’a doğru çekilir.
- **Sınırlı ve sonsuz değil:** Süre uzatma, biriktirme, kalkan, çifte zıplama
  veya tehlike temizleme yok. Mıknatıs açıkken toplanan yünler sonraki
  Mıknatıs’ı doldurmaz; süre bitince yeniden 3 yün gerekir.
- **Görsel dil:** Mıknatıs açıkken Yumak’ın çevresinde altın-nane aura halkası ve
  dönen yıldızlar belirir, “MIKNATIS!” bildirimi kısa süre görünür; HUD’daki çip
  “Mıknatıs / AKTİF” olur.
- **Görevler:** Eski “Yün Topu” görevi “Mıknatısla 3 yün topla” oldu; bölüm
  görevleri dağılımı buna göre güncellendi.
- **Doğrulama:** 50/50 bölüm hatasız/uyarısız, 50/50 Swift eşleşmesi, 73/73 yay
  yörüngesi, 7/7 günlük etap, Swift sözdizimi ve kod hijyeni temiz geçti.

## [1.14.0] - 2026-12-23

### Yün Topu otomatikleşti, her bölüme özel görev geldi

- **Ekstra düğme kaldırıldı:** FIRLAT düğmesi, dokunma alanı ve ilgili SwiftUI
  kontrolleri tamamen kaldırıldı. Kontrol düzeni yeniden yalnızca yön okları ve
  zıplama düğmesinden oluşuyor.
- **Otomatik Yün Topu:** Üç yün bir Yün Topu hazırlıyor; altın top Yumak’ın
  çevresinde dönüyor. Yumak’ın önüne 255 pt içinde bir tehlike çıkınca top
  kendiliğinden ona uçuyor, iğne/makası sarıp zararsız yapıyor ya da sarılı
  kelebeği özgür bırakıyor. Süre, süre uzatma, kalkan veya çifte zıplama yok;
  top kullanılınca tüketiliyor ve yeniden üç yün gerekiyor.
- **Her bölüme özel görev:** 11 görev türünden her kampanya bölümüne bir tanesi
  atanıyor: Yün Topuyla 2 tehlikeyi sar, 5'li kombo yap, tüm kelebekleri özgür
  bırak, gizli düğmeyi bul, hedef sürede bitir, salıncak kullan, paraşütü açıp
  süzül. Görev; bölüm başlangıç ipucunda, mola ekranında ve sonuç ekranında
  gösteriliyor, ilerleme kaydediliyor.
- **Doğrulama:** 50/50 bölüm hatasız/uyarısız, 50/50 Swift eşleşmesi, 73/73 yay
  yörüngesi, 7/7 günlük etap, Swift sözdizimi ve kod hijyeni temiz geçti.

## [1.13.0] - 2026-12-23

### Yün Sarmalı kaldırıldı: Yeni imza mekaniği Yün Topu

- **Sonsuz güç riski bitti:** Süreli güç, süre uzatma, çifte zıplama, yün
  mıknatısı ve kalkan tamamen kaldırıldı. Yün Sarmalı artık yok.
- **Yün Topu:** Her 3 yün bir altın yün topu hazırlar. Zıplama düğmesinin
  üstünde beliren **FIRLAT** düğmesine basınca Yumak topu baktığı yöne fırlatır.
  Top sekiyor, iğne ve makaslara çarpınca onları yün sararak zararsız hale
  getiriyor; sarılı kelebeğe çarpınca kelebeği özgür bırakıyor.
- **Sınırlı ve öngörülebilir:** Aynı anda en fazla 1 top hazırlanır (Altın İp
  rüyasında 3'e kadar birikir). Top fırlatılınca tüketilir; süre ya da süre
  uzatma yoktur, bölüm otomatik bitmez.
- **Görsel ve işitsel dil:** Hazır olunca Yumak’ın çevresinde altın yün topu
  döner, HUD’daki üç nokta altın “HAZIR” olur, “YÜN TOPU HAZIR! • FIRLAT'a bas”
  bildirimi kısa süre görünür; fırlatma için ayrı bir “throw” sesi eklendi.
- **Görev:** Yün topuyla 3 tehlikeyi sarmak ayrı görev olarak izleniyor.
- **Doğrulama:** 50/50 bölüm hatasız/uyarısız, 50/50 Swift eşleşmesi, 73/73 yay
  yörüngesi, 7/7 günlük etap, Swift sözdizimi ve kod hijyeni temiz geçti.

## [1.12.0] - 2026-12-23

### Yeni imza mekaniği: Yün Sarmalı

- **İsim ve kimlik:** “İp Gücü” adı kaldırıldı. Üç yün toplayınca açılan güç
  artık **Yün Sarmalı**: Yumak altın iplikle sarılıyor, çevresinde sarmal
  halkalar dönüyor ve tek bir sade buff yerine birbirini tamamlayan dört
  yetenek veriyor.
- **Havada çifte zıplama:** Sarmal açıkken havada bir kez daha zıplanıyor;
  ikinci zıplama yükselirken de çalışıyor ve altın-nane parçacıklarıyla
  hissediliyor. Rehber ve ipuçları yeni ada göre güncellendi.
- **Yün çekimi:** Yakındaki yünler altın/nane iplik çizgileriyle Yumak’a
  çekiliyor; toplanan her yün süreyi +0,8 sn uzatıyor (en fazla 10 sn).
- **Sarmal dalgası:** Açılış anında genişleyen altın-nane halkaları çevredeki
  iğneleri ve makasları sarmalayıp zararsız yün konfetisine çeviriyor; sarılı
  kelebekleri özgür bırakıyor.
- **Koruyucu sarma:** Yumak’ın çevresindeki altın sarmal bir tehlikeyi veya
  kelebeği bir kez emiyor; Yumak yukarı sıçrıyor, sarmal açılıyor ve can
  gitmiyor.
- **Görsel dil:** Bildirim “YÜN SARMALI! • Havada Zıpla • Yün Çek • Koru”;
  sayaç “SARMAL 1/3 → SARMAL AKTİF”; HUD’da “Yün” → “Sarmal” oluyor. Çizilen
  ve çevredeki tehlikeleri saran iplik halkaları eklendi.
- **Doğrulama:** 50/50 bölüm hatasız/uyarısız, 50/50 Swift eşleşmesi, 73/73 yay
  yörüngesi, 7/7 günlük etap, Swift sözdizimi ve kod hijyeni temiz geçti.

## [1.11.0] - 2026-12-23

### İp Gücü artık somut bir güç: çifte zıplama + yün mıknatısı

- **Neden değişti:** Önceki hız, zıplama ve kalkan bonusları pasif istatistik gibi
  kalıyordu; oyuncu üç yün toplayınca ne olduğunu hissetmiyordu. İp Gücü artık
  anında denenebilen iki somut yetenek veriyor.
- **Çifte zıplama:** Üç yün toplandığında 6 saniye boyunca (her yün +0,8 sn,
  en fazla 10 sn) havada bir kez daha zıplanabiliyor. İkinci zıplama yükselirken
  de çalışıyor; altın-nane parçacık patlaması ve haptic ile hissediliyor.
- **Yün mıknatısı:** Güç aktifken yakındaki yünler altın/nane iplik çizgileriyle
  Yumak’a çekiliyor; toplanan her yün süreyi uzatıyor.
- **Görsel dil:** Yumak’ın üstündeki bildirim “İP GÜCÜ! • Havada Zıpla • Yünleri
  Çek” diyor; aktif sayaç altın çerçeveyle “HAVADA ZIPLA” gösteriyor. Rehber,
  ipuçları ve erişilebilirlik metinleri yeni güce göre güncellendi.
- **Kaldırılanlar:** Gizli hız/zıplama bonusları ve tek seferlik kalkan kaldırıldı;
  tehlikeler artık her zaman can götürüyor.
- **Doğrulama:** 50/50 bölüm hatasız/uyarısız, 50/50 Swift eşleşmesi, 73/73 yay
  yörüngesi, 7/7 günlük etap, Swift sözdizimi ve kod hijyeni temiz geçti.

## [1.10.0] - 2026-12-23

### İp Gücü anında okunuyor, her bölüm kendi kimliğinde

- **İp Gücü artık kaçırılmıyor:** Üçüncü yün toplandığı anda Yumak’ın üstünde
  büyük bir “İP GÜCÜ!” bildirimi beliriyor; altında “Hız • Zıpla • Kalkan”
  yazıyor. Bildirim Yumak’a bağlı kaldığı için hızla ilerlerken de ekranda
  kalıyor. Çift nane-altın şok halkası, altın kenar parlaması, 28 parçacıklı
  patlama, güçlendirilmiş düdük sesi ve nabız atan dolu HUD noktaları eklendi.
- **Güç göstergesi netleşti:** Yumak’ın üstündeki küçük sayaç artık koyu bir
  kapsül içinde; toplarken “GÜÇ 1/3 → 2/3”, aktifken altın çerçeveyle “İP GÜCÜ”
  gösteriyor. Her yün toplandığında ilgili nokta zıplıyor.
- **Her bölüme özel sahne katmanları:** 50 bölümün palet, manzara ve ortam
  parçacıklarının üzerine bölüme özel gökyüzü sürprizleri (bayrak, fırıldak,
  yıldız feneri, yaprak, iplik gezegeni, bulut, kordela), büyük bir arka plan
  motifi ve bölüm imzası dekorları eklendi. Her bölüm farklı bir kombinasyonla
  bambaşka görünüyor; katmanlar oynanış şeridinin arkasında kalıyor.
- **Doğrulama:** 50/50 bölüm hatasız/uyarısız, 50/50 Swift eşleşmesi, 73/73 yay
  yörüngesi, 7/7 günlük etap, Swift sözdizimi ve kod hijyeni temiz geçti.

## [1.9.0] - 2026-12-23

### Net çarpışma geri bildirimi, ferah ana ekran ve capcanlı bölümler

- **Çarpışma anı netleşti:** İğneler, sarılı kelebekler ve dönen makaslar için
  çarpışma alanları görsel siluetlerine hizalandı. İğne uçları, kelebek kanatları
  ve makas bıçakları artık görsel temastan sonra gecikmeden algılanıyor.
- **Anında can kaybı geri bildirimi:** Hasar anında mercan ekran parlaması,
  genişleyen darbe halkası, güçlendirilmiş sarsıntı ve kaybedilen kalbin anında
  parlayıp sönmesi eklendi; canın ne zaman gittiği artık açıkça görülüyor.
- **Ana ekran yenilendi:** Sol paneldeki büyük boşluk kaldırıldı. Koyu çay ve
  lavanta gradyanı, altın/nane ışımaları, zarif iplik çizgileri, ilerleme çubuklu
  istatistik kartları ve “Kaldığın yer + Oyna” limanı tek dengeli kompozisyonda
  birleşti. Yüksek ekranlarda kart yığını ortalanıyor.
- **Bölümler daha canlı:** 50 bölümün paletleri daha doygun hale getirildi;
  canlı ışık huzmeleri, gökyüzü kordelaları, platform kenarı ışımaları, yumuşak
  renkli bloom katmanı ve parıldayan tozlar eklendi. Bu katmanlar oynanış
  şeridinin arkasında kalarak tehlike ve toplanabilir okunaklılığını koruyor.
- **Doğrulama:** 50/50 bölüm hatasız/uyarısız, 50/50 Swift eşleşmesi, 73/73 yay
  yörüngesi, 7/7 günlük etap, Swift sözdizimi ve kod hijyeni temiz geçti.

## [1.8.2] - 2026-12-22

### Mola ekranı küçültüldü, iğneler baştan uca parlıyor

- **Mola kartı kompaktlaştı:** Kart genişliği, iç boşluklar, düğme yükseklikleri
  ve başlık boyutları küçültüldü; yumuşak gölgeler ve ince kesikli çerçeveyle
  daha zarif bir görünüm kazandı. “Sürdür” birincil, “Baştan” ve “Çıkış” ikincil
  düğme olarak net hiyerarşide kaldı; ekran geçişine yumuşak ölçek/opaklık geldi.
- **İğne ışıması tamamlandı:** Üç iğnenin her birine uçtan uca uzanan mercan-amber
  dış ışıma, iç sıcak çekirdek, parlak uç noktası ve daha geniş nabız halkası
  eklendi. Işıma artık yalnızca tabanda kalmıyor; iğnelerin tamamı ve uçları
  net biçimde parlıyor.

## [1.8.1] - 2026-12-22

### Ana ekran sadeleşti

- **Kafa Dağıt kaldırıldı:** Ana ekrandaki Sakin Tur, Hızlı Tur ve Rastgele
  kısayolları ile bölüm başlığı kaldırıldı. Ana ekran artık yalnızca kampanya,
  günlük oyun ve oyna akışına odaklanıyor.
- **Tekrarlayan ilerleme özeti kaldırıldı:** Sağdaki “Mırmır’ın Dünyaları”
  kartındaki tamamlanan bölüm/yıldız sayacı ve ilerleme çubuğu kaldırıldı;
  bölüm, yıldız ve dokuma ilerlemesi yalnızca soldaki özet kartında gösteriliyor.

## [1.8.0] - 2026-12-22

### 50 bölüm baştan aşağı uzatıldı ve çeşitlendirildi

- **Bölümler yaklaşık 2,4 kat uzadı:** 50 kampanya bölümünün ortalama genişliği
  84 karodan 200,6 karoya çıktı (165–236 karo). Tek düz koşu süresi ortalama
  30 saniyeye, gerçek oynanış 45–65 saniyeye ulaşıyor; 50 bölümlük kampanya
  artık yaklaşık 15 dakika yerine 40–50 dakikalık bir yolculuk.
- **Tekrar eden kalıplar kırıldı:** Her bölüm 9–13 farklı bloktan oluşan kendi
  ritim zincirini kullanıyor. İğne koridorları, makas slalomları, kelebek
  koruları, çift yaylar, asansör + tahta adalar, hareketli köprüler, H2/H3/H4
  tahta yolları, çukurlar, salıncak halkaları ve süzülme boşlukları bölüm bölüm
  farklı sıralarla birleştirildi.
- **Daha fazla içerik:** Bölüm başına 30–44 yün, 1–4 yay, 2–8 iğne, 1–3 makas
  ve 2–4 kelebek; ustalık turlarında iki hareketli platform, normal bölümlerde
  bir hareketli platform var. 73 yay hücresinin tamamı güvenli inişli.
- **Dev engel arenaları büyüdü:** 10, 20, 30 ve 40. bölümler uzun bir yaklaşım
  parkuru, üç yıldız istasyonu ve geniş dev engel arenasıyla yeniden kuruldu.
- **Uzun dünyalar için manzara yoğunluğu:** 10 özgün manzara, zemin/platform
  desenleri, ışık huzmeleri, paralaks katmanları ve ortam parçacıkları bölüm
  genişliğine göre ölçekleniyor; uzun bölümlerde boş arka plan kalmıyor.
- **Doğrulama:** 50/50 bölüm hatasız/uyarısız, 50/50 Swift eşleşmesi, 73/73 yay
  yörüngesi, 7/7 günlük etap, Swift sözdizimi ve kod hijyeni temiz geçti.

## [1.7.2] - 2026-12-22

### İp Gücü artık gerçekten işe yarıyor

- **Üç yünde doluyor:** İp Gücü artık 2 yerine 3 yün toplayınca açılıyor.
  Yün çipindeki üç güç noktası birer birer doluyor; çip “GÜÇ” etiketiyle
  durumu gösteriyor, dolunca “İp Gücü / AKTİF” oluyor. Altın İp rüyasında
  her yün gücü başlatmaya devam ediyor.
- **Belirgin güçlendirme:** İp Gücü açıkken Yumak %42 daha hızlı koşuyor,
  %12 daha yükseğe zıplıyor ve havada daha çabuk yön değiştiriyor. Kamera
  daha ileriye bakıyor; Yumak’ın çevresinde nane kalkan halkası ve dönen
  yıldızlar beliriyor. Gösterge “Hız + Zıpla + Kalkan” yazıyor.
- **Tek seferlik kalkan:** İp Gücü açıkken iğne, makas veya sarılı kelebeğe
  çarpınca can gitmiyor; kalkan patlıyor, Yumak yukarı sıçrıyor ve güç sona
  eriyor. Çukur ölümlerini kalkan engellemiyor.
- **Süre uzatma:** Güç açıkken yün toplamaya devam etmek süreyi her yünde
  0,65 saniye uzatıyor (en fazla 8 saniye) ve ustalık zincirini büyütüyor.
- **Doğrulama:** 50/50 bölüm, 50/50 Swift eşleşmesi, 34/34 yay yörüngesi, 7/7
  günlük etap, Swift sözdizimi ve kod hijyeni denetimi temiz geçti.

## [1.7.1] - 2026-12-22

### Ortak görsel dil: topla / dokunma / dev görev yıldızı

- **Toplanabilirler ortak işaret taşıyor:** İplik çileleri, gizli düğmeler ve
  dev engel yıldızları artık aynı nane-kâğıt çift halkalı toplama işaretini,
  yumuşak süzülmeyi ve beyaz/altın yıldız parıltılarını kullanıyor. Toplanabilir
  paletinden mercan/pembe tonları çıkarıldı; iplik çileleri nane, lavanta,
  altın ve gök mavisi.
- **Tehlikeler ortak işaret taşıyor:** İğneler, dönen makaslar ve sarılı
  kelebekler aynı koyu-mercan çizgili tehlike tabanı üzerinde duruyor ya da
  yüzüyor; üçü de aynı mercan-amber ışıma ve nabızla çevrili. Mercan-amber
  ailesi artık yalnızca dokununca zarar veren nesnelerde kullanılıyor.
- **Dev görev yıldızları ayrı ve özel:** Altın yıldız madalyaları ortak nane
  toplama halkasını taşırken ek olarak altın ışık sütunu, yörüngedeki yıldızlar
  ve büyük altın yıldız parasıyla normal iplikten ayrılıyor; toplanınca dev
  engelin kilidine uçup yuvayı dolduruyor.
- **Doğrulama:** 50/50 bölüm, 50/50 Swift eşleşmesi, 34/34 yay yörüngesi, 7/7
  günlük etap, Swift sözdizimi ve kod hijyeni denetimi temiz geçti.

## [1.7.0] - 2026-12-22

### 50 bölüm artık 50 ayrı dünya gibi görünüyor

- **Her bölüme özel palet:** 50 bölümün tamamı kendi gökyüzü, ufuk ışıması,
  zemin, kenar, vurgu ve gölge renklerini kullanıyor. On farklı ruh hâli
  (nane sabahı, gül bahçesi, lavanta, gökyüzü, altın saat, çiçek, orman,
  alacakaranlık fenerleri, şeker gökyüzü, ay ışığı) bölüm bölüm değişen renk
  kaymalarıyla birleşiyor; art arda gelen hiçbir bölüm aynı görünmüyor.
- **On özgün sahne kurulumu:** Her bölüm kendi manzarasını alıyor: çatı katı
  atölyesi, cam sera, nilüfer göleti, fener festivali, uçurtma tepeleri, dev
  saat kulesi, yıldız rasathanesi, şeker bostanı, kâğıt tiyatrosu ve yıldızlı
  çatılar. Eski tekrar eden dünya süsleri oyun içinden kaldırıldı.
- **Zemin ve platformlar da dünyaya uyuyor:** Zemin üstü süslemeleri, platform
  desenleri, ip/tahta süsleri ve yuvarlak/köşeli detaylar bölümün dünyasına göre
  beş farklı stilde çiziliyor; alacakaranlık bölümlerinde aydınlık zemin ve
  ışık dengesi korunuyor.
- **Canlı ortam parçacıkları:** Her bölümde kendi hafif atmosferi var: yüzen
  yapraklar, ateş böcekleri, sabun baloncukları, düşen yapraklar, parıldayan
  yıldız tozları veya yavaş simler; “Hareketi azalt” tercihine uyuluyor.
- **Dev engel ve günlük etaplar:** Günlük etapların yedisi de kendi paleti,
  manzarası ve atmosferiyle eşleştirildi. Oyun mekaniği, 50 bölümün ızgaraları,
  tehlike renkleri, Yumak ve HUD okunabilirliği değişmedi.
- **Doğrulama:** 50/50 bölüm, 50/50 Swift eşleşmesi, 34/34 yay yörüngesi, 7/7
  günlük etap, Swift sözdizimi ve kod hijyeni denetimi temiz geçti.

## [1.6.5] - 2026-12-22

### Dev engel görevleri HUD’da görünür oldu

- **Üstte ikinci görev çipi:** Dev engel bölümlerinde üst rafın hemen
  altında altın yıldız rozetli “Dev engel • 0/3 yıldız” çipi görünüyor.
  Toplanan her altın yıldız madalyası bu çipteki üç yıldız yuvasından birini
  dolduruyor.
- **Toplananlar dev engelde kullanılıyor:** Madalya alınınca altın yıldız
  doğrudan dev engelin üç kilit yuvasına uçup birini dolduruyor ve dev engel
  sarsılıyor. Üçüncü yıldızda çip “3/3 • Zıpla!” durumuna geçiyor, dev engelin
  zayıf noktası açılıyor. Dev engel geçilince çip “geçildi” oluyor.
- **Doğrulama:** 50/50 bölüm, 50/50 Swift eşleşmesi, 34/34 yay yörüngesi, 7/7
  günlük etap, Swift sözdizimi ve kod hijyeni denetimi temiz geçti.

## [1.6.4] - 2026-12-22

### Tehlike ve toplanabilir dilleri netleştirildi

- **İğneler artık gerçekten sivri:** Mercan-amber tehlike paletindeki üç iğne,
  yuvarlak uçlar yerine tabandan incecik sivri uçlara daralan keskin üçgen
  biçiminde yeniden çizildi; taban çizgileri ve uyarı ışıması korundu.
- **Makas tuzağı tek tehlike dili:** Dönen makas tuzağındaki soluk çelik
  bıçaklar ve kırmızı halkalar karışıklığı kaldırıldı; bıçaklar, keskin uçlar
  ve halkalar mercan-amber tehlike ailesine boyandı, etrafına uyarı yayları ve
  ışıma eklendi.
- **Dev Makas yeniden çizildi:** İki uzun çapraz çelik bıçak, keskin uçlar,
  mercan kesim kenarı, büyük halkalı kollar ve altın perçinli açık makas
  siluetiyle net bir dev makas görünümü kazandı.
- **Sarı küçük parçalar artık altın yıldız madalyası:** Dev engel
  istasyonlarındaki belirsiz küçük kollar, büyük altın yıldız madalyasına
  dönüştü; nabız atan altın halka, yörüngedeki yıldızlar ve parıltılar
  “dokun ve topla” dilini kuruyor. Her madalya toplandığında dönüp nane
  onay rozeti kazanıyor; dev engel göstergesindeki üç yuva doluyor.
- **Doğrulama:** 50/50 bölüm, 50/50 Swift eşleşmesi, 34/34 yay yörüngesi, 7/7
  günlük etap, Swift sözdizimi ve kod hijyeni denetimi temiz geçti.

## [1.6.3] - 2026-12-22

### Bölüm geçişi çökmeleri ve boş ekranlar düzeltildi

- **Müzik geçişi güvenli hale getirildi:** Dünya değişimlerinde (10→11,
  20→21, 30→31, 40→41) iki ayrı müzik oynatıcısını aynı anda açıp kapatmak
  yerine tek müzik oynatıcısı ve yumuşak ses geçişi kullanılıyor. Efektler
  tek oynatıcıda sırayla çalıyor; ses grafiği yalnızca bir kez bağlanıyor.
- **Boş kalan bölümler için oyun sahnesi sağlamlaştırıldı:** SwiftUI
  `SpriteView` sarmalayıcısı yerine sahneyi doğrudan sunan bir `SKView`
  köprüsü kullanılıyor. Ekran düzeni değiştiğinde sahne yeniden sunuluyor ve
  gerekirse yeniden kuruluyor.
- **Sahne yaşam döngüsü tekilleştirildi:** Aynı karede hem görünüm
  çağrısıyla hem de sahne bağlanmasıyla dünya kurulması engellendi; dünya,
  kamera ve HUD katmanları her sunumda görünür ve opak tutuluyor. 0,9
  saniyelik kurtarma denetimi boş sahneyi kendiliğinden onarıyor.
- **Bellek sızıntısı giderildi:** Mola geri çağrısının sahneyi güçlü tutmasıyla
  oluşan döngü kırıldı; ekrandan çıkılan sahnelerin geri çağrıları temizlenip
  durduruluyor, böylece art arda bölümlerde biriken sahne ve dokular
  serbest kalıyor.
- **Doğrulama:** 50/50 bölüm, 50/50 Swift eşleşmesi, 34/34 yay yörüngesi, 7/7
  günlük etap ve kod hijyeni denetimi temiz geçti.

## [1.6.2] - 2026-12-22

### Mola ekranı yenilendi

- **Daha büyük ve şık mola kartı:** Küçük dikey kart yerine geniş yatay
  kompozisyon geldi. Yumuşak kâğıt degrade, sıcak altın/nane ışık lekeleri,
  kesik çizgili çerçevesi, oynanan Yumak görünümü ve duraklat rozetiyle
  tasarlandı.
- **Net bilgi hiyerarşisi:** Solda “Mola” başlığı, mod/dünya etiketi ve
  örneğin “Bölüm 46 • Balon Geçidi” biçiminde bölüm adı; sağda büyük
  **Sürdür** düğmesi ile **Baştan** ve **Çıkış**. Ayarlar ve mekanik
  açıklamaları molada yer almıyor.

### Sol başlangıç artık uçurum değil

- **Kesintisiz başlangıç zemini:** Kameranın sol taraftaki ekstra sahne payı,
  seviyenin kendi zemin dokusuyla (üst çizgi, ışık, desen ve platform süsleri)
  devam eden sağlam bir başlangıç apronuyla dolduruldu. Bölüm artık solda boş
  uçurumla başlamıyor.
- **Sol sınır güvencesi:** Yumak aprona çıktıktan sonra görünür çerçevenin sol
  kenarında yumuşak biçimde durduruluyor; sola yuvarlanınca düşmüyor. Bu
  düzen 50 bölümün tamamında aynı.

### Yün toplama öne çıkarıldı

- **HUD yün sayacı büyüdü:** Üst rafın ana hedefi olan yün çipi 92×38’den
  112×46’ya çıkarıldı; nane ışıması, belirgin çerçeve, daha büyük yün çilesi
  simgesi, kalın sayı yazısı ve daha okunaklı güç noktaları eklendi. Dar
  ekranlarda diğer çiplerden daha büyük kalacak şekilde ölçekleniyor.
- **Toplanabilir yünler güzelleşti:** Dünyadaki yün çileleri %15 büyütüldü;
  yumuşak nabız atan halka, geniş ışıma, büyük beyaz parıltı ve altın kıvılcım
  eklendi. Özellikle üst platformlarda ve kalabalık gökyüzlerinde daha net
  görünüyor.

## [1.6.1] - 2026-12-17

### Arayüz ve mola ekranı

- **Oyna düğmesi büyütüldü:** Ana ekrandaki altın “Oyna” düğmesi kompakt
  düzende 124×48, geniş düzende 148×52 boyutuna ve daha okunaklı bir yazıya
  kavuştu; hâlâ her ekrana sığan kompakt bir düğme.
- **Mola ekranı sadeleşti:** Molada artık ses/kontrol ayarları ve mekanik
  açıklamaları yok. Yalnızca “Mola” başlığı, kapat düğmesi, o an oynanan
  bölüm/mode bilgisi ve **Sürdür / Baştan / Çıkış** düğmeleri var.
- **Hangi bölümdeyim?** Mola ekranı kampanyada “Bölüm 46 • Balon Geçidi”
  gibi bölüm numarası ve adını; günlük modda “Günün Oyunu • Özel etap” ve
  etap adını; Kafa Dağıt’ta mod ve bölüm adını gösteriyor.

### Görünürlük ve kararlılık

- **Üst HUD yazıları garanti altında:** HUD katmanının başlangıçta saydam
  başlayıp sonradan belirmesine yol açan animasyon kaldırıldı; üst raf artık
  her karede görünür ve opak tutuluyor, güvenli alan kaynaklı kaymalara karşı
  ekran içine sınırlandı. 46. bölümde eksik kalan üst yazılar için bu yol
  kapatıldı.
- **Yumak her zaman görünür:** Yumak’ın giriş animasyonu artık saydamlıktan
  başlamıyor; ilk kareden itibaren görünür ve canlı oyunda her karede
  görünürlük/ölçek güvencesi denetleniyor. 45. bölümdeki kaybolma şüphesine
  karşı görünürlük zinciri sağlamlaştırıldı.
- **Tüm 50 bölüm denetlendi:** Doğuş noktası zemini, doğuş alanında tehlike
  veya hareketli platform çakışması, satır genişlikleri, HUD başlık sığması ve
  cihaz bazlı doğuş görünürlüğü 50/50 bölümde hatasız doğrulandı.

### Kelebek tutarlılığı

- **Özgür kalan kelebek artık aynı aileden:** Kırmızı-mercan kelebeğin üstüne
  zıplanınca uçan mor-yeşil pastel kelebek kaldırıldı. Özgür kelebek de aynı
  yuvarlak kanat silueti, mercan-amber-kanarya paleti ve yumuşak yüzüyle
  çiziliyor; yalnızca saran yün, uyarı ışığı ve yıldızı kalmıyor.

## [1.6.0] - 2026-12-17

### Oyun hissi ve yumuşak animasyonlar

- **Sayfa geçişleri yumuşadı:** Menü sayfaları hafif ölçek ve yukarı kayma ile
  açılıp kapanıyor; oyun ekranı sade bir opaklık geçişiyle geliyor. Sonuç
  ekranındaki sanat ve panel yay animasyonuyla beliriyor, puan hem yeni rekor
  hem normal sonuçlarda sıfırdan hedefe sayılıyor.
- **Bölüm açılışı:** Oyun başlarken kısa, yumuşak bir açılış perdesi ve HUD
  süzülmesi var; Yumak sahneye küçük bir esneme ve parıltıyla geliyor.
- **Kamera takibi:** Yatay bakış öne yumuşatıldı, dikey takip nefes alır gibi
  yavaşladı. Düşüş sonrası yeniden doğuşta kamera artık ışınlanmıyor; kısa bir
  süzülmeyle yeni noktaya geliyor. “Hareketi azalt” açıksa sarsıntı ve konum
  animasyonları devre dışı kalıyor.
- **Yumak’ın hareket hissi:** Koşarken hafif öne eğilme, zıplama/iniş
  esnemesi ve yumuşatılmış gölge takibi eklendi; gölge hıza göre hafifçe
  uzuyor.
- **Küçük geri bildirimler:** Yay fırlatışında halka ve toz, bayrak
  açılışında can kalbi nabzı, sepete girişte üç renkli kutlama halkası,
  yeniden doğuşta yumuşak iniş halkası eklendi.

### Dünya bazlı müzik, yumuşak sesler ve ses seviyeleri

- **Her dünyaya özel sakin müzik:** Yün Atölyesi (sıcak müzik kutusu),
  Düğmeler Diyarı (ahşap marimba), İplik Fabrikası (akan arpej), Dev Makine
  (yumuşak saat tıkırtısı), Büyük Sepet (hafif ninni) ve Günün Oyunu/rüya
  sahneleri (parıltılı döngü) için ayrı, kesintisiz döngüler üretildi.
  Döngülerin içinde her dünyaya özgü çok hafif ortam katmanı da var.
- **Yumuşak efektler:** Zıplama, toplama, kombo, yay, çarpma, iniş, bayrak,
  gizli ip, hız ve bitiş sesleri daha sıcak zarf ve harmoniklerle yeniden
  yazıldı; iki müzik ve üç efekt kanalı sayesinde sesler birbirini kesmiyor.
- **Yumuşak geçişler:** Dünya değişimlerinde müzik çapraz geçiş yapıyor.
  Mola ekranında, uygulama arka plana geçtiğinde ve telefon aramasında müzik
  otomatik olarak kısılıyor; dönünce yumuşakça yükseliyor.
- **Ayarlar:** “Müzik sesi” ve “Efekt sesi” sürgüleri eklendi; değişiklikler
  anında uygulanıyor. Müzik kapalıyken müzik sürgüsü pasif görünüyor.

### Görsel derinlik ve dünya kimlikleri

- **Ayrı gökyüzü paletleri:** İplik Fabrikası artık atölyeyle aynı gökyüzünü
  kullanmıyor; kendi serin nane-turkuaz paletine, Büyük Sepet ise kendi
  havadar gök mavisi-şeftali paletine sahip. Günlük etapların yedisi de farklı
  gökyüzü tonlarıyla eşleşiyor.
- **Işık ve gölge karakteri:** Her dünyanın sıcak veya soğuk ana ışığı ve
  derin gölge tonu arka plana yumuşak gradyanlarla eklendi; ışık huzmeleri
  dünyaya göre renk, genişlik ve yoğunluk değiştiriyor.
- **Canlı arka plan:** Yavaşça nefes alan ışık kümeleri, dikey kamera
  paralaksı, sırayla süzülen balonlar, dönen dişliler, salınan yaprak
  kümeleri, düğmeler ve makaralar eklendi. Tüm yeni hareketler “Hareketi
  azalt” tercihine saygılı.

### Tipografi, marka ve derleme düzeltmeleri

- **Daha sade hiyerarşi:** Ana ekrandan gereksiz küçük etiketler kaldırıldı,
  istatistik ve “Kafa Dağıt” başlıkları sadeleşti. Bölüm seçimindeki “sıradaki
  bölüm” kartı tek belirgin başlık ve dünya etiketiyle sadeleştirildi. Sonuç
  ekranında günlük moda ait tekrar eden metinler azaltıldı.
- **Mağaza görselleri:** Tanıtım görseli 50 bölüm, 7 günlük etap ve Kafa Dağıt
  bilgileriyle yeniden üretildi; mağaza metinleri güncel oyunla uyumlu hale
  getirildi. Açılış ekranı ve ikon yeni yumuşak sanat yönüyle doğrulandı.
- **Derleme düzeltmeleri:** Kelebek çizimindeki tanımsız `dangerLight`
  referansı ve günlük süslemedeki `starPath` sayı türü uyuşmazlığı giderildi.

## [1.5.2] - 2026-12-17

### Günlük mod ve tekrar oynama düzeltmeleri

- **Günlük en iyi puan artık güne özel:** Önceki günün/etabın rekoru yeni
  günün puanıyla kıyaslanmıyor; gün değişince günlük rekor sıfırlanıyor ve
  “Günün en iyisi” yalnızca o günün en iyi skorunu gösteriyor.
- **Gece yarısı yenilemesi:** Ana ekran açıkken 30 saniyelik zamanlayıcı gün
  değişimini yakalıyor; günlük etap ve hedef otomatik yenileniyor. Gece yarısını
  geçen günlük tur, başladığı güne kaydediliyor; yeni günün etabı yanlışlıkla
  tamamlanmış sayılmıyor.
- **Günlük kart tekrar oynanabilir:** Günün Oyunu tamamlandıktan sonra ana
  ekrandaki kart kilitlenmiyor; “Tamam • Tekrar oyna” durumuna geçip aynı özel
  etabı yeniden başlatabiliyor.
- **Gizli ip günlük ve ekstra turlarda ödüllü:** Günlük/ekstra turlarda bulunan
  gizli `*` artık +100 puan veriyor; kampanya ilerlemesine yazılmıyor.

### Çocuk dostu yumuşak tehlike tasarımları

- **Sert kırmızı yerine sıcak mercan-amber paleti:** Kelebek, makas ve iğneler
  korkutucu kan kırmızısından uzak, yumuşak mercan/turuncu/amber tonlarına
  geçti. Renkler hâlâ Yumak’ın pastel tonlarından ve yün toplama öğelerinden
  net biçimde ayrışıyor.
- **Kelebek yumuşadı:** Sivri kanatlar, öfkeli kaşlar ve dikenli anten uçları
  kaldırıldı; yuvarlak kanatlar, yumuşak yüz ve sıcak renkli sargılar geldi.
  Nasıl Oynanır başlığı “Kelebeğin üstüne zıpla” olarak yumuşatıldı.
- **İğneler yumuşadı:** Sivri üçgen dikenler yerine yuvarlatılmış mercan
  iğneler, sıcak uçlar ve çizgili yumuşak taban kullanılıyor.
- **Makas yumuşadı:** Mercan kulplar, sıcak amber kenarlar ve yumuşak uyarı
  yaylarıyla çocuk dostu ama tehlikesi açık bir görünüm kazandı.

### Oyun içi bilgi kalabalığı azaltıldı

- **Bölüm başlangıç kartları kaldırıldı:** Her bölümde açılan büyük görev
  kartı artık gösterilmiyor; HUD’daki bölüm adı yeterli.
- **Mekanik tabelaları ve otomatik ipuçları kaldırıldı:** İğne/makas/kelebek/
  asansör tabelaları, başlangıç ipucu çipleri, paraşüt/asansör/salıncak/rüya
  bildirimleri, yün toplama, kombo, bayrak, yeniden doğma ve bitiş toast’ları
  kapatıldı.
- **Sadece ilk bölümde küçük öğretici bilgisi:** İlk kez oynanan 1. bölümde
  küçük üst ipucu çipi adım adım kontrolü öğretiyor; diğer bölümler, günlük ve
  ekstra turlar tamamen sade başlıyor. HUD’daki kalp, yün, süre ve bölüm adı
  gibi temel göstergeler korunuyor.

## [1.5.1] - 2026-12-17

### Günün Oyunu haftanın 7 gününe çıktı

- **Her güne ayrı özel etap:** Günlük mod artık 7 kampanya-dışı etapla dönüyor;
  haftanın her günü farklı bir etap ve eşleşen rüya kuralı açılıyor, 8. gün
  tekrar 1. etaba dönüyor. Yeni etaplar: **Fener Yolu** (Hafif Yün),
  **Kurdele Tepesi** (Çift İp) ve **Yıldız Yağmuru** (Altın İp). Günlük
  etapların tamamı 7/7 hatasız/uyarısız doğrulandı.

### Tehlikeler artık ortak kırmızı-turuncu tehlike dili kullanıyor

- **Kelebek düşmanı yeniden tasarlandı:** Pastel nane/lavanta kanatlar yerine
  doygun kırmızı-turuncu, sivri uçlu kanatlar, koyu dış hat, uyarı şeritleri,
  öfkeli gözler ve kırmızı yün sargılar kullanıyor. Yumak’ın pastel renkleriyle
  ve altın/nane yün toplama öğeleriyle karışmıyor. Üstüne inince ortaya çıkan
  özgür kelebek yumuşak pastel renklerde kalıyor.
- **Makas:** Kırmızı kulplar, kırmızı-sıcak bıçak kenarları, uç parlaması ve
  dönen turuncu uyarı yaylarıyla çarpınca can yakacağı ilk bakışta belli.
- **İğneler:** Kırmızı-turuncu sivri dikenler, çizgili tehlike tabanı ve nabız
  gibi atan uyarı halkasıyla yeniden çizildi.
- **Uyarı tabelaları:** İğne, makas ve kelebek tabelaları aynı tehlike rengini
  kullanıyor; “Çarpma • üstünden zıpla / zıplayarak geç” yönlendirmesi veriyor.
  Nasıl Oynanır ekranındaki kelebek görseli de yeni tasarımla eşleşiyor.

### Çiçekler artık toplanabilir eşya gibi görünmüyor

- **Arka plan çiçekleri yapraklara dönüştü:** Parıltılı merkezli, toplanabilir
  yün/düğme izlenimi veren çiçek başları kaldırıldı. Gökyüzü sürprizleri sarkan
  yaprak demetleri, dev arka plan yaprakları ve sarmaşık filizleriyle
  değiştirildi; çardak çiçekleri küçük yaprak kümelerine dönüştürüldü.
- **Toplanabilirler netleşti:** Toplanabilir yünler yalnızca altın/nane
  çift ilmekli iplik görünümüyle kalıyor; arka plan bitkileri soluk yeşil ve
  düşük kontrastlı.

## [1.5.0] - 2026-12-17

### Günün Oyunu kendi özel bölümleriyle ayrı bir mod oldu

- **Kampanya bölümleri artık Günün Oyunu olarak açılmıyor:** Günlük mod için
  kampanyadaki 50 bölümden tamamen bağımsız dört özel etap eklendi:
  **Bulut Bahçesi** (Hafif Yün), **İkiz Kuleler** (Çift İp), **Mıknatıs
  Çarşısı** (Yün Mıknatısı) ve **Altın Çilek Avı** (Altın İp). Her gün bir
  özel etap ve ona eşlik eden rüya kuralı seçiliyor; etap adı, gökyüzü,
  altın günlük madalyonu, HUD başlığı, açılış kartı ve sonuç ekranı bu moda
  özel. Günlük turlar kampanya ilerlemesine, yıldızlarına veya gizli
  düğmelerine yazılmıyor; yalnızca günlük seri ve günlük en iyi puanı tutuluyor.
- **Eski günlük kaydı onarılıyor:** Önceki sürümden kalan kampanya indeksi
  geçersiz sayılıp güvenli biçimde özel günlük etabına çevriliyor.

### Ana ekran sadeleşti ve “Kafa Dağıt” turları eklendi

- **Kocaman Oyna düğmesi kaldırıldı:** Yerine kompakt altın “Oyna” düğmesi ve
  yanında “Kaldığın yer: Bölüm X • Ad” bilgisi geldi.
- **Üç yeni hızlı tur:** **Sakin Tur** (tuzaklar zararsız, düşünce can
  kaybı yok), **Hızlı Tur** (hedef süreye karşı) ve **Rastgele** (açık normal
  bölümlerden karışık seçim). Sakin ve Hızlı turlar kampanya ilerlemesine
  yazılmaz; kendi sonuç ekranı, tekrar oynama ve ana ekrana dönüş akışıyla
  gelir.

### Yumak hiçbir bölümde kaybolmuyor

- **Yüksek rotalarda kamera artık yukarı kayıyor:** Sabit dikey çerçeve
  yüzünden H4/H6 platformlarından yapılan zıplamalar, yay fırlatışları ve
  günlük çift zıplama Yumak’ı ekranın üstünden çıkarabiliyordu. Kamera zemin
  çerçevesini koruyor, ancak Yumak üst sınıra yaklaşınca yalnızca gerektiği
  kadar yukarı kayıp düşüşte yumuşakça geri iniyor.
- **Doğum noktası ve dış hat:** Sol sahne payı 340 dünya puanına çıkarıldı;
  Yumak en solda bile yön tuşlarının altında kalmıyor. Klasik Yumak’ın ince
  mürekkep konturu korunuyor; görünürlük nöbetçisi artık sarsıntı ofsetini de
  hesaba katıyor, ölçek/saydamlık sıfırlanmasını ve 44 pt güvenli ekran payını
  denetliyor.

### 50 bölümün kimlik geçişi tamamlandı

- **Tekrar eden 12 bölüm yeniden yazıldı:** 13 (Gizli Düğme Sarayı), 21
  (Dönen Makaralar), 25 (Rüzgâr Tüneli), 31 (Dişli Köprüleri), 34 (Büyük Makine
  Kaçışı), 36 (Dişli Rüzgârı), 37 (Gölge Dişlisi), 41 (Sepete Giden Yol), 42
  (Balonların Şehri), 44 (Son Büyük Kaçış), 48 (Son Sıçrayış) ve 49 (Son Işık)
  artık aynı blok zincirini paylaşmıyor. Yeni dağılım: 18 normal bölümde hiç
  hareketli platform yok; 29 bölümde yay (34 yay hücresi), 23 bölümde yatay
  köprü/platform, 16 bölümde asansör, 11 bölümde salıncak var; toplam 42
  hareketli platform. Beş süzülme bölümünün her biri farklı bir süzülme
  senaryosu sunuyor.
- **Doğrulama:** 50/50 kampanya bölümü hatasız/uyarısız, 34/34 yay güvenli
  iniş, dört günlük özel etap hatasız/uyarısız doğrulandı.

## [1.4.4] - 2026-12-17

### 44–46, Ustalık ve Günün Oyunu görünürlüğü düzeltildi

- **Açık bahçe zeminlerinde Yumak’ın dış hattı güçlendirildi:** Klasik
  `YarnGlyph` çizimi topun taban çemberini neredeyse tamamen örtüyor, geriye
  yalnızca saç teli kadar bir kenarlık kalıyordu. Büyük Sepet ve Düğmeler
  Diyarı gibi açık pastel zeminlerde bu ince kenarlık kayboluyordu. Menüdeki
  Yumak işaretiyle aynı şekilde, glyph’in üstüne tek ve ince mürekkep dış
  konturu eklendi. Ekstra kalın halka, ışıma veya ayrı çember yok; topun
  kendi siluetinin bir parçası.
- **Yumak doğumda yön tuşunun altında kalmıyor:** Büyük dokunmatik pedler
  telefonda sol yön tuşunu doğum noktasının tam üstüne getiriyordu. Kamera
  başlangıç çerçevesine 260 dünya puanı sol sahne payı eklendi; zemin, gökyüzü
  gradyanı, atmosfer bandı, sahne yıkaması ve şeritler bu payı kapsayacak
  şekilde uzatıldı. Yumak artık bölüm açılır açılmaz pedlerin sağında ve net
  görünüyor.
- **Günün Oyunu artık ustalık veya dev engel bölümü seçmiyor:** Günlük seçim
  yalnızca normal bölümler arasından yapılıyor; ustalık turları ve boss
  arenaları günlük seçime girmiyor. Önceki sürümden kalan geçersiz günlük
  indeksi (ustalık bölümünü gösteren kayıt) açılışta otomatik onarılıyor.
- **Günlük mod etiketleri ayrıştırıldı:** Günün Oyunu’nda HUD başlığı, bölüm
  açılış kartı, ipucu, rüya bildirimi, bitiş bildirimi ve sonuç ekranı
  “Ustalık turu” yerine “Günün Oyunu” diyor. Günlük hedefi ve rüya kuralı
  korunuyor; ustalık turları yalnızca kendi bölüm karolarından normal
  davranışıyla açılıyor.

## [1.4.3] - 2026-12-16

### Ana ekran sadeleşti: sabit, modern ve duruma göre değişmeyen düzen

- **Duruma göre değişen “ATKI TAMAM / USTALIK” yazıları kaldırıldı:** Ana ekran
  artık ilk açılışta da, ilerledikçe de aynı düzeni ve aynı başlıkları gösteriyor.
  Sol kahraman panelinde sabit “EL YAPIMI YÜN DÜNYASI” etiketi, modern yuvarlak
  yazıyla “Kendi yolunu ör.” başlığı ve sabit tanıtım cümlesi var.
- **Ustalık Turu kısayolu ana ekrandan kaldırıldı:** Daha önce yalnızca belirli
  bölümler açılınca görünen küçük “Ustalık Turu” düğmesi ana ekran düzenini
  değiştiriyordu. Ustalık bölümleri Bölümler ekranından oynanmaya devam ediyor;
  ana ekran artık her zaman aynı.
- **Modern istatistik kartları:** Küçük yıldız/taç etiketleri yerine üç eşit
  genişlikte cam kart geldi: **BÖLÜM**, **YILDIZ**, **DOKUMA**. Altında tam
  genişlikte, altın geçişli tek “Oyna” düğmesi duruyor.
- **Sağdaki dünya kartı yenilendi:** “Mırmır’ın Dünyaları” yuvarlak modern
  başlıkla yazılıyor; sabit “5 DÜNYA • 50 BÖLÜM” etiketi, “TAMAMLANAN” ilerleme
  sayacı, yıldız sayacı, ilerleme çubuğu ve dünya noktaları korunuyor. “ATKI” ve
  taç sayaçları kaldırıldı.
- **Oyun düğmesi sabit:** “Başla / Oyna” durum değişimi kaldırıldı; düğme her
  zaman “Oyna” diyor.

## [1.4.2] - 2026-12-16

### Bazı bölümler, Ustalık Turu ve Günün Oyunu’nda kaybolan Yumak düzeltildi

- **Her oyuna girişte yepyeni sahne kimliği:** `YumakGameView` artık yalnızca
  bölüm numarasına göre değil, her başlatmada artan bir `gameSession` kimliğine
  göre oluşturuluyor. Aynı bölümü tekrar oynama, sonraki bölüme geçme, Ustalık
  Turu ve Günün Oyunu gibi girişlerde SwiftUI eski oyun ev sahibini/durumu tekrar
  kullanamıyor; her seferinde temiz sahne, yeni dünya ve görünür Yumak kuruluyor.
- **Tüm başlatma yolları tek kapıdan geçiyor:** Ana ekrandaki Oyna, bölüm kartı,
  sıradaki bölüm, sonuç ekranındaki tekrar oyna/sıradaki bölüm, Ustalık Turu ve
  Günün Oyunu artık `beginGame(...)` çağırıyor; günlük mod, öğretici ve bölüm
  indeksi aynı anda tutarlı biçimde ayarlanıyor.
- **Görünürlük güvencesi güçlendirildi:** `ensureBallVisible()` her canlı karede
  topu ve görsel katmanını worldLayer’a yeniden bağlıyor, gizliliği ve saydamlığı
  sıfırlıyor, kamera çerçevesi dışında kalırsa odağı geri alıyor.

## [1.4.1] - 2026-12-16

### Bölüm ekranı sadeleşti, sıradaki bölüm kartı kompaktlaştı, Yumak büyüdü

- **Bölüm karolarındaki köşe simgeleri kaldırıldı:** Rüzgâr, şimşek, kronometre,
  taç, salıncak ve gereksiz gizli-ip noktası gibi sağ/sol köşe rozetleri silindi.
  Karolar artık yalnızca bölüm numarası ve üç yıldıza odaklanıyor; yıldızlar
  ekran boyuna göre 9.5–13 pt'ye büyütüldü.
- **Sıradaki bölüm kartı kompaktlaştı:** Üstte gereksiz yer kaplayan büyük kart,
  iki satırlı ~56 pt yüksekliğinde zarif bir bara dönüştü. Solda küçük bölüm
  rozeti, ortada “Sıradaki bölüm / dünya / bölüm adı” ve sağda yıldızlar, hedef
  süre ile oynat düğmesi var. Bölüm ekranının üst boşlukları da azaltıldı; tahta
  daha yukarıda başlıyor.
- **Yumak büyütüldü:** Kamera çerçevesi ve zemin görünürlüğü korunurken klasik
  Yumak çizimi fizik topunun içinde %16 büyütüldü ve zemine oturacak şekilde
  hafif yukarı hizalandı. Çarpışma yarıçapı değişmedi; telefonlarda Yumak artık
  daha belirgin ve sevimli görünüyor.

## [1.4.0] - 2026-12-16

### Bölüm Kimliği: 50 bölümün her biri kendi yıldızı, gökyüzünde görsel sürprizler

- **Her bölüme zorunlu bir imza mekanik:** 50 bölüm baştan yazıldı; artık her
  bölüm “yay → köprü → tehlike” iskeletini tekrarlamıyor. Klasik koşu (1), iğne
  koridoru + tek köprü (2), asansör hazinesi + H4 gökyüzü tahtası (3), makas
  slalomu + yay (4), çift yaylı gökyüzü yolu (5), salıncak feribotu + ada (6),
  fırtına denemesi (7), iki katlı tahta yol (8), asansör + köprü kaçışı (9) gibi
  her bölümün kendi ritmi var.
- **Tekrar ciddi biçimde azaldı:** Yay bulunan bölüm sayısı 45’ten 25’e, toplam
  yay hücresi 51’den 32’ye, hareketli platform sayısı 47’den 40’a indi. 18 normal
  bölümde hiç hareketli platform yok. 25 bölümde yay, 21’inde köprü, 15’inde
  asansör, 12’sinde salıncak, 4’ünde çift yay var; 33 bölümde yükseltilmiş tahta
  yolları kullanılıyor. Normal bölümler 50–101 karo ve 9–18 yün (boss arenaları
  46–52 karo, 7–8 yün) içeriyor.
- **Yeni kimlikler:** Dünya 2’de 8 kelebekli festival (14), 12 karo salıncaklı
  feribot (15) ve çift köprü (11); Dünya 3’te üçlü tahta tünel (22), çift hızlı
  köprü (24), boşluk üstünde salıncak kestirmesi (29); Dünya 4’te zıplayan tepe
  sırası (35), çift yaylı gökyüzü hattı (36) ve saf tehlike koridoru (39); Dünya
  5’te dokuz kelebekli festival (45), salıncak feribotu (46), çift yay koşusu (48)
  ve Mırmır finali (50) öne çıkıyor.
- **Gökyüzünde görsel sürprizler:** Yeni `addLevelSurprise()` sistemiyle her
  bölümün gökyüzüne sekiz dekor ailesinden biri geliyor: renkli bayrak flamaları,
  dönen rüzgâr gülleri, sarkan yıldız fenerleri, düğme çiçekleri, halkalı yün
  gezegenleri, süzülen bulut kümeleri ve dalgalanan gökyüzü kurdeleleri. Hepsi
  oynanışın arkasında, çarpışmasız ve okunurluğu bozmadan hareket ediyor.
- **Stabilite korundu:** Altı boş ada, yaylı platoda tehlike, sabit olmayan
  kamera ve kontrolsüz yay davranışı yok. 50/50 bölüm doğrulayıcıdan **hatasız
  ve uyarısız** geçti; 32 yay hücresinin tamamı güvenli zemine indi; süzülme
  bölümleri gerçekten paraşüt istiyor. Ayrıntılı harita: `design/level-map.md`.

## [1.3.2] - 2026-12-16

### Klasik Yumak, makas görünümü, HUD ferahlığı, bölüm ekranı ve hikâye düzeltmeleri

- **Klasik Yumak geri döndü:** Oyun içindeki Yumak artık menülerdeki beğenilen
  klasik `YarnGlyph` görünümünü kullanıyor: koyu yün tabanı, ayrıntılı açık renk
  yün deseni, ince tek kenarlık ve yumuşak parlama. Yeni çizilen yüz/gövde kaldırıldı;
  oyun içi, Nasıl Oynanır ve Yumak değiştirme ekranı aynı tasarımı paylaşıyor.
- **Makaslar artık makasa benziyor:** Dönen tehlike yeniden çizildi: çapraz duran
  iki sivri çelik bıçak, ortada altın vida ve altta iki kırmızı parmak halkası.
  Yavaş dönüş korunuyor; silüet ilk bakışta makas olarak okunuyor.
- **Ustalık Turu ve Günün Oyunu:** Her oyuna girişte sahne baştan yapılandırılıyor
  (`prepareForPresentation`): bölüm, skin, taç sayısı, öğretici ve günün rüya
  değiştiricisi (yerçekimi dahil) yeniden uygulanıp dünya sıfırdan kuruluyor.
  Eski sahne durumundan kalan gizli/kayıp Yumak sorunu bu modlarda da bitti.
- **HUD ve kalpler:** Kalp yolu klasik simetrik altı eğrili kalp olarak yeniden
  çizildi; üç kalp büyütüldü ve ferah kapsüle ortalandı. Üst raf ekranın üstünden
  52 pt aşağı alındı; kapsüller 38 pt yüksekliğe çıkarıldı, yün/süre kapsülleri
  genişletildi ve aralarındaki boşluk artırıldı. Duraklat düğmesi aynı merkez
  hattına hizalandı; dar ekranlarda yan kapsüller orantılı küçülüyor.
- **Bölümler ekranı:** Bölüm karoları yumuşak gradyanlar, gölge ve yuvarlatılmış
  köşelerle yenilendi. Yıldızlar 6.5 pt'den ekran boyuna göre 8.5–12 pt'ye
  büyütüldü; dolu yıldızlar altın parıltılı, boş yıldızlar daha okunur. Dünya
  şeritleri renkli gradyan ve gölgeyle öne çıkarıldı; sıradaki bölüm kartındaki
  yıldızlar da büyütüldü.
- **Ana ekran:** Mırmır’ın arkasındaki yeşilimsi ışıma ve yeşil kurdele kaldırıldı;
  kahraman kartı koyu lacivert/mor gradyana, mor–altın atkı kurdelesine geçti.
  Mırmır büyütüldü; atkısı parlak mor, altın kenarlı ve belirgin. “Yumak” yazısı
  yuvarlak, kalın, altın geçişli modern bir başlıkla yenilendi.
- **Hikâye:** İlk sahnede Mırmır atkısı boynunda görünüyor. İkinci sahnede atkı
  parçalanmış halde etrafa dağılmış ve Mırmır atkısız çiziliyor; böylece atkının
  kayboluşu hikâyenin akışına uygun okunuyor.

## [1.3.1] - 2026-12-16

### Oynanış stabilizasyonu: görünür Yumak, sabit kamera, güvenli yaylar

- **Yumak artık gerçekten görünür ve sade:** Varsayılan Yumak tamamen yerel
  şekillerle yeniden çizildi: tek parlak renkli gövde, ince tek kenarlık, yumuşak
  parlama, yün bandı ve iki gözlü gülen yüz. Dış görsel dosyaya bağımlılık yok.
  Gövde her zaman dünyanın en üstünde; her canlı karede görünürlük zorlanıyor.
- **Kalın çemberler kaldırıldı:** Yumak’ın etrafındaki koyu arka disk, çift kalın
  çerçeve, altın konum halkası ve ekstra ışıma katmanları tamamen silindi.
  Yalnızca gövdenin ince kenarlığı ve başlangıçta bir kez beliren kısa süreli
  başlangıç işareti kaldı. Koruma halkası ve hız halkası da inceltildi.
- **Zemin artık kaybolmuyor:** Kamera dikeyde zıplamıyor veya yukarı kaymıyor.
  Telefonda dünya hafifçe uzaklaştırılarak tüm oyun yüksekliği (zemin, H3/H4
  yolları ve zıplamaları) ekrana sığdırılıyor; kamera yalnızca yatayda takip
  ediyor. Yüksel, zıpla veya asansöre bin; zemin her zaman ekranda kalıyor.
- **Yay (trambolin) sorunu bitti:** Yay artık çarpışan bir engel değil, sensör.
  Yumak yaya takılmıyor, kaymıyor; yay onu tek seferde ileri (solda basılıysa
  sola) 360 pt/sn yatay ve 1080 pt/sn dikey hızla fırlatıyor. Yerinde tekrar tekrar
  zıplama döngüsü yok. 51 yay hücresinin tamamı için gerçek yörünge simüle edildi;
  hepsi güvenli platoya/tahtaya indi. Yay platolarındaki tehlikeler kaldırıldı.
- **Bölümler sadeleştirildi ve güvenli hale getirildi:** Hareketli platform sayısı
  80’den 47’ye indirildi; normal bölümlerde en fazla bir, ustalık turlarında iki
  hareketli platform var. Fazla köprüler/asansörler güvenli düzlüğe çevrildi,
  asansördeki gizli ipler düzlükte erişilebilir kaldı. 24 adet “altı boş” ada
  kaldırıldı; yükseltilmiş tahtaların altında artık zemin var. H4 gizli ipleri
  HUD rafının altında kalmaması için bir karo indirildi.
- **Doğrulama:** 50/50 bölüm hatasız ve uyarısız geçti; Swift verisi birebir
  eşleşiyor, `swiftc -parse` temiz, sürüm ve kod hijyeni kontrolleri tamam.
  Ayrıntılı bölüm haritası: `design/level-map.md`.

## [1.3.0] - 2026-12-16

### Görünür Yumak, baştan tasarlanan dinamik 50 bölüm ve HUD cilası

- **Yumak artık dünyadaki tek SpriteKit topu:** 1.2.0/1.2.1'de top gizlenip
  SwiftUI `TimelineView` katmanına taşınmıştı; cihazda bu katman çizilmediği
  için Yumak görünmüyordu. Gizli SpriteKit kopyası, SwiftUI top katmanı,
  ekran-uzayı takipçisi ve kullanılmayan HUD yedeği tamamen kaldırıldı.
  Yumak artık kendi gövdesi, yüzü, yün kuyruğu, gölgesi, paraşüt kanopisi ve
  koruma halkasıyla tek parça olarak dünyada çiziliyor. Her canlı karede
  `ensureBallVisible()` görünürlüğü zorluyor; top yalnızca hata kartı açıkken
  gizleniyor, sepet yakalama ve final kutlaması boyunca görünür kalıyor.
- **50 bölüm baştan, gerçek hareketle tasarlandı:** Her bölüm artık kendi ritminde
  zincirlenen oynanış bloklarından oluşuyor: tepeler, iğne/makas/kelebek
  grupları, yayla çıkılan H3–H4 platolar, hareketli köprüler, asansörle çıkılan
  H4 gökyüzü yolları, dipsiz boşluklar üzerinde yüzen ada sıraları ve isteğe
  bağlı salıncak halkaları. Normal bölümler 74–101 karo, boss arenaları 46–52
  karo genişliğinde; 12–19 yün (boss arenalarında 7–8) ve her bölümde bir gizli
  dokuma ipi var.
- **Dünya dünya yeni ritim:** Dünya 1 ilk bölümden itibaren tepe, tehlike, yay,
  köprü ve asansör/ada çeşitlemelerini kullanıyor. Dünya 2 adalar, asansör
  sarayı, salıncaklı köprüler ve iki süzülme boşluğuyla ilk paraşüt turunu
  veriyor. Dünya 3 dönen makara halkaları, tünel adaları, hazine odası, üç hızlı
  köprü ve yaydan H3 ada yoluna çıkışı işliyor. Dünya 4 üç dişli köprüsü, dev
  süzülme boşluğu, H3/H4 gökyüzü yolları ve gölge turlarıyla yoğunlaşıyor.
  Dünya 5 çift yaylı gökyüzü sıçrayışı, yedi kelebekli festival, üç boşluklu son
  süzülme ve Mırmır finaliyle kapanıyor.
- **Adil ve okunur zorluk:** Gizli ipler artık durduğunuz hattın iki karo
  üzerinde; tek rahat zıplamayla alınıyor. Bayraklar için ~%55 noktasında temiz
  üç karo pencere bırakıldı. Köprü öncesi/sonrası düz biniş alanları, tehlike
  kümeleri arasında güvenli çıkış boşlukları ve yay platolarında geniş iniş
  alanları korundu. Süzülme bölümleri (16, 25, 34, 44, 49) yalnızca paraşütle
  geçilecek şekilde doğrulandı; 50/50 bölüm hatasız ve uyarısız geçti.
- **HUD ve üst raf:** Kalp yolu simetrik, dolgun ve sivri uçlu bir kalp olarak
  yeniden çizildi; üç kalp parıltılı cam kapsülde ortalandı. Bölüm adı, kalpler
  ve yün/süre kümesi artık 52 pt'lik duraklat düğmesiyle aynı merkez hattında
  (üstten 38 pt + güvenli alan). Kapsül dolguları, kenarlıkları ve duraklat
  düğmesinin iç halkası/parlaması sadeleştirildi.
- **Doğrulama:** Bağımsız hareket-kiti doğrulayıcısı 50/50 bölümü hatasız ve
  uyarısız geçti; Swift verisiyle birebir eşleşme, `swiftc -parse`, sürüm ve
  kod hijyeni kontrolleri temiz. Ayrıntılı bölüm haritası: `design/level-map.md`.

## [1.2.1] - 2026-12-16

### Görünürlük, platform ve kontrol düzeltmeleri

- **Hareketli platformlar zemine sıfırlandı:** Platform üstü artık bulunduğu
  zeminle aynı hizada; kenardaki 18 pt'lik basamak kalktı. Zeminden platforma
  yuvarlanarak binilebiliyor, karşı zemine kesintisiz geçiliyor. Asansörler
  üst katla tam hizalanıyor. Platformlar sol/alt uçtan başlıyor, altın köprü
  görünümü ve ilk yaklaşımda “Bin • dur • karşıya geç” / “Üstüne bin • bekle”
  ipucu veriyor.
- **Paraşüt ve koruma halkası görünür:** SpriteKit topu tek görünür Yumak için
  gizlendiğinden paraşüt kanopisi ve dokunulmazlık halkası kaybolmuştu. İkisi de
  artık en üstteki SwiftUI Yumak katmanında çiziliyor.
- **Dev Makas arenası:** İkinci mekanizma, zıplayınca güvenle dokunulacak
  şekilde tepenin iniş bölgesine alındı; yünü de o bölgeye taşındı.
- **İkinci dünya açılışı:** İğneli koridor/ilk köprü bölümündeki tepe ve
  yünler sağa basılı tutan oyuncunun iniş alanına göre yeniden yerleştirildi.
- **Gizli saray ve süzülme:** Saray merdiveninin ilk iki basamağı genişletildi;
  süzülme yün yayları ve ipuçları korundu. 50 bölümün tamamı yeniden doğrulandı.

## [1.2.0] - 2026-12-16

### 50 bölüm baştan tasarlandı: öğret, geliştir, döndür, ustalaştır

- **Tamamen yeni bölüm seti:** 50 bölümün tamamı tek tek yeniden yazıldı. Her bölüm
  kendi ızgarası, ritmi, sırrı ve konseptiyle geliyor: 42–80 karo arasında değişen
  uzunluklar, 9–36 arasında değişen yün sayıları ve 50 farklı dokuma ipi.
- **Otomatik dolgu kaldırıldı:** `buildWorld()` artık her bölüme aynı köprüyü,
  aynı final aktını, otomatik yüksek rota veya yün eklemiyor. Bölüm verisi neyse
  oynanan o. Mini harita da gerçek bölümün tamamını gösteriyor.
- **Gerçek zorluk eğrisi:** Dünya 1 öğretir (iğne, hareketli platform, makas, yay,
  kelebek). Dünya 2 yeni fikirler katar (zıplayan adalar, gizli saray, salıncak,
  paraşüt). Dünya 3 yoğunlaştırır (tahta tünel, hazine odası, hızlı köprüler,
  asansör). Dünya 4 ustalaştırır (çift köprü, süzülme kaçışı, keskin koridorlar).
  Dünya 5 final geçit törenidir (balon şehri, kelebek festivali, son salıncak,
  son ışık, Mırmır ile Final).
- **Adil ölçüler:** Normal zıplama ~3 karo yükselir, düz atlayış ~5.6 karo gider.
  Kritik boşluklar 1–4 karo, yükselişler en fazla 2 karo tutuldu; 3 karo yükselen
  doğrudan basamak yok. Yayla çıkışlar ve süzülme inişleri geniş, sağa basılı
  tutunca güvenle konacak şekilde yerleştirildi.
- **Bayraklar ve nefes alanları:** Her bölümde bayrak yaklaşık %55 noktasında;
  keskin bölümlerden önce temiz dinlenme alanları var. Bayraklar hâlâ bir can yeniliyor.
- **Dokuma ipleri çeşitlendi:** Her bölümde bir `*` var; bazıları zıplama yayında,
  bazıları yay/asansörle ulaşılan yüksek odada, bazıları gizli yollarda.
- **Keşif ve geri bildirim:** İlk bölümlere mekanik tabelaları eklendi (iğneler,
  makas, yay, kelebek, hareketli platform, asansör); hareketli platformlar sol/alt
  uçtan başlıyor ve ilk yaklaşımda ipucu veriyor.
- **Kamera:** Yüksek platolar ve süzülme yayları görüş dışında kalmasın diye kamera
  dünya yüksekliğine kadar yukarı takip edebiliyor.
- **Dev engel mekanizmaları:** Boss arenalarındaki 1–2–3 mekanizma numaraları artık
  soldan sağa sıralanıyor.
- **Doğrulama:** 50/50 bölüm, gerçek hareket kitini kullanan bağımsız doğrulayıcıda
  (ulaşılabilirlik, tüm yün/ip toplama, yay/süzülme/asansör/köprü, bayrak adayı,
  sanitize kontrolü) geçti. Ayrıntılar: `design/level-map.md`.

## [1.1.0] - 2026-12-16

### Tek Yumak, değişen bölümler, temiz dil ve atkı hikâyesi

- **Tek görünen Yumak:** SpriteKit içindeki top görseli ve HUD kopyası
  gizlendi; fizik gizli düğümde çalışmaya devam ediyor. Görünen tek Yumak,
  en üst SwiftUI katmanında çiziliyor ve `didSimulatePhysics` sonrasında her
  karede güncellendiği için artık arkada ikinci bir Yumak/ghost oluşmuyor.
  Yumak bitiş sepetine girerken ve bölüm kutlaması boyunca görünür kalıyor;
  yalnızca düşerken/hata anında gizleniyor.
- **Bölüm çeşitliliği ve zorluk eğrisi:** Sabit 42 hücrelik aynı final ve her
  bölümde aynı sıradaki köprü kaldırıldı. Erken bölümler daha kısa ve sakin;
  ilerledikçe final aktı uzuyor, tehlikeler/kıskaçlar/kelebekler artıyor.
  Köprü üç farklı sırada (sonda, hemen başta, ortada), farklı boşluk
  genişliği, platform genişliği ve hızıyla geliyor; final bölümünde
  platformlar bölümün ritmine göre değişiyor. Kontrol noktası her bölümde
  köprüden önce yerleştiriliyor.
- **“Örgü” kelimesi kaldırıldı:** Bölüm adı **Yün Atölyesi**, günlük mod
  **Günün Oyunu**, dev engel adı **Atölye Robotu** oldu; uygulama içinde
  “örgü/örgüi” geçen metin kalmadı.
- **Mırmır’ın atkısı:** Hikâye başında ve oyun boyunca Mırmır’ın boynunda atkı
  yok. 50. bölüm sonundaki finalde Yumak atkıyı örer, Mırmır atkısına kavuşur
  ve atkı boynunda görünür; final tamamlandıktan sonra ana ekran, yolculuk
  kartı ve final görselinde de atkı boynunda kalır.
- Bu sürüm 1.0.8’deki büyük/şeffaf kontrolleri ve önceki tüm düzeltmeleri
  içerir.

## [1.0.9] - 2026-12-16

### SwiftUI katmanında garantili Yumak

- **Yumak artık SpriteKit’in tamamen dışında, en üst SwiftUI katmanında da
  çiziliyor:** Sahne her karede topun ekran koordinatını, ölçeğini ve dönüşünü
  hafif bir takip nesnesine yazıyor; `TimelineView(.animation)` ile çizilen
  SwiftUI Yumak katmanı bu konumu okuyup topu doğrudan `SpriteView`’in üzerine
  çiziyor. Böylece level arka planı, sahne z-sırası, perde/katman veya
  SpriteKit çizim kenar durumları Yumak’ı gizleyemiyor.
- **Ekran içinde garanti:** Katman konumu ekran kenarlarına kenetleniyor;
  kamera veya dünya koordinatı ne olursa olsun Yumak ekranın içinde kalıyor.
  Hata kartı, mola ve bitiş ekranında gizleniyor; Ustalık Turu ve Günün Oyunu
  dahil tüm bölümlerde aynı şekilde çalışıyor.
- Bu sürüm ayrıca 1.0.8’deki büyük/şeffaf kontrolleri (76 / 96 / 58 pt) ve
  önceki tüm düzeltmeleri içerir.

## [1.0.8] - 2026-12-16

### Daha büyük ve daha şeffaf kontroller

- **Oyun içi pedler:** Sol/sağ yön okları 64 → **76 pt**, zıpla düğmesi 80 →
  **96 pt**, duraklat 54 → **58 pt**.
- **Daha şeffaf dolgular:** Yön pedleri koyu mürekkep %46 → **%30**, zıpla
  altın %68 → **%50**, duraklat %42 → **%30**; kenarlıklar ve gölgeler
  yumuşatıldı, içeride ince cam parlaması eklendi.
- **Dokunma alanları:** Görünmeyen ekran-altı yedek dokunma bölgeleri de yeni
  boyutlara (76 / 96 / 10 pt boşluk, 6 pt alt pay) göre güncellendi.
- Bu sürüm ayrıca 1.0.6/1.0.7’deki Yumak HUD kopyası, tek tip kelebek ve sağ
  panel düzeltmelerini içerir; önceki mirror commit’leri push edilmediği için
  telefonda hâlâ eski sürüm görünüyor olabilir.

## [1.0.7] - 2026-12-16

### Yayın sürümü: sağ panel hizası, Türkçe metinler ve Yumak güvencesi

- **Ana ekran:** Sağ sütun üst sağdaki gezinme çubuğuyla (Bölümler / Yumak /
  Hikâye / Nasıl? / Ayarlar) aynı genişlikte; sol “Kendi yolunu ör.” paneli
  kalan alanı alıyor. Yolculuk / Mırmır’ın Dünyaları kartı büyütülmüş yatay
  düzende, altında aynı genişlikte Günün Oyunu kartı var.
- **Türkçe karakterler:** Bozulan “Mırmır’ın Dünyaları” ve “50 BÖLÜM”
  metinleri düzeltildi; tüm kaynak dosya bozuk karakter taramasından geçti.
- **Yumak görünürlüğü:** HUD katmanındaki ekran-uzaylı Yumak kopyası tüm
  bölümlerde, Ustalık Turu’nda ve Günün Oyunu’nde görünür; bitişte sepete
  kadar topu takip eder, ölçek/dönüşünü eşitler, HUD çiplerinin altında kalır.
  Tüm 50 bölümün başlangıç noktası, zemini ve bitişi statik olarak doğrulandı.
- **Kelebekler:** Tüm bölümlerde tek `makeButterflyNode` çizimi; yün sargılı ve
  özgür kelebekler aynı tasarım ve boyutta; küçük dekoratif arka plan
  kelebekleri kaldırıldı.
- **Build yönetimi:** Önceki 1.0.6 build 59 ve 60 hiç yüklenemedi (GitHub
  Actions macOS runner kuyruğunda iptal); sürüm 1.0.7 / build 61'e yükseltildi.

## [1.0.6] - 2026-12-15

### Ekran-uzaylı Yumak yedeği ve tek tip kelebekler

- **Yumak artık iki katmanda çiziliyor:** Dünya katmanındaki topa ek olarak
  HUD katmanında, kameraya göre her karede güncellenen ekran-uzaylı bir Yumak
  kopyası eklendi. HUD çipleri her cihazda göründüğü için bu kopya, dünya
  katmanındaki top hangi nedenle olursa olsun gizlenirse bile Yumak'ın
  görünmesini garanti eder. Kopya; aynı skin yüzü, kontrast disk/halkaları,
  altın konum halkası ve sade yedek daireyi içerir; HUD çiplerinin altında,
  kontrollerin ve kartların altında kalır.
- **Tek tip kelebek:** Bölümlerdeki yün sargılı kelebekler ve sargıdan
  kurtulan kelebekler tek `makeButterflyNode` çizimini kullanıyor. Tüm oyun içi
  kelebekler aynı boyutta; özgür kelebekte boyut veya tasarım değişmiyor,
  yalnızca yün sargısı kalkıyor. Küçük ve farklı çizilmiş dekoratif arka plan
  kelebekleri kaldırıldı.
- **Ana ekran simetrisi:** Sağ sütun artık üst sağdaki gezinme çubuğuyla
  (Bölümler / Yumak / Hikâye / Nasıl? / Ayarlar) **aynı genişlikte** ve sol
  panelle aynı yükseklikte. Sağ tarafta **Yolculuk / Mırmır’ın Dünyaları**
  kartı büyütülüp yatay düzene alındı; solda başlık, atkı ilerlemesi ve taç
  sayacı, sağda animasyonlu Mırmır/Yumak sahnesi var. Altında aynı genişlikte
  **Günün Oyunu** kartı duruyor. Yükseklikler 568×320 dahil tüm ekranlara göre
  hesaplanıyor; yeni metinlerin Türkçe karakterleri düzeltildi.
- **Yumak ekran-uzaylı kopya:** HUD katmanındaki yedek Yumak artık bitiş
  anında sepete kadar takip ediyor, ölçek/dönüşünü dünya topuyla eşitliyor ve
  HUD çiplerinin altında kalıyor.

## [1.0.5] - 2026-12-15

### HUD, ana ekran simetrisi ve ustalık turları

- **Üst HUD yeniden tasarlandı:** Canlar artık üst ortadaki ayrı kapsülde
  ışıltılı, katmanlı üç kalp olarak duruyor. Bölüm adı solda; yün sayacı ve
  süre sağ üstte, mola düğmesinin yanında aynı yükseklikte kompakt cam
  çiplerde. Dar 568 pt ekranda üç bölge çakışmadan sığacak şekilde hesaplanıyor.
- **Yün sayacı simgesi düzeltildi:** HUD'daki yuvarlak top simgesi kaldırıldı;
  yerine bölümlerde toplanan iki ilmekli, altın düğümlü yün bağının aynısı
  çizildi. Rehberdeki “Yün topla” görseli de aynı yün bağlarını gösteriyor.
- **Ana ekran dengelendi:** Soldaki “Kendi yolunu ör.” bölümü cam panele
  alındı; Yolculuk / Mırmır’ın Dünyaları animasyonu ve Günün Oyunu kartı aynı
  genişlikte, aynı köşe yarıçapında ve aynı yükseklikte iki komşu kart oldu.
  Günün Oyunu artık tam boy, ışıltılı bir kart; yükseklikler ekrana göre
  hesaplanıyor.
- **“Meydan Okuma” yerine “Ustalık Turu”:** Ad, ana ekran düğmesinde, rehber
  kartında, bölüm girişinde, ipuçlarında, mekanizma tabelasında, bitiş
  bildirimlerinde ve sonuç ekranında güncellendi. Amacı açıkça yazıyor:
  tek kişilik, çevrimdışı, 3 canlı ve taç ödüllü ekstra zorlu tur. Rehberdeki
  ustalık turu görseline Yumak eklendi; “3 CAN” görseli korundu.
- **Yumak görünürlüğü güçlendirildi:** Top z 950'ye çıkarıldı; çevresine
  kalıcı altın konum halkası ve her dünyada doğum işareti eklendi. Her karede
  çalışan kontrol artık görünürlük, saydamlık, katman ve kamera sınırlarını
  birlikte onarıyor. Rehberde ustalık turu kartında Yumak görünür.
- **Bölüm içi tasarım iyileştirildi:** Oyun alanının arkasına bölüm tonuna
  uygun, kenarları yumuşak sakinleştirme bandı; zemin hattına ilmekli vurgu ve
  ufuk çizgisi eklendi. Arka plan iplikleri artık oyunun önüne geçmiyor.
  Zorunlu köprü platformu altın üst şerit, fener direkleri ve örgü deseniyle
  yeniden çizildi; yaklaşırken “HAREKETLİ KÖPRÜ” tabelası görünüyor.

## [1.0.4] - 2026-12-15

### Net rehber, tutarlı kelebekler ve görünürlük güvencesi

- **Nasıl oynanır güncellendi:** Kartlar artık 3 canı, büyük şeffaf
  kontrolleri, hareketli köprüyü, kelebekleri, meydan okumayı ve dev engeli
  anlatıyor. Alt satırda yıldız kuralı açıkça yazıyor:
  **1★ bitiş • 2★ tüm yün veya 0 düşme • 3★ tüm yün ve 0 düşme**.
- **Kelebek tutarlılığı:** Yerde gezen yün sargılı kelebek her bölümde aynı
  mint/lavender kanatlar, sedef gövde ve altın başla çiziliyor. Rehberdeki
  çizim de oyun içi kelebekle birebir aynı renklere getirildi; sargıdan
  kurtulan kelebek aynı tasarımın sargısız hâli. Bölüm adları “Yün Sargılı
  Kelebekler” ve “Kelebek Festivali” oldu.
- **“Boss” yerine anlaşılır dil:** Rehberdeki kart “Dev engeli durdur” oldu:
  “Dünyanın sonunda dev bir engel var: 3 mekanizmayı aç, kırmızı çekirdeğe
  zıpla, sepet açılsın.” Bölüm giriş etiketi “Dev engel”, bitiş bildirimi ise
  engelin adıyla (“Dev Makas durdu”) gösteriliyor.
- **Yumak görünürlüğü:** Tam ekran karartma katmanı (vinyet) oyundan tamamen
  kaldırıldı. Ayrıca her karede çalışan bir güvenlik kontrolü Yumak’ı görünür
  tutuyor; top ekran dışına çıkarsa kamera anında geri getiriyor. Açık
  dünyalarda koyu disk + açık/koyu çift halka, koyu makine dünyasında ise
  güçlü açık halka kullanılıyor; Gece skin’i dahil her top net okunuyor.
- **Günün oyunu düzeltmeleri:** Günün bölümü artık gün içinde ilerleme
  açtıkça değişmiyor; gün seçimi kalıcı olarak saklanıyor. Günlük koşu
  sonucunda seçilen bölüm ve gün kaydediliyor; “Bölümler”e dönünce günlük
  mod bayrağı sıfırlanıyor.
- **Meydan okuma düzeltmeleri:** Meydan okuma turları da 3 canla ve köprü
  öncesi kontrol noktasıyla oynanıyor; rehber çizimindeki “2 CAN” → “3 CAN”
  güncellendi.

## [1.0.3] - 2026-12-15

### Çocuk dostu kontroller, 3 can ve sade bitiş ekranı

- **Sağa basınca sola gitme hatası düzeltildi:** Yön pedlerinin dokunma
  alanlarındaki 60 pt’lik daireler birbirine taşıyordu; sağ okun sol yarısı
  “sol” olarak algılanıyordu. Artık yön, iki okun tam ortasından bölünüyor;
  sağ ok her zaman sağa, sol ok her zaman sola gidiyor.
- **Daha büyük ve şeffaf kontroller:** Sol/sağ pedler 56 → 64 pt, zıpla 68 →
  80 pt; dolgular yarı saydam (koyu mürekkep %46, altın %68). Duraklat düğmesi
  46 → 54 pt ve şeffaf. Paraşüt ipucu zıpla düğmesinin içine taşındı; pedler
  artık Yumak’ın doğduğu alanın üstüne taşmıyor.
- **Her bölümde 3 can:** Meydan okuma dahil tüm bölümler 3 canla başlıyor.
  Canlar artık bölüm adının içinde değil; başlığın altında ayrı, net bir
  **“Can” kapsülünde** üç büyük kalp olarak duruyor.
- **Sade ve çocuk dostu bitiş ekranı:** Büyük üç yıldız, “Mükemmel / Harika /
  Tamamlandı” kutlaması, tek satırlık ipucu, kısa puan kapsülü ve büyük altın
  “Sıradaki bölüm” düğmesi. Ayrıntılı puan çubukları, ek görev listesi ve
  hedef onay listesi kaldırıldı.
- **Sağ + zıplama açığı kapatıldı:** Her bölümün son bölümünde tam zıplamayla
  geçilemeyecek genişlikte bir boşluk ve tek hareketli platform var. Sağa basılı
  tutmak Yumak’ı platformdan düşürdüğü için oyuncunun platforma binip durması,
  karşıya geçmesini beklemesi gerekiyor. Yaklaşırken kısa bir ipucu gösteriliyor.
- **Kontrol noktası:** Normal bölümlerde (ilk bölüm dahil) köprüden önce bir
  bayrak var; köprüde düşen çocuk baştan başlamıyor. Meydan okumalarda bayrak
  kuralı korunuyor.
- **Bitiş ekranı düğmeleri:** “Sıradaki bölüm” 54 pt, ikincil düğmeler 46 pt;
  Mola ekranındaki düğmeler de büyütüldü.

## [1.0.2] - 2026-12-14

### Yumak görünürlüğü, yeni bitiş ekranı ve görsel cila

- **“Perde” sorunu bulundu:** Ekran kenarlarını karartan vinyet katmanı HUD
  içinde z 995’te duruyordu; Yumak ise z 620’deydi. Yani vinyet topun
  üzerine biniyordu. Vinyet artık z 600’e (Yumak’ın altına) alındı; top z 900’e
  yükseltildi. HUD, kartlar ve sonuç katmanları hâlâ topun üstünde.
- **Tüm açık dünyalarda güçlü kontrast:** Koyu kontrast diski, çift halka ve
  doğum işareti yalnız bahçe/sepet değil, atölye ve iplik fabrikası dahil tüm
  açık gökyüzü bölümlerinde uygulanıyor. Koyu makine dünyasında açık halka
  kullanılmaya devam ediyor.
- **Geç gelen boyut güvencesi:** SpriteView boyutu geç uygulanırsa topun
  ekran dışında kalmasını engelleyen ikinci bir kontrollü odak noktası eklendi.
- **50 bölüm tarandı:** Her bölümde başlangıç noktası, altındaki zemin ve
  bitiş hücresi doğrulandı; başlangıçların tamamı alt sırada ve güvenli.
- **Yeni bitiş ekranı:** Büyük serif başlık, tek bakışta okunan 3 yıldız,
  “Sepete ulaş / Tüm yün VEYA 0 düşme / Tüm yün VE 0 düşme” onay listesi,
  koyu premium puan kartı, altın “Sıradaki bölüm” düğmesi ve dengeli ikincil
  aksiyonlar. 320 pt yüksekliğe özel sıkı düzen eklendi; iç içe kart kaldırıldı.
- **Yazı birliği:** Ayarlar, Yumağını seç ve Nasıl oynanır başlıkları serif
  oldu; Mola başlığı “Mola”, bölüm giriş kartı, hata kartı ve bitiş özeti
  Georgia serif kullandı. Bölüm giriş kartındaki tek yan şerit kaldırıldı.
- **HUD:** Bölüm başlığı, yün ve süre çipleri ince ışık çizgisiyle
  zenginleştirildi; patron adları büyük harf yerine doğal yazımla gösteriliyor.

## [1.0.1] - 2026-12-14

### Arayüz ve oynanış cilası

- **Bölümler başlığı sadeleşti:** “Atölye defteri” üst etiketi kaldırıldı.
  Büyük serif “Bölümler”, tek satır ilerleme ve Yumak madalyonu kaldı; üst
  bölge artık daha sakin ve daha az rekabetçi.
- **Gerçek kare bölümler:** 50 bölümün tamamı eşit kare kutular. Dar ekranda
  daha geniş tahta, geniş ekranda daha büyük dokunma alanı; mevcut bölüm altın
  çerçeveli, kilit/yıldız/hız/İp Ustası/paraşüt/boss simgeleri korunuyor.
- **Güvenli alan:** Bölümler, Yumak seçimi, Ayarlar, Nasıl oynanır, sonuç,
  hikâye ve final ekranları çentik ile home indicator’ın altına girmiyor.
- **Mola ekranı:** 320 pt yüksekliğe kadar sığan kompakt düzen; ayar satırları,
  mekanik açıklamaları ve düğmeler artık kırpılmıyor.
- **Sol el düzeni düzeltildi:** İki yön pedi de “sağ” sayılıyordu; artık sol
  ped sola, sağ ped sağa gidiyor. Parmağı pedler arasında sürükleyince yön de
  anında değişiyor.
- **Eğitim akışı:** Kılavuz yalnızca bitirilince veya atlanınca “görüldü”
  sayılıyor; yarıda çıkınca bir sonraki girişte geri geliyor. Eğitimdeki
  “Atla” düğmesi duraklat düğmesiyle çakışmıyor.
- **HUD ve hata ekranı:** Uzun bölüm adları can göstergesinin altına
  taşmıyor; duraklat düğmesi 46 pt dokunma alanına çıktı. Hata kartında topun
  kontrast halkaları da gizleniyor.
- **Yumak seçimi:** “Bu yumakla oyna” artık atölyeye dönmek yerine doğrudan
  sıradaki bölümü başlatıyor.
- **Sonuç:** Günün oyunu başarı/başarısızlık satırı kompakt ekranlarda da
  gösteriliyor; “Tekrar oyna” ve paylaş dokunma alanları büyütüldü.
- **Hareket azaltma:** Sayfa geçişleri, bölüm kaydırma, ana ekran kahramanı,
  sonuç kutlaması, hikâye geçişleri ve arka plan sürüklenmeleri Reduce Motion
  açıkken duruyor.
- **Ayarlar:** Görünür “Tüm bölümler (test)” anahtarı kaldırıldı. Geliştirici
  testi için Sürüm satırına yedi kez dokunmak yeterli; açıkken küçük bir TEST
  rozeti görünür. Anahtar erişilebilirlik etiketleri ve bölüm istatistikleri
  VoiceOver için düzeltildi.
- **Marka atfı:** Yanlış “Phosphor/Georgia” satırı “Marka: Phosphor Icons
  (MIT) · Arayüz: SF Symbols” olarak düzeltildi.

## [1.0.0] - 2026-12-14

### İlk sürüm ve yeni tasarım yönü

> 1.0.0 öncesindeki 4.x kayıtları mağazaya çıkmamış iç geliştirme dönemidir.

- **Sürüm başlangıcı:** Uygulama henüz mağazada yayınlanmadığı için ilk
  halka açık sürüm **1.0.0** olarak belirlendi. Bundan sonra 1.0.x
  düzeltmeler, 1.1 yeni içerik, 2.0 bir sonraki büyük tasarım sürümü olacak.
  Build numarası sıfırlanmadı.
- **Bölümler ekranı baştan tasarlandı:** Sol üstteki sıkışık top+başlık+üç
  istatistik yığını kaldırıldı. Yerine geri düğmesi, “Atölye defteri” üst
  etiketi, büyük serif “Bölümler” başlığı, sakin tek satır ilerleme bilgisi
  ve sağda seçili Yumak madalyonu geldi.
- **Sıradaki bölüm kartı:** “Sıradaki” satırı küçük bir bağlantı olmaktan
  çıktı; bölüm numarası, adı, dünyası, hız hedefi, yıldızları ve altın oynat
  düğmesiyle tam genişlikte bir kart oldu. Kartın tamamı dokunulabilir.
- **Dünya şeritleri:** Beş dünya artık yumuşak zeminli “numune kartları”
  içinde. Bölüm kareleri daha kompakt, mevcut bölüm altın çerçeveli; kilit,
  yıldız, hız mührü, İp Ustası, paraşüt ve boss simgeleri korunuyor.
- **Ana ekran marka başlığı:** “MIRMIR'IN ATKISI” büyük harfli etiket yerine
  “Mırmır'ın atkısı” doğal yazımına geçti; serif “Yumak” başlığıyla daha
  sakin ve modern bir uyum yakalandı.
- **Dokunma geri bildirimi:** Sıradaki bölüm kartına basınca yumuşak küçülme
  ve opaklık geri bildirimi eklendi.
- **Kontrast:** Üst ilerleme satırındaki sayılar koyu mürekkep, simgeler
  renkli; altın/lavanta metinlerin açık zeminde okunurluğu artırıldı.

## [4.15.0] - 2026-12-14

### Düzeltmeler

- **41–42 ve aydınlık bahçe bölümlerinde top görünürlüğü:** Yumak’ın
  arkasına koyu, yumuşak bir kontrast diski; çevresine daha kalın açık/koyu
  çift halka eklendi. Doğumda kısa bir altın işaret halkası beliriyor. Açık
  gökyüzünde kaybolan “Ponpon” yününün dış hatları da güçlendirildi.
- **Kontrol pedleri:** Yön pedleri 56, zıpla pedi 68 puana indirildi ve daha
  alta alındı. Top doğum noktasında pedlerin arkasında kalmıyor.
- **Bölüm kartı:** Açılış kartı yukarı taşındı; doğum noktasındaki topun
  üstünü kapatmıyor.
- **Sahne ve kamera:** `SpriteView` bölüm kimliğiyle yeniden kuruluyor;
  görünür olduğunda kamera tekrar topa odaklanıyor. Önceki bölümden kalan
  boş/bitmiş sahne taşınmıyor.
- **50 bölüm denetimi:** Tüm bölümlerin başlangıç noktası, altındaki zemin ve
  bitiş hücresi statik olarak doğrulandı.

## [4.14.0] - 2026-12-14

### Düzeltmeler

- **41–50. bölümlerde top görünürlüğü:** Yumak artık tüm oyun katmanlarının
  üstünde çiziliyor (HUD’un altında), doğumda kısa bir belirme animasyonu
  oynuyor. Yön pedleri biraz küçültülüp alta alındı; uzun ekranlarda topun
  pedlerin arkasında kalması engellendi.
- **Bölüm yeniden kurulumu:** SwiftUI aynı oyun görünümünü yeniden kullansa
  bile yeni bölümde sahne yeniden kuruluyor; önceki bölümün bitiş durumu veya
  boş sahnesi taşınmıyor.
- **Sepet bölümlerine erişim:** Bölüm tahtasının altına güvenli kaydırma payı
  eklendi. “Sıradaki” satırı artık dokunulabilir bir devam düğmesi; sıradaki
  açık bölümü doğrudan başlatıyor. Kilitli bölüme dokununca neden kilitli
  olduğunu söyleyen bir bildirim çıkıyor.

### Değişti

- **Bitiş ekranı:** Daha büyük zafer görseli ve daha sıcak, büyük puan.
  Yıldız hedefleri artık kısaltma değil açık cümle: **“Tüm yün VEYA 0 düşme”**
  ve **“Tüm yün VE 0 düşme”**. “Bu tur: Yün 6/8 • 2 düşme” satırı, hangi
  koşulun eksik olduğunu ve sıradaki yıldız için ne yapılacağını söylüyor.
  “İkisi birlikte” ifadesi kaldırıldı.
- **Ek görevler:** Hız mührü, İp Ustası (İp Gücü açıkken 3 yün), Kurtarıcı
  (tüm güveler), Stil (salıncak/paraşüt) ve Dokuma (gizli ip) görevleri
  bitiş ekranında rozet olarak gösteriliyor. Hız mührü ve İp Ustası kazanılan
  bölümlerde tahtadaki karede küçük simge çıkıyor.
- **İp Ustası görevi:** İp Gücü açıkken üst üste 3 yün toplamak yeni bir
  ustalık görevi; sonuç ekranında ve bölüm kaydında saklanıyor.
- **Hız hedefi:** Bölüm seçimi başlığında sıradaki bölümün hız hedefi
  gösteriliyor; bitiş ekranındaki puan kartında süre/hedef karşılaştırması var.
- **Arka planlar:** Her dünyaya büyük bir siluet eklendi: atölyede pencere ve
  makaralar, düğme diyarında düğme kemeri, iplik fabrikasında makara kuleleri,
  dev makinede dişli duvarı. Tüm bölümlere yumuşak gökyüzü şeritleri geldi.
- **Büyük Sepet arka planı:** Ufukta dev örgü sepet siluetleri, içinde renkli
  yün topları ve süzülen yaprak/taç yaprakları; bahçe dünyası artık daha
  katmanlı ve davetkâr.

## [4.13.0] - 2026-12-14

### Değişti

- **Yıldız sonucu netleşti:** Bölüm sonunda “1. Yıldız / 2. Yıldız / 3. Yıldız”
  olarak üç ayrı hedef gösteriliyor. 2. yıldız “yün veya temiz”, 3. yıldız
  “ikisi birlikte” kuralıyla eşleşiyor; bu turdaki yün sayısı ve düşme sayısı
  yanlarında canlı değerlerle işaretleniyor. Bir sonraki yıldız için ne
  yapılacağı tek satırda söyleniyor.
- **Puan dökümü yenilendi:** Büyük toplam puan, “yeni rekor / en iyi” durumu,
  süre ve hız hedefi aynı kartta. Bitiş, yün, temizlik ve hız puanları
  “kazanılan / maksimum” olarak çubuklarla gösteriliyor; kombo ve ekstra
  puanlar ayrı rozetlerde. Paraşüt ve salıncağın puan getirmediği belirtiliyor.
- **Sepet bitişi:** Yumak artık sepetin ağzına inip orada görünür kalıyor;
  önceden top sepete girerken kayboluyor ve sepet boş görünüyordu. Sepet
  kenarının topun önüne çizilmesine yol açan katman hatası düzeltildi.
- **Sepete yaklaşım:** Kameranın sepeti daha erken göstermesi için hedefe
  yakınken ileri bakış eklendi; zemine sepeti işaret eden altın oklar kondu.
  “BİTİŞ” tabelası biraz büyütüldü.
- **Bölüm seçim ekranı:** Seçili dünya (özellikle Sepet) açılırken otomatik
  olarak ekrana geliyor. Başlıkta seçili Yumak görünüyor.
- **Bölüm kartı:** Üç hedef artık doğru yıldız kuralını yazıyor: “Bitiş /
  Yün veya temiz / İkisi birlikte”. Salıncak + paraşüt bölümlerinde tabela
  iki mekaniği birlikte anıyor.
- **Final sonucu:** Son bölümün sonuç görselinde Mırmır’ın yanında Yumak da
  yer alıyor. Final sahnesinin son düğmesi “Sonucu gör” ile yıldız/puan
  özetini açıyor; özetin son düğmesi atölyeye dönüyor, “Baştan oyna” ayrı
  seçenek kaldı.
- **Küçük ekran yerleşimi:** Bölüm sonu ekranı 568×320 ve 667×375 yatay
  ekranlara sığacak şekilde sıkıştırıldı; yıldız ve puan metinleri büyütüldü.

## [4.12.1] - 2026-12-14

### Değişti

- **Yün toplanabilirleri yeniden tasarlandı:** Yuvarlak top görünümü
  kaldırıldı. Toplanan yünler artık iki ilmekli küçük bir yün bağı/kelebeği;
  altın düğüm, iç iplik çizgileri, kıvrık serbest uç ve parıltıyla çiziliyor.
  Top gibi değil, atölyeden kopmuş gerçek bir yün parçası gibi okunuyor.

## [4.12.0] - 2026-12-14

### Değişti

- **Tek kanatlı paraşüt:** Üç panelli görünüm kaldırıldı. Tek parça mor
  kanat, altın örgü ve daha net iplerle sadeleşti; bir kez ZIPLA ile açılma
  ve inişe kadar açık kalma korundu.
- **İp Gücü görünür oldu:** Yumak’ın üzerinde iki parçalı güç göstergesi
  beliriyor. İlk yünde bir parça dolar; ikinci yünde büyük “İp Gücü” afişi,
  genişleyen halka, hız çizgileri ve güçlü haptik devreye giriyor.
- **Güç zinciri:** İp Gücü açıkken yün toplamak süreyi uzatıyor; ilk yünde
  “1 yün daha → İp Gücü” ipucu gösteriliyor.
- **Daha okunaklı HUD:** Yün chip’indeki güç noktaları büyütüldü; güç
  sırasında chip ve gösterge nabız gibi atıyor. Hız sırasında kamera biraz
  daha ileri bakıyor.
- **Hikâye:** Otomatik sahne geçişi kaldırıldı; sahneler artık oyuncunun
  hızında ilerliyor. Başlık, gövde metni, sahne göstergesi ve geri/devam
  düğmeleri büyütüldü.
- **Final:** Otomatik geçiş kaldırıldı. İstatistikler ve metin büyütüldü;
  son düğme “Atölyeye dön” olarak netleştirildi.

## [4.11.0] - 2026-12-14

### Değişti

- **Ana ekran sadeleşti:** Pazarlama etiketi, “yeni” rozeti, tekrar eden
  ilerleme paneli ve alt durum şeridi kaldırıldı. Tek güçlü başlık, tek
  vurgu ve daha büyük bir Oyna düğmesi kaldı. Hikâye artık üst menüde.
- **Daha okunaklı tipografi:** Ekran başlıkları, kart metinleri, bölüm
  etiketleri ve HUD değerleri büyütüldü; gereksiz büyük harf etiketler
  azaltıldı. Ana başlıktaki tek kelime vurgusu yerine elde dikilmiş altın
  iplik çizgisi geldi.
- **Bölüm seçimi:** Üstte yalnızca Atkı, Yıldız ve Taç özeti kaldı. Emoji
  açıklama şeridi kaldırıldı; bölüm kutuları, yıldızlar ve kilit simgeleri
  büyütüldü. Her kutu için erişilebilir bölüm/yıldız etiketi eklendi.
- **Ayarlar ve Nasıl Oynanır:** Başlıklar ve açıklamalar büyütüldü; kart
  başlıkları cümle düzenine geçti. Kapat/geri düğmeleri 44 pt dokunma
  hedefine çıkarıldı.
- **Bölüm sonu:** Yıldız kuralı tek kez gösteriliyor; puan dökümü ve
  istatistikler daha büyük ve okunaklı. Tekrarlanan görev rozetleri
  kaldırıldı; paylaş ve tekrar düğmeleri 44 pt hedefe çıkarıldı.
- **Kontroller:** Yön ve zıpla tuşlarına görünür basılma durumu (ölçek,
  parlak halka ve gölge) eklendi. Böylece dokunma geri bildirimi parmağın
  altında da görünüyor.
- **Oyun içi HUD:** Yün, süre ve ipucu metinleri büyütüldü; seviye açılış
  kartı başlık düzenine geçti ve hedef etiketleri okunaklılaştı.

## [4.10.2] - 2026-12-14

### Değişti

- **Hedef satırı kaldırıldı:** Oyun sırasında “Sepet %0” gibi canlı yüzde
  yazan satır tamamen kaldırıldı. Üstte yalnızca yün sayacı ve süre chip’i
  kalıyor; yıldızlar yalnızca bölüm sonunda görünüyor.
- **Daha güzel yün topları:** Toplanabilir yünler artık sarılmış iplik
  katmanları, hacim gölgesi, kıvrık iplik ucu, düğüm ve parıltıyla çiziliyor.
- **Sabit zemin ve kontroller:** Kamera artık her zıplamada yukarı-aşağı
  kaymıyor; top yeni bir zemine indiğinde yumuşakça hizalanıyor. Böylece
  yön ve zıpla tuşları zemine göre aynı yerde kalıyor.
- **Paraşüt netleşti:** Paraşütlü bölümlerde havadayken ZIPLA’ya bir kez
  basmak yeterli. Paraşüt tepe noktasında açılıyor ve inişe kadar açık
  kalıyor. Daha büyük tek kanatlı paraşüt, “ZIPLA” hazırlık işareti ve zıpla
  tuşunun üstünde PARAŞÜT etiketi eklendi.
- **Daha yumuşak süzülme:** Paraşüt açıkken düşüş hızı daha da yavaşlatıldı;
  yatay kontrol korunuyor.

## [4.10.1] - 2026-12-14

### Değişti

- **Üst HUD sadeleşti:** Büyük hedef paneli kaldırıldı. Süre sayacı, yün
  sayacının yanında küçük bir chip olarak duruyor; altındaki tek satırlık ince
  hedef özeti sepet yüzdesini, yünü, temizliği ve boss durumunu gösteriyor.
- **Yıldızlar yalnızca sonda:** Oyun sırasında canlı yıldız gösterimi
  kaldırıldı. Yıldızlar bölüm sonu ekranında gösteriliyor.
- **Sepet tabelası:** Sepetin üstündeki “DOKUMA” yazısı “BİTİŞ” olarak
  değiştirildi.
- **Güve görünümü:** Serbest kalan güve, yün sargısındaki güveyle aynı sedef
  gövde, altın baş ve mint/lavanta kanatlarla uçuyor; arkasında tek bir gevşek
  iplik kalıyor.
- **Arka planlar:** Tüm bölümlere ince dokuma dokusu, atmosfer bantları,
  chapter siluetleri, ek dekorlar ve sepet çevresinde ışıklı bitiş kemeri
  eklendi.

## [4.10.0] - 2026-12-13

### Eklendi

- **Canlı hedef paneli:** Oyun içinde sağ üstte süre sayacı, sepete ilerleme
  çubuğu, yün/temiz/yıldız durumu ve boss mekanizma sayacı. Hedefler
  tamamlandıkça tek tek işaretleniyor; panel sepet ilerlemesini canlı gösteriyor.
- **Bölüm girişinde üç hedef:** Her bölümün açılışında “Sepet / Tüm yün /
  Temiz” adımları; boss bölümlerinde “3 mekanizma / Çekirdek / Sepet”.
- **Boss finali:** Üç mekanizma açıldıktan sonra bossun kırmızı çekirdeği
  beliriyor. Çekirdeğe zıplayınca boss kapanıyor ve sepet açılıyor.
- **Kalıcı mekanizma durumu:** Aktive edilen mekanizmalar kaybolmuyor, altın
  yıldızla işaretleniyor; boss üzerindeki üç ışık tek tek doluyor.
- **Nasıl oynanır 8. kart:** Boss akışını anlatan yeni görsel kart.

### Değişti

- **Boss açıklamaları:** Tüm boss alt başlıkları “3 mekanizma → kırmızı
  çekirdek → sepet” akışını anlatıyor.
- **Hedef metinleri:** Bölüm içi ipucu ve sepet kilidi mesajları yeni akışa
  uyarlandı.

## [4.9.9] - 2026-12-13

### Değişti

- **Koza yerine yün sargılı güve:** Koza tamamen kaldırıldı. Kanatları,
  gözleri ve antenleri görünen küçük bir güve, parlak yün halkalarıyla
  sarmalanmış durumda. Üstüne atlayınca sargı çözülüyor ve güve uçuyor.
- **Puanlama sadeleşti:** Paraşüt, salıncak ve güve kurtarma artık puan
  vermiyor. Puan yalnızca bitiş, yün, temiz bitirme, hız hedefi ve kombodan
  oluşuyor. Hız hedefinin altına inmek ek puan kazandırıyor. Yeni puan
  modeliyle eski rekor puanlar bir kez sıfırlanıyor; yıldızlar, taçlar ve
  en iyi süreler korunuyor.
- **Yıldızlar netleşti:** 1★ bitiş, 2★ tüm yün **veya** temiz bitirme,
  3★ ikisi birlikte. Opsiyonel mekanikler yıldızı etkilemiyor; bu kural
  bölüm sonu ekranında ve Nasıl Oynanır? sayfasında açıkça yazıyor.
- **Sepet girişi güvenli:** Sepetin önündeki yaylar, iğneler ve düşmanlar
  otomatik temizleniyor; sepetin dibinde istenmeyen zıplama kalmıyor.
- **Mekanik yerleşimi:** Doğum noktası çevresi, platform altına bakan yaylar
  ve yay yanındaki tuzaklar otomatik ayıklanıyor; iğne/yay/yün yerleşimi
  daha adil ve okunaklı.
- **Eğitim görseli:** “SARGIYI ÇÖZ” kartı yün sargılı güveye uyarlandı.
- **Paraşüt rotaları:** Sargıdan Kaçış ve Dişli Geçidi de paraşütlü
  bölümlere eklendi; toplam 13 bölümde paraşüt kullanılabiliyor.

## [4.9.8] - 2026-12-13

### Eklendi

- **50 bölüm:** Her dünya 10 bölüme çıktı. Sekiz parkur, bir Meydan Okuma ve
  bir boss; Büyük Sepet final bölümüyle kapanıyor. On yeni bölüm eklendi.
- **Daha çok paraşüt rotası:** İpek Rüzgârı, Rüzgârlı Bahçe, Rüzgâr İzi,
  Dişli Rüzgârı, Balon Geçidi ve Son Işık dahil 11 bölümde yün paraşütü
  kullanılıyor.
- **İlerleme taşıma:** 40 bölümlük kayıtlar boss, Meydan Okuma ve final
  sıraları korunarak 50 bölümlük kampanyaya taşınıyor.

### Değişti

- **İpek kozası:** Sedef gövdeli, katmanlı ipek, altın örgü, kanat
  penceresi ve minimal lavanta kurdeleli ince ipek kozası.
- **Bölüm sonu sepeti:** Arkada ışıklı portal, asılı “DOKUMA” tabelası,
  kurdeleli sap, yan fiyonklar ve sepet çevresinde dönen renkli yün
  parıltıları.
- **Hikâye:** Sinematik girişe sahne numarası filigranı, yüzen parçacıklar,
  beş dünyalık yol haritası ve “Yolculuğa başla” finali eklendi.
- **Final:** Dört aşamalı kapanış; son sahnede atkı görseli, “ATKI TAMAM”
  plaketi, kutlama animasyonu ve bölüm/yıldız/taç/puan özeti gösteriliyor.
  Oyun içi son ilmeğe daha net bir “Atkıyı tamamla” paneli geldi.
- **Başlangıç ekranı:** “Kırk bölüm” metni “elli bölüm” olarak güncellendi.

## [4.9.7] - 2026-12-13

### Düzeltmeler

- **Sepet dünyasında top görünürlüğü:** Topun çizim katmanı yükseltildi,
  çevresine koyu/açık çift kontrast halka ve daha güçlü gölge eklendi. Açık
  gökyüzü zemininde kaybolan “Ponpon” yününün katmanları ve dış hattı da
  düzeltildi.
- **Doğum noktası:** Görsel kontrol pedleri biraz küçültülüp aşağı alındı;
  bölüm başında topun kontrol düğmelerinin arkasında kalması engellendi.

### Değişti

- **Koza yeniden tasarlandı:** Kalın halkalı civciv/kozadan çok daha ince bir
  **ipek kozası**: sedef gövde, katmanlı ipek, altın örgü çizgisi, yarı
  saydam kanat penceresi, minimal lavanta kurdele ve ince antenler. Üstüne
  atlayınca kozanın örgüi açılıyor ve güve uçuyor.
- **Güvenli yerleşim:** Doğum noktası ve sepet çevresindeki iğne/düşman/yay
  temizliği ile platform altına bakan yaylar otomatik ayıklanıyor; her
  mekanik daha okunaklı ve adil yerlerde duruyor.
- **Modern arka planlar:** Her bölüme altı farklı editoryal kompozisyondan
  biri (güneş halkası, kemer, renk barları, kurdele, nokta ızgarası veya
  iç içe halkalar), büyük bölüm numarası filigranı, temiz renk bantları ve
  ince ızgara çizgileri eklendi.
- **Daha az süs, daha net sahne:** Bayrak süslemeleri artık yalnızca Düğmeler
  Diyarı’nda; atölye, iplik, makine ve sepet dünyaları daha sakin.
- **Balonlar:** Büyük Sepet balonları daha dolgun, iki tonlu, altın çerçeveli
  ve küçük sepetli hale getirildi.
- **Platformlar:** Daha yumuşak köşeler ve daha hafif doku çizgileriyle
  modernleştirildi.

## [4.9.6] - 2026-12-13

### Düzeltmeler

- **Kontroller her zaman görünür:** Oyun içi yön ve zıplama pedleri SwiftUI
  görsel katmanına taşındı. Güvenli alanı dikkate alan, yüksek kontrastlı
  düğmeler her cihazda ekranın altında duruyor; dokunuşlar geniş ekran
  bölgeleriyle SpriteKit'e iletiliyor. Üst HUD da kamera altından sahne
  katmanına alındı; kamera çocuklarının çizilmediği durumlarda bile görünür
  kalıyor.
- **Dokunma güvenliği:** Pedlerin dışına denk gelen dokunuşlar için de ekran
  bölgeleri var; böylece sol/sağ ve zıplama görünür düğmelerden bağımsız
  olarak da çalışıyor.
- **Mola:** Sağ üstte her zaman görünen SwiftUI mola düğmesi eklendi.
  Uygulama arka plana geçince oyun otomatik olarak duraklıyor ve mola
  ekranına dönüyor.
- **Özgürlük:** Kozaya atlayınca canavar ölmüyor; yün sargısı çözülüyor ve
  içindeki güve kanat çırparak uçup gidiyor.

### Değişti

- **İpek kozaları:** Lavanta civciv yerine yünle sarılmış, gözleri, antenleri
  ve kanat uçları görünen ipek kozaları geldi. Üstüne inince bağ çözülüyor.
- **Yeni kontrol düzeni:** Sol/sağ okları ve ZIPLA düğmesi cam efektli,
  yüksek kontrastlı; sol el düzeninde otomatik aynalanıyor.
- **Metinler:** “CİVCİVİ ÇÖZ” yerine “KOZAYI ÇÖZ”, puan dökümünde “Kurtarma”;
  bölüm adları “İpek Kozaları”, “Kozadan Çıkış” ve “Güve Festivali” oldu.

## [4.9.5] - 2026-12-13

### Düzeltmeler

- **Büyük kontroller ayarı kaldırıldı:** Kontrol pedleri artık her zaman
  görünür ve rahatça basılabilir boyutta. Kapalıyken oyunu kilitleyen ayar
  tamamen kaldırıldı; sol el düzeni korunuyor.
- **Bölüm tekrarları:** Aynı parkuru paylaşan 14/21 ve 6/36 numaralı
  bölümlerin biri yatay olarak aynalandı. Yedi bölümde başlangıç ve sepet
  yönü korunarak engel ritmi değiştirildi.
- **Final koşuları:** Her bölümün sonu aynı yay/çıkış dizisiyle bitmiyor;
  altı farklı final parkuru (yay merdiveni, ikiz kemer, iğne koridoru,
  salıncak kestirmesi, zikzak raflar, festival koşusu) sırayla kullanılıyor.
- **Hedef güvenliği:** Hedef hücresi her zaman boş zemine yerleşiyor;
  yeni final parkurlarında sepetin üstü kapatılmıyor.
- **Başlangıç ve bayrak:** Bölüm başında 1 saniyelik güvenlik halkası var;
  otomatik bayrak artık sepetin arkasına yerleşmiyor.

### Değişti

- **İplik civcivleri:** Lavanta gövde yerine altın sarısı yün gövde, düğme
  göbek, iğne gaga, lavanta atkı ve şapka iğnesiyle yeniden tasarlandı.
  Lavanta artık Mırmır'ın atkısından kopan bir iz olarak kullanılıyor.
- **Bölüm giriş kartı:** Her bölümün gerçek platform haritasından üretilen
  küçük bir kroki ve bölüme özel renk vurgusu gösteriliyor.
- **Gökyüzü ve sahne çeşitliliği:** Her dünyada sekiz ayrı gökyüzü paleti
  kullanılıyor; sahne sırası dünyaya göre döndürülüyor.
- **Bölüm seçimi:** Her bölüm karesi kendi renk vurgusunu taşıyor; tamamlanan
  bölümler tek tip renkte görünmüyor.

## [4.9.4] - 2026-12-12

### Düzeltmeler

- **Sepet dünyası:** 33–35 ve tüm Büyük Sepet bölümlerinde koyu çatı
  ortamı yerine aydınlık bahçe/gökyüzü zemini, balonlar ve bulutlar
  kullanılıyor. Bölüm tahtası kaydırılabilir olduğu için son dünya şeridi
  artık kesilmiyor.
- **Paraşüt:** Hava ZIPLA artık düşerken salıncak halkasından önce
  paraşütü açıyor. Basılı tutmak süreyi uzatıyor; ölüm/baştan başlamada
  paraşüt durumu sıfırlanıyor.
- **Paraşüt levelleri:** 21 Rüzgâr Tüneli ve 36 Son Büyük Kaçış gerçek
  boşluklu parkurlarla değiştirildi; paraşüt artık işe yarıyor.
- **Ana ekran:** Güvenli alan kenar boşlukları, daraltılmış üst menü ve
  alta eklenen durum şeridiyle sağ üst taşması ve alt boşluk giderildi.
  Kahraman kartındaki sağ kenar süsleri içeri alındı.

## [4.9.3] - 2026-12-12

### Düzeltmeler

- **Bölüm girişindeki düğmeler:** Kontrol pedleri ve üst HUD düğmeleri artık
  ilk karede görünür. Güvenli alan/boyut geldikten sonra HUD yeniden
  hizalanıyor; oyuna geçişte sayfa animasyonu devre dışı.
- **İlerleme çubuğu kaldırıldı:** HUD’daki gereksiz yol çubuğu tamamen
  çıkarıldı.

### Değişti

- **Oyun içi dünyalar:** Dünyaya göre atölye pencereleri/rafları, sera ve
  bahçe, makara katmanları, çatı/makine siluetleri ve balon gökyüzü eklendi.
  Eski genel siluet katmanı kaldırıldı.
- **Platform tasarımı:** Bölüm dünyasına göre örgü yamaları, düğme delikleri,
  iplik bantları, perçinler ve bulut pufları eklendi.
- **Ana ekran:** Kayma yapan dönen ışınlar kaldırıldı; sabit yörünge
  parıltıları ve nefes alan altın halka getirildi.

## [4.9.2] - 2026-12-11

### Eklendi

- **Bölüm ilerleme çubuğu:** HUD’ın altında topun konumunu, sepeti ve
  ilerlemeyi gösteren ince bir yol çubuğu var.
- **Mekanik tabelaları:** Paraşüt, salıncak, makas ve taç bölümlerinin
  başında yalnızca o mekaniği anlatan küçük tabelalar eklendi. Bölüm adı
  tabelası yok.
- **Üst yün rotası:** Her bölüme yayla çıkılan, iki yünlü opsiyonel bir üst
  platform eklendi. Ana yol kapanmıyor; risk/ödül rotası açılıyor.
- **Kombo geri bildirimi:** x5 komboda ek bildirim ve puan vurgusu.

## [4.9.1] - 2026-12-11

### Düzeltmeler

- **Ayarlar ekranı:** Tek sütunlu uzun panel küçük ekranlarda taşıyordu. Ses
  ve kontrol seçenekleri iki ayrı sütuna bölündü; başlık, panel ve bilgi
  notları yeniden hizalandı.
- **Yıldızlar:** Yıldızlar artık soldan sağa sırayla yanıyor. 1★ bitiş,
  2★ tüm yün **veya** temiz bitirme, 3★ ikisi birlikte. Bölüm kartındaki,
  zafer görselindeki ve ödül ekranındaki yıldız sayısı aynı kaynaktan geliyor.
- **Bölüm tabelası kaldırıldı:** Bölüm adı zaten üst HUD’da olduğu için
  oyun başındaki tabela kaldırıldı.

### Eklendi

- **Kombo sistemi:** 1.8 saniye içinde ardışık yün toplamak komboyu büyütüyor.
  x2’den itibaren yüzen kombo etiketi, x3/x5/x8’de ek titreşim ve kombo
  puanı geliyor.
- **Meydan Okuma ödülü:** Her taç, Yumak’ın çevresine kalıcı bir altın yıldız
  ekliyor. Beş taç beş yıldızlı altın iz açar. Giriş ve bitiş metinleri bu
  ödülü açıklıyor.
- **Daha uzun final parkuru:** Her bölümün sonuna yay, düşman, iğne ve son
  bir risk/ödül yünü içeren ek beat eklendi.

### Değişti

- **Ana ekran kahramanı:** Altın halkanın arkasına yavaş dönen ışınlar, topun
  arkasına nabız atan ışık ve daha dengeli bir Yumak–Mırmır yerleşimi geldi.
- **Bitiş ekranı:** Yıldız açıklaması eklendi; kombo başarısı görev
  rozetlerinde görünüyor.
- **Ayarlar:** Ses ve kontrol panelleri ayrı kartlar olarak düzenlendi.

## [4.9.0] - 2026-12-11

### Değişti

- **Bölüm sonu rankı kaldırıldı:** S / A / B / C rozetinin ne anlama geldiği
  anlaşılmıyordu. Yerine bölüm numarası rozeti geldi; puan, en iyi puan,
  yıldızlar ve yeni zafer illüstrasyonu korunuyor.
- **Bölüm sonu sol görseli:** Yumak ve Mırmır’ın yer aldığı, dönen altın
  ışınlar, atkı şeridi, yıldızlar, makaralar ve süzülen parıltılarla yeni bir
  zafer sahnesi eklendi.
- **Oyun içi bölüm tasarımı:** Her bölümün başında numara ve mekanik etiketi
  taşıyan asılı tabela var. Bölüme göre makara, kasnak, sera, su kulesi,
  uçurtma, çelenk ve platform üstü renk çizgileri eklendi.
- **Boss arenaları:** Üç mekanizma düz sıradan çıkarıldı; farklı yükseklikte
  platformlara dağıtıldı. Dev Makas arenası dönen makaslar ve köprü
  platformlarıyla yeniden kuruldu.
- **Makas Parkuru:** Üç dönen makas tehlikesi platformlara ve zemine eklendi.
- **Paraşüt bölümleri:** 20 Makara Fırtınası, 21 Rüzgâr Tüneli, 22 Sarmaşık
  Hızı, 36 Son Büyük Kaçış ve 38 Son Salıncak. Bölüm kutularında rüzgâr
  simgesi, bölüm seçiminde paraşüt listesi, giriş kartında PARAŞÜT etiketi
  gösteriliyor.
- **Paraşüt atmosferi:** Süzülen bulutlar, yukarı akan hava okları ve ek
  paraşüt siluetleri eklendi. İlk açılışta “Paraşüt açıldı” ipucu veriliyor.
- **Halka açıklamaları:** Yeşil halka İp Gücü, altın halka koruma olarak
  açıklandı. HUD’daki yün kartı İP GÜCÜ’ne dönüşüyor; mola ekranına mekanik
  açıklamaları eklendi.
- **Ana ekran kahramanı:** Yumak topunun arkasına ip izi, toz parçacıkları ve
  daha belirgin yüzen makara/düğme parıltıları eklendi.

### Düzeltmeler

- Bölüm seçim ekranındaki paraşüt listesi artık gerçek bölüm numaralarından
  üretiliyor.
- Düğme Örümceği arenasındaki altı mekanizma hatası üç mekanizmaya indirildi.

## [4.8.1] - 2026-12-11

### Düzeltmeler

- **Üst menü dokunuşları:** Ana ekran üst menüsündeki kapsül çerçevesi
  düğmelerin dokunuşlarını yutabiliyordu. Dekoratif katman artık dokunmaya
  kapalı; Bölümler, Yumak, Nasıl? ve Ayarlar düğmeleri yeniden çalışıyor.
- **Bölüm sonu düğmeleri:** Ödül kartının dekoratif çerçevesi Sıradaki,
  Bölümler, Tekrar ve paylaş düğmelerinin önüne geçebiliyordu; çerçeve
  dokunmaya kapatıldı.
- **Daha geniş dokunma alanı:** Üst menü düğmeleri 44 pt yüksekliğe çıkarıldı
  ve basılma geri bildirimi eklendi.

### Değişti

- **Ana ekran kahraman görseli zenginleştirildi:** Yumak topu artık altın
  halkanın merkezinde duruyor; arkasında lavanta-mint-altın atkı şeridi,
  yüzen makaralar, düğmeler, yörüngede parıltılar ve nefes alan halkalar var.
  Top ve Mırmır hafifçe süzülüyor.
- **Bölüm sonu arka planı:** Kağıt zeminin üzerine yüzen altın/lavanta
  parıltıları, iplik yayları ve hafif bir kutlama ışığı eklendi.

## [4.8.0] - 2026-12-11

### Eklendi

- **Bölüm sonu ödül ekranı:** Tamamlanan bölüm artık büyük puan, rank rozeti,
  yeni rekor vurgusu ve altın çerçeveyle kutlanıyor. Kart; yıldızlar, tur
  istatistikleri, görevler ve sıradaki adım arasında daha net bir hiyerarşi
  kullanıyor.
- **Puan sistemi:** Her tur bitiş, yün, temiz bitirme, hız, civciv ve ekstra
  başarımlardan puan kazanıyor. Puan dökümü bölüm sonunda satır satır
  gösteriliyor; en iyi puanlar cihazda saklanıyor.
- **Rank ve toplam puan:** Turlar S / A / B / C rankıyla değerlendiriliyor.
  Ana ekran ilerleme panelinde tüm bölümlerden toplanan puan görünüyor.
- **Animasyonlu yıldızlar:** Üç yıldız sırayla büyüyerek açılıyor; kazanılan
  yıldızlar altın dolgu ve ışıltıyla ayrılıyor.

### Değişti

- Bölüm sonu ekranındaki yıldızlar eşit boyut ve eşit aralıkla yeniden
  yerleştirildi; puan ve yıldızlar aynı ödül satırında toplandı.
- Bölüm sonu kartı daha kompakt bir yerleşim kullanıyor; puan dökümü kahraman
  görselin altına taşındı.
- Yeni rekor kırıldığında kartın çerçevesi ve gölgesi altın renge dönüyor.

### Düzeltmeler

- Eski ilerleme kayıtları korunuyor; puanlar ilk tamamlanan turlarla birikmeye
  başlıyor.

## [4.7.0] - 2026-12-11

### Değişti

- **Rüzgâr kaldırıldı:** Günün Rüyası’ndaki “Atölye Rüzgârı” oyuncuyu iten
  bir ceza gibi çalışıyordu. Yerine **Altın İp** geldi: her yün İp Gücü’nü
  doldurur, oyuncu daha sık hız/jıplama desteği alır.
- **İp Fırtınası kaldırıldı:** Kovalamaca bölümleri artık normal parkur.
  “Gölge Parkuru”, “İz Peşinde”, “Makara Sıçrayışı”, “Dişli Geçidi” ve
  “Son Sıçrayış” olarak yeniden adlandırıldı. Günlük rüya listesinden de
  çıkarıldı. Ana ekrandaki KAÇIŞ göstergesi USTALIK oldu.
- **Menü düzeltmesi:** Açılış animasyonu ana ekrandaki Bölümler / Nasıl? /
  Ayarlar düğmelerinin üzerinde kalıp dokunuşları yutabiliyordu. Bloklayan
  tam ekran açılış katmanı kaldırıldı; sayfa geçişleri yumuşak kalıyor.
- **Her bölüme farklı görünüm:** Bölüm giriş kartlarına dünyaya/level’a göre
  değişen makara, düğme, dişli, yıldız, balon, çember ve paraşüt amblemleri;
  farklı renk şeritleri ve giriş yönleri eklendi. Oyun içi arka planlara
  level’a özel büyük motifler geldi.
- **Paraşüt deneyimi iyileştirildi:** Havadayken ZIPLA’ya basmak artık
  paraşütü açıyor; basılı tutmak da çalışıyor. Açılışta hafif titreşim/ses,
  gökyüzünde rüzgâr çizgileri ve süzülen paraşüt siluetleri var.

### Düzeltmeler

- Altın İp’te İp Gücü göstergesi ve eşikleri doğru çalışıyor.
- Bölüm tahtasındaki mevcut bölüm vurgusu ve sepet çekimi korunuyor.

## [4.6.0] - 2026-12-07

### Eklendi

- **Açılış sahnesi:** Hikâyesini daha önce görmüş oyuncular için altın halka,
  iplik çizgisi, yuvarlanan Yumak ve “Yumak” wordmark’ıyla kısa bir açılış
  animasyonu. Dokunarak geçilebiliyor; hareket azaltma açıksa atlanıyor.
- **Sayfa geçişleri:** Ana ekran, bölümler, seçim ve bitiş ekranları arasında
  yumuşak fade/scale geçişi.
- **Ana ekran vitrini:** Günün Oyunu kartı gradyan poster oldu; arka planda
  yüzen iplik ışıkları ve kart üzerinde yavaş bir ışık süpürmesi var.
- **Yeni özellik rozeti:** Ana ekranda “Yün Paraşütü + Meydan Okuma” etiketi.
- **Paraşüt görevi:** Paraşütlü bölümlerde kesintisiz süzülmek bonus açıyor.

### Değişti

- Bölüm tahtası 5 dünya şeridi × 8 kare olarak sadeleşti; tüm 40 bölüm tek
  ekranda. Karelerde numara, yıldızlar ve etkinlik simgesi var.
- Oyun içi arka planlar atölye fotoğrafından arındırıldı; modern kemer,
  halka, şerit, siluet ve çelenklerle yeniden kuruldu.
- Lavanta civcivleri kanat çırparak süzülüyor.
- Bölüm sonları uzatıldı ve sepet otomatik çekim yapıyor.

## [4.5.0] - 2026-12-07

### Değişti

- **Bölüm seçimi kare tahtaya döndü:** 40 bölümün tamamı beş yatay dünya
  şeridinde, 8’er kare kutuda görünüyor. Kutu içinde numara, yıldızlar ve
  kaçış/salıncak/paraşüt/meydan okuma simgesi var.
- **Oyun içi arka planlar baştan yazıldı:** Atölye fotoğrafı/penceresi
  kaldırıldı. Yerine dünya renkli modern kemer, güneş halkası, ipek
  şeritler, makara/düğme çiçeği/dişli/balon siluetleri ve çelenkler geldi.
- **Ana ekran:** Günün Oyunu kartı mor-teal gradyanlı bir postere dönüştü;
  arka planda yüzen iplik ışıkları ve “Yeni: Yün Paraşütü + Meydan Okuma”
  rozeti var.
- **Lavanta civcivleri artık uçuyor:** Kanat çırpıyor, iplik izi bırakıyor ve
  uçurum üzerinde yürüyormuş gibi görünmüyor.
- **Bölümler uzadı:** Final sektörüne son bir yay, platform ve yün dizisi
  eklendi.
- **Sepet çekimi:** Sepete yaklaşınca veya sepeti geçince Yumak otomatik
  olarak sepetin içine çekiliyor; bölüm orada bitiyor, ileri gidince ölme
  durumu kalktı.
- **Paraşüt bonusu:** Paraşütlü bölümlerde kesintisiz süzülmek bonusu açıyor.

### Düzeltmeler

- Bölüm ekranındaki çift kart ve okunaksız kutular düzeltildi.
- Salıncak sırasında açık kalan paraşüt kapatıldı.
- Kaçış başlangıç mesajı kısaltıldı.

## [4.4.2] - 2026-12-07

### Değişti

- **Bölüm seçimi yeniden tahtaya döndü:** 40 bölümün tamamı beş dünya
  sütununda aynı ekranda görünüyor. Her bölüm satırında numara, ad, üç yıldız
  ve kaçış/salıncak/paraşüt/meydan okuma rozetleri var.
- **Daha okunaklı bölüm satırları:** Dünya renkli sütun başlıkları, ince
  ilerleme çubukları ve mevcut bölüm için vurgulu satır.
- **Arka plan siluetleri:** Yün Atölyesi’na makaralar ve bulutlar, Düğmeler
  Diyarı’na düğme çiçekleri, İplik Fabrikası’na makara kuleleri, Dev Makine’ye
  dişliler ve yıldızlar, Büyük Sepet’e balonlar eklendi.
- **Oyun şeridi ayrımı:** Arka plan siluetleri ve süsler yumuşak bir perdeyle
  geriye itildi; platformlar, iğneler ve Yumak daha net okunuyor.

### Düzeltmeler

- Bölüm ekranında iki kez görünen “Kaldığın yer” kartı kaldırıldı.
- Salıncak halkasına geçerken paraşütün açık kalması engellendi.
- Kaçış başlangıç mesajı kısa ve okunaklı hale getirildi.

## [4.4.1] - 2026-12-07

### Eklendi

- **Nasıl oynanır ekranı sekiz karta çıktı:** Salıncak, yün paraşütü, ip
  fırtınası ve meydan okuma artık kendi görselli kartlarıyla anlatılıyor.
- **Bölümler ekranında dünya sekmeleri:** Beş dünya arasında geçiş yapılıyor;
  seçili dünyanın bölümleri daha geniş kartlarla gösteriliyor.
- **Paraşüt görevi:** Paraşütlü bölümlerde 0.8 saniye kesintisiz süzülmek
  “Paraşüt” bonusunu açıyor; bölüm kartındaki rüzgâr simgesi altın oluyor.
- **Fırtına etiketi:** İp Fırtınası’nın üstünde “İP FIRTINASI” tabelası
  sallanıyor; kaçış başlarken “Fırtına soldan geliyor! Sağa koş!” ipucu
  gösteriliyor.

### Değişti

- Oyun şeridinin arkasına yumuşak bir kontrast perdesi eklendi; arka plan
  süsleri canlı kalırken Yumak, platformlar ve engeller daha net ayrışıyor.
- Bölüm kartları ve dünya başlıkları daha ferah bir yerleşime kavuştu.

## [4.4.0] - 2026-12-07

### Eklendi

- **Yün Paraşütü:** Rüzgâr Tüneli ve iki ustalık turunda havadayken ZIPLA’yı
  basılı tutunca Yumak’ın üstünde mor bir yün paraşütü açılıyor; düşüş
  yavaşlıyor ve platformlar arası geçişler daha kontrollü oluyor.
- **Bölüm seçimi yenilendi:** “Kaldığın yer” kartı, dünya simgeli bölüm
  başlıkları, dünya ilerleme çubukları ve dört sütunlu bölüm kartları.
- **Köprü süslemeleri:** Yürünebilir tahta köprülerin altına ipek halat,
  direkler ve renkli boncuklar eklendi.
- **Canlı arka planlar:** Bölümlerin arkasına dünya renklerinde çelenkler,
  küçük bayraklar ve parlayan boncuklar eklendi.

### Değişti

- **Atkı artık mor:** Mırmır’ın atkısı, hikâye parçaları, final bağı ve
  kaçıştaki iplik fırtınası marka lavantasıyla uyumlu mor tonlara geçti.
  “Mor Gölge” ve “Mor İz” kaçış bölümleri de bu yeni paleti kullanıyor.
- Bölüm seçimindeki kaçış, salıncak, paraşüt ve meydan okuma simgeleri
  güncellendi.

## [4.3.0] - 2026-12-07

### Eklendi

- **40 bölümlük kampanya:** Her dünya altı yerine sekiz bölüme çıktı. Her
  dünyada beş parkur, bir **Meydan Okuma**, bir İp Fırtınası kaçışı ve bir
  boss var. Yeni parkurlar farklı zıplama, salıncak ve düşman düzenleri
  getiriyor.
- **Meydan Okuma turları:** Beş yeni ustalık bölümü iki canla ve ara bayrak
  olmadan oynanıyor. Bölüm kartındaki taç, meydan okumanın durumunu gösteriyor.
- **Yeni ana ekran vitrini:** Sağdaki atölye çizimi yerine koyu teal ve mor
  tonlarında, altın yörünge halkalı, yüzen Yumak’lı ve Mırmır’ın kenardan
  baktığı modern bir yolculuk kartı geldi. Kartta atkı, ustalık ve bölüm
  ilerlemesi tek bakışta görünüyor.
- **Ana ekrandan Meydan Okuma kısayolu:** Sıradaki açık meydan okuma varsa
  “Meydan Okuma” düğmesi doğrudan o tura götürüyor.
- **Salıncak görevi:** Salıncak halkası olan bölümlerde “Bonus: Salıncak
  halkasını kullan” görevi eklendi; bölüm kartında ip simgesiyle görünüyor.

### Değişti

- Bölüm seçimi dört sütuna geçti; her kart artık bölüm adını, yıldızları,
  hız mührünü, kaçışı, salıncağı ve meydan okuma tacını daha okunaklı
  gösteriyor.
- 30 bölümlük kayıtlar, bölüm sırası korunarak 40 bölümlük kampanyaya
  taşınıyor; eski kaçış ve boss ilerlemesi yerinde kalıyor.
- Ana ekran ilerleme paneli ve bölüm seçimi başlığı ustalık sayısını gösteriyor.

## [4.2.1] - 2026-12-07

### Değişti

- **Mırmır yeniden çizildi:** Hikâye, final ve “Atkı Tamam” kartındaki kedi
  artık daha yuvarlak kafalı, iri bal renkli gözlü, tombul yanaklı ve mor
  atkılı sevimli bir kedi. Kulak içleri pembe, patileri görünür, kuyruğu
  yumuşak bir kıvrımla sallanıyor; gövde nefes alıyor. Aynı çizim final
  bölümündeki sepet hedefinde de kullanılıyor.
- **Mırmır artık kovalamıyor:** Hikâye dışında kedi yalnızca dostluk ve final
  anlarında görünüyor; oyun içi kaçış tamamen İp Fırtınası’na ait.

## [4.2.0] - 2026-12-07

### Eklendi

- **İp Fırtınası:** Kovalamaca bölümlerindeki Mırmır kovalamacası yerine,
  mor ipliklerden, düğmelerden ve iğnelerden oluşan bir atölye fırtınası
  geldi. Aynı yakalanma ve kaçış akışı korunuyor; oyuncu artık kediyle değil,
  büyüyen iplik dalgasıyla yarışıyor. Fırtına düzenli aralıklarla kabarıp
  hızlanıyor, çevresine iplik kıvılcımları saçıyor.
- **Atölye Rüzgârı:** Günün Rüyası kurallarına, Yumak'ı sağa sola iten
  yumuşak bir rüzgâr eklendi; günlük kurallar beşe çıktı.

### Değişti

- **İp Atölyesi kaldırıldı.** Salıncak halkaları ana bölümlerde kalıyor;
  mekanik artık ayrı bir test odasına değil, kampanyanın içine yedirilmiş
  durumda.
- **Düğme Golemi yerine Düğme Örümceği:** Üç üst üste düğmeden oluşan yığın
  gitti; yerine ipek bacaklı, iğne antenli ve dokuma ağlı **Düğme Örümceği**
  geldi.
- Yün Atölyesi bölümlerinde düz çizilmiş atölye dekoru yerine illüstratif
  atölye arka planı kullanılıyor; Yumak'ın çevresine ince bir ışık halkası
  eklendi. Amaç karakterin arka planla karışmaması.

## [4.1.0] - 2026-12-06

### Eklendi

- **Günün Rüyası:** Günlük koşulara her gün değişen bir kural eklendi.
  **Hafif Yün** daha yumuşak bir zıplama, **Çift İp** havada bir kez daha
  zıplama, **Yün Mıknatısı** daha geniş toplama alanı, **Mırmır Uyanık** ise
  günlük bölümde de kovalamaca başlatıyor.
- Günlük kart artık o günün rüya kuralını gösteriyor; günlük koşularda hafif
  lavanta atmosferi ve yıldız tozları var.

### Değişti

- Yün Atölyesi arka planına düşük opaklıkta illüstratif atölye katmanı eklendi.
- Sert inişlerde darbe hızına göre toz, kısa halka ve hafif dokunsal geri
  bildirim eklendi.

## [4.0.1] - 2026-12-06

### Değişti

- **Atölye arka planı:** Yün Atölyesi bölümlerinde, mevcut çizilmiş dekorun
  arkasına yumuşak bir illüstratif atölye katmanı eklendi. Amaç oyunun
  cream/teal paletini bozmadan derinlik ve sıcaklık vermek.
- **İniş hissi:** Sert inişlerde toz miktarı darbe hızına göre ölçekleniyor,
  kısa bir halka efekti ve hafif dokunsal geri bildirim eklendi.

## [4.0.0] - 2026-12-06

### Eklendi

- **30 bölümlük kampanya:** Her dünyada dört parkur, bir Mırmır kovalama
  bölümü ve bir boss. Toplam 30 bölüm, beş dünya.
- **Mırmır Chase 2.0:** Beş bölümde Mırmır gerçekten Yumak'ı kovalıyor.
  Yaklaşma göstergesi, tehlike vinyeti, kalp atışı titreşimi, ekran sarsıntısı
  ve hız baskısı var. Kovalamacı yakalarsa can gidiyor.
- **Oynanabilir final:** Son bölümde sepet yerine Mırmır'ın karşısına geçilir;
  "Atkıyı bağla" anı oyuncu tarafından tetiklenir. Kalpler, atkı yayı ve
  barış anı oynanışın içinde.
- **Yeni Mırmır illüstrasyonu:** Düz geometrik kedi yerine sıcak fur
  gölgeleri, dokulu atkı, ifadeli gözler ve koşu pozu olan yüksek çözünürlüklü
  bir karakter çizimi kullanılıyor.
- **Kaçış madalyası:** Kovalama bölümlerini Mırmır'a yakalanmadan bitirmek
  bonus görev olarak kaydediliyor.
- **Rank sistemi:** Bitiş, tüm yün, düşmeme, hız hedefi ve kaçış başarımına
  göre C–S rankı sonuç ekranında gösteriliyor.
- **Daha uzun bölüm seçimi:** Her dünya altı bölüm; 25 bölümlük eski kayıtlar
  yeni 30 bölümlük kampanyaya aşama eşlemesiyle taşınıyor.

## [3.0.0] - 2026-12-05

### Eklendi

- **Beş dünyalık kampanya:** 25 bölüm; her dünyada dört parkur ve bir boss
  bölümü. Yün Atölyesi, Düğmeler Diyarı, İplik Fabrikası, Dev Makine ve Büyük
  Sepet.
- **Dört boss:** Dev Makas, Dev Düğme Golemi, Makara Canavarı ve Örgü
  Makinesi Robotu. Her boss üç mekanizma etkinleştirilerek durduruluyor;
  mekanizmalar tamamlanana kadar sepet açılmıyor.
- **Final sinematiği:** Mırmır ile Final bölümünden sonra üç aşamalı kapanış:
  yanlış anlama, atkının gerçeği ve dostluk. Yumak son ilmeği atıyor.
- **Dünya kimlikleri:** Yeni dünya adları, renk paletleri, simgeleri ve
  bölüm listesi. Ana ekrandaki ilerleme artık beş dünyayı gösteriyor.

### Değişti

- Bölüm seçimi 5’li dünya gruplarına geçti; 14’lük 42 bölümlük düzen kaldırıldı.
- Eski 24, 30, 36 ve 42 bölümlük kayıtlar yeni 25 bölümlük kampanyaya oransal
  olarak taşınıyor; yün, yıldız, dokuma ipleri ve hız rozetleri korunuyor.
- Boss bölümlerinde sepet, boss yenilene kadar kilitli kalıyor.
- Final sonuç ekranı yeni dostluk kapanışına bağlandı.

## [2.8.0] - 2026-12-05

### Eklendi

- **Ana hikâye ve sinematik açılış:** Oyun ilk açılışta beş sahnelik kısa bir
  hikâye dizisiyle başlıyor. Mırmır’ın mor atkısı parçalanır, pembe Yumak
  uyanır, yanlış anlaşılma yüzünden kovalamaca başlar ve beş dünyanın kapısı
  aralanır.
- **Hikâye tekrarı:** Ana menüye **Hikâye** düğmesi eklendi; intro yeniden
  izlenebiliyor. Sahne geçişleri, ilerleme çizgisi, geri/ileri ve **Atla**
  kontrolleri var.
- **Pembe Yumak:** Hikâyenin pembe yumağı varsayılan görünüm oldu. Top
  seçimine **Pembe / Gül yünü** eklendi.
- **Manuel build akışı:** `scripts/build-unsigned-ipa.sh` eklendi. GitHub
  Actions artık push’ta kendiliğinden çalışmıyor; Codemagic’te aylık ücretsiz
  macOS dakikalarıyla elle build alınabiliyor.

### Değişti

- Kedinin adı hikâyeyle birlikte **Mırmır** olarak güncellendi; bölüm adı,
  final metinleri, paylaşım metni ve arayüz başlıkları yenilendi.
- Ana ekran açıklaması yeni hikâyeye bağlandı: atkı parçalandı, iplikler
  toplanacak ve gerçek ortaya çıkacak.
- Mağaza ve README metinleri yeni karakter adı, pembe Yumak ve açılış
  hikâyesiyle güncellendi.

## [2.7.0] - 2026-12-05

### Eklendi

- **42 bölüm:** Her bölüm grubunda 14 bölüm var. Altı yeni aksiyon bölümü
  iğne tarlaları, yaylar, iplik civcivleri, platformlar ve ip halkalarıyla
  daha yoğun.
- **İp Gücü:** Her 2 yün kısa bir hız ve zıplama desteği veriyor. HUD’daki
  yün sayacının altına ikili bir dolum göstergesi eklendi.
- Bölüm seçimi 14’lük gruplar için 7’li iki satıra ve kaydırılabilir düzene
  geçirildi.

### Değişti

- **Yıldızlar bağımsız hale geldi:** bitiş, tüm yün ve düşmeden bitirme ayrı
  yıldızlar. İplik civcivlerini çözmek artık yıldız şartı değil, bonus.
- **“Sökük” adı kaldırıldı:** düşmanlar artık **iplik civcivleri**.
- **Final anlatısı düzeltildi:** “Mırmır’ı uyandır” kaldırıldı. Oyun,
  Mırmır’ın atkısını tamamlamakla bitiyor; finalde atkıyı takıyor.
- Bölüm sonu yıldız gösterimi ve bölüm seçimi artık yıldızları tek tek
  dolduruyor; yıldız sayısı ile görevler birbirini tutuyor.
- 36 bölümlük kayıtlar yeni 42 bölümlük sıraya taşınıyor; tamamlanan
  bölümler, yünler, yıldızlar, dokuma ipleri ve hız rozetleri korunuyor.

## [2.6.0] - 2026-12-05

### Eklendi

- İp Salıncağı dört ana bölüme yerleştirildi: Kayan Raf, Çamaşır İpi,
  Salıncak ve Yıldız Tozu. Bu bölümlerde altın halkalar opsiyonel yüksek
  rota olarak kullanılabiliyor.
- **Hareketli altın halka** eklendi; İp Atölyesi’ndeki üçüncü halka artık
  yukarı-aşağı sallanıyor.
- İp Atölyesi arka planına büyük halkalar, iplik yayları ve altın ışık
  eklendi.
- Ana bölümlerde ilk kez bir halka menzile girdiğinde kısa kontrol ipucu
  gösteriliyor.

### Değişti

- İp Salıncağı daha affedici: menzil 250’den 300’e çıkarıldı, bırakma
  sıçraması yumuşatıldı ve yeniden tutunma bekleme süresi kısaltıldı.
- Ana ekrandaki marka posteri yerine **oyun içi Yumak sahnesi** kullanıldı:
  platform, seçili yumak, altın halka, iplik izi ve dokuma sepeti. Logo
  yalnızca sol üst marka kilidinde kalıyor.
- “Kendi yolunu ör.” başlığı tek satıra alındı; **ör.** aynı satırda altın
  ve italik. Altta kalan ikinci satır sorunu tamamen kaldırıldı.

## [2.5.0] - 2026-12-05

### Değişti

- **Ana ekran atölye resmi** modern bir marka posterine dönüştürüldü: büyük
  BrandMark, pastel cam zemin, ince ızgara, altın/lavanta yaylar, seçili
  yumak ve üç bölüm ilerlemesi.
- **“Kendi yolunu ör.”** başlığı iki satırlı bir düzene alındı; **“ör.”**
  altın ve italik. Negatif satır aralığı kaldırıldı, kelime artık altta
  kırpılmıyor.
- **Atölye iç mekânları modernleştirildi:** kemerli pencereler, koyu teal
  çerçeveler, krem taş eşikler, açık mermer alt panel, yivli duvar çizgileri,
  teal raflar ve daha sakin bir renk hiyerarşisi.
- Dokuma tezgâhı, makara kütüphanesi ve tavan arasındaki yapısal ahşap
  öğeler teal/ink/altın paletine taşındı.
- Platformların üst kenarına krem bir ışık çizgisi eklendi; kahverengi
  platformlar artık pencere ve duvar dekoruyla karışmıyor.
- Bahçe pergolası ve çatı su kulesi gibi dış mekân öğeleri de teal/altın
  paletine çekildi.

### Düzeltildi

- IPA ve CI artifact adından teknik build numarası kaldırıldı. Dosya artık
  `Yumak-2.5.0-unsigned.ipa`; build bilgisi yalnızca `build-info.txt` ve
  App Store Connect’te kalıyor.

## [2.4.0] - 2026-12-05

### Eklendi

- **İp Salıncağı prototipi:** Yumak havadayken **ZIPLA**’ya ikinci kez
  basınca altın çengel halkasına yün ipi atıyor, ip geriliyor ve Yumak
  sallanıyor. Tekrar basınca ipi bırakıp ileri savruluyor.
- **İp Atölyesi** test odası: 16 hücrelik boşluk, dört altın çengel ve
  salınım rotasında dört yün. Ana ekrandaki **İp Atölyesi** düğmesiyle
  açılıyor; tamamlanınca düğmede ✓ görünüyor.
- Ayrı bir ÖR/İP düğmesi yok. Menzildeyken zıplama düğmesinde küçük **İP**
  rozeti, tutununca **BIRAK** rozeti görünüyor.
- İp çizgisi, çengel halkası, menzil vurgusu, tutunma/bırakma sesleri ve
  haptik geri bildirim.

### Değişti

- Ana ekrandaki ana aksiyon satırına üçüncü bir **İp Atölyesi** girişi
  eklendi.
- “Nasıl oynanır?” ekranının alt satırında İp Atölyesi kontrol ipucu
  gösteriliyor.

## [2.3.0] - 2026-12-05

### Eklendi

- **Ana ekran baştan tasarlandı:** koyu teal atmosfer, yumuşak ışık küreleri,
  iplik çizgileri, cam kartlar, büyük serif başlık ve üst navigasyon.
- Atkı ilerlemesi, yıldız/dokuma/onarım metrikleri ve Günün Oyunu tek ve
  sade bir akışta toplandı.
- **Nasıl oynanır?** ekranı dört görselli mini sahneyle yenilendi:
  yuvarla/zıpla, yün topla, iplik civcivini çöz, bayrak ve sepet.
- Checkpoint bayrağı artık **marka logosunu** taşıyor; bayrak açılınca logo
  kısa bir nabız animasyonuyla büyüyor.

### Değişti

- **ÖR düğmesi ve ip köprüsü mekaniği kaldırıldı.** Geniş boşluklar hareketli
  platformlar ve zıplamayla geçiliyor; alt HUD daha sade.
- Ana ekran navigasyonu alt dock yerine üstte cam bir şeride taşındı.

### Düzeltildi

- ÖR düğmesinin gereksiz görünmesi ve bazen dokunuşu yutması.
- Checkpoint bayrağındaki genel yumak ambleminin marka kimliğiyle
  uyuşmaması.
- Oynanış anlatımının metin ağırlıklı ve zor okunması.

## [2.2.2] - 2026-12-05

### Düzeltildi

- **Ayarlar → Sürüm** artık yalnızca `2.2.2` gibi pazarlama sürümünü gösteriyor.
  CI build numarası `CFBundleShortVersionString` içine eklenmiş olsa bile
  arayüzde `-50` benzeri bir ek görünmüyor.
- Build numarası yalnızca App Store Connect, CI artifact’ı ve `Info.plist`
  içinde teknik takip için kalıyor; oyuncuya gösterilmiyor.

## [2.2.1] - 2026-12-05

### Düzeltildi

- **ÖR** düğmesi artık yalnızca gerçekten geniş ve dipsiz bir boşluğun
  kenarında, Yumak yerdeyken görünüyor. Zıplarken veya normal platform
  aralıklarında belirmiyor.
- Düğmenin dokunma alanı büyütüldü ve zıplama alanından önce kontrol
  ediliyor; hafif kenardan dokunuşlar artık zıplamaya kaçmıyor.
- Boşluk kenarından ayrıldıktan sonra düğme 0.35 saniye daha görünür
  kalıyor; kare arasında kaybolup dokunuşu yutması engellendi.
- Düğme üzerinde **1 YÜN** maliyeti gösteriliyor.

## [2.2.0] - 2026-12-05

### Eklendi

- Üç canlık yumak dayanıklılığı: üst HUD’daki bölüm şeridinde üç yumak
  kalbi görünüyor. İğne, düşman ve boşluk ölümleri bir can harcıyor.
- Bayraklar artık bir can yeniliyor ve son geçilen bayrak yeniden doğma
  noktası oluyor. Bayrak açıldığında “buradan devam” geri bildirimi var.
- Can bitince **“İp koptu”** kartı açılıyor; “Baştan dene” veya “Çık”
  seçenekleri sunuluyor. Böylece sonsuz yanma yerine net bir bölüm sonu var.
- Ölümde yumak dağılma animasyonu ve yeniden doğuşta 1.8 saniyelik altın
  dokunulmazlık halkası eklendi.

### Değişti

- Ölüm ve yeniden doğma fizik temasından ayrıldı: Yumak artık temas anında
  ışınlanmıyor; kısa bir dağılma animasyonundan sonra bayrakta beliriyor.
- İğne tuzaklarının çarpışma kutusu daraltıldı; kenardan sıyırma ölümleri
  azaltıldı.

### Düzeltildi

- Checkpoint’in dar yükseklik aralığı yüzünden atlanması ve yeniden doğuşun
  bölüm başında kalması.
- İğneye takılınca oyunun sapıtması ve aynı temasta art arda ölümler.
- Can göstergesinin olmaması.

## [2.1.0] - 2026-12-05

### Eklendi

- Bölüm sayısı 36’ya çıkarıldı; her bölüm grubuna iki yeni bölüm eklendi.
- Bölüm sonları 26 hücreye uzatıldı; her bölümde dört farklı, çok etaplı
  final akışı var.
- Yün topları bölüm ortasına da dağıtılıyor; böylece koleksiyon yalnızca
  sepetin yanında birikmiyor.
- Checkpoint artık küçük ve zarif bir **bayrak**: ahşap direk, dalgalanan
  lavanta flama, altın **yumak amblemi** ve yıldız. Bölümün yaklaşık %64’üne
  yerleştiriliyor; başlangıçta görünmüyor.
- Üstteki **BİTİŞ / TÜM YÜN / KUSURSUZ** şeridi kaldırıldı. HUD artık yalnızca
  bölüm adı ve yün sayacını gösteriyor.
- Işık huzmeleri, ön plan iplikleri ve platform altı süslemeler eklendi:
  atölyede püsküller, bahçede sarmaşık/yaprak, çatıda minik fenerler.
- Her bölüm grubunda dört büyük arka plan sahnesi: atölyede pencere duvarı,
  dokuma tezgâhı, makara kütüphanesi ve tavan arası; bahçede sera, pergola
  ve ay ışıklı gölet; çatıda fener sokağı, uçurtma göğü ve gözlemevi.
- Her bölüm için altı farklı gök paleti, 10 renkli atmosfer tonu, farklı
  parıltı ve parçacık renkleri.
- Bitiş artık **dokuma sepeti**: örgü gövde, ahşap sap, altın ağız, lavanta
  iplik yuvası ve püskül. Yumak sepetin içine girip kayboluyor.
- Gezen Sökükler **iplik civcivi** olarak yeniden tasarlandı: lavanta gövde,
  krem karın, altın gaga/ayaklar, iplik kuyruğu ve püskül.
- Ana menüdeki top seçimi **Yumak** olarak yeniden adlandırıldı.

### Değişti

- Kullanıcı arayüzünde sürüm yalnızca **2.1.0** olarak görünür.
- Build numarası artık parantez içinde gösterilmez; yalnızca App Store/
  TestFlight teknik takibinde, CI artifact’ında ve `build-info.txt` içinde
  tutulur.
- Sürüm satırındaki gereksiz “(4)” görünümü kaldırıldı.

### Düzeltildi

- Arka planların bölümden bölüme yeterince değişmemesi.
- Bitiş kapısının ve anlamsız “YÜN” yazısının kalması.
- Checkpoint’in bölüm başında görünmesi ve bayrak şeklinin net olmaması.
- Üst HUD’daki gereksiz görev etiketleri.

## [2.0.0] - 2026-12-04

### Eklendi

- Yeni oynanabilir yün topu: markadaki yün glifinin kulaksız ve atkısız hâli,
  koyu sarım gölgeleri, lavanta iplik ucu ve yumuşak ışık.
- Bitişte dokuma halkası ve iplik patlaması; 2.1.0’da dokuma sepetine
  dönüştürüldü.
- Her bölüm için giriş kartı: bölüm numarası, bölüm adı ve tema cümlesi.
- Bölüm bazlı renk atmosferi ve 10 renk paleti.
- 30 bölüm; 2.1.0’da 36’ya çıkarıldı.
- Düğüm checkpoint’leri için ilk fiyonk tasarımı.
- Sökükler için ilk iplik ruhu tasarımı; 2.1.0’da iplik civcivine dönüştürüldü.

### Değişti

- Kapı, “KAYIT” ve “DEVAM” yazıları kaldırıldı.
- Sürüm 2.0.0’a yükseltildi.

### Düzeltildi

- Kapı geçişinin erken tetiklenmesi ve bitişteki anlamsız yazı.
- Oynanabilir topun markadaki yün topundan kopuk durması.

## [1.2.0] - 2026-12-04

### Eklendi

- Sevilen kedi kulaklı mint yün yumağı logosu geri getirildi; mint gradyan,
  lavanta atkı, altın atkı düğmesi ve ince örgü halkasıyla rafine edildi. Yeni
  ikon, splash, BrandMark ve mağaza tanıtım görseli.
- Atölye dokuması: ana menüde dokuma ilerlemesi, duvar tezgâhı ve 30 gizli
  dokuma ipiyle renklenen yeni meta hedef.
- Bölüm sonu anıları: her bölüm grubunun tamamlanmasında atölye, bahçe ve çatı
  için kısa hikâye satırları.
- Işıklı kapı geçişi: bölüm sonunda kapıdan geçince yumak kapının içinde
  kayboluyor ve sonuç ekranı açılıyor.
- Sökükler için yeni püskül tasarımı: yumuşak gül gövde, lavanta saçaklar,
  altın boncuk, minik ayaklar ve iplik kuyruğu.

### Değişti

- Kontrol noktasındaki “KAYIT” ve kapıdaki “DEVAM” yazıları kaldırıldı;
  ikisi de metinsiz, ışıklı ve animasyonlu hale getirildi.
- Normal bölümler artık sepete dokununca değil, ışıklı kapıdan geçince
  tamamlanıyor. Sepet yünleri toplayan dekoratif bir durak oldu.
- Ana ekran, bölüm seçimi, nasıl oynanır ve sonuç metinleri “dokuma” hedefini
  anlatacak şekilde güncellendi.
- “Devam” yerine daha modern “Oyna / Sürdür” metinleri kullanılıyor.
- Söküklerin üstüne basınca dağılan iplik parçacıkları ve daha yumuşak
  animasyonlar.

### Düzeltildi

- Bölüm sonu kapısının erken tetiklenmesi; yumak artık kapı aralığına
  girdiğinde geçiş yapıyor.
- Sepetin bölümü erken bitirmesi.

## [1.1.0] - 2026-12-04

### Eklendi

- Üç bölüm grubunda toplam 30 bölüm: Atölye, Bahçe ve Çatı.
- Altı yeni bölüm: İkinci İlmek, Düğüm Atölyesi, Gizli Bahçe, Sarmaşık Yolu,
  Fener Nöbeti ve Gece Örgüi.
- Final bölümü için uyanan, atkılı Mırmır çizimi; minder, sallanan pati ve
  kalp animasyonu.
- Final sonuç ekranında ilmekli kart, güneş ışınları ve yeni Mırmır portresi.
- Uygulama içi ayarlarda sürüm ve build numarası.
- `version.json`, sürüm senkron script'i, changelog ve CI build numarası.

### Değişti

- Her bölümün son etabı daha uzun: alçak platform, yüksek yün rafı ve güvenli
  trambolin yerleşimi.
- Bölüm seçimi 3×10 düzenine geçti; hız hedefleri ve yıldız hesapları yeni
  bölüm sayısına uyarlandı.
- Eski 24 bölümlük kayıtlar yeni sıraya taşınıyor; ilerleme, yünler, görevler,
  renkli ipler ve en iyi süreler korunuyor.
- Trambolinlerin üstündeki platformlar Sökük, Baca, Bahçe Kapısı ve Son Sıra
  bölümlerinde temizlendi.
- README ve mağaza tanıtım görseli 30 bölüme göre güncellendi.

### Düzeltildi

- Trambolinden zıplayınca hemen üstteki platforma çarpma sorunu.
- Final bölümünde eski `FlatScene` görselinin kullanılması.
- Sonuç ekranındaki eski Mırmır görseli ve asimetrik yıldız algısı.

## [1.0.0] - 2026-12-01

### Eklendi

- İlk iPhone sürümü: 24 bölüm, üç yıldız hedefi, renkli ipler, sökükler,
  otomatik checkpoint, günün oyunu, top görünümleri ve atkı ilerlemesi.
- Marka ikonu, splash ve mağaza kiti.
