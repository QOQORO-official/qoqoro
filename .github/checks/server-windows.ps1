# The Windows server package on a clean computer: checksum, installation, signing in,
# a note, restart, update, https, uninstall.   .\server-windows.ps1 <folder of the download>
param([string]$Folder)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Set-Location $Folder
$script:failed = $false
function Check($name, [scriptblock]$test) {
  $ok = $false
  try { $ok = [bool](& $test) } catch { Write-Host "  $_" }
  if ($ok) { Write-Host "PASS $name" } else { Write-Host "FAIL $name"; $script:failed = $true }
}
$site = 'http://localhost'
function Post($url, $body, $session, $origin = $site) {
  try { $r = Invoke-WebRequest $url -Method Post -Body ($body | ConvertTo-Json) -ContentType 'application/json' -Headers @{ Origin = $origin } -WebSession $session -UseBasicParsing; $r.StatusCode } catch { [int]$_.Exception.Response.StatusCode }
}
$line = (Get-Content SHA256SUMS.txt | Where-Object { $_ -match ' QOQORO-Server-Windows\.zip$' }) -split '\s+'
Check 'the checksum of the release' { (Get-FileHash QOQORO-Server-Windows.zip -Algorithm SHA256).Hash -eq $line[0] }
Expand-Archive QOQORO-Server-Windows.zip .
Set-Content password.txt 'garden chair 42' -Encoding ASCII
$busy = [bool](Get-NetTCPConnection -LocalPort 80 -State Listen -ErrorAction SilentlyContinue)
Write-Host "Port 80 taken before: $busy"
& .\QOQORO-Server\install-server.ps1 -Yes -For network -Username tester -PasswordFile (Resolve-Path password.txt).Path
$kept = Get-Content "$env:ProgramData\QOQORO-Server\install.json" -Raw | ConvertFrom-Json
if ($kept.Port -ne 80) { $site = "http://localhost:$($kept.Port)" }
Write-Host "Site: $site"
$me = New-Object Microsoft.PowerShell.Commands.WebRequestSession
Check 'nginx answers with the sign-in page' { (Invoke-WebRequest "$site/" -UseBasicParsing).Content -match 'login' }
Check 'QOQORO itself is not open to the network' { -not (Get-NetTCPConnection -LocalPort 49327 -State Listen | Where-Object { $_.LocalAddress -ne '127.0.0.1' }) }
Check 'both programs run without rights' { $o = Get-CimInstance Win32_Process -Filter "Name='qoqoro-web.exe' OR Name='nginx.exe'" | ForEach-Object { (Invoke-CimMethod -InputObject $_ -MethodName GetOwner).User }; ($o.Count -ge 2) -and -not ($o | Where-Object { $_ -ne 'LOCAL SERVICE' }) }
Check 'a wrong password is refused' { (Post "$site/api/login" @{ username = 'tester'; password = 'nope' } $me) -eq 401 }
Check 'the right one signs in' { (Post "$site/api/login" @{ username = 'tester'; password = 'garden chair 42' } $me) -eq 200 }
Check 'a request from another site is refused' { (Post "$site/api/fs/create" @{ path = 'X.qnote' } $me 'http://evil.example') -eq 403 }
Check 'a note is made' { (Post "$site/api/fs/create" @{ path = 'First.qnote' } $me) -eq 200 -and (Invoke-WebRequest "$site/api/files" -WebSession $me -UseBasicParsing).Content -match 'First.qnote' }
Check 'a new vault has the sample notes' { (Invoke-WebRequest "$site/api/files" -WebSession $me -UseBasicParsing).Content -match 'Course Kanban/Tasks.qnote' }
Check 'and the plugin that draws their tables is on, the only one' { $p = ((Invoke-WebRequest "$site/api/plugins" -WebSession $me -UseBasicParsing).Content | ConvertFrom-Json).plugins; @($p).Count -eq 1 -and $p[0].id -eq 'com.qoqoro.database-views' -and $p[0].enabled }
$note = "$env:ProgramData\QOQORO-Server\data\Vault\First.qnote"
Check 'the note is where the installer says' { Test-Path $note }
Check 'other users of this computer cannot read it' { -not ((icacls "$env:ProgramData\QOQORO-Server" | Out-String) -match 'BUILTIN\\Users|Everyone|Authenticated Users') }
Check 'the list of plugins comes over https' { $c = (Invoke-WebRequest "$site/api/plugins/catalog" -WebSession $me -UseBasicParsing).Content; Write-Host "  $($c.Substring($c.Length - 90))"; $c -match 'com.qoqoro.hebrew' }
$public = (gh repo view $env:GITHUB_REPOSITORY --json visibility --jq .visibility) -eq 'PUBLIC'
if ($public) { Check 'a plugin is downloaded and installed' { (Post "$site/api/plugins/install" @{ catalog = 'com.qoqoro.hebrew' } $me) -eq 200 } }
else { Write-Host 'SKIP downloading a plugin: the repository is private, its files cannot be fetched without signing in' }
Check 'the firewall lets only the own network in' { $r = Get-NetFirewallRule -DisplayName 'QOQORO Server'; ($r | Get-NetFirewallAddressFilter).RemoteAddress -eq 'LocalSubnet' }
Stop-ScheduledTask 'QOQORO Server'; Get-Process qoqoro-web -ErrorAction SilentlyContinue | Stop-Process -Force; Start-ScheduledTask 'QOQORO Server'
Check 'it comes back after a restart' { for ($i = 0; $i -lt 40; $i++) { try { if ((Invoke-WebRequest "$site/api/session" -UseBasicParsing).Content -match '"setup":false') { return $true } } catch { }; Start-Sleep -Milliseconds 300 }; $false }
& .\QOQORO-Server\install-server.ps1 -Yes
Check 'an update keeps the notes and the account' { (Test-Path $note) -and (Post "$site/api/login" @{ username = 'tester'; password = 'garden chair 42' } $me) -eq 200 }
Check 'its Start menu entries are there' { (Test-Path "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\QOQORO Server.url") -and (Test-Path "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Look after QOQORO Server.lnk") }
# https with a certificate of one's own (made with Git's openssl)
$openssl = 'C:\Program Files\Git\usr\bin\openssl.exe'
if (Test-Path $openssl) {
  $ErrorActionPreference = 'Continue'
  & $openssl req -x509 -newkey rsa:2048 -nodes -keyout key.pem -out cert.pem -days 2 -subj /CN=notes.example.test -addext subjectAltName=DNS:notes.example.test 2>$null
  $ErrorActionPreference = 'Stop'
  Stop-Service W3SVC, WAS -Force -ErrorAction SilentlyContinue; Start-Sleep 2      # IIS has port 80 on GitHub's computers
  & .\QOQORO-Server\install-server.ps1 -Yes -For internet -Domain notes.example.test -CertFile (Resolve-Path cert.pem).Path -KeyFile (Resolve-Path key.pem).Path
  Start-Sleep 2
  Check 'https' { (curl.exe -sS --insecure --resolve notes.example.test:443:127.0.0.1 https://notes.example.test/api/session) -match '"setup":false' }
  # Look after QOQORO Server, Address: first one that cannot work, then back to the own network.
  Set-Content broken.pem 'not a certificate' -Encoding ASCII
  $ps = (Get-Process -Id $PID).Path; $script = (Resolve-Path .\QOQORO-Server\install-server.ps1).Path
  & $ps -NoProfile -ExecutionPolicy Bypass -File $script -Again -Yes -For internet -Domain other.example.test -CertFile (Resolve-Path broken.pem).Path -KeyFile (Resolve-Path key.pem).Path
  Check 'an address that does not work is refused' { $LASTEXITCODE -eq 1 }
  Start-Sleep 2
  Check '...and the old one still answers' { (curl.exe -sS --insecure --resolve notes.example.test:443:127.0.0.1 https://notes.example.test/api/session) -match '"setup":false' }
  & $ps -NoProfile -ExecutionPolicy Bypass -File $script -Again -Yes -For network
  Check 'back to the own network' { (Invoke-WebRequest "$site/api/session" -UseBasicParsing).Content -match '"setup":false' -and (Get-NetFirewallRule -DisplayName 'QOQORO Server' | Get-NetFirewallAddressFilter).RemoteAddress -eq 'LocalSubnet' }
}
Get-Content "$env:ProgramData\QOQORO-Server\qoqoro.log" -Tail 5 -ErrorAction SilentlyContinue
& .\QOQORO-Server\install-server.ps1 -Uninstall -Yes
Check 'uninstalling leaves the notes' { (Test-Path $note) -and -not (Test-Path "$env:ProgramFiles\QOQORO Server") -and -not (Get-Process qoqoro-web -ErrorAction SilentlyContinue) }
if ($script:failed) { exit 1 }
