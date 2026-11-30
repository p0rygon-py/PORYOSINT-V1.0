@echo off
setlocal EnableDelayedExpansion

:: 0. Windows 7 / 8 / 8.1 tespiti (chcp 65001 oncesinde + System32\tar.exe kontrolu ile %100 kesin tespit)
set "IS_LEGACY_WIN=0"
for /f "delims=" %%v in ('ver') do set "WIN_VER_RAW=%%v"
if not "%WIN_VER_RAW:6.1.=%"=="%WIN_VER_RAW%" set "IS_LEGACY_WIN=1"
if not "%WIN_VER_RAW:6.2.=%"=="%WIN_VER_RAW%" set "IS_LEGACY_WIN=1"
if not "%WIN_VER_RAW:6.3.=%"=="%WIN_VER_RAW%" set "IS_LEGACY_WIN=1"
if not exist "%SystemRoot%\System32\tar.exe" set "IS_LEGACY_WIN=1"

:: Windows 7/8 uzerinde TLS 1.1 ve TLS 1.2 protokollerini kullanici duzeyinde aktif et (Admin gerekmez)
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v SecureProtocols /t REG_DWORD /d 2688 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings\WinHttp" /v DefaultSecureProtocols /t REG_DWORD /d 2560 /f >nul 2>&1

chcp 65001 >nul 2>&1
title poryosint v1.0 // Otomatik Kurulum ve Baslatici - dev: p0rygon ^& esrarcash

cd /d "%~dp0"

set "REPO_URL=https://github.com/p0rygon-py/PORYOSINT-V1.0.git"
set "PY_CMD="
set "PORTABLE_PY=%~dp0py_portable\tools\python.exe"
set "VENV_PY=%~dp0venv\Scripts\python.exe"

:BANNER
cls
echo ================================================================================
echo   poryosint v1.0 // OSINT, Multi-Hop Recon ^& DFIR Framework
echo   dev: p0rygon ^& esrarcash  ^|  we are p0rygon
echo   Platform: Windows Otomatik Kurulum ve Baslatici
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
set "PORTABLE_PY=%CD%\py_portable\tools\python.exe"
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

:: 2. Python Tespiti — Kurulu degilse MSI/Windows Update hatasina takilmayan resmi Portable Python paketini otomatik indir ve kur
:CHECK_PYTHON
call :DETECT_PYTHON
if not "%PY_CMD%"=="" goto PYTHON_FOUND

echo [*] Sistemde Python bulunamadi. Otomatik Python kurulumu baslatiliyor...
goto AUTO_INSTALL_PORTABLE_PYTHON

:AUTO_INSTALL_PORTABLE_PYTHON
set "NUGET_PKG=python"
if /i "%PROCESSOR_ARCHITECTURE%"=="x86" if not defined PROCESSOR_ARCHITEW6432 set "NUGET_PKG=pythonx86"

set "PY_VER_DL=3.12.8"
if "%IS_LEGACY_WIN%"=="1" set "PY_VER_DL=3.8.10"

set "NUPKG_NAME=%NUGET_PKG%.%PY_VER_DL%.nupkg"
set "PY_ZIP_URL=https://globalcdn.nuget.org/packages/%NUPKG_NAME%"
set "PY_ZIP_PATH=%TEMP%\pory_python_%PY_VER_DL%.zip"
set "PORTABLE_DIR=%~dp0py_portable"

echo [*] Resmi Python %PY_VER_DL% paketi indiriliyor...
echo     Kaynak: %PY_ZIP_URL%

:: Eger daha onceden TEMP veya Downloads icinde indirilmis varsa dogrudan kullan
call :VERIFY_DOWNLOAD "%PY_ZIP_PATH%"
if "%DL_OK%"=="1" goto EXTRACT_PORTABLE_PYTHON

call :VERIFY_DOWNLOAD "%USERPROFILE%\Downloads\%NUPKG_NAME%"
if "%DL_OK%"=="1" copy /y "%USERPROFILE%\Downloads\%NUPKG_NAME%" "%PY_ZIP_PATH%" >nul & goto EXTRACT_PORTABLE_PYTHON

:: Yontem 1: curl.exe (Windows 10 / 11)
where curl.exe >nul 2>&1
if errorlevel 1 goto TRY_POWERSHELL_DL
echo [*] Indiriliyor - curl...
curl.exe -L -f -k -o "%PY_ZIP_PATH%" "%PY_ZIP_URL%"
call :VERIFY_DOWNLOAD "%PY_ZIP_PATH%"
if "%DL_OK%"=="1" goto EXTRACT_PORTABLE_PYTHON

