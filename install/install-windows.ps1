# Install the ham radio logbook on Windows 10 or 11, using XAMPP
# (https://www.apachefriends.org), which has to be installed first.
#
# Start Apache and MySQL in the XAMPP Control Panel, then double-click
# install-windows.bat. This is for a fresh install: it stops if the logbook or
# its database already exists.
#
# If XAMPP is not in C:\xampp:  install-windows.bat -Xampp D:\xampp

param([string]$Xampp = 'C:\xampp')

# Keep this working in Windows PowerShell 5.1, the version that comes with Windows.
$ErrorActionPreference = 'Stop'

$source = Split-Path -Parent $PSScriptRoot
$target = Join-Path $Xampp 'htdocs\logbook'
$mysql = Join-Path $Xampp 'mysql\bin\mysql.exe'
$php = Join-Path $Xampp 'php\php.exe'
$httpdConf = Join-Path $Xampp 'apache\conf\httpd.conf'
$installFolder = Join-Path $source 'install'
$database = 'logbook'
$dbUser = 'logbook'

# Run SQL as the MariaDB root user and return what it prints.
function Invoke-Sql([string[]]$Sql, [string]$Database) {
    $arguments = @('-u', 'root', '-N')
    if ($Database) { $arguments += $Database }
    $Sql | & $mysql $arguments
    if ($LASTEXITCODE -ne 0) { throw 'a database command failed. See the message above.' }
}

function Test-Login {
    $ErrorActionPreference = 'Continue'
    'SELECT User FROM mysql.user LIMIT 1;' | & $mysql -u root -N 2>$null | Out-Null
    return $LASTEXITCODE -eq 0
}

function Test-Port([int]$Port) {
    $client = New-Object System.Net.Sockets.TcpClient
    try { $client.Connect('127.0.0.1', $Port); return $true } catch { return $false } finally { $client.Close() }
}

function Read-Password([string]$Prompt) {
    $secure = Read-Host $Prompt -AsSecureString
    return (New-Object System.Net.NetworkCredential('', $secure)).Password
}

