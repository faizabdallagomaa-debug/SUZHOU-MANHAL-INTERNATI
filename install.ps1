# Suzhou Manhal - Quotations program installer (Windows, Microsoft Edge)
$ErrorActionPreference = 'Stop'
$src = Split-Path -Parent $MyInvocation.MyCommand.Path
Write-Host ''
Write-Host '  ===  Suzhou Manhal - Quotations  ===' -ForegroundColor Cyan
Write-Host '  Installing...' -ForegroundColor Cyan

# 1) where the program lives: keep the old place if it is already installed (so the saved quotes stay)
$desk = [Environment]::GetFolderPath('Desktop')
$old  = Join-Path $desk 'عروض الأسعار'
if (Test-Path -LiteralPath (Join-Path $old 'Quotations.html')) { $dest = $old } else { $dest = Join-Path $env:LOCALAPPDATA 'ManhalQuotes\app' }
New-Item -ItemType Directory -Force -Path $dest | Out-Null
$appData = Join-Path $env:LOCALAPPDATA 'ManhalQuotes'
New-Item -ItemType Directory -Force -Path $appData | Out-Null
$html = Join-Path $dest 'Quotations.html'
if ((Resolve-Path -LiteralPath (Join-Path $src 'Quotations.html')).Path -ne $html) { Copy-Item -LiteralPath (Join-Path $src 'Quotations.html') -Destination $html -Force }
Copy-Item -LiteralPath (Join-Path $src 'manhal_logo.ico')   -Destination (Join-Path $appData 'manhal_logo.ico') -Force
Copy-Item -LiteralPath (Join-Path $src 'manhal_follow.ico') -Destination (Join-Path $appData 'manhal_follow.ico') -Force
Write-Host "  Program folder: $dest"

# 2) Microsoft Edge
$edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe", "$env:LOCALAPPDATA\Microsoft\Edge\Application\msedge.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $edge) { Write-Host '  Microsoft Edge was not found - please install Edge and run this again.' -ForegroundColor Red; Read-Host '  Press Enter to close'; exit 1 }
$url = ([Uri]$html).AbsoluteUri

# 3) shortcuts (desktop + Start menu): the program and the follow-up center
$sh = New-Object -ComObject WScript.Shell
$start = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
function New-AppShortcut($name, $args2, $icon, $desc) {
  foreach ($dir in @($desk, $start)) {
    $tmp = Join-Path $env:TEMP ('manhal_' + [guid]::NewGuid().ToString('N') + '.lnk')
    $l = $sh.CreateShortcut($tmp); $l.TargetPath = $edge; $l.Arguments = $args2; $l.IconLocation = "$icon,0"
    $l.WorkingDirectory = Split-Path $edge; $l.Description = $desc; $l.Save()
    Move-Item -LiteralPath $tmp -Destination (Join-Path $dir ($name + '.lnk')) -Force
  }
}
New-AppShortcut 'عروض الأسعار - سوجو منهل' "--app=$url --window-size=1400,900" (Join-Path $appData 'manhal_logo.ico') 'برنامج عروض الأسعار - سوجو منهل'
New-AppShortcut 'متابعة العملاء - سوجو منهل' "--app=$url#follow --window-size=1300,900" (Join-Path $appData 'manhal_follow.ico') 'متابعة العملاء والتذكير - سوجو منهل'
Write-Host '  Shortcuts created on the Desktop and in the Start menu.'

# 4) daily reminder: open the follow-up center every day at 9:00 AM
try {
  $act = New-ScheduledTaskAction -Execute $edge -Argument "--app=$url#follow --window-size=1300,900"
  $trg = New-ScheduledTaskTrigger -Daily -At 9:00AM
  $set = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
  $pr  = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited
  Register-ScheduledTask -TaskName 'Manhal Follow-up 9AM' -Description 'Suzhou Manhal - open the follow-up center every day at 9 AM' -Action $act -Trigger $trg -Settings $set -Principal $pr -Force | Out-Null
  Write-Host '  Daily follow-up reminder set for 9:00 AM.'
} catch { Write-Host '  (Could not set the 9 AM reminder - the program works without it.)' -ForegroundColor Yellow }

try { Start-Process ie4uinit.exe -ArgumentList '-show' -Wait } catch {}
Write-Host ''
Write-Host '  Done! Opening the program...' -ForegroundColor Green
Start-Process -FilePath $edge -ArgumentList "--app=$url --window-size=1400,900"
Start-Sleep -Seconds 3
