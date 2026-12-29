<#
Windows paketini gerçek pencereleriyle dener: açar, düğmelere basar, yazar,
kaydeder, kapatır ve her adımda ekranın resmini çeker. Beklenen olmazsa 1 ile
biter. GitHub'daki Windows makinesinde çalışır (.github/workflows/windows.yml).

DİKKAT: %APPDATA%\MoonStar Retro klasörünü siler. Programı kullandığın
bilgisayarda çalıştırma; bu yüzden GitHub dışında -Zorla ister.
#>
param(
  [Parameter(Mandatory)][string]$Program,
  [string]$Cikti = "ekran",
  [switch]$Zorla
)
$ErrorActionPreference = "Stop"
if (-not $env:GITHUB_ACTIONS -and -not $Zorla) { throw "Kayıtlı ayarları siler; gerçekten istiyorsan -Zorla ekle." }

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
public static class Win {
  public struct Rect { public int Sol, Ust, Sag, Alt; }
  public struct Nokta { public int X, Y; }
  delegate bool Gez(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(Gez g, IntPtr l);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out Rect r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref Nokta n);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint x, uint y, uint d, UIntPtr e);
  [DllImport("user32.dll")] static extern void keybd_event(byte vk, byte kod, uint f, UIntPtr e);
  [DllImport("user32.dll")] static extern uint MapVirtualKeyW(uint kod, uint tur);
  // Gerçek klavye gibi: donanım kodundan; program tuşun yerini oradan bilir.
  public static void Tus(byte kod, bool ek, bool birak) {
    keybd_event((byte)MapVirtualKeyW(kod, 3), kod, (ek ? 1u : 0u) | (birak ? 2u : 0u), UIntPtr.Zero);
  }
  [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr c);
  [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr h);
  [DllImport("user32.dll")] static extern int GetDisplayConfigBufferSizes(uint f, out uint yollar, out uint kipler);
  [DllImport("user32.dll")] static extern int QueryDisplayConfig(uint f, ref uint yollar, byte[] yol, ref uint kipler, byte[] kip, IntPtr t);
  [DllImport("user32.dll")] static extern int DisplayConfigGetDeviceInfo(byte[] b);
  [DllImport("user32.dll")] static extern int DisplayConfigSetDeviceInfo(byte[] b);
  // Ekran ölçeği: 0 = %100, 1 = %125, 2 = %150, 3 = %175. Ayarlar penceresinin
  // kullandığı, belgelenmemiş çağrı (tür -3 okur, -4 yazar).
  public static bool Olcek(int adim) {
    uint yollar, kipler;
    GetDisplayConfigBufferSizes(2, out yollar, out kipler);
    var yol = new byte[yollar * 72]; var kip = new byte[kipler * 64];
    if (QueryDisplayConfig(2, ref yollar, yol, ref kipler, kip, IntPtr.Zero) != 0) return false;
    var oku = new byte[32];
    BitConverter.GetBytes(-3).CopyTo(oku, 0); BitConverter.GetBytes(32).CopyTo(oku, 4); Array.Copy(yol, 0, oku, 8, 12);
    if (DisplayConfigGetDeviceInfo(oku) != 0) return false;
    var yaz = new byte[24];
    BitConverter.GetBytes(-4).CopyTo(yaz, 0); BitConverter.GetBytes(24).CopyTo(yaz, 4); Array.Copy(yol, 0, yaz, 8, 12);
    BitConverter.GetBytes(BitConverter.ToInt32(oku, 20) + adim).CopyTo(yaz, 20);
    return DisplayConfigSetDeviceInfo(yaz) == 0;
  }
  public static List<KeyValuePair<IntPtr, string>> Pencereler(int pid) {
    var sonuc = new List<KeyValuePair<IntPtr, string>>();
    EnumWindows((h, l) => {
      uint p; GetWindowThreadProcessId(h, out p);
      if (p == pid && IsWindowVisible(h)) {
        var s = new StringBuilder(256); GetWindowTextW(h, s, 256);
        if (s.Length > 0) sonuc.Add(new KeyValuePair<IntPtr, string>(h, s.ToString()));
      }
      return true;
    }, IntPtr.Zero);
    return sonuc;
  }
}
"@
[Win]::SetProcessDpiAwarenessContext([IntPtr](-4)) | Out-Null

