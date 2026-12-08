$ErrorActionPreference = "Continue"
$HERE = Split-Path -Parent $MyInvocation.MyCommand.Path
$ADB  = Join-Path $HERE "platform-tools\adb.exe"
$G    = Join-Path $HERE "gnirehtet\gnirehtet-rust-win64\gnirehtet.exe"
$env:TMP = Join-Path $HERE "tmp"; $env:TEMP = $env:TMP
New-Item -ItemType Directory -Force -Path $env:TEMP | Out-Null
$env:ADB_TRACE = ""; $env:ADB_LOG_PATH = Join-Path $env:TEMP "adb.log"

Write-Host ""
Write-Host "  Gnirehtet 隧道测速" -ForegroundColor Cyan
Write-Host "  ------------------" -ForegroundColor DarkGray

& $ADB kill-server 2>$null | Out-Null
& $ADB start-server 2>$null | Out-Null
if (((& $ADB get-state 2>$null) -join "") -notmatch "device") {
    Write-Host "  [X] 手机没连上（adb 看不到设备）" -ForegroundColor Red
    exit 1
}

$startedRelay = $false
if (-not (netstat -ano | Select-String ":31416\s+.*LISTENING")) {
    Start-Process -FilePath $G -ArgumentList "relay" -WindowStyle Hidden | Out-Null
    $startedRelay = $true
    Start-Sleep -Seconds 2
}
& $ADB reverse localabstract:gnirehtet tcp:31416 2>$null | Out-Null

if (-not ((& $ADB shell "ip -o addr show tun0 2>/dev/null") -join "")) {
    $dns = ((& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $HERE "getdns.ps1") 2>$null) -join "").Trim()
    if (-not $dns) { $dns = "223.5.5.5,119.29.29.29" }
    Write-Host "  [.] 正在启动隧道（DNS: $dns）"
    & $ADB shell am start -a com.genymobile.gnirehtet.START -n com.genymobile.gnirehtet/.GnirehtetActivity --esa dnsServers "$dns" 2>$null | Out-Null
    Start-Sleep -Seconds 5
}
if (-not ((& $ADB shell "ip -o addr show tun0 2>/dev/null") -join "")) {
    Write-Host "  [X] 隧道没起来，请先跑 启动共享.cmd" -ForegroundColor Red
    exit 1
}

$sites = @(
    @{ n = "腾讯云";   u = "https://mirrors.cloud.tencent.com/ubuntu/ls-lR.gz" },
    @{ n = "华为云";   u = "https://mirrors.huaweicloud.com/ubuntu/ls-lR.gz" },
    @{ n = "清华TUNA"; u = "https://mirrors.tuna.tsinghua.edu.cn/ubuntu/ls-lR.gz" }
)
Write-Host ""
foreach ($s in $sites) {
    $raw = ((& $ADB shell "curl -s -4 -o /dev/null --max-time 8 -w '%{speed_download} %{size_download}' '$($s.u)'" 2>$null) -join "").Trim()
    $p = $raw -split "\s+"
    if ($p.Count -ge 2 -and [double]$p[0] -gt 0) {
        Write-Host ("  {0,-9} {1,7:N1} Mbps   ({2:N2} MB)" -f $s.n, ([double]$p[0] * 8 / 1e6), ([double]$p[1] / 1MB)) -ForegroundColor Green
    } else {
        Write-Host ("  {0,-9} 失败（该源走不通或无响应）" -f $s.n) -ForegroundColor DarkYellow
    }
}

$u = "https://mirrors.cloud.tencent.com/ubuntu/ls-lR.gz"
$dual = ((& $ADB shell "curl -s -4 -o /dev/null --max-time 8 -w '%{speed_download} ' '$u' & curl -s -4 -o /dev/null --max-time 8 -w '%{speed_download}' '$u' & wait" 2>$null) -join "")
$nums = [regex]::Matches($dual, "\d{4,}") | ForEach-Object { [double]$_.Value }
if ($nums.Count -ge 2) {
    $sum = $nums[0] + $nums[1]
    Write-Host ("  双流并发  {0,7:N1} Mbps   (能叠加 = 单流受源站限速，不是隧道上限)" -f ($sum * 8 / 1e6)) -ForegroundColor Green
}

Write-Host ""
if ($startedRelay) {
    & $ADB shell am start -a com.genymobile.gnirehtet.STOP -n com.genymobile.gnirehtet/.GnirehtetActivity 2>$null | Out-Null
    Get-Process gnirehtet -ErrorAction SilentlyContinue | Stop-Process -Force
    & $ADB kill-server 2>$null | Out-Null
    Write-Host "  测速结束，本次临时隧道已关闭。要上网请运行 启动共享.cmd" -ForegroundColor DarkGray
} else {
    Write-Host "  测速结束，隧道保持连接。" -ForegroundColor DarkGray
}