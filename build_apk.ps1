# Detener el script ante errores de PowerShell
$ErrorActionPreference = "Stop"

# Asegurar que el script corra desde la raíz del proyecto (donde está ubicado este archivo)
Set-Location $PSScriptRoot

# 1. Configuración de rutas
$OutputDir = "apk_ovinapp"
$EnvFile = ".env.json"
$ApkOrigen = "build\app\outputs\flutter-apk\app-release.apk"

# 2. Verificar que exista .env.json
if (-not (Test-Path $EnvFile)) {
    Write-Error "No se encontró '$EnvFile' en la raíz del proyecto."
    exit 1
}

# 3. Leer la versión desde pubspec.yaml (ej: 1.0.0+1 -> 1.0.0_b1)
$VersionMatch = Select-String -Path "pubspec.yaml" -Pattern "^version:\s*(.+)$" | Select-Object -First 1
if ($VersionMatch) {
    $Version = $VersionMatch.Matches[0].Groups[1].Value.Trim() -replace "\+", "_b"
}
else {
    $Version = "sin_version"
}

$Fecha = Get-Date -Format "yyyyMMdd"
$ApkNombre = "ovinapp_v${Version}_${Fecha}.apk"

# 4. Asegurar dependencias actualizadas
Write-Host "Ejecutando flutter pub get..." -ForegroundColor Cyan
flutter pub get
if ($LASTEXITCODE -ne 0) {
    Write-Error "Falló 'flutter pub get'."
    exit $LASTEXITCODE
}

# 5. Compilar el APK en modo release con las variables de entorno
Write-Host "Compilando APK release..." -ForegroundColor Cyan
flutter build apk --release --dart-define-from-file=$EnvFile
if ($LASTEXITCODE -ne 0) {
    Write-Error "Falló la compilación del APK."
    exit $LASTEXITCODE
}

# 6. Verificar que el APK se haya generado
if (-not (Test-Path $ApkOrigen)) {
    Write-Error "No se encontró el APK generado en '$ApkOrigen'."
    exit 1
}

# 7. Crear la carpeta destino si no existe
if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir | Out-Null
}

# 8. Copiar el APK con su nombre final
$ApkDestino = Join-Path $OutputDir $ApkNombre
Copy-Item -Path $ApkOrigen -Destination $ApkDestino -Force

Write-Host "¡Listo! APK guardado en: $ApkDestino" -ForegroundColor Green