# Larp Launcher (grafico): detecta o hardware (NVIDIA/AMD), sugere a configuração, deixa ajustar o launcher e o menu F10 do jogo, e abre o jogo.
# Abra pelo JOGAR.cmd.   Teste: -Screenshot <arquivo.png> [-ShotScreen folder|main] [-ShotTab rec|manual|check] [-ShotSub basic|img|adv] [-ShotPal vice|azul|menta] [-ShotTheme dark|light] [-FakeGpu amd8|amd12|nv16|nv12]
param([string]$Screenshot, [string]$ShotScreen, [string]$ShotTab, [string]$ShotSub, [string]$ShotPal, [string]$ShotTheme, [string]$FakeGpu)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace W -Name D -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);'
[void][W.D]::SetProcessDPIAware()
[System.Windows.Forms.Application]::EnableVisualStyles()
$cs = @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

public static class LxUtil
{
    public static GraphicsPath Round(Rectangle r, int rad)
    {
        var p = new GraphicsPath();
        if (rad <= 0) { p.AddRectangle(r); return p; }
        int d = rad * 2;
        if (d > r.Height) d = r.Height;
        if (d > r.Width) d = r.Width;
        p.AddArc(r.X, r.Y, d, d, 180, 90);
        p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
        p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
        p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
        p.CloseFigure();
        return p;
    }
    public static Color Backdrop(Control c)
    {
        Control p = c.Parent;
        while (p != null)
        {
            Color b = p.BackColor;
            if (b.A == 255) return b;
            p = p.Parent;
        }
        return Color.Black;
    }
    public static Color Blend(Color a, Color b, double t)
    {
        return Color.FromArgb(255,
            (int)(a.R + (b.R - a.R) * t), (int)(a.G + (b.G - a.G) * t), (int)(a.B + (b.B - a.B) * t));
    }
}

public class LxCard : Panel
{
    public int Radius = 10;
    public Color Fill = Color.White;
    public Color Border = Color.Gray;
    public bool Outline = true;
    public LxCard()
    {
        SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
    }
    protected override void OnPaint(PaintEventArgs e)
    {
        var g = e.Graphics;
        g.Clear(LxUtil.Backdrop(this));
        g.SmoothingMode = SmoothingMode.AntiAlias;
        var r = new Rectangle(0, 0, Width - 1, Height - 1);
        using (var p = LxUtil.Round(r, Radius))
        using (var b = new SolidBrush(Fill))
        {
            g.FillPath(b, p);
            if (Outline) using (var pen = new Pen(Border)) g.DrawPath(pen, p);
        }
    }
}

public class LxButton : Control
{
    public Color Fill = Color.Gray, Fill2 = Color.Empty, Hover = Color.DarkGray, Fore = Color.White, Border = Color.Gray, Bar = Color.Empty;
    public int Radius = 8;
    public int BorderWidth = 1;
    public bool Selected = false;
    public bool LeftAlign = false;
    bool over, down;
    public LxButton()
    {
        SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw | ControlStyles.Selectable, true);
        TabStop = true;
        Cursor = Cursors.Hand;
    }
    protected override void OnMouseEnter(EventArgs e) { over = true; Invalidate(); base.OnMouseEnter(e); }
    protected override void OnMouseLeave(EventArgs e) { over = false; down = false; Invalidate(); base.OnMouseLeave(e); }
    protected override void OnMouseDown(MouseEventArgs e) { down = true; Focus(); Invalidate(); base.OnMouseDown(e); }
    protected override void OnMouseUp(MouseEventArgs e) { down = false; Invalidate(); base.OnMouseUp(e); }
    protected override void OnGotFocus(EventArgs e) { Invalidate(); base.OnGotFocus(e); }
    protected override void OnLostFocus(EventArgs e) { Invalidate(); base.OnLostFocus(e); }
    protected override void OnEnabledChanged(EventArgs e) { Invalidate(); base.OnEnabledChanged(e); }
    protected override void OnKeyDown(KeyEventArgs e)
    {
        if (e.KeyCode == Keys.Enter || e.KeyCode == Keys.Space) { OnClick(EventArgs.Empty); e.Handled = true; }
        base.OnKeyDown(e);
    }
    protected override void OnPaint(PaintEventArgs e)
    {
        var g = e.Graphics;
        Color bd = LxUtil.Backdrop(this);
        g.Clear(bd);
        g.SmoothingMode = SmoothingMode.AntiAlias;
        var r = new Rectangle(0, 0, Width - 1, Height - 1);
        Color f = Fill;
        if (!Enabled) f = LxUtil.Blend(Fill, bd, 0.55);
        else if (down) f = LxUtil.Blend(Hover, Color.Black, 0.12);
        else if (over) f = Hover;
        using (var p = LxUtil.Round(r, Radius))
        {
            if (!Fill2.IsEmpty && Enabled && !over)
            {
                using (var lb = new LinearGradientBrush(r, Fill, Fill2, 45f)) g.FillPath(lb, p);
            }
            else
            {
                using (var b = new SolidBrush(f)) g.FillPath(b, p);
            }
            if (BorderWidth > 0) using (var pen = new Pen(Border, BorderWidth)) g.DrawPath(pen, p);
        }
        if (!Bar.IsEmpty) using (var b = new SolidBrush(Bar)) g.FillRectangle(b, 0, 7, 3, Height - 14);
        var tf = TextFormatFlags.VerticalCenter | TextFormatFlags.EndEllipsis | TextFormatFlags.NoPrefix | (LeftAlign ? TextFormatFlags.Left : TextFormatFlags.HorizontalCenter);
        int pad = LeftAlign ? 14 : 2;
        var tr = new Rectangle(pad, 0, Width - pad - 2, Height);
        TextRenderer.DrawText(g, Text, Font, tr, Enabled ? Fore : LxUtil.Blend(Fore, bd, 0.5), tf);
        if (Focused)
        {
            using (var pen = new Pen(Fore) { DashStyle = DashStyle.Dot })
            using (var p = LxUtil.Round(new Rectangle(2, 2, Width - 5, Height - 5), Math.Max(2, Radius - 2))) g.DrawPath(pen, p);
        }
    }
}

public class LxBg : Panel
{
    public Color ColTop = Color.Black, ColBottom = Color.Black;
    public bool Vice = false;
    public int SunAlpha = 100;
    public int Cx = -1;
    public LxBg()
    {
        SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
    }
    protected override void OnPaintBackground(PaintEventArgs e)
    {
        var g = e.Graphics;
        var r = ClientRectangle;
        if (r.Width <= 0 || r.Height <= 0) return;
        using (var b = new LinearGradientBrush(r, ColTop, ColBottom, 90f)) g.FillRectangle(b, r);
        if (Vice) DrawSun(g, r);
    }
    protected override void OnPaint(PaintEventArgs e) { }
    void DrawSun(Graphics g, Rectangle r)
    {
        g.SmoothingMode = SmoothingMode.AntiAlias;
        int cx = Cx >= 0 ? Cx : r.Width / 2;
        int horizon = r.Height - 70;
        int rad = 118;
        int cy = horizon - 20;
        var sunRect = new Rectangle(cx - rad, cy - rad, rad * 2, rad * 2);
        var state = g.Save();
        g.SetClip(new Rectangle(0, 0, r.Width, horizon));
        using (var lb = new LinearGradientBrush(sunRect, Color.FromArgb(SunAlpha, 255, 209, 102), Color.FromArgb(SunAlpha, 122, 61, 255), 90f))
        {
            var cb = new ColorBlend(3);
            cb.Colors = new Color[] { Color.FromArgb(SunAlpha, 255, 209, 102), Color.FromArgb(SunAlpha, 255, 95, 162), Color.FromArgb(SunAlpha, 122, 61, 255) };
            cb.Positions = new float[] { 0f, 0.55f, 1f };
            lb.InterpolationColors = cb;
            g.FillEllipse(lb, sunRect);
        }
        using (var sb = new SolidBrush(ColBottom))
        {
            int y = cy + 10, h = 3;
            while (y < horizon) { g.FillRectangle(sb, cx - rad - 2, y, rad * 2 + 4, h); y += h + 7; h += 2; }
        }
        g.Restore(state);
        using (var pen = new Pen(Color.FromArgb(Math.Min(255, SunAlpha + 60), 255, 61, 154), 1.2f))
        {
            int[] hy = new int[] { 0, 12, 27, 45, 66 };
            foreach (int d in hy) { int yy = horizon + d; if (yy < r.Height) g.DrawLine(pen, 0, yy, r.Width, yy); }
            for (int i = -9; i <= 9; i++) g.DrawLine(pen, cx, horizon, cx + i * 110, r.Height);
        }
    }
}

public class LxBar : Control
{
    public Color Track = Color.DimGray, TrackBorder = Color.Gray, FillColor = Color.Green;
    public double Ratio = 0;
    public LxBar()
    {
        SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
    }
    protected override void OnPaint(PaintEventArgs e)
    {
        var g = e.Graphics;
        g.Clear(LxUtil.Backdrop(this));
        g.SmoothingMode = SmoothingMode.AntiAlias;
        int h = Height - 1, w = Width - 1;
        using (var p = LxUtil.Round(new Rectangle(0, 0, w, h), h / 2))
        using (var b = new SolidBrush(Track))
        using (var pen = new Pen(TrackBorder))
        {
            g.FillPath(b, p); g.DrawPath(pen, p);
        }
        if (Ratio > 0)
        {
            int fw = Math.Max(h, (int)(w * Math.Min(1.0, Ratio)));
            using (var p = LxUtil.Round(new Rectangle(1, 1, fw - 2, h - 2), (h - 2) / 2))
            using (var b = new SolidBrush(FillColor)) g.FillPath(b, p);
        }
    }
}
public class LxStrip : Control
{
    public Color[] Colors = new Color[] { Color.Gray };
    public LxStrip()
    {
        SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
    }
    protected override void OnPaint(PaintEventArgs e)
    {
        var r = ClientRectangle;
        if (r.Width <= 0 || r.Height <= 0) return;
        if (Colors.Length < 2) { using (var b = new SolidBrush(Colors[0])) e.Graphics.FillRectangle(b, r); return; }
        using (var lb = new LinearGradientBrush(r, Colors[0], Colors[Colors.Length - 1], 0f))
        {
            var cb = new ColorBlend(Colors.Length);
            cb.Colors = Colors;
            float[] pos = new float[Colors.Length];
            for (int i = 0; i < pos.Length; i++) pos[i] = (float)i / (pos.Length - 1);
            cb.Positions = pos;
            lb.InterpolationColors = cb;
            e.Graphics.FillRectangle(lb, r);
        }
    }
}

'@
Add-Type -ReferencedAssemblies System.Windows.Forms,System.Drawing -TypeDefinition $cs

$lxDir = Split-Path -Parent $MyInvocation.MyCommand.Path   # pasta do launcher (launcher.json, backups)
$here = $lxDir                                              # pasta do Larp (options.ini, bin, data, cache...)
$ldf = Join-Path $lxDir 'larp-dir.txt'
if (Test-Path $ldf) { $here = (Get-Content $ldf -TotalCount 1).Trim().TrimStart([char]0xFEFF) } elseif (-not (Test-Path (Join-Path $lxDir 'bin\larp.exe'))) { $here = Join-Path (Split-Path -Parent $lxDir) 'LARP-AMD' }
$iniPath = Join-Path $here 'options.ini'
$cfgPath = Join-Path $lxDir 'launcher.json'
$gameFile = Join-Path $here 'game-dir.txt'
$shot = [bool]$Screenshot
function Col($hex) { [Drawing.ColorTranslator]::FromHtml($hex) }

# ======================= Paletas =======================
$PAL = [ordered]@{
    vice  = @{ label = 'Vice City (retro)'; sw1 = '#ff3d9a'; sw2 = '#00e5ff'
        dark  = @{ win = '#1b0a2e'; win2 = '#2c0f4a'; side = '#150826'; card = '#261240'; bd = '#3d2161'; bd2 = '#5a2f8c'; ctl = '#2c1550'; tx = '#fff3fb'; tx2 = '#c9a8e6'; acc = '#ff3d9a'; accfg = '#1b0a2e'; hover = '#3a1c64'; ok = '#4ade80'; warn = '#ffd166'; s1 = '#ff3d9a'; s2 = '#ff9a3d'; s3 = '#7a3dff'; s4 = '#00e5ff' }
        light = @{ win = '#fff4ec'; win2 = '#ffdcec'; side = '#ffe6d8'; card = '#ffffff'; bd = '#f2c3d6'; bd2 = '#e39ab9'; ctl = '#ffffff'; tx = '#3b1246'; tx2 = '#7a4a7d'; acc = '#e4007c'; accfg = '#ffffff'; hover = '#ffd9e8'; ok = '#0f7a4f'; warn = '#a85a00'; s1 = '#e4007c'; s2 = '#ff8a3d'; s3 = '#7a3dff'; s4 = '#00a6b8' } }
    azul  = @{ label = 'Clean - Azul'; sw1 = '#2f7bff'; sw2 = ''
        dark  = @{ win = '#11141b'; win2 = '#11141b'; side = '#0d1016'; card = '#171b24'; bd = '#262c38'; bd2 = '#2d3442'; ctl = '#1a1f2a'; tx = '#e8ecf3'; tx2 = '#9aa5b6'; acc = '#5b9dff'; accfg = '#0a0d12'; hover = '#1f2531'; ok = '#4ade80'; warn = '#fbbf24'; s1 = '#5b9dff'; s2 = ''; s3 = ''; s4 = '' }
        light = @{ win = '#f7f8fa'; win2 = '#f7f8fa'; side = '#eef1f5'; card = '#ffffff'; bd = '#dde2ea'; bd2 = '#c3cbd8'; ctl = '#ffffff'; tx = '#151a24'; tx2 = '#556070'; acc = '#1f6feb'; accfg = '#ffffff'; hover = '#e4e9f1'; ok = '#15803d'; warn = '#a85a00'; s1 = '#1f6feb'; s2 = ''; s3 = ''; s4 = '' } }
    menta = @{ label = 'Clean - Menta'; sw1 = '#12b886'; sw2 = ''
        dark  = @{ win = '#0e1714'; win2 = '#0e1714'; side = '#0a120f'; card = '#142019'; bd = '#20332b'; bd2 = '#2c4a3d'; ctl = '#182a22'; tx = '#e6f2ee'; tx2 = '#97b0a5'; acc = '#2dd4a0'; accfg = '#06130f'; hover = '#1b2e25'; ok = '#4ade80'; warn = '#fbbf24'; s1 = '#2dd4a0'; s2 = ''; s3 = ''; s4 = '' }
        light = @{ win = '#f6faf8'; win2 = '#f6faf8'; side = '#ecf4f0'; card = '#ffffff'; bd = '#d3e3dc'; bd2 = '#b4cdc2'; ctl = '#ffffff'; tx = '#10201a'; tx2 = '#4b6157'; acc = '#0a7a5a'; accfg = '#ffffff'; hover = '#e0eee8'; ok = '#15803d'; warn = '#a85a00'; s1 = '#0a7a5a'; s2 = ''; s3 = ''; s4 = '' } }
}

# ======================= Hardware =======================
function Get-Hardware {
    $hw = [ordered]@{ Gpu = 'desconhecida'; Vendor = 'Outro'; VramGB = 0.0; Driver = ''; RamGB = 0; Cpu = ''; Cores = 0; Threads = 0; FreeGB = 0; Drive = '' }
    $classKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}'
    $best = $null
    foreach ($g in @(Get-CimInstance Win32_VideoController)) {
        if ($g.Name -match 'Basic|Remote|Virtual|Parsec|Meta') { continue }
        $vram = [double]$g.AdapterRAM / 1GB
        try {
            foreach ($k in (Get-ChildItem $classKey -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match '^\d{4}$' })) {
                $p = Get-ItemProperty $k.PSPath -ErrorAction SilentlyContinue
                if ($p -and $p.DriverDesc -eq $g.Name -and $p.'HardwareInformation.qwMemorySize') {
                    $v = $p.'HardwareInformation.qwMemorySize'
                    if ($v -is [byte[]]) { $v = [BitConverter]::ToUInt64($v, 0) }
                    $vram = [double]$v / 1GB; break
                }
            }
        } catch {}
        if (-not $best -or $vram -gt $best.V) { $best = @{ G = $g; V = $vram } }
    }
    if ($best) { $hw.Gpu = $best.G.Name; $hw.Driver = $best.G.DriverVersion; $hw.VramGB = [math]::Round($best.V, 1) }
    $hw.RamGB = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
    $c = Get-CimInstance Win32_Processor | Select-Object -First 1
    $hw.Cpu = ($c.Name -replace '\s+', ' ').Trim(); $hw.Cores = [int]$c.NumberOfCores; $hw.Threads = [int]$c.NumberOfLogicalProcessors
    $d = (Get-Item $here).PSDrive; $hw.FreeGB = [math]::Round($d.Free / 1GB); $hw.Drive = $d.Name
    if ($script:FakeGpu) {
        switch ($script:FakeGpu) {
            'amd8'  { $hw.Gpu = 'AMD Radeon RX 6600'; $hw.VramGB = 8 }
            'amd12' { $hw.Gpu = 'AMD Radeon RX 6700 XT'; $hw.VramGB = 12 }
            'nv16'  { $hw.Gpu = 'NVIDIA GeForce RTX 4060 Ti'; $hw.VramGB = 16 }
            'nv12'  { $hw.Gpu = 'NVIDIA GeForce RTX 3060'; $hw.VramGB = 12 }
        }
    }
    $hw.Vendor = if ($hw.Gpu -match 'AMD|Radeon') { 'AMD' } elseif ($hw.Gpu -match 'NVIDIA|GeForce|RTX|GTX') { 'NVIDIA' } elseif ($hw.Gpu -match 'Intel|Arc') { 'Intel' } else { 'Outro' }
    [pscustomobject]$hw
}

# ======================= Recomendacao =======================
$PROF = @(
    @{ N = 'Baixo / Médio'; D = 'espera de pipeline 6 ms, 6 workers de shader, staging 128 MB, sem reter pipelines'; Wait = '6'; Work = '6'; Stage = '128'; Retain = '0' },
    @{ N = 'Intermediário'; D = 'espera de pipeline 4 ms, 8 workers de shader, staging 192 MB, retem pipelines'; Wait = '4'; Work = '8'; Stage = '192'; Retain = '1' },
    @{ N = 'Alto / Ultra'; D = 'espera de pipeline 4 ms, 12 workers de shader, staging 256 MB, retem pipelines'; Wait = '4'; Work = '12'; Stage = '256'; Retain = '1' }
)
function Get-Recommendation($hw) {
    $v = $hw.VramGB
    $r = @{ Mode = 'S'; Fps = 30; Budget = 3500; Fg = 'default'; Prof = 1; NvMb = 2048; Up = 'Equilibrado'; UpM = 'balanced'; Tier = ''; Notes = @(); F10 = @{} }
    if     ($v -le 6.5)  { $r.Fps = 30; $r.Budget = 1800;  $r.Prof = 0; $r.NvMb = 1024; $r.Up = 'Desempenho'; $r.UpM = 'performance'; $r.Tier = 'Entrada - até 6 GB' }
    elseif ($v -le 8.5)  { $r.Fps = 30; $r.Budget = 2200;  $r.Prof = 0; $r.NvMb = 1024; $r.Up = 'Desempenho'; $r.UpM = 'performance'; $r.Tier = 'Entrada - 8 GB' }
    elseif ($v -le 12.5) { $r.Tier = 'Intermediária - 10 a 12 GB' }
    elseif ($v -le 16.5) { $r.Mode = 'X'; $r.Fps = 60; $r.Budget = 6500;  $r.Prof = 2; $r.Up = 'Qualidade'; $r.UpM = 'quality'; $r.Tier = 'Alta - 16 GB' }
    else                 { $r.Mode = 'X'; $r.Fps = 60; $r.Budget = 10000; $r.Prof = 2; $r.Up = 'Qualidade'; $r.UpM = 'quality'; $r.Tier = 'Ultra - 20 GB ou mais' }
    if ($hw.Vendor -eq 'NVIDIA') {
        $r.F10 = @{ upscaler = 'dlss'; upscaler_mode = $r.UpM; frame_generation = '2x'; frame_generator = 'dlss'; reflex = 'on' }
    } else {
        $r.F10 = @{ upscaler = 'fsr'; upscaler_mode = $r.UpM; upscaler_sharpening = '0.3'; frame_generation = '2x'; frame_generator = 'fsr' }
    }
    if ($v -le 8.5) { $r.F10['texture_detail'] = '1 level down' }
    if ($hw.Vendor -notin 'AMD', 'NVIDIA') { $r.Notes += "GPU $($hw.Vendor): esta e a build AMD; use a build do seu fabricante." }
    if ($hw.RamGB -lt 16) { $r.Notes += "RAM de $($hw.RamGB) GB: o minimo recomendado e 16 GB." }
    if ($hw.Gpu -match 'RX\s*9\d{3}') { $r.Notes += 'RX 9000: se o frame generation der problema, use a versão 3.1 do FSR FG.' }
    $r
}

