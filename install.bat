@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul 2>&1
title poryosint v1.0 // Kolay Kurulum ve Baslatici - dev: p0rygon ^& esrarcash

cd /d "%~dp0"

set "REPO_URL=https://github.com/p0rygon-py/PORYOSINT-V1.0.git"
set "PY_CMD="
set "VENV_PY=%~dp0venv\Scripts\python.exe"

:BANNER
cls
echo ================================================================================
echo   poryosint v1.0 // OSINT, Multi-Hop Recon ^& DFIR Framework
echo   dev: p0rygon ^& esrarcash  ^|  we are p0rygon
echo   Platform: Windows Kolay Kurulum ve Baslatici
echo ================================================================================
echo.

:: 1. Proje dosyalari kontrolu
if exist "poryosint.py" if exist "requirements.txt" goto CHECK_PYTHON

echo [!] Bulunulan klasorde poryosint.py veya requirements.txt bulunamadi.
where git >nul 2>&1
if errorlevel 1 goto NO_GIT

echo [*] poryosint deposu indiriliyor: %REPO_URL%
git clone "%REPO_URL%" poryosint
if not exist "poryosint\poryosint.py" goto CLONE_FAIL
cd /d "%~dp0poryosint"
set "VENV_PY=%CD%\venv\Scripts\python.exe"
echo [+] Proje dosyalari indirildi: %CD%
goto CHECK_PYTHON

:NO_GIT
echo [-] Git bulunamadi. Lutfen bu betigi poryosint klasorunun icinde calistirin.
pause
exit /b 1

:CLONE_FAIL
echo [-] Depo indirilemedi. Internet baglantinizi kontrol edin.
pause
exit /b 1

:: 2. Python tespiti (PATH + Standart Windows Kurulum Klasorleri)
:CHECK_PYTHON
call :DETECT_PYTHON
if not "%PY_CMD%"=="" goto PYTHON_FOUND

echo [-] Sisteminizde Python tespit edilemedi!
echo.
echo   [1] Python'u Otomatik Indir ve Kur - Onerilen
echo   [2] Python Indirme Sayfasini Tarayicida Ac
echo   [0] Cikis
echo.
set "PY_CHOICE=1"
set /p "PY_CHOICE=  Seciminiz [1/2/0]: "
if "%PY_CHOICE%"=="1" goto AUTO_INSTALL_PYTHON
if "%PY_CHOICE%"=="2" goto OPEN_PYTHON_WEB
exit /b 1

:OPEN_PYTHON_WEB
start "" "https://www.python.org/downloads/"
echo.
echo [!] ONEMLI: Kurulum ekraninda "Add Python to PATH" kutucugunu mutlaka isaretleyin!
echo     Kurulum bittikten sonra bu betigi tekrar calistirin.
pause
exit /b 0

:AUTO_INSTALL_PYTHON
echo.
echo [*] Sistem mimarisi ve Windows surumu kontrol ediliyor...
set "PY_ARCH=-amd64"
if /i "%PROCESSOR_ARCHITECTURE%"=="x86" if not defined PROCESSOR_ARCHITEW6432 set "PY_ARCH="

set "PY_VER_DL=3.12.8"
set "IS_WIN7=0"
ver | findstr /i "6\.1\." >nul 2>&1
if not errorlevel 1 set "IS_WIN7=1"
if "%IS_WIN7%"=="1" set "PY_VER_DL=3.8.10"

set "PY_URL=https://www.python.org/ftp/python/%PY_VER_DL%/python-%PY_VER_DL%%PY_ARCH%.exe"
set "INSTALLER_PATH=%TEMP%\pory_python_setup.exe"
if exist "%INSTALLER_PATH%" del /f /q "%INSTALLER_PATH%" >nul 2>&1

if "%IS_WIN7%"=="1" goto DOWNLOAD_PYTHON_DIRECT

where winget >nul 2>&1
if errorlevel 1 goto DOWNLOAD_PYTHON_DIRECT

echo [*] winget ile Python 3.12 kuruluyor...
winget install -e --id Python.Python.3.12 --accept-package-agreements --accept-source-agreements
call :DETECT_PYTHON
if not "%PY_CMD%"=="" goto PYTHON_FOUND

:DOWNLOAD_PYTHON_DIRECT
echo [*] Resmi Python %PY_VER_DL% kurulum paketi indiriliyor...
echo     Kaynak: %PY_URL%

