@echo off
setlocal EnableExtensions DisableDelayedExpansion
pushd "%~dp0" || exit /b 1
if /i "%~1"=="help" goto help
if "%~1"=="/?" goto help
if not "%~1"=="" if /i not "%~1"=="test" if /i not "%~1"=="profile" goto badarg

set "STEP=checking the source tree"
if not exist source\compiler\version.h goto incomplete
if not exist source\amx\amxdbg.c goto incomplete
for /f "tokens=3" %%V in ('findstr /b /c:"#define VERSION_STR " source\compiler\version.h') do set "VER=%%~V"
echo Advanced Pawn Compiler %VER%   ^|   Windows x86   ^|   MSVC
echo Root: %CD%
echo [1/5] Checking tools and output directories
for %%D in (bin build build\pawnc build\pawndisasm) do if not exist %%D mkdir %%D || goto ioerror
set "LOG=%CD%\build\build.log"
>"%LOG%" echo APC %VER%  %DATE% %TIME%
if errorlevel 1 goto ioerror

if /i "%VSCMD_ARG_TGT_ARCH%"=="x86" goto checktools
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%VSWHERE%" goto checktools
set "VSROOT="
for /f "usebackq delims=" %%i in (`"%VSWHERE%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VSROOT=%%i"
if not defined VSROOT goto checktools
echo       %VSROOT%
call "%VSROOT%\VC\Auxiliary\Build\vcvarsall.bat" x86 >nul
if errorlevel 1 goto notools

:checktools
for %%T in (cl.exe link.exe rc.exe) do where %%T >nul 2>nul || goto notools
if defined VSCMD_ARG_TGT_ARCH if /i not "%VSCMD_ARG_TGT_ARCH%"=="x86" goto wrongarch
where cl.exe >>"%LOG%"
set "CFLAGS=/nologo /O2 /Oi /GL /MT /DNDEBUG /DHAVE_STDINT_H /DHAVE_INTTYPES_H /D_CRT_SECURE_NO_WARNINGS /D_CRT_NONSTDC_NO_DEPRECATE /D_CRT_DISABLE_PERFCRIT_LOCKS /I source\compiler"
if /i "%~1"=="profile" set "APC_PROFILE=1"
if "%APC_PROFILE%"=="1" (
  echo       Profiling enabled. Timings will be printed after compilation.
  set "CFLAGS=%CFLAGS% /DPC_TIMING"
)
set "SRC=source\compiler"
set "CORE=%SRC%\hashtable\wrap_hashtable.c %SRC%\libpawnc.c %SRC%\lstring.c %SRC%\memfile.c"
set "CORE=%CORE% %SRC%\sc1.c %SRC%\sc2.c %SRC%\sc3.c %SRC%\sc4.c %SRC%\sc5.c %SRC%\sc6.c %SRC%\sc7.c"
set "CORE=%CORE% %SRC%\sci18n.c %SRC%\sclist.c %SRC%\scmemfil.c %SRC%\scstate.c %SRC%\scvars.c"

set "STEP=version resources"
echo [2/5] Embedding version %VER%
rc /nologo /i source\compiler /fo build\pawnc.res %SRC%\libpawnc.rc >>"%LOG%" 2>&1 || goto failed
rc /nologo /d STAND_ALONE /i source\compiler /fo build\pawncc.res %SRC%\libpawnc.rc >>"%LOG%" 2>&1 || goto failed
set "STEP=pawnc.dll"
echo [3/5] Compiling the compiler library
cl %CFLAGS% /DNO_MAIN /DPAWNC_DLL /LD /Fo:build\pawnc\ %CORE% %SRC%\libpawnc.def build\pawnc.res /link /LTCG /MACHINE:X86 /OUT:build\pawnc.dll /IMPLIB:build\pawnc.lib user32.lib >>"%LOG%" 2>&1 || goto failed
set "STEP=pawncc.exe"
echo [4/5] Linking the command-line compiler
cl %CFLAGS% /Fo:build\pawncc.obj %SRC%\pawncc.c build\pawnc.lib build\pawncc.res /Fe:build\pawncc.exe /link /LTCG /MACHINE:X86 >>"%LOG%" 2>&1 || goto failed
set "STEP=pawndisasm.exe"
echo [5/5] Building the disassembler
cl %CFLAGS% /Fo:build\pawndisasm\ %SRC%\pawndisasm.c source\amx\amxdbg.c /Fe:build\pawndisasm.exe /link /LTCG /MACHINE:X86 >>"%LOG%" 2>&1 || goto failed

if /i not "%~1"=="test" goto publish
set "STEP=regression tests"
where pwsh.exe >nul 2>nul || goto nopwsh
echo Running regression tests with PowerShell 7
pwsh.exe -NoProfile -File "%SRC%\tests\apc-regressions.ps1" -Compiler build\pawncc.exe -OutputDirectory build\tests >>"%LOG%" 2>&1 || goto failed
echo Tests passed.
:publish
for %%F in (pawnc.dll pawncc.exe pawndisasm.exe) do copy /y /b "build\%%F" "bin\%%F" >nul || goto ioerror
echo Built APC %VER% in "%CD%\bin"
echo Copy pawncc.exe, pawnc.dll and pawndisasm.exe together to Pawno.
echo Log: "%LOG%"
goto ok

:help
echo build.bat           Build the Windows x86 binaries in bin
echo build.bat test      Run regression tests before updating bin ^(PowerShell 7^)
echo build.bat profile   Build with per-stage timing enabled
echo Requires Visual Studio C++ x86 tools and a Windows SDK.
goto ok
:badarg
echo Unknown option. Run build.bat help.
goto fail
:incomplete
echo Missing compiler sources. Extract the entire archive before building.
goto fail
:notools
echo MSVC or Windows SDK missing. Install Desktop development with C++,
echo including the MSVC x86/x64 toolset and Windows SDK, then retry.
goto fail
:wrongarch
echo Open a fresh cmd window or an x86 Native Tools Command Prompt.
goto fail
:nopwsh
echo Tests require pwsh.exe from PowerShell 7. Run build.bat to build without tests.
goto fail
:ioerror
echo Cannot write build or bin. Check permissions, free space and open Pawno windows.
goto fail
:failed
echo Failed while building %STEP%. Diagnostics follow.
type "%LOG%"
echo Log: "%LOG%"
:fail
popd
exit /b 1
:ok
popd
exit /b 0
