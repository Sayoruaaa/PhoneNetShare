# 找出本机当前真正能用的 DNS，输出逗号分隔的 IP 列表
# 用途：Gnirehtet 要把手机 DNS 指到"电脑能问到"的服务器，写死 8.8.8.8/223.5.5.5 在校园网里经常不通

$ips = @()
$out = & netsh interface ipv4 show dnsservers 2>$null
foreach ($line in $out) {
    foreach ($m in [regex]::Matches([string]$line, '\b(?:\d{1,3}\.){3}\d{1,3}\b')) {
        $ip = $m.Value
        if ($ip -ne '127.0.0.1' -and $ip -notlike '0.0.0.0' -and $ips -notcontains $ip) {
            $ips += $ip
        }
    }
}

if ($ips.Count -eq 0) {
    $ips = @('223.5.5.5', '119.29.29.29')
}

($ips | Select-Object -First 3) -join ','
