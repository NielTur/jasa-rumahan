# scripts/start-demo.ps1
# Menyalakan MySQL Laragon (3306), Backend Laravel (8000, prioritas Apache multi-thread
# Laragon dengan tuning lokal offline, fallback php artisan serve), Customer App (5001),
# dan Mitra App (5002) dengan CanvasKit lokal (--no-web-resources-cdn), lalu membuka 1 jendela
# Chrome dengan 2 tab (Customer + Mitra).
#
# Mode default: SEMUA layanan berjalan langsung di dalam terminal IDE saat ini
# (Antigravity / VS Code) tanpa membuka jendela PowerShell eksternal, lengkap dengan
# log berwarna dan pintasan keyboard Hot Restart (R / 1 / 2) serta stop bersih (Q / Ctrl+C).
#
# Jalankan dari root repo:
#   powershell -ExecutionPolicy Bypass -File scripts/start-demo.ps1
#
# Opsi tambahan:
#   -Restart           : hentikan dulu layanan lama di port 8000/5001/5002 lalu nyalakan ulang di terminal ini
#   -NoBrowser         : jangan otomatis membuka jendela Chrome baru
#   -External          : pakai mode lama (membuka jendela PowerShell eksternal terpisah)
#   -Service <nama>    : jalankan 1 layanan saja di foreground (backend | customer | mitra | browser)

[CmdletBinding()]
param(
    [ValidateSet('all', 'backend', 'customer', 'mitra', 'browser')]
    [string]$Service = 'all',

    [switch]$Restart,
    [switch]$NoBrowser,
    [switch]$External
)

$ErrorActionPreference = 'Stop'

$root        = Split-Path -Parent $PSScriptRoot
$backendDir  = Join-Path $root 'backend'
$customerDir = Join-Path $root 'apps\customer_app'
$mitraDir    = Join-Path $root 'apps\mitra_app'

$customerUrl = 'http://127.0.0.1:5001'
$mitraUrl    = 'http://127.0.0.1:5002'

$script:ManagedProcesses = New-Object System.Collections.ArrayList
$script:MachineRequestId = 0
$script:StopRequested    = $false
$script:CleanupCompleted = $false

function Get-SafeCommandSource {
    param([string[]]$Names)

    foreach ($name in $Names) {
        try {
            $cmd = Get-Command $name -ErrorAction SilentlyContinue
            if ($cmd -and $cmd.Source) { return $cmd.Source }
        } catch {
            # Abaikan jika ada folder PATH tanpa izin baca
        }
    }
    return $null
}

function Resolve-PhpExecutable {
    # Prioritaskan PHP 8.3 sesuai spesifikasi Laravel 10 proyek (AI_RULES.md bagian 1)
    $php83 = Get-ChildItem 'C:\laragon\bin\php\php-8.3*\php.exe' -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending |
        Select-Object -First 1
    if ($php83) { return $php83.FullName }

    $laragonPhp = Get-ChildItem 'C:\laragon\bin\php\php-*\php.exe' -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending |
        Select-Object -First 1
    if ($laragonPhp) { return $laragonPhp.FullName }

    $cmdSource = Get-SafeCommandSource -Names @('php.exe')
    if ($cmdSource) { return $cmdSource }

    throw 'php.exe tidak ditemukan. Pastikan PHP Laragon terpasang atau ada di PATH.'
}

function Resolve-ApacheExecutable {
    $httpd = Get-ChildItem 'C:\laragon\bin\apache\httpd-*\bin\httpd.exe' -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending |
        Select-Object -First 1
    if ($httpd) { return $httpd.FullName }
    return $null
}

function Resolve-MySqlExecutable {
    $mysql8 = Get-ChildItem 'C:\laragon\bin\mysql\mysql-8*\bin\mysqld.exe' -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending |
        Select-Object -First 1
    $mysqld = if ($mysql8) {
        $mysql8
    } else {
        Get-ChildItem 'C:\laragon\bin\mysql\mysql-*\bin\mysqld.exe' -ErrorAction SilentlyContinue |
            Sort-Object FullName -Descending |
            Select-Object -First 1
    }

    if (-not $mysqld) { return $null }

    $mysqlRoot = Split-Path -Parent (Split-Path -Parent $mysqld.FullName)
    $myIni     = Join-Path $mysqlRoot 'my.ini'
    return @{
        Exe = $mysqld.FullName
        Ini = if (Test-Path $myIni) { $myIni } else { $null }
    }
}

function Resolve-FlutterExecutable {
    $cmdSource = Get-SafeCommandSource -Names @('flutter.bat', 'flutter')
    if ($cmdSource) { return $cmdSource }

    $candidates = @(
        (Join-Path $env:USERPROFILE 'develop\flutter\bin\flutter.bat'),
        'C:\src\flutter\bin\flutter.bat',
        'C:\flutter\bin\flutter.bat'
    )
    foreach ($path in $candidates) {
        if (Test-Path $path) { return $path }
    }

    throw 'flutter.bat tidak ditemukan. Pastikan Flutter SDK ada di PATH atau di C:\flutter\bin.'
}

