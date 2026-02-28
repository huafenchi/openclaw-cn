# ClawGate Installer Bootstrap v2.9 (pure ASCII)
# Usage: irm https://xiaoclaw.com/install.ps1 -OutFile $env:TEMP\i.ps1; & $env:TEMP\i.ps1
param([string]$Key = "", [string]$Bot = "", [switch]$Yes)
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8; chcp 65001 | Out-Null } catch {}
Write-Host ""
Write-Host "   ====================================" -ForegroundColor Cyan
Write-Host "        C L A W G A T E" -ForegroundColor Cyan
Write-Host "   ====================================" -ForegroundColor Cyan
Write-Host "   Loading installer..." -ForegroundColor Gray
Write-Host ""
try {
    $wc = New-Object System.Net.WebClient
    $wc.Encoding = [System.Text.Encoding]::UTF8
    $script = $wc.DownloadString("https://xiaoclaw.com/install-main.ps1")
    $target = "$env:TEMP\clawgate-main.ps1"
    [System.IO.File]::WriteAllText($target, $script, (New-Object System.Text.UTF8Encoding $true))
    $a = @()
    if ($Key) { $a += "-Key"; $a += $Key }
    if ($Bot) { $a += "-Bot"; $a += $Bot }
    if ($Yes) { $a += "-Yes" }
    & $target @a
} catch {
    Write-Host "  [XX] Download failed: $_" -ForegroundColor Red
    Write-Host "  Try: irm https://xiaoclaw.com/install-main.ps1 -OutFile $env:TEMP\m.ps1; & $env:TEMP\m.ps1" -ForegroundColor Yellow
}