$madeDatabase = $madeUser = $madeTarget = $false
try {
    # ---- Checks before anything is changed
    foreach ($file in $mysql, $php, $httpdConf) {
        if (-not (Test-Path -LiteralPath $file)) {
            throw "$file was not found. Install XAMPP from https://www.apachefriends.org first."
        }
    }
    if (Test-Path -LiteralPath $target) { throw "$target already exists." }
    $files = @(Get-Content -LiteralPath (Join-Path $installFolder 'files.txt') | Where-Object { $_ })
    foreach ($file in $files + 'install/create_tables', 'install/countries.sql', 'install/bands.sql') {
        if (-not (Test-Path -LiteralPath (Join-Path $source $file))) { throw "$file is missing. Copy the whole folder again." }
    }
    $port = 80
    $listen = Select-String -LiteralPath $httpdConf -Pattern '^\s*Listen\s+(?:.*:)?(\d+)\s*$' | Select-Object -First 1
    if ($listen) { $port = [int]$listen.Matches[0].Groups[1].Value }
    if (-not (Get-Process -Name httpd -ErrorAction SilentlyContinue) -or -not (Test-Port $port)) {
        throw 'Apache is not running. Press Start next to Apache in the XAMPP Control Panel, then try again.'
    }
    if (-not (Get-Process -Name mysqld, mariadbd -ErrorAction SilentlyContinue)) {
        throw 'MySQL is not running. Press Start next to MySQL in the XAMPP Control Panel, then try again.'
    }
    & $php -r 'exit(PHP_VERSION_ID >= 70200 ? 0 : 1);'
    if ($LASTEXITCODE -ne 0) { throw 'PHP 7.2 or newer is needed. Install a newer XAMPP.' }

    # ---- Questions
    $callsign = (Read-Host 'Your callsign').Trim().ToUpperInvariant()
    if ($callsign -cnotmatch '^[A-Z0-9/]{3,15}$') { throw 'a callsign can only have letters, digits and /.' }
    $username = (Read-Host 'Logbook username (1 to 11 letters or digits)').Trim()
    if ($username -cnotmatch '^[A-Za-z0-9]{1,11}$' -or $username -eq '0') { throw "that username can't be used." }
    $password = Read-Password 'Logbook password (6 to 20 characters)'
    if ($password.Length -lt 6 -or $password.Length -gt 20) { throw 'the password must have 6 to 20 characters.' }
    if ((Read-Password 'Same password again') -cne $password) { throw "the passwords don't match." }
    $server = $env:COMPUTERNAME
    $answer = (Read-Host "Computer name or address people will use to open the logbook [$server]").Trim()
    if ($answer) { $server = $answer }
    if ($server -cnotmatch '^[A-Za-z0-9.-]+$') { throw 'enter only the name or address, such as mypc or 192.168.1.10.' }

    # ---- Database
    if (-not (Test-Login)) {
        $env:MYSQL_PWD = Read-Password 'MariaDB root password'
        if (-not (Test-Login)) { throw "can't log in to MariaDB as root." }
    }
    if (Invoke-Sql "SHOW DATABASES LIKE '$database';") { throw "a database named $database already exists." }
    if (Invoke-Sql "SELECT User FROM mysql.user WHERE User='$dbUser' AND Host='localhost';") {
        throw "a database user named $dbUser already exists."
    }

    Write-Host 'Creating the database...'
    $bytes = New-Object byte[] 16
    $random = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $random.GetBytes($bytes)
    $dbPassword = [BitConverter]::ToString($bytes).Replace('-', '').ToLowerInvariant()
    # Base64 keeps accents and quotes in the password safe on the way to PHP.
    $env:LOGBOOK_PASSWORD = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($password))
    $passwordHash = & $php -r 'echo password_hash(base64_decode(getenv(''LOGBOOK_PASSWORD'')), PASSWORD_DEFAULT);'
    if ($LASTEXITCODE -ne 0 -or $passwordHash -notlike '$*') { throw 'the password could not be prepared.' }

    Invoke-Sql "CREATE DATABASE $database;"
    $madeDatabase = $true
    Invoke-Sql "CREATE USER '$dbUser'@'localhost' IDENTIFIED BY '$dbPassword';"
    $madeUser = $true
    Invoke-Sql "GRANT ALL ON $database.* TO '$dbUser'@'localhost';"
    # The sample login in create_tables is left out.
    $tables = Get-Content -LiteralPath (Join-Path $installFolder 'create_tables') | Where-Object { $_ -notmatch '^INSERT INTO users' }
    Invoke-Sql $tables $database
    Invoke-Sql (Get-Content -LiteralPath (Join-Path $installFolder 'countries.sql')) $database
    Invoke-Sql (Get-Content -LiteralPath (Join-Path $installFolder 'bands.sql')) $database
    Invoke-Sql "INSERT INTO users (username, password) VALUES ('$username', '$passwordHash');" $database

    # ---- Web files
    Write-Host "Copying the site to $target..."
    New-Item -ItemType Directory -Path $target | Out-Null
    $madeTarget = $true
    foreach ($file in $files) { Copy-Item -LiteralPath (Join-Path $source $file) -Destination $target -Recurse }

    $settings = @{ callsign = $callsign; user_name = $dbUser; pass_word = $dbPassword; database_name = $database }
    $lines = foreach ($line in Get-Content -LiteralPath (Join-Path $source 'config.php')) {
        if ($line -match '^\$(\w+) = ' -and $settings.ContainsKey($Matches[1])) {
            '$' + $Matches[1] + " = '" + $settings[$Matches[1]] + "';"
        } else { $line }
    }
    # Written without a byte order mark, which would break PHP's redirects.
    $config = Join-Path $target 'config.php'
    [System.IO.File]::WriteAllText($config, ($lines -join "`n") + "`n", (New-Object System.Text.UTF8Encoding($false)))
    & $php -l $config | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'config.php was not written correctly.' }
}
catch {
    Write-Host "Stopped: $($_.Exception.Message)" -ForegroundColor Red
    # Remove only what this run created.
    if ($madeTarget) { Remove-Item -LiteralPath $target -Recurse -Force -ErrorAction Continue }
    try {
        if ($madeUser) { Invoke-Sql "DROP USER '$dbUser'@'localhost';" }
        if ($madeDatabase) { Invoke-Sql "DROP DATABASE $database;" }
    } catch { Write-Host "The unfinished database $database could not be removed." }
    Write-Host 'Nothing was installed.'
    exit 1
}
finally {
    $env:MYSQL_PWD = $null
    $env:LOGBOOK_PASSWORD = $null
}

# ---- Result
if ($port -ne 80) { $path = ":$port/logbook/" } else { $path = '/logbook/' }
Write-Host ''
Write-Host "The logbook is installed in $target."
$works = $false
try { $works = (Invoke-WebRequest "http://localhost$path" -UseBasicParsing -TimeoutSec 20).Content -match 'Quick Search' } catch { }
if ($works) {
    Write-Host "The login page works. Open http://$server$path and log in as $username."
} else {
    Write-Host "The login page did not answer at http://localhost$path"
    Write-Host "Look in $(Join-Path $Xampp 'apache\logs\error.log') for the reason."
}
