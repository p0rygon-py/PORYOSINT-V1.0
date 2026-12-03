#!/usr/bin/env bash
# ==============================================================================
#  poryosint v1.0 // OSINT & Dijital Adli Analiz Aracı — Kolay Kurulum & Başlatıcı
#  dev: p0rygon & esrarcash  |  we are p0rygon
#  Desteklenen Sistemler: Linux (Kali, Ubuntu, Debian, Parrot, Arch, Fedora),
#                         macOS ve Android (Termux)
# ==============================================================================

set -e

# Renk Tanımları
RED='\033[0;31m'
BRED='\033[1;31m'
GREEN='\033[0;32m'
BGREEN='\033[1;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
DIM='\033[2m'
NC='\033[0m'

REPO_URL="https://github.com/p0rygon-py/PORYOSINT-V1.0.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

MODE="auto-launch"
USE_VENV=1
INSTALL_EXTRAS=0
FORCE_REINSTALL=0
IS_TERMUX=0
if [[ -n "${PREFIX:-}" && "${PREFIX}" == *"com.termux"* ]] || [[ -n "${TERMUX_VERSION:-}" ]]; then
    IS_TERMUX=1
fi
PASS_ARGS=()

while [[ $# -gt 0 ]]; do
    case "$1" in
        --install-only|--no-run)
            MODE="install-only"
            shift
            ;;
        --menu)
            MODE="menu"
            shift
            ;;
        --system|--no-venv)
            USE_VENV=0
            shift
            ;;
        --extras|--optional)
            INSTALL_EXTRAS=1
            shift
            ;;
        --reinstall|--update)
            FORCE_REINSTALL=1
            shift
            ;;
        --tui)
            MODE="tui"
            shift
            ;;
        --webui)
            MODE="webui"
            shift
            ;;
        --dorkweb)
            MODE="dorkweb"
            shift
            ;;
        -h|--help)
            echo -e "${BRED}poryosint v1.0 — Linux / macOS / Termux Kolay Kurulum Betiği${NC}"
            echo ""
            echo "Kullanım:"
            echo "  ./install.sh                  Kurulumu tamamlar ve başlatma menüsünü açar"
            echo "  ./install.sh --install-only   Sadece kurulumu yapar, aracı başlatmaz"
            echo "  ./install.sh --system         Sanal ortam (venv) yerine doğrudan sisteme kurar"
            echo "  ./install.sh --extras         Opsiyonel araçları da kurar (Tor, Holehe, Subfinder)"
            echo "  ./install.sh --reinstall      Sanal ortamı ve kütüphaneleri baştan kurar"
            echo "  ./install.sh --tui            Kurulum sonrası doğrudan Terminal (TUI) açar"
            echo "  ./install.sh --webui          Kurulum sonrası doğrudan Web Panelini (8090) açar"
            echo "  ./install.sh --dorkweb        Kurulum sonrası doğrudan Dork/Tor Web Panelini (8091) açar"
            exit 0
            ;;
        *)
            PASS_ARGS+=("$1")
            shift
            ;;
    esac
done

print_banner() {
    clear 2>/dev/null || true
    if [[ $IS_TERMUX -eq 1 ]]; then
        echo -e "${BRED}========================================${NC}"
        echo -e "${WHITE} poryosint v1.0 ${DIM}//${NC} ${BRED}OSINT & DFIR${NC}"
        echo -e "${DIM} dev: p0rygon & esrarcash (Termux)${NC}"
        echo -e "${BRED}========================================${NC}"
        echo ""
        return
    fi
    echo -e "${BRED}================================================================================${NC}"
    echo -e "${WHITE}  poryosint v1.0 ${DIM}//${NC} ${BRED}OSINT, Multi-Hop Recon & DFIR Framework${NC}"
    echo -e "${DIM}  dev: p0rygon & esrarcash  |  we are p0rygon${NC}"
    echo -e "${BRED}================================================================================${NC}"
    echo ""
}

info()    { echo -e "${CYAN}[*]${NC} $1"; }
success() { echo -e "${BGREEN}[+]${NC} $1"; }
warn()    { echo -e "${YELLOW}[!]${NC} $1"; }
error()   { echo -e "${BRED}[-]${NC} $1"; }