$ANA = "MoonStar Türkçe Dil Kılavuzu Retro"
$BU_SURUM = "Bu Sürüm Hakkında"
$EDITOR = "MoonStar Türkçe Denetim Editörü"
$script:sira = 0
$script:surec = $null

function Resim([string]$ad) {
  $script:sira++
  $alan = [System.Windows.Forms.SystemInformation]::VirtualScreen
  $resim = New-Object System.Drawing.Bitmap $alan.Width, $alan.Height
  $cizim = [System.Drawing.Graphics]::FromImage($resim)
  $cizim.CopyFromScreen($alan.Location, [System.Drawing.Point]::Empty, $alan.Size)
  $resim.Save((Join-Path $Cikti ("{0:00}-{1}.png" -f $script:sira, $ad)))
  $cizim.Dispose(); $resim.Dispose()
}
function Bul([string]$baslik) {
  foreach ($p in [Win]::Pencereler($script:surec.Id)) { if ($p.Value.StartsWith($baslik)) { return $p.Key } }
  return [IntPtr]::Zero
}
function Kadar([string]$beklenen, [scriptblock]$kosul, [int]$saniye = 20) {
  $son = (Get-Date).AddSeconds($saniye)
  while (-not (& $kosul)) {
    if ((Get-Date) -gt $son) {
      Resim "HATA"
      $acik = if ($script:surec.HasExited) { "program kapanmış, kod $($script:surec.ExitCode)" }
              else { ([Win]::Pencereler($script:surec.Id) | ForEach-Object Value) -join " | " }
      throw "Olmadı: $beklenen (açık pencereler: $acik)"
    }
    Start-Sleep -Milliseconds 100
  }
  Write-Host "tamam: $beklenen"
}
function Acilsin([string]$baslik) {
  Kadar "'$baslik' açıldı" { (Bul $baslik) -ne [IntPtr]::Zero }
  Start-Sleep -Milliseconds 700
  return
}
function Kapansin([string]$baslik) { Kadar "'$baslik' kapandı" { (Bul $baslik) -eq [IntPtr]::Zero } }
function Icerik([string]$baslik) {
  $r = New-Object Win+Rect
  [Win]::GetClientRect((Bul $baslik), [ref]$r) | Out-Null
  return "$($r.Sag)x$($r.Alt)"
}
# (x, y): pencerenin içinde, orijinal piksel. $kat: ekran ölçeğinin tam katı.
function Tikla([string]$baslik, [double]$x, [double]$y, [double]$kat = 1) {
  $h = Bul $baslik
  $r = New-Object Win+Rect; [Win]::GetClientRect($h, [ref]$r) | Out-Null
  $n = New-Object Win+Nokta; $n.X = [int]($x * 2 * $kat); $n.Y = [int]($y * 2 * $kat)
  [Win]::ClientToScreen($h, [ref]$n) | Out-Null
  [Win]::SetForegroundWindow($h) | Out-Null
  [Win]::SetCursorPos($n.X, $n.Y) | Out-Null
  Start-Sleep -Milliseconds 150
  [Win]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero)
  Start-Sleep -Milliseconds 80
  [Win]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
}
$KODLAR = @{ esc = 0x01; enter = 0x1c; ctrl = 0x1d; shift = 0x2a; alt = 0x38; bosluk = 0x39; del = 0x53
  f1 = 0x3b; f3 = 0x3d; f4 = 0x3e; f5 = 0x3f; f6 = 0x40; f7 = 0x41; f8 = 0x42; f9 = 0x43; f10 = 0x44 }
