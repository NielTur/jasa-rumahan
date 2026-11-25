# scripts/start-demo.ps1
# Menyalakan Backend Laravel (8000), Customer App (5001), dan Mitra App (5002)
# sekaligus, lalu membuka 1 jendela Chrome dengan 2 tab (Customer + Mitra).
# Jalankan dari root repo:
#   powershell -ExecutionPolicy Bypass -File scripts/start-demo.ps1

$ErrorActionPreference = 'Stop'

$root        = Split-Path -Parent $PSScriptRoot
$backendDir  = Join-Path $root 'backend'
$customerDir = Join-Path $root 'apps\customer_app'
$mitraDir    = Join-Path $root 'apps\mitra_app'

function Resolve-PhpExecutable {
    $cmd = Get-Command php.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $laragonPhp = Get-ChildItem 'C:\laragon\bin\php\php-*\php.exe' -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending |
        Select-Object -First 1
    if ($laragonPhp) { return $laragonPhp.FullName }

    throw 'php.exe tidak ditemukan. Pastikan PHP Laragon terpasang atau ada di PATH.'
}

function Resolve-FlutterExecutable {
    foreach ($name in @('flutter.bat', 'flutter')) {
        $cmd = Get-Command $name -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }

    $candidates = @(
        (Join-Path $env:USERPROFILE 'develop\flutter\bin\flutter.bat'),
        'C:\src\flutter\bin\flutter.bat',
        'C:\flutter\bin\flutter.bat'
    )
    foreach ($path in $candidates) {
        if (Test-Path $path) { return $path }
    }

    throw 'flutter.bat tidak ditemukan. Pastikan Flutter SDK ada di PATH atau di C:\Users\<User>\develop\flutter\bin.'
}

function Test-LocalPort {
    param([int]$Port)

    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $async = $client.BeginConnect('127.0.0.1', $Port, $null, $null)
        $connected = $async.AsyncWaitHandle.WaitOne(400, $false)
        if (-not $connected) { return $false }
        $client.EndConnect($async)
        return $true
    } catch {
        return $false
    } finally {
        $client.Dispose()
    }
}

