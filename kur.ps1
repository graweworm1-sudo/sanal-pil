#Requires -RunAsAdministrator
# KO Sanal Pil - Kurulum
# Windows 10'a Microsoft "Simulated Battery" sürücüsünü kurar.
# Pil kurulduğunda "prizde, %100 dolu" olarak görünür.
# İki aşamalıdır: 1) test modu açılır + yeniden başlatma, 2) sürücü kurulur.

$ErrorActionPreference = 'Stop'
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$HwId = '{6B34C467-CE1F-4c0d-A3E4-F98A5718A9D6}\SimBatt'
$Inf  = Join-Path $Here 'surucu\simbatt.inf'
$Cer  = Join-Path $Here 'surucu\KOSanalPil.cer'

function Yaz($m, $c = 'White') { Write-Host $m -ForegroundColor $c }

Yaz '=== KO Sanal Pil Kurulumu ===' Cyan

# --- Ön kontroller ---------------------------------------------------------
$build = [int](Get-CimInstance Win32_OperatingSystem).BuildNumber
if ($build -lt 16299) { throw "Windows 10 sürümü çok eski (build $build). En az 1709 gerekli." }
if (-not [Environment]::Is64BitOperatingSystem) { throw 'Sadece 64 bit Windows destekleniyor.' }
foreach ($f in @($Inf, $Cer, (Join-Path $Here 'surucu\simbatt.sys'), (Join-Path $Here 'surucu\simbatt.cat'))) {
    if (-not (Test-Path $f)) { throw "Eksik dosya: $f  (GitHub'dan indirdiğiniz paketin tamamını açtığınızdan emin olun)" }
}

# Zaten kurulu mu?
$mevcut = Get-PnpDevice -Class Battery -ErrorAction SilentlyContinue |
          Where-Object { $_.HardwareID -contains $HwId }
if ($mevcut) {
    Yaz 'Sanal pil zaten kurulu:' Green
    $mevcut | Format-Table FriendlyName, Status, InstanceId -AutoSize
    exit 0
}

# --- Aşama 1: Test imzalama modu ------------------------------------------
$startOpts = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control').SystemStartOptions
$testModuAcik = $startOpts -match 'TESTSIGNING'

if (-not $testModuAcik) {
    Yaz 'Aşama 1/2: Windows test imzalama modu açılacak.' Yellow

    $sb = $false
    try { $sb = Confirm-SecureBootUEFI } catch { $sb = $false }
    if ($sb) {
        Yaz ''
        Yaz 'Secure Boot AÇIK. Önce BIOS''tan kapatmanız gerekiyor:' Red
        Yaz '  1) Bilgisayarı yeniden başlatın, açılışta F2 / DEL tuşuna basın.'
        Yaz '  2) Security veya Boot menüsünde "Secure Boot" seçeneğini Disabled yapın.'
        Yaz '  3) Kaydedip çıkın (genelde F10), sonra bu dosyayı tekrar çalıştırın.'
        exit 2
    }

    # BitLocker / Cihaz Şifrelemesi açıksa, boot ayarı değişince kurtarma anahtarı
    # sorabilir. Bir sonraki açılış için korumayı geçici olarak askıya alıyoruz.
    try {
        $bl = Get-BitLockerVolume -MountPoint $env:SystemDrive -ErrorAction Stop
        if ($bl.ProtectionStatus -eq 'On') {
            Yaz 'BitLocker açık, bir sonraki yeniden başlatma için askıya alınıyor...' Yellow
            Suspend-BitLocker -MountPoint $env:SystemDrive -RebootCount 1 | Out-Null
        }
    } catch {
        $ErrorActionPreference = 'Continue'
        try { & manage-bde.exe -protectors -disable $env:SystemDrive -RebootCount 1 *> $null } catch { }
        $ErrorActionPreference = 'Stop'
    }

    & bcdedit.exe /set testsigning on
    if ($LASTEXITCODE -ne 0) { throw 'bcdedit test modunu açamadı. Secure Boot kapalı mı kontrol edin.' }

    Yaz ''
    Yaz 'Test modu açıldı. Bilgisayarı YENİDEN BAŞLATIN ve Kur.bat''ı tekrar çalıştırın.' Green
    Yaz '(Masaüstünün sağ altında "Test Modu" yazısı görünecek, bu normaldir.)'
    $c = Read-Host 'Şimdi yeniden başlatılsın mı? (E/H)'
    if ($c -match '^[EeYy]') { Restart-Computer -Force }
    exit 0
}

# --- Aşama 2: Sertifika + sürücü -------------------------------------------
Yaz 'Aşama 2/2: Sürücü kuruluyor...' Yellow