# ======================= options.ini / launcher.json =======================
function Read-Options {
    $o = @{ frame_rate = '60'; stream_budget = 'default'; fsr_fg_version = 'default' }
    if (Test-Path $iniPath) {
        foreach ($line in Get-Content $iniPath) {
            $t = ($line -replace '[;#].*$', '').Trim(); if (-not $t) { continue }
            $kv = $t -split '=', 2
            if ($kv.Count -eq 2 -and $o.ContainsKey($kv[0].Trim().ToLower())) { $o[$kv[0].Trim().ToLower()] = $kv[1].Trim().ToLower() }
        }
    }
    $o
}
function Write-Options($fps, $budget, $fg) {
    $txt = if (Test-Path $iniPath) { [IO.File]::ReadAllText($iniPath) } else { "frame_rate = 60`r`nstream_budget = default`r`nfsr_fg_version = default`r`n" }
    foreach ($kv in @(@('frame_rate', $fps), @('stream_budget', $budget), @('fsr_fg_version', $fg))) {
        $k = $kv[0]; $val = "$($kv[1])"
        if ($txt -match "(?m)^\s*$k\s*=") { $txt = [regex]::Replace($txt, "(?m)^\s*$k\s*=[^\r\n]*", "$k = $val") }
        else { $txt = $txt.TrimEnd() + "`r`n$k = $val`r`n" }
    }
    [IO.File]::WriteAllText($iniPath, $txt, (New-Object Text.UTF8Encoding $false))
}
function Read-Cfg {
    $c = @{ pal = 'vice'; theme = 'dark'; mode = $null; backup = $true; nvApplied = $null; hdr = 'off' }
    if (Test-Path $cfgPath) {
        try { $j = Get-Content $cfgPath -Raw | ConvertFrom-Json; foreach ($p in $j.PSObject.Properties) { $c[$p.Name] = $p.Value } } catch {}
    }
    $c
}
function Write-Cfg { ($script:Cfg | ConvertTo-Json) | Set-Content -Encoding UTF8 $cfgPath }

# ======================= settings.ini do jogo (menu F10) =======================
$PT = @{
    language = @('Imagem', 'Idioma', 'Idioma do menu F10 e do painel de desempenho.')
    resolution = @('Imagem', 'Resolução', 'Tamanho da imagem. Vale no próximo início do jogo.')
    frame_rate = @('Imagem', 'Limite de taxa de quadros', 'Definido na aba Básico (o launcher tem prioridade).')
    upscaler = @('Imagem', 'Upscaler', 'O que escala a imagem: FSR, DLSS (NVIDIA) ou DittoSR.')
    upscaler_mode = @('Imagem', 'Modo do upscaler', 'Resolução interna: nativo 1,0 / qualidade 0,67 / equilibrado 0,58 / desempenho 0,5.')
    upscaler_sharpening = @('Imagem', 'Nitidez do upscaler', 'Nitidez da imagem escalada.')
    scaling_mode = @('Imagem', 'Escala de renderização', 'Resolução interna do próprio jogo (sem upscaler).')
    taa = @('Imagem', 'Anti-aliasing temporal (TAA)', 'Com FSR ou DLSS ligado, deixe no padrão.')
    motion_blur = @('Imagem', 'Motion blur', 'Borrão de movimento do jogo.')
    motion_blur_limit = @('Imagem', 'Limite do motion blur', 'Comprimento máximo do borrão (padrão do jogo: 16).')
    motion_blur_scale = @('Imagem', 'Força do motion blur', 'Fator sobre o comprimento do borrão (padrão: 1).')
    gamma = @('Imagem', 'Gamma', 'De 0 a 30 (padrão do jogo: 15).')
    exposure = @('Imagem', 'Exposição (EV)', 'Brilho da imagem final, de -2,0 a +2,0 EV.')
    sync_interval = @('Imagem', 'Intervalo de sincronização', 'Atualizações do monitor por quadro (so vale sem limite de fps).')
    first_person = @('Imagem', 'Primeira pessoa (tecla F7)', 'Visão dos olhos do personagem, a pé e dirigindo.')
    hud_placement = @('HUD', 'Posição do HUD', 'Posição do radar em telas ultrawide (experimental).')
    hud_scale = @('HUD', 'Escala do HUD', 'Tamanho do radar, ancorado embaixo à esquerda (experimental).')
    frame_generation = @('Quadros e latência', 'Geração de quadros', 'Quadros gerados entre os do jogo (2x a 6x). Precisa de upscaler.')
    frame_generator = @('Quadros e latência', 'Gerador de quadros', 'Quem gera os quadros: DLSS, FSR, MVFG ou DittoSR.')
    reflex = @('Quadros e latência', 'NVIDIA Reflex', 'Menor latência de entrada. Só placas NVIDIA.')
    antilag2 = @('Quadros e latência', 'AMD Anti-Lag 2', 'Menor latência de entrada. Só AMD; desliga sozinho com frame generation.')
    texture_detail = @('Quadros e latência', 'Detalhe de textura', 'Texturas 1 ou 2 niveis menores: economiza VRAM quando a memória enche.')
    nvapi_cvv = @('Quadros e latência', 'NVAPI CPU-Visible VRAM', 'Opt-in para NVIDIA com Resizable BAR. Vale no próximo início.')
    '@hdr' = @('HDR', 'Saída HDR10', 'Gravada no launcher (LARP_HDR). So afeta HUD e menus em alguns casos.')
}
$PTORDER = @('language','resolution','frame_rate','upscaler','upscaler_mode','upscaler_sharpening','scaling_mode','taa','motion_blur','motion_blur_limit','motion_blur_scale','gamma','exposure','sync_interval','first_person','hud_placement','hud_scale','frame_generation','frame_generator','reflex','antilag2','texture_detail','nvapi_cvv','@hdr')
$TRV = @{ 'default' = 'padrão do jogo'; off = 'desligado'; on = 'ligado'; native = 'nativo'; 'ultra quality' = 'ultra qualidade'; quality = 'qualidade'; balanced = 'equilibrado'
    performance = 'desempenho'; 'ultra performance' = 'ultra desempenho'; centered = 'centralizado'; 'screen edges' = 'bordas da tela'; full = 'completo'
    '1 level down' = '1 nível abaixo'; '2 levels down' = '2 níveis abaixo'; low = 'baixo'; medium = 'médio'; high = 'alto'; ultra = 'ultra'; boost = 'boost (clock máximo)'
    dlss = 'DLSS'; fsr = 'FSR'; mvfg = 'MVFG'; ditto = 'DittoSR'; dittosr = 'DittoSR' }
function Tr($v) { if ($script:TRV.ContainsKey($v)) { $script:TRV[$v] } else { $v } }
$script:TrRev = @{}; foreach ($k in $TRV.Keys) { $script:TrRev[$TRV[$k]] = $k }
function TrBack($v) { if ($script:TrRev.ContainsKey($v)) { $script:TrRev[$v] } else { $v } }

function Find-SettingsIni {
    $d = Join-Path $here 'data'
    if (-not (Test-Path $d)) { return $null }
    Get-ChildItem $d -Recurse -Depth 2 -Filter settings.ini -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
}
function Load-Ini {
    $script:SetIniPath = Find-SettingsIni
    $script:Ini = $null
    if (-not $script:SetIniPath) { return }
    $entries = New-Object Collections.ArrayList; $byKey = @{}
    $section = ''; $cmt = @()
    foreach ($ln in [IO.File]::ReadAllLines($script:SetIniPath)) {
        if ($ln -match '^\[(.+)\]\s*$') { $section = $Matches[1]; $cmt = @(); continue }
        if ($ln -match '^\s*;') { $cmt += ($ln -replace '^\s*;\s?', ''); continue }
        if ($ln -match '^\s*([A-Za-z0-9_]+)\s*=\s*(.*?)\s*$') {
            $key = $Matches[1]; $cur = $Matches[2]
            $text = ($cmt | Where-Object { $_ -notmatch '^Values:' }) -join ' '
            $label = $key; $desc = ''
            if ($text -match '^(.*?)\.\s+(.*)$') { $label = $Matches[1]; $desc = $Matches[2] } elseif ($text) { $label = $text.TrimEnd('.') }
            $vals = @()
            $vl = $cmt | Where-Object { $_ -match '^Values:\s*(.+)$' } | Select-Object -First 1
            if ($vl) {
                $vs = ($vl -replace '^Values:\s*', '')
                if ($vs -match '^(.*?)\.\s+[A-Z]') { $vs = $Matches[1] } else { $vs = $vs.TrimEnd('.') }
                foreach ($tok in ($vs -split ',')) {
                    $t = $tok.Trim(); if (-not $t) { continue }
                    if ($t -match '^(\d+) to (\d+)$') { foreach ($n in [int]$Matches[1]..[int]$Matches[2]) { $vals += "$n" } } else { $vals += $t }
                }
            }
            if ($desc.Length -gt 140) { $desc = $desc.Substring(0, 137) + '...' }
            $e = [pscustomobject]@{ Key = $key; Section = $section; Label = $label; Desc = $desc; Values = $vals; Current = $cur }
            [void]$entries.Add($e); $byKey[$key] = $e
            $cmt = @()
        }
    }
    $script:Ini = [pscustomobject]@{ Entries = $entries; ByKey = $byKey }
}
function Save-Ini($changes) {
    if (-not $script:SetIniPath -or $changes.Count -eq 0) { return 0 }
    $bytes = [IO.File]::ReadAllBytes($script:SetIniPath)
    $bom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
    $enc = New-Object Text.UTF8Encoding $bom
    $txt = $enc.GetString($bytes); if ($bom) { $txt = $txt.TrimStart([char]0xFEFF) }
    $n = 0
    foreach ($k in $changes.Keys) {
        $v = [string]$changes[$k]
        $pat = "(?m)^(\s*" + [regex]::Escape($k) + "\s*=\s*)[^\r\n]*"
        if ($txt -match $pat) { $txt = [regex]::Replace($txt, $pat, { param($m) $m.Groups[1].Value + $v }); $n++ }
    }
    $bk = Join-Path $lxDir 'backups'; New-Item -ItemType Directory -Force $bk | Out-Null
    Copy-Item $script:SetIniPath (Join-Path $bk ('settings-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.ini')) -Force
    Get-ChildItem $bk -File -Filter 'settings-*.ini' | Sort-Object Name -Descending | Select-Object -Skip 5 | Remove-Item -Force
    [IO.File]::WriteAllText($script:SetIniPath, $txt, $enc)
    $n
}

# ======================= user.env gerenciado =======================
function Write-UserEnv($lines) {
    $p = Join-Path $here 'user.env'
    $txt = if (Test-Path $p) { [IO.File]::ReadAllText($p) } else { '' }
    $txt = [regex]::Replace($txt, '(?s)\r?\n?# >>> larp-launcher.*?# <<< larp-launcher[^\r\n]*\r?\n?', "`r`n").Trim()
    if ($lines.Count -gt 0) {
        $block = "# >>> larp-launcher (managed by the launcher, do not edit)`r`n" + ($lines -join "`r`n") + "`r`n# <<< larp-launcher"
        $txt = ($txt + "`r`n`r`n" + $block).Trim()
    }
    if ($txt) { [IO.File]::WriteAllText($p, $txt + "`r`n", (New-Object Text.UTF8Encoding $false)) } elseif (Test-Path $p) { Remove-Item $p -Force }
}