function Test-LocalPort {
    param([int]$Port)

    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $async = $client.BeginConnect('127.0.0.1', $Port, $null, $null)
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

function Stop-ProcessTree {
    param([int]$ProcessId)

    if (-not $ProcessId -or $ProcessId -le 4) { return }

    try {
        # Hentikan seluruh pohon child process (cmd -> flutter.bat -> dart.exe atau parent -> worker httpd.exe)
        # dengan batas tunggu agar tidak pernah macet
        $tkPsi = New-Object System.Diagnostics.ProcessStartInfo
        $tkPsi.FileName        = 'taskkill.exe'
        $tkPsi.Arguments       = "/PID $ProcessId /T /F"
        $tkPsi.UseShellExecute = $false
        $tkPsi.CreateNoWindow  = $true
        $tkProc = [System.Diagnostics.Process]::Start($tkPsi)
        if ($tkProc) {
            if (-not $tkProc.WaitForExit(3000)) {
                try { $tkProc.Kill() } catch {}
            }
            $tkProc.Dispose()
        }
    } catch {
        # Fallback ke Stop-Process langsung
    }

    Stop-Process -Id $ProcessId -Force -ErrorAction SilentlyContinue
}

function Stop-PortListeners {
    param(
        [int]$Port,
        [string]$Label = "port $Port"
    )

    $listeners = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
    if (-not $listeners) { return }

    $killedPids = @{}
    foreach ($listener in $listeners) {
        $procId = [int]$listener.OwningProcess
        if (-not $procId -or $procId -le 4 -or $killedPids.ContainsKey($procId)) { continue }

        $targetPid = $procId
        $proc = Get-CimInstance Win32_Process -Filter "ProcessId = $procId" -ErrorAction SilentlyContinue
        if ($proc -and $proc.Name -ieq 'httpd.exe' -and $proc.ParentProcessId -gt 4) {
            # Pada Windows mpm_winnt, worker httpd.exe akan di-respawn bila parent httpd.exe tidak ikut dihentikan
            $parentProc = Get-CimInstance Win32_Process -Filter "ProcessId = $($proc.ParentProcessId)" -ErrorAction SilentlyContinue
            if ($parentProc -and $parentProc.Name -ieq 'httpd.exe') {
                $targetPid = [int]$parentProc.ProcessId
            }
        }

        if (-not $killedPids.ContainsKey($targetPid)) {
            Write-Host "[CLEAN] Menghentikan $Label lama di port $Port (PID $targetPid)..." -ForegroundColor Yellow
            Stop-ProcessTree -ProcessId $targetPid
            $killedPids[$targetPid] = $true
            $killedPids[$procId] = $true
        }
    }

    if ($killedPids.Count -gt 0) {
        Start-Sleep -Milliseconds 800
    }
}

function Test-ConsoleKeyReadable {
    try {
        if ([Console]::IsInputRedirected) { return $false }
        $null = [Console]::KeyAvailable
        return $true
    } catch {
        return $false
    }
}

function Write-TaggedLine {
    param(
        [string]$Tag,
        [string]$Message,
        [ConsoleColor]$Color = [ConsoleColor]::Gray
    )

    if ([string]::IsNullOrWhiteSpace($Message)) { return }
    Write-Host ("[{0,-8}] " -f $Tag) -ForegroundColor $Color -NoNewline
    Write-Host $Message
}

function Handle-FlutterMachineLine {
    param(
        [hashtable]$Entry,
        [string]$Line,
        [bool]$IsError
    )

    $trimmed = $Line.Trim()
    if ([string]::IsNullOrEmpty($trimmed)) { return }

    if ((-not $IsError) -and $trimmed.StartsWith('[{') -and $trimmed.EndsWith('}]')) {
        try {
            $rawParsed = $trimmed | ConvertFrom-Json
            $messages  = if ($rawParsed -is [System.Array]) { $rawParsed } else { @($rawParsed) }
            foreach ($msg in $messages) {
                $props = $msg.PSObject.Properties.Name

                if ($props -contains 'event') {
                    $eventName = [string]$msg.event
                    $evParams  = $msg.params

                    switch ($eventName) {
                        'app.start' {
                            if ($evParams -and $evParams.appId) {
                                $Entry.AppId = [string]$evParams.appId
                            }
                            Write-TaggedLine -Tag $Entry.Tag -Message "Inisialisasi Flutter Web (port $($Entry.Port))..." -Color $Entry.Color
                        }
                        'app.webLaunchUrl' {
                            if ($evParams -and $evParams.url) {
                                Write-TaggedLine -Tag $Entry.Tag -Message "Server aktif: $($evParams.url)" -Color $Entry.Color
                            }
                        }
                        'app.started' {
                            $Entry.AppStarted = $true
                            Write-TaggedLine -Tag $Entry.Tag -Message "Aplikasi siap (Hot Restart aktif)." -Color $Entry.Color
                        }
                        'app.progress' {
                            if ($evParams -and $evParams.message -and (-not $evParams.finished)) {
                                Write-TaggedLine -Tag $Entry.Tag -Message ([string]$evParams.message) -Color $Entry.Color
                            }
                        }
                        'app.log' {
                            if ($evParams -and $evParams.log) {
                                $logText = ([string]$evParams.log).TrimEnd()
                                if (-not [string]::IsNullOrWhiteSpace($logText)) {
                                    Write-TaggedLine -Tag $Entry.Tag -Message $logText -Color $Entry.Color
                                }
                            }
                        }
                        'daemon.logMessage' {
                            if ($evParams -and $evParams.message) {
                                $lvl = [string]$evParams.level
                                $msgColor = if ($lvl -eq 'error') { [ConsoleColor]::Red } elseif ($lvl -eq 'warning') { [ConsoleColor]::Yellow } else { $Entry.Color }
                                Write-TaggedLine -Tag $Entry.Tag -Message ([string]$evParams.message) -Color $msgColor
                            }
                        }
                        'daemon.showMessage' {
                            if ($evParams -and $evParams.message) {
                                $titlePrefix = if ($evParams.title) { "$($evParams.title): " } else { '' }
                                Write-TaggedLine -Tag $Entry.Tag -Message "$titlePrefix$($evParams.message)" -Color ([ConsoleColor]::Yellow)
                            }
                        }
                    }
                    continue
                }

                if ($props -contains 'id') {
                    $respId = [int]$msg.id
                    if ($Entry.PendingRestartId -and $respId -eq $Entry.PendingRestartId) {
                        $Entry.PendingRestartId = $null
                        $Entry.RestartStartedAt = $null
                    }

                    if ($props -contains 'error' -and $msg.error) {
                        Write-TaggedLine -Tag $Entry.Tag -Message "[ERR] $($msg.error)" -Color ([ConsoleColor]::Red)
                    } elseif ($props -contains 'result' -and $msg.result) {
                        $resProps = $msg.result.PSObject.Properties.Name
                        if (($resProps -contains 'message') -and $msg.result.message) {
                            Write-TaggedLine -Tag $Entry.Tag -Message "[OK] $($msg.result.message)" -Color ([ConsoleColor]::Green)
                        } elseif (($resProps -contains 'code') -and ([int]$msg.result.code -eq 0)) {
                            Write-TaggedLine -Tag $Entry.Tag -Message '[OK] Hot Restart selesai. Tekan F5 di Chrome bila tampilan belum menyegarkan.' -Color ([ConsoleColor]::Green)
                        }
                    }
                }
            }
            return
        } catch {
            # Fallback tampilkan mentah bila baris bukan JSON valid
        }
    }

    $fallbackColor = if ($IsError) { [ConsoleColor]::DarkYellow } else { $Entry.Color }
    Write-TaggedLine -Tag $Entry.Tag -Message $trimmed -Color $fallbackColor
}

function Start-ManagedProcess {
    param(
        [string]$Key,
        [string]$Tag,
        [ConsoleColor]$Color,
        [string]$FileName,
        [string]$Arguments,
        [string]$WorkingDirectory,
        [int]$Port,
        [bool]$IsFlutter = $false,
        [string]$PrependPath = $null
    )

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName               = $FileName
    $psi.Arguments              = $Arguments
    $psi.WorkingDirectory       = $WorkingDirectory
    $psi.UseShellExecute        = $false
    $psi.CreateNoWindow         = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError  = $true
    $psi.RedirectStandardInput  = $IsFlutter
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding  = [System.Text.Encoding]::UTF8

    if ($PrependPath) {
        $psi.EnvironmentVariables['PATH'] = "$PrependPath;" + $env:PATH
    }

    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi
    $started = $proc.Start()
    if (-not $started) {
        throw "Gagal menjalankan proses $Tag ($FileName)."
    }

    if ($IsFlutter) {
        $proc.StandardInput.AutoFlush = $true
    }

    $entry = @{
        Key              = $Key
        Tag              = $Tag
        Color            = $Color
        Process          = $proc
        OutTask          = $proc.StandardOutput.ReadLineAsync()
        ErrTask          = $proc.StandardError.ReadLineAsync()
        IsFlutter        = $IsFlutter
        Port             = $Port
        AppId            = $null
        AppStarted       = $false
        PendingRestartId = $null
        RestartStartedAt = $null
        ExitNotified     = $false
    }

    $null = $script:ManagedProcesses.Add($entry)
    return $entry
}

function Drain-ManagedProcesses {
    foreach ($entry in $script:ManagedProcesses) {
        # Baca stdout secara non-blocking via ReadLineAsync (aman di PowerShell 5.1 tanpa crash thread)
        while ($entry.OutTask -and $entry.OutTask.IsCompleted) {
            $line = $null
            try {
                if ((-not $entry.OutTask.IsFaulted) -and (-not $entry.OutTask.IsCanceled)) {
                    $line = $entry.OutTask.Result
                }
            } catch {
                $line = $null
            }
            if ($null -eq $line) {
                $entry.OutTask = $null
                break
            }

            if ($entry.IsFlutter) {
                Handle-FlutterMachineLine -Entry $entry -Line $line -IsError:$false
            } else {
                Write-TaggedLine -Tag $entry.Tag -Message $line -Color $entry.Color
            }
            $entry.OutTask = $entry.Process.StandardOutput.ReadLineAsync()
        }

        while ($entry.ErrTask -and $entry.ErrTask.IsCompleted) {
            $errLine = $null
            try {
                if ((-not $entry.ErrTask.IsFaulted) -and (-not $entry.ErrTask.IsCanceled)) {
                    $errLine = $entry.ErrTask.Result
                }
            } catch {
                $errLine = $null
            }
            if ($null -eq $errLine) {
                $entry.ErrTask = $null
                break
            }

            if ($entry.IsFlutter) {
                Handle-FlutterMachineLine -Entry $entry -Line $errLine -IsError:$true
            } else {
                Write-TaggedLine -Tag $entry.Tag -Message $errLine -Color ([ConsoleColor]::DarkYellow)
            }
            $entry.ErrTask = $entry.Process.StandardError.ReadLineAsync()
        }

        if ($entry.Process.HasExited -and (-not $entry.ExitNotified) -and (-not $script:StopRequested)) {
            $entry.ExitNotified = $true
            $code = $entry.Process.ExitCode
            Write-Host "[WARN] [$($entry.Tag)] Proses berhenti (exit code $code)." -ForegroundColor Red
        }
    }
}

function Send-FlutterMachineCommand {
    param(
        [hashtable]$Entry,
        [string]$Method,
        [hashtable]$Params
    )

    if (-not $Entry -or (-not $Entry.IsFlutter) -or $Entry.Process.HasExited) { return $null }

    $script:MachineRequestId++
    $reqId = $script:MachineRequestId
    $payload = [ordered]@{
        id     = $reqId
        method = $Method
        params = $Params
    }
    # Bungkus array JSON secara eksplisit agar PowerShell 5.1 tidak meng-unroll 1 elemen
    $jsonLine = '[' + ($payload | ConvertTo-Json -Depth 5 -Compress) + ']'

    try {
        $Entry.Process.StandardInput.WriteLine($jsonLine)
        $Entry.Process.StandardInput.Flush()
        return $reqId
    } catch {
        Write-TaggedLine -Tag $Entry.Tag -Message "[WARN] Gagal mengirim perintah '$Method': $($_.Exception.Message)" -Color ([ConsoleColor]::Yellow)
        return $null
    }
}

function Invoke-FlutterHotRestart {
    param([string]$TargetKey = 'all')

    $targets = @($script:ManagedProcesses | Where-Object {
        $_.IsFlutter -and ($TargetKey -eq 'all' -or $_.Key -eq $TargetKey)
    })

    if ($targets.Count -eq 0) {
        Write-Host '[INFO] Tidak ada app Flutter yang dikelola langsung oleh sesi terminal ini.' -ForegroundColor Yellow
        return
    }

    foreach ($entry in $targets) {
        if ($entry.Process.HasExited) {
            Write-TaggedLine -Tag $entry.Tag -Message '[WARN] Proses sudah berhenti, tidak bisa Hot Restart.' -Color ([ConsoleColor]::Yellow)
            continue
        }
        if (-not $entry.AppId) {
            Write-TaggedLine -Tag $entry.Tag -Message '[WAIT] Inisialisasi Flutter belum selesai (appId belum tersedia). Coba lagi beberapa detik.' -Color ([ConsoleColor]::Yellow)
            continue
        }
        if ($entry.PendingRestartId -and $entry.RestartStartedAt -and (((Get-Date) - $entry.RestartStartedAt).TotalSeconds -lt 20)) {
            Write-TaggedLine -Tag $entry.Tag -Message '[WAIT] Hot Restart sebelumnya masih berjalan...' -Color ([ConsoleColor]::Yellow)
            continue
        }

        Write-TaggedLine -Tag $entry.Tag -Message 'Mengirim perintah Hot Restart...' -Color ([ConsoleColor]::Cyan)
        $reqId = Send-FlutterMachineCommand -Entry $entry -Method 'app.restart' -Params @{
            appId       = $entry.AppId
            fullRestart = $true
        }
        if ($reqId) {
            $entry.PendingRestartId = $reqId
            $entry.RestartStartedAt = Get-Date
        }
    }
}

function Stop-AllManagedProcesses {
    if ($script:CleanupCompleted) { return }
    $script:CleanupCompleted = $true
    $script:StopRequested    = $true

    if ($script:ManagedProcesses.Count -eq 0) { return }

    Write-Host ''
    Write-Host '[STOP] Menghentikan semua layanan yang dijalankan sesi terminal ini...' -ForegroundColor Yellow

    # 1. Kirim sinyal stop halus ke Flutter (--machine)
    $hasFlutterStop = $false
    foreach ($entry in $script:ManagedProcesses) {
        if ($entry.IsFlutter -and (-not $entry.Process.HasExited) -and $entry.AppId) {
            $null = Send-FlutterMachineCommand -Entry $entry -Method 'app.stop' -Params @{
                appId = $entry.AppId
            }
            $hasFlutterStop = $true
        }
    }
    if ($hasFlutterStop) {
        Start-Sleep -Milliseconds 1200
    }

    # 2. Hentikan paksa pohon proses yang masih tersisa (termasuk child dart.exe & worker httpd.exe)
    foreach ($entry in $script:ManagedProcesses) {
        try {
            if (-not $entry.Process.HasExited) {
                Stop-ProcessTree -ProcessId $entry.Process.Id
            }
        } catch {
            # Abaikan jika proses sudah keluar
        }

        if ($entry.Port -and (Test-LocalPort -Port $entry.Port)) {
            Stop-PortListeners -Port $entry.Port -Label $entry.Tag
        }

        try { $entry.Process.Dispose() } catch {}
    }

    Write-Host '[OK]   Semua layanan lokal dari sesi ini sudah dihentikan (MySQL Laragon dibiarkan tetap aktif).' -ForegroundColor Green
}

function Sleep-WithDrain {
    param(
        [int]$Milliseconds,
        [bool]$AllowCancelKey = $false
    )

    $deadline = (Get-Date).AddMilliseconds($Milliseconds)
    while ((Get-Date) -lt $deadline) {
        Drain-ManagedProcesses

        if ($AllowCancelKey -and (Test-ConsoleKeyReadable)) {
            while ([Console]::KeyAvailable) {
                $key = [Console]::ReadKey($true)
                $isCtrlC = ($key.Key -eq [ConsoleKey]::C) -and (($key.Modifiers -band [ConsoleModifiers]::Control) -ne 0)
                if ($isCtrlC -or ($key.Key -eq [ConsoleKey]::Q)) {
                    $script:StopRequested = $true
                    return
                }
            }
        }

        Start-Sleep -Milliseconds 120
    }
}

function Wait-PortReady {
    param(
        [int]$Port,
        [string]$Label,
        [int]$TimeoutSeconds = 30,
        [hashtable]$WatchEntry = $null
    )

    Write-Host "[WAIT] Menunggu $Label siap di port $Port..." -ForegroundColor DarkGray
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)

    while ((Get-Date) -lt $deadline) {
        Drain-ManagedProcesses
        if ($script:StopRequested) { return $false }

        if ($WatchEntry -and $WatchEntry.Process.HasExited) {
            Write-Host "[FAIL] $Label berhenti sebelum siap di port $Port." -ForegroundColor Red
            return $false
        }
        if (Test-LocalPort -Port $Port) {
            Write-Host "[OK]   $Label aktif di 127.0.0.1:$Port" -ForegroundColor Green
            return $true
        }
        Sleep-WithDrain -Milliseconds 800 -AllowCancelKey:$true
    }

    Write-Host "[WARN] $Label belum merespons di port $Port setelah $TimeoutSeconds detik." -ForegroundColor Yellow
    return $false
}

