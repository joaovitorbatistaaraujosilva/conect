@echo off
setlocal
set "ROOT=C:\Projetos\conect"
set "RELEASE=%ROOT%\flutter\build\windows\x64\runner\Release"

rem The version shown by the client comes from librustdesk.dll (src\version.rs is
rem generated when the DLL is compiled). If Cargo.toml changed, rebuild the DLL first.
call :read_versions
if not exist "%ROOT%\target\release\librustdesk.dll" goto build_dll
if not "%BUILT_VER%"=="%CARGO_VER%" goto build_dll
goto dll_ok

:build_dll
echo.
echo Cargo.toml esta em %CARGO_VER% e a DLL em %BUILT_VER%: compilando a DLL de novo...
call "%ROOT%\build_flutter_dll.bat" || exit /b 1
call :read_versions
if not "%BUILT_VER%"=="%CARGO_VER%" (
    echo ERRO: depois de compilar, a DLL ficou em %BUILT_VER% e o Cargo.toml em %CARGO_VER%.
    exit /b 1
)

:dll_ok
echo Versao do cliente: %BUILT_VER%

rem The packer step compiles Rust too, so it needs the MSVC environment
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
set "VSPATH="
for /f "usebackq delims=" %%i in (`"%VSWHERE%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VSPATH=%%i"
if not defined VSPATH (
    echo ERRO: nenhum Visual Studio com ferramentas C++ x64 encontrado.
    exit /b 1
)
call "%VSPATH%\VC\Auxiliary\Build\vcvars64.bat" || exit /b 1

echo Building Flutter in Release Mode...
cd /d "%ROOT%\flutter"
call flutter build windows --release
if errorlevel 1 (
    echo.
    echo ERRO: flutter build falhou. Se o erro for de "generator" do CMake,
    echo apague a pasta %ROOT%\flutter\build\windows e rode de novo.
    exit /b 1
)

echo Copying librustdesk.dll to Release folder...
copy /Y "%ROOT%\target\release\librustdesk.dll" "%RELEASE%\librustdesk.dll" || exit /b 1

echo Copying Visual C++ Runtime DLLs to Release folder...
copy /Y "%ROOT%\res\redist\x64\*.dll" "%RELEASE%\" || exit /b 1

echo Installing Python requirements...
cd /d "%ROOT%\libs\portable"
py -3 -m pip install -r requirements.txt || exit /b 1

echo Running Packer...
py -3 generate.py -f ..\..\flutter\build\windows\x64\runner\Release -o . -e ..\..\flutter\build\windows\x64\runner\Release\rustdesk.exe
if errorlevel 1 (
    echo ERRO: empacotamento falhou.
    exit /b 1
)
if not exist "%ROOT%\target\release\rustdesk-portable-packer.exe" (
    echo ERRO: o empacotador nao gerou target\release\rustdesk-portable-packer.exe
    exit /b 1
)

echo Moving finished executable to root as Suporte-Cliente.exe...
move /Y "%ROOT%\target\release\rustdesk-portable-packer.exe" "%ROOT%\Suporte-Cliente.exe" || exit /b 1

echo.
echo Done! Your custom client app is at %ROOT%\Suporte-Cliente.exe
echo.
echo ============================================================
echo  VERSAO DENTRO DO EXE: %BUILT_VER%
echo  Cadastre no painel (Versoes do Cliente) EXATAMENTE: %BUILT_VER%
echo ============================================================
exit /b 0

:read_versions
set "BUILT_VER=(nenhuma)"
if exist "%ROOT%\src\version.rs" (
    for /f tokens^=2^ delims^=^" %%v in ('findstr /c:"pub const VERSION" "%ROOT%\src\version.rs"') do set "BUILT_VER=%%v"
)
set "CARGO_VER="
for /f tokens^=2^ delims^=^" %%v in ('findstr /b /c:"version = " "%ROOT%\Cargo.toml"') do if not defined CARGO_VER set "CARGO_VER=%%v"
exit /b 0
