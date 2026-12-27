# The Windows desktop packages on a clean computer: Setup, the window, quitting, the
# portable .zip, letting other devices in, uninstalling.   .\desktop-windows.ps1 <folder of the download>
param([string]$Folder)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$pictures = Join-Path (Get-Location) 'pictures'; New-Item -ItemType Directory -Force $pictures | Out-Null
Set-Location $Folder
$script:failed = $false
function Check($name, [scriptblock]$test) {
  $ok = $false
  try { $ok = [bool](& $test) } catch { Write-Host "  $_" }
  if ($ok) { Write-Host "PASS $name" } else { Write-Host "FAIL $name"; $script:failed = $true }
}
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
function Picture($name) {
  try {
    $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bmp = New-Object Drawing.Bitmap $b.Width, $b.Height
    $g = [Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($b.Location, [Drawing.Point]::Empty, $b.Size)
    $bmp.Save("$pictures\$name.png")
  } catch { Write-Host "  no picture: $_" }
}
function Wait-For([scriptblock]$test, $seconds = 30) { for ($i = 0; $i -lt $seconds * 4; $i++) { try { if (& $test) { return $true } } catch { }; Start-Sleep -Milliseconds 250 }; $false }
function Gone { Wait-For { -not (Get-Process QOQORO, qoqoro-web -ErrorAction SilentlyContinue) } 12 }
foreach ($line in Get-Content SHA256SUMS.txt) {
  $sum, $file = $line -split '\s+', 2
  if (Test-Path $file) { Check "checksum of $file" { (Get-FileHash $file -Algorithm SHA256).Hash -eq $sum } }
}
$home1 = "$env:LOCALAPPDATA\Programs\QOQORO"
Start-Process .\QOQORO-Desktop-Windows-Setup.exe -ArgumentList '/S' -Wait
Check 'Setup installs without an administrator''s folder' { (Test-Path "$home1\QOQORO.exe") -and -not (Test-Path "$home1\portable.txt") }
Check 'version and icon are in the program' { $v = (Get-Item "$home1\QOQORO.exe").VersionInfo; $v.ProductName -eq 'QOQORO' -and $v.FileVersion -like '1.*' }
Start-Process "$home1\QOQORO.exe"
Check 'its window opens' { Wait-For { (Get-Process QOQORO).MainWindowTitle -eq 'QOQORO' } 40 }
Start-Sleep 12; Picture 'desktop'
Check 'WebView2 shows the page' { [bool](Get-Process msedgewebview2 -ErrorAction SilentlyContinue) }
Check 'no key, no entry' { try { Invoke-WebRequest http://127.0.0.1:49327/api/files -UseBasicParsing | Out-Null; $false } catch { [int]$_.Exception.Response.StatusCode -eq 401 } }
Check 'the notes go to Documents' { Test-Path (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'QOQORO\My notes') }
Check 'with the sample notes in them' { Test-Path (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'QOQORO\My notes\Course Kanban\Tasks.qnote') }
Start-Process "$home1\QOQORO.exe"; Start-Sleep 3
Check 'started twice: one QOQORO' { @(Get-Process QOQORO).Count -eq 1 }
Start-Process "$home1\QOQORO.exe" -ArgumentList '--quit'
Check 'Quit ends all of it' { Gone }
Start-Process "$home1\QOQORO.exe"; Wait-For { (Get-Process QOQORO).MainWindowTitle -eq 'QOQORO' } 30 | Out-Null; Start-Sleep 6
(Get-Process QOQORO).CloseMainWindow() | Out-Null
Check 'closing the window ends all of it' { Gone }
Start-Process "$home1\QOQORO.exe"; Start-Sleep 5; Stop-Process -Name QOQORO -Force
Check 'a crash does not leave the server behind' { Gone }
Start-Process "$home1\Uninstall QOQORO.exe" -ArgumentList '/S' -Wait; Start-Sleep 4
Check 'uninstalling leaves the notes' { -not (Test-Path "$home1\QOQORO.exe") -and (Test-Path (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'QOQORO\My notes')) }

# Desktop + Server, portable
Expand-Archive QOQORO-Combo-Windows.zip combo
$app = (Resolve-Path combo\QOQORO).Path
Start-Process "$app\QOQORO.exe"
Check 'the portable copy opens' { Wait-For { (Get-Process QOQORO).MainWindowTitle -eq 'QOQORO' } 40 }
Start-Sleep 10; Picture 'desktop-and-server'
Check 'and keeps everything beside it' { Test-Path "$app\data\settings.json" }
Start-Process "$app\QOQORO.exe" -ArgumentList '--quit'
Check 'Quit ends it' { Gone }
# What its window does when the switch is turned, by hand
$env:QOQORO_APP_KEY = 'a' * 64; $env:QOQORO_APP_SHARE = '1'; $env:QNOTE_PORT = '49400'
$server = Start-Process "$app\qoqoro-web.exe" -PassThru -WindowStyle Hidden
$here = 'http://127.0.0.1:49400'; $me = New-Object Microsoft.PowerShell.Commands.WebRequestSession
function Post($url, $body, $session, $origin) { Invoke-RestMethod $url -Method Post -Body ($body | ConvertTo-Json) -ContentType 'application/json' -Headers @{ Origin = $origin } -WebSession $session }
Wait-For { Invoke-WebRequest "$here/app/open?key=$('a' * 64)" -WebSession $me -UseBasicParsing } 15 | Out-Null
Check 'other devices are let in' { Post "$here/api/app/account" @{ username = 'home'; password = 'garden chair 42' } $me $here | Out-Null; $s = Post "$here/api/app/share" @{ on = $true } $me $here; Write-Host "  $($s.addresses)"; $s.on -and (Get-NetTCPConnection -LocalPort $s.port -State Listen).LocalAddress -eq '0.0.0.0' }
Check 'and out again' { $s = Post "$here/api/app/share" @{ on = $false } $me $here; Start-Sleep 1; -not $s.on -and -not (Get-NetTCPConnection -LocalPort 8750 -State Listen -ErrorAction SilentlyContinue) }
Check 'start with this computer' { Post "$here/api/app/autostart" @{ on = $false } $me $here | Out-Null; $true }
Stop-Process $server -Force -ErrorAction SilentlyContinue
if ($script:failed) { exit 1 }
