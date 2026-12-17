@echo off
setlocal
rem Builds the signed arm64 APK. Run build_android_lib.sh in WSL first:
rem   wsl -d Ubuntu -- bash /mnt/c/Projetos/conect/build_android_lib.sh
set "ROOT=C:\Projetos\conect"
set "JDK17=C:\Program Files\Eclipse Adoptium\jdk-17.0.9.9-hotspot"

if not exist "%ROOT%\flutter\android\app\src\main\jniLibs\arm64-v8a\librustdesk.so" (
    echo ERRO: librustdesk.so nao existe. Rode build_android_lib.sh no WSL primeiro.
    exit /b 1
)
rem librustdesk.so must be built from the same version as Cargo.toml
set "CARGO_VER="
for /f tokens^=2^ delims^=^" %%v in ('findstr /b /c:"version = " "%ROOT%\Cargo.toml"') do if not defined CARGO_VER set "CARGO_VER=%%v"
set "LIB_VER=desconhecida"
if exist "%ROOT%\flutter\android\app\android_lib_version.txt" set /p LIB_VER=<"%ROOT%\flutter\android\app\android_lib_version.txt"
if not "%LIB_VER%"=="%CARGO_VER%" (
    echo ERRO: Cargo.toml esta em %CARGO_VER%, mas o librustdesk.so do Android e %LIB_VER%.
    echo Rode antes: wsl -d Ubuntu -- bash /mnt/c/Projetos/conect/build_android_lib.sh
    exit /b 1
)
echo Versao do Android: %CARGO_VER%

if not exist "%ROOT%\flutter\android\key.properties" (
    echo ERRO: flutter\android\key.properties nao existe ^(chave de assinatura^).
    exit /b 1
)
if not exist "%JDK17%\bin\java.exe" (
    echo ERRO: JDK 17 nao encontrado em %JDK17%
    exit /b 1
)

rem Gradle 7.6 needs Java 17; Flutter would pick Android Studio's Java 21.
rem GRADLE_OPTS can't hold paths with spaces, so use the 8.3 short path.
for %%I in ("%JDK17%") do set "JDK17_SHORT=%%~sI"
set "GRADLE_OPTS=-Dorg.gradle.java.home=%JDK17_SHORT%"

cd /d "%ROOT%\flutter"
call flutter build apk --release --target-platform android-arm64 --split-per-abi
if errorlevel 1 (
    echo ERRO: flutter build apk falhou.
    exit /b 1
)

copy /Y "%ROOT%\flutter\build\app\outputs\flutter-apk\app-arm64-v8a-release.apk" "%ROOT%\SuporteEros-%CARGO_VER%-arm64.apk" >nul || exit /b 1
echo.
echo Done! APK: %ROOT%\SuporteEros-%CARGO_VER%-arm64.apk
