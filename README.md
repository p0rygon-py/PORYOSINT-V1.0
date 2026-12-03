# poryosint v1.0 — OSINT, Multi-Hop Recon & DFIR Framework

![Version](https://img.shields.io/badge/version-v1.0-crimson)
![Python](https://img.shields.io/badge/python-3.10%2B-blue)
![Platform](https://img.shields.io/badge/platform-Linux%20%7C%20Windows%20%7C%20macOS%20%7C%20Termux-lightgrey)

`dev: p0rygon / esrarcash`

![poryosint v1.0 Terminal Arayüzü](assets/poryosint_preview.png)

**poryosint**, açık kaynak istihbaratı (OSINT), olay güdümlü çok katmanlı hedef keşfi (Multi-Hop Recon) ve dijital adli bilişim (DFIR) süreçlerini tek bir çatı altında birleştiren modüler bir siber istihbarat aracıdır. Herhangi bir API anahtarı gerektirmeden yerleşik **40+ açık istihbarat servisi** ile doğrudan çalışır; **İnteraktif Terminal (TUI)**, **Komut Satırı (CLI)** ve **Yerel Web Panelleri (WebUI & Dork/Tor WebUI)** üzerinden kullanılabilir.

---

## Öne Çıkan Özellikler

- **Pory Otonom Multi-Hop Recon Motoru (`pory`):** 24 aktif `pory_*` modülü ve 10 çapraz korelasyon kuralı ile bir bulgudan diğerine (Domain ↔ IP ↔ E-Posta ↔ Kullanıcı Adı ↔ Sızıntı ↔ Konum) otomatik pivot yapan olay güdümlü tarama motoru.
- **Domain, IP & Altyapı İstihbaratı (`domain`):** WHOIS, DNS (`A`, `AAAA`, `MX`, `TXT`, `NS`, `SOA`, `CAA`), SPF/DMARC güvenliği, pasif alt alan adı (subdomain) keşfi (`crt.sh`, CertSpotter, AlienVault OTX, URLScan, HackerTarget, AnubisDB, RapidDNS), SSL/TLS sertifika zinciri & SAN analizi, asenkron port/banner tarama ve Shodan InternetDB & CVE/EPSS sorgusu.
- **Kullanıcı Adı & Kişi İstihbaratı (`username`):** 80+ global ve yerel platformda asenkron profil doğrulama, tam isimden akıllı kullanıcı adı varyasyonu üretme, profil biyografisi/bağlantı kazıma ve GitHub commit e-posta sızıntısı tespiti.
- **E-Posta, Telefon & Sızıntı Analizi (`email` / `phone`):** Gravatar, PGP anahtar sunucusu, Holehe servis kaydı tespiti, veri ihlali ve Infostealer arşivleri (`HudsonRock Cavalier`, `XposedOrNot`, `HIBP`, `IntelX`); E.164 telefon doğrulama, operatör tespiti, Getcontact/rehber etiket sorgusu ve mesajlaşma pivot bağlantıları.
- **Sosyal Medya Aktivite & OPSEC Analizi (`comments`):** Platform yorum geçmişi, aktif saat dilimi (kronolokasyon) çıkarımı ve kişisel veri (OPSEC) sızıntı tespiti.
- **Görsel & Doküman Adli Analizi (`image` / `doc`):** EXIF/XMP/IPTC/MakerNotes ayrıştırma, GPS koordinatından açık adres çözümleme, Error Level Analysis (ELA) manipülasyon ısı haritası, LSB steganografi kontrolü, algısal hash (`aHash`, `dHash`, `pHash`) ve PDF/Office dokümanlarından yazar/yazılım/gizli URL çıkarma.
- **Clearnet & Dark Web (`.onion`) Dork Motoru (`dork`):** Hedefe özel kategorize Google/DuckDuckGo dorkları ve Tor ağı (`.onion` arama motorları) üzerinden canlı karanlık ağ taraması.
- **AI İstihbarat Analisti (`ai`):** Tarama çıktılarında bulunan bağlantıları canlı ziyaret ederek içeriklerini okuyan ve doğrulanmış bulgular üzerinden risk/korelasyon raporu ile soru-cevap desteği sunan analiz katmanı.
- **Graf & Çoklu Raporlama:** Tüm varlık ve ilişkileri bağlantı ağacı olarak görselleştirme; tek komutla **HTML**, **JSON**, **Markdown** ve **GraphML** (Maltego / Gephi uyumlu) formatlarında dışa aktarma.

---

## Kurulum

### 1. Linux & macOS (Tek Komutla Kolay Kurulum)

```bash
git clone https://github.com/p0rygon-py/PORYOSINT-V1.0.git
cd PORYOSINT-V1.0
chmod +x install.sh
./install.sh
```

> **Not:** Kali Linux veya güncel Ubuntu/Debian sistemlerde doğrudan sisteme kurulum için:
> `./install.sh --system` veya `pip3 install -r requirements.txt --break-system-packages`

### 2. Android (Termux) Kurulumu

Termux'u **F-Droid** veya resmi GitHub sürümünden kurduktan sonra aşağıdaki adımlarla doğrudan çalıştırabilirsiniz.

**Otomatik Kurulum (Önerilen):**
```bash
pkg update -y && pkg install -y git
git clone https://github.com/p0rygon-py/PORYOSINT-V1.0.git
cd PORYOSINT-V1.0
chmod +x install.sh
./install.sh
```
> `install.sh` Termux ortamını otomatik algılar; ön-derlenmiş `python-numpy`, `python-pillow`, `python-lxml`, `python-cryptography`, `tur-repo` paketlerini ve TUR wheel deposunu kendisi kurar.

**Manuel Termux Kurulumu:**
```bash
pkg update -y
pkg install -y python git clang libjpeg-turbo libxml2 libxslt zlib libpng libffi openssl file whois
pkg install -y python-numpy python-pillow python-lxml python-cryptography tur-repo
pkg update -y && pkg install -y python-pydantic-core

git clone https://github.com/p0rygon-py/PORYOSINT-V1.0.git
cd PORYOSINT-V1.0
pip install --extra-index-url https://termux-user-repository.github.io/pypi/ -r requirements.txt
python3 poryosint.py
```

**Termux Kullanım İpuçları:**
- **Hızlı Başlatma:** İlk kurulum sonrası aracı `./pory` veya `python3 poryosint.py` ile açabilirsiniz. Lisans anahtarınız ilk aktivasyonda cihaza kalıcı olarak kilitlenir; çıkış yapıp tekrar girdiğinizde yeniden anahtar istemez.
- **Telefon Ekranı Arayüzü:** Termux algılandığında kompakt logo, net numaralı mobil menü (`[01]`–`[15]`, `[00]`) ve dar ekrana uyumlu tablolar otomatik açılır.
- **Galeri / PDF Dosyalarına Erişim:** Telefonunuzdaki fotoğraf ve dokümanları (`image` / `doc`) taramak için bir kez `termux-setup-storage` komutunu çalıştırın (dosyalar `~/storage/shared/` altında erişilir).
- **Web Paneli (Mobil Tarayıcı):** `python3 poryosint.py webui` başlattıktan sonra telefonunuzdaki tarayıcıdan `http://127.0.0.1:8090` adresine girebilirsiniz.
- **Tor Desteği (Opsiyonel):** `pkg install -y tor && tor &`
- **Güncelleme:** `cd PORYOSINT-V1.0 && git pull`

### 3. Windows (Windows 10 / 11)

Proje klasöründeki `install.bat` dosyasına çift tıklayın veya CMD/PowerShell üzerinden çalıştırın:
```bat
install.bat
```

### 4. Manuel Kurulum (Linux / macOS — Sanal Ortam)

```bash
git clone https://github.com/p0rygon-py/PORYOSINT-V1.0.git
cd PORYOSINT-V1.0

python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

---

## Kullanım

### 1. İnteraktif Terminal Konsolu (TUI)
```bash
python3 poryosint.py
```

### 2. Tarayıcı Tabanlı Web Panelleri
```bash
# Ana Recon, İlişki Grafı ve Olay Akışı Web Konsolu (http://127.0.0.1:8090)
python3 poryosint.py webui

# Clearnet & Dark Web (.onion) Dork Arama Paneli (http://127.0.0.1:8091)
python3 poryosint.py dorkweb
```

### 3. Komut Satırı (CLI) Modülleri
```bash
# Otonom Multi-Hop Recon Motoru
python3 poryosint.py pory example.com --hops 2
python3 poryosint.py pory kullanici_adi --hops 2 --ai

# Tekil Modüller
python3 poryosint.py domain example.com --export
python3 poryosint.py username torvalds --export
python3 poryosint.py email target@example.com --export
python3 poryosint.py phone "+905321112233" --export
python3 poryosint.py comments kullanici_adi --export
python3 poryosint.py image /path/to/photo.jpg --export
python3 poryosint.py doc /path/to/document.pdf --export
python3 poryosint.py dork "example.com" --scan
```

---

## Proje Yapısı

```text
poryosint/
├── poryosint.py              # CLI & TUI ana giriş noktası
├── install.sh                # Linux / macOS / Termux otomatik kurulum & başlatıcı
├── install.bat               # Windows 10 / 11 otomatik kurulum & başlatıcı
├── config.example.yaml       # Servis, yerel araç ve opsiyonel API yapılandırma şablonu
├── requirements.txt          # Python bağımlılıkları
├── LICENSE                   # Ticari & Kapalı Kaynak Lisansı
├── .gitignore                # Git hariç tutma kuralları
├── KURULUM.txt               # Detaylı çoklu platform kurulum ve kullanım kılavuzu
├── assets/
│   └── poryosint_preview.png # Arayüz önizleme görseli
├── core/
│   ├── engine.py             # Asenkron HTTP istemcisi, ayar yöneticisi ve Knowledge Graph
│   ├── graph_reporter.py     # HTML, JSON, Markdown ve GraphML rapor üretici
│   └── license_guard.py      # Tek kullanımlık anahtar ve donanım kimliği (HWID) doğrulama
├── modules/
│   ├── spiderfoot_engine.py  # 24 modüllü ve 10 korelasyon kurallı multi-hop recon motoru
│   ├── domain_intel.py       # Domain, DNS, Subdomain, SSL/TLS ve Port analizi
│   ├── username_intel.py     # 80+ platform kullanıcı adı ve kişi araması
│   ├── identity_intel.py     # E-posta, telefon, sızıntı ve rehber etiket analizi
│   ├── comment_intel.py      # Sosyal aktivite, yorum ve kronolokasyon analizi
│   ├── image_intel.py        # Görsel EXIF, GPS, ELA, Stego ve tersine görsel adli analiz
│   ├── dork_doc_intel.py     # Doküman metadata ayrıştırıcı ve Clearnet/Tor dork motoru
│   ├── api_integrations.py   # 40+ anahtarsız açık istihbarat servisi entegrasyonu
│   ├── ai_analyst.py         # Canlı bağlantı kazıyıcı ve yapay zeka istihbarat analisti
│   ├── webui_server.py       # Yerel web konsolu sunucusu (127.0.0.1:8090)
│   └── dork_webui.py         # Dork & Dark Web (.onion) web arayüzü (127.0.0.1:8091)
├── ui/
│   └── terminal_ui.py        # Rich tabanlı interaktif terminal arayüzü
└── reports/                  # Otomatik üretilen rapor ve adli analiz çıktıları
```

---

## Lisans

Bu yazılım ticari lisans altındadır. Geliştiricinin yazılı izni olmadan kaynak veya derlenmiş dosyaların kopyalanması, dağıtılması, tersine mühendislik (reverse engineering) yapılması veya yeniden satılması yasaktır. Detaylar için [LICENSE](LICENSE) dosyasına göz atabilirsiniz.

## Yasal Uyarı

Bu araç yalnızca **yetkili güvenlik araştırmaları, siber tehdit istihbaratı (CTI), adli bilişim (DFIR) analizleri ve eğitim** amacıyla geliştirilmiştir. Aracın kullanımından doğabilecek yasal sorumluluk tamamen kullanıcıya aittir.
