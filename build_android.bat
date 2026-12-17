@echo off
setlocal
rem Full Android build: Rust library in WSL, then the signed APK on Windows.
set "ROOT=C:\Projetos\conect"

echo ============================================================
echo  1/2 - Compilando a biblioteca Rust no WSL (Ubuntu)...
echo ============================================================
wsl -d Ubuntu -- bash /mnt/c/Projetos/conect/build_android_lib.sh
if errorlevel 1 (
    echo.
    echo ERRO: a compilacao da biblioteca Android no WSL falhou.
    exit /b 1
)

echo.
echo ============================================================
echo  2/2 - Gerando o APK assinado...
echo ============================================================
call "%ROOT%\build_android_apk.bat"
if errorlevel 1 (
    echo.
    echo ERRO: a geracao do APK falhou.
    exit /b 1
)