# Paketle gelen test sertifikasını güvenilir yap (sürücü onay penceresi çıkmasın)
foreach ($store in 'Root', 'TrustedPublisher') {
    Import-Certificate -FilePath $Cer -CertStoreLocation "Cert:\LocalMachine\$store" | Out-Null
}

Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;

public static class KoDevInstaller {
    [StructLayout(LayoutKind.Sequential)]
    public struct SP_DEVINFO_DATA { public int cbSize; public Guid ClassGuid; public int DevInst; public IntPtr Reserved; }

    [DllImport("setupapi.dll", SetLastError = true)]
    static extern IntPtr SetupDiCreateDeviceInfoList(ref Guid ClassGuid, IntPtr hwndParent);
    [DllImport("setupapi.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern bool SetupDiCreateDeviceInfoW(IntPtr set, string DeviceName, ref Guid ClassGuid,
        string DeviceDescription, IntPtr hwndParent, int CreationFlags, ref SP_DEVINFO_DATA data);
    [DllImport("setupapi.dll", SetLastError = true)]
    static extern bool SetupDiSetDeviceRegistryPropertyW(IntPtr set, ref SP_DEVINFO_DATA data,
        int Property, byte[] buf, int size);
    [DllImport("setupapi.dll", SetLastError = true)]
    static extern bool SetupDiCallClassInstaller(int DifCode, IntPtr set, ref SP_DEVINFO_DATA data);
    [DllImport("setupapi.dll", SetLastError = true)]
    static extern bool SetupDiDestroyDeviceInfoList(IntPtr set);
    [DllImport("newdev.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern bool UpdateDriverForPlugAndPlayDevicesW(IntPtr hwnd, string HardwareId,
        string FullInfPath, int InstallFlags, out bool RebootRequired);

    const int DICD_GENERATE_ID = 1, SPDRP_HARDWAREID = 1, DIF_REGISTERDEVICE = 0x19, DIF_REMOVE = 5, INSTALLFLAG_FORCE = 1;

    // devcon install ile aynı mantık: kök (ROOT) altında sanal cihaz oluştur, sürücüyü bağla.
    public static bool Install(string infPath, string hwid) {
        Guid cls = new Guid("72631e54-78a4-11d0-bcf7-00aa00b7b32a"); // Battery sınıfı
        IntPtr set = SetupDiCreateDeviceInfoList(ref cls, IntPtr.Zero);
        if (set == new IntPtr(-1)) throw new Win32Exception();
        SP_DEVINFO_DATA d = new SP_DEVINFO_DATA();
        d.cbSize = Marshal.SizeOf(typeof(SP_DEVINFO_DATA));
        bool registered = false;
        try {
            if (!SetupDiCreateDeviceInfoW(set, "Battery", ref cls, null, IntPtr.Zero, DICD_GENERATE_ID, ref d))
                throw new Win32Exception();
            byte[] hw = System.Text.Encoding.Unicode.GetBytes(hwid + "\0\0");
            if (!SetupDiSetDeviceRegistryPropertyW(set, ref d, SPDRP_HARDWAREID, hw, hw.Length))
                throw new Win32Exception();
            if (!SetupDiCallClassInstaller(DIF_REGISTERDEVICE, set, ref d))
                throw new Win32Exception();
            registered = true;
            bool reboot;
            if (!UpdateDriverForPlugAndPlayDevicesW(IntPtr.Zero, hwid, infPath, INSTALLFLAG_FORCE, out reboot))
                throw new Win32Exception();
            return reboot;
        } catch {
            if (registered) SetupDiCallClassInstaller(DIF_REMOVE, set, ref d);
            throw;
        } finally {
            SetupDiDestroyDeviceInfoList(set);
        }
    }
}
'@

try {
    $reboot = [KoDevInstaller]::Install((Resolve-Path $Inf).Path, $HwId)
} catch {
    $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }
    Yaz "Sürücü kurulamadı: $($e.Message)" Red
    Yaz 'Test modu açık mı (masaüstünde "Test Modu" yazısı)? Değilse bilgisayarı yeniden başlatın.' Yellow
    exit 1
}

Start-Sleep -Seconds 3
$pil = Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue
if ($pil) {
    Yaz ''
    Yaz 'KURULUM TAMAM. Windows artık pil görüyor:' Green
    $pil | Format-Table Name, EstimatedChargeRemaining, BatteryStatus -AutoSize
    Yaz '(BatteryStatus 2 = prizde. Görev çubuğunda pil simgesi de görünmeli.)'
} else {
    Yaz 'Sürücü kuruldu ama pil henüz görünmüyor. Bilgisayarı yeniden başlatıp Durum.bat ile kontrol edin.' Yellow
}
if ($reboot) { Yaz 'Windows yeniden başlatma istiyor.' Yellow }