run_privileged() {
    if [[ $EUID -eq 0 ]]; then
        "$@"
    elif command -v sudo >/dev/null 2>&1; then
        sudo "$@"
    else
        warn "Root yetkisi (sudo) bulunamadı, komut doğrudan çalıştırılıyor: $*"
        "$@"
    fi
}

# 1. Proje dizini kontrolü (Tek başına indirildiyse git clone yap)
ensure_project_files() {
    if [[ ! -f "poryosint.py" || ! -f "requirements.txt" ]]; then
        warn "Bulunulan dizinde poryosint dosyaları tespit edilemedi."
        if ! command -v git >/dev/null 2>&1; then
            info "Git kuruluyor..."
            if [[ $IS_TERMUX -eq 1 ]]; then
                pkg update -y || true
                pkg install -y git
            elif command -v apt-get >/dev/null 2>&1; then
                run_privileged apt-get update -y && run_privileged apt-get install -y git
            elif command -v pacman >/dev/null 2>&1; then
                run_privileged pacman -Sy --noconfirm git
            elif command -v dnf >/dev/null 2>&1; then
                run_privileged dnf install -y git
            fi
        fi
        info "poryosint deposu klonlanıyor (${REPO_URL})..."
        git clone "$REPO_URL" poryosint
        cd poryosint
        SCRIPT_DIR="$(pwd)"
        success "Proje dosyaları indirildi: $SCRIPT_DIR"
    fi
}

# 2. Sistem ve Python 3.10+ paketlerinin kontrolü
ensure_system_packages() {
    # Termux kontrolü
    if [[ $IS_TERMUX -eq 1 ]]; then
        info "Android (Termux) ortamı tespit edildi."
        pkg update -y || true
        info "Termux temel ve ön-derlenmiş Python paketleri kuruluyor..."
        pkg install -y python git clang binutils pkg-config libjpeg-turbo libxml2 libxslt zlib libpng libffi openssl file whois || true
        pkg install -y python-numpy python-pillow python-lxml python-cryptography || true
        pkg install -y tur-repo exiftool 2>/dev/null || true
        pkg update -y >/dev/null 2>&1 || true
        pkg install -y python-pydantic-core 2>/dev/null || true
        USE_VENV=0
        return
    fi

    local need_install=0
    if ! command -v python3 >/dev/null 2>&1; then
        need_install=1
    elif ! python3 -c "import pip" >/dev/null 2>&1 && ! command -v pip3 >/dev/null 2>&1; then
        need_install=1
    elif [[ $USE_VENV -eq 1 ]] && ! python3 -c "import venv, ensurepip" >/dev/null 2>&1; then
        need_install=1
    fi

    if [[ $need_install -eq 1 ]]; then
        info "Eksik sistem paketleri (python3, pip, venv) yükleniyor..."
        if command -v apt-get >/dev/null 2>&1; then
            run_privileged apt-get update -y
            run_privileged apt-get install -y python3 python3-pip python3-venv python3-dev libxml2-dev libxslt1-dev zlib1g-dev
        elif command -v pacman >/dev/null 2>&1; then
            run_privileged pacman -Sy --noconfirm python python-pip
        elif command -v dnf >/dev/null 2>&1; then
            run_privileged dnf install -y python3 python3-pip python3-devel
        elif command -v zypper >/dev/null 2>&1; then
            run_privileged zypper install -y python3 python3-pip python3-venv
        elif command -v brew >/dev/null 2>&1; then
            brew install python
        else
            warn "Paket yöneticisi otomatik tespit edilemedi. Lütfen Python 3.10+, pip ve venv paketlerini manuel kurun."
        fi
    fi

    if ! command -v python3 >/dev/null 2>&1; then
        error "Python3 bulunamadı! Lütfen Python 3.10 veya üzeri bir sürüm yükleyin."
        exit 1
    fi

    local py_ver
    py_ver="$(python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')"
    local py_ok
    py_ok="$(python3 -c 'import sys; print(1 if sys.version_info >= (3, 10) else 0)')"
    if [[ "$py_ok" != "1" ]]; then
        warn "Tespit edilen Python sürümü: $py_ver (Önerilen: Python 3.10+)"
    else
        success "Python sürümü doğrulandı: Python $py_ver"
    fi
}

