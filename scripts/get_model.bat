@echo off
setlocal

set "MODEL_URL=https://storage.googleapis.com/mediapipe-models/gesture_recognizer/gesture_recognizer/float16/1/gesture_recognizer.task"
set "SCRIPT_DIR=%~dp0"
set "ROOT_DIR=%SCRIPT_DIR%.."
set "OUTPUT_DIR=%ROOT_DIR%\assets\models"
set "OUTPUT_FILE=%OUTPUT_DIR%\gesture_recognizer.task"

if not exist "%OUTPUT_DIR%" (
  mkdir "%OUTPUT_DIR%"
)

where curl >nul 2>nul
if %errorlevel%==0 (
  curl -fL "%MODEL_URL%" -o "%OUTPUT_FILE%"
  if %errorlevel%==0 goto :success
)

where certutil >nul 2>nul
if %errorlevel%==0 (
  certutil -urlcache -split -f "%MODEL_URL%" "%OUTPUT_FILE%" >nul
  if %errorlevel%==0 goto :success
)

echo Failed to download model. Required: curl or certutil.
exit /b 1

:success
echo Model downloaded to %OUTPUT_FILE%
