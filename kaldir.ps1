#Requires -RunAsAdministrator
# KO Sanal Pil - Kaldırma

$ErrorActionPreference = 'Continue'
$HwId = '{6B34C467-CE1F-4c0d-A3E4-F98A5718A9D6}\SimBatt'
function Yaz($m, $c = 'White') { Write-Host $m -ForegroundColor $c }

Yaz '=== KO Sanal Pil Kaldırma ===' Cyan

# 1) Sanal pil cihazlarını sil
$cihazlar = Get-PnpDevice -Class Battery -ErrorAction SilentlyContinue |
            Where-Object { $_.HardwareID -contains $HwId }
foreach ($c in $cihazlar) {
    Yaz "Cihaz siliniyor: $($c.InstanceId)"
    & pnputil.exe /remove-device "$($c.InstanceId)" | Out-Null
}

# 2) Sürücüyü sürücü deposundan sil
$suruculer = Get-WindowsDriver -Online -ErrorAction SilentlyContinue |
             Where-Object { $_.OriginalFileName -like '*\simbatt.inf' }
foreach ($d in $suruculer) {
    Yaz "Sürücü siliniyor: $($d.Driver)"
    & pnputil.exe /delete-driver $d.Driver /uninstall /force | Out-Null
}

# 3) Test sertifikasını kaldır
foreach ($store in 'Root', 'TrustedPublisher') {
    Get-ChildItem "Cert:\LocalMachine\$store" |
        Where-Object { $_.Subject -eq 'CN=KO Sanal Pil Test' } |
        Remove-Item -ErrorAction SilentlyContinue
}

# 4) Test modunu kapat (isteğe bağlı)
$c = Read-Host 'Windows test modu da kapatılsın mı? (E/H)'
if ($c -match '^[EeYy]') {
    & bcdedit.exe /set testsigning off | Out-Null
    Yaz 'Test modu bir sonraki yeniden başlatmada kapanacak. Secure Boot''u BIOS''tan tekrar açabilirsiniz.' Green
}

Yaz 'Kaldırma tamamlandı.' Green
