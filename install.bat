@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul 2>&1
title poryosint v1.0 // Kolay Kurulum ve Baslatici (dev: p0rygon ^& esrarcash)

:: Betigin bulundugu klasore gec
cd /d "%~dp0"

set "REPO_URL=https://github.com/p0rygon-py/PORYOSINT-V1.0.git"
set "PY_CMD="
set "VENV_PY=%~dp0venv\Scripts\python.exe"
set "VENV_PIP=%~dp0venv\Scripts\pip.exe"

:BANNER
cls
echo ================================================================================
echo   poryosint v1.0 // OSINT, Multi-Hop Recon ^& DFIR Framework
echo   dev: p0rygon ^& esrarcash  ^|  we are p0rygon
echo   Platform: Windows 10 / Windows 11 Kolay Kurulum ve Baslatici
echo ================================================================================
echo.

:: 1. Proje dosyalari kontrolu
if exist "poryosint.py" if exist "requirements.txt" goto CHECK_PYTHON

echo [!] Bulunulan klasorde poryosint.py veya requirements.txt bulunamadi.
where git >nul 2>&1
if %errorlevel% neq 0 (
    echo [-] Git bulunamadi. Lutfen bu betigi poryosint klasorunun icinde calistirin.
    pause
    exit /b 1
)
echo [*] poryosint deposu indiriliyor (%REPO_URL%)...
git clone "%REPO_URL%" poryosint
if not exist "poryosint\poryosint.py" (
    echo [-] Depo indirilemedi. Internet baglantinizi kontrol edin.
    pause
    exit /b 1
)
cd /d "%~dp0poryosint"
set "VENV_PY=%CD%\venv\Scripts\python.exe"
set "VENV_PIP=%CD%\venv\Scripts\pip.exe"
echo [+] Proje dosyalari indirildi: %CD%

:: 2. Python 3.10+ kontrolu (Windows Store sahte alias'ini ayikla)
:CHECK_PYTHON
python -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 10) else 1)" >nul 2>&1
if %errorlevel% equ 0 (
    set "PY_CMD=python"
    goto PYTHON_FOUND
)

py -3 -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 10) else 1)" >nul 2>&1
if %errorlevel% equ 0 (
    set "PY_CMD=py -3"
    goto PYTHON_FOUND
)

