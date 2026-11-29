# ⚽ OBS Futbol / Maç Zamanlayıcısı v2.0

OBS Studio için geliştirilmiş, futbol maçlarını canlı yayınlarken ekranda gerçek zamanlı maç saati göstermek için tasarlanmış Lua scripti.

---

## 📋 Özellikler

- ⏱ **MM:SS** formatında ileri sayım zamanlayıcısı
- 🔄 Futbolun iki yarı yapısına uygun **otomatik duruş** sistemi
- ⚙️ **Özelleştirilebilir yarı bitiş süreleri** (varsayılan: 45:00 / 90:00)
- 🔁 Devre arası ve maç sonu akıllı buton sistemi
- ⌨️ OBS **Hotkey (klavye kısayolu)** desteği
- 🎨 Siyah / beyaz metin rengi ve şeffaf arka plan
- ✏️ İstenilen süreye **anında atlama** (SET TIME)

---

## 🖥️ Sistem Gereksinimleri

| Gereksinim | Detay |
|---|---|
| OBS Studio | 27.0 veya üzeri |
| İşletim Sistemi | Windows / macOS / Linux |
| Ek Kütüphane | Yok (saf Lua) |

---

## 📦 Kurulum

### 1. Script Dosyasını İndir
`obs-match-timer-TR.lua` dosyasını bilgisayarınıza kaydedin.  
Örnek konum: `C:\OBS-Scripts\` veya `~/OBS-Scripts/`

### 2. OBS'e Script Ekleyin
```
Araçlar (Tools) → Script'ler (Scripts) → + → obs-match-timer-TR.lua → Aç
```

### 3. OBS'de Metin Kaynağı Oluşturun
```
Kaynak Listesi → + → Metin (GDI+) → Ad: Timer_Text → Tamam
```

### 4. Script'te Kaynağı Seçin
OBS Script panelinde **Metin Kaynağı** açılır listesinden `Timer_Text`'i seçin.

---

## 🎮 Kullanım

### Durum Akışı

```
[BAŞLAT]
   │
   ▼
1. Yarı sayılır (00:00 → 45:00*)
   │
   └─► 45:00*'da otomatik durur → Devre Arası
                                        │
                                   [DEVAM]
                                        │
                                        ▼
                                 2. Yarı sayılır (45:00* → 90:00*)
                                        │
                                        └─► 90:00*'da otomatik durur → Maç Sonu
                                                                             │
                                                                        [BAŞLAT]
                                                                             │
                                                                             ▼
                                                                     00:00'dan Yeni Maç
```
> *Varsayılan süreler. Ayarlar panelinden özelleştirilebilir.

---

### ⚙️ Ayarlar Paneli

| Alan | Açıklama |
|---|---|
| **Metin Kaynağı** | OBS'deki metin kaynağını seçin |
| **1. Yarı Bitiş Süresi** | Boş bırakılırsa 45:00 |
| **2. Yarı Bitiş Süresi** | Boş bırakılırsa 90:00 |
| **✅ Yarı Sürelerini Uygula** | Girilen süreleri aktive eder |

### 🕹️ Butonlar

| Buton | Açıklama |
|---|---|
| **BAŞLAT** | Sayacı başlatır (1. Yarı veya yeni maç) |
| **PAUSE** | Sayacı duraklat (süre kaybolmaz) |
| **DEVAM** | Devre arasından 2. Yarıyı başlatır |
| **⏹ RESET** | Süreyi 00:00 yapar ve durdurur |
| **⏱ SET** | Yazılan süreye (örn. 42:00) atlayarak oradan başlatır |

### ⌨️ Klavye Kısayolları

Kısayol atamak için:
```
OBS → Ayarlar (Settings) → Kısayollar (Hotkeys)
```
Aşağıdaki 3 işleme kısayol atayabilirsiniz:
- `[Maç Timer] BAŞLAT / PAUSE / DEVAM`
- `[Maç Timer] RESET (00:00)`
- `[Maç Timer] SET TIME Uygula`

---

## 🎨 Metin Rengi Özelleştirme

Script dosyasını bir metin editörüyle açıp şu satırı bulun:

```lua
text_color_mode = "black"   -- "black", "white", "custom"
```

| Değer | Sonuç |
|---|---|
| `"black"` | Siyah metin |
| `"white"` | Beyaz metin |
| `"custom"` | OBS kaynak ayarlarındaki renk kullanılır |

---

## 🏟️ Kullanım Senaryoları

**Standart Futbol Maçı (45/90)**
- Alan boş bırakılır, varsayılan değerler kullanılır.

**Gençlik / Amatör Maçı (35/70)**
- 1. Yarı: `35:00` → 2. Yarı: `70:00` yazıp **Uygula**'ya basın.

**Turnuva / Özel Format (40/80)**
- 1. Yarı: `40:00` → 2. Yarı: `80:00` yazıp **Uygula**'ya basın.

**Maç Ortasından Başlatma**
- SET TIME alanına `42:00` yazın ve **SET** butonuna basın.

---

## ❓ Sık Sorulan Sorular

**S: Metin kaynak listesinde kaynağım çıkmıyor?**  
C: Kaynak türünün `Metin (GDI+)` veya `Metin (FreeType 2)` olduğundan emin olun. Oluşturduktan sonra OBS Script penceresini kapatıp tekrar açın.

**S: Süre duraklattıktan sonra devam ettiğimde kayıyor mu?**  
C: Hayır. Script nanosaniye hassasiyetiyle çalışır, duraklatma/devam etmede süre kaybolmaz.

**S: Birden fazla maç için aynı scripti kullanabilir miyim?**  
C: Evet. Her maç öncesi **RESET** butonuna basmanız yeterli.

---

## 📄 Lisans

MIT License — Özgürce kullanabilir, değiştirebilir ve paylaşabilirsiniz.

---

## 🤝 Katkı & İletişim

Hata bildirimi veya öneriniz varsa GitHub Issues üzerinden iletişime geçebilirsiniz.
