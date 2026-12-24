@echo off
REM ============================================================
REM  PocketCampus one-time Windows setup
REM  Generates android/ios/web folders without overwriting
REM  the app code in lib\ or pubspec.yaml
REM ============================================================
echo.
echo  PocketCampus setup
echo  ------------------
echo.

where flutter >nul 2>nul
if errorlevel 1 (
  echo  ERROR: Flutter was not found on PATH.
  echo  Install Flutter, then run: flutter doctor
  echo  Guide: https://docs.flutter.dev/get-started/install/windows
  pause
  exit /b 1
)

echo  [1/4] Backing up lib and pubspec.yaml ...
if exist _backup_lib rmdir /s /q _backup_lib
xcopy lib _backup_lib /e /i /q >nul
copy /y pubspec.yaml _backup_pubspec.yaml >nul

echo  [2/4] Generating platform folders (android, ios, web) ...
call flutter create --project-name pocket_campus --org com.ahmad .

echo  [3/4] Restoring PocketCampus code ...
if exist lib rmdir /s /q lib
xcopy _backup_lib lib /e /i /q >nul
copy /y _backup_pubspec.yaml pubspec.yaml >nul
rmdir /s /q _backup_lib
del _backup_pubspec.yaml

echo  [4/4] Downloading packages ...
call flutter pub get

echo.
echo  Done! Now connect Firebase (one time, free):
echo    1. Follow FIREBASE_SETUP.txt - create the Firebase project,
echo       download google-services.json into android\app\
echo    2. Add the Google services Gradle plugin lines (README.md)
echo    3. Run the app on your phone:  flutter run
echo.
pause
