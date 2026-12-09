# Gera assets\tommy-laucher.ico (arte original, estilo retro anos 80). Uso: powershell -File tools\make-icon.ps1
Add-Type -AssemblyName System.Drawing
$out = Join-Path (Split-Path -Parent $PSScriptRoot) 'assets'
function RoundPath($S, $r) {
    $p = New-Object Drawing.Drawing2D.GraphicsPath; $d = $r * 2
    $p.AddArc(0, 0, $d, $d, 180, 90); $p.AddArc($S - $d, 0, $d, $d, 270, 90); $p.AddArc($S - $d, $S - $d, $d, $d, 0, 90); $p.AddArc(0, $S - $d, $d, $d, 90, 90); $p.CloseFigure(); $p
}
function Draw-Leaf($g, $cx, $cy, $len, $ang, $col, $mid) {
    $st = $g.Save(); $g.TranslateTransform($cx, $cy); $g.RotateTransform($ang)
    $p = New-Object Drawing.Drawing2D.GraphicsPath
    $p.AddBezier((-$len / 2), 0, (-$len / 4), (-$len / 3), ($len / 4), (-$len / 3), ($len / 2), 0)
    $p.AddBezier(($len / 2), 0, ($len / 4), ($len / 3), (-$len / 4), ($len / 3), (-$len / 2), 0)
    $g.FillPath((New-Object Drawing.SolidBrush($col)), $p)
    $g.DrawLine((New-Object Drawing.Pen($mid, [single][math]::Max(1, $len / 40))), (-$len / 2), 0, ($len / 2), 0)
    $g.Restore($st)
}
function Draw-Flower($g, $cx, $cy, $r, $col, $center) {
    $br = New-Object Drawing.SolidBrush($col)
    for ($i = 0; $i -lt 5; $i++) { $st = $g.Save(); $g.TranslateTransform($cx, $cy); $g.RotateTransform($i * 72); $g.FillEllipse($br, (-$r * 0.32), (-$r), ($r * 0.64), $r); $g.Restore($st) }
    $g.FillEllipse((New-Object Drawing.SolidBrush($center)), ($cx - $r * 0.18), ($cy - $r * 0.18), ($r * 0.36), ($r * 0.36))
}
function Draw-Palm($g, $bx, $by, $h, $col) {
    $tx = $bx + $h * 0.10; $ty = $by - $h
    $pen = New-Object Drawing.Pen($col, [single][math]::Max(2, $h * 0.075)); $pen.StartCap = 'Round'; $pen.EndCap = 'Round'
    $g.DrawBezier($pen, $bx, $by, ($bx - $h * 0.07), ($by - $h * 0.4), ($bx + $h * 0.18), ($by - $h * 0.72), $tx, $ty)
    $br = New-Object Drawing.SolidBrush($col); $L = $h * 0.66
    foreach ($a in -172, -142, -110, -75, -40, -8, 20, 160) {
        $rad = $a * [math]::PI / 180; $dx = [math]::Cos($rad); $dy = [math]::Sin($rad)
        $len = if ([math]::Abs($dy) -gt 0.9) { $L * 0.95 } else { $L }
        $px = $tx + $dx * $len; $py = $ty + $dy * $len + 0.30 * $len * [math]::Abs($dx)
        $p = New-Object Drawing.Drawing2D.GraphicsPath
        $p.AddBezier($tx, $ty, ($tx + $dx * $len * 0.45), ($ty + $dy * $len * 0.45 - 0.30 * $len), ($tx + $dx * $len * 0.85), ($ty + $dy * $len * 0.85 - 0.18 * $len), $px, $py)
        $p.AddBezier($px, $py, ($tx + $dx * $len * 0.78), ($ty + $dy * $len * 0.78 + 0.04 * $len), ($tx + $dx * $len * 0.5), ($ty + $dy * $len * 0.5 - 0.02 * $len), $tx, $ty)
        $g.FillPath($br, $p)
    }
}
function New-Art([int]$S) {
    $bmp = New-Object Drawing.Bitmap($S, $S, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.TextRenderingHint = 'AntiAliasGridFit'; $g.PixelOffsetMode = 'HighQuality'
    $u = $S / 256.0
    $clip = RoundPath $S (52 * $u); $g.SetClip($clip)
    # fundo da camisa: turquesa -> verde-azulado
    $rect = New-Object Drawing.RectangleF(0, 0, $S, $S)
    $bg = New-Object Drawing.Drawing2D.LinearGradientBrush($rect, [Drawing.ColorTranslator]::FromHtml('#1fc5b2'), [Drawing.ColorTranslator]::FromHtml('#0b7f86'), 60)
    $g.FillRectangle($bg, 0, 0, $S, $S)
    # estampa havaiana (folhas e flores)
    $aqua = [Drawing.Color]::FromArgb(150, 127, 224, 210); $leafG = [Drawing.Color]::FromArgb(170, 59, 178, 115); $white = [Drawing.Color]::FromArgb(205, 242, 246, 241)
    $mid = [Drawing.Color]::FromArgb(120, 242, 246, 241); $dk = [Drawing.Color]::FromArgb(230, 30, 111, 181)
    Draw-Leaf $g (44 * $u) (46 * $u) (92 * $u) -38 $aqua $mid
    Draw-Leaf $g (212 * $u) (52 * $u) (84 * $u) 38 $leafG $mid
    Draw-Palm $g (28 * $u) (252 * $u) (150 * $u) ([Drawing.Color]::FromArgb(235, 6, 37, 43))
    Draw-Palm $g (222 * $u) (252 * $u) (120 * $u) ([Drawing.Color]::FromArgb(235, 6, 37, 43))
    Draw-Flower $g (128 * $u) (34 * $u) (26 * $u) $white $dk
    Draw-Flower $g (28 * $u) (130 * $u) (20 * $u) $white $dk
    Draw-Flower $g (232 * $u) (132 * $u) (20 * $u) $white $dk
    Draw-Flower $g (128 * $u) (226 * $u) (24 * $u) $white $dk
    # monograma TL
    $path = New-Object Drawing.Drawing2D.GraphicsPath
    $fam = New-Object Drawing.FontFamily('Arial Black')
    $sf = New-Object Drawing.StringFormat; $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'
    $path.AddString('TL', $fam, [int][Drawing.FontStyle]::Italic, [single](112 * $u), (New-Object Drawing.PointF((128 * $u), (132 * $u))), $sf)
    $outer = New-Object Drawing.Pen([Drawing.ColorTranslator]::FromHtml('#06252b'), [single](15 * $u)); $outer.LineJoin = 'Round'
    $g.DrawPath($outer, $path)
    $inner = New-Object Drawing.Pen([Drawing.ColorTranslator]::FromHtml('#1e6fb5'), [single](6 * $u)); $inner.LineJoin = 'Round'
    $g.DrawPath($inner, $path)
    $g.FillPath((New-Object Drawing.SolidBrush([Drawing.ColorTranslator]::FromHtml('#f2f6f1'))), $path)
    $g.ResetClip()
    $rim = New-Object Drawing.Pen([Drawing.Color]::FromArgb(140, 6, 37, 43), [single][math]::Max(1, 2 * $u))
    $g.DrawPath($rim, (RoundPath ($S - 1) (52 * $u)))
    $g.Dispose(); $bmp
}$sizes = 256, 128, 64, 48, 32, 24, 16
function Get-Dib($b) {
    # entrada ICO em formato DIB (BGRA 32 bits, de baixo para cima) + mascara AND zerada
    $w = $b.Width; $h = $b.Height
    $r = New-Object Drawing.Rectangle(0, 0, $w, $h)
    $bd = $b.LockBits($r, [Drawing.Imaging.ImageLockMode]::ReadOnly, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $raw = New-Object byte[] ($bd.Stride * $h); [Runtime.InteropServices.Marshal]::Copy($bd.Scan0, $raw, 0, $raw.Length); $b.UnlockBits($bd)
    $ms = New-Object IO.MemoryStream; $bw = New-Object IO.BinaryWriter($ms)
    $maskStride = [int]([math]::Ceiling($w / 32.0) * 4)
    $bw.Write([uint32]40); $bw.Write([int32]$w); $bw.Write([int32]($h * 2)); $bw.Write([uint16]1); $bw.Write([uint16]32)
    $bw.Write([uint32]0); $bw.Write([uint32]($w * $h * 4 + $maskStride * $h)); $bw.Write([int32]0); $bw.Write([int32]0); $bw.Write([uint32]0); $bw.Write([uint32]0)
    for ($y = $h - 1; $y -ge 0; $y--) { $bw.Write($raw, $y * $bd.Stride, $w * 4) }
    $bw.Write((New-Object byte[] ($maskStride * $h)))
    $bw.Flush(); $ms.ToArray()
}
$dib = @{}
foreach ($sz in $sizes) {
    $src = New-Art 512
    $b = New-Object Drawing.Bitmap($sz, $sz, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $gg = [Drawing.Graphics]::FromImage($b); $gg.InterpolationMode = 'HighQualityBicubic'; $gg.SmoothingMode = 'HighQuality'; $gg.PixelOffsetMode = 'HighQuality'
    $gg.DrawImage($src, 0, 0, $sz, $sz); $gg.Dispose(); $src.Dispose()
    if ($sz -eq 256) { $b.Save((Join-Path $out 'tommy-laucher-256.png'), [Drawing.Imaging.ImageFormat]::Png) }
    $dib[$sz] = [byte[]](Get-Dib $b); $b.Dispose()
}
$fs = [IO.File]::Create((Join-Path $out 'tommy-laucher.ico')); $bw = New-Object IO.BinaryWriter($fs)
$bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]$sizes.Count)
$offset = 6 + 16 * $sizes.Count
foreach ($sz in $sizes) {
    $w = if ($sz -ge 256) { 0 } else { $sz }
    $bw.Write([byte]$w); $bw.Write([byte]$w); $bw.Write([byte]0); $bw.Write([byte]0); $bw.Write([uint16]1); $bw.Write([uint16]32)
    $bw.Write([uint32]$dib[$sz].Length); $bw.Write([uint32]$offset); $offset += $dib[$sz].Length
}
foreach ($sz in $sizes) { $bw.Write($dib[$sz]) }
$bw.Close(); $fs.Close()
'ok'