$sira_kodu = 0x10; foreach ($h in "qwertyuiop[]".ToCharArray()) { $KODLAR["$h"] = $sira_kodu++ }
$sira_kodu = 0x1e; foreach ($h in "asdfghjkl;'".ToCharArray()) { $KODLAR["$h"] = $sira_kodu++ }
$sira_kodu = 0x2c; foreach ($h in "zxcvbnm,./".ToCharArray()) { $KODLAR["$h"] = $sira_kodu++ }
# "ctrl+z" gibi. Tuş, ABD klavyesindeki yeriyle adlandırılır.
function Tus([string]$tuslar, [int]$bekle = 400) {
  $parca = $tuslar -split "\+"
  foreach ($p in $parca) { [Win]::Tus($KODLAR[$p], $p -eq "del", $false); Start-Sleep -Milliseconds 20 }
  [array]::Reverse($parca)
  foreach ($p in $parca) { [Win]::Tus($KODLAR[$p], $p -eq "del", $true); Start-Sleep -Milliseconds 20 }
  Start-Sleep -Milliseconds $bekle
}
function Yaz([string]$tuslar) { foreach ($h in $tuslar.ToCharArray()) { Tus "$h" 40 }; Start-Sleep -Milliseconds 900 }
function Kapat([string]$baslik) { [Win]::PostMessageW((Bul $baslik), 0x10, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null }
function Baslat { $script:surec = Start-Process -FilePath $Program -PassThru; $null = $script:surec.Handle }

New-Item -ItemType Directory -Force $Cikti | Out-Null
$Program = (Resolve-Path $Program).Path
$Cikti = (Resolve-Path $Cikti).Path
try { Set-DisplayResolution -Width 1920 -Height 1080 -Force } catch { Write-Host "Ekran büyütülemedi: $_" }
$veri = Join-Path $env:APPDATA "MoonStar Retro"
if (Test-Path $veri) { Remove-Item -Recurse -Force $veri }

# İlk açılış: üstte "Bu Sürüm Hakkında" düğmesi.
Baslat
Acilsin $ANA
Resim "ilk-acilis"
Kadar "ana pencere şeritli boyda" { (Icerik $ANA) -eq "700x558" }
Tikla $ANA 175 21
Acilsin $BU_SURUM
Resim "bu-surum"
Kadar "ana pencere bu arada bekliyor" { -not [Win]::IsWindowEnabled((Bul $ANA)) }
Tus "esc"
Kapansin $BU_SURUM
Kadar "düğme kalktı, ana pencere orijinal boyunda" { (Icerik $ANA) -eq "700x494" -and [Win]::IsWindowEnabled((Bul $ANA)) }
Start-Sleep -Milliseconds 500
Resim "ana-pencere"

# Orijinal düğmeler; editör en sonda.
$dugmeler = @(
  @("Türkçe İngilizce Sözlük", 175, 40), @("Türkçe Eş Anlamlı Sözcükler", 283, 40),
  @("Klavye Seçimi", 67, 94), @("İngilizce Türkçe Sözlük", 175, 94), @("Kelime Oyunu", 283, 94),
  @("MoonStar Hakkında", 60, 180)
)
foreach ($d in $dugmeler) {
  Tikla $ANA $d[1] $d[2]
  Acilsin $d[0]
  Resim ($d[0] -replace " ", "-")
  Kapat $d[0]
  Kapansin $d[0]
}

# Editör: yazma, kaydetme, kaydedilmemiş metin sorusu.
Set-Clipboard -Value " "
Tikla $ANA 67 40
Acilsin $EDITOR
Tus "ctrl+a"; Tus "del"
Yaz "deneme"
Yaz "i;['" # programın Türkçe Q klavyesinde ışği
Resim "editor"
$dosya = Join-Path $env:TEMP "moonstar-deneme.txt"
if (Test-Path $dosya) { Remove-Item $dosya }
Tus "alt+f8"
Start-Sleep -Seconds 3
Resim "kaydet"
Set-Clipboard -Value $dosya
Tus "ctrl+a"; Tus "ctrl+v"; Tus "enter"
Kadar "dosya yazıldı" { (Test-Path $dosya) -and (Get-Item $dosya).Length -gt 0 }
Kadar "dosyada denemeışği yazıyor" { [IO.File]::ReadAllText($dosya) -ceq "denemeışği" }
Kadar "başlık dosyanın adı oldu" { (Bul "$EDITOR - [moonstar-deneme.txt]") -ne [IntPtr]::Zero }
Yaz "abc"
Kapat $ANA
Start-Sleep -Seconds 1
Resim "kaydedilsin-mi"
Kadar "sormadan kapanmadı" { -not $script:surec.HasExited -and (Bul $EDITOR) -ne [IntPtr]::Zero }
Tus "esc"
Kadar "vazgeçince açık kaldı" { -not $script:surec.HasExited -and (Bul $EDITOR) -ne [IntPtr]::Zero }
Resim "vazgecince"
Tus "ctrl+z"
Resim "geri-alinca"
Remove-Item $dosya
Tus "alt+f8"
Kadar "Ctrl+Z abc'yi geri aldı" { (Test-Path $dosya) -and [IO.File]::ReadAllText($dosya) -ceq "denemeışği" }

# Eski bir Türkçe dosya (1254 kod sayfası) açma.
[IO.File]::WriteAllBytes("$env:TEMP\eski.txt", [byte[]](0x53, 0xFD, 0x63, 0x61, 0x6B, 0x20, 0xFE, 0x65, 0x68, 0x69, 0x72))
Tus "f10"; Tus "a"
Start-Sleep -Seconds 2
Set-Clipboard -Value "$env:TEMP\eski.txt"
Tus "ctrl+v"; Tus "enter"
Kadar "eski dosya açıldı" { (Bul "$EDITOR - [eski.txt]") -ne [IntPtr]::Zero }
Resim "eski-dosya"
Tus "ctrl+a"; Tus "ctrl+c"
Kadar "eski dosyanın Türkçe harfleri doğru" { (Get-Clipboard -Raw) -ceq "Sıcak şehir" }

# Opsiyonlar > Genel Tanımlar > Font: bilgisayardaki yazı tipleri.
Tikla $EDITOR 165 9
Start-Sleep -Milliseconds 500
Resim "opsiyonlar"
Tus "g"
Resim "genel-tanimlar"
Tikla $EDITOR 157 228
Start-Sleep -Seconds 1
Resim "font"
Tus "esc"; Tus "esc"

# İkinci kez başlatılan program açık olanı öne getirip biter.
$ikinci = Start-Process -FilePath $Program -PassThru; $null = $ikinci.Handle
if (-not $ikinci.WaitForExit(15000)) { Resim "HATA"; throw "İkinci program da açık kaldı" }
Write-Host "tamam: ikinci program açılmadı"

Kapat $EDITOR
Kapansin $EDITOR
Kapat $ANA
Kadar "program kapandı" { $script:surec.HasExited }
if ($script:surec.ExitCode -ne 0) { throw "Program $($script:surec.ExitCode) koduyla kapandı" }

# Sonraki açılış: düğme yok.
Baslat
Acilsin $ANA
Kadar "sonraki açılışta orijinal boy" { (Icerik $ANA) -eq "700x494" }
Resim "sonraki-acilis"
Kapat $ANA
Kadar "program yine kapandı" { $script:surec.HasExited }

# Ekran ölçeği program açıkken de kapalıyken de değişebilir. Resimler hep tam
# katla büyür; o katta ekrana sığmayan pencere bir alt kata iner.
Baslat
Acilsin $ANA
foreach ($o in @(@(1, 120, "700x494"), @(2, 144, "1050x741"), @(3, 168, "1050x741"), @(0, 96, "700x494"))) {
  if (-not [Win]::Olcek($o[0])) { throw "Ekran ölçeği değiştirilemedi" }
  Kadar "açıkken $($o[1]) dpi: ana pencere $($o[2])" { [Win]::GetDpiForWindow((Bul $ANA)) -eq $o[1] -and (Icerik $ANA) -eq $o[2] }
}
Kapat $ANA
Kadar "program kapandı" { $script:surec.HasExited }
foreach ($o in @(@(1, 120, "700x494", 1), @(2, 144, "1050x741", 1.5))) {
  if (-not [Win]::Olcek($o[0])) { throw "Ekran ölçeği değiştirilemedi" }
  Start-Sleep -Seconds 2
  Baslat
  Acilsin $ANA
  Kadar "açılışta $($o[1]) dpi: ana pencere $($o[2])" { [Win]::GetDpiForWindow((Bul $ANA)) -eq $o[1] -and (Icerik $ANA) -eq $o[2] }
  Tikla $ANA 283 94 $o[3]
  Acilsin "Kelime Oyunu"
  Kadar "Kelime Oyunu tam katta" { (Icerik "Kelime Oyunu") -eq "716x868" }
  Resim "olcek-$($o[1])-oyun"
  Kapat "Kelime Oyunu"
  Kapansin "Kelime Oyunu"
  Tikla $ANA 175 94 $o[3]
  Acilsin "İngilizce Türkçe Sözlük"
  Resim "olcek-$($o[1])-sozluk"
  Kapat $ANA
  Kadar "program kapandı" { $script:surec.HasExited }
}
[Win]::Olcek(0) | Out-Null
Write-Host "Hepsi tamam."
