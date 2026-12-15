# Yumak — public unsigned IPA build mirror

Bu depo, **Yumak — Mırmır'ın atkısı** iOS oyununun imzasız test IPA'sını
GitHub Actions ücretsiz macOS runner'ında üretmek için kullanılan minimal
build aynasıdır. Kaynak kodun tam geliştirme geçmişi ana depoda tutulur.

## IPA üretme

`main` dalına yapılan her push, **iOS Unsigned IPA** workflow'unu otomatik
başlatır. Elle tetiklemek de mümkündür:

1. GitHub'da **Actions** sekmesine git.
2. **iOS Unsigned IPA** workflow'unu seç.
3. **Run workflow** → runner olarak `macos-15` bırak → çalıştır.
4. Build bitince workflow sayfasındaki **Artifacts** bölümünden
   `Yumak-<sürüm>-unsigned-ipa` dosyasını indir.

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