:: Yontem 2: PowerShell (.NET 4 CLR + TLS 1.2 — Windows 7 PowerShell 2.0 uyumlu)
:TRY_POWERSHELL_DL
echo [*] Indiriliyor - PowerShell TLS 1.2...
set "COMPLUS_Version=v4.0.30319"
powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol = [Enum]::ToObject([Net.SecurityProtocolType], 3072); (New-Object System.Net.WebClient).DownloadFile('%PY_ZIP_URL%', '%PY_ZIP_PATH%')" >nul 2>&1
call :VERIFY_DOWNLOAD "%PY_ZIP_PATH%"
if "%DL_OK%"=="1" goto EXTRACT_PORTABLE_PYTHON

:: Yontem 3: certutil.exe (HKCU TLS 1.2 kaydi ile Windows 7 uyumlu)
:TRY_CERTUTIL_DL
echo [*] Indiriliyor - certutil...
certutil.exe -urlcache -split -f "%PY_ZIP_URL%" "%PY_ZIP_PATH%" >nul 2>&1
call :VERIFY_DOWNLOAD "%PY_ZIP_PATH%"
if "%DL_OK%"=="1" goto EXTRACT_PORTABLE_PYTHON

:: Yontem 4: Tarayici (Chrome/Chromium) uzerinden otomatik indirme ve Downloads klasorunu izleme
:TRY_BROWSER_DL
echo.
echo [!] Windows arka plan servisi eski SSL/TLS sertifikasi nedeniyle baglanamadi.
echo [*] Python paketi varsayilan tarayiciniz (Chrome/Chromium) uzerinden otomatik indiriliyor...
start "" "%PY_ZIP_URL%"
echo [*] Indirilenler (%USERPROFILE%\Downloads\%NUPKG_NAME%) bekleniyor...
echo     (Tarayicida indirme tamamlandigi anda kurulum otomatik devam edecektir)

set /a "WAIT_COUNT=0"
:WAIT_BROWSER_LOOP
ping 127.0.0.1 -n 3 >nul 2>&1
set /a "WAIT_COUNT+=1"
if exist "%USERPROFILE%\Downloads\%NUPKG_NAME%.crdownload" goto WAIT_BROWSER_LOOP
if exist "%USERPROFILE%\Downloads\%NUPKG_NAME%.part" goto WAIT_BROWSER_LOOP
if exist "%USERPROFILE%\Downloads\%NUPKG_NAME%" goto CHECK_BROWSER_FILE
if exist "%USERPROFILE%\Desktop\%NUPKG_NAME%" goto CHECK_DESKTOP_FILE
if %WAIT_COUNT% LSS 150 goto WAIT_BROWSER_LOOP

echo [-] Indirme zaman asimina ugradi. Lutfen internet baglantinizi kontrol edin.
pause
exit /b 1

:CHECK_BROWSER_FILE
call :VERIFY_DOWNLOAD "%USERPROFILE%\Downloads\%NUPKG_NAME%"
if "%DL_OK%"=="0" goto WAIT_BROWSER_LOOP
copy /y "%USERPROFILE%\Downloads\%NUPKG_NAME%" "%PY_ZIP_PATH%" >nul 2>&1
echo [+] Indirme tamamlandi!
goto EXTRACT_PORTABLE_PYTHON

:CHECK_DESKTOP_FILE
call :VERIFY_DOWNLOAD "%USERPROFILE%\Desktop\%NUPKG_NAME%"
if "%DL_OK%"=="0" goto WAIT_BROWSER_LOOP
copy /y "%USERPROFILE%\Desktop\%NUPKG_NAME%" "%PY_ZIP_PATH%" >nul 2>&1
echo [+] Indirme tamamlandi!
goto EXTRACT_PORTABLE_PYTHON

:EXTRACT_PORTABLE_PYTHON
echo [*] Python %PY_VER_DL% proje dizinine cikartiliyor, lutfen bekleyin...
if exist "%PORTABLE_DIR%" rmdir /s /q "%PORTABLE_DIR%" >nul 2>&1
mkdir "%PORTABLE_DIR%" >nul 2>&1

:: Cikartma Yontemi 1: tar.exe (Windows 10 / 11)
if exist "%SystemRoot%\System32\tar.exe" "%SystemRoot%\System32\tar.exe" -xf "%PY_ZIP_PATH%" -C "%PORTABLE_DIR%" >nul 2>&1
if exist "%PORTABLE_PY%" goto PORTABLE_READY

:: Cikartma Yontemi 2: .NET 4.5+ ZipFile (Hizli ve sessiz)
set "COMPLUS_Version=v4.0.30319"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Add-Type -AssemblyName System.IO.Compression.FileSystem; [System.IO.Compression.ZipFile]::ExtractToDirectory('%PY_ZIP_PATH%', '%PORTABLE_DIR%')" >nul 2>&1
if exist "%PORTABLE_PY%" goto PORTABLE_READY