function Ensure-MySqlRunning {
    if (Test-LocalPort -Port 3306) {
        Write-Host '[OK]   MySQL Laragon sudah aktif di port 3306.' -ForegroundColor Green
        return
    }

    $mysql = Resolve-MySqlExecutable
    if ($mysql) {
        Write-Host '[RUN]  MySQL port 3306 belum aktif. Menyalakan MySQL Laragon di latar belakang...' -ForegroundColor Yellow
        $argsList = if ($mysql.Ini) { @("--defaults-file=$($mysql.Ini)") } else { @() }
        Start-Process -FilePath $mysql.Exe -ArgumentList $argsList -WindowStyle Hidden | Out-Null

        if (Wait-PortReady -Port 3306 -Label 'MySQL Laragon' -TimeoutSeconds 20) {
            return
        }
    }

    Write-Host ''
    Write-Host '[FAIL] Database MySQL Laragon (port 3306) belum menyala!' -ForegroundColor Red
    Write-Host '       Tanpa MySQL, semua endpoint API lokal akan gagal (error 500/timeout).' -ForegroundColor Red
    Write-Host '       Solusi: buka aplikasi Laragon -> klik "Start All" (pastikan MySQL hijau di port 3306),' -ForegroundColor Yellow
    Write-Host '       lalu jalankan ulang script ini.' -ForegroundColor Yellow
    exit 1
}