echo [-] Sisteminizde Python 3.10 veya uzeri bir surum tespit edilemedi!
echo.
echo   [1] Python 3.12'yi Otomatik Indir ve Kur (winget / python.org)
echo   [2] Python Indirme Sayfasini Tarayicida Ac (https://www.python.org/downloads/)
echo   [0] Cikis
echo.
set /p "PY_CHOICE=  Seciminiz [1/2/0]: "
if "%PY_CHOICE%"=="1" goto AUTO_INSTALL_PYTHON
if "%PY_CHOICE%"=="2" (
    start "" "https://www.python.org/downloads/"
    echo.
    echo [!] ONEMLI: Kurulum ekraninda "Add Python to PATH" kutucugunu mutlaka isaretleyin!
    echo     Kurulum bittikten sonra bu betigi tekrar calistirin.
    pause
    exit /b 0
)
exit /b 1

:AUTO_INSTALL_PYTHON
echo.
echo [*] Python 3.12 otomatik kurulumu baslatiliyor...
where winget >nul 2>&1
if %errorlevel% equ 0 (
    winget install -e --id Python.Python.3.12 --accept-package-agreements --accept-source-agreements
) else (
    echo [*] Resmi Python 3.12.8 kurulum paketi indiriliyor...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-WebRequest -Uri 'https://www.python.org/ftp/python/3.12.8/python-3.12.8-amd64.exe' -OutFile '%TEMP%\python_installer.exe'"
    if exist "%TEMP%\python_installer.exe" (
        echo [*] Python kuruluyor (PATH'e ekleniyor)...
        "%TEMP%\python_installer.exe" /quiet InstallAllUsers=0 PrependPath=1 Include_test=0
        del /f /q "%TEMP%\python_installer.exe" >nul 2>&1
    )
)
echo.
echo [+] Python kurulum islemi tamamlandi.
echo [!] PATH degisikliklerinin aktif olmasi icin lutfen bu pencereyi kapatip
echo     install.bat dosyasini yeniden calistirin.
pause
exit /b 0

:PYTHON_FOUND
for /f "delims=" %%v in ('%PY_CMD% -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}.{sys.version_info.micro}')"') do set "PY_VER=%%v"
echo [+] Python surumu dogrulandi: Python %PY_VER% (%PY_CMD%)

:: 3. Sanal Ortam (venv) ve Kutuphane Kurulumu
:SETUP_ENV
if exist "%VENV_PY%" goto CHECK_DEPS

echo [*] Sanal ortam (venv) olusturuluyor...
%PY_CMD% -m venv venv
if not exist "%VENV_PY%" (
    echo [!] Sanal ortam olusturulamadi, dogrudan sistem Python'u kullanilacak.
    set "VENV_PY=%PY_CMD%"
    goto INSTALL_DEPS_DIRECT
)
echo [+] Sanal ortam olusturuldu: %CD%\venv

:CHECK_DEPS
"%VENV_PY%" -c "import rich, httpx, dns, whois, PIL, numpy, bs4, lxml, pypdf, exifread, phonenumbers, networkx, yaml, fastapi, uvicorn, pydantic" >nul 2>&1
if %errorlevel% equ 0 (
    echo [+] Tum Python kutuphaneleri kurulu ve hazir.
    goto FINALIZE_SETUP
)

:INSTALL_DEPS
echo [*] pip guncelleniyor ve requirements.txt kutuphaneleri yukleniyor...
"%VENV_PY%" -m pip install --upgrade pip
"%VENV_PY%" -m pip install -r requirements.txt
if %errorlevel% neq 0 (
    echo [!] Kutuphane kurulumunda hata olustu. Internet baglantinizi kontrol edin.
    pause
    exit /b 1
)
echo [+] Tum Python kutuphaneleri basariyla kuruldu.
goto FINALIZE_SETUP

:INSTALL_DEPS_DIRECT
echo [*] Python kutuphaneleri dogrudan yukleniyor...
%PY_CMD% -m pip install --upgrade pip
%PY_CMD% -m pip install -r requirements.txt
echo [+] Kutuphaneler yuklendi.

:: 4. Yapilandirma ve Hizli Baslatici (pory.bat)
:FINALIZE_SETUP
if not exist "config.yaml" if exist "config.example.yaml" (
    copy /y "config.example.yaml" "config.yaml" >nul
    echo [+] Varsayilan yapilandirma dosyasi olusturuldu: config.yaml
)

if not exist "reports" mkdir "reports"

if not exist "pory.bat" (
    (
        echo @echo off
        echo chcp 65001 ^>nul 2^>^&1
        echo cd /d "%%~dp0"
        echo if exist "%%~dp0venv\Scripts\python.exe" ^(
        echo     "%%~dp0venv\Scripts\python.exe" "%%~dp0poryosint.py" %%*
        echo ^) else ^(
        echo     python "%%~dp0poryosint.py" %%*
        echo ^)
    ) > "pory.bat"
    echo [+] Hizli baslatici olusturuldu: pory.bat
)

:: Komut satiri parametresi verildiyse dogrudan calistir
if /i "%~1"=="--install-only" (
    echo.
    echo [+] Kurulum tamamlandi! Baslatmak icin: pory.bat
    exit /b 0
)
if /i "%~1"=="--no-run" exit /b 0
if not "%~1"=="" (
    "%VENV_PY%" poryosint.py %*
    exit /b %errorlevel%
)

:: 5. Interaktif Baslatma Menusu
:MENU
echo.
echo --------------------------------------------------------------------------------
echo   KURULUM TAMAMLANDI — BASLATMA MENUSU
echo --------------------------------------------------------------------------------
echo   [1] Interaktif Terminal Arayuzunu Baslat (TUI Konsolu)
echo   [2] Web Panelini Baslat (WebUI — http://127.0.0.1:8090)
echo   [3] Dork ^& Tor (.onion) Web Panelini Baslat (http://127.0.0.1:8091)
echo   [4] Cihaz Kimligi (HWID) ve Lisans Durumunu Goster
echo   [5] Opsiyonel Holehe E-Posta Aracini Kur (pip install holehe)
echo   [6] Kutuphaneleri Guncelle / Yeniden Kur
echo   [0] Cikis
echo --------------------------------------------------------------------------------
echo   Ipucu: Daha sonra dogrudan 'pory.bat' veya 'install.bat' ile baslatabilirsiniz.
echo.
set "CHOICE=1"
set /p "CHOICE=  Seciminiz [1-6 / 0]: "

if "%CHOICE%"=="1" goto RUN_TUI
if "%CHOICE%"=="2" goto RUN_WEBUI
if "%CHOICE%"=="3" goto RUN_DORKWEB
if "%CHOICE%"=="4" goto RUN_LICENSE
if "%CHOICE%"=="5" goto INSTALL_HOLEHE
if "%CHOICE%"=="6" goto REINSTALL_DEPS
if "%CHOICE%"=="0" goto EXIT_SCRIPT
if /i "%CHOICE%"=="q" goto EXIT_SCRIPT

echo [!] Gecersiz secim: %CHOICE%
goto MENU

:RUN_TUI
echo.
echo [*] poryosint Terminal Arayuzu (TUI) baslatiliyor...
"%VENV_PY%" poryosint.py
echo.
pause
goto MENU

:RUN_WEBUI
echo.
echo [*] poryosint Web Paneli baslatiliyor (http://127.0.0.1:8090)...
start "" "http://127.0.0.1:8090"
"%VENV_PY%" poryosint.py webui
echo.
pause
goto MENU

:RUN_DORKWEB
echo.
echo [*] poryosint Dork ^& Tor Web Paneli baslatiliyor (http://127.0.0.1:8091)...
start "" "http://127.0.0.1:8091"
"%VENV_PY%" poryosint.py dorkweb
echo.
pause
goto MENU

:RUN_LICENSE
echo.
"%VENV_PY%" poryosint.py --license-info
echo.
pause
goto MENU

:INSTALL_HOLEHE
echo.
echo [*] Holehe kuruluyor...
"%VENV_PY%" -m pip install holehe
echo [+] Holehe kurulumu tamamlandi.
goto MENU

:REINSTALL_DEPS
echo.
echo [*] Kutuphaneler yeniden yukleniyor...
"%VENV_PY%" -m pip install --upgrade pip
"%VENV_PY%" -m pip install --upgrade --force-reinstall -r requirements.txt
echo [+] Kutuphaneler guncellendi.
goto MENU

:EXIT_SCRIPT
echo.
echo [+] Iyi calismalar! Istediginiz zaman install.bat veya pory.bat ile baslatabilirsiniz.
exit /b 0