# 3. Sanal Ortam (venv) ve requirements.txt kurulumu
setup_python_environment() {
    PY_EXEC="python3"
    PIP_EXEC="pip3"

    if [[ $FORCE_REINSTALL -eq 1 && -d "venv" ]]; then
        info "Mevcut sanal ortam (venv) temizleniyor..."
        rm -rf venv
    fi

    if [[ $USE_VENV -eq 1 ]]; then
        if [[ ! -f "venv/bin/python" ]]; then
            info "Sanal ortam (venv) oluşturuluyor..."
            if python3 -m venv venv; then
                success "Sanal ortam oluşturuldu: $SCRIPT_DIR/venv"
            else
                warn "Sanal ortam oluşturulamadı, doğrudan sistem kurulumuna geçiliyor..."
                USE_VENV=0
            fi
        else
            success "Mevcut sanal ortam bulundu: $SCRIPT_DIR/venv"
        fi
    fi

    if [[ $USE_VENV -eq 1 && -f "venv/bin/python" ]]; then
        PY_EXEC="$SCRIPT_DIR/venv/bin/python"
        PIP_EXEC="$SCRIPT_DIR/venv/bin/pip"

        if [[ $FORCE_REINSTALL -eq 1 ]] || ! "$PY_EXEC" -c "import rich, httpx, dns, whois, PIL, numpy, bs4, lxml, pypdf, exifread, phonenumbers, networkx, yaml, fastapi, uvicorn, pydantic" >/dev/null 2>&1; then
            info "pip güncelleniyor ve Python bağımlılıkları (requirements.txt + holehe) kuruluyor..."
            "$PY_EXEC" -m pip install --upgrade pip setuptools wheel
            "$PIP_EXEC" install -r requirements.txt
            "$PIP_EXEC" install holehe >/dev/null 2>&1 || true
            success "Tüm Python kütüphaneleri ve yardımcı araçlar başarıyla yüklendi."
        else
            success "Tüm Python kütüphaneleri zaten kurulu ve hazır."
        fi
    else
        if [[ $IS_TERMUX -eq 1 ]]; then
            if [[ $FORCE_REINSTALL -eq 1 ]] || ! python3 -c "import rich, httpx, dns, whois, PIL, numpy, bs4, pypdf, exifread, phonenumbers, networkx, yaml, fastapi, uvicorn, pydantic" >/dev/null 2>&1; then
                info "Termux için Python bağımlılıkları yükleniyor (TUR wheel deposu aktif)..."
                local tur_idx="https://termux-user-repository.github.io/pypi/"
                if ! python3 -m pip install --extra-index-url "$tur_idx" -r requirements.txt; then
                    warn "Bazı paketler ön-derlenmiş olarak bulunamadı, Rust/derleme araçları ile tekrar deneniyor..."
                    pkg install -y rust maturin 2>/dev/null || true
                    if ! python3 -m pip install --extra-index-url "$tur_idx" -r requirements.txt; then
                        warn "WebUI (pydantic/fastapi) kurulumu tamamlanamadı; çekirdek TUI/CLI bağımlılıkları kuruluyor..."
                        python3 -m pip install --extra-index-url "$tur_idx" rich httpx dnspython python-whois Pillow numpy beautifulsoup4 pypdf ExifRead phonenumbers networkx PyYAML
                    fi
                fi
                python3 -m pip install holehe >/dev/null 2>&1 || true
                success "Termux Python kütüphaneleri hazır."
            else
                success "Tüm Python kütüphaneleri zaten kurulu ve hazır."
            fi
        else
            info "Python bağımlılıkları sisteme yükleniyor..."
            if python3 -m pip install -r requirements.txt --break-system-packages 2>/dev/null; then
                python3 -m pip install holehe --break-system-packages >/dev/null 2>&1 || true
                success "Kütüphaneler (--break-system-packages ile) kuruldu."
            else
                python3 -m pip install -r requirements.txt
                python3 -m pip install holehe >/dev/null 2>&1 || true
                success "Kütüphaneler kuruldu."
            fi
        fi
    fi
}