:: Cikartma Yontemi 3: Windows Shell.Application VBScript (Tum Windows 7 / 8 / 10 / 11 surumlerinde %100 calisir)
set "VBS_UNZIP=%TEMP%\pory_unzip.vbs"
echo Set fso = CreateObject("Scripting.FileSystemObject")> "%VBS_UNZIP%"
echo Set sh = CreateObject("Shell.Application")>> "%VBS_UNZIP%"
echo Set src = sh.NameSpace(fso.GetAbsolutePathName(WScript.Arguments(0)))>> "%VBS_UNZIP%"
echo Set dst = sh.NameSpace(fso.GetAbsolutePathName(WScript.Arguments(1)))>> "%VBS_UNZIP%"
echo dst.CopyHere src.Items, 20>> "%VBS_UNZIP%"
cscript //NoLogo "%VBS_UNZIP%" "%PY_ZIP_PATH%" "%PORTABLE_DIR%" >nul 2>&1
del /f /q "%VBS_UNZIP%" >nul 2>&1
if exist "%PORTABLE_PY%" goto PORTABLE_READY

echo [-] Python paketi cikartilamadi!
pause
exit /b 1

:PORTABLE_READY
del /f /q "%PY_ZIP_PATH%" >nul 2>&1
call :DETECT_PYTHON
if not "%PY_CMD%"=="" goto PYTHON_FOUND

echo [-] Python calistirilamadi.
pause
exit /b 1

:PYTHON_FOUND
for /f "delims=" %%v in ('%PY_CMD% -c "import sys; print(str(sys.version_info[0])+'.'+str(sys.version_info[1])+'.'+str(sys.version_info[2]))"') do set "PY_VER=%%v"
echo [+] Python hazir: Python %PY_VER%

:: 3. Sanal Ortam / Portable Ortam ve Gerekli Tum Kutuphanelerin Kurulumu
:SETUP_ENV
if exist "%PORTABLE_PY%" goto USE_PORTABLE_ENV
if exist "%VENV_PY%" goto CHECK_DEPS

echo [*] Sanal ortam (venv) olusturuluyor...
%PY_CMD% -m venv venv
if exist "%VENV_PY%" goto VENV_CREATED

echo [!] Sanal ortam olusturulamadi, dogrudan mevcut Python kullanilacak.
set "VENV_PY=%PY_CMD%"
goto CHECK_DEPS

:USE_PORTABLE_ENV
set "VENV_PY=%PORTABLE_PY%"
goto CHECK_DEPS

:VENV_CREATED
echo [+] Sanal ortam olusturuldu: %CD%\venv

:CHECK_DEPS
"%VENV_PY%" -c "import rich, httpx, dns, whois, PIL, numpy, bs4, lxml, pypdf, exifread, phonenumbers, networkx, yaml, fastapi, uvicorn, pydantic" >nul 2>&1
if not errorlevel 1 goto DEPS_ALREADY_OK

:INSTALL_DEPS
echo [*] pip, setuptools ve wheel hazirlaniyor...
"%VENV_PY%" -m pip --version >nul 2>&1
if errorlevel 1 "%VENV_PY%" -m ensurepip >nul 2>&1
"%VENV_PY%" -m pip install --upgrade "pip<25.0" "setuptools<75.0" wheel --no-warn-script-location
echo [*] poryosint kutuphaneleri (requirements.txt) kuruluyor...
"%VENV_PY%" -m pip install -r requirements.txt --no-warn-script-location
if errorlevel 1 goto DEPS_FAIL
echo [*] Yardimci OSINT araci (holehe) kuruluyor...
"%VENV_PY%" -m pip install holehe --no-warn-script-location >nul 2>&1
echo [+] Tum gerekli kutuphaneler ve araclar basariyla kuruldu!
goto FINALIZE_SETUP

:DEPS_ALREADY_OK
echo [+] Tum gerekli kutuphaneler ve araclar hazir.
goto FINALIZE_SETUP

:DEPS_FAIL
echo [-] Kutuphane kurulumunda hata olustu. Internet baglantinizi kontrol edin.
pause
exit /b 1

:: 4. Yapilandirma, Hizli Baslatici ve Araci Dogrudan Acma
:FINALIZE_SETUP
if not exist "config.yaml" if exist "config.example.yaml" copy /y "config.example.yaml" "config.yaml" >nul
if not exist "reports" mkdir "reports"