# Cek kesiapan kompilasi Flutter Web lewat main.dart.js (bukan sekadar port TCP terbuka).
function Test-FlutterWebCompiled {
    param([int]$Port)

    try {
        $response = Invoke-WebRequest `
            -Uri "http://127.0.0.1:$Port/main.dart.js" `
            -Method Head `
            -UseBasicParsing `
            -TimeoutSec 2 `
            -ErrorAction Stop
        return ($response.StatusCode -eq 200)
    } catch {
        return $false
    }
}

function Wait-PortReady {
    param(
        [int]$Port,
        [string]$Label,
        [int]$TimeoutSeconds = 30
    )

    Write-Host "[WAIT] Menunggu $Label siap di port $Port..." -ForegroundColor DarkGray
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)

    while ((Get-Date) -lt $deadline) {
        if (Test-LocalPort -Port $Port) {
            Write-Host "[OK]   $Label aktif di http://127.0.0.1:$Port" -ForegroundColor Green
            return $true
        }
        Start-Sleep -Seconds 2
    }

    Write-Host "[WARN] $Label belum merespons di port $Port setelah $TimeoutSeconds detik." -ForegroundColor Yellow
    return $false
}

function Wait-FlutterWebReady {
    param(
        [int]$Port,
        [string]$Label,
        [int]$TimeoutSeconds = 180
    )

    Write-Host "[WAIT] Menunggu kompilasi $Label (main.dart.js) di port $Port..." -ForegroundColor DarkGray
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)

    while ((Get-Date) -lt $deadline) {
        if (Test-FlutterWebCompiled -Port $Port) {
            Write-Host "[OK]   $Label siap dijalankan di http://127.0.0.1:$Port" -ForegroundColor Green
            return $true
        }
        Start-Sleep -Seconds 2
    }

    Write-Host "[WARN] Kompilasi $Label di port $Port belum selesai setelah $TimeoutSeconds detik." -ForegroundColor Yellow
    return $false
}

$phpExe     = Resolve-PhpExecutable
$flutterExe = Resolve-FlutterExecutable

# 1. Backend Laravel (port 8000)
if (Test-LocalPort -Port 8000) {
    Write-Host '[INFO] Backend Laravel sudah aktif di port 8000.' -ForegroundColor Cyan
} else {
    Write-Host '[RUN]  Membuka terminal Backend Laravel (port 8000)...'
    $backendCmd = "Set-Location '$backendDir'; Write-Host '=== BACKEND LARAVEL (PORT 8000) ===' -ForegroundColor Green; & '$phpExe' artisan serve --host=127.0.0.1 --port=8000"
    Start-Process powershell.exe -ArgumentList @('-NoExit', '-Command', $backendCmd) | Out-Null
}

# 2. Customer App web-server (port 5001)
if (Test-LocalPort -Port 5001) {
    Write-Host '[INFO] Customer App sudah aktif di port 5001.' -ForegroundColor Cyan
} else {
    Write-Host '[RUN]  Membuka terminal Customer App (port 5001)...'
    $customerCmd = "Set-Location '$customerDir'; Write-Host '=== CUSTOMER APP (PORT 5001) ===' -ForegroundColor Green; & '$flutterExe' run -d web-server --web-hostname=127.0.0.1 --web-port=5001 --dart-define=API_BASE_URL=http://127.0.0.1:8000/api"
    Start-Process powershell.exe -ArgumentList @('-NoExit', '-Command', $customerCmd) | Out-Null
    # Jeda 3 detik agar tidak berebut startup lock Flutter SDK dengan proses kedua.
    Start-Sleep -Seconds 3
}

# 3. Mitra App web-server (port 5002)
if (Test-LocalPort -Port 5002) {
    Write-Host '[INFO] Mitra App sudah aktif di port 5002.' -ForegroundColor Cyan
} else {
    Write-Host '[RUN]  Membuka terminal Mitra App (port 5002)...'
    $mitraCmd = "Set-Location '$mitraDir'; Write-Host '=== MITRA APP (PORT 5002) ===' -ForegroundColor Green; & '$flutterExe' run -d web-server --web-hostname=127.0.0.1 --web-port=5002 --dart-define=API_BASE_URL=http://127.0.0.1:8000/api"
    Start-Process powershell.exe -ArgumentList @('-NoExit', '-Command', $mitraCmd) | Out-Null
}

# 4. Tunggu backend aktif & kedua main.dart.js selesai dikompilasi sebelum membuka Chrome
$null = Wait-PortReady -Port 8000 -Label 'Backend Laravel' -TimeoutSeconds 30
$customerReady = Wait-FlutterWebReady -Port 5001 -Label 'Customer App' -TimeoutSeconds 180
$mitraReady    = Wait-FlutterWebReady -Port 5002 -Label 'Mitra App' -TimeoutSeconds 180

$customerUrl = 'http://127.0.0.1:5001'
$mitraUrl    = 'http://127.0.0.1:5002'

if (-not ($customerReady -and $mitraReady)) {
    Write-Host '[WARN] Kompilasi salah satu app masih berjalan, membuka Chrome sekarang...' -ForegroundColor Yellow
}

$chromeCmd = Get-Command chrome.exe -ErrorAction SilentlyContinue
$chromeCandidates = @(
    $(if ($chromeCmd) { $chromeCmd.Source }),
    'C:\Program Files\Google\Chrome\Application\chrome.exe',
    'C:\Program Files (x86)\Google\Chrome\Application\chrome.exe',
    (Join-Path $env:LOCALAPPDATA 'Google\Chrome\Application\chrome.exe')
) | Where-Object { $_ -and (Test-Path $_) }

$chromeExe = $chromeCandidates | Select-Object -First 1

if ($chromeExe) {
    Write-Host '[OPEN] Membuka 1 jendela Chrome dengan 2 tab (Customer + Mitra)...' -ForegroundColor Green
    Start-Process -FilePath $chromeExe -ArgumentList @('--new-window', $customerUrl, $mitraUrl) | Out-Null
} else {
    Write-Host '[WARN] chrome.exe tidak ditemukan, membuka via browser default...' -ForegroundColor Yellow
    Start-Process $customerUrl | Out-Null
    Start-Process $mitraUrl | Out-Null
}

Write-Host ''
Write-Host 'Selesai. Tab 1: Customer (5001) | Tab 2: Mitra (5002).' -ForegroundColor Green
Write-Host 'Untuk Hot Reload di web-server, ketik huruf r pada jendela terminal Customer/Mitra.' -ForegroundColor Gray