where curl.exe >nul 2>&1
if errorlevel 1 goto TRY_POWERSHELL_DL
curl.exe -L -f -o "%INSTALLER_PATH%" "%PY_URL%"
if exist "%INSTALLER_PATH%" goto RUN_PYTHON_INSTALLER

:TRY_POWERSHELL_DL
powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]3072; (New-Object System.Net.WebClient).DownloadFile('%PY_URL%', '%INSTALLER_PATH%')" >nul 2>&1
if exist "%INSTALLER_PATH%" goto RUN_PYTHON_INSTALLER

:TRY_CERTUTIL_DL
certutil.exe -urlcache -split -f "%PY_URL%" "%INSTALLER_PATH%" >nul 2>&1
if exist "%INSTALLER_PATH%" goto RUN_PYTHON_INSTALLER

echo [-] Python kurulum paketi otomatik indirilemedi.
echo [*] Python indirme sayfasi tarayicida aciliyor...
goto OPEN_PYTHON_WEB

:RUN_PYTHON_INSTALLER
echo [*] Python %PY_VER_DL% kuruluyor ve PATH'e ekleniyor, lutfen bekleyin...
"%INSTALLER_PATH%" /passive InstallAllUsers=0 PrependPath=1 Include_test=0 SimpleInstall=1
del /f /q "%INSTALLER_PATH%" >nul 2>&1

call :DETECT_PYTHON
if not "%PY_CMD%"=="" goto PYTHON_FOUND

echo.
echo [+] Python kurulumu tamamlandi.
echo [!] Degisikliklerin etkili olmasi icin lutfen install.bat dosyasini yeniden baslatin.
pause
exit /b 0

:PYTHON_FOUND
for /f "delims=" %%v in ('%PY_CMD% -c "import sys; print(str(sys.version_info[0])+'.'+str(sys.version_info[1])+'.'+str(sys.version_info[2]))"') do set "PY_VER=%%v"
echo [+] Python surumu dogrulandi: Python %PY_VER%

:: 3. Sanal Ortam ve Kutuphane Kurulumu
:SETUP_ENV
if exist "%VENV_PY%" goto CHECK_DEPS

echo [*] Sanal ortam olusturuluyor...
%PY_CMD% -m venv venv
if exist "%VENV_PY%" goto VENV_CREATED

echo [!] Sanal ortam olusturulamadi, dogrudan sistem Python'u kullanilacak.
set "VENV_PY=%PY_CMD%"
goto INSTALL_DEPS_DIRECT

:VENV_CREATED
echo [+] Sanal ortam olusturuldu: %CD%\venv

:CHECK_DEPS
"%VENV_PY%" -c "import rich, httpx, dns, whois, PIL, numpy, bs4, lxml, pypdf, exifread, phonenumbers, networkx, yaml, fastapi, uvicorn, pydantic" >nul 2>&1
if not errorlevel 1 goto DEPS_ALREADY_OK

:INSTALL_DEPS
echo [*] pip guncelleniyor ve requirements.txt kutuphaneleri yukleniyor...
"%VENV_PY%" -m pip install --upgrade pip
"%VENV_PY%" -m pip install -r requirements.txt
if errorlevel 1 goto DEPS_FAIL
echo [+] Tum Python kutuphaneleri basariyla kuruldu.
goto FINALIZE_SETUP

:DEPS_ALREADY_OK
echo [+] Tum Python kutuphaneleri kurulu ve hazir.
goto FINALIZE_SETUP

:INSTALL_DEPS_DIRECT
echo [*] Python kutuphaneleri dogrudan yukleniyor...
%PY_CMD% -m pip install --upgrade pip
%PY_CMD% -m pip install -r requirements.txt
if errorlevel 1 goto DEPS_FAIL
echo [+] Kutuphaneler yuklendi.
goto FINALIZE_SETUP

:DEPS_FAIL
echo [!] Kutuphane kurulumunda hata olustu. Internet baglantinizi kontrol edin.
pause
exit /b 1

:: 4. Yapilandirma ve Hizli Baslatici
:FINALIZE_SETUP
if not exist "config.yaml" if exist "config.example.yaml" copy /y "config.example.yaml" "config.yaml" >nul
if not exist "reports" mkdir "reports"

