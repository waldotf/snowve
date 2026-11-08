param([string]$Scene = "$PSScriptRoot/source/price.png")
# Leader scene and Dawn of Man only. The icon atlases are built by tools/civart/build_civ_art.py (see README.md).
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = [IO.Path]::GetFullPath("$PSScriptRoot/../..")
$out = Join-Path $root 'Mods/Lek Mod/Civilization Art/CallOfDuty'
[IO.Directory]::CreateDirectory($out) | Out-Null
function Write-Dds($bitmap, $path) {
    $stream = [IO.File]::Create($path)
    $writer = New-Object IO.BinaryWriter($stream)
    try {
        $writer.Write([Text.Encoding]::ASCII.GetBytes('DDS '))
        # Uncompressed BGRA8, one surface, no mipmaps.
        foreach ($v in @(124,4111,$bitmap.Height,$bitmap.Width,($bitmap.Width*4),0,0)) { $writer.Write([uint32]$v) }
        1..11 | ForEach-Object { $writer.Write([uint32]0) }
        foreach ($v in @(32,65,0,32,16711680,65280,255)) { $writer.Write([uint32]$v) }
        $writer.Write([uint32]4278190080)
        foreach ($v in @(4096,0,0,0,0)) { $writer.Write([uint32]$v) }
        $rect = New-Object Drawing.Rectangle(0,0,$bitmap.Width,$bitmap.Height)
        $bits = $bitmap.LockBits($rect,[Drawing.Imaging.ImageLockMode]::ReadOnly,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
        try {
            $bytes = New-Object byte[] ($bitmap.Width*$bitmap.Height*4)
            for($y=0;$y -lt $bitmap.Height;$y++) {
                [Runtime.InteropServices.Marshal]::Copy([IntPtr]::Add($bits.Scan0,$y*$bits.Stride),$bytes,$y*$bitmap.Width*4,$bitmap.Width*4)
            }
            $writer.Write($bytes)
        } finally { $bitmap.UnlockBits($bits) }
    } finally { $writer.Dispose() }
}
function Resize-Region($source,$rect,$w,$h) {
    $b = New-Object Drawing.Bitmap($w,$h)
    $g = [Drawing.Graphics]::FromImage($b)
    $g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.DrawImage($source,(New-Object Drawing.RectangleF(0,0,$w,$h)),$rect,[Drawing.GraphicsUnit]::Pixel)
    $g.Dispose()
    return ,$b
}
$image = [Drawing.Image]::FromFile($Scene)
try {
    foreach($spec in @(@('CodPriceDiplo.dds',1600,900),@('CodDawn.dds',1024,768))) {
        $ratio=$spec[1]/$spec[2]; $w=$image.Width; $h=$image.Height
        if($w/$h -gt $ratio) { $w=$h*$ratio } else { $h=$w/$ratio }
        $rect=New-Object Drawing.RectangleF(($image.Width-$w)/2),(($image.Height-$h)/2),$w,$h
        $b=Resize-Region $image $rect $spec[1] $spec[2]
        Write-Dds $b (Join-Path $out $spec[0]); $b.Dispose()
    }
} finally { $image.Dispose() }
[IO.File]::WriteAllText((Join-Path $out 'CodPrice_Scene.xml'),"<LeaderScene FallbackImage=`"CodPriceDiplo.dds`">`r`n</LeaderScene>`r`n")
