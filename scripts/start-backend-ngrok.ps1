# scripts/start-backend-ngrok.ps1
# Menyalakan MySQL Laragon (3306) + Backend Laravel Multi-Thread Apache (8000)
# melalui scripts/start-demo.ps1 -Service backend, lalu menyalakan tunnel Ngrok
# static dev domain agar APK Android (KlikBeres & KlikBeres for Mitra) dan
# Midtrans Sandbox Webhook bisa langsung terhubung.
#
# Jalankan dari root repo:
#   powershell -ExecutionPolicy Bypass -File scripts/start-backend-ngrok.ps1
#
# Opsi tambahan:
#   -Domain <host> : override static domain Ngrok (default: bunkbed-grub-flame.ngrok-free.dev)
#   -Restart       : paksa restart backend Laravel di port 8000 sebelum membuka Ngrok

[CmdletBinding()]
param(
    [string]$Domain = 'bunkbed-grub-flame.ngrok-free.dev',
    [int]$Port = 8000,
    [switch]$Restart
)

$ErrorActionPreference = 'Stop'

$root            = Split-Path -Parent $PSScriptRoot
$backendDir      = Join-Path $root 'backend'
$startDemoScript = Join-Path $PSScriptRoot 'start-demo.ps1'

function Resolve-NgrokExecutable {
    $cmd = Get-Command 'ngrok.exe' -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $cmdAlt = Get-Command 'ngrok' -ErrorAction SilentlyContinue
    if ($cmdAlt) { return $cmdAlt.Source }

    $fallback = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\ngrok.exe'
    if (Test-Path $fallback) { return $fallback }

    throw 'ngrok.exe tidak ditemukan. Pastikan Ngrok sudah terpasang dan tersedia di PATH.'
}

function Test-LocalPort {
    param([int]$TargetPort)

    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $async = $client.BeginConnect('127.0.0.1', $TargetPort, $null, $null)
        $connected = $async.AsyncWaitHandle.WaitOne(350, $false)
        if (-not $connected) { return $false }
        $client.EndConnect($async)
        return $true
    } catch {
        return $false
    } finally {
        $client.Dispose()
    }
}

