@echo off
setlocal EnableExtensions DisableDelayedExpansion
if /i not "%~x1"==".exe" goto usage
if not exist "%~f1" goto usage
set "exe=%~f1"
set "root=%~dp0"

for %%I in (windeployqt.exe) do set "qtbin=%%~dp$PATH:I"
if not "%~2"=="" set "qtbin=%~f2\"
if not defined qtbin goto usage
if not exist "%qtbin%windeployqt.exe" goto usage

rem Use the kit's MinGW runtime even if another g++ is first on PATH.
if exist "%qtbin%qtenv2.bat" (
    pushd .
    call "%qtbin%qtenv2.bat"
    popd
)
set "PATH=%qtbin%;%PATH%"

rem Start with just the executable; never mix plugins from different Qt kits.
set "base=%root%build\%~n1-windows"
set "out=%base%"
set /a number=1
:next
if not exist "%out%" if not exist "%out%.zip" goto deploy
set /a number+=1
set "out=%base%-%number%"
goto next

:deploy
mkdir "%out%" || exit /b 1
copy /y "%exe%" "%out%\%~nx1" >nul || exit /b 1

rem WelcomeQmlPanel.qml imports qrc:/mobile, which needs a separate scan.
"%qtbin%windeployqt.exe" --compiler-runtime --qmldir "%root%res\qml" --qmldir "%root%mobile" "%out%\%~nx1" || exit /b 1
for %%M in (QtQuick.2 QtQuick\Controls.2 QtQuick\Controls.2\Material QtQuick\Layouts QtQuick\Window.2
            QtQuick\Templates.2 QtQuick\Extras QtGraphicalEffects QtGraphicalEffects\private QtQml Qt\labs\settings) do (
    set "module=%%M"
    if not exist "%out%\%%M\qmldir" goto missing
    if not exist "%out%\%%M\*.dll" goto missing
)

powershell.exe -NoProfile -Command "Compress-Archive -LiteralPath $env:out -DestinationPath ($env:out + '.zip') -ErrorAction Stop" || exit /b 1
echo Package: "%out%.zip"
exit /b 0

:missing
echo Missing QML module or plugin: %module% 1>&2
exit /b 1

:usage
echo Usage: %~nx0 "path\to\release\vesc_tool.exe" ["path\to\Qt\bin"] 1>&2
exit /b 1