if exist "pory.bat" goto CHECK_CLI_ARGS
echo @echo off> "pory.bat"
echo chcp 65001 ^>nul 2^>^&1>> "pory.bat"
echo cd /d "%%~dp0">> "pory.bat"
echo if exist "%%~dp0venv\Scripts\python.exe" "%%~dp0venv\Scripts\python.exe" "%%~dp0poryosint.py" %%*>> "pory.bat"
echo if not exist "%%~dp0venv\Scripts\python.exe" python "%%~dp0poryosint.py" %%*>> "pory.bat"
echo [+] Hizli baslatici olusturuldu: pory.bat

:CHECK_CLI_ARGS
if /i "%~1"=="--install-only" goto EXIT_INSTALL_ONLY
if /i "%~1"=="--no-run" exit /b 0
if not "%~1"=="" goto RUN_CUSTOM_ARGS

:: 5. Interaktif Baslatma Menusu
:MENU
echo.
echo --------------------------------------------------------------------------------
echo   KURULUM TAMAMLANDI - BASLATMA MENUSU
echo --------------------------------------------------------------------------------
echo   [1] Interaktif Terminal Arayuzunu Baslat - TUI Konsolu
echo   [2] Web Panelini Baslat - WebUI http://127.0.0.1:8090
echo   [3] Dork ^& Tor Web Panelini Baslat - http://127.0.0.1:8091
echo   [4] Cihaz Kimligi - HWID ve Lisans Durumunu Goster
echo   [5] Opsiyonel Holehe E-Posta Aracini Kur
echo   [6] Kutuphaneleri Guncelle / Yeniden Kur
echo   [0] Cikis
echo --------------------------------------------------------------------------------
echo   Ipucu: Daha sonra dogrudan pory.bat veya install.bat ile baslatabilirsiniz.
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

:RUN_CUSTOM_ARGS
"%VENV_PY%" poryosint.py %*
exit /b %errorlevel%

:EXIT_INSTALL_ONLY
echo.
echo [+] Kurulum tamamlandi! Baslatmak icin: pory.bat
exit /b 0

:RUN_TUI
echo.
echo [*] poryosint Terminal Arayuzu baslatiliyor...
"%VENV_PY%" poryosint.py
echo.
pause
goto MENU

:RUN_WEBUI
echo.
echo [*] poryosint Web Paneli baslatiliyor - http://127.0.0.1:8090 ...
start "" "http://127.0.0.1:8090"
"%VENV_PY%" poryosint.py webui
echo.
pause
goto MENU

:RUN_DORKWEB
echo.
echo [*] poryosint Dork ^& Tor Web Paneli baslatiliyor - http://127.0.0.1:8091 ...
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

:: Alt Yordam: Python Yolu Tespiti
:DETECT_PYTHON
set "PY_CMD="
python -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 8) else 1)" >nul 2>&1
if not errorlevel 1 set "PY_CMD=python"
if not "%PY_CMD%"=="" exit /b 0

py -3 -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 8) else 1)" >nul 2>&1
if not errorlevel 1 set "PY_CMD=py -3"
if not "%PY_CMD%"=="" exit /b 0

call :TRY_PY_BIN "%LOCALAPPDATA%\Programs\Python\Python313\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "%LOCALAPPDATA%\Programs\Python\Python312\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "%LOCALAPPDATA%\Programs\Python\Python311\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "%LOCALAPPDATA%\Programs\Python\Python310\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "%LOCALAPPDATA%\Programs\Python\Python39\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "%LOCALAPPDATA%\Programs\Python\Python38\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "%LOCALAPPDATA%\Programs\Python\Python312-32\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "%LOCALAPPDATA%\Programs\Python\Python38-32\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "%ProgramFiles%\Python313\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "%ProgramFiles%\Python312\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "%ProgramFiles%\Python311\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "%ProgramFiles%\Python310\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "%ProgramFiles%\Python38\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "C:\Python313\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "C:\Python312\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "C:\Python311\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "C:\Python310\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "C:\Python39\python.exe"
if not "%PY_CMD%"=="" exit /b 0
call :TRY_PY_BIN "C:\Python38\python.exe"
if not "%PY_CMD%"=="" exit /b 0
exit /b 1

:TRY_PY_BIN
if not exist "%~1" exit /b 1
"%~1" -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 8) else 1)" >nul 2>&1
if errorlevel 1 exit /b 1
set "PATH=%~dp1;%~dp1Scripts;%PATH%"
set "PY_CMD=python"
exit /b 0
