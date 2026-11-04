param([string]$Sheet = "$PSScriptRoot/source/icons.png", [string]$Scene = "$PSScriptRoot/source/price.png")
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
$image = [Drawing.Image]::FromFile($Sheet)
try {
    if ([math]::Abs($image.Width/3-$image.Height/2) -gt 2) { throw 'Expected a 3 by 2 square-cell sheet' }
    foreach($size in @(256,128,80,64,48,45,32,24,22,16)) {
        $atlas = New-Object Drawing.Bitmap(($size*4),($size*2))
        $g = [Drawing.Graphics]::FromImage($atlas)
        for($i=0;$i -lt 6;$i++) {
            $rect = New-Object Drawing.RectangleF(($i%3)*$image.Width/3),([math]::Floor($i/3)*$image.Height/2),($image.Width/3),($image.Height/2)
            $cell = Resize-Region $image $rect $size $size
            # Circular transparent portraits, matching the surrounding Civ V UI.
            for($y=0;$y -lt $size;$y++) { for($x=0;$x -lt $size;$x++) {
                if([math]::Pow($x-($size-1)/2,2)+[math]::Pow($y-($size-1)/2,2) -gt [math]::Pow($size/2-1,2)) { $cell.SetPixel($x,$y,[Drawing.Color]::Transparent) }
            } }
            $g.DrawImageUnscaled($cell,($i%4)*$size,[int][math]::Floor($i/4)*$size)
            $cell.Dispose()
        }
        $g.Dispose()
        Write-Dds $atlas (Join-Path $out "CodAtlas$size.dds")
        if($size -eq 256) { $atlas.Save((Join-Path $PSScriptRoot 'preview.png')) }
        $atlas.Dispose()
        $alpha = Resize-Region $image (New-Object Drawing.RectangleF(0,0,($image.Width/3),($image.Height/2))) $size $size
        for($y=0;$y -lt $size;$y++) { for($x=0;$x -lt $size;$x++) {
            $p=$alpha.GetPixel($x,$y)
            $a=[int]([math]::Max(0,[math]::Min(255,($p.R-100)*255/120)))
            $alpha.SetPixel($x,$y,[Drawing.Color]::FromArgb($a,255,255,255))
        } }
        Write-Dds $alpha (Join-Path $out "CodAlpha$size.dds")
        $alpha.Dispose()
    }
} finally { $image.Dispose() }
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
