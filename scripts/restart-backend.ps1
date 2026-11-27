# scripts/restart-backend.ps1
# Menghentikan proses lama di port 8000 lalu menyalakan Backend Laravel dari repo ini
# menggunakan Apache Multi-Thread Laragon (32 worker, anti-timeout) dengan fallback php artisan serve.

$ErrorActionPreference = 'Stop'

$root       = Split-Path -Parent $PSScriptRoot
$backendDir = Join-Path $root 'backend'

$phpExe = (Get-ChildItem 'C:\laragon\bin\php\php-8.3*\php.exe' -ErrorAction SilentlyContinue |
    Sort-Object FullName -Descending | Select-Object -First 1).FullName
if (-not $phpExe) {
    $phpExe = (Get-ChildItem 'C:\laragon\bin\php\php-*\php.exe' -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1).FullName
}
if (-not $phpExe) {
    $phpExe = (Get-Command php.exe).Source
}
$phpDir = Split-Path -Parent $phpExe

$httpdExe = (Get-ChildItem 'C:\laragon\bin\apache\httpd-*\bin\httpd.exe' -ErrorAction SilentlyContinue |
    Sort-Object FullName -Descending | Select-Object -First 1).FullName

# 1. Hentikan proses apa pun yang sedang menduduki port 8000
$listeners = Get-NetTCPConnection -LocalPort 8000 -State Listen -ErrorAction SilentlyContinue
foreach ($listener in $listeners) {
    if ($listener.OwningProcess -gt 4) {
        Write-Host "[STOP] Menghentikan proses lama di port 8000 (PID $($listener.OwningProcess))..." -ForegroundColor Yellow
        Stop-Process -Id $listener.OwningProcess -Force -ErrorAction SilentlyContinue
    }
}
Start-Sleep -Seconds 1

# 2. Siapkan konfigurasi Apache Multi-Thread jika tersedia
$apacheConf = $null
if ($httpdExe -and (Test-Path "$phpDir\php8apache2_4.dll")) {
    $apacheRoot = (Split-Path -Parent (Split-Path -Parent $httpdExe)).Replace('\', '/')
    $phpDirFwd  = $phpDir.Replace('\', '/')
    $phpDllFwd  = "$phpDirFwd/php8apache2_4.dll"
    $publicFwd  = (Join-Path $backendDir 'public').Replace('\', '/')
    $logsFwd    = (Join-Path $backendDir 'storage\logs').Replace('\', '/')
    $confPath   = Join-Path $backendDir 'storage\logs\httpd-backend-8000.conf'

    # Salin php.ini khusus Apache dengan OPcache AKTIF agar respons API ~30ms.
    $phpIniSrc  = Join-Path $phpDir 'php.ini'
    $phpIniDir  = Join-Path $backendDir 'storage\logs\php-ini'
    if (-not (Test-Path $phpIniDir)) { New-Item -ItemType Directory -Path $phpIniDir -Force | Out-Null }
    $phpIniDest = Join-Path $phpIniDir 'php.ini'
    if (Test-Path $phpIniSrc) {
        $iniText = Get-Content -Path $phpIniSrc -Raw
        $iniText = $iniText -replace ';zend_extension=opcache', 'zend_extension=opcache'
        $iniText = $iniText -replace ';opcache\.enable=1', 'opcache.enable=1'
        $iniText = $iniText -replace ';opcache\.memory_consumption=128', 'opcache.memory_consumption=128'
        $iniText = $iniText -replace ';opcache\.max_accelerated_files=10000', 'opcache.max_accelerated_files=10000'
        $iniText = $iniText -replace ';opcache\.revalidate_freq=2', 'opcache.revalidate_freq=2'
        $iniText = $iniText -replace '(?m)^extension_dir\s*=\s*"ext"', ('extension_dir = "' + $phpDirFwd + '/ext"')
        Set-Content -Path $phpIniDest -Value $iniText -Encoding Ascii
    }
    $phpIniDirFwd = if (Test-Path $phpIniDest) { $phpIniDir.Replace('\', '/') } else { $phpDirFwd }

    $confContent = @"
ServerRoot "$apacheRoot"
PidFile "$logsFwd/httpd-8000.pid"
Listen 127.0.0.1:8000
ServerName 127.0.0.1:8000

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
LoadModule php_module "$phpDllFwd"

PHPIniDir "$phpIniDirFwd"

<IfModule mpm_winnt_module>
    ThreadsPerChild 32
    MaxConnectionsPerChild 0
</IfModule>

<IfModule reqtimeout_module>
    RequestReadTimeout header=5-15,MinRate=500 body=10,MinRate=500
</IfModule>

TypesConfig conf/mime.types
DirectoryIndex index.php index.html
ErrorLog "$logsFwd/apache-8000-error.log"

SetEnvIf Authorization "(.*)" HTTP_AUTHORIZATION=`$1

DocumentRoot "$publicFwd"
<Directory "$publicFwd">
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
    $check = Start-Process -FilePath $httpdExe -ArgumentList @('-t', '-f', $confPath) -NoNewWindow -Wait -PassThru -ErrorAction SilentlyContinue
    if ($check -and $check.ExitCode -eq 0) {
        $apacheConf = $confPath
    }
}

# 3. Jalankan server di jendela PowerShell terpisah agar tetap hidup
if ($apacheConf) {
    Write-Host "[START] Menyalakan Apache Multi-Thread (32 worker) di http://127.0.0.1:8000 ..." -ForegroundColor Green
    $cmd = "`$env:PATH = '$phpDir;' + `$env:PATH; Set-Location '$backendDir'; Write-Host '=== BACKEND LARAVEL MULTI-THREAD APACHE (127.0.0.1:8000) ===' -ForegroundColor Green; & '$httpdExe' -DFOREGROUND -f '$apacheConf'"
    Start-Process powershell.exe -ArgumentList @('-NoExit', '-Command', $cmd) | Out-Null
} else {
    Write-Host "[START] Menyalakan php artisan serve di http://127.0.0.1:8000 ..." -ForegroundColor Green
    $cmd = "Set-Location '$backendDir'; Write-Host '=== BACKEND LARAVEL (127.0.0.1:8000) ===' -ForegroundColor Green; & '$phpExe' artisan serve --host=127.0.0.1 --port=8000"
    Start-Process powershell.exe -ArgumentList @('-NoExit', '-Command', $cmd) | Out-Null
}

Start-Sleep -Seconds 2

# 4. Uji cepat respons endpoint kategori & kecepatan dalam milidetik
$sw = [System.Diagnostics.Stopwatch]::StartNew()
$resp = Invoke-WebRequest -Uri 'http://127.0.0.1:8000/api/service-categories' -UseBasicParsing -TimeoutSec 5
$sw.Stop()
Write-Host "[OK] GET /api/service-categories -> HTTP $($resp.StatusCode) dalam $($sw.ElapsedMilliseconds) ms" -ForegroundColor Green
Write-Host $resp.Content
