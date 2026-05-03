$url = "https://storage.googleapis.com/mediapipe-models/gesture_recognizer/gesture_recognizer/float16/1/gesture_recognizer.task"

$scriptDir = Get-Item -Path $PSScriptRoot -Parent
$rootDir = $scriptDir.FullName

$outputDir = Join-Path $rootDir "assets/models"

New-Item -ItemType Directory -Force $outputDir

Invoke-WebRequest -Uri $url -OutFile (Join-Path $outputDir "gesture_recognizer.task")
