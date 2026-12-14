# KO Sanal Pil - Durum kontrolü
$HwId = '{6B34C467-CE1F-4c0d-A3E4-F98A5718A9D6}\SimBatt'
function Yaz($m, $c = 'White') { Write-Host $m -ForegroundColor $c }

Yaz '=== KO Sanal Pil Durumu ===' Cyan

$opts = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control').SystemStartOptions
if ($opts -match 'TESTSIGNING') { Yaz 'Test modu      : AÇIK' Green } else { Yaz 'Test modu      : KAPALI (sürücü çalışmaz)' Red }

$cihaz = Get-PnpDevice -Class Battery -ErrorAction SilentlyContinue | Where-Object { $_.HardwareID -contains $HwId }
if ($cihaz) {
    $renk = if ($cihaz.Status -eq 'OK') { 'Green' } else { 'Red' }
    Yaz "Sanal pil      : KURULU, durum = $($cihaz.Status)" $renk
} else {
    Yaz 'Sanal pil      : KURULU DEĞİL' Red
}

$pil = Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue
if ($pil) {
    foreach ($p in $pil) {
        $durum = if ($p.BatteryStatus -eq 2) { 'prizde' } else { "kod $($p.BatteryStatus)" }
        Yaz "Windows'un gördüğü pil: $($p.Name), %$($p.EstimatedChargeRemaining), $durum" Green
    }
} else {
    Yaz 'Windows hiç pil görmüyor.' Red
}