echo @echo off> "pory.bat"
echo chcp 65001 ^>nul 2^>^&1>> "pory.bat"
echo cd /d "%%~dp0">> "pory.bat"
echo if exist "%%~dp0py_portable\tools\python.exe" "%%~dp0py_portable\tools\python.exe" "%%~dp0poryosint.py" %%* ^& exit /b>> "pory.bat"
echo if exist "%%~dp0venv\Scripts\python.exe" "%%~dp0venv\Scripts\python.exe" "%%~dp0poryosint.py" %%* ^& exit /b>> "pory.bat"
echo python "%%~dp0poryosint.py" %%*>> "pory.bat"

:CHECK_CLI_ARGS
if /i "%~1"=="--install-only" goto EXIT_INSTALL_ONLY
if /i "%~1"=="--no-run" exit /b 0
if /i "%~1"=="--menu" goto MENU
if not "%~1"=="" goto RUN_CUSTOM_ARGS

:: 5. Kurulum biter bitmez araci dogrudan baslat!
echo.
echo [+] Kurulum tamamlandi! poryosint baslatiliyor...
echo.
"%VENV_PY%" poryosint.py

:: Kullanici aractan ciktiginda istege bagli diger modlar icin menuyu goster
:MENU
echo.
echo --------------------------------------------------------------------------------
echo   poryosint v1.0 - HIZLI BASLATMA MENUSU
echo --------------------------------------------------------------------------------
echo   [1] Interaktif Terminal Arayuzunu Yeniden Baslat - TUI Konsolu
echo   [2] Web Panelini Baslat - WebUI http://127.0.0.1:8090
echo   [3] Dork ^& Tor Web Panelini Baslat - http://127.0.0.1:8091
echo   [4] Cihaz Kimligi - HWID ve Lisans Durumunu Goster
echo   [5] Kutuphaneleri Guncelle / Yeniden Kur
echo   [0] Cikis
echo --------------------------------------------------------------------------------
echo.
set "CHOICE=0"
set /p "CHOICE=  Seciminiz [1-5 / 0]: "

if "%CHOICE%"=="1" goto RUN_TUI
if "%CHOICE%"=="2" goto RUN_WEBUI
if "%CHOICE%"=="3" goto RUN_DORKWEB
if "%CHOICE%"=="4" goto RUN_LICENSE
if "%CHOICE%"=="5" goto REINSTALL_DEPS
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
goto MENU

:RUN_WEBUI
echo.
echo [*] poryosint Web Paneli baslatiliyor - http://127.0.0.1:8090 ...
start "" "http://127.0.0.1:8090"
"%VENV_PY%" poryosint.py webui
goto MENU

:RUN_DORKWEB
echo.
echo [*] poryosint Dork ^& Tor Web Paneli baslatiliyor - http://127.0.0.1:8091 ...
start "" "http://127.0.0.1:8091"
"%VENV_PY%" poryosint.py dorkweb
goto MENU

:RUN_LICENSE
echo.
"%VENV_PY%" poryosint.py --license-info
echo.
pause
goto MENU

:REINSTALL_DEPS
echo.
echo [*] Kutuphaneler yeniden yukleniyor...
"%VENV_PY%" -m pip install --upgrade "pip<25.0" "setuptools<75.0" wheel --no-warn-script-location
"%VENV_PY%" -m pip install --upgrade --force-reinstall -r requirements.txt --no-warn-script-location
"%VENV_PY%" -m pip install --upgrade holehe --no-warn-script-location >nul 2>&1
echo [+] Kutuphaneler guncellendi.
goto MENU

:EXIT_SCRIPT
echo.
echo [+] Iyi calismalar! Istediginiz zaman install.bat veya pory.bat ile baslatabilirsiniz.
exit /b 0

:: Alt Yordam: Indirilen paketin en az 10 MB oldugunu dogrula (0-bayt dosyalari sil)
:VERIFY_DOWNLOAD
set "DL_OK=0"
if "%~1"=="" exit /b 1
if not exist "%~1" exit /b 1
set "DL_SIZE=0"
for %%A in ("%~1") do set "DL_SIZE=%%~zA"
if "%DL_SIZE%"=="" goto DELETE_BAD_DL
if "%DL_SIZE%"=="0" goto DELETE_BAD_DL
if "%DL_SIZE:~7,1%"=="" goto DELETE_BAD_DL
set "DL_OK=1"
exit /b 0

:DELETE_BAD_DL
del /f /q "%~1" >nul 2>&1
exit /b 1

:: Alt Yordam: Python Yolu Tespiti (Once proje ici py_portable, sonra PATH ve standart dizinler)
:DETECT_PYTHON
set "PY_CMD="
call :TRY_PY_BIN "%~dp0py_portable\tools\python.exe"
if not "%PY_CMD%"=="" exit /b 0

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
call :TRY_PY_BIN "%ProgramFiles(x86)%\Python38-32\python.exe"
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