function Clear-LaravelStaleConfig {
    param(
        [string]$PhpExe,
        [string]$BackendPath
    )

    $cachedConfig = Join-Path $BackendPath 'bootstrap\cache\config.php'
    if (Test-Path $cachedConfig) {
        Write-Host '[INIT] Membersihkan cache konfigurasi Laravel (php artisan config:clear)...' -ForegroundColor Cyan
        Push-Location $BackendPath
        try {
            & $PhpExe artisan config:clear | Out-Null
        } finally {
            Pop-Location
        }
    }

    # Cek ringan non-rahasia pada backend/.env untuk mencegah jeda IPv6 localhost saat offline
    $envFile = Join-Path $BackendPath '.env'
    if (Test-Path $envFile) {
        $envLines = Get-Content -Path $envFile -ErrorAction SilentlyContinue
        if ($envLines | Where-Object { $_ -match '^APP_URL\s*=\s*http://localhost' }) {
            Write-Host '[TIP]  backend/.env masih memakai APP_URL=http://localhost:8000.' -ForegroundColor DarkYellow
            Write-Host '       Disarankan ubah ke http://127.0.0.1:8000 agar bebas jeda IPv6 ::1 di Windows saat offline.' -ForegroundColor DarkYellow
        }
        if ($envLines | Where-Object { $_ -match '^DB_HOST\s*=\s*localhost\b' }) {
            Write-Host '[TIP]  backend/.env memakai DB_HOST=localhost; ubah ke DB_HOST=127.0.0.1 agar koneksi MySQL lebih cepat.' -ForegroundColor DarkYellow
        }
    }
}

