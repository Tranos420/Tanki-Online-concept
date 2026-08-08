@echo off
setlocal

if "%~1"=="" (
  echo Usage: import_assets.cmd "C:\path\to\TO-Assets"
  exit /b 1
)

pushd "%~dp0"
call npm.cmd install
if errorlevel 1 exit /b %errorlevel%

node import_to_assets.cjs --source "%~1" --project ".."
set "IMPORT_EXIT=%errorlevel%"
popd
exit /b %IMPORT_EXIT%