# ======================= Controle (gamepad) =======================
Add-Type -ErrorAction SilentlyContinue -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class LxXI {
  [StructLayout(LayoutKind.Sequential)] public struct GP { public ushort Buttons; public byte LT, RT; public short LX, LY, RX, RY; }
  [StructLayout(LayoutKind.Sequential)] public struct ST { public uint Packet; public GP Pad; }
  [DllImport("xinput1_4.dll", EntryPoint="XInputGetState")] public static extern uint Get(uint i, ref ST s);
}
"@
$script:PadCache = $null
function Get-PadInfo {
    if ($script:PadCache -and ((Get-Date) - $script:PadCache.At).TotalSeconds -lt 10) { return $script:PadCache }
    $slots = @()
    try { foreach ($i in 0..3) { $s = New-Object LxXI+ST; if ([LxXI]::Get([uint32]$i, [ref]$s) -eq 0) { $slots += $i } } } catch {}
    $names = @()
    if ($slots.Count -eq 0) {
        try {
            $names = @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object {
                    $_.FriendlyName -match '8bitdo|dualsense|dualshock|wireless controller|pro controller|gamepad|joystick|game controller|xbox (wireless|controller|one|360)' -and
                    $_.FriendlyName -notmatch 'Host Controller|GPIO|PCIe|Emulation|Synthetic|Bus|Platform|Radio' } | ForEach-Object { $_.FriendlyName } | Sort-Object -Unique)
        } catch {}
    }
    $script:PadCache = @{ At = (Get-Date); Slots = $slots; Names = $names }
    $script:PadCache
}
# ======================= Verificações =======================
function Get-GameDir { if (Test-Path $gameFile) { (Get-Content $gameFile -TotalCount 1).Trim().TrimStart([char]0xFEFF) } else { '' } }
function Test-GameDir($d) {
    $r = New-Object Collections.ArrayList
    if (-not $d -or -not (Test-Path $d)) { return @([pscustomobject]@{ L = 'err'; T = 'Pasta não encontrada.' }) }
    if (Test-Path (Join-Path $d 'game_scarlett_master.exe')) { [void]$r.Add([pscustomobject]@{ L = 'ok'; T = 'game_scarlett_master.exe encontrado' }) } else { [void]$r.Add([pscustomobject]@{ L = 'err'; T = 'game_scarlett_master.exe não está nessa pasta' }) }
    $miss = @('levels.rpf', 'audio.rpf', 'packs.rpf', 'data.rpf') | Where-Object { -not (Test-Path (Join-Path $d $_)) }
    if ($miss) { [void]$r.Add([pscustomobject]@{ L = 'warn'; T = ('Arquivos do jogo faltando: ' + ($miss -join ', ')) }) } else { [void]$r.Add([pscustomobject]@{ L = 'ok'; T = 'Arquivos .rpf principais presentes (levels, audio, packs, data)' }) }
    if (Test-Path (Join-Path $here 'bin\larp.exe')) { [void]$r.Add([pscustomobject]@{ L = 'ok'; T = 'Pacote Larp encontrado (bin\larp.exe)' }) } else { [void]$r.Add([pscustomobject]@{ L = 'err'; T = 'bin\larp.exe não encontrado ao lado do launcher' }) }
    $r.ToArray()
}
function Get-Checks {
    $hw = $script:HW; $rec = $script:Rec; $S = $script:S
    $L = New-Object Collections.ArrayList
    function add($lvl, $t) { [void]$L.Add([pscustomobject]@{ L = $lvl; T = $t }) }
    foreach ($c in (Test-GameDir (Get-GameDir))) { add $c.L $c.T }
    $cv = Get-CurrentVersion; if ($cv) { if ($script:Upd) { add 'warn' ('Larp ' + $cv.Text + ' instalado; disponível ' + $script:Upd.Version + ' (botão no topo da janela)') } else { add 'ok' ('Larp ' + $cv.Text + ' (nenhuma versão mais nova encontrada)') } }
    $larp = Join-Path $here 'bin\larp.exe'
    if (Test-Path $larp) {
        $exp = $null; $b = Join-Path $here 'BUILD.txt'
        if (Test-Path $b) { $m = Select-String -Path $b -Pattern 'larp\.exe SHA-256:\s*([0-9A-Fa-f]{64})'; if ($m) { $exp = $m.Matches[0].Groups[1].Value } }
        if ($exp) { if ((Get-FileHash $larp -Algorithm SHA256).Hash -eq $exp) { add 'ok' 'larp.exe confere com o SHA-256 do BUILD.txt' } else { add 'warn' 'SHA-256 do larp.exe difere do BUILD.txt' } }
    }
    if ($hw.Vendor -eq 'NVIDIA') {
        if (Test-Path (Join-Path $here 'bin\dlss')) { add 'ok' 'DLSS presente (bin\dlss)' } else { add 'err' 'bin\dlss faltando: use o pacote FULL' }
        if (Test-Path (Join-Path $here 'bin\streamline')) { add 'ok' 'Streamline presente (bin\streamline)' } else { add 'warn' 'bin\streamline ausente: necessario para Frame Generation na NVIDIA (veja a pasta CONFIGURAÇÃO)' }
    } else {
        if (Test-Path (Join-Path $here 'bin\fsr\amd_fidelityfx_upscaler_dx12.dll')) { add 'ok' 'FSR e frame generation presentes (bin\fsr)' } else { add 'err' 'bin\fsr faltando: use o pacote FULL' }
    }
    if (Get-Process larp -ErrorAction SilentlyContinue) { add 'warn' 'O jogo já está aberto' }
    $pad = Get-PadInfo
    if ($pad.Slots.Count -gt 0) { add 'ok' ('Controle XInput conectado (slot ' + (($pad.Slots | ForEach-Object { $_ + 1 }) -join ', ') + ')') }
    elseif ($pad.Names.Count -gt 0) {
        $isPs = ($pad.Names -join ' ') -match 'dualsense|dualshock|wireless controller'
        if ($isPs) {
            if (Test-Path (Join-Path $here 'bin\SDL3.dll')) { add 'ok' ('Controle PlayStation encontrado (' + ($pad.Names -join ', ') + ') e SDL3.dll presente') }
            else { add 'warn' ('Controle PlayStation encontrado (' + ($pad.Names -join ', ') + '), mas falta o SDL3.dll em bin\ para o Larp reconhecer DualShock/DualSense') }
        } else { add 'warn' ('Controle encontrado (' + ($pad.Names -join ', ') + '), mas não aparece como XInput: ligue-o no modo XInput (Xbox), pelo receptor 2.4G ou cabo USB') }
    }
    else { add 'info' 'Nenhum controle detectado (teclado e mouse funcionam normalmente)' }
    if ($hw.Vendor -in 'AMD', 'NVIDIA') { add 'ok' "GPU $($hw.Vendor) detectada ($($hw.VramGB) GB de VRAM)" } else { add 'warn' "GPU não reconhecida: $($hw.Gpu)" }
    if ($hw.RamGB -ge 16) { add 'ok' "RAM: $($hw.RamGB) GB" } else { add 'warn' "RAM baixa: $($hw.RamGB) GB" }
    if ($hw.FreeGB -ge 20) { add 'ok' "Espaço livre em $($hw.Drive): $($hw.FreeGB) GB" } else { add 'warn' "Pouco espaco em $($hw.Drive): $($hw.FreeGB) GB" }
    if ($S.bdef) { add 'warn' "stream_budget em padrão; para $($hw.VramGB) GB o recomendado e $($rec.Budget) MB" }
    elseif ($S.budget -gt $rec.Budget) { add 'warn' "stream_budget $($S.budget) acima do recomendado ($($rec.Budget)): risco de crash por VRAM" }
    elseif ($S.budget -lt $rec.Budget * 0.6) { add 'warn' "stream_budget $($S.budget) bem abaixo do recomendado ($($rec.Budget)): texturas borradas" }
    else { add 'ok' "stream_budget $($S.budget) coerente com a VRAM" }
    $cpf = Get-CompileProfile $hw.RamGB; if ($cpf.Available) { add 'ok' $cpf.Text } else { add 'info' $cpf.Text }
    if ($script:Ini) { add 'ok' "settings.ini do jogo (F10) encontrado: $($script:Ini.Entries.Count) opções" } else { add 'warn' 'settings.ini do jogo ainda não existe: abra o jogo uma vez para o F10 poder ser editado aqui' }
    $sv = Get-ChildItem (Join-Path $here 'data') -Recurse -Directory -Filter saves -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($sv) {
        $files = Get-ChildItem $sv.FullName -Recurse -File
        $n = @($files | Where-Object { $_.FullName -match 'SARC\d+~' } | ForEach-Object { ($_.FullName -split 'SARC')[1].Split('~')[0] } | Sort-Object -Unique).Count
        if ($n -gt 0) { add 'ok' "Save encontrado ($n slot(s) de jogo)" } else { add 'warn' 'Sem slots de jogo no save (perfil novo)' }
    } else { add 'warn' 'Nenhum save em data\ (jogo novo)' }
    $cache = Join-Path $here 'cache'
    if (Test-Path $cache) {
        $gb = [math]::Round((Get-ChildItem $cache -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum / 1GB, 2)
        if ($gb -lt 0.3) { add 'warn' "Cache de shaders pequeno ($gb GB): a 1a abertura demora (30-60 min)" } else { add 'ok' "Cache de shaders: $gb GB" }
    } else { add 'warn' 'Sem cache: a 1a abertura constrói os shaders (30-60 min)' }
    $log = Join-Path $here 'logs\play.log'
    if (Test-Path $log) {
        $t = Get-Content $log -Raw
        if ([regex]::IsMatch($t, '(?i:0x887A0005|device (lost|removed)|out of memory|panicked)|\sERROR\s')) { add 'warn' 'Última sessão registrou erros (veja logs\play.log)' } else { add 'ok' 'Última sessão sem crash no log' }
        $f = [regex]::Matches($t, 'in the world ([\d\.]+) fps') | Select-Object -Last 1
        if ($f) { add 'info' ('Último fps médio no mundo: ' + $f.Groups[1].Value) }
    }
    $L
}

# ======================= Estado =======================
$script:FakeGpu = $FakeGpu
$script:Cfg = Read-Cfg
$firstRun = -not (Test-Path $cfgPath)
if ($ShotPal) { $script:Cfg.pal = $ShotPal }
if ($ShotTheme) { $script:Cfg.theme = $ShotTheme }
if (-not $PAL.Contains($script:Cfg.pal)) { $script:Cfg.pal = 'vice' }
if ($script:Cfg.theme -notin 'dark', 'light') { $script:Cfg.theme = 'dark' }
$script:HW = Get-Hardware
$script:Rec = Get-Recommendation $script:HW
Load-Ini
$opt = Read-Options
$S = @{ mode = $(if ($script:Cfg.mode) { $script:Cfg.mode } else { $script:Rec.Mode }); fps = [int]$opt.frame_rate; bdef = ($opt.stream_budget -notmatch '^\d+$')
    budget = $(if ($opt.stream_budget -match '^\d+$') { [int]$opt.stream_budget } else { $script:Rec.Budget }); fg = $opt.fsr_fg_version
    nvmb = $(if ($script:Cfg.nvApplied) { [int]$script:Cfg.nvApplied } else { $script:Rec.NvMb }); prof = $(if ($null -ne $script:Cfg.prof) { [int]$script:Cfg.prof } else { $script:Rec.Prof })
    ptarget = $(if ($script:Cfg.perfTarget) { [int]$script:Cfg.perfTarget } elseif ($script:Rec.Fps -lt 60) { 40 } else { 60 }); plow = $(if ($script:Cfg.perfLow) { [int]$script:Cfg.perfLow } elseif ($script:Rec.Fps -lt 60) { 30 } else { 40 }); f10 = @{}; backup = [bool]$script:Cfg.backup; tab = 'rec'; sub = 'img' }
if ($S.fps -notin 30, 40, 60) { $S.fps = 60 }
if ($script:Ini) { foreach ($e in $script:Ini.Entries) { $S.f10[$e.Key] = $e.Current } }
$S.f10['@hdr'] = [string]$script:Cfg.hdr
$script:S = $S
$script:Reg = New-Object Collections.ArrayList
$script:Dyn = New-Object Collections.ArrayList
$script:Dyn2 = New-Object Collections.ArrayList
$script:F10 = @{ img = $null; adv = $null }
$script:Restore = @{}
$script:uid = 0
$fams = [Drawing.FontFamily]::Families | ForEach-Object { $_.Name }
$script:ScriptFont = if ($fams -contains 'Segoe Script') { 'Segoe Script' } elseif ($fams -contains 'Ink Free') { 'Ink Free' } else { 'Segoe UI' }
$script:Fonts = @{}
function Get-Font($size, $bold, $family = 'Segoe UI') {
    $k = "$family|$size|$bold"
    if (-not $script:Fonts.ContainsKey($k)) { $script:Fonts[$k] = New-Object Drawing.Font($family, [single]$size, $(if ($bold) { [Drawing.FontStyle]::Bold } else { [Drawing.FontStyle]::Regular })) }
    $script:Fonts[$k]
}

# ======================= Construtores =======================
function Reg($c, $role, $list = $script:Reg) { $c.Tag = $role; [void]$list.Add($c); $c }
function Mk-Panel($parent, $x, $y, $w, $h, $role, $list = $script:Reg) {
    $p = New-Object Windows.Forms.Panel; $p.SetBounds($x, $y, $w, $h); $parent.Controls.Add($p); Reg $p $role $list
}
function Mk-Card($parent, $x, $y, $w, $h, $role = 'card', $list = $script:Reg, $radius = 10) {
    $p = New-Object LxCard; $p.Radius = $radius; $p.SetBounds($x, $y, $w, $h); $parent.Controls.Add($p); Reg $p $role $list
}
function Mk-Label($parent, $text, $x, $y, $w, $h, $role = 'text', $size = 9, $bold = $false, $list = $script:Reg) {
    $l = New-Object Windows.Forms.Label; $l.Text = $text; $l.SetBounds($x, $y, $w, $h); $l.BackColor = [Drawing.Color]::Transparent
    $l.Font = Get-Font $size $bold; $l.AutoEllipsis = $true; $parent.Controls.Add($l)
    if ($role -eq 'head') { $l.Name = "$size" }
    Reg $l $role $list
}
function Mk-Btn($parent, $text, $x, $y, $w, $h, $role, $size = 9, $bold = $true, $list = $script:Reg) {
    $b = New-Object LxButton; $b.Text = $text; $b.SetBounds($x, $y, $w, $h); $b.Font = Get-Font $size $bold
    if ($role -eq 'nav') { $b.LeftAlign = $true; $b.BorderWidth = 0 }
    if ($role -eq 'swatch') { $b.Radius = [int]($w / 2) }
    $parent.Controls.Add($b); Reg $b $role $list
}
function Mk-Combo($parent, $x, $y, $w, $list = $script:Reg) {
    $c = New-Object Windows.Forms.ComboBox; $c.SetBounds($x, $y, $w, 26); $c.DropDownStyle = 'DropDownList'; $c.FlatStyle = 'Flat'; $c.Font = Get-Font 8.5 $false
    $c.DrawMode = 'OwnerDrawFixed'; $c.ItemHeight = 20; $c.DropDownWidth = 200
    $c.Add_DrawItem({ param($s, $e)
            if ($e.Index -lt 0) { return }
            $t = $script:TC; $hot = (($e.State -band [Windows.Forms.DrawItemState]::Selected) -ne 0) -and (($e.State -band [Windows.Forms.DrawItemState]::ComboBoxEdit) -eq 0)
            $bg = if ($hot) { $t.acc } else { $t.ctl }; $fg = if ($hot) { $t.accfg } elseif ($s.Enabled) { $t.tx } else { $t.tx2 }
            $br = New-Object Drawing.SolidBrush $bg; $e.Graphics.FillRectangle($br, $e.Bounds); $br.Dispose()
            [Windows.Forms.TextRenderer]::DrawText($e.Graphics, [string]$s.Items[$e.Index], $s.Font, $e.Bounds, $fg, [Windows.Forms.TextFormatFlags]'Left, VerticalCenter, EndEllipsis')
        })
    $parent.Controls.Add($c); Reg $c 'ctl' $list
}
function Mk-Link($parent, $x, $y, $w, $h, $list = $script:Reg) {
    $l = New-Object Windows.Forms.LinkLabel; $l.SetBounds($x, $y, $w, $h); $l.BackColor = [Drawing.Color]::Transparent; $l.Font = Get-Font 8 $false
    $l.TextAlign = 'MiddleRight'; $l.LinkBehavior = 'AlwaysUnderline'; $script:uid++; $l.Name = "lnk$($script:uid)"
    $l.Add_LinkClicked({ param($s, $e) if ($script:Restore.ContainsKey($s.Name)) { & $script:Restore[$s.Name] } })
    $parent.Controls.Add($l); Reg $l 'link' $list
}
function Set-Rec($lnk, $recText, $differs, [scriptblock]$restore, [switch]$HideSame) {
    $lnk.Links.Clear()
    if ($differs) {
        $lnk.Text = "$recText   restaurar"; [void]$lnk.Links.Add($recText.Length + 3, 9); $script:Restore[$lnk.Name] = $restore
    } elseif ($HideSame) { $lnk.Text = '' } else { $lnk.Text = $recText }
    $lnk.Tag = $(if ($differs) { 'link' } else { 'link' })
}
function New-Seg($parent, $group, $items, $x, $y, $h = 32) {
    $cx = $x
    foreach ($it in $items) {
        $b = Mk-Btn $parent $it[1] $cx $y $it[2] $h 'seg'
        $b.AccessibleName = "$group|$($it[0])"
        $b.Add_Click({ param($s, $e) $p = $s.AccessibleName.Split('|'); Set-SegValue $p[0] $p[1] })
        $cx += $it[2] + 6
    }
}

# ======================= Interface =======================
$form = New-Object Windows.Forms.Form
$form.Text = 'Larp Launcher'; $form.StartPosition = 'CenterScreen'; $form.ClientSize = New-Object Drawing.Size(1060, 700)
$form.FormBorderStyle = 'FixedSingle'; $form.MaximizeBox = $false; $form.Font = Get-Font 9 $false

$strip = New-Object LxStrip; $strip.SetBounds(0, 0, 1060, 3); $form.Controls.Add($strip); Reg $strip 'strip' | Out-Null
$head = Mk-Panel $form 0 3 1060 43 'side'
$lblTitle = Mk-Label $head 'Larp Launcher' 14 6 400 32 'head' 13 $true
$lblVer = Mk-Label $head '' 14 6 10 10 'muted'; $lblVer.Visible = $false
Mk-Label $head 'Cores' 686 12 56 20 'muted' 8.5 $true | ForEach-Object { $_.TextAlign = 'MiddleRight' }
$px = 750
foreach ($k in $PAL.Keys) {
    $b = Mk-Btn $head '' $px 10 22 22 'swatch'; $b.Name = $k; $b.AccessibleName = $PAL[$k].label
    $b.Add_Click({ param($s, $e) $script:Cfg.pal = $s.Name; Apply-Theme; if (-not $script:shot) { Write-Cfg } })
    $px += 30
}
Mk-Label $head 'Tema' 846 12 44 20 'muted' 8.5 $true | ForEach-Object { $_.TextAlign = 'MiddleRight' }
$btnLight = Mk-Btn $head 'Claro' 896 9 70 25 'seg' 8.5
$btnDark = Mk-Btn $head 'Escuro' 972 9 70 25 'seg' 8.5
$btnLight.Add_Click({ $script:Cfg.theme = 'light'; Apply-Theme; if (-not $script:shot) { Write-Cfg } })
$btnDark.Add_Click({ $script:Cfg.theme = 'dark'; Apply-Theme; if (-not $script:shot) { Write-Cfg } })
$btnUpd = Mk-Btn $head 'Atualização disponível' 430 9 220 25 'btnacc' 8.5; $btnUpd.Visible = $false
$btnUpd.Add_Click({ Do-Update })

$root = New-Object LxBg; $root.SetBounds(0, 46, 1060, 654); $form.Controls.Add($root); Reg $root 'bg' | Out-Null

# ---------- Tela 1: pasta do jogo ----------
$scrFolder = Mk-Panel $root 0 0 1060 654 'tp'
$fCard = Mk-Card $scrFolder 220 70 620 440 'card' $script:Reg 12
Mk-Label $fCard 'Passo 1 de 3  ·  Pasta do jogo   ›   Hardware   ›   Jogar' 28 24 564 20 'muted' 9 | Out-Null
Mk-Label $fCard 'Onde está o seu jogo?' 28 48 564 48 'head' 22 $true | Out-Null
Mk-Label $fCard 'Selecione a pasta que contém o game_scarlett_master.exe. Isso é pedido só na primeira vez; depois fica salvo e você pode trocar em "Alterar pasta".' 28 104 564 48 'muted' 9.5 | ForEach-Object { $_.AutoEllipsis = $false }
$txtPath = New-Object Windows.Forms.TextBox; $txtPath.SetBounds(28, 168, 456, 30); $txtPath.ReadOnly = $true; $txtPath.Font = Get-Font 10 $false; $fCard.Controls.Add($txtPath); Reg $txtPath 'ctl' | Out-Null
$btnBrowse = Mk-Btn $fCard 'Procurar...' 496 164 96 34 'btn'
$chkCard = Mk-Card $fCard 28 214 564 108 'cardctl' $script:Reg 8
$chkLbls = @()
foreach ($i in 0..2) { $chkLbls += , @((Mk-Label $chkCard '' 14 (10 + $i * 30) 22 24 'ok' 10 $true), (Mk-Label $chkCard '' 40 (10 + $i * 30) 510 24 'text' 9.5)) }
$btnContinue = Mk-Btn $fCard 'Continuar' 402 340 190 46 'btnacc' 11

# ---------- Tela 2: launcher ----------
$scrMain = Mk-Panel $root 0 0 1060 654 'tp'
$side = Mk-Panel $scrMain 0 0 210 654 'side'
Mk-Panel $scrMain 209 0 1 654 'sep' | Out-Null
Mk-Label $side 'MENU' 22 16 160 16 'muted' 8 $true | Out-Null
$navTabs = @{}
$ni = 0
foreach ($t in @(@('rec', 'Recomendado'), @('manual', 'Ajustes manuais'), @('opt', 'Otimizar'), @('perf', 'Desempenho'), @('check', 'Verificações'))) {
    $b = Mk-Btn $side $t[1] 12 (44 + $ni * 48) 186 42 'nav' 10; $b.AccessibleName = $t[0]; $navTabs[$t[0]] = $b
    $b.Add_Click({ param($s, $e) Show-Tab $s.AccessibleName }); $ni++
}
Mk-Label $side 'PASTA DO JOGO' 16 506 178 16 'muted' 8 $true | Out-Null
$lblPath = Mk-Label $side '' 16 524 180 56 'text' 8; $lblPath.AutoEllipsis = $false
$btnChange = Mk-Btn $side 'Alterar pasta' 16 590 178 30 'btn' 8.5

$foot = Mk-Panel $scrMain 210 590 850 64 'side'
Mk-Panel $foot 0 0 850 1 'sep' | Out-Null
$chkBackup = New-Object Windows.Forms.CheckBox; $chkBackup.Text = 'Fazer backup do save antes de abrir'; $chkBackup.SetBounds(24, 20, 290, 24); $chkBackup.BackColor = [Drawing.Color]::Transparent; $chkBackup.Font = Get-Font 9 $false
$foot.Controls.Add($chkBackup); Reg $chkBackup 'chk' | Out-Null
$lblMsg = Mk-Label $foot '' 322 22 198 20 'ok' 8.5 $true
$btnSave = Mk-Btn $foot 'Salvar' 526 11 100 42 'btn' 10
$btnPlay = Mk-Btn $foot 'JOGAR' 636 10 190 44 'btnacc' 12

# ---- aba Recomendado ----
$pnlRec = Mk-Panel $scrMain 210 0 850 590 'tp'
Mk-Label $pnlRec 'Configuração recomendada' 24 18 560 34 'head' 16 $true | Out-Null
Mk-Label $pnlRec 'Identifica a sua placa (NVIDIA ou AMD) e sugere os valores ideais para ela.' 24 54 600 20 'muted' 9 | Out-Null
$btnDetect = Mk-Btn $pnlRec 'Identificar hardware' 636 20 190 40 'btnacc' 9.5
$hwCard = Mk-Card $pnlRec 24 90 394 176
$lblBadge = New-Object Windows.Forms.Label; $lblBadge.SetBounds(16, 16, 112, 20); $lblBadge.TextAlign = 'MiddleCenter'; $lblBadge.Font = Get-Font 8 $true; $hwCard.Controls.Add($lblBadge)
$lblTier = Mk-Label $hwCard '' 138 17 240 18 'muted' 8.5
$lblGpu = Mk-Label $hwCard '' 16 42 362 26 'text' 12.5 $true
$hwKeys = @(); $hwVals = @()
foreach ($i in 0..3) { $hwKeys += Mk-Label $hwCard '' 16 (80 + $i * 22) 56 20 'muted' 9; $hwVals += Mk-Label $hwCard '' 76 (80 + $i * 22) 306 20 'text' 9 }
$vdCard = Mk-Card $pnlRec 432 90 394 176
$lblVT = Mk-Label $vdCard '' 16 12 362 20 'acc' 9.5 $true
$vdKeys = @(); $vdVals = @()
foreach ($i in 0..2) { $vdKeys += Mk-Label $vdCard '' 16 (42 + $i * 44) 362 16 'muted' 8; $vdVals += (Mk-Label $vdCard '' 16 (58 + $i * 44) 362 28 'text' 9 | ForEach-Object { $_.AutoEllipsis = $false; $_ }) }
$cfgCards = @()
foreach ($i in 0..3) {
    $c = Mk-Card $pnlRec (24 + $i * 204) 280 190 104
    $cfgCards += , @($c, (Mk-Label $c '' 14 10 164 16 'muted' 8.5), (Mk-Label $c '' 14 28 164 28 'text' 12.5 $true), (Mk-Label $c '' 14 60 164 38 'muted' 8 | ForEach-Object { $_.AutoEllipsis = $false; $_ }))
}
$tipCard = Mk-Card $pnlRec 24 398 802 96
$lblTip = Mk-Label $tipCard '' 16 12 560 50 'text' 9; $lblTip.AutoEllipsis = $false
$lblRecState = Mk-Label $tipCard '' 16 68 560 20 'ok' 8.5 $true
$btnApply = Mk-Btn $tipCard 'Aplicar recomendado' 596 28 190 38 'btn' 9
$lblNotes = Mk-Label $pnlRec '' 24 502 802 40 'warn' 8.5 $true; $lblNotes.AutoEllipsis = $false

# ---- aba Ajustes manuais ----
$pnlMan = Mk-Panel $scrMain 210 0 850 590 'tp'
Mk-Label $pnlMan 'Ajustes manuais' 24 18 440 34 'head' 16 $true | Out-Null
$lblManSub = Mk-Label $pnlMan 'Começam no recomendado. "Jogo (F10)" edita as mesmas opções do menu F10 antes de você entrar no jogo.' 24 54 440 36 'muted' 9; $lblManSub.AutoEllipsis = $false
$subBtns = @{}
$sx = 474
foreach ($t in @(@('basic', 'Básico', 96), @('img', 'Jogo (F10)', 112), @('adv', 'Avançado (F10)', 132))) {
    $b = Mk-Btn $pnlMan $t[1] $sx 24 $t[2] 34 'seg'; $b.AccessibleName = $t[0]; $subBtns[$t[0]] = $b
    $b.Add_Click({ param($s, $e) Show-Sub $s.AccessibleName }); $sx += $t[2] + 6
}
# Básico
$pnlBasic = Mk-Panel $pnlMan 24 104 802 470 'tp'
$bl = Mk-Card $pnlBasic 0 0 394 350
Mk-Label $bl 'Launcher  ·  options.ini' 16 14 360 20 'text' 9.5 $true | Out-Null
Mk-Label $bl 'Modo de console' 16 46 132 18 'text' 9 $true | Out-Null
$lnkMode = Mk-Link $bl 150 46 232 18
New-Seg $bl 'mode' @(@('S', 'Series S', 100), @('X', 'Series X', 100)) 16 70
Mk-Label $bl 'Taxa de quadros (fps)' 16 118 150 18 'text' 9 $true | Out-Null
$lnkFps = Mk-Link $bl 170 118 212 18
New-Seg $bl 'fps' @(@(30, '30', 74), @(40, '40', 74), @(60, '60', 74)) 16 142
Mk-Label $bl 'Stream budget (MB)' 16 192 150 18 'text' 9 $true | Out-Null
$lnkBud = Mk-Link $bl 170 192 212 18
$numBud = New-Object Windows.Forms.NumericUpDown; $numBud.SetBounds(16, 216, 110, 26); $numBud.Minimum = 500; $numBud.Maximum = 20000; $numBud.Increment = 100; $numBud.Font = Get-Font 9.5 $false; $bl.Controls.Add($numBud); Reg $numBud 'ctl' | Out-Null
$chkBud = New-Object Windows.Forms.CheckBox; $chkBud.Text = 'Usar o padrão do jogo (sem limite)'; $chkBud.SetBounds(140, 216, 240, 26); $chkBud.BackColor = [Drawing.Color]::Transparent; $chkBud.Font = Get-Font 8.5 $false; $bl.Controls.Add($chkBud); Reg $chkBud 'chk' | Out-Null
Mk-Label $bl 'Limita a VRAM usada para texturas e geometria. Valor alto demais pode fechar o jogo por falta de memória; baixo demais deixa as texturas borradas.' 16 252 362 60 'muted' 8 | ForEach-Object { $_.AutoEllipsis = $false }
$br = Mk-Card $pnlBasic 408 0 394 350
$lblVendTitle = Mk-Label $br '' 16 14 360 20 'acc' 9.5 $true
$grpAmd = Mk-Panel $br 0 40 394 300 'tp'
Mk-Label $grpAmd 'FSR frame generation (versão)' 16 6 190 18 'text' 9 $true | Out-Null
$lnkFg = Mk-Link $grpAmd 200 6 182 18
New-Seg $grpAmd 'fg' @(@('default', 'default', 100), @('3.1', '3.1', 100)) 16 30
Mk-Label $grpAmd '"default" usa a versão mais nova que o driver oferece. Em placas RX 9000, se a geração de quadros falhar, use 3.1.' 16 72 362 50 'muted' 8 | ForEach-Object { $_.AutoEllipsis = $false }
$grpNv = Mk-Panel $br 0 40 394 300 'tp'
Mk-Label $grpNv 'Perfil NVIDIA (shader heap)' 16 6 190 18 'text' 9 $true | Out-Null
$lnkNv = Mk-Link $grpNv 200 6 182 18
New-Seg $grpNv 'nvmb' @(@(1024, '1024 MB', 100), @(2048, '2048 MB', 100)) 16 30
Mk-Label $grpNv 'Evita crash por falta de VRAM (Device Lost). O launcher aplica com larp.exe nv-profile (pede permissão de administrador ao jogar).' 16 70 362 44 'muted' 8 | ForEach-Object { $_.AutoEllipsis = $false }
Mk-Label $grpNv 'Perfil de shaders (comunidade)' 16 124 230 18 'text' 9 $true | Out-Null
$lnkProf = Mk-Link $grpNv 250 142 132 18
New-Seg $grpNv 'prof' @(@(0, 'Baixo/Médio', 112), @(1, 'Intermediário', 118), @(2, 'Alto/Ultra', 104)) 16 164
$lblProfD = Mk-Label $grpNv '' 16 206 362 54 'muted' 8; $lblProfD.AutoEllipsis = $false
# F10
$pnlF10 = Mk-Panel $pnlMan 24 104 802 470 'tp'
$lblF10Note = Mk-Label $pnlF10 '' 0 0 540 40 'muted' 8.5; $lblF10Note.AutoEllipsis = $false
$lblFilter = Mk-Label $pnlF10 'Filtrar:' 560 8 56 20 'muted' 8.5; $lblFilter.TextAlign = 'MiddleRight'
$txtFilter = New-Object Windows.Forms.TextBox; $txtFilter.SetBounds(622, 6, 180, 24); $txtFilter.Font = Get-Font 9 $false; $pnlF10.Controls.Add($txtFilter); Reg $txtFilter 'ctl' | Out-Null
$pnlList = Mk-Panel $pnlF10 0 46 802 424 'win'; $pnlList.AutoScroll = $true

# ---- aba Verificações ----
$pnlChk = Mk-Panel $scrMain 210 0 850 590 'tp'
Mk-Label $pnlChk 'Verificações' 24 18 440 34 'head' 16 $true | Out-Null
$lblChkSum = Mk-Label $pnlChk '' 24 54 700 20 'muted' 9
$chkList = Mk-Card $pnlChk 24 90 802 480
# ---- aba Otimizar ----
$pnlOpt = Mk-Panel $scrMain 210 0 850 590 'tp'
Mk-Label $pnlOpt 'Otimizar para a sua placa' 24 18 560 34 'head' 16 $true | Out-Null
$lblOptInfo = Mk-Label $pnlOpt '' 24 54 802 36 'muted' 9; $lblOptInfo.AutoEllipsis = $false
$script:OptCards = @{}
$PRESETS = [ordered]@{
    quality = @{ N = 'Qualidade'; D = 'Imagem mais nítida. Para placas com folga de desempenho.'; Note = ''
        F10 = [ordered]@{ upscaler_mode = 'quality'; motion_blur = 'default'; texture_detail = 'default'; frame_generation = '2x' } }
    balanced = @{ N = 'Equilibrado'; D = 'O recomendado para o seu hardware: bom visual com fps estável.'; Note = ''
        F10 = [ordered]@{ upscaler_mode = 'balanced'; upscaler_sharpening = '0.3'; motion_blur = 'default'; texture_detail = 'default'; frame_generation = '2x' } }
    perf = @{ N = 'Desempenho'; D = 'Ganha fps reduzindo a resolução interna e o uso de VRAM. Indicado para placas intermediárias.'; Note = ''
        F10 = [ordered]@{ upscaler_mode = 'performance'; upscaler_sharpening = '0.4'; motion_blur = 'off'; texture_detail = '1 level down'; frame_generation = '2x' } }
    max = @{ N = 'Máximo desempenho'; D = 'Para quando ainda fica abaixo de 40 fps. A imagem fica mais suave e algumas sombras e efeitos diminuem.'; Note = 'As opções de sombras, reflexos, volumétricos e partículas são "não testadas" no jogo: o efeito delas não foi confirmado.'
        F10 = [ordered]@{ upscaler_mode = 'ultra performance'; upscaler_sharpening = '0.5'; motion_blur = 'off'; texture_detail = '2 levels down'; frame_generation = '2x'; resolution = '1664x936'; directional_shadow_quality = 'low'; volumetrics_quality = 'low'; reflection_quality = 'low'; particle_quality = 'low' } }
}
$ci = 0
foreach ($k in $PRESETS.Keys) {
    $x = 24 + ($ci % 2) * 408; $y = 98 + [math]::Floor($ci / 2) * 186
    $cd = Mk-Card $pnlOpt $x $y 394 174
    $t = Mk-Label $cd $PRESETS[$k].N 16 12 250 22 'text' 11 $true
    $st = Mk-Label $cd '' 250 14 130 18 'ok' 8.5 $true; $st.TextAlign = 'MiddleRight'
    $ds = Mk-Label $cd $PRESETS[$k].D 16 38 362 36 'muted' 8.5; $ds.AutoEllipsis = $false
    $ch = Mk-Label $cd '' 16 76 362 58 'text' 8; $ch.AutoEllipsis = $false
    $bt = Mk-Btn $cd 'Aplicar' 262 134 116 30 'btn' 9; $bt.AccessibleName = $k
    $bt.Add_Click({ param($s, $e) Apply-Preset $s.AccessibleName })
    $script:OptCards[$k] = @{ Status = $st; Changes = $ch; Btn = $bt }
    $ci++
}
$tipCard2 = Mk-Card $pnlOpt 24 474 802 100
$lblOptTips = Mk-Label $tipCard2 '' 16 10 770 82 'text' 8.5; $lblOptTips.AutoEllipsis = $false

# ---- aba Desempenho ----
$script:DynS = New-Object Collections.ArrayList
$pnlPerf = Mk-Panel $scrMain 210 0 850 590 'tp'
Mk-Label $pnlPerf 'Desempenho' 24 18 210 34 'head' 16 $true | Out-Null
$lblPerfInfo = Mk-Label $pnlPerf '' 24 54 802 20 'muted' 9
$btnPerfRe = Mk-Btn $pnlPerf 'Analisar de novo' 676 20 150 34 'btn' 9
$scCard = Mk-Card $pnlPerf 24 84 250 190
$lblScore = Mk-Label $scCard '--' 0 18 250 70 'text' 38 $true; $lblScore.TextAlign = 'MiddleCenter'
Mk-Label $scCard 'de 10' 0 88 250 18 'muted' 9 | ForEach-Object { $_.TextAlign = 'MiddleCenter' }
$lblScoreTxt = Mk-Label $scCard '' 0 110 250 24 'text' 12 $true; $lblScoreTxt.TextAlign = 'MiddleCenter'
$lblScoreSub = Mk-Label $scCard '' 12 138 226 44 'muted' 8.5; $lblScoreSub.TextAlign = 'TopCenter'; $lblScoreSub.AutoEllipsis = $false
$mtCard = Mk-Card $pnlPerf 288 84 538 190
$script:PerfBars = @()
$bn = 'Fluidez (média vs meta)', 'Estabilidade (1% low e picos)', 'Memória de vídeo (VRAM)', 'Shaders (travadas de pipeline)', 'Sem falhas'
foreach ($i in 0..4) {
    $yy = 14 + $i * 28
    Mk-Label $mtCard $bn[$i] 16 $yy 210 20 'text' 9 | Out-Null
    $br = New-Object LxBar; $br.SetBounds(230, ($yy + 4), 230, 12); $mtCard.Controls.Add($br); Reg $br 'bar' | Out-Null
    $vl = Mk-Label $mtCard '' 466 $yy 62 20 'muted' 8.5; $vl.TextAlign = 'MiddleRight'
    $script:PerfBars += , @($br, $br, $vl)
}
$lblMetrics = Mk-Label $mtCard '' 16 156 510 30 'muted' 8.5; $lblMetrics.AutoEllipsis = $false
$btnPerfRe.Add_Click({ Update-PerfTab })
Mk-Label $pnlPerf 'Média:' 244 26 54 22 'muted' 9 $true | ForEach-Object { $_.TextAlign = 'MiddleRight' }
New-Seg $pnlPerf 'ptarget' @(@(30, '30', 40), @(40, '40', 40), @(60, '60', 40)) 302 22 30
Mk-Label $pnlPerf '1% low:' 442 26 58 22 'muted' 9 $true | ForEach-Object { $_.TextAlign = 'MiddleRight' }
New-Seg $pnlPerf 'plow' @(@(24, '24', 40), @(30, '30', 40), @(40, '40', 40)) 504 22 30
$sgCard = Mk-Card $pnlPerf 24 286 802 174
Mk-Label $sgCard 'Sugestões para otimizar o desempenho' 16 8 600 20 'acc' 9 $true | Out-Null
$hsCard = Mk-Card $pnlPerf 24 472 802 108
Mk-Label $hsCard 'Últimas sessões' 16 6 300 18 'acc' 9 $true | Out-Null
$lblHist = New-Object Windows.Forms.Label; $lblHist.SetBounds(16, 26, 770, 78); $lblHist.Font = New-Object Drawing.Font('Consolas', 8.5); $lblHist.BackColor = [Drawing.Color]::Transparent; $hsCard.Controls.Add($lblHist); Reg $lblHist 'text' | Out-Null

# ======================= Tema =======================
function Style-Btn($b) {
    $t = $script:TC
    switch ($b.Tag) {
        'btn' { $b.Fill = $t.ctl; $b.Hover = $t.hover; $b.Fore = $t.tx; $b.Border = $t.bd2 }
        'btnacc' { $b.Fill = $t.acc; $b.Hover = [LxUtil]::Blend($t.acc, [Drawing.Color]::White, 0.18); $b.Fore = $t.accfg; $b.Border = $t.acc }
        'seg' {
            if ($b.Selected) { $b.Fill = $t.acc; $b.Hover = $t.acc; $b.Fore = $t.accfg; $b.Border = $t.acc }
            else { $b.Fill = $t.ctl; $b.Hover = $t.hover; $b.Fore = $t.tx; $b.Border = $t.bd2 }
        }
        'nav' {
            $b.Hover = $t.hover; $b.Border = $t.side
            if ($b.Selected) { $b.Fill = $t.hover; $b.Fore = $t.tx; $b.Bar = $t.acc } else { $b.Fill = $t.side; $b.Fore = $t.tx2; $b.Bar = [Drawing.Color]::Empty }
        }
        'swatch' {
            $p = $script:PAL[$b.Name]; $b.Fill = Col $p.sw1; $b.Hover = $b.Fill
            if ($p.sw2) { $b.Fill2 = Col $p.sw2 } else { $b.Fill2 = [Drawing.Color]::Empty }
            $sel = ($b.Name -eq $script:Cfg.pal); $b.Border = $(if ($sel) { $t.tx } else { $t.bd2 }); $b.BorderWidth = $(if ($sel) { 3 } else { 1 })
        }
    }
    $b.Invalidate()
}
function Apply-Role($c) {
    $t = $script:TC
    switch ($c.Tag) {
        'bg' { $c.ColTop = $t.win; $c.ColBottom = $t.win2; $c.BackColor = $t.win; $c.Vice = ($script:isVice -and $scrFolder.Visible); $c.SunAlpha = $(if ($script:Cfg.theme -eq 'dark') { 70 } else { 90 }); $c.Invalidate() }
        'strip' { $cols = @($t.s1, $t.s2, $t.s3, $t.s4) | Where-Object { $_ -is [Drawing.Color] }; $c.Colors = [Drawing.Color[]]$cols; $c.Invalidate() }
        'side' { $c.BackColor = $t.side }
        'win' { $c.BackColor = $t.win }
        'sep' { $c.BackColor = $t.bd }
        'tp' { $c.BackColor = [Drawing.Color]::Transparent }
        'card' { $c.Fill = $t.card; $c.Border = $t.bd; $c.BackColor = $t.card; $c.Invalidate() }
        'cardctl' { $c.Fill = $t.ctl; $c.Border = $t.bd2; $c.BackColor = $t.ctl; $c.Invalidate() }
        'text' { $c.ForeColor = $t.tx }
        'muted' { $c.ForeColor = $t.tx2 }
        'acc' { $c.ForeColor = $t.acc }
        'bar' { $c.Track = $t.ctl; $c.TrackBorder = $t.bd2; $c.FillColor = $(switch ($c.AccessibleName) { 'warnfill' { $t.warn } 'errfill' { Col '#e5484d' } 'accfill' { $t.acc } default { $t.ok } }); $c.Invalidate() }
        'okfill' { $c.Fill = $t.ok; $c.Invalidate() }
        'warnfill' { $c.Fill = $t.warn; $c.Invalidate() }
        'errfill' { $c.Fill = (Col '#e5484d'); $c.Invalidate() }
        'ok' { $c.ForeColor = $t.ok }
        'err' { $c.ForeColor = (Col '#e5484d') }
        'warn' { $c.ForeColor = $t.warn }
        'head' {
            $c.ForeColor = $t.tx; $sz = [single]$c.Name
            if ($script:isVice) { $c.Font = Get-Font ($sz * 0.95) $true $script:ScriptFont } else { $c.Font = Get-Font $sz $true }
        }
        'chk' { $c.ForeColor = $t.tx }
        'ctl' { $c.BackColor = $t.ctl; $c.ForeColor = $t.tx }
        'link' { $c.LinkColor = $t.acc; $c.ActiveLinkColor = $t.acc; $c.ForeColor = $t.tx2 }
        { $_ -in 'btn', 'btnacc', 'seg', 'nav', 'swatch' } { Style-Btn $c }
    }
}
function Apply-Theme {
    $pal = $script:Cfg.pal; $th = $script:Cfg.theme
    $t = @{}
    foreach ($k in $script:PAL[$pal][$th].Keys) { $v = $script:PAL[$pal][$th][$k]; if ($v) { $t[$k] = Col $v } }
    $script:TC = $t; $script:isVice = ($pal -eq 'vice')
    $form.SuspendLayout()
    $form.BackColor = $t.win
    foreach ($c in @($script:Reg) + @($script:Dyn) + @($script:DynF.img) + @($script:DynF.adv) + @($script:DynS)) { Apply-Role $c }
    $btnLight.Selected = ($th -eq 'light'); $btnDark.Selected = ($th -eq 'dark'); Style-Btn $btnLight; Style-Btn $btnDark
    Update-Badge
    Set-Status
    $form.ResumeLayout($true); $form.Invalidate($true)
}

# ======================= Logica =======================
# ---- tela de atualizacao (sobreposicao) ----
$pnlUpd = Mk-Panel $form 0 46 1060 654 'win'; $pnlUpd.Visible = $false
$uCard = Mk-Card $pnlUpd 250 56 560 520 'card' $script:Reg 12
Mk-Label $uCard 'Atualizar o Larp' 28 20 504 40 'head' 18 $true | Out-Null
$uVer = Mk-Label $uCard '' 28 64 504 22 'acc' 10 $true
$uNotes = New-Object Windows.Forms.TextBox; $uNotes.SetBounds(28, 94, 504, 100); $uNotes.Multiline = $true; $uNotes.ReadOnly = $true; $uNotes.ScrollBars = 'Vertical'; $uNotes.Font = Get-Font 8.5 $false; $uCard.Controls.Add($uNotes); Reg $uNotes 'ctl' | Out-Null
$script:UpdSteps = @()
$un = 'Versão disponível encontrada', 'Baixando o pacote', 'Conferindo a integridade (SHA-256)', 'Fazendo backup e aplicando os arquivos', 'Concluindo'
foreach ($i in 0..4) { $script:UpdSteps += , @((Mk-Label $uCard '' 28 (210 + $i * 26) 24 22 'muted' 10 $true), (Mk-Label $uCard $un[$i] 58 (210 + $i * 26) 470 22 'text' 9.5)) }
$uBar = New-Object LxBar; $uBar.SetBounds(28, 350, 504, 16); $uBar.AccessibleName = 'accfill'; $uCard.Controls.Add($uBar); Reg $uBar 'bar' | Out-Null
$uStat = Mk-Label $uCard '' 28 372 504 20 'muted' 9
$uMsg = Mk-Label $uCard '' 28 398 504 50 'text' 9; $uMsg.AutoEllipsis = $false
$uBtnCancel = Mk-Btn $uCard 'Agora não' 212 460 110 40 'btn' 9.5
$uBtnGo = Mk-Btn $uCard 'Atualizar agora' 332 460 200 40 'btnacc' 10
$script:updBusy = $false; $script:updCancel = $false; $script:updDone = $false
# ---- tela de carregamento (sobreposicao) ----
$pnlLoad = Mk-Panel $form 0 46 1060 654 'win'; $pnlLoad.Visible = $false
$lCard = Mk-Card $pnlLoad 250 90 560 440 'card' $script:Reg 12
Mk-Label $lCard 'Carregando o jogo' 28 20 504 40 'head' 18 $true | Out-Null
$lSub = Mk-Label $lCard '' 28 64 504 40 'acc' 9 $true; $lSub.AutoEllipsis = $false
$script:LoadSteps = @()
$ln2 = 'Iniciando o Larp', 'Lendo o cache de shaders', 'Compilando pipelines', 'Montando as fases de render', 'Abrindo o jogo'
foreach ($i in 0..4) { $script:LoadSteps += , @((Mk-Label $lCard '' 28 (116 + $i * 28) 24 22 'muted' 10 $true), (Mk-Label $lCard $ln2[$i] 58 (116 + $i * 28) 470 22 'text' 9.5)) }
$lBar = New-Object LxBar; $lBar.SetBounds(28, 272, 504, 16); $lBar.AccessibleName = 'accfill'; $lCard.Controls.Add($lBar); Reg $lBar 'bar' | Out-Null
$lStat = Mk-Label $lCard '' 28 294 504 20 'muted' 9
$lMsg = Mk-Label $lCard '' 28 320 504 58 'muted' 8.5; $lMsg.AutoEllipsis = $false
$lBtn = Mk-Btn $lCard 'Ocultar' 332 384 200 40 'btn' 10
$script:LoadPts = New-Object Collections.ArrayList
$script:LoadShown = $false

$script:inSync = $false
$script:Lists = @{ img = $pnlList; adv = (Mk-Panel $pnlF10 0 46 802 424 'win') }
$script:Lists.adv.AutoScroll = $true; $script:Lists.adv.Visible = $false
$script:DynF = @{ img = (New-Object Collections.ArrayList); adv = (New-Object Collections.ArrayList) }
$script:F10Items = @{ img = @(); adv = @() }
$script:F10Rows = @{ img = @{}; adv = @{} }

function ModeName($m) { if ($m -eq 'X') { 'Series X' } else { 'Series S' } }
function Show-Msg($text) {
    $lblMsg.Text = $text
    if ($script:msgTimer) { $script:msgTimer.Stop() }
    $script:msgTimer = New-Object Windows.Forms.Timer; $script:msgTimer.Interval = 3500
    $script:msgTimer.Add_Tick({ $lblMsg.Text = ''; $script:msgTimer.Stop() })
    $script:msgTimer.Start()
}
function Update-Badge {
    $v = $script:HW.Vendor
    switch ($v) {
        'AMD' { $lblBadge.Text = 'AMD RADEON'; $lblBadge.BackColor = Col '#ed1c24'; $lblBadge.ForeColor = [Drawing.Color]::White }
        'NVIDIA' { $lblBadge.Text = 'NVIDIA GEFORCE'; $lblBadge.BackColor = Col '#76b900'; $lblBadge.ForeColor = Col '#0a0d12' }
        default { $lblBadge.Text = "GPU $v".ToUpper(); $lblBadge.BackColor = Col '#6b7280'; $lblBadge.ForeColor = [Drawing.Color]::White }
    }
}
function Set-Status {
    $S = $script:S; $rec = $script:Rec
    $ok = ($S.mode -eq $rec.Mode -and $S.fps -eq $rec.Fps -and -not $S.bdef -and $S.budget -eq $rec.Budget)
    if ($script:HW.Vendor -eq 'NVIDIA') { $ok = $ok -and $S.nvmb -eq $rec.NvMb -and $S.prof -eq $rec.Prof } else { $ok = $ok -and $S.fg -eq 'default' }
    if ($script:Ini) { foreach ($k in $rec.F10.Keys) { if ($script:Ini.ByKey.ContainsKey($k) -and $S.f10[$k] -ne $rec.F10[$k]) { $ok = $false } } }
    if ($ok) { $lblRecState.Text = ([string][char]0x2714) + ' Recomendado aplicado'; $lblRecState.Tag = 'ok' } else { $lblRecState.Text = 'Você alterou valores manualmente'; $lblRecState.Tag = 'warn' }
    if ($script:TC) { Apply-Role $lblRecState }
}

# ---------- aba Recomendado ----------
function Update-RecTab {
    $hw = $script:HW; $rec = $script:Rec
    Update-Badge
    $lblTier.Text = $rec.Tier; $lblGpu.Text = $hw.Gpu
    $k = 'VRAM', 'Driver', 'CPU', 'RAM'
    $v = "$($hw.VramGB) GB", $hw.Driver, "$($hw.Cpu) ($($hw.Cores)n/$($hw.Threads)t)", "$($hw.RamGB) GB"
    foreach ($i in 0..3) { $hwKeys[$i].Text = $k[$i]; $hwVals[$i].Text = $v[$i] }
    $isNv = ($hw.Vendor -eq 'NVIDIA')
    $lblVT.Text = 'Ajustes específicos · ' + $(if ($isNv) { 'NVIDIA' } else { 'AMD' })
    if ($isNv) {
        $vk = 'Upscaler / geração de quadros', 'Perfil NVIDIA (nv-profile)', 'Perfil de shaders'
        $vv = 'DLSS + Frame Generation (Streamline) · Reflex', "$($rec.NvMb) MB (evita Device Lost)", "$($script:PROF[$rec.Prof].N) · $($script:PROF[$rec.Prof].Work) workers, staging $($script:PROF[$rec.Prof].Stage) MB"
    } else {
        $vk = 'Upscaler / geração de quadros', 'FSR frame generation', 'Reflex / DLSS'
        $vv = 'FSR (pacote bin\fsr) · frame generation por FSR', 'versão "default": a mais nova que o driver oferece', 'não se aplicam (só NVIDIA)'
    }
    foreach ($i in 0..2) { $vdKeys[$i].Text = $vk[$i]; $vdVals[$i].Text = $vv[$i] }
    $up = if ($isNv) { 'DLSS' } else { 'FSR' }
    $cc = @(
        @('Modo de console', (ModeName $rec.Mode), $(if ($rec.Mode -eq 'S') { 'indicado para até 12 GB de VRAM' } else { 'indicado para 16 GB ou mais' })),
        @('Taxa de quadros', "$($rec.Fps) fps", $(if ($rec.Fps -lt 60) { "$($rec.Fps) fps constantes (1% estável)" } else { 'meta de 60 fps' })),
        @('Stream budget', "$($rec.Budget) MB", 'limite de VRAM para texturas e geometria'),
        @('Upscaler + frame gen.', "$up · $(Tr $rec.UpM)", $(if ($isNv) { 'geração de quadros 2x com Reflex' } else { 'geração de quadros 2x' }))
    )
    foreach ($i in 0..3) { $cfgCards[$i][1].Text = $cc[$i][0]; $cfgCards[$i][2].Text = $cc[$i][1]; $cfgCards[$i][3].Text = $cc[$i][2] }
    $lblTip.Text = "Menu F10 do jogo: upscaler $up em modo $($rec.Up) (evite ""nativo"") e geração de quadros 2x. Esses valores já ficam preenchidos na aba ""Ajustes manuais""."
    $lblNotes.Text = ($rec.Notes -join "`r`n")
    $lblPath.Text = Get-GameDir
    Set-Status
}

# ---------- aba Ajustes manuais: Básico ----------
function Sync-Basic {
    $S = $script:S; $rec = $script:Rec
    foreach ($c in $script:Reg) {
        if ($c.Tag -eq 'seg' -and $c.AccessibleName -match '^(mode|fps|fg|nvmb|prof|ptarget|plow)\|(.+)$') {
            $c.Selected = ("$($S[$Matches[1]])" -eq $Matches[2]); Style-Btn $c
        }
    }
    $script:inSync = $true
    $numBud.Value = [math]::Min([math]::Max([int]$S.budget, 500), 20000); $chkBud.Checked = [bool]$S.bdef; $numBud.Enabled = -not $S.bdef
    $script:inSync = $false
    $isNv = ($script:HW.Vendor -eq 'NVIDIA')
    $grpNv.Visible = $isNv; $grpAmd.Visible = -not $isNv
    $lblVendTitle.Text = 'Específico · ' + $(if ($isNv) { 'NVIDIA' } else { 'AMD' })
    Set-Rec $lnkMode ('recomendado: ' + (ModeName $rec.Mode)) ($S.mode -ne $rec.Mode) { $script:S.mode = $script:Rec.Mode; Sync-All }
    Set-Rec $lnkFps ("recomendado: $($rec.Fps)") ($S.fps -ne $rec.Fps) { $script:S.fps = $script:Rec.Fps; Sync-All }
    Set-Rec $lnkBud ("recomendado: $($rec.Budget) MB") ($S.bdef -or $S.budget -ne $rec.Budget) { $script:S.bdef = $false; $script:S.budget = $script:Rec.Budget; Sync-All }
    Set-Rec $lnkFg 'recomendado: default' ($S.fg -ne 'default') { $script:S.fg = 'default'; Sync-All }
    Set-Rec $lnkNv ("recomendado: $($rec.NvMb) MB") ($S.nvmb -ne $rec.NvMb) { $script:S.nvmb = $script:Rec.NvMb; Sync-All }
    Set-Rec $lnkProf ('recomendado: ' + $script:PROF[$rec.Prof].N) ($S.prof -ne $rec.Prof) { $script:S.prof = $script:Rec.Prof; Sync-All }
    $lblProfD.Text = $script:PROF[[int]$S.prof].D
}
function Set-SegValue($group, $value) {
    if ($group -in 'fps', 'nvmb', 'prof', 'ptarget', 'plow') { $script:S[$group] = [int]$value } else { $script:S[$group] = [string]$value }
    if ($group -in 'ptarget', 'plow') { $script:Cfg.perfTarget = $script:S.ptarget; $script:Cfg.perfLow = $script:S.plow; if (-not $script:shot) { Write-Cfg }; Sync-Basic; Update-PerfTab; return }
    Sync-All
}
function Sync-All { Sync-Basic; Sync-F10Values; Set-Status }

# ---------- aba Ajustes manuais: F10 ----------
function Get-F10Defs($which) {
    $defs = New-Object Collections.ArrayList
    if (-not $script:Ini) { return $defs }
    $vendor = $script:HW.Vendor; $isNv = ($vendor -eq 'NVIDIA')
    $skip = { param($k) ($k -in 'reflex', 'nvapi_cvv' -and -not $isNv) -or ($k -eq 'antilag2' -and $isNv) }
    $fix = { param($k, $vals) if (-not $isNv -and $k -in 'upscaler', 'frame_generator') { @($vals | Where-Object { $_ -ne 'dlss' }) } else { @($vals) } }
    if ($which -eq 'img') {
        foreach ($k in $script:PTORDER) {
            if ($k -ne '@hdr' -and -not $script:Ini.ByKey.ContainsKey($k)) { continue }
            if (& $skip $k) { continue }
            $p = $script:PT[$k]
            $vals = if ($k -eq '@hdr') { @('off', 'on') } else { & $fix $k $script:Ini.ByKey[$k].Values }
            [void]$defs.Add(@{ Group = $p[0].ToUpper(); Key = $k; Label = $p[1]; Desc = $p[2]; Values = $vals; Locked = ($k -eq 'frame_rate') })
        }
    } else {
        foreach ($e in $script:Ini.Entries) {
            if ($e.Key -in $script:PTORDER) { continue }
            if (& $skip $e.Key) { continue }
            $g = if ($e.Section -eq 'picture') { 'OUTRAS DE IMAGEM' } else { 'NÃO TESTADAS (use por sua conta)' }
            [void]$defs.Add(@{ Group = $g; Key = $e.Key; Label = $e.Label; Desc = $e.Desc; Values = (& $fix $e.Key $e.Values); Locked = $false })
        }
    }
    $defs
}
function Get-RecF10($key) {
    if ($script:Rec.F10.ContainsKey($key)) { return [string]$script:Rec.F10[$key] }
    if ($key -eq '@hdr') { return 'off' }
    'default'
}
function Update-RowRec($which, $key) {
    $row = $script:F10Rows[$which][$key]; if (-not $row) { return }
    $cur = [string]$script:S.f10[$key]; $rec = Get-RecF10 $key
    $differs = (-not $row.Locked) -and ($cur -ne $rec)
    $sb = { $script:S.f10[$key] = $rec; Sync-F10Row $which $key; Set-Status }.GetNewClosure()
    Set-Rec $row.Link ('rec.: ' + (Tr $rec)) $differs $sb -HideSame
}
function Sync-F10Row($which, $key) {
    $row = $script:F10Rows[$which][$key]; if (-not $row) { return }
    $cur = if ($row.Locked) { [string]$script:S.fps } else { [string]$script:S.f10[$key] }
    $disp = Tr $cur
    $script:inSync = $true
    if (-not $row.Combo.Items.Contains($disp)) { [void]$row.Combo.Items.Add($disp) }
    $row.Combo.SelectedItem = $disp
    $script:inSync = $false
    Update-RowRec $which $key
}
function Sync-F10Values { foreach ($w in 'img', 'adv') { foreach ($k in @($script:F10Rows[$w].Keys)) { Sync-F10Row $w $k } } }
function Build-F10($which) {
    $list = $script:Lists[$which]
    $list.SuspendLayout(); $list.Controls.Clear(); $script:DynF[$which].Clear(); $script:F10Rows[$which] = @{}
    $dl = $script:DynF[$which]; $items = New-Object Collections.ArrayList
    $lastGroup = $null
    foreach ($d in (Get-F10Defs $which)) {
        if ($d.Group -ne $lastGroup) {
            $h = Mk-Label $list $d.Group 0 0 780 20 'acc' 8 $true $dl
            [void]$items.Add(@{ T = 'head'; Ctl = $h; Group = $d.Group }); $lastGroup = $d.Group
        }
        $card = Mk-Card $list 0 0 384 64 'card' $dl 8
        Mk-Label $card $d.Label 12 6 224 18 'text' 9 $true $dl | Out-Null
        $ds = Mk-Label $card $d.Desc 12 26 200 36 'muted' 7.5 $false $dl; $ds.AutoEllipsis = $false
        $cb = Mk-Combo $card 240 8 134 $dl; $cb.Name = "$which|$($d.Key)"
        $lk = Mk-Link $card 214 40 160 18 $dl
        $vals = @($d.Values)
        if ($d.Locked) { $cb.Enabled = $false }
        $disp = @($vals | ForEach-Object { Tr $_ })
        if ($disp.Count -gt 0) { $cb.Items.AddRange([object[]]$disp) }
        $cb.Add_SelectedIndexChanged({ param($s, $e)
                if ($script:inSync -or $null -eq $s.SelectedItem) { return }
                $p = $s.Name.Split('|', 2); $script:S.f10[$p[1]] = TrBack ([string]$s.SelectedItem)
                Update-RowRec $p[0] $p[1]; Set-Status })
        $script:F10Rows[$which][$d.Key] = @{ Combo = $cb; Link = $lk; Locked = $d.Locked }
        [void]$items.Add(@{ T = 'row'; Ctl = $card; Group = $d.Group; Text = ("$($d.Key) $($d.Label) $($d.Desc)").ToLower() })
    }
    $script:F10Items[$which] = $items
    $list.ResumeLayout($true)
    foreach ($c in $dl) { Apply-Role $c }
    Sync-F10Values
    Layout-F10 $which
}
function Layout-F10($which) {
    $list = $script:Lists[$which]; $items = $script:F10Items[$which]
    $f = $txtFilter.Text.Trim().ToLower()
    $list.SuspendLayout()
    $y = 0; $col = 0
    foreach ($it in $items) {
        if ($it.T -eq 'head') {
            $any = @($items | Where-Object { $_.T -eq 'row' -and $_.Group -eq $it.Group -and (-not $f -or $_.Text.Contains($f)) }).Count -gt 0
            if ($col -eq 1) { $col = 0; $y += 72 }
            $it.Ctl.Visible = $any
            if ($any) { $it.Ctl.Location = New-Object Drawing.Point(0, ($y + 4)); $y += 28 }
        } else {
            $show = (-not $f -or $it.Text.Contains($f))
            $it.Ctl.Visible = $show
            if ($show) { $it.Ctl.Location = New-Object Drawing.Point(($col * 394), $y); $col++; if ($col -eq 2) { $col = 0; $y += 72 } }
        }
    }
    if ($col -eq 1) { $y += 72 }
    $list.AutoScrollMinSize = New-Object Drawing.Size(0, ($y + 8))
    $list.ResumeLayout($true)
}
function Show-Sub($sub) {
    $script:S.sub = $sub
    foreach ($k in $subBtns.Keys) { $subBtns[$k].Selected = ($k -eq $sub); Style-Btn $subBtns[$k] }
    $pnlBasic.Visible = ($sub -eq 'basic'); $pnlF10.Visible = ($sub -ne 'basic')
    if ($sub -ne 'basic') {
        if (-not $script:Ini) {
            $lblF10Note.Text = 'O settings.ini do jogo ainda não existe. Abra o jogo uma vez para ele ser criado e depois volte aqui.'
            foreach ($w in 'img', 'adv') { $script:Lists[$w].Visible = $false }
            return
        }
        $lblF10Note.Text = $(if ($sub -eq 'adv') { 'Todas as outras opções do settings.ini (nomes originais do jogo). As marcadas como "não testadas" podem não ter efeito: use por sua conta.' } else { 'Gravadas em data\<jogo>\settings.ini, as mesmas opções do menu F10. "padrão do jogo" deixa o valor original. Valem ao abrir o jogo e também dentro dele.' })
        if (-not $script:F10Items[$sub] -or $script:F10Items[$sub].Count -eq 0) { Build-F10 $sub } else { Layout-F10 $sub }
        $script:Lists.img.Visible = ($sub -eq 'img'); $script:Lists.adv.Visible = ($sub -eq 'adv')
    }
}
function Show-Tab($tab) {
    $script:S.tab = $tab
    foreach ($k in $navTabs.Keys) { $navTabs[$k].Selected = ($k -eq $tab); Style-Btn $navTabs[$k] }
    $pnlRec.Visible = ($tab -eq 'rec'); $pnlMan.Visible = ($tab -eq 'manual'); $pnlOpt.Visible = ($tab -eq 'opt'); $pnlPerf.Visible = ($tab -eq 'perf'); $pnlChk.Visible = ($tab -eq 'check')
    if ($tab -eq 'manual') { Show-Sub $script:S.sub }
    if ($tab -eq 'check') { Update-Checks }
    if ($tab -eq 'opt') { Update-OptTab }
    if ($tab -eq 'perf') { Update-PerfTab }
}
function Update-Checks {
    $chkList.Controls.Clear(); $script:Dyn.Clear()
    $items = @(Get-Checks); $y = 10; $warn = 0; $err = 0
    foreach ($c in $items) {
        $role = switch ($c.L) { 'ok' { 'ok' } 'warn' { 'warn' } 'err' { 'err' } default { 'muted' } }
        $sym = switch ($c.L) { 'ok' { [string][char]0x2714 } 'warn' { [string][char]0x26A0 } 'err' { [string][char]0x2716 } default { 'i' } }
        $a = Mk-Label $chkList $sym 16 $y 22 22 $role 10 $true $script:Dyn
        $b = Mk-Label $chkList $c.T 44 $y 740 22 'text' 9.5 $false $script:Dyn
        $a.TextAlign = 'MiddleCenter'; $b.TextAlign = 'MiddleLeft'
        $y += 29; if ($c.L -eq 'warn') { $warn++ } elseif ($c.L -eq 'err') { $err++ }
    }
    foreach ($c in $script:Dyn) { Apply-Role $c }
    $lblChkSum.Text = "$($items.Count - $warn - $err) ok · $warn aviso(s) · $err erro(s)"
    $items
}

# ---------- aba Otimizar ----------
function Get-LastFps {
    $log = Join-Path $here 'logs\play.log'
    if (-not (Test-Path $log)) { return $null }
    $m = [regex]::Matches((Get-Content $log -Raw), 'in the world ([\d\.]+) fps') | Select-Object -Last 1
    if ($m) { [double]::Parse($m.Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture) } else { $null }
}
function Test-PresetActive($key) {
    $pr = $script:PRESETS[$key]; $any = $false
    foreach ($k in $pr.F10.Keys) {
        if ($script:Ini -and $script:Ini.ByKey.ContainsKey($k)) { $any = $true; if ([string]$script:S.f10[$k] -ne [string]$pr.F10[$k]) { return $false } }
    }
    $any
}
function Update-OptTab {
    $fps = Get-LastFps; $hw = $script:HW
    $sug = $null
    if ($null -ne $fps) {
        $tg = [double]$script:S.ptarget; $sug = if ($fps -lt $tg * 0.8) { 'max' } elseif ($fps -lt $tg * 1.05) { 'perf' } elseif ($fps -lt $tg * 1.5) { 'balanced' } else { 'quality' }
        $lblOptInfo.Text = ("Seu último fps médio dentro do jogo foi {0:N1} na {1} ({2} GB). Sugestão: {3}. Escolha um preset, clique em Aplicar e depois em Salvar ou JOGAR; a aba Ajustes manuais mostra cada valor e permite desfazer." -f $fps, $hw.Gpu, $hw.VramGB, $script:PRESETS[$sug].N)
    } else {
        $lblOptInfo.Text = "Ainda não há medição de fps (jogue um pouco e volte aqui). Para uma $($hw.Gpu) de $($hw.VramGB) GB, o preset Equilibrado ou Desempenho costuma ser o ponto de partida."
    }
    foreach ($k in $script:PRESETS.Keys) {
        $pr = $script:PRESETS[$k]; $card = $script:OptCards[$k]
        $lines = @(); foreach ($f in $pr.F10.Keys) { $lines += ("{0} = {1}" -f $f, (Tr ([string]$pr.F10[$f]))) }
        if ($lines.Count -gt 5) { $more = $lines.Count - 5; $lines = @($lines[0..4]) + "… e mais $more (veja em Ajustes manuais)" }
        $card.Changes.Text = ($lines -join '  ·  ')
        $active = Test-PresetActive $k
        $card.Status.Text = $(if ($active) { ([string][char]0x2714) + ' ativo' } elseif ($k -eq $sug) { 'sugerido' } else { '' })
        $card.Status.Tag = $(if ($active) { 'ok' } else { 'acc' }); if ($script:TC) { Apply-Role $card.Status }
        $card.Btn.Enabled = [bool]$script:Ini
    }
    $cpo = Get-CompileProfile $hw.RamGB
    $tips = @(
        ('Compilação de shaders: ' + $cpo.Text),
        'Dicas que não dependem do launcher:',
        '• Atualize o driver da placa e feche navegador e outros programas pesados antes de jogar.',
        '• Ligue o Modo de Jogo do Windows e deixe o plano de energia em Alto desempenho.',
        '• Rode o 2b-Optional-Defender-Exclusion-RunAsAdmin.bat (na pasta do Larp) para o Defender não escanear o jogo; pode reduzir travadas.',
        '• Se o fps cair depois de uma hora de jogo, feche e abra o jogo de novo (problema conhecido da versão de teste).'
    )
    if ($hw.VramGB -le 8.5) { $tips += '• Com 8 GB de VRAM ou menos, use o preset Desempenho e confira o painel F9 (linha VRAM) durante o jogo.' }
    $lblOptTips.Text = ($tips -join "`r`n")
}
function Apply-Preset($key) {
    if (-not $script:Ini) { return }
    $pr = $script:PRESETS[$key]
    foreach ($k in $pr.F10.Keys) { if ($script:Ini.ByKey.ContainsKey($k)) { $script:S.f10[$k] = [string]$pr.F10[$k] } }
    Sync-All; Update-OptTab
    $extra = if ($pr.Note) { "`r`n`r`n" + $pr.Note } else { '' }
    Show-Msg ("Preset " + $pr.N + " aplicado")
    if ($pr.Note) { [void][Windows.Forms.MessageBox]::Show($pr.Note + "`r`n`r`nClique em Salvar ou JOGAR para gravar. Para desfazer, use ""Aplicar recomendado"" ou o preset Equilibrado.", 'Larp Launcher', 'OK', 'Information') }
}
# ---------- Desempenho: analise do log (regras fixas, sem IA) ----------
$script:sessDir = Join-Path $lxDir 'sessions'
$script:Live = $null
$script:ModeOrder = @('native', 'ultra quality', 'quality', 'balanced', 'performance', 'ultra performance')
$script:reHost = [regex]'larp_gpu::host: ([\d\.]+) fps, ([\d\.]+) ms/frame .*?(\d+) draws/frame; dropped per frame: (\d+) without a host pipeline \((\d+) being made\).*?card about (\d+)% busy'
$script:reTimes = [regex]'times between presents over (\d+) frames: shortest ([\d\.]+) ms, median ([\d\.]+), 95th percentile ([\d\.]+), 99th ([\d\.]+), longest ([\d\.]+)'
$script:reMem = [regex]"card's own in use (\d+) MB of a budget of (\d+) MB"
$script:reQueue = [regex]'queued listed=(\d+) queued=(\d+)'
$script:reErr = [regex]'(?i:0x887A0005|device (lost|removed)|out of memory|panicked)|\sERROR\s'
function New-LogState { @{ Samples = (New-Object Collections.ArrayList); Pending = $null; Errors = 0; First = $null; Last = $null; Pos = [long]0; Rest = ''; MinTs = $null; Queue = 0; PipesDone = $false; PhasesDone = $false } }
function Add-LogLines($st, $lines) {
    $inv = [Globalization.CultureInfo]::InvariantCulture
    foreach ($ln in $lines) {
        if ($ln.Length -lt 30) { continue }
        $ts = $ln.Substring(0, 19)
        if ($st.MinTs -and [string]::CompareOrdinal($ts, $st.MinTs) -lt 0) { continue }
        if (-not $st.First) { $st.First = $ts }; $st.Last = $ts
        if ($ln.Contains('pipeline::make:')) {
            $m = $script:reQueue.Match($ln); if ($m.Success) { $st.Queue = [int]$m.Groups[1].Value }
            if ($ln.Contains('every queued one is made')) { $st.PipesDone = $true }
            if ($ln.Contains('render phases are built')) { $st.PhasesDone = $true }
            continue
        }
        if ($ln.Contains('larp_gpu::host:')) {
            $m = $script:reHost.Match($ln)
            if ($m.Success) {
                $s = @{ Fps = [double]::Parse($m.Groups[1].Value, $inv); Draws = [int]$m.Groups[3].Value; Dropped = [int]$m.Groups[4].Value; Making = [int]$m.Groups[5].Value; Busy = [int]$m.Groups[6].Value; Med = $null; P99 = $null; Longest = $null; Vram = $null; Budget = $null }
                if ($st.Pending) { $s.Med = $st.Pending.Med; $s.P99 = $st.Pending.P99; $s.Longest = $st.Pending.Longest; $st.Pending = $null }
                [void]$st.Samples.Add($s); continue
            }
            $m = $script:reTimes.Match($ln)
            if ($m.Success) { $st.Pending = @{ Med = [double]::Parse($m.Groups[3].Value, $inv); P99 = [double]::Parse($m.Groups[5].Value, $inv); Longest = [double]::Parse($m.Groups[6].Value, $inv) }; continue }
            $m = $script:reMem.Match($ln)
            if ($m.Success -and $st.Samples.Count -gt 0) { $l = $st.Samples[$st.Samples.Count - 1]; $l.Vram = [int]$m.Groups[1].Value; $l.Budget = [int]$m.Groups[2].Value }
            continue
        }
        if ($script:reErr.IsMatch($ln)) { $st.Errors++ }
    }
}
function Read-LogIncremental($path, $st) {
    $fs = [IO.File]::Open($path, 'Open', 'Read', 'ReadWrite')
    try {
        if ($st.Pos -gt $fs.Length) { $st.Pos = 0; $st.Rest = ''; $st.Samples.Clear(); $st.Errors = 0 }
        [void]$fs.Seek($st.Pos, 'Begin'); $n = [int]($fs.Length - $st.Pos); $buf = New-Object byte[] $n
        $got = 0; while ($got -lt $n) { $r = $fs.Read($buf, $got, $n - $got); if ($r -le 0) { break }; $got += $r }
        $st.Pos = $fs.Length
    } finally { $fs.Close() }
    $txt = $st.Rest + [Text.Encoding]::UTF8.GetString($buf, 0, $got)
    $parts = $txt -split "`n"
    $st.Rest = $parts[$parts.Count - 1]
    if ($parts.Count -gt 1) { Add-LogLines $st ($parts[0..($parts.Count - 2)] | ForEach-Object { $_.TrimEnd("`r") }) }
}
function Read-LogFull($path) {
    $st = New-LogState; Read-LogIncremental $path $st
    if ($st.Rest) { Add-LogLines $st @($st.Rest.TrimEnd("`r")); $st.Rest = '' }
    $st
}
function Clamp($v, $a, $b) { [math]::Min([math]::Max($v, $a), $b) }
function Get-Perf($st) {
    $w = @($st.Samples | Where-Object { $_.Draws -ge 300 })
    $n = $w.Count
    $o = [ordered]@{ Enough = $false; N = $n; Errors = $st.Errors; Start = $st.First; End = $st.Last }
    if ($n -lt 12) { return [pscustomobject]$o }
    $target = [double]$script:S.ptarget; if ($target -lt 20) { $target = 40 }; $lowT = [double]$script:S.plow; if ($lowT -lt 15) { $lowT = 30 }
    $fps = @($w | ForEach-Object { $_.Fps }); $avg = ($fps | Measure-Object -Average).Average
    $sorted = $fps | Sort-Object; $p10 = $sorted[[int][math]::Floor(0.1 * ($n - 1))]
    $busy = (($w | ForEach-Object { $_.Busy }) | Measure-Object -Average).Average
    $tm = @($w | Where-Object { $null -ne $_.Med })
    $ratio = 1.0
    $low1 = $avg; $frac = 1.0
    if ($tm.Count -gt 0) { $mm = ($tm | ForEach-Object { $_.Med } | Measure-Object -Average).Average; $pp = ($tm | ForEach-Object { $_.P99 } | Measure-Object -Average).Average; if ($mm -gt 0) { $ratio = $pp / $mm }; if ($pp -gt 0) { $low1 = [math]::Min($avg, 1000 / $pp) }; $limit = 1000 / $lowT * 1.05; $frac = @($tm | Where-Object { $_.P99 -le $limit }).Count / $tm.Count }
    $vm = @($w | Where-Object { $_.Budget }); $vpk = 0.0; $vb = 0
    if ($vm.Count -gt 0) { $vpk = ($vm | ForEach-Object { $_.Vram / $_.Budget } | Measure-Object -Maximum).Maximum; $vb = $vm[0].Budget }
    $drop = @($w | Where-Object { $_.Dropped -gt 0 }).Count / $n
    $third = [math]::Max(4, [int]($n / 3)); $trend = 1.0
    if ($n -ge 30) { $f1 = ($fps[0..($third - 1)] | Measure-Object -Average).Average; $f2 = ($fps[($n - $third)..($n - 1)] | Measure-Object -Average).Average; if ($f1 -gt 0) { $trend = $f2 / $f1 } }
    $pFlu = 5.5 * [math]::Pow((Clamp ($avg / $target) 0 1), 1.4)
    $s1 = 1 - (Clamp (($ratio - 1.25) / 1.75) 0 1); $s2 = Clamp ($p10 / [math]::Max($avg, 1)) 0 1
    $pSta = 2.5 * (0.5 * [math]::Pow((Clamp ($low1 / $lowT) 0 1), 1.2) + 0.3 * $frac + 0.2 * $s1)
    $pVr = if ($vpk -le 0.80) { 1.0 } elseif ($vpk -ge 0.97) { 0 } else { 1.0 * (0.97 - $vpk) / 0.17 }
    $pSh = 0.7 * (1 - (Clamp ($drop * 4) 0 1))
    $pSf = if ($st.Errors -eq 0) { 0.3 } else { 0 }
    $score = $pFlu + $pSta + $pVr + $pSh + $pSf
    if ($st.Errors -gt 0) { $score = [math]::Min($score, 4) }; if ($avg -lt $target * 0.7) { $score = [math]::Min($score, 7.0) }; if ($low1 -lt $lowT * 0.95) { $score = [math]::Min($score, 8.0) }; if ($low1 -lt $lowT * 0.8) { $score = [math]::Min($score, 6.5) }
    $score = [math]::Round($score, 1)
    $label = if ($score -ge 8.5) { 'Excelente' } elseif ($score -ge 7.5) { 'Bom' } elseif ($score -ge 5.5) { 'Razoável' } elseif ($score -ge 3.5) { 'Fraco' } else { 'Ruim' }
    $o.Enough = $true; $o.Low1 = [math]::Round($low1, 1); $o.Frac = $frac; $o.Target = $target; $o.LowTarget = $lowT; $o.AvgFps = [math]::Round($avg, 1); $o.P10 = [math]::Round($p10, 1); $o.Busy = [math]::Round($busy); $o.P99Ratio = [math]::Round($ratio, 2)
    $o.VramPeak = $vpk; $o.VramBudget = $vb; $o.DropFrac = $drop; $o.Trend = $trend
    $o.Parts = @(@($pFlu, 5.5), @($pSta, 2.5), @($pVr, 1.0), @($pSh, 0.7), @($pSf, 0.3)); $o.Score = $score; $o.Label = $label
    [pscustomobject]$o
}
function Get-ModeStep($cur, $dir) {
    $i = [array]::IndexOf($script:ModeOrder, $cur); if ($i -lt 0) { $i = 3 }
    $j = $i + $dir; if ($j -lt 0 -or $j -ge $script:ModeOrder.Count) { return $null }
    $script:ModeOrder[$j]
}
function Get-Suggestions($p) {
    $L = New-Object Collections.ArrayList
    if (-not $p.Enough) { return $L }
    $S = $script:S; $rec = $script:Rec
    $has = { param($k) $script:Ini -and $script:Ini.ByKey.ContainsKey($k) }
    $mode = [string]$S.f10['upscaler_mode']; $fg = [string]$S.f10['frame_generation']; $up = [string]$S.f10['upscaler']
    $tex = [string]$S.f10['texture_detail']
    function sug($t, $acts) { [void]$L.Add(@{ Text = $t; Actions = @($acts) }) }
    if ($p.Errors -gt 0) {
        $nb = if ($S.bdef) { $rec.Budget } else { [int]([math]::Floor($S.budget * 0.85 / 100) * 100) }
        sug "O log registrou erro (device lost, falta de memória ou panic). Reduza o stream_budget para $nb MB e use o modo do upscaler mais baixo." @(@{ Type = 'budget'; Value = $nb })
    }
    if ($p.Busy -ge 90 -and ($p.AvgFps -lt $p.Target * 0.92 -or $p.Low1 -lt $p.LowTarget * 0.97)) {
        $nx = Get-ModeStep $mode 1
        if ($nx) { sug ("A GPU ficou a {0}%, com fps médio {5} (meta {6}) e 1% low {1} (meta {2}): o limite é a placa. Baixe o modo do upscaler de ""{3}"" para ""{4}""." -f $p.Busy, $p.Low1, $p.LowTarget, (Tr $(if ($mode -in $script:ModeOrder) { $mode } else { 'balanced' })), (Tr $nx), $p.AvgFps, $p.Target) @(@{ Type = 'f10'; Key = 'upscaler_mode'; Value = $nx }) }
        else {
            $acts = @(); if (& $has 'resolution') { $acts += @{ Type = 'f10'; Key = 'resolution'; Value = '1664x936' } }; if (& $has 'directional_shadow_quality') { $acts += @{ Type = 'f10'; Key = 'directional_shadow_quality'; Value = 'low' } }
            sug ("A GPU está no limite ({0}%) mesmo no menor modo do upscaler. Reduza a resolução para 1664x936 e as sombras do sol para baixo." -f $p.Busy) $acts
        }
    }
    if ($fg -in 'off', 'default', '' -and $p.AvgFps -lt $p.Target -and $up -ne 'off' -and (& $has 'frame_generation')) {
        sug "A geração de quadros está desligada e o fps médio é $($p.AvgFps). Ligar a geração 2x deixa a imagem mais fluida (com um pouco mais de latência)." @(@{ Type = 'f10'; Key = 'frame_generation'; Value = '2x' })
    }
    if ($p.Busy -lt 75 -and $p.AvgFps -lt $p.Target * 0.85) {
        $acts = @(); if ((& $has 'texture_detail') -and $tex -in 'default', 'full') { $acts += @{ Type = 'f10'; Key = 'texture_detail'; Value = '1 level down' } }
        sug ("A GPU ficou a só {0}%: o gargalo parece ser CPU ou carregamento de texturas, não a placa. Feche programas em segundo plano; reduzir o detalhe de textura alivia o streaming." -f $p.Busy) $acts
    }
    if ($p.VramPeak -ge 0.92) {
        $nb = if ($S.bdef) { $rec.Budget } else { [int]([math]::Floor($S.budget * 0.85 / 100) * 100) }
        $acts = @(@{ Type = 'budget'; Value = $nb }); if ((& $has 'texture_detail') -and $tex -in 'default', 'full') { $acts += @{ Type = 'f10'; Key = 'texture_detail'; Value = '1 level down' } }
        sug ("A VRAM chegou a {0:P0} do orçamento: risco de travadas e crash. Reduza o stream_budget para {1} MB e o detalhe de textura em 1 nível." -f $p.VramPeak, $nb) $acts
    } elseif ($p.VramPeak -gt 0 -and $p.VramPeak -lt 0.60 -and -not $S.bdef -and $S.budget -lt $rec.Budget * 0.8) {
        sug ("Sobrou VRAM (pico de {0:P0}). Você pode subir o stream_budget para {1} MB para texturas mais nítidas." -f $p.VramPeak, $rec.Budget) @(@{ Type = 'budget'; Value = $rec.Budget })
    }
    if ($p.P99Ratio -ge 2.0) {
        if ($p.DropFrac -gt 0.02) { sug 'Houve quadros sem pipeline (shaders ainda sendo compilados). Deixe o jogo aberto até a barra de pipelines terminar; as próximas sessões ficam mais lisas.' @() }
        else { sug ("Os picos de tempo de quadro são grandes (p99 = {0}x a mediana). Ligue o Modo de Jogo do Windows, feche apps em segundo plano e reinicie o jogo a cada ~1 hora." -f $p.P99Ratio) @() }
    }
    if ($p.Trend -lt 0.85) { sug ("O fps caiu {0:P0} ao longo da sessão (problema conhecido da versão de teste). Reinicie o jogo a cada 60 minutos." -f (1 - $p.Trend)) @() }
    if ($p.LowTarget -le 30 -and $p.AvgFps -ge 33 -and $p.Low1 -lt $p.LowTarget -and [int]$S.fps -gt 30) { sug ("O jogo roda a {0} fps em média, mas o 1% low é {1}. Limitar o jogo a 30 fps deixa o ritmo dos quadros constante e sobra folga na GPU." -f $p.AvgFps, $p.Low1) @(@{ Type = 'fps'; Value = 30 }) }
    if ($L.Count -eq 0) {
        $nx = Get-ModeStep $mode -1
        if ($p.Score -ge 8.5 -and $nx -and (& $has 'upscaler_mode')) { sug ("Desempenho ótimo. Se quiser mais qualidade de imagem, suba o modo do upscaler para ""{0}"" e meça de novo." -f (Tr $nx), $p.AvgFps, $p.Target) @(@{ Type = 'f10'; Key = 'upscaler_mode'; Value = $nx }) }
        else { sug 'Nenhuma melhoria óbvia nesta sessão.' @() }
    }
    $L
}
function Apply-Sugg($acts) {
    foreach ($a in $acts) {
        if ($a.Type -eq 'f10' -and $script:Ini -and $script:Ini.ByKey.ContainsKey($a.Key)) { $script:S.f10[$a.Key] = [string]$a.Value }
        elseif ($a.Type -eq 'fps') { $script:S.fps = [int]$a.Value }
        elseif ($a.Type -eq 'budget') { $script:S.bdef = $false; $script:S.budget = [int]$a.Value }
    }
    Sync-All; Update-PerfTab; Show-Msg 'Sugestão aplicada: clique em Salvar ou JOGAR'
}
function Read-Hist {
    $f = Join-Path $script:sessDir 'history.json'
    if (-not (Test-Path $f)) { return @() }
    try { $raw = Get-Content $f -Raw | ConvertFrom-Json } catch { return @() }
    $out = New-Object Collections.ArrayList
    function Walk-Hist($o) {
        foreach ($x in @($o)) {
            if ($null -eq $x) { continue }
            if ($x -is [array]) { Walk-Hist $x }
            elseif ($x.PSObject.Properties['File'] -and $x.File -is [string]) { [void]$out.Add($x) }
            elseif ($x.PSObject.Properties['value']) { Walk-Hist $x.value }
        }
    }
    Walk-Hist $raw
    $seen = @{}; $res = New-Object Collections.ArrayList
    foreach ($e in $out) { if (-not $seen.ContainsKey($e.File)) { $seen[$e.File] = 1; [void]$res.Add($e) } }
    @($res | Sort-Object When)
}
function Write-Hist($list) {
    $arr = New-Object Collections.ArrayList
    foreach ($e in $list) { [void]$arr.Add([pscustomobject]@{ Key = [string]$e.Key; File = [string]$e.File; When = [string]$e.When; Enough = [bool]$e.Enough; Score = $e.Score; AvgFps = $e.AvgFps; Busy = $e.Busy; Mode = [string]$e.Mode; FG = [string]$e.FG; Budget = [string]$e.Budget }) }
    ConvertTo-Json -InputObject ([object[]]$arr.ToArray()) -Depth 4 | Set-Content -Encoding UTF8 (Join-Path $script:sessDir 'history.json')
}
function Reconcile-Hist {
    if (-not (Test-Path $script:sessDir)) { return }
    $f = Join-Path $script:sessDir 'history.json'
    $hist = @(Read-Hist); $have = @{}; foreach ($e in $hist) { $have[$e.File] = 1 }
    $new = @()
    foreach ($lf in (Get-ChildItem $script:sessDir -Filter 'play-*.log' -ErrorAction SilentlyContinue)) {
        if ($have.ContainsKey($lf.Name)) { continue }
        $perf = Get-Perf (Read-LogFull $lf.FullName)
        $new += [pscustomobject]@{ Key = "$($lf.LastWriteTimeUtc.Ticks)"; File = $lf.Name; When = $lf.LastWriteTime.ToString('s'); Enough = $perf.Enough; Score = $(if ($perf.Enough) { $perf.Score } else { $null }); AvgFps = $(if ($perf.Enough) { $perf.AvgFps } else { $null }); Busy = $(if ($perf.Enough) { $perf.Busy } else { $null }); Mode = '-'; FG = '-'; Budget = '-' }
    }
    $broken = (Test-Path $f) -and ((Get-Content $f -Raw) -match '"value"')
    if ($new.Count -gt 0 -or $broken) { Write-Hist (@($hist) + @($new) | Sort-Object When) }
}function Sync-Sessions {
    try { Reconcile-Hist } catch {}
    $log = Join-Path $here 'logs\play.log'
    if (-not (Test-Path $log) -or (Get-Process larp -ErrorAction SilentlyContinue)) { return }
    $fi = Get-Item $log; if ($fi.Length -lt 4000) { return }
    New-Item -ItemType Directory -Force $script:sessDir | Out-Null
    $hist = @(Read-Hist); $key = "$($fi.LastWriteTimeUtc.Ticks)"
    if (@($hist | Where-Object { "$($_.Key)" -eq $key }).Count -gt 0) { return }
    $dest = 'play-' + $fi.LastWriteTime.ToString('yyyyMMdd-HHmmss') + '.log'
    Copy-Item $log (Join-Path $script:sessDir $dest) -Force
    $perf = Get-Perf (Read-LogFull (Join-Path $script:sessDir $dest))
    $e = [pscustomobject]@{ Key = $key; File = $dest; When = $fi.LastWriteTime.ToString('s'); Enough = $perf.Enough; Score = $(if ($perf.Enough) { $perf.Score } else { $null }); AvgFps = $(if ($perf.Enough) { $perf.AvgFps } else { $null })
        Busy = $(if ($perf.Enough) { $perf.Busy } else { $null }); Mode = [string]$script:S.f10['upscaler_mode']; FG = [string]$script:S.f10['frame_generation']; Budget = $(if ($script:S.bdef) { 'padrão' } else { "$($script:S.budget)" }) }
    $hist = @($hist) + @($e)
    if ($hist.Count -gt 30) { foreach ($o in $hist[0..($hist.Count - 31)]) { Remove-Item (Join-Path $script:sessDir $o.File) -Force -ErrorAction SilentlyContinue }; $hist = @($hist[($hist.Count - 30)..($hist.Count - 1)]) }
    Write-Hist $hist
}
function Update-PerfTab {
    $live = $script:Live; $perf = $null; $src = ''
    if ($live) { $perf = Get-Perf $live.St; $src = 'ao vivo' }
    else {
        try { Sync-Sessions } catch {}
        $h = @(Read-Hist); $path = $null
        if ($h.Count -gt 0) { $path = Join-Path $script:sessDir $h[-1].File; $src = 'última sessão (' + ([datetime]$h[-1].When).ToString('dd/MM HH:mm') + ')' }
        elseif (Test-Path (Join-Path $here 'logs\play.log')) { $path = Join-Path $here 'logs\play.log'; $src = 'log atual' }
        if ($path -and (Test-Path $path)) { $perf = Get-Perf (Read-LogFull $path) }
    }
    # limpar sugestoes anteriores
    foreach ($c in @($script:DynS)) { $c.Parent.Controls.Remove($c); $c.Dispose() }; $script:DynS.Clear()
    if (-not $perf) { $lblScore.Text = '--'; $lblScore.Tag = 'muted'; $lblScoreTxt.Text = 'Sem dados'; $lblScoreSub.Text = 'Jogue uma sessão e volte aqui: o launcher lê o log do Larp (play.log).'; $lblPerfInfo.Text = 'Nenhum log de sessão encontrado.'; $lblMetrics.Text = ''; foreach ($b in $script:PerfBars) { $b[1].Ratio = 0; $b[1].Invalidate(); $b[2].Text = '' }; Apply-Role $lblScore; $lblHist.Text = ''; return }
    $lblPerfInfo.Text = $(if ($live) { ([string][char]0x25CF) + " Jogo em execução, monitorando ao vivo ($($perf.N) amostras no mundo). A nota é parcial até o fim da sessão." } else { "Analisando: $src." })
    if (-not $perf.Enough) {
        $lblScore.Text = '--'; $lblScore.Tag = 'muted'; Apply-Role $lblScore; $lblScoreTxt.Text = 'Poucos dados'
        $lblScoreSub.Text = "Só $($perf.N) amostras dentro do mundo. É preciso pelo menos 1 minuto jogando (fora do menu)."
        $lblMetrics.Text = ''; foreach ($b in $script:PerfBars) { $b[1].Ratio = 0; $b[1].Invalidate(); $b[2].Text = '' }
    } else {
        $lblScore.Text = ('{0:N1}' -f $perf.Score); $lblScore.Tag = $(if ($perf.Score -ge 7.5) { 'ok' } elseif ($perf.Score -ge 4.5) { 'warn' } else { 'err' }); Apply-Role $lblScore
        $lblScoreTxt.Text = $perf.Label; $lblScoreSub.Text = "média $($perf.AvgFps) (meta $($perf.Target))  ·  1% low $($perf.Low1) (meta $($perf.LowTarget))`r`nGPU $($perf.Busy)%"
        foreach ($i in 0..4) {
            $pt = $perf.Parts[$i][0]; $mx = $perf.Parts[$i][1]; $r = Clamp ($pt / $mx) 0 1
            $b = $script:PerfBars[$i]; $b[1].Ratio = [math]::Max(0.03, $r)
            $b[1].AccessibleName = $(if ($r -ge 0.75) { 'okfill' } elseif ($r -ge 0.45) { 'warnfill' } else { 'errfill' }); Apply-Role $b[1]
            $b[2].Text = ('{0:N1}/{1}' -f $pt, $mx)
        }
        $vtxt = if ($perf.VramPeak -gt 0) { ('{0:P0} de {1} MB' -f $perf.VramPeak, $perf.VramBudget) } else { 'sem dado' }
        $lblMetrics.Text = ("média {0} fps  ·  1% low {1} fps  ·  constância {2:P0} das janelas com 1% low ≥ meta  ·  GPU {3}%  ·  VRAM pico {4}  ·  tendência {5:P0}" -f $perf.AvgFps, $perf.Low1, $perf.Frac, $perf.Busy, $vtxt, $perf.Trend)
        # sugestoes
        $sg = @(Get-Suggestions $perf); $y = 34
        foreach ($s in ($sg | Select-Object -First 4)) {
            $t = Mk-Label $sgCard ([string][char]0x2022 + ' ' + $s.Text) 16 $y 690 34 'text' 8.5 $false $script:DynS; $t.AutoEllipsis = $false
            if ($s.Actions.Count -gt 0) {
                $bt = Mk-Btn $sgCard 'Aplicar' 712 ($y + 3) 76 26 'btn' 8.5 $true $script:DynS
                $acts = $s.Actions; $bt.Add_Click({ param($sn, $ev) Apply-Sugg $script:SuggMap[$sn.Name] }); $script:uid++; $bt.Name = "sg$($script:uid)"
                if (-not $script:SuggMap) { $script:SuggMap = @{} }; $script:SuggMap[$bt.Name] = $acts
            }
            $y += 34
        }
        foreach ($c in $script:DynS) { Apply-Role $c }
    }
    # historico
    $h = @(Read-Hist); $lines = @(); $prev = $null
    foreach ($e in $h) {
        $arrow = ' '; if ($prev -ne $null -and $e.Score -ne $null) { if ($e.Score -gt $prev + 0.3) { $arrow = [string][char]0x25B2 } elseif ($e.Score -lt $prev - 0.3) { $arrow = [string][char]0x25BC } else { $arrow = '=' } }
        $txt = if ($e.Enough) { ('nota {0,4:N1} {1}  fps {2,5}  GPU {3,3}%' -f $e.Score, $arrow, $e.AvgFps, $e.Busy) } else { 'poucos dados' }
        $lines += ('{0}  {1}   upscaler={2} fg={3} budget={4}' -f ([datetime]$e.When).ToString('dd/MM HH:mm'), $txt, $e.Mode, $e.FG, $e.Budget)
        if ($e.Score -ne $null) { $prev = $e.Score }
    }
    $lblHist.Text = $(if ($lines.Count) { (@($lines | Select-Object -Last 4) -join "`r`n") } else { 'Ainda sem sessões registradas.' })
}
function Start-Monitor {
    $st = New-LogState; $st.MinTs = (Get-Date).ToUniversalTime().AddSeconds(-3).ToString('yyyy-MM-ddTHH:mm:ss')
    $script:Live = @{ St = $st; Seen = $false; Start = Get-Date; Path = (Join-Path $here 'logs\play.log.err') }
    $btnPlay.Enabled = $false; $btnPlay.Text = 'JOGANDO...'
    if (-not $script:LiveTimer) { $script:LiveTimer = New-Object Windows.Forms.Timer; $script:LiveTimer.Interval = 4000; $script:LiveTimer.Add_Tick({ Monitor-Tick }) }
    $script:LiveTimer.Interval = 1500; $script:LiveTimer.Start(); Show-Tab 'perf'
    if ((Get-CompileProfile $script:HW.RamGB).Available) { Show-LoadScreen }
}
function Monitor-Tick {
    $L = $script:Live; if (-not $L) { $script:LiveTimer.Stop(); return }
    $running = [bool](Get-Process larp -ErrorAction SilentlyContinue)
    if ($running) { $L.Seen = $true }
    if (Test-Path $L.Path) { try { Read-LogIncremental $L.Path $L.St } catch {} }
    if ($script:LoadShown) { Update-LoadScreen $L.St $L.Seen }
    if ($script:S.tab -eq 'perf' -and -not $script:LoadShown) { Update-PerfTab }
    if ($L.Seen -and -not $running) { Stop-Monitor $true }
    elseif (-not $L.Seen -and ((Get-Date) - $L.Start).TotalSeconds -gt 180) { Stop-Monitor $false }
}
function Stop-Monitor($finished) {
    $script:LiveTimer.Stop(); $script:Live = $null; $btnPlay.Enabled = $true; $btnPlay.Text = 'JOGAR'; Close-LoadScreen
    if ($finished) {
        $t0 = Get-Date; $errf = Join-Path $here 'logs\play.log.err'
        while ((Test-Path $errf) -and ((Get-Date) - $t0).TotalSeconds -lt 25) { Start-Sleep -Milliseconds 400; [Windows.Forms.Application]::DoEvents() }
        Start-Sleep -Seconds 1
        try { Sync-Sessions } catch {}
        Show-Tab 'perf'
        $h = @(Read-Hist)
        if ($h.Count -gt 0 -and $h[-1].Enough) { Show-Msg ('Sessão analisada: nota ' + ('{0:N1}' -f $h[-1].Score)) } else { Show-Msg 'Sessão curta demais para avaliar' }
    }
}
# ---------- Atualizacao automatica (GitHub releases) ----------
$script:Upd = $null
function Parse-Ver($s) {
    if ($s -match 'v(\d+)\.(\d+)\.(\d+)([^\s]*)') {
        $a = [int]$Matches[1]; $b = [int]$Matches[2]; $c2 = [int]$Matches[3]; $suf = $Matches[4]; $rc = 9999
        if ($suf -match 'rc\.(\d+)') { $rc = [int]$Matches[1] }
        return [pscustomobject]@{ Key = @($a, $b, $c2, $rc); Text = "v$a.$b.$c2$suf" }
    }
    $null
}
function Compare-Ver($x, $y) {
    for ($i = 0; $i -lt 4; $i++) { if ($x.Key[$i] -gt $y.Key[$i]) { return 1 }; if ($x.Key[$i] -lt $y.Key[$i]) { return -1 } }
    0
}
function Get-CurrentVersion {
    $b = Join-Path $here 'BUILD.txt'
    if (Test-Path $b) { return (Parse-Ver (Get-Content $b -TotalCount 1)) }
    $null
}
function Check-Update {
    $cur = Get-CurrentVersion; if (-not $cur) { return $null }
    $includePre = if ($null -ne $script:Cfg.updPre) { [bool]$script:Cfg.updPre } else { $cur.Text -match 'rc' }
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $rels = Invoke-RestMethod -Uri 'https://api.github.com/repos/larpcity/larp/releases?per_page=30' -Headers @{ 'User-Agent' = 'LarpLauncher'; 'Accept' = 'application/vnd.github+json' } -TimeoutSec 8
    $vendor = $script:HW.Vendor; $best = $null
    foreach ($rel in $rels) {
        if ($rel.draft -or ($rel.prerelease -and -not $includePre) -or $rel.tag_name -match 'test') { continue }
        foreach ($a in $rel.assets) {
            if ($a.name -notmatch 'UPDATE\.zip$' -or $a.name -notmatch 'windows') { continue }
            if ($vendor -eq 'AMD' -and $a.name -notmatch '-amd') { continue }
            if ($vendor -eq 'NVIDIA' -and $a.name -match 'amd|linux|arc') { continue }
            if ($vendor -notin 'AMD', 'NVIDIA') { continue }
            if ($a.name -notmatch 'larp-(v\d+\.\d+\.\d+\S*?)-windows') { continue }
            $v = Parse-Ver $Matches[1]; if (-not $v) { continue }
            if (-not $best -or (Compare-Ver $v $best.Ver) -gt 0) { $best = @{ Ver = $v; Rel = $rel; Asset = $a } }
        }
    }
    if ($best -and (Compare-Ver $best.Ver $cur) -gt 0) {
        $notes = [string]$best.Rel.body; if ($notes.Length -gt 700) { $notes = $notes.Substring(0, 700) + '...' }
        return [pscustomobject]@{ Version = $best.Ver.Text; Tag = $best.Rel.tag_name; Name = $best.Asset.name; Url = $best.Asset.browser_download_url; Size = $best.Asset.size; Digest = [string]$best.Asset.digest; Notes = $notes; Page = $best.Rel.html_url; Current = $cur.Text }
    }
    $null
}
function Refresh-UpdBtn {
    if ($script:Upd) { $btnUpd.Text = "Atualização disponível: $($script:Upd.Version)"; $btnUpd.Visible = $true } else { $btnUpd.Visible = $false }
}
function Apply-UpdateZip($zip, $dest, $bkRoot, [scriptblock]$prog) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $destFull = [IO.Path]::GetFullPath($dest).TrimEnd('\') + '\'
    $skipDir = '^(data|cache|logs|backups)/'; $skipFile = '^(game-dir\.txt|options\.ini|controls\.ini|user\.env|user\.ps1|launcher\.json)$'
    $za = [IO.Compression.ZipFile]::OpenRead($zip); $n = 0; $bk = 0
    try {
        $list = @($za.Entries | Where-Object { $_.FullName.StartsWith('Larp/') -and -not $_.FullName.EndsWith('/') })
        $total = [math]::Max(1, $list.Count); $i = 0
        foreach ($e in $list) {
            $i++
            $rel = $e.FullName.Substring(5)
            if ($prog -and ($i % 8 -eq 0 -or $i -eq $total)) { & $prog $i $total }
            if ($rel -match $skipDir -or $rel -match $skipFile) { continue }
            $full = [IO.Path]::GetFullPath((Join-Path $dest ($rel -replace '/', '\')))
            if (-not $full.StartsWith($destFull, [StringComparison]::OrdinalIgnoreCase)) { continue }
            if (Test-Path -LiteralPath $full) {
                $bp = Join-Path $bkRoot ($rel -replace '/', '\'); New-Item -ItemType Directory -Force (Split-Path $bp) | Out-Null
                Copy-Item -LiteralPath $full $bp -Force; $bk++
            }
            New-Item -ItemType Directory -Force (Split-Path $full) | Out-Null
            [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $full, $true); $n++
        }
    } finally { $za.Dispose() }
    @{ Files = $n; Backed = $bk }
}
function Set-UpdStep($i, $state) {
    $lbl = $script:UpdSteps[$i][0]
    switch ($state) {
        'wait' { $lbl.Text = ([string][char]0x25CB); $lbl.Tag = 'muted' }
        'run' { $lbl.Text = ([string][char]0x25CF); $lbl.Tag = 'acc' }
        'ok' { $lbl.Text = ([string][char]0x2714); $lbl.Tag = 'ok' }
        'err' { $lbl.Text = ([string][char]0x2716); $lbl.Tag = 'err' }
    }
    if ($script:TC) { Apply-Role $lbl }
    [Windows.Forms.Application]::DoEvents()
}
function Set-UpdBar($ratio, $text) {
    $uBar.Ratio = [math]::Max(0.0, [math]::Min(1.0, [double]$ratio)); $uBar.Invalidate(); $uStat.Text = $text
    [Windows.Forms.Application]::DoEvents()
}
function Show-UpdScreen {
    $u = $script:Upd; if (-not $u) { return }
    $script:updDone = $false; $script:updCancel = $false
    $uVer.Text = "$($u.Current)  " + [char]0x2192 + "  $($u.Version)"
    $uNotes.Text = ($(if ($u.Notes) { $u.Notes } else { 'Sem notas de versão.' }) -replace "`r?`n", "`r`n")
    foreach ($i in 0..4) { Set-UpdStep $i 'wait' }; Set-UpdStep 0 'ok'
    Set-UpdBar 0 ("$($u.Name)  ·  " + ('{0:N1}' -f ($u.Size / 1MB)) + ' MB')
    $uMsg.Tag = 'text'; $uMsg.Text = 'Saves, cache e configurações não são alterados. Os arquivos substituídos ganham backup em LAUCHER_LARP\backups. Na primeira abertura os shaders podem ser reconstruídos. É uma versão de teste (rc).'
    if ($script:TC) { Apply-Role $uMsg }
    $uBtnGo.Text = 'Atualizar agora'; $uBtnGo.Visible = $true; $uBtnGo.Enabled = $true
    $uBtnCancel.Text = 'Agora não'; $uBtnCancel.Visible = $true; $uBtnCancel.Enabled = $true
    $pnlUpd.Visible = $true; $pnlUpd.BringToFront()
}
function Close-UpdScreen { $pnlUpd.Visible = $false; Refresh-UpdBtn }
function Do-Update { Show-UpdScreen }
function Fail-Upd($msg) {
    $script:updBusy = $false
    $uMsg.Tag = 'err'; $uMsg.Text = $msg; if ($script:TC) { Apply-Role $uMsg }
    $uBtnGo.Text = 'Tentar de novo'; $uBtnGo.Visible = $true; $uBtnGo.Enabled = $true
    $uBtnCancel.Text = 'Fechar'; $uBtnCancel.Visible = $true; $uBtnCancel.Enabled = $true
}
function Start-Update {
    $u = $script:Upd; if (-not $u) { return }
    if (Get-Process larp -ErrorAction SilentlyContinue) { Fail-Upd 'Feche o jogo antes de atualizar.'; return }
    if ($u.Digest -notmatch '^sha256:([0-9a-fA-F]{64})$') { Fail-Upd ('O GitHub não informou o SHA-256 deste arquivo; por segurança a atualização automática foi cancelada. Baixe manualmente em: ' + $u.Page); return }
    $want = $Matches[1].ToUpper()
    $dest = if ($script:UpdDest) { $script:UpdDest } else { $here }
    $script:updBusy = $true; $script:updCancel = $false
    $uBtnGo.Visible = $false; $uBtnCancel.Text = 'Cancelar'; $uBtnCancel.Visible = $true
    $uMsg.Tag = 'muted'; $uMsg.Text = 'Não feche o launcher durante a atualização.'; if ($script:TC) { Apply-Role $uMsg }
    foreach ($i in 1..4) { Set-UpdStep $i 'wait' }
    $tmp = Join-Path $env:TEMP ('larp-update-' + ($u.Tag -replace '[^\w\.\-]', '_')); New-Item -ItemType Directory -Force $tmp | Out-Null
    $zip = Join-Path $tmp $u.Name
    try {
        # --- download com progresso ---
        Set-UpdStep 1 'run'
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $req = [Net.WebRequest]::Create($u.Url); if ($req -is [Net.HttpWebRequest]) { $req.UserAgent = 'LarpLauncher'; $req.Timeout = 30000; $req.ReadWriteTimeout = 30000 }
        $resp = $req.GetResponse(); $total = $resp.ContentLength; if ($total -le 0) { $total = $u.Size }
        $in = $resp.GetResponseStream(); $out = [IO.File]::Create($zip)
        $buf = New-Object byte[] 65536; $got = [long]0; $sw = [Diagnostics.Stopwatch]::StartNew(); $last = 0
        try {
            while (($r = $in.Read($buf, 0, $buf.Length)) -gt 0) {
                $out.Write($buf, 0, $r); $got += $r
                if ($sw.ElapsedMilliseconds - $last -ge 120) {
                    $last = $sw.ElapsedMilliseconds
                    $spd = if ($sw.Elapsed.TotalSeconds -gt 0) { $got / 1MB / $sw.Elapsed.TotalSeconds } else { 0 }
                    Set-UpdBar ($got / $total) ('{0:P0}  ·  {1:N1} de {2:N1} MB  ·  {3:N1} MB/s' -f ($got / $total), ($got / 1MB), ($total / 1MB), $spd)
                }
                if ($script:updCancel) { throw 'CANCEL' }
            }
        } finally { $out.Close(); $in.Close(); $resp.Close() }
        Set-UpdBar 1 ('100%  ·  {0:N1} MB baixados' -f ($got / 1MB)); Set-UpdStep 1 'ok'
        # --- integridade ---
        Set-UpdStep 2 'run'; $uStat.Text = 'Calculando o SHA-256...'; [Windows.Forms.Application]::DoEvents()
        $hash = (Get-FileHash $zip -Algorithm SHA256).Hash
        if ($hash -ne $want) { Remove-Item $zip -Force; Set-UpdStep 2 'err'; throw "O SHA-256 não confere (esperado $($want.Substring(0, 12))..., recebido $($hash.Substring(0, 12))...). Nada foi alterado." }
        Set-UpdStep 2 'ok'
        # --- aplicar ---
        Set-UpdStep 3 'run'; $uBtnCancel.Enabled = $false
        $bkRoot = Join-Path $lxDir ('backups\larp-' + ($u.Current -replace '[^\w\.\-]', '_') + '-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
        $res = Apply-UpdateZip $zip $dest $bkRoot { param($i, $n) Set-UpdBar ($i / $n) ("Aplicando arquivos: $i de $n") }
        Set-UpdStep 3 'ok'
        # --- concluir ---
        Set-UpdStep 4 'run'
        $script:Upd = $null; $script:updDone = $true; $script:updBusy = $false
        if (-not $script:UpdDest) { Update-RecTab }
        Set-UpdBar 1 'Concluído'; Set-UpdStep 4 'ok'
        $uMsg.Tag = 'ok'; $uMsg.Text = "Atualizado para $($u.Version): $($res.Files) arquivos aplicados, $($res.Backed) com backup em $bkRoot. Na primeira abertura o jogo pode reconstruir os shaders."; if ($script:TC) { Apply-Role $uMsg }
        $uBtnGo.Text = 'Fechar'; $uBtnGo.Visible = $true; $uBtnGo.Enabled = $true; $uBtnCancel.Visible = $false
        Show-Msg ('Larp atualizado para ' + $u.Version)
    } catch {
        if ($_.Exception.Message -eq 'CANCEL') { Remove-Item $zip -Force -ErrorAction SilentlyContinue; Set-UpdStep 1 'wait'; Set-UpdBar 0 'Download cancelado.'; Fail-Upd 'Download cancelado. Nada foi alterado.' }
        else { Fail-Upd ('Falha ao atualizar: ' + $_.Exception.Message) }
    } finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue; $script:updBusy = $false }
}
$uBtnGo.Add_Click({ if ($script:updDone) { Close-UpdScreen } else { Start-Update } })
$uBtnCancel.Add_Click({ if ($script:updBusy) { $script:updCancel = $true } else { Close-UpdScreen } })
$form.Add_FormClosing({ param($s, $e) if ($script:updBusy) { $e.Cancel = $true; [void][Windows.Forms.MessageBox]::Show('Atualização em andamento. Aguarde terminar (ou clique em Cancelar durante o download).', 'Larp Launcher', 'OK', 'Warning') } })
# ---------- Compilacao de shaders: perfil por RAM e tela de carregamento ----------
function Get-CompileProfile($ramGB) {
    if ($ramGB -lt 12) { return @{ Available = $false; Workers = 0; KeepDrawn = $true; Text = 'Carregamento assistido indisponível: exige 12 GB de RAM ou mais.' } }
    if ($ramGB -lt 16) { return @{ Available = $true; Workers = 2; KeepDrawn = $false; Text = "Perfil para $ramGB GB de RAM: 2 workers de compilação e sem reter pipelines desenhados (primeira carga mais lenta, menos memória)." } }
    if ($ramGB -lt 24) { return @{ Available = $true; Workers = 4; KeepDrawn = $false; Text = "Perfil para $ramGB GB de RAM: 4 workers de compilação e sem reter pipelines desenhados." } }
    if ($ramGB -lt 32) { return @{ Available = $true; Workers = 6; KeepDrawn = $true; Text = "Perfil para $ramGB GB de RAM: 6 workers de compilação." } }
    @{ Available = $true; Workers = 0; KeepDrawn = $true; Text = "Perfil para $ramGB GB de RAM: padrão do Larp (sem limite extra de workers)." }
}
function Set-LoadStep($i, $state) {
    $lbl = $script:LoadSteps[$i][0]
    switch ($state) {
        'wait' { $lbl.Text = ([string][char]0x25CB); $lbl.Tag = 'muted' }
        'run' { $lbl.Text = ([string][char]0x25CF); $lbl.Tag = 'acc' }
        'ok' { $lbl.Text = ([string][char]0x2714); $lbl.Tag = 'ok' }
    }
    if ($script:TC) { Apply-Role $lbl }
}
function Show-LoadScreen {
    $cp = Get-CompileProfile $script:HW.RamGB
    $lSub.Text = $cp.Text
    foreach ($i in 0..4) { Set-LoadStep $i 'wait' }
    $lBar.Ratio = 0; $lBar.Invalidate(); $lStat.Text = 'Aguardando o jogo iniciar...'
    $lMsg.Text = 'Na primeira abertura (ou depois de atualizar o Larp ou o driver de vídeo) a compilação pode levar de 30 a 60 minutos. Nas próximas aberturas ela dura segundos. Pode fechar o jogo no meio: o progresso fica salvo e continua na próxima vez.'
    $lBtn.Text = 'Ocultar'; $script:LoadPts.Clear(); $script:LoadShown = $true
    $pnlLoad.Visible = $true; $pnlLoad.BringToFront()
}
function Update-LoadScreen($st, $seen) {
    $made = 0
    if ($st.Samples.Count -gt 0) { $made = $st.Samples[$st.Samples.Count - 1].Making }
    $total = [int]$st.Queue
    $started = ($seen -or $st.First)
    $inWorld = (@($st.Samples | Where-Object { $_.Draws -ge 300 }).Count -gt 0)
    $render = @($st.Samples | Where-Object { $_.Draws -gt 0 }).Count
    $loaded = ($st.PhasesDone -and $st.Samples.Count -gt 0) -or $inWorld -or ($st.PipesDone -and $render -ge 2)
    if ($started) { Set-LoadStep 0 'ok' } else { Set-LoadStep 0 'run' }
    if ($total -gt 0) { Set-LoadStep 1 'ok' } elseif ($started) { Set-LoadStep 1 'run' }
    if ($st.PipesDone -or $loaded) { Set-LoadStep 2 'ok' } elseif ($total -gt 0) { Set-LoadStep 2 'run' }
    if ($st.PhasesDone -or $loaded -or ($st.PipesDone -and $render -ge 1)) { Set-LoadStep 3 'ok' } elseif ($st.PipesDone) { Set-LoadStep 3 'run' }
    if ($loaded) { Set-LoadStep 4 'ok' } elseif ($st.PipesDone -and $render -ge 1) { Set-LoadStep 4 'run' }
    if ($loaded) {
        $lBar.Ratio = 1.0; $lStat.Text = 'Pronto. O jogo está carregado.'; $lBtn.Text = 'Continuar'
        $lMsg.Text = 'A avaliação de desempenho desta sessão aparece na aba Desempenho quando você fechar o jogo.'
    } elseif ($st.PipesDone) { $lBar.Ratio = 1.0; $lStat.Text = 'Pipelines prontos. Montando as fases de render...' }
    elseif ($total -gt 0) {
        $done = [math]::Max(0, $total - $made); $ratio = [math]::Min(1.0, [double]$done / [double]$total)
        [void]$script:LoadPts.Add(@((Get-Date), $done)); if ($script:LoadPts.Count -gt 10) { $script:LoadPts.RemoveAt(0) }
        $eta = ''
        if ($script:LoadPts.Count -ge 3) {
            $dt = ($script:LoadPts[$script:LoadPts.Count - 1][0] - $script:LoadPts[0][0]).TotalSeconds; $dn = $script:LoadPts[$script:LoadPts.Count - 1][1] - $script:LoadPts[0][1]
            if ($dt -gt 2 -and $dn -gt 0) { $min = ($total - $done) / ($dn / $dt) / 60; $eta = if ($min -lt 1) { '  ·  falta menos de 1 min' } else { ('  ·  faltam ~{0:N0} min' -f $min) } }
        }
        $lBar.Ratio = $ratio
        $lStat.Text = ('{0:P0}  ·  {1:N0} de {2:N0} pipelines{3}' -f $ratio, $done, $total, $eta)
    } elseif ($started) { $lStat.Text = 'Lendo a lista de pipelines...' }
    $lBar.Invalidate()
}
function Close-LoadScreen { $pnlLoad.Visible = $false; $script:LoadShown = $false }
$lBtn.Add_Click({ Close-LoadScreen; if ($script:Live) { Show-Tab 'perf' } })
# ---------- aplicar / salvar / jogar ----------
function Apply-Rec {
    $S = $script:S; $rec = $script:Rec
    $S.mode = $rec.Mode; $S.fps = $rec.Fps; $S.bdef = $false; $S.budget = $rec.Budget; $S.fg = 'default'; $S.nvmb = $rec.NvMb; $S.prof = $rec.Prof
    if ($script:Ini) { foreach ($k in $rec.F10.Keys) { if ($script:Ini.ByKey.ContainsKey($k)) { $S.f10[$k] = $rec.F10[$k] } } }
    Sync-All
}
function Do-Detect($applyRec) {
    $btnDetect.Text = 'Identificando...'; $btnDetect.Enabled = $false; [Windows.Forms.Application]::DoEvents()
    $script:HW = Get-Hardware; $script:Rec = Get-Recommendation $script:HW
    $script:F10Items = @{ img = @(); adv = @() }; $script:F10Rows = @{ img = @{}; adv = @{} }
    foreach ($w in 'img', 'adv') { $script:Lists[$w].Controls.Clear(); $script:DynF[$w].Clear() }
    Update-RecTab
    if ($applyRec) { Apply-Rec } else { Sync-All }
    if ($script:S.tab -eq 'manual') { Show-Sub $script:S.sub }
    $btnDetect.Text = 'Identificar hardware'; $btnDetect.Enabled = $true
}
function Save-All {
    $S = $script:S; $hw = $script:HW
    if ($S.fg -notmatch '^(default|[0-9]+(\.[0-9]+){0,2})$') { [void][Windows.Forms.MessageBox]::Show('Versão do FSR frame generation: use "default" ou um número como 3.1.', 'Larp Launcher', 'OK', 'Warning'); return $false }
    Write-Options $S.fps $(if ($S.bdef) { 'default' } else { $S.budget }) $S.fg
    $changes = @{}
    if ($script:Ini) {
        foreach ($k in @($S.f10.Keys)) {
            if ($k -like '@*' -or $k -eq 'frame_rate') { continue }
            $e = $script:Ini.ByKey[$k]
            if ($e -and $e.Current -ne $S.f10[$k]) { $changes[$k] = $S.f10[$k] }
        }
    }
    $n = Save-Ini $changes
    foreach ($k in $changes.Keys) { $script:Ini.ByKey[$k].Current = $changes[$k] }
    $script:Cfg.mode = $S.mode; $script:Cfg.backup = $chkBackup.Checked; $script:Cfg.hdr = $S.f10['@hdr']; $script:Cfg.prof = $S.prof
    if ($hw.Vendor -eq 'NVIDIA') { $script:Cfg.nvTarget = $S.nvmb }
    Write-Cfg
    $env = @()
    if ($S.f10['@hdr'] -eq 'on') { $env += 'LARP_HDR=1' }
    if ($hw.Vendor -eq 'NVIDIA') {
        $p = $script:PROF[[int]$S.prof]
        $env += "LARP_PIPELINE_WAIT_MS=$($p.Wait)", "LARP_SHADER_WORKERS=$($p.Work)", "LARP_DSTORAGE_STAGING_MB=$($p.Stage)", "LARP_RETAIN_DRAWN_PIPELINES=$($p.Retain)"
        if (Test-Path (Join-Path $here 'bin\streamline')) { $env += 'LARP_FG_BACKEND=streamline' }
    }
    $cp = Get-CompileProfile $hw.RamGB
    if ($cp.Available) {
        if ($cp.Workers -gt 0) { $env += "LARP_PRELOAD_THREADS=$($cp.Workers)" }
        if (-not $cp.KeepDrawn) { $env += 'LARP_KEEP_DRAWN_PIPELINES=0' }
    }
    Write-UserEnv $env
    Show-Msg ('Salvo (' + $n + ' opção(ões) do F10)')
    $true
}
function Do-Play {
    if (-not (Save-All)) { return }
    if (Get-Process larp -ErrorAction SilentlyContinue) { [void][Windows.Forms.MessageBox]::Show('O jogo já está aberto. Feche antes de abrir outro.', 'Larp Launcher', 'OK', 'Warning'); return }
    $errs = @(Get-Checks | Where-Object { $_.L -eq 'err' })
    if ($errs.Count -gt 0) { [void][Windows.Forms.MessageBox]::Show("Corrija antes de jogar:`r`n`r`n" + (($errs | ForEach-Object { '- ' + $_.T }) -join "`r`n"), 'Larp Launcher', 'OK', 'Error'); Show-Tab 'check'; return }
    if ($chkBackup.Checked) {
        $sv = Get-ChildItem (Join-Path $here 'data') -Recurse -Directory -Filter saves -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($sv -and (Get-ChildItem $sv.FullName -Recurse -File)) {
            $bk = Join-Path $lxDir 'backups'; New-Item -ItemType Directory -Force $bk | Out-Null
            Copy-Item $sv.FullName (Join-Path $bk ('saves-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))) -Recurse -Force
            Get-ChildItem $bk -Directory -Filter 'saves-*' | Sort-Object Name -Descending | Select-Object -Skip 5 | Remove-Item -Recurse -Force
        }
    }
    if ($script:HW.Vendor -eq 'NVIDIA' -and "$($script:Cfg.nvApplied)" -ne "$($script:S.nvmb)") {
        try {
            $pr = Start-Process -FilePath (Join-Path $here 'bin\larp.exe') -ArgumentList @('nv-profile', '--mb', "$($script:S.nvmb)") -Verb RunAs -Wait -PassThru
            if ($pr.ExitCode -eq 0) { $script:Cfg.nvApplied = $script:S.nvmb; Write-Cfg }
        } catch { [void][Windows.Forms.MessageBox]::Show('Não foi possível aplicar o perfil NVIDIA (precisa de administrador). O jogo abre mesmo assim.', 'Larp Launcher', 'OK', 'Warning') }
    }
    $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + (Join-Path $here 'bin\launch.ps1') + '"'))
    if ($script:S.mode -eq 'S') { $a += '-SeriesS' }
    try { Sync-Sessions } catch {}
    Start-Process powershell.exe -ArgumentList $a -WorkingDirectory $here
    Start-Monitor
}

# ---------- tela da pasta ----------
function Update-FolderChecks($dir) {
    $res = @(Test-GameDir $dir); $hasErr = $false
    foreach ($i in 0..2) {
        $lbls = $chkLbls[$i]
        if ($i -lt $res.Count) {
            $lvl = $res[$i].L
            $lbls[0].Text = switch ($lvl) { 'ok' { [string][char]0x2714 } 'warn' { [string][char]0x26A0 } default { [string][char]0x2716 } }
            $lbls[0].Tag = $(if ($lvl -eq 'ok') { 'ok' } elseif ($lvl -eq 'warn') { 'warn' } else { 'err' }); $lbls[1].Text = $res[$i].T
            if ($lvl -eq 'err') { $hasErr = $true }
        } else { $lbls[0].Text = ''; $lbls[1].Text = '' }
        if ($script:TC) { Apply-Role $lbls[0]; Apply-Role $lbls[1] }
    }
    $btnContinue.Enabled = ($dir -and -not $hasErr)
}
function Show-Screen($name) {
    $scrFolder.Visible = ($name -eq 'folder'); $scrMain.Visible = ($name -eq 'main')
    $root.Cx = 530; $root.Vice = ($script:isVice -and $name -eq 'folder'); $root.Invalidate()
    if ($name -eq 'folder') { $txtPath.Text = Get-GameDir; Update-FolderChecks $txtPath.Text }
    if ($name -eq 'main') { $lblPath.Text = Get-GameDir }
}

# ---------- eventos ----------
$btnBrowse.Add_Click({
        $d = New-Object Windows.Forms.FolderBrowserDialog; $d.Description = 'Escolha a pasta do jogo (a que contém game_scarlett_master.exe)'
        $cur = $txtPath.Text; if ($cur -and (Test-Path $cur)) { $d.SelectedPath = $cur }
        if ($d.ShowDialog() -eq 'OK') { $txtPath.Text = $d.SelectedPath; Update-FolderChecks $d.SelectedPath }
    })
$btnContinue.Add_Click({
        [IO.File]::WriteAllText($gameFile, $txtPath.Text, (New-Object Text.UTF8Encoding $false))
        $script:HW = Get-Hardware
        if ($script:firstRun) { $script:firstRun = $false; Apply-Rec; [void](Save-All) }
        Update-RecTab; Show-Screen 'main'; Show-Tab 'rec'
    })
$btnChange.Add_Click({ Show-Screen 'folder' })
$btnDetect.Add_Click({ Do-Detect $false })
$btnApply.Add_Click({ Apply-Rec; Show-Msg 'Valores recomendados aplicados' })
$btnSave.Add_Click({ [void](Save-All) })
$btnPlay.Add_Click({ Do-Play })
$chkBackup.Add_CheckedChanged({ $script:S.backup = $chkBackup.Checked })
$numBud.Add_ValueChanged({ if (-not $script:inSync) { $script:S.budget = [int]$numBud.Value; $script:S.bdef = $false; Sync-Basic; Set-Status } })
$chkBud.Add_CheckedChanged({ if (-not $script:inSync) { $script:S.bdef = $chkBud.Checked; Sync-Basic; Set-Status } })
$txtFilter.Add_TextChanged({ if ($script:S.sub -ne 'basic' -and $script:F10Items[$script:S.sub].Count -gt 0) { Layout-F10 $script:S.sub } })
$script:firstRun = $firstRun

# ======================= Inicio =======================
Update-RecTab


Apply-Theme
try { Sync-Sessions } catch {}
$chkBackup.Checked = $S.backup
$S.sub = $(if ($ShotSub) { $ShotSub } else { 'img' })
Sync-All
$gdOk = (Test-Path (Join-Path (Get-GameDir) 'game_scarlett_master.exe'))
$screen = if ($shot) { $(if ($ShotScreen -and $ShotScreen -ne 'update') { $ShotScreen } else { 'main' }) } elseif ($firstRun -or -not $gdOk) { 'folder' } else { 'main' }
Show-Screen $screen
Show-Tab $(if ($ShotTab) { $ShotTab } else { 'rec' })
if (-not $shot) { $script:updTimer = New-Object Windows.Forms.Timer; $script:updTimer.Interval = 1500; $script:updTimer.Add_Tick({ $script:updTimer.Stop(); try { $script:Upd = Check-Update } catch {}; Refresh-UpdBtn }); $script:updTimer.Start() }
$script:shot = $shot
if ($shot) {
    $form.Add_Shown({
        $script:tm = New-Object Windows.Forms.Timer; $script:tm.Interval = 700
        $script:tm.Add_Tick({
            $script:tm.Stop()
            if ($ShotScreen -eq 'load') { $st = New-LogState; $st.Queue = 88507; $st.First = 'x'; [void]$st.Samples.Add(@{ Making = 31000; Draws = 11; Fps = 60.0 }); Show-LoadScreen; $script:LoadPts.Add(@(((Get-Date).AddSeconds(-20)), 52000)) | Out-Null; $script:LoadPts.Add(@(((Get-Date).AddSeconds(-10)), 54500)) | Out-Null; Update-LoadScreen $st $true }
            if ($ShotScreen -eq 'update') { $script:Upd = [pscustomobject]@{ Version = 'v1.3.1-amd-rc.2'; Tag = 'x'; Name = 'larp-v1.3.1-amd-rc.2-windows-amd-UPDATE.zip'; Url = 'x'; Size = 18389691; Digest = 'sha256:0'; Notes = ('Low-risk update for AMD.', '- warning when a low stream budget starves streaming', '- faster first load', '- user.ps1 support' -join [Environment]::NewLine); Page = 'x'; Current = 'v1.3.1-amd-rc.1' }; Show-UpdScreen; Set-UpdStep 1 'run'; Set-UpdBar 0.42 '42%  ·  7,3 de 17,5 MB  ·  3,1 MB/s'; $uBtnGo.Visible = $false; $uBtnCancel.Text = 'Cancelar' }
            [Windows.Forms.Application]::DoEvents()
            Set-Content ($Screenshot + '.upd.txt') ("vis=$($pnlUpd.Visible) bounds=$($pnlUpd.Bounds) z=$($form.Controls.GetChildIndex($pnlUpd)) shotscreen=[$ShotScreen] upd=$($null -ne $script:Upd)")
            $pnlUpd.Refresh(); $form.Refresh(); [Windows.Forms.Application]::DoEvents()
            if ($ShotScreen -eq 'load') { $b2 = New-Object Drawing.Bitmap(1060, 654); $pnlLoad.DrawToBitmap($b2, (New-Object Drawing.Rectangle(0, 0, 1060, 654))); $b2.Save($Screenshot); $form.Close(); return }
            if ($ShotScreen -eq 'update') { $b2 = New-Object Drawing.Bitmap(1060, 654); $pnlUpd.DrawToBitmap($b2, (New-Object Drawing.Rectangle(0, 0, 1060, 654))); $b2.Save($Screenshot); $form.Close(); return }
            $r = $form.Bounds
            $bmp = New-Object Drawing.Bitmap($r.Width, $r.Height)
            $form.DrawToBitmap($bmp, (New-Object Drawing.Rectangle(0, 0, $r.Width, $r.Height)))
            $bmp.Save($Screenshot)
            if ($script:F10Rows.img.Count) { ($script:F10Rows.img.GetEnumerator() | ForEach-Object { "$($_.Key)=[$($_.Value.Combo.Text)] items=$($_.Value.Combo.Items.Count)" }) | Set-Content ($Screenshot + '.txt') }
            $form.Close()
        })
        $script:tm.Start()
    })
}if ($env:LARP_SELFTEST) { . $env:LARP_SELFTEST; return }
try { [void]$form.ShowDialog() }
catch { [void][Windows.Forms.MessageBox]::Show($_.Exception.Message + "`r`n" + $_.ScriptStackTrace, 'Larp Launcher - erro', 'OK', 'Error') }
