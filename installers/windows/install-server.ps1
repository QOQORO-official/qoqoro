# QOQORO Server for Windows: installs it, updates it, looks after it, removes it.
#
#   Double-click "Install QOQORO Server.bat". It asks a few questions; Enter takes
#   the answer in [brackets]. It sets up the program, two tasks that start with
#   Windows (QOQORO and nginx in front of it) and a firewall rule. Your notes are in
#   C:\ProgramData\QOQORO-Server\data and are never touched by an update.
#
# Without questions, from an administrator's PowerShell:
#   .\install-server.ps1 -Yes -For network -Username me -PasswordFile C:\pw.txt
#   -For            network (this home or office network, http), internet (a domain
#                   name, https, with -CertFile and -KeyFile) or this-computer
#   -Port           the port for http on the network (80, or 8750 when 80 is taken)
#   -Language       en or ja: the language of the sample notes (this computer's)
#   -OnlyNginx      nginx only, in front of a QOQORO that already runs here (Desktop + Server)
#   -Again          who may open it, asked again: nginx and the address change, nothing else
#   -Manage         status, a new password, update, backup, address, uninstall
#   -Uninstall      takes the program away; the notes stay
[CmdletBinding()]
param(
  [switch]$Yes,
  [ValidateSet('', 'network', 'internet', 'this-computer')][string]$For = '',
  [string]$Domain = '', [string]$CertFile = '', [string]$KeyFile = '',
  [int]$Port = 0,
  [string]$Username = '', [string]$PasswordFile = '',
  [ValidateSet('', 'en', 'ja')][string]$Language = '',
  [switch]$OnlyNginx, [switch]$Again, [switch]$Manage, [switch]$Uninstall, [switch]$Update
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$OutputEncoding = New-Object System.Text.UTF8Encoding $false
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$Releases = 'https://github.com/QOQORO-official/qoqoro/releases/latest/download'
$Program = Join-Path $env:ProgramFiles 'QOQORO Server'
$Root = Join-Path $env:ProgramData 'QOQORO-Server'
$Data = Join-Path $Root 'data'
$Settings = Join-Path $Root 'server.env'
$Answers = Join-Path $Root 'install.json'
$NginxHome = Join-Path $Root 'nginx'
$AppPort = 49327
if (-not $Language) { $Language = if ((Get-UICulture).TwoLetterISOLanguageName -eq 'ja') { 'ja' } else { 'en' } }
# nginx: the stable version nginx.org offers now; this one, with its checksum, when the page cannot be read.
$KnownNginx = '1.30.9'
$KnownNginxSha256 = 'db2abd0f1a9fcee92a07ecaeb929a721fe40efe1171ea8cecb3317297791559a'

function Step($text) { Write-Host ''; Write-Host $text -ForegroundColor White }
function Stop-Here($text) { Write-Host $text -ForegroundColor Red; exit 1 }
function Ask($question, $default) {
  $shown = if ($default) { "$question [$default]" } else { $question }
  $answer = Read-Host $shown
  if ($answer) { $answer.Trim() } else { $default }
}
function Agree($question) { (Ask "$question (y/n)" 'n') -match '^(y|yes)$' }
function Address {
  $way = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Sort-Object RouteMetric | Select-Object -First 1
  if ($way) { $ip = Get-NetIPAddress -InterfaceIndex $way.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty IPAddress }
  if ($ip) { $ip } else { 'localhost' }
}
function Answering($url) { try { (Invoke-WebRequest $url -UseBasicParsing -TimeoutSec 5).StatusCode -eq 200 } catch { $false } }
function Listening($port) { $line = New-Object Net.Sockets.TcpClient; try { $line.Connect('127.0.0.1', $port); $true } catch { $false } finally { $line.Close() } }
function Taken-By($port) {   # another program than these two that listens there
  Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue | ForEach-Object { Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue } |
    Where-Object { -not ($_.Path -and $_.Path.StartsWith($Program, [StringComparison]::OrdinalIgnoreCase)) } | Select-Object -First 1
}
function Stop-Qoqoro([switch]$NginxOnly) {
  $tasks = if ($NginxOnly) { @('QOQORO Server nginx') } else { @('QOQORO Server', 'QOQORO Server nginx') }
  $which = if ($NginxOnly) { "Name='nginx.exe'" } else { "Name='qoqoro-web.exe' OR Name='nginx.exe'" }
  foreach ($name in $tasks) {
    if (Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue) { Stop-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue }
  }
  # Only the ones of this program, by their place on the disk.
  Get-CimInstance Win32_Process -Filter $which | Where-Object { $_.ExecutablePath -and $_.ExecutablePath.StartsWith($Program, [StringComparison]::OrdinalIgnoreCase) } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
  Start-Sleep -Milliseconds 800
}
function Start-Qoqoro { foreach ($name in 'QOQORO Server', 'QOQORO Server nginx') { if (Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue) { Start-ScheduledTask -TaskName $name } } }
function Register-Program($name, $exe, $arguments, $folder, $about) {
  # At start-up, as the powerless account LOCAL SERVICE, for ever; started again when it fails.
  $action = New-ScheduledTaskAction -Execute $exe -Argument $arguments -WorkingDirectory $folder
  $who = New-ScheduledTaskPrincipal -UserId 'S-1-5-19' -LogonType ServiceAccount -RunLevel Limited
  $how = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 99 -RestartInterval (New-TimeSpan -Minutes 1)
  Register-ScheduledTask -TaskName $name -Action $action -Trigger (New-ScheduledTaskTrigger -AtStartup) -Principal $who -Settings $how -Description $about -Force | Out-Null
}
function Open-Door($who, $port) {   # the firewall
  Get-NetFirewallRule -DisplayName 'QOQORO Server' -ErrorAction SilentlyContinue | Remove-NetFirewallRule
  if ($who -notin 'network', 'internet') { return }
  # On the home or office network: its own devices only, whatever Windows calls the network.
  $ports = if ($who -eq 'network') { @($port) } else { @(80, 443) }
  $from = if ($who -eq 'network') { 'LocalSubnet' } else { 'Any' }
  New-NetFirewallRule -DisplayName 'QOQORO Server' -Description 'Lets your other devices open QOQORO' -Direction Inbound -Action Allow -Protocol TCP -LocalPort $ports -RemoteAddress $from -Profile Any | Out-Null
}
function Give-Back {   # nginx as it was before: what worked goes on working
  if (-not (Test-Path "$NginxHome\conf.before\nginx.conf")) { return }
  Stop-Qoqoro -NginxOnly
  Copy-Item "$NginxHome\conf.before\*" "$NginxHome\conf" -Force
  if ($kept) { Open-Door $kept.For $kept.Port }
  if (Get-ScheduledTask -TaskName 'QOQORO Server nginx' -ErrorAction SilentlyContinue) { Start-ScheduledTask -TaskName 'QOQORO Server nginx'; Write-Host 'nginx is as it was before.' }
}
function Fetch-Package {
  Step 'Downloading QOQORO Server'
  $work = Join-Path $env:TEMP ('qoqoro-' + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory $work | Out-Null
  Invoke-WebRequest "$Releases/QOQORO-Server-Windows.zip" -OutFile "$work\QOQORO-Server-Windows.zip" -UseBasicParsing
  Invoke-WebRequest "$Releases/SHA256SUMS.txt" -OutFile "$work\SHA256SUMS.txt" -UseBasicParsing
  $line = Get-Content "$work\SHA256SUMS.txt" | Where-Object { $_ -match ' QOQORO-Server-Windows\.zip$' }
  if (-not $line -or (Get-FileHash "$work\QOQORO-Server-Windows.zip" -Algorithm SHA256).Hash -ne ($line -split '\s+')[0]) { Stop-Here 'The download is damaged (its checksum is wrong). Nothing was changed.' }
  Expand-Archive "$work\QOQORO-Server-Windows.zip" $work
  Join-Path $work 'QOQORO-Server'
}

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  Stop-Here 'Please start it as administrator: right-click the .bat file, Run as administrator.'
}
if (-not [Environment]::Is64BitOperatingSystem) { Stop-Here 'QOQORO Server needs a 64-bit Windows.' }

# -- looking after it --
if ($Manage) {
  if (-not (Test-Path "$Program\qoqoro-web.exe")) { Stop-Here 'QOQORO Server is not installed here.' }
  $kept = if (Test-Path $Answers) { Get-Content $Answers -Raw | ConvertFrom-Json } else { $null }
  Write-Host (& "$Program\qoqoro-web.exe" --version)
  if (Answering "http://127.0.0.1:$AppPort/api/session") { Write-Host "It is running: $($kept.Address)" } else { Write-Host 'It is not running.' -ForegroundColor Yellow }
  Write-Host ''
  Write-Host '  1) Start it again'
  Write-Host '  2) A new username and password'
  Write-Host '  3) Update to the newest version (your notes stay)'
  Write-Host '  4) Backup: all notes and settings in one .zip on the desktop'
  Write-Host '  5) Address: who may open it, your network or you from anywhere (nginx)'
  Write-Host '  6) Uninstall (your notes stay)'
  switch (Ask 'Your choice, or Enter to leave' '') {
    '1' { Stop-Qoqoro; Start-Qoqoro; Write-Host 'Done.' }
    '2' { $env:QNOTE_DATA_DIR = $Data; & "$Program\qoqoro-web.exe" --reset-password }
    '3' { $Update = $true }
    '4' {
      Stop-Qoqoro
      try {
        $file = Join-Path ([Environment]::GetFolderPath('Desktop')) ('QOQORO backup ' + (Get-Date -Format 'yyyy-MM-dd HHmm') + '.zip')
        Compress-Archive -Path $Data -DestinationPath $file
        Write-Host "Saved: $file. It holds your notes and your account: keep it safe."
      } finally { Start-Qoqoro }
    }
    '5' { $Again = $true }
    '6' { $Uninstall = $true }
  }
  if (-not $Update -and -not $Uninstall -and -not $Again) { exit 0 }
}
if ($Uninstall) {
  if (-not $Yes -and -not (Agree "Take QOQORO Server away from this computer? Your notes in $Data stay.")) { Write-Host 'Nothing was changed.'; exit 0 }
  Stop-Qoqoro
  foreach ($name in 'QOQORO Server', 'QOQORO Server nginx') { Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue }
  Get-NetFirewallRule -DisplayName 'QOQORO Server' -ErrorAction SilentlyContinue | Remove-NetFirewallRule
  foreach ($shortcut in 'QOQORO Server.url', 'Look after QOQORO Server.lnk') { Remove-Item (Join-Path $env:ProgramData "Microsoft\Windows\Start Menu\Programs\$shortcut") -ErrorAction SilentlyContinue }
  Remove-Item (Join-Path $env:ProgramFiles 'QOQORO Server') -Recurse -Force
  Write-Host "QOQORO Server is gone. Your notes are still in $Data."
  exit 0
}

if ($Again) {
  if (-not (Test-Path "$Program\qoqoro-web.exe")) { Stop-Here 'QOQORO Server is not installed here.' }
  if ($Yes -and -not $For) { Stop-Here '-Again -Yes needs an answer too: -For network, internet or this-computer. Nothing was changed.' }
  $OnlyNginx = $true
}

# -- what the last installation was told; an update asks nothing again --
$kept = if (Test-Path $Answers) { Get-Content $Answers -Raw | ConvertFrom-Json } else { $null }
if ($kept) {
  if (-not $Again) {
    if (-not $For) { $For = $kept.For }
    if (-not $Domain) { $Domain = $kept.Domain }
    if (-not $CertFile) { $CertFile = $kept.CertFile; $KeyFile = $kept.KeyFile }
  }
  if (-not $Port) { $Port = [int]$kept.Port }
}
$Here = $PSScriptRoot
if ($Update -or (-not $OnlyNginx -and -not (Test-Path "$Here\qoqoro-web.exe"))) { $Here = Fetch-Package; $Yes = $Yes -or $Update }
if (-not $OnlyNginx) {
  $version = & "$Here\qoqoro-web.exe" --version
  if (Test-Path "$Program\qoqoro-web.exe") { Step "$version, over the one that is here" } else { Step $version }
}

# -- who may open it --
if (-not $For) {
  if ($Domain) { $For = 'internet' } elseif ($Yes) { $For = 'network' } else {
    Write-Host ''
    Write-Host 'Who should be able to open QOQORO?'
    Write-Host '  1) Devices on my home or office network (phones, tablets, other computers)'
    Write-Host '  2) Me, from anywhere: at a domain name of mine, encrypted (https, with a certificate I have)'
    Write-Host '  3) Only this computer'
    switch (Ask 'Your choice' '1') { '1' { $For = 'network' } '2' { $For = 'internet' } '3' { $For = 'this-computer' } default { Stop-Here 'Please answer 1, 2 or 3.' } }
  }
}
if ($OnlyNginx -and -not $Again -and $For -eq 'this-computer') { Stop-Here 'nginx is for other devices: choose network or internet.' }
if ($For -eq 'internet') {
  if (-not $Domain -and -not $Yes) { $Domain = Ask 'The domain name, e.g. notes.example.org' "$($kept.Domain)" }
  $Domain = ($Domain -replace '^https?://', '' -replace '/.*$', '').ToLowerInvariant()
  if ($Domain -notmatch '^([a-z0-9]([a-z0-9-]*[a-z0-9])?\.)+[a-z][a-z0-9-]*[a-z0-9]$') { Stop-Here "That is not a domain name: '$Domain'" }
  if (-not $CertFile -and -not $Yes) {
    Write-Host 'https needs a certificate for that name: two PEM files. How to get one for free is in docs/server.md on GitHub.'
    $same = $kept -and $kept.Domain -eq $Domain
    $CertFile = "$(Ask 'The certificate file (fullchain.pem)' $(if ($same) { $kept.CertFile } else { '' }))".Trim('"'); $KeyFile = "$(Ask 'Its key file (privkey.pem)' $(if ($same) { $kept.KeyFile } else { '' }))".Trim('"')
  }
  if (-not ($CertFile -and $KeyFile -and (Test-Path $CertFile) -and (Test-Path $KeyFile))) { Stop-Here 'https needs a certificate: -CertFile and -KeyFile, two PEM files that exist. Nothing was changed.' }
  foreach ($wanted in 80, 443) {
    $other = Taken-By $wanted
    if ($other) {
      $hint = if ($other.Id -eq 4) { 'That is Windows'' own web server IIS or something that uses it. To stop IIS: Stop-Service W3SVC; Set-Service W3SVC -StartupType Disabled' } else { 'Stop that program first.' }
      Stop-Here "Port $wanted, which https needs, is taken by $($other.ProcessName). $hint Nothing was changed."
    }
  }
}

if (-not $Again) { Stop-Qoqoro }   # -Again: QOQORO goes on, and nginx until its new settings are known to be good
New-Item -ItemType Directory -Force $Root, $Data | Out-Null
# Notes, account and settings: for the system, administrators and the account the server runs as; nobody else.
# The folder says who; everything in it follows the folder.
& icacls.exe $Root /inheritance:r /grant:r '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-19:(OI)(CI)M' /C /Q | Out-Null
& icacls.exe "$Root\*" /reset /T /C /Q | Out-Null

# -- the program --
if (-not $OnlyNginx) {
  Step "The program: $Program"
  New-Item -ItemType Directory -Force $Program | Out-Null
  & robocopy.exe $Here $Program /MIR /XD "$Program\nginx" /NFL /NDL /NJH /NJS /NP /R:5 /W:1 | Out-Null
  if ($LASTEXITCODE -ge 8) { Stop-Here 'The program could not be copied. Is another copy open?' }
  if (-not (Test-Path $Settings)) {
    Set-Content $Settings -Encoding ASCII -Value @('# Settings of QOQORO Server. After a change, start it again (Look after QOQORO Server, 1).', 'QNOTE_HOST=127.0.0.1', "QNOTE_PORT=$AppPort", "QNOTE_DATA_DIR=$Data", "QOQORO_LOG=$Root\qoqoro.log", '# en or ja: the sample notes of a new vault', "QOQORO_LANGUAGE=$Language")
  }
  Register-Program 'QOQORO Server' "$Program\qoqoro-web.exe" "--settings `"$Settings`"" $Data 'QOQORO Server: notes, slides, diagrams and PDFs for your own devices'

  $account = $false
  if (Test-Path "$Data\settings.json") { $account = [bool]((Get-Content "$Data\settings.json" -Raw | ConvertFrom-Json).username) }
  if (-not $account) {
    $env:QNOTE_DATA_DIR = $Data; $env:QOQORO_LANGUAGE = $Language
    if ($PasswordFile) {
      Step 'Your account'
      $name = if ($Username) { $Username } else { 'admin' }
      Get-Content $PasswordFile -TotalCount 1 -Encoding UTF8 | & "$Program\qoqoro-web.exe" --create-admin --username $name --password-stdin
      if ($LASTEXITCODE -ne 0) { Stop-Here 'The account was not made.' }
    } elseif (-not $Yes) {
      Step 'Your account'
      Write-Host 'You sign in with it on every device.'
      if ($Username) { & "$Program\qoqoro-web.exe" --create-admin --username $Username } else { & "$Program\qoqoro-web.exe" --create-admin }
      if ($LASTEXITCODE -ne 0) { Stop-Here 'The account was not made.' }
    }
  }
  Start-ScheduledTask -TaskName 'QOQORO Server'
  $up = $false
  for ($i = 0; $i -lt 60 -and -not $up; $i++) { $up = Answering "http://127.0.0.1:$AppPort/api/session"; if (-not $up) { Start-Sleep -Milliseconds 300 } }
  if (-not $up) { if (Test-Path "$Root\qoqoro.log") { Get-Content "$Root\qoqoro.log" -Tail 20 }; Stop-Here 'QOQORO was installed but does not answer. The lines above say why.' }
}

# -- nginx in front of it --
$address = "http://localhost:$AppPort"
if ($For -eq 'this-computer') {
  Stop-Qoqoro -NginxOnly
  Unregister-ScheduledTask -TaskName 'QOQORO Server nginx' -Confirm:$false -ErrorAction SilentlyContinue
  Open-Door $For
} else {
  Step 'nginx'
  $exe = "$Program\nginx\nginx.exe"
  $wanted = $KnownNginx
  try {
    $page = (Invoke-WebRequest 'https://nginx.org/en/download.html' -UseBasicParsing -TimeoutSec 20).Content
    if ($page -match '(?s)Stable version.*?nginx/Windows-([0-9]+\.[0-9]+\.[0-9]+)') { $wanted = $Matches[1] }
  } catch { }
  $present = if (Test-Path "$Program\nginx\version.txt") { (Get-Content "$Program\nginx\version.txt" -Raw).Trim() } else { '' }
  if ($present -ne $wanted -or -not (Test-Path $exe)) {
    $work = Join-Path $env:TEMP ('qoqoro-nginx-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory $work | Out-Null
    try { Invoke-WebRequest "https://nginx.org/download/nginx-$wanted.zip" -OutFile "$work\nginx.zip" -UseBasicParsing } catch { if (-not (Test-Path $exe)) { Stop-Here 'nginx could not be downloaded from nginx.org. Is this computer online?' } }
    if ($wanted -eq $KnownNginx -and (Test-Path "$work\nginx.zip") -and (Get-FileHash "$work\nginx.zip" -Algorithm SHA256).Hash -ne $KnownNginxSha256) { Stop-Here 'The download of nginx is damaged. Nothing more was changed.' }
    if (Test-Path "$work\nginx.zip") {
      Expand-Archive "$work\nginx.zip" $work
      New-Item -ItemType Directory -Force "$Program\nginx" | Out-Null
      Copy-Item "$work\nginx-$wanted\nginx.exe" $exe -Force
      Copy-Item "$work\nginx-$wanted\conf\mime.types" "$Program\nginx\mime.types" -Force
      Set-Content "$Program\nginx\version.txt" $wanted -Encoding ASCII
    }
  }
  New-Item -ItemType Directory -Force "$NginxHome\conf", "$NginxHome\logs", "$NginxHome\temp" | Out-Null
  Copy-Item "$Program\nginx\mime.types" "$NginxHome\conf\mime.types" -Force
  if (Test-Path "$NginxHome\conf\nginx.conf") { New-Item -ItemType Directory -Force "$NginxHome\conf.before" | Out-Null; Copy-Item "$NginxHome\conf\*" "$NginxHome\conf.before" -Force }
  if ($For -eq 'network' -and -not $Port) { $Port = if (Taken-By 80) { 8750 } else { 80 } }
  $rules = @"
        client_max_body_size 512m;
        gzip on;
        gzip_vary on;
        gzip_min_length 1024;
        gzip_types text/css text/plain text/javascript application/javascript application/json application/xml image/svg+xml;
        add_header X-Content-Type-Options nosniff always;

        proxy_http_version 1.1;
        proxy_set_header Connection "";
        proxy_set_header Host `$http_host;
        proxy_set_header X-Real-IP `$remote_addr;
        proxy_set_header X-Forwarded-For `$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto `$scheme;
        proxy_read_timeout 200s;

        # Signing in: small requests, and not many of them from one address.
        location ~ ^/api/(login|setup)`$ {
            limit_req zone=qoqoro_signin burst=10 nodelay;
            limit_req_status 429;
            client_max_body_size 16k;
            gzip off;
            proxy_pass http://127.0.0.1:$AppPort;
        }
        location = /api/session {
            gzip off;
            proxy_pass http://127.0.0.1:$AppPort;
        }
        location / {
            proxy_pass http://127.0.0.1:$AppPort;
        }
"@
  if ($For -eq 'network') {
    $server = "    server {`n        listen $Port default_server;`n        server_name _;`n$rules`n    }"
    $address = if ($Port -eq 80) { "http://$(Address)" } else { "http://$(Address):$Port" }
  } else {
    Copy-Item $CertFile "$NginxHome\conf\certificate.pem" -Force; Copy-Item $KeyFile "$NginxHome\conf\key.pem" -Force
    $server = "    server {`n        listen 80;`n        server_name $Domain;`n        return 301 https://`$host`$request_uri;`n    }`n    server {`n        listen 443 ssl;`n        http2 on;`n        server_name $Domain;`n        ssl_certificate certificate.pem;`n        ssl_certificate_key key.pem;`n        ssl_protocols TLSv1.2 TLSv1.3;`n        add_header Strict-Transport-Security `"max-age=31536000`" always;`n$rules`n    }"
    $address = "https://$Domain"
  }
  $conf = "# Written by QOQORO Server's installer, and written again by an update.`nworker_processes 1;`nevents { worker_connections 1024; }`nhttp {`n    include mime.types;`n    default_type application/octet-stream;`n    server_tokens off;`n    access_log off;`n    limit_req_zone `$binary_remote_addr zone=qoqoro_signin:1m rate=30r/m;`n$server`n}`n"
  [IO.File]::WriteAllText("$NginxHome\conf\nginx.conf", $conf.Replace("`r`n", "`n"), (New-Object System.Text.UTF8Encoding $false))
  $prefix = ($NginxHome -replace '\\', '/') + '/'
  $ErrorActionPreference = 'Continue'
  $said = & $exe -p $prefix -t 2>&1 | ForEach-Object { "$_" } | Out-String
  $fine = $LASTEXITCODE -eq 0
  $ErrorActionPreference = 'Stop'
  if (-not $fine) { Write-Host $said; Give-Back; Stop-Here 'nginx does not accept its settings; the lines above say why.' }
  Stop-Qoqoro -NginxOnly
  Register-Program 'QOQORO Server nginx' $exe "-p `"$prefix`"" $NginxHome 'The web server in front of QOQORO Server'
  Start-ScheduledTask -TaskName 'QOQORO Server nginx'
  Open-Door $For $Port
  $up = $false
  for ($i = 0; $i -lt 40 -and -not $up; $i++) { $up = if ($For -eq 'network') { Answering "http://localhost:$Port/api/session" } else { Listening 443 }; if (-not $up) { Start-Sleep -Milliseconds 300 } }
  if (-not $up) { if (Test-Path "$NginxHome\logs\error.log") { Get-Content "$NginxHome\logs\error.log" -Tail 15 }; Give-Back; Stop-Here 'nginx was started but does not answer. The lines above say why.' }
}

@{ For = $For; Domain = $Domain; CertFile = $CertFile; KeyFile = $KeyFile; Port = $Port; Address = $address } | ConvertTo-Json | Set-Content $Answers -Encoding UTF8
$menu = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs'
if ($Again -or -not $OnlyNginx) {
  Set-Content (Join-Path $menu 'QOQORO Server.url') -Encoding ASCII -Value @('[InternetShortcut]', "URL=$address", "IconFile=$Program\qoqoro-web.exe", 'IconIndex=0')
}
if (-not $OnlyNginx) {
  $shell = New-Object -ComObject WScript.Shell
  $link = $shell.CreateShortcut((Join-Path $menu 'Look after QOQORO Server.lnk'))
  $link.TargetPath = "$Program\Install QOQORO Server.bat"; $link.Arguments = '-Manage'; $link.WorkingDirectory = $Program; $link.IconLocation = "$Program\qoqoro-web.exe,0"
  $link.Save()
}

Step "Done. QOQORO is at $address"
if (-not $OnlyNginx) {
  if (Test-Path "$Data\setup-code.txt") {
    $code = (Get-Content "$Data\setup-code.txt" -Raw).Trim()
    Write-Host "The first time it asks for a username, a password and this setup code: $code"
    Write-Host "Directly: $address/setup.html#code=$code"
  }
  Write-Host "Your notes: $Data"
  Write-Host 'Later: Start menu, Look after QOQORO Server (new password, update, backup, address, uninstall)'
}
