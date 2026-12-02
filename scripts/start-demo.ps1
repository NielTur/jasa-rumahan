# scripts/start-demo.ps1
# Menyalakan MySQL Laragon (3306), Backend Laravel di port 8000 (prioritas Apache multi-thread
# Laragon dengan tuning lokal offline, fallback ke php artisan serve), Customer App (5001),
# dan Mitra App (5002) dengan CanvasKit lokal (--no-web-resources-cdn), lalu membuka 1 jendela
# Chrome dengan 2 tab (Customer + Mitra).
# Jalankan dari root repo:
#   powershell -ExecutionPolicy Bypass -File scripts/start-demo.ps1

$ErrorActionPreference = 'Stop'

$root        = Split-Path -Parent $PSScriptRoot
$backendDir  = Join-Path $root 'backend'
$customerDir = Join-Path $root 'apps\customer_app'
$mitraDir    = Join-Path $root 'apps\mitra_app'

function Resolve-PhpExecutable {
    # Prioritaskan PHP 8.3 sesuai spesifikasi Laravel 10 proyek (AI_RULES.md §1)
    $php83 = Get-ChildItem 'C:\laragon\bin\php\php-8.3*\php.exe' -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending |
        Select-Object -First 1
    if ($php83) { return $php83.FullName }

    $laragonPhp = Get-ChildItem 'C:\laragon\bin\php\php-*\php.exe' -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending |
        Select-Object -First 1
    if ($laragonPhp) { return $laragonPhp.FullName }

    $cmd = Get-Command php.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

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
            Write-Host "[OK]   $Label aktif di 127.0.0.1:$Port" -ForegroundColor Green
            return $true
        }
        Start-Sleep -Seconds 1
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
        Write-Host '[RUN]  MySQL port 3306 belum aktif. Menyalakan MySQL Laragon otomatis...' -ForegroundColor Yellow
        $argsList = if ($mysql.Ini) { @("--defaults-file=$($mysql.Ini)") } else { @() }
        Start-Process -FilePath $mysql.Exe -ArgumentList $argsList -WindowStyle Minimized | Out-Null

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
        $procId = $listener.OwningProcess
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
            Write-Host "[CLEAN] Menghentikan server lama di port 8000 (PID $procId)..." -ForegroundColor Yellow
            Stop-Process -Id $procId -Force -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 1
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
                Write-Host '       Periksa jendela terminal Backend Laravel dan backend\storage\logs\laravel.log.' -ForegroundColor Yellow
                return $false
            }
            Start-Sleep -Seconds 2
        }
    }
    return $false
}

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

function Build-FlutterWebRunCommand {
    param(
        [string]$AppDir,
        [string]$FlutterExe,
        [string]$Title,
        [int]$Port
    )

    # Gunakan --no-web-resources-cdn (resmi di Flutter 3.41.6) agar CanvasKit disajikan lokal
    # dari http://127.0.0.1:<Port>/canvaskit/ tanpa mengunduh dari CDN gstatic.com.
    # Tambahkan --no-pub bila package_config.json sudah ada agar startup tidak gagal saat offline.
    $pkgConfig = Join-Path $AppDir '.dart_tool\package_config.json'
    $noPubFlag = if (Test-Path $pkgConfig) { ' --no-pub' } else { '' }

    return "Set-Location '$AppDir'; Write-Host '=== $Title (PORT $Port · OFFLINE CANVASKIT) ===' -ForegroundColor Green; & '$FlutterExe' run -d web-server --web-hostname=127.0.0.1 --web-port=$Port --no-web-resources-cdn$noPubFlag --dart-define=API_BASE_URL=http://127.0.0.1:8000/api"
}

$phpExe     = Resolve-PhpExecutable
$httpdExe   = Resolve-ApacheExecutable
$flutterExe = Resolve-FlutterExecutable
$phpDir     = Split-Path -Parent $phpExe

# 0. Pastikan MySQL Laragon aktif di port 3306 sebelum menyalakan Backend Laravel
Ensure-MySqlRunning

# 1. Bersihkan config cache Laravel yang basi & hentikan server lama di port 8000
Clear-LaravelStaleConfig -PhpExe $phpExe -BackendPath $backendDir
Stop-StalePort8000 -ExpectedBackendDir $backendDir -PreferApache ($null -ne $httpdExe)