# 4. Yapılandırma, klasör ve çalıştırma izinleri
finalize_project_setup() {
    if [[ ! -f "config.yaml" && -f "config.example.yaml" ]]; then
        cp config.example.yaml config.yaml
        success "Varsayılan yapılandırma dosyası oluşturuldu: config.yaml"
    fi

    mkdir -p reports
    chmod +x poryosint.py 2>/dev/null || true
    chmod +x install.sh 2>/dev/null || true

    # Hızlı başlatıcı kısayol betiği (./pory)
    cat > "$SCRIPT_DIR/pory" << 'EOF'
#!/usr/bin/env bash
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR"
if [[ -x "$DIR/venv/bin/python" ]]; then
    exec "$DIR/venv/bin/python" "$DIR/poryosint.py" "$@"
else
    exec python3 "$DIR/poryosint.py" "$@"
fi
EOF
    chmod +x "$SCRIPT_DIR/pory"
    success "Hızlı başlatıcı oluşturuldu: ./pory"
}

# 5. Opsiyonel yardımcı araçlar (Tor, Holehe, Subfinder)
install_optional_tools() {
    echo ""
    info "Opsiyonel yardımcı OSINT araçları kuruluyor (Tor, Holehe, Subfinder)..."
    if [[ $IS_TERMUX -eq 1 ]]; then
        pkg install -y tor exiftool 2>/dev/null || true
        python3 -m pip install holehe || warn "Holehe kurulamadı."
        info "Termux'ta Tor servisini arka planda başlatmak için: tor &"
        success "Opsiyonel araçların kurulumu tamamlandı."
        return
    fi
    if command -v apt-get >/dev/null 2>&1; then
        run_privileged apt-get update -y
        run_privileged apt-get install -y tor
        run_privileged apt-get install -y subfinder 2>/dev/null || warn "Subfinder apt deposunda bulunamadı (atlandı)."
        if command -v systemctl >/dev/null 2>&1; then
            run_privileged systemctl enable --now tor 2>/dev/null || true
        fi
    elif command -v pacman >/dev/null 2>&1; then
        run_privileged pacman -Sy --noconfirm tor
    fi

    if [[ -x "$SCRIPT_DIR/venv/bin/pip" ]]; then
        "$SCRIPT_DIR/venv/bin/pip" install holehe || warn "Holehe kurulamadı."
    else
        python3 -m pip install holehe --break-system-packages 2>/dev/null || python3 -m pip install holehe || true
    fi
    success "Opsiyonel araçların kurulumu tamamlandı."
}

