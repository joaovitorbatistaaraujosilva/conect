@echo off
setlocal
echo Initializing MSVC Environment...
rem Find the newest Visual Studio (or Build Tools) that has the C++ x64 toolset
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
set "VSPATH="
for /f "usebackq delims=" %%i in (`"%VSWHERE%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VSPATH=%%i"
if not defined VSPATH (
    echo ERRO: nenhum Visual Studio com ferramentas C++ x64 encontrado.
    exit /b 1
)
echo Usando: %VSPATH%
call "%VSPATH%\VC\Auxiliary\Build\vcvars64.bat" || exit /b 1

echo Setting Environment Variables...
set VCPKG_ROOT=C:\vcpkg
set LIBCLANG_PATH=C:\Program Files\LLVM\bin
set PATH=C:\Program Files\LLVM\bin;%PATH%

echo Running cargo build...
cd /d C:\Projetos\conect
cargo build --features flutter --release
if errorlevel 1 (
    echo ERRO: cargo build falhou.
    exit /b 1
)
if not exist "C:\Projetos\conect\target\release\librustdesk.dll" (
    echo ERRO: librustdesk.dll nao foi gerado.
    exit /b 1
)
echo OK: C:\Projetos\conect\target\release\librustdesk.dll