# 2. Backend Laravel (port 8000)
if (Test-LocalPort -Port 8000) {
    Write-Host '[INFO] Backend Laravel sudah aktif di port 8000.' -ForegroundColor Cyan
} else {
    $apacheConf = if ($httpdExe) { Build-ApacheBackendConfig -HttpdExe $httpdExe -PhpExe $phpExe -BackendPath $backendDir } else { $null }

    if ($apacheConf) {
        Write-Host '[RUN]  Menyalakan Backend Laravel via Apache Multi-Thread (port 8000)...' -ForegroundColor Green
        $backendCmd = "`$env:PATH = '$phpDir;' + `$env:PATH; Set-Location '$backendDir'; Write-Host '=== BACKEND LARAVEL MULTI-THREAD APACHE (127.0.0.1:8000) ===' -ForegroundColor Green; & '$httpdExe' -DFOREGROUND -f '$apacheConf'"
        Start-Process powershell.exe -ArgumentList @('-NoExit', '-Command', $backendCmd) | Out-Null
    } else {
        Write-Host '[RUN]  Membuka terminal Backend Laravel (port 8000)...' -ForegroundColor Green
        $backendCmd = "Set-Location '$backendDir'; Write-Host '=== BACKEND LARAVEL (PORT 8000) ===' -ForegroundColor Green; & '$phpExe' artisan serve --host=127.0.0.1 --port=8000"
        Start-Process powershell.exe -ArgumentList @('-NoExit', '-Command', $backendCmd) | Out-Null
    }
}

# 3. Tunggu Backend port 8000 siap & verifikasi health check API sebelum membuka aplikasi Web
$backendPortOk = Wait-PortReady -Port 8000 -Label 'Backend Laravel' -TimeoutSeconds 30
if ($backendPortOk) {
    $null = Test-BackendApiHealth -MaxAttempts 5
}

# 4. Customer App web-server (port 5001, CanvasKit lokal tanpa CDN)
if (Test-LocalPort -Port 5001) {
    Write-Host '[INFO] Customer App sudah aktif di port 5001.' -ForegroundColor Cyan
} else {
    Write-Host '[RUN]  Membuka terminal Customer App (port 5001 · CanvasKit lokal)...' -ForegroundColor Green
    $customerCmd = Build-FlutterWebRunCommand -AppDir $customerDir -FlutterExe $flutterExe -Title 'CUSTOMER APP' -Port 5001
    Start-Process powershell.exe -ArgumentList @('-NoExit', '-Command', $customerCmd) | Out-Null
    Start-Sleep -Seconds 3
}

# 5. Mitra App web-server (port 5002, CanvasKit lokal tanpa CDN)
if (Test-LocalPort -Port 5002) {
    Write-Host '[INFO] Mitra App sudah aktif di port 5002.' -ForegroundColor Cyan
} else {
    Write-Host '[RUN]  Membuka terminal Mitra App (port 5002 · CanvasKit lokal)...' -ForegroundColor Green
    $mitraCmd = Build-FlutterWebRunCommand -AppDir $mitraDir -FlutterExe $flutterExe -Title 'MITRA APP' -Port 5002
    Start-Process powershell.exe -ArgumentList @('-NoExit', '-Command', $mitraCmd) | Out-Null
}

# 6. Tunggu kedua main.dart.js selesai dikompilasi sebelum membuka Chrome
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
Write-Host 'Selesai! Semua layanan lokal siap dipakai TANPA internet:' -ForegroundColor Green
Write-Host '  - Customer App : http://127.0.0.1:5001' -ForegroundColor Cyan
Write-Host '  - Mitra App    : http://127.0.0.1:5002' -ForegroundColor Cyan
Write-Host '  - Admin Panel  : http://127.0.0.1:8000/admin' -ForegroundColor Cyan
Write-Host 'Catatan: hanya pembayaran Midtrans Sandbox Snap yang membutuhkan internet' -ForegroundColor Gray
Write-Host '(tersedia tombol Simulasi Bayar khusus dev lokal bila demo 100% offline).' -ForegroundColor Gray
Write-Host 'Untuk Hot Restart perubahan UI terbaru, ketik huruf R kapital pada jendela terminal Customer/Mitra.' -ForegroundColor Gray