# 6. İnteraktif Başlatma Menüsü
interactive_menu() {
    while true; do
        echo ""
        if [[ $IS_TERMUX -eq 1 ]]; then
            echo -e "${BRED}----------------------------------------${NC}"
            echo -e "${WHITE} KURULUM TAMAM — BAŞLATMA MENÜSÜ${NC}"
            echo -e "${BRED}----------------------------------------${NC}"
            echo -e " ${BRED}[1]${NC} Terminal Arayüzü ${DIM}(TUI)${NC}"
            echo -e " ${BRED}[2]${NC} Web Paneli ${DIM}(127.0.0.1:8090)${NC}"
            echo -e " ${BRED}[3]${NC} Dork & Tor Panel ${DIM}(:8091)${NC}"
            echo -e " ${BRED}[4]${NC} HWID & Lisans Durumu"
            echo -e " ${BRED}[5]${NC} Ek Araçlar ${DIM}(Tor/Holehe)${NC}"
            echo -e " ${BRED}[6]${NC} Kütüphaneleri Güncelle"
            echo -e " ${BRED}[0]${NC} Çıkış"
            echo -e "${BRED}----------------------------------------${NC}"
        else
            echo -e "${BRED}--------------------------------------------------------------------------------${NC}"
            echo -e "${WHITE}  KURULUM TAMAMLANDI — BAŞLATMA MENÜSÜ${NC}"
            echo -e "${BRED}--------------------------------------------------------------------------------${NC}"
            echo -e "  ${BRED}[1]${NC} İnteraktif Terminal Arayüzünü Başlat ${DIM}(TUI Konsolu)${NC}"
            echo -e "  ${BRED}[2]${NC} Web Panelini Başlat ${DIM}(WebUI — http://127.0.0.1:8090)${NC}"
            echo -e "  ${BRED}[3]${NC} Dork & Tor (.onion) Web Panelini Başlat ${DIM}(http://127.0.0.1:8091)${NC}"
            echo -e "  ${BRED}[4]${NC} Cihaz Kimliği (HWID) ve Lisans Durumunu Göster"
            echo -e "  ${BRED}[5]${NC} Opsiyonel Ek Araçları Kur ${DIM}(Tor Servisi, Holehe, Subfinder)${NC}"
            echo -e "  ${BRED}[6]${NC} Kütüphaneleri Güncelle / Yeniden Kur"
            echo -e "  ${BRED}[0]${NC} Çıkış"
            echo -e "${BRED}--------------------------------------------------------------------------------${NC}"
            echo -e "  ${DIM}İpucu: Daha sonra doğrudan '${WHITE}./pory${DIM}' veya '${WHITE}./install.sh${DIM}' yazarak başlatabilirsiniz.${NC}"
        fi
        echo ""
        read -rp " Seçiminiz [1-6 / 0]: " choice

        case "${choice:-1}" in
            1)
                echo ""
                info "poryosint Terminal Arayüzü (TUI) başlatılıyor..."
                exec "$PY_EXEC" poryosint.py "${PASS_ARGS[@]}"
                ;;
            2)
                echo ""
                info "poryosint Web Paneli başlatılıyor (http://127.0.0.1:8090)..."
                exec "$PY_EXEC" poryosint.py webui "${PASS_ARGS[@]}"
                ;;
            3)
                echo ""
                info "poryosint Dork & Tor Web Paneli başlatılıyor (http://127.0.0.1:8091)..."
                exec "$PY_EXEC" poryosint.py dorkweb "${PASS_ARGS[@]}"
                ;;
            4)
                echo ""
                "$PY_EXEC" poryosint.py --license-info || true
                ;;
            5)
                install_optional_tools
                ;;
            6)
                FORCE_REINSTALL=1
                setup_python_environment
                FORCE_REINSTALL=0
                ;;
            0|q|Q|exit)
                echo ""
                success "Kurulum hazır. İstediğiniz zaman './pory' komutuyla aracı başlatabilirsiniz."
                exit 0
                ;;
            *)
                warn "Geçersiz seçim: $choice"
                ;;
        esac
    done
}

# Ana Akış
print_banner
ensure_project_files
ensure_system_packages
setup_python_environment
finalize_project_setup

if [[ $INSTALL_EXTRAS -eq 1 ]]; then
    install_optional_tools
fi

if [[ ${#PASS_ARGS[@]} -gt 0 && "$MODE" == "auto-launch" ]]; then
    exec "$PY_EXEC" poryosint.py "${PASS_ARGS[@]}"
fi

case "$MODE" in
    install-only)
        echo ""
        success "poryosint v1.0 kurulumu başarıyla tamamlandı!"
        echo -e "  Başlatmak için: ${WHITE}./pory${NC} veya ${WHITE}$PY_EXEC poryosint.py${NC}"
        ;;
    tui|auto-launch)
        echo ""
        success "Kurulum tamamlandı! poryosint başlatılıyor..."
        echo ""
        exec "$PY_EXEC" poryosint.py "${PASS_ARGS[@]}"
        ;;
    webui)
        exec "$PY_EXEC" poryosint.py webui "${PASS_ARGS[@]}"
        ;;
    dorkweb)
        exec "$PY_EXEC" poryosint.py dorkweb "${PASS_ARGS[@]}"
        ;;
    menu|interactive|*)
        interactive_menu
        ;;
esac