function Test-BackendMatchesWorkspace {
    param(
        [int]$TargetPort,
        [string]$ExpectedBackendDir
    )

    if (-not (Test-LocalPort -TargetPort $TargetPort)) { return $false }

    $listeners = Get-NetTCPConnection -LocalPort $TargetPort -State Listen -ErrorAction SilentlyContinue
    if (-not $listeners) { return $false }

    $hasApache = $null -ne (Get-ChildItem 'C:\laragon\bin\apache\httpd-*\bin\httpd.exe' -ErrorAction SilentlyContinue | Select-Object -First 1)
    $normalizedExpected = $ExpectedBackendDir.Replace('/', '\').ToLowerInvariant()

    foreach ($listener in $listeners) {
        $procId = [int]$listener.OwningProcess
        if (-not $procId -or $procId -le 4) { continue }

        $proc = Get-CimInstance Win32_Process -Filter "ProcessId = $procId" -ErrorAction SilentlyContinue
        if (-not $proc) { return $false }

        $normalizedCmd = ([string]$proc.CommandLine).Replace('/', '\').ToLowerInvariant()
        if (-not $normalizedCmd.Contains($normalizedExpected)) {
            return $false
        }
        if ($hasApache -and ($proc.Name -ieq 'php.exe')) {
            return $false
        }
    }

    return $true
}

function Stop-ProcessTree {
    param([int]$ProcessId)

    if (-not $ProcessId -or $ProcessId -le 4) { return }

    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName        = 'taskkill.exe'
        $psi.Arguments       = "/PID $ProcessId /T /F"
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow  = $true
        $proc = [System.Diagnostics.Process]::Start($psi)
        if ($proc) {
            $null = $proc.WaitForExit(3000)
            $proc.Dispose()
        }
    } catch {
        Stop-Process -Id $ProcessId -Force -ErrorAction SilentlyContinue
    }
}

function Wait-BackendHealthy {
    param(
        [int]$TargetPort,
        [System.Diagnostics.Process]$BackendProc = $null,
        [string]$ExpectedBackendDir = $null,
        [int]$TimeoutSeconds = 40
    )

    $healthUrl = "http://127.0.0.1:$TargetPort/api/service-categories"
    $deadline  = (Get-Date).AddSeconds($TimeoutSeconds)

    Write-Host "[WAIT] Menunggu Backend Laravel + MySQL siap di $healthUrl..." -ForegroundColor DarkGray
    while ((Get-Date) -lt $deadline) {
        if ($BackendProc -and $BackendProc.HasExited) {
            throw "Proses backend berhenti terlalu cepat (exit code $($BackendProc.ExitCode)). Cek log di backend\storage\logs."
        }

        $portReady = if ($ExpectedBackendDir) {
            Test-BackendMatchesWorkspace -TargetPort $TargetPort -ExpectedBackendDir $ExpectedBackendDir
        } else {
            Test-LocalPort -TargetPort $TargetPort
        }

        if ($portReady) {
            try {
                $resp = Invoke-WebRequest `
                    -Uri $healthUrl `
                    -Method Get `
                    -Headers @{ Accept = 'application/json' } `
                    -UseBasicParsing `
                    -TimeoutSec 8 `
                    -ErrorAction Stop
                if ($resp.StatusCode -eq 200) {
                    Write-Host "[OK]   Backend Laravel + MySQL siap merespons HTTP 200 di 127.0.0.1:$TargetPort" -ForegroundColor Green
                    return
                }
            } catch {
                # Lanjut menunggu sampai Apache/Laravel selesai inisialisasi
            }
        }

        Start-Sleep -Milliseconds 900
    }

    throw "Backend belum merespons HTTP 200 setelah $TimeoutSeconds detik. Pastikan MySQL Laragon aktif."
}

if (-not (Test-Path $startDemoScript)) {
    throw "File $startDemoScript tidak ditemukan."
}

$ngrokExe = Resolve-NgrokExecutable
$cleanDomain = $Domain.Trim() -replace '^https?://', '' -replace '/.*$', ''
if ([string]::IsNullOrWhiteSpace($cleanDomain)) {
    throw 'Parameter -Domain tidak boleh kosong.'
}

$backendProc = $null
$startedBackendByUs = $false

try {
    Write-Host '=== KLIKBERES BACKEND + NGROK LAUNCHER (MODE APK HP TEMAN) ===' -ForegroundColor Cyan

    if ((-not $Restart) -and (Test-BackendMatchesWorkspace -TargetPort $Port -ExpectedBackendDir $backendDir)) {
        Write-Host "[INFO] Backend sudah aktif di 127.0.0.1:$Port (pakai -Restart bila ingin menyalakan ulang)." -ForegroundColor Cyan
        Wait-BackendHealthy -TargetPort $Port -ExpectedBackendDir $backendDir -TimeoutSeconds 15
    } else {
        if ((-not $Restart) -and (Test-LocalPort -TargetPort $Port)) {
            Write-Host "[WARN] Port $Port sedang dipakai proses lama/folder lain. Mengganti dengan Backend Apache proyek ini..." -ForegroundColor Yellow
        }
        Write-Host '[RUN]  Menyalakan MySQL Laragon + Backend Apache Multi-Thread via start-demo.ps1 -Service backend...' -ForegroundColor Green
        $backendArgs = @(
            '-NoProfile',
            '-ExecutionPolicy', 'Bypass',
            '-File', "`"$startDemoScript`"",
            '-Service', 'backend'
        )
        if ($Restart) {
            $backendArgs += '-Restart'
        }

        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName         = 'powershell.exe'
        $psi.Arguments        = ($backendArgs -join ' ')
        $psi.WorkingDirectory = $root
        $psi.UseShellExecute  = $false
        $psi.CreateNoWindow   = $true

        $backendProc = New-Object System.Diagnostics.Process
        $backendProc.StartInfo = $psi
        if (-not $backendProc.Start()) {
            throw 'Gagal menjalankan proses backend.'
        }
        $startedBackendByUs = $true

        Wait-BackendHealthy -TargetPort $Port -BackendProc $backendProc -ExpectedBackendDir $backendDir -TimeoutSeconds 60
    }

    Write-Host ''
    Write-Host '========================================================================' -ForegroundColor DarkGreen
    Write-Host "  API Publik APK   : https://$cleanDomain/api" -ForegroundColor Cyan
    Write-Host "  Midtrans Webhook : https://$cleanDomain/api/webhooks/midtrans" -ForegroundColor Cyan
    Write-Host "  Admin Panel      : http://127.0.0.1:$Port/admin" -ForegroundColor Cyan
    Write-Host '  Catatan          : Biarkan terminal ini terbuka selama teman mencoba APK.' -ForegroundColor Gray
    Write-Host '  Berhenti bersih  : Tekan Ctrl+C' -ForegroundColor Yellow
    Write-Host '========================================================================' -ForegroundColor DarkGreen
    Write-Host ''

    & $ngrokExe http "--url=$cleanDomain" $Port
} finally {
    if ($startedBackendByUs -and $backendProc) {
        Write-Host ''
        Write-Host '[STOP] Menghentikan backend yang dijalankan sesi ini...' -ForegroundColor Yellow
        try {
            if (-not $backendProc.HasExited) {
                Stop-ProcessTree -ProcessId $backendProc.Id
            }
        } catch {}
        try { $backendProc.Dispose() } catch {}
        Write-Host '[OK]   Selesai (MySQL Laragon tetap aman berjalan).' -ForegroundColor Green
    }
}
