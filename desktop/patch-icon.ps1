# 给已打包的 exe 写入应用图标（不依赖 electron-builder 的 winCodeSign，避免无符号链接权限时报错）
param(
  [Parameter(Mandatory = $true)][string]$Target
)

Add-Type -AssemblyName System.Drawing

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class IconUpdater {
  [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
  public static extern IntPtr BeginUpdateResource(string pFileName, bool bDeleteExistingResources);
  [DllImport("kernel32.dll", SetLastError = true)]
  public static extern bool UpdateResource(IntPtr hUpdate, IntPtr lpType, IntPtr lpName, ushort wLanguage, byte[] lpData, uint cbData);
  [DllImport("kernel32.dll", SetLastError = true)]
  public static extern bool EndUpdateResource(IntPtr hUpdate, bool fDiscard);
}
"@

$icoPath = Join-Path $PSScriptRoot 'build\icon.ico'
if (!(Test-Path $icoPath)) { throw "找不到图标文件: $icoPath" }

$bytes = [System.IO.File]::ReadAllBytes($icoPath)
$count = [BitConverter]::ToUInt16($bytes, 4)
$entries = @()
for ($i = 0; $i -lt $count; $i++) {
  $o = 6 + 16 * $i
  $entries += [pscustomobject]@{
    Width     = $bytes[$o]
    Height    = $bytes[$o + 1]
    Colors    = $bytes[$o + 2]
    Planes    = [BitConverter]::ToUInt16($bytes, $o + 4)
    BitCount  = [BitConverter]::ToUInt16($bytes, $o + 6)
    Size      = [BitConverter]::ToUInt32($bytes, $o + 8)
    Offset    = [BitConverter]::ToUInt32($bytes, $o + 12)
  }
}

# 构造 GRPICONDIR
$grp = New-Object System.IO.MemoryStream
$gw = New-Object System.IO.BinaryWriter($grp)
$gw.Write([UInt16]0); $gw.Write([UInt16]1); $gw.Write([UInt16]$entries.Count)
for ($i = 0; $i -lt $entries.Count; $i++) {
  $e = $entries[$i]
  $gw.Write([Byte]$e.Width); $gw.Write([Byte]$e.Height)
  $gw.Write([Byte]$e.Colors); $gw.Write([Byte]0)
  $gw.Write([UInt16]$e.Planes); $gw.Write([UInt16]$e.BitCount)
  $gw.Write([UInt32]$e.Size); $gw.Write([UInt16]($i + 1))
}
$gw.Flush()
$grpBytes = $grp.ToArray()
$gw.Close()

$files = Get-ChildItem -Path $Target -ErrorAction Stop
$RT_ICON = [IntPtr]3
$RT_GROUP_ICON = [IntPtr]14
$IDI_APPLICATION = [IntPtr]32512

foreach ($f in $files) {
  if ($f.PSIsContainer) { continue }
  $h = [IconUpdater]::BeginUpdateResource($f.FullName, $false)
  if ($h -eq [IntPtr]::Zero) { Write-Warning ("打开失败: " + $f.Name); continue }
  try {
    for ($i = 0; $i -lt $entries.Count; $i++) {
      $e = $entries[$i]
      $data = New-Object byte[] $e.Size
      [Array]::Copy($bytes, $e.Offset, $data, 0, $e.Size)
      [void][IconUpdater]::UpdateResource($h, $RT_ICON, [IntPtr]($i + 1), 0, $data, [uint32]$e.Size)
    }
    [void][IconUpdater]::UpdateResource($h, $RT_GROUP_ICON, [IntPtr]1, 0, $grpBytes, [uint32]$grpBytes.Length)
    [void][IconUpdater]::UpdateResource($h, $RT_GROUP_ICON, $IDI_APPLICATION, 0, $grpBytes, [uint32]$grpBytes.Length)
    if (![IconUpdater]::EndUpdateResource($h, $false)) { Write-Warning ("写入失败: " + $f.Name) }
    else { Write-Output ("已写入图标: " + $f.Name) }
  } catch {
    [void][IconUpdater]::EndUpdateResource($h, $true)
    Write-Warning ("出错: " + $f.Name + " " + $_.Exception.Message)
  }
}
