# Yumak — public IPA build mirror

Bu depo, **Yumak — Mırmır'ın atkısı** iOS oyununun imzasız test IPA'sını
GitHub Actions ücretsiz macOS runner'ında üretmek için kullanılan minimal
build aynasıdır. Kaynak kodun tam geliştirme geçmişi ana depoda tutulur.

## IPA üretme

`main` dalına yapılan her push, **iOS IPA** workflow'unu otomatik başlatır.
Elle tetiklemek de mümkündür:

1. GitHub'da **Actions** sekmesine git.
2. **iOS IPA** workflow'unu seç.
3. **Run workflow** → runner olarak `macos-15` bırak → çalıştır.
4. Build bitince workflow sayfasındaki **Artifacts** bölümünden
   `Yumak-<sürüm>-ipa` artifact'ını indir; zip içinden `Yumak-<sürüm>.ipa`
   dosyası çıkar.

İndirilen `.ipa` imzasızdır; Sideloadly, AltStore veya Xcode ile kendi
cihazına imzalayıp kurabilirsin.

## Sürüm

- Sürüm ve build bilgisi `version.json` dosyasındadır.
- Xcode sürümüyle senkron mu kontrol etmek için:

```bash
node scripts/version.mjs check
```

## Not

Bu depoda imzalama sertifikası, provisioning profile veya gizli anahtar
bulunmaz. Build tamamen imzasız (`CODE_SIGNING_ALLOWED=NO`) üretilir.