function Stop-StalePort8000 {
    param([string]$ExpectedBackendDir, [bool]$PreferApache)

    $confPath = Join-Path $ExpectedBackendDir 'storage\logs\httpd-backend-8000.conf'
    $needsApacheConfigUpgrade = $false
    if ($PreferApache -and (Test-Path $confPath)) {
        $currentConf = Get-Content -Path $confPath -Raw -ErrorAction SilentlyContinue
        if ($currentConf -and ((-not $currentConf.Contains('AcceptFilter http none')) -or (-not $currentConf.Contains('HostnameLookups Off')) -or (-not $currentConf.Contains('ThreadsPerChild 64')))) {
            $needsApacheConfigUpgrade = $true
        }
    }

    $listeners = Get-NetTCPConnection -LocalPort 8000 -State Listen -ErrorAction SilentlyContinue
    foreach ($listener in $listeners) {
        $procId = [int]$listener.OwningProcess
        if (-not $procId -or $procId -le 4) { continue }

        $proc = Get-CimInstance Win32_Process -Filter "ProcessId = $procId" -ErrorAction SilentlyContinue
        if (-not $proc) { continue }

        $cmdLine = [string]$proc.CommandLine
        $normalizedCmd = $cmdLine.Replace('/', '\').ToLowerInvariant()
        $normalizedExpected = $ExpectedBackendDir.Replace('/', '\').ToLowerInvariant()

        # Hentikan jika berasal dari folder workspace lama, memakai php -S single-thread,
        # atau masih memakai config Apache lama tanpa tuning offline Windows.
        $wrongWorkspace = -not $normalizedCmd.Contains($normalizedExpected)
        $isSingleThreadPhp = $PreferApache -and ($proc.Name -ieq 'php.exe')

        if ($wrongWorkspace -or $isSingleThreadPhp -or $needsApacheConfigUpgrade) {
            Stop-PortListeners -Port 8000 -Label 'Backend Laravel'
            break
        }
    }
}

function Build-ApacheBackendConfig {
    param(
        [string]$HttpdExe,
        [string]$PhpExe,
        [string]$BackendPath
    )

    $apacheRoot = (Split-Path -Parent (Split-Path -Parent $HttpdExe)).Replace('\', '/')
    $phpDir     = (Split-Path -Parent $PhpExe).Replace('\', '/')
    $phpDll     = "$phpDir/php8apache2_4.dll"
    $publicDir  = (Join-Path $BackendPath 'public').Replace('\', '/')
    $logsDir    = (Join-Path $BackendPath 'storage\logs').Replace('\', '/')
    $confPath   = Join-Path $BackendPath 'storage\logs\httpd-backend-8000.conf'

    if (-not (Test-Path $phpDll)) {
        return $null
    }

    # Salinan php.ini khusus Apache: OPcache AKTIF (~30ms) + batas waktu eksekusi/socket
    # agar panggilan eksternal saat offline tidak menahan worker thread terlalu lama.
    $phpIniSrc  = Join-Path (Split-Path -Parent $PhpExe) 'php.ini'
    $phpIniDir  = Join-Path $BackendPath 'storage\logs\php-ini'
    if (-not (Test-Path $phpIniDir)) { New-Item -ItemType Directory -Path $phpIniDir -Force | Out-Null }
    $phpIniDest = Join-Path $phpIniDir 'php.ini'
    if (Test-Path $phpIniSrc) {
        $iniText = Get-Content -Path $phpIniSrc -Raw
        $iniText = $iniText -replace ';zend_extension=opcache', 'zend_extension=opcache'
        $iniText = $iniText -replace ';opcache\.enable=1', 'opcache.enable=1'
        $iniText = $iniText -replace ';opcache\.memory_consumption=128', 'opcache.memory_consumption=128'
        $iniText = $iniText -replace ';opcache\.max_accelerated_files=10000', 'opcache.max_accelerated_files=10000'
        $iniText = $iniText -replace ';opcache\.revalidate_freq=2', 'opcache.revalidate_freq=2'
        $iniText = $iniText -replace '(?m)^max_execution_time\s*=\s*\d+', 'max_execution_time = 45'
        $iniText = $iniText -replace '(?m)^default_socket_timeout\s*=\s*\d+', 'default_socket_timeout = 25'
        $iniText = $iniText -replace '(?m)^extension_dir\s*=\s*"ext"', ('extension_dir = "' + $phpDir + '/ext"')
        Set-Content -Path $phpIniDest -Value $iniText -Encoding Ascii
    }
    $phpIniDirFwd = if (Test-Path $phpIniDest) { $phpIniDir.Replace('\', '/') } else { $phpDir }

    $confContent = @"
ServerRoot "$apacheRoot"
PidFile "$logsDir/httpd-8000.pid"
Listen 127.0.0.1:8000
ServerName 127.0.0.1:8000

# Optimasi koneksi lokal offline & beban rekaman OBS di Windows (cegah reverse DNS & stall WinSock AcceptEx)
HostnameLookups Off
AcceptFilter http none
AcceptFilter https none
EnableSendfile Off
EnableMMAP Off
Timeout 45
KeepAlive On
MaxKeepAliveRequests 100
KeepAliveTimeout 5

LoadModule access_compat_module modules/mod_access_compat.so
LoadModule authz_core_module modules/mod_authz_core.so
LoadModule authz_host_module modules/mod_authz_host.so
LoadModule dir_module modules/mod_dir.so
LoadModule env_module modules/mod_env.so
LoadModule headers_module modules/mod_headers.so
LoadModule log_config_module modules/mod_log_config.so
LoadModule mime_module modules/mod_mime.so
LoadModule negotiation_module modules/mod_negotiation.so
LoadModule reqtimeout_module modules/mod_reqtimeout.so
LoadModule rewrite_module modules/mod_rewrite.so
LoadModule setenvif_module modules/mod_setenvif.so
LoadModule php_module "$phpDll"

PHPIniDir "$phpIniDirFwd"

<IfModule mpm_winnt_module>
    ThreadsPerChild 64
    MaxConnectionsPerChild 0
</IfModule>

<IfModule reqtimeout_module>
    RequestReadTimeout header=5-15,MinRate=500 body=10,MinRate=500
</IfModule>

TypesConfig conf/mime.types
DirectoryIndex index.php index.html
ErrorLog "$logsDir/apache-8000-error.log"

# Teruskan header Authorization ke Laravel Sanctum
SetEnvIf Authorization "(.*)" HTTP_AUTHORIZATION=`$1

DocumentRoot "$publicDir"
<Directory "$publicDir">
    Options Indexes FollowSymLinks
    AllowOverride All
    Require all granted
</Directory>

<FilesMatch \.php`$>
    SetHandler application/x-httpd-php
</FilesMatch>

php_flag display_errors Off
"@

    Set-Content -Path $confPath -Value $confContent -Encoding Ascii

    $env:PATH = "$phpDir;$env:PATH"
    $testProc = Start-Process -FilePath $HttpdExe -ArgumentList @('-t', '-f', $confPath) -NoNewWindow -Wait -PassThru -ErrorAction SilentlyContinue
    if ($testProc -and $testProc.ExitCode -eq 0) {
        return $confPath
    }
    return $null
}

function Test-BackendApiHealth {
    param([int]$MaxAttempts = 5)

    $healthUrl = 'http://127.0.0.1:8000/api/service-categories'
    for ($attempt = 1; $attempt -le $MaxAttempts; $attempt++) {
        Drain-ManagedProcesses
        if ($script:StopRequested) { return $false }

        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        try {
            $resp = Invoke-WebRequest `
                -Uri $healthUrl `
                -Method Get `
                -Headers @{ Accept = 'application/json' } `
                -UseBasicParsing `
                -TimeoutSec 12 `
                -ErrorAction Stop
            $sw.Stop()
            if ($resp.StatusCode -eq 200) {
                Write-Host "[OK]   Health check API /api/service-categories -> HTTP 200 ($($sw.ElapsedMilliseconds) ms)" -ForegroundColor Green
                return $true
            }
        } catch {
            $sw.Stop()
            if ($attempt -eq $MaxAttempts) {
                Write-Host "[WARN] Health check $healthUrl gagal: $($_.Exception.Message)" -ForegroundColor Yellow
                Write-Host '       Periksa output [BACKEND] di atas atau backend\storage\logs\laravel.log.' -ForegroundColor Yellow
                return $false
            }
            Sleep-WithDrain -Milliseconds 1800 -AllowCancelKey:$true
        }
    }
    return $false
}

function Test-FlutterWebCompiled {
    param([int]$Port)

    if (-not (Test-LocalPort -Port $Port)) { return $false }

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

function Wait-BothFlutterWebReady {
    param(
        [hashtable]$CustomerEntry = $null,
        [hashtable]$MitraEntry = $null,
        [int]$TimeoutSeconds = 180
    )

    Write-Host '[WAIT] Menunggu kompilasi Customer App (5001) & Mitra App (5002)...' -ForegroundColor DarkGray
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    $customerReady = $false
    $mitraReady    = $false
    $lastProbeAt   = [datetime]::MinValue

    while ((Get-Date) -lt $deadline) {
        Drain-ManagedProcesses
        if ($script:StopRequested) {
            return @{ Customer = $customerReady; Mitra = $mitraReady }
        }

        if (((Get-Date) - $lastProbeAt).TotalMilliseconds -ge 1500) {
            $lastProbeAt = Get-Date

            if (-not $customerReady) {
                if ($CustomerEntry -and $CustomerEntry.Process.HasExited) {
                    Write-Host '[FAIL] Customer App berhenti sebelum kompilasi selesai.' -ForegroundColor Red
                    $customerReady = $false
                } elseif (Test-FlutterWebCompiled -Port 5001) {
                    $customerReady = $true
                    Write-Host "[OK]   Customer App siap dijalankan di $customerUrl" -ForegroundColor Green
                }
            }

            if (-not $mitraReady) {
                if ($MitraEntry -and $MitraEntry.Process.HasExited) {
                    Write-Host '[FAIL] Mitra App berhenti sebelum kompilasi selesai.' -ForegroundColor Red
                    $mitraReady = $false
                } elseif (Test-FlutterWebCompiled -Port 5002) {
                    $mitraReady = $true
                    Write-Host "[OK]   Mitra App siap dijalankan di $mitraUrl" -ForegroundColor Green
                }
            }

            $customerDead = ($CustomerEntry -and $CustomerEntry.Process.HasExited)
            $mitraDead    = ($MitraEntry -and $MitraEntry.Process.HasExited)
            if (($customerReady -or $customerDead) -and ($mitraReady -or $mitraDead)) {
                break
            }
        }

        Sleep-WithDrain -Milliseconds 200 -AllowCancelKey:$true
    }

    if (-not $customerReady) {
        Write-Host "[WARN] Kompilasi Customer App (5001) belum selesai setelah $TimeoutSeconds detik." -ForegroundColor Yellow
    }
    if (-not $mitraReady) {
        Write-Host "[WARN] Kompilasi Mitra App (5002) belum selesai setelah $TimeoutSeconds detik." -ForegroundColor Yellow
    }

    return @{ Customer = $customerReady; Mitra = $mitraReady }
}

function Build-FlutterWebArgumentString {
    param(
        [string]$AppDir,
        [int]$Port,
        [bool]$MachineMode = $false
    )

    # Gunakan --no-web-resources-cdn (resmi di Flutter 3.41.6) agar CanvasKit disajikan lokal
    # dari http://127.0.0.1:<Port>/canvaskit/ tanpa mengunduh dari CDN gstatic.com.
    # Tambahkan --no-pub bila package_config.json sudah ada agar startup tidak gagal saat offline.
    $pkgConfig   = Join-Path $AppDir '.dart_tool\package_config.json'
    $noPubFlag   = if (Test-Path $pkgConfig) { ' --no-pub' } else { '' }
    $machineFlag = if ($MachineMode) { ' --machine' } else { '' }

    return "run -d web-server --web-hostname=127.0.0.1 --web-port=$Port --no-web-resources-cdn$noPubFlag$machineFlag --dart-define=API_BASE_URL=http://127.0.0.1:8000/api"
}

function Build-FlutterWebRunCommand {
    param(
        [string]$AppDir,
        [string]$FlutterExe,
        [string]$Title,
        [int]$Port
    )

    $argStr = Build-FlutterWebArgumentString -AppDir $AppDir -Port $Port -MachineMode:$false
    return "Set-Location '$AppDir'; Write-Host '=== $Title (PORT $Port - OFFLINE CANVASKIT) ===' -ForegroundColor Green; & '$FlutterExe' $argStr"
}

function Open-DemoBrowser {
    $chromeCmd = Get-SafeCommandSource -Names @('chrome.exe')
    $chromeCandidates = @(
        $chromeCmd,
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
}

function Show-ServiceStatus {
    $ports = @(
        @{ Port = 3306; Name = 'MySQL Laragon' },
        @{ Port = 8000; Name = 'Backend Laravel' },
        @{ Port = 5001; Name = 'Customer App' },
        @{ Port = 5002; Name = 'Mitra App' }
    )
    Write-Host '--- Status Layanan Lokal ---' -ForegroundColor Cyan
    foreach ($p in $ports) {
        $up = Test-LocalPort -Port $p.Port
        $state = if ($up) { 'AKTIF' } else { 'MATI ' }
        $col   = if ($up) { [ConsoleColor]::Green } else { [ConsoleColor]::Red }
        Write-Host ("  [{0}] {1,-16} -> 127.0.0.1:{2}" -f $state, $p.Name, $p.Port) -ForegroundColor $col
    }
}

function Show-ReadySummary {
    param([bool]$InteractiveControls = $false)

    Write-Host ''
    Write-Host '========================================================================' -ForegroundColor DarkGreen
    Write-Host 'Selesai! Semua layanan lokal siap dipakai TANPA internet:' -ForegroundColor Green
    Write-Host "  - Customer App : $customerUrl" -ForegroundColor Cyan
    Write-Host "  - Mitra App    : $mitraUrl" -ForegroundColor Cyan
    Write-Host '  - Admin Panel  : http://127.0.0.1:8000/admin' -ForegroundColor Cyan
    Write-Host 'Catatan: hanya pembayaran Midtrans Sandbox Snap yang membutuhkan internet' -ForegroundColor Gray
    Write-Host '(tersedia tombol Simulasi Bayar khusus dev lokal bila demo 100% offline).' -ForegroundColor Gray
    if ($InteractiveControls) {
        Write-Host ''
        Write-Host 'Kontrol Terminal IDE (tanpa jendela eksternal):' -ForegroundColor Yellow
        Write-Host '  [R] Hot Restart Customer + Mitra   [1] Restart Customer   [2] Restart Mitra' -ForegroundColor White
        Write-Host '  [O] Buka ulang Chrome              [S] Cek status port    [H] Bantuan' -ForegroundColor White
        Write-Host '  [Q] atau [Ctrl+C] Hentikan semua layanan dan keluar bersih' -ForegroundColor White
    }
    Write-Host '========================================================================' -ForegroundColor DarkGreen
}

function Invoke-SingleServiceForeground {
    param(
        [string]$TargetService,
        [string]$PhpExe,
        [string]$HttpdExe,
        [string]$FlutterExe
    )

    $phpDir = if ($PhpExe) { Split-Path -Parent $PhpExe } else { $null }

    switch ($TargetService) {
        'backend' {
            Ensure-MySqlRunning
            Clear-LaravelStaleConfig -PhpExe $PhpExe -BackendPath $backendDir
            if ($Restart) {
                Stop-PortListeners -Port 8000 -Label 'Backend Laravel'
            } else {
                Stop-StalePort8000 -ExpectedBackendDir $backendDir -PreferApache ($null -ne $HttpdExe)
            }

            if (Test-LocalPort -Port 8000) {
                Write-Host '[INFO] Backend Laravel sudah aktif di port 8000 (gunakan -Restart untuk menyalakan ulang).' -ForegroundColor Cyan
                return
            }

            $apacheConf = if ($HttpdExe) { Build-ApacheBackendConfig -HttpdExe $HttpdExe -PhpExe $PhpExe -BackendPath $backendDir } else { $null }
            $env:PATH = "$phpDir;$env:PATH"
            Push-Location $backendDir
            try {
                if ($apacheConf) {
                    Write-Host '=== BACKEND LARAVEL MULTI-THREAD APACHE (127.0.0.1:8000) ===' -ForegroundColor Green
                    & $HttpdExe -DFOREGROUND -f $apacheConf
                } else {
                    Write-Host '=== BACKEND LARAVEL (PORT 8000) ===' -ForegroundColor Green
                    & $PhpExe artisan serve --host=127.0.0.1 --port=8000
                }
            } finally {
                Pop-Location
            }
        }
        'customer' {
            if ($Restart) { Stop-PortListeners -Port 5001 -Label 'Customer App' }
            if (Test-LocalPort -Port 5001) {
                Write-Host '[INFO] Customer App sudah aktif di port 5001 (gunakan -Restart untuk menyalakan ulang).' -ForegroundColor Cyan
                return
            }
            $null = Wait-PortReady -Port 8000 -Label 'Backend Laravel' -TimeoutSeconds 30
            $pkgConfig = Join-Path $customerDir '.dart_tool\package_config.json'
            $argsList = @('run', '-d', 'web-server', '--web-hostname=127.0.0.1', '--web-port=5001', '--no-web-resources-cdn')
            if (Test-Path $pkgConfig) { $argsList += '--no-pub' }
            $argsList += '--dart-define=API_BASE_URL=http://127.0.0.1:8000/api'
            Push-Location $customerDir
            try {
                Write-Host '=== CUSTOMER APP (PORT 5001 - OFFLINE CANVASKIT - TERMINAL IDE) ===' -ForegroundColor Green
                & $FlutterExe @argsList
            } finally {
                Pop-Location
            }
        }
        'mitra' {
            if ($Restart) { Stop-PortListeners -Port 5002 -Label 'Mitra App' }
            if (Test-LocalPort -Port 5002) {
                Write-Host '[INFO] Mitra App sudah aktif di port 5002 (gunakan -Restart untuk menyalakan ulang).' -ForegroundColor Cyan
                return
            }
            $null = Wait-PortReady -Port 8000 -Label 'Backend Laravel' -TimeoutSeconds 30
            $pkgConfig = Join-Path $mitraDir '.dart_tool\package_config.json'
            $argsList = @('run', '-d', 'web-server', '--web-hostname=127.0.0.1', '--web-port=5002', '--no-web-resources-cdn')
            if (Test-Path $pkgConfig) { $argsList += '--no-pub' }
            $argsList += '--dart-define=API_BASE_URL=http://127.0.0.1:8000/api'
            Push-Location $mitraDir
            try {
                Write-Host '=== MITRA APP (PORT 5002 - OFFLINE CANVASKIT - TERMINAL IDE) ===' -ForegroundColor Green
                & $FlutterExe @argsList
            } finally {
                Pop-Location
            }
        }
        'browser' {
            $backendOk = Wait-PortReady -Port 8000 -Label 'Backend Laravel' -TimeoutSeconds 60
            if ($backendOk) { $null = Test-BackendApiHealth -MaxAttempts 5 }
            $ready = Wait-BothFlutterWebReady -TimeoutSeconds 180
            if (-not ($ready.Customer -and $ready.Mitra)) {
                Write-Host '[WARN] Kompilasi salah satu app masih berjalan, membuka Chrome sekarang...' -ForegroundColor Yellow
            }
            if (-not $NoBrowser) {
                Open-DemoBrowser
            }
            Show-ReadySummary -InteractiveControls:$false
            Write-Host 'Untuk Hot Restart, klik tab terminal Customer App atau Mitra App lalu tekan huruf R kapital.' -ForegroundColor Gray
        }
    }
}

# ==============================================================================
# EKSEKUSI UTAMA
# ==============================================================================

# Mode single-service (dipakai oleh VS Code / Antigravity compound tasks atau manual)
if ($Service -ne 'all') {
    $svcPhpExe     = if ($Service -eq 'backend') { Resolve-PhpExecutable } else { $null }
    $svcHttpdExe   = if ($Service -eq 'backend') { Resolve-ApacheExecutable } else { $null }
    $svcFlutterExe = if ($Service -in @('customer', 'mitra')) { Resolve-FlutterExecutable } else { $null }
    Invoke-SingleServiceForeground -TargetService $Service -PhpExe $svcPhpExe -HttpdExe $svcHttpdExe -FlutterExe $svcFlutterExe
    exit 0
}

$phpExe     = Resolve-PhpExecutable
$httpdExe   = Resolve-ApacheExecutable
$flutterExe = Resolve-FlutterExecutable
$phpDir     = Split-Path -Parent $phpExe

# Mode -External (opsional, bila memang ingin membuka jendela PowerShell terpisah seperti versi lama)
if ($External) {
    Ensure-MySqlRunning
    Clear-LaravelStaleConfig -PhpExe $phpExe -BackendPath $backendDir
    if ($Restart) {
        Stop-PortListeners -Port 8000 -Label 'Backend Laravel'
        Stop-PortListeners -Port 5001 -Label 'Customer App'
        Stop-PortListeners -Port 5002 -Label 'Mitra App'
    } else {
        Stop-StalePort8000 -ExpectedBackendDir $backendDir -PreferApache ($null -ne $httpdExe)
    }

    if (Test-LocalPort -Port 8000) {
        Write-Host '[INFO] Backend Laravel sudah aktif di port 8000.' -ForegroundColor Cyan
    } else {
        $apacheConf = if ($httpdExe) { Build-ApacheBackendConfig -HttpdExe $httpdExe -PhpExe $phpExe -BackendPath $backendDir } else { $null }
        if ($apacheConf) {
            Write-Host '[RUN]  Menyalakan Backend Laravel via Apache Multi-Thread (port 8000)...' -ForegroundColor Green
            $backendCmd = "`$env:PATH = '$phpDir;' + `$env:PATH; Set-Location '$backendDir'; Write-Host '=== BACKEND LARAVEL MULTI-THREAD APACHE (127.0.0.1:8000) ===' -ForegroundColor Green; & '$httpdExe' -DFOREGROUND -f '$apacheConf'"
        } else {
            Write-Host '[RUN]  Membuka terminal Backend Laravel (port 8000)...' -ForegroundColor Green
            $backendCmd = "Set-Location '$backendDir'; Write-Host '=== BACKEND LARAVEL (PORT 8000) ===' -ForegroundColor Green; & '$phpExe' artisan serve --host=127.0.0.1 --port=8000"
        }
        Start-Process powershell.exe -ArgumentList @('-NoExit', '-Command', $backendCmd) | Out-Null
    }

    $backendPortOk = Wait-PortReady -Port 8000 -Label 'Backend Laravel' -TimeoutSeconds 30
    if ($backendPortOk) { $null = Test-BackendApiHealth -MaxAttempts 5 }

    if (Test-LocalPort -Port 5001) {
        Write-Host '[INFO] Customer App sudah aktif di port 5001.' -ForegroundColor Cyan
    } else {
        Write-Host '[RUN]  Membuka terminal Customer App (port 5001 - CanvasKit lokal)...' -ForegroundColor Green
        $customerCmd = Build-FlutterWebRunCommand -AppDir $customerDir -FlutterExe $flutterExe -Title 'CUSTOMER APP' -Port 5001
        Start-Process powershell.exe -ArgumentList @('-NoExit', '-Command', $customerCmd) | Out-Null
        Start-Sleep -Seconds 3
    }

    if (Test-LocalPort -Port 5002) {
        Write-Host '[INFO] Mitra App sudah aktif di port 5002.' -ForegroundColor Cyan
    } else {
        Write-Host '[RUN]  Membuka terminal Mitra App (port 5002 - CanvasKit lokal)...' -ForegroundColor Green
        $mitraCmd = Build-FlutterWebRunCommand -AppDir $mitraDir -FlutterExe $flutterExe -Title 'MITRA APP' -Port 5002
        Start-Process powershell.exe -ArgumentList @('-NoExit', '-Command', $mitraCmd) | Out-Null
    }

    $ready = Wait-BothFlutterWebReady -TimeoutSeconds 180
    if (-not ($ready.Customer -and $ready.Mitra)) {
        Write-Host '[WARN] Kompilasi salah satu app masih berjalan, membuka Chrome sekarang...' -ForegroundColor Yellow
    }
    if (-not $NoBrowser) { Open-DemoBrowser }
    Show-ReadySummary -InteractiveControls:$false
    Write-Host 'Untuk Hot Restart perubahan UI terbaru, ketik huruf R kapital pada jendela terminal Customer/Mitra.' -ForegroundColor Gray
    exit 0
}

# ==============================================================================
# MODE DEFAULT: JALAN LANGSUNG DI TERMINAL IDE (0 JENDELA POWERSHELL EKSTERNAL)
# ==============================================================================

$canReadKey = Test-ConsoleKeyReadable
$prevTreatCtrlC = $false

try {
    if ($canReadKey) {
        $prevTreatCtrlC = [Console]::TreatControlCAsInput
        [Console]::TreatControlCAsInput = $true
    }

    Write-Host '=== HOME CARE DEMO LAUNCHER (MODE TERMINAL IDE - TANPA JENDELA EKSTERNAL) ===' -ForegroundColor Cyan

    # 0. Pastikan MySQL Laragon aktif di port 3306 (started hidden bila belum aktif)
    Ensure-MySqlRunning
    if ($script:StopRequested) { exit 0 }

    # 1. Bersihkan config cache Laravel yang basi & hentikan server lama bila perlu
    Clear-LaravelStaleConfig -PhpExe $phpExe -BackendPath $backendDir
    if ($Restart) {
        Stop-PortListeners -Port 8000 -Label 'Backend Laravel'
        Stop-PortListeners -Port 5001 -Label 'Customer App'
        Stop-PortListeners -Port 5002 -Label 'Mitra App'
    } else {
        Stop-StalePort8000 -ExpectedBackendDir $backendDir -PreferApache ($null -ne $httpdExe)
    }

    # 2. Backend Laravel (port 8000) di dalam terminal IDE
    $backendEntry = $null
    if (Test-LocalPort -Port 8000) {
        Write-Host '[INFO] Backend Laravel sudah aktif di port 8000.' -ForegroundColor Cyan
    } else {
        $apacheConf = if ($httpdExe) { Build-ApacheBackendConfig -HttpdExe $httpdExe -PhpExe $phpExe -BackendPath $backendDir } else { $null }
        if ($apacheConf) {
            Write-Host '[RUN]  Menyalakan Backend Laravel via Apache Multi-Thread (127.0.0.1:8000)...' -ForegroundColor Green
            $backendEntry = Start-ManagedProcess `
                -Key 'backend' `
                -Tag 'BACKEND' `
                -Color ([ConsoleColor]::Cyan) `
                -FileName $httpdExe `
                -Arguments "-DFOREGROUND -f `"$apacheConf`"" `
                -WorkingDirectory $backendDir `
                -Port 8000 `
                -IsFlutter:$false `
                -PrependPath $phpDir
        } else {
            Write-Host '[RUN]  Menyalakan Backend Laravel via php artisan serve (127.0.0.1:8000)...' -ForegroundColor Green
            $backendEntry = Start-ManagedProcess `
                -Key 'backend' `
                -Tag 'BACKEND' `
                -Color ([ConsoleColor]::Cyan) `
                -FileName $phpExe `
                -Arguments 'artisan serve --host=127.0.0.1 --port=8000' `
                -WorkingDirectory $backendDir `
                -Port 8000 `
                -IsFlutter:$false
        }
    }

    # 3. Tunggu Backend port 8000 siap & verifikasi health check API
    $backendPortOk = Wait-PortReady -Port 8000 -Label 'Backend Laravel' -TimeoutSeconds 30 -WatchEntry $backendEntry
    if ($script:StopRequested) { exit 0 }
    if ($backendPortOk) {
        $null = Test-BackendApiHealth -MaxAttempts 5
    }
    if ($script:StopRequested) { exit 0 }

    # 4. Customer App web-server (port 5001, CanvasKit lokal, mode --machine untuk Hot Restart di terminal IDE)
    $customerEntry = $null
    if (Test-LocalPort -Port 5001) {
        Write-Host '[INFO] Customer App sudah aktif di port 5001.' -ForegroundColor Cyan
    } else {
        Write-Host '[RUN]  Menyalakan Customer App di terminal IDE (port 5001 - CanvasKit lokal)...' -ForegroundColor Green
        $custArgs = Build-FlutterWebArgumentString -AppDir $customerDir -Port 5001 -MachineMode:$true
        $customerEntry = Start-ManagedProcess `
            -Key 'customer' `
            -Tag 'CUSTOMER' `
            -Color ([ConsoleColor]::Green) `
            -FileName 'cmd.exe' `
            -Arguments "/d /s /c `"`"$flutterExe`" $custArgs`"" `
            -WorkingDirectory $customerDir `
            -Port 5001 `
            -IsFlutter:$true
        Sleep-WithDrain -Milliseconds 2500 -AllowCancelKey:$true
    }
    if ($script:StopRequested) { exit 0 }

    # 5. Mitra App web-server (port 5002, CanvasKit lokal, mode --machine untuk Hot Restart di terminal IDE)
    $mitraEntry = $null
    if (Test-LocalPort -Port 5002) {
        Write-Host '[INFO] Mitra App sudah aktif di port 5002.' -ForegroundColor Cyan
    } else {
        Write-Host '[RUN]  Menyalakan Mitra App di terminal IDE (port 5002 - CanvasKit lokal)...' -ForegroundColor Green
        $mitraArgs = Build-FlutterWebArgumentString -AppDir $mitraDir -Port 5002 -MachineMode:$true
        $mitraEntry = Start-ManagedProcess `
            -Key 'mitra' `
            -Tag 'MITRA' `
            -Color ([ConsoleColor]::Magenta) `
            -FileName 'cmd.exe' `
            -Arguments "/d /s /c `"`"$flutterExe`" $mitraArgs`"" `
            -WorkingDirectory $mitraDir `
            -Port 5002 `
            -IsFlutter:$true
    }
    if ($script:StopRequested) { exit 0 }

    # 6. Tunggu kedua main.dart.js selesai dikompilasi sambil mengalirkan log langsung ke terminal IDE
    $ready = Wait-BothFlutterWebReady -CustomerEntry $customerEntry -MitraEntry $mitraEntry -TimeoutSeconds 180
    if ($script:StopRequested) { exit 0 }

    if (-not ($ready.Customer -and $ready.Mitra)) {
        Write-Host '[WARN] Kompilasi salah satu app masih berjalan, membuka Chrome sekarang...' -ForegroundColor Yellow
    }
    if (-not $NoBrowser) {
        Open-DemoBrowser
    }

    if ($script:ManagedProcesses.Count -eq 0) {
        Show-ReadySummary -InteractiveControls:$false
        Write-Host '[TIP]  Semua layanan sudah menyala sebelum script ini dijalankan.' -ForegroundColor DarkYellow
        Write-Host '       Untuk mengambil alih & menjalankannya di terminal IDE ini, jalankan:' -ForegroundColor DarkYellow
        Write-Host '       powershell -ExecutionPolicy Bypass -File scripts/start-demo.ps1 -Restart' -ForegroundColor White
        exit 0
    }

    Show-ReadySummary -InteractiveControls:$canReadKey

    # 7. Loop utama di terminal IDE: alirkan log live + terima pintasan keyboard tanpa blokir
    while (-not $script:StopRequested) {
        Drain-ManagedProcesses

        $aliveCount = @($script:ManagedProcesses | Where-Object { -not $_.Process.HasExited }).Count
        if ($aliveCount -eq 0) {
            Write-Host '[INFO] Seluruh proses layanan telah berhenti.' -ForegroundColor Yellow
            break
        }

        if ($canReadKey) {
            while ([Console]::KeyAvailable) {
                $key = [Console]::ReadKey($true)
                $isCtrlC = ($key.Key -eq [ConsoleKey]::C) -and (($key.Modifiers -band [ConsoleModifiers]::Control) -ne 0)

                if ($isCtrlC -or ($key.Key -eq [ConsoleKey]::Q)) {
                    $script:StopRequested = $true
                    break
                }

                switch ($key.Key) {
                    'R' { Invoke-FlutterHotRestart -TargetKey 'all' }
                    'D1' { Invoke-FlutterHotRestart -TargetKey 'customer' }
                    'NumPad1' { Invoke-FlutterHotRestart -TargetKey 'customer' }
                    'D2' { Invoke-FlutterHotRestart -TargetKey 'mitra' }
                    'NumPad2' { Invoke-FlutterHotRestart -TargetKey 'mitra' }
                    'O' { Open-DemoBrowser }
                    'S' { Show-ServiceStatus }
                    'H' { Show-ReadySummary -InteractiveControls:$true }
                }
            }
        }

        Start-Sleep -Milliseconds 120
    }
} finally {
    if ($canReadKey) {
        try { [Console]::TreatControlCAsInput = $prevTreatCtrlC } catch {}
    }
    Stop-AllManagedProcesses
}
