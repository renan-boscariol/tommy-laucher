# Tommy Laucher (grafico): detecta o hardware (NVIDIA/AMD), sugere a configuração, deixa ajustar o launcher e o menu F10 do jogo, e abre o jogo.
# Tommy Laucher - Copyright (c) 2026 TOMMY-LAUCHER DEV - Licenca MIT (arquivo LICENSE)
# Abra pelo JOGAR.cmd.   Teste: -Screenshot <arquivo.png> [-ShotScreen folder|main] [-ShotTab rec|manual|check] [-ShotSub basic|img|adv] [-ShotPal tommy|azul|menta] [-ShotTheme dark|light] [-FakeGpu amd8|amd12|nv16|nv12]
param([string]$Screenshot, [string]$ShotScreen, [string]$ShotTab, [string]$ShotSub, [string]$ShotPal, [string]$ShotTheme, [string]$FakeGpu)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace W -Name D -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags); [DllImport("shell32.dll")] public static extern int SetCurrentProcessExplicitAppUserModelID([MarshalAs(UnmanagedType.LPWStr)] string id);'
[void][W.D]::SetProcessDPIAware()
try { [void][W.D]::SetCurrentProcessExplicitAppUserModelID('TommyVice.TommyLaucher') } catch {}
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
    public Color Fill2 = Color.Empty;
    public bool Mark = false;
    public Color MarkColor = Color.HotPink;
    public LxCard()
    {
        SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
    }
    protected override void OnPaint(PaintEventArgs e)
    {
        var g = e.Graphics;
        if (Parent != null)
        {
            // pinta o fundo REAL do pai (degrade incluso) nos cantos arredondados, em vez de uma cor solida
            var st = g.Save();
            g.TranslateTransform(-Left, -Top);
            InvokePaintBackground(Parent, new PaintEventArgs(g, Bounds));
            g.Restore(st);
        }
        else g.Clear(LxUtil.Backdrop(this));
        g.SmoothingMode = SmoothingMode.AntiAlias;
        var r = new Rectangle(0, 0, Width - 1, Height - 1);
        using (var p = LxUtil.Round(r, Radius))
        {
            if (!Fill2.IsEmpty) { using (var lb = new LinearGradientBrush(r, Fill, Fill2, 35f)) g.FillPath(lb, p); }
            else { using (var b = new SolidBrush(Fill)) g.FillPath(b, p); }
            if (Outline) using (var pen = new Pen(Border)) g.DrawPath(pen, p);
        }
        if (Mark && Height > 2 * Radius + 4) using (var mb = new SolidBrush(MarkColor)) g.FillRectangle(mb, 1, Radius, 3, Height - 1 - 2 * Radius);
    }
}

public class LxButton : Control
{
    public Color Fill = Color.Gray, Fill2 = Color.Empty, Hover = Color.DarkGray, Fore = Color.White, Border = Color.Gray, Bar = Color.Empty;
    public int Radius = 8;
    public int BorderWidth = 1;
    public bool Selected = false;
    public string Sub = "";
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
        if (!Enabled) f = LxUtil.Blend(Fill, bd, 0.40);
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
        g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAlias;
        int pad = LeftAlign ? 14 : 2;
        bool hasSub = !string.IsNullOrEmpty(Sub);
        var tr = new RectangleF(pad, 0, hasSub ? (int)(Width * 0.58) - pad : Width - pad - 2, Height);
        using (var sfm = new StringFormat(StringFormatFlags.NoWrap) { Alignment = LeftAlign ? StringAlignment.Near : StringAlignment.Center, LineAlignment = StringAlignment.Center, Trimming = StringTrimming.EllipsisCharacter, HotkeyPrefix = System.Drawing.Text.HotkeyPrefix.None })
        using (var tbr = new SolidBrush(Enabled ? Fore : LxUtil.Blend(Fore, bd, 0.28)))
            g.DrawString(Text, Font, tbr, tr, sfm);
        if (hasSub)
        {
            using (var sf = new Font(Font.FontFamily, Math.Max(6f, Font.Size - 1.6f), FontStyle.Regular))
            using (var sfm2 = new StringFormat(StringFormatFlags.NoWrap) { Alignment = StringAlignment.Far, LineAlignment = StringAlignment.Center, Trimming = StringTrimming.EllipsisCharacter, HotkeyPrefix = System.Drawing.Text.HotkeyPrefix.None })
            using (var sbr = new SolidBrush(Enabled ? LxUtil.Blend(Fore, bd, 0.25) : LxUtil.Blend(Fore, bd, 0.6)))
                g.DrawString(Sub, sf, sbr, new RectangleF(Width * 0.5f, 0, Width * 0.5f - 14, Height), sfm2);
        }
        if (Focused && ShowFocusCues)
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
    public Color Sun1 = Color.FromArgb(255, 209, 102), Sun2 = Color.FromArgb(255, 95, 162), Sun3 = Color.FromArgb(122, 61, 255), GridCol = Color.FromArgb(255, 61, 154);
    public int Cx = -1;
    public bool Print = false;
    public Color Print1 = Color.Aqua, Print2 = Color.White, Print3 = Color.Green;
    public int PrintAlpha = 40;
    public float PrintScale = 1f;
    public int SunRad = 118, HorizonOff = 70;
    public bool BigPalms = false;
    public Color PalmCol = Color.Black;
    public Color GroundCol = Color.Black;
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
        if (Print) DrawPrint(g, r);
        if (Vice) DrawSun(g, r);
        if (BigPalms) DrawBigPalms(g, r);
    }
    void BigPalm(Graphics g, float wantX, float baseY, float h)
    {
        float half = h * 0.70f + 4f;
        float bx = Math.Max(half - h * 0.10f, Math.Min(Width - half - h * 0.10f, wantX));
        Palm(g, bx, baseY, h, PalmCol);
    }
    void DrawBigPalms(Graphics g, Rectangle r)
    {
        g.SmoothingMode = SmoothingMode.AntiAlias;
        int sv = PrintAlpha; PrintAlpha = 230;
        float baseY = r.Height - 2f;
        float limit = (baseY - 8f) / 1.68f;
        float h1 = Math.Min(Math.Min(r.Height * 0.56f, limit), r.Width * 0.40f / 0.70f);
        BigPalm(g, r.Width * 0.26f, baseY, h1);
        if (r.Width >= 190)
        {
            BigPalm(g, r.Width * 0.78f, baseY, h1 * 0.72f);
            if (r.Width >= 300) BigPalm(g, r.Width * 0.60f, baseY, h1 * 0.46f);
        }
        PrintAlpha = sv;
    }
    protected override void OnPaint(PaintEventArgs e) { }
    void DrawPrint(Graphics g, Rectangle r)
    {
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.ScaleTransform(PrintScale, PrintScale);
        int tw = 190, th = 150;
        float rw = r.Width / PrintScale, rh = r.Height / PrintScale;
        for (int row = -1; row * th < rh + th; row++)
        {
            for (int col = -1; col * tw < rw + tw; col++)
            {
                float ox = col * tw + (((row & 1) != 0) ? tw / 2 : 0), oy = row * th;
                Leaf(g, ox + 46, oy + 44, 70, -40, Print1);
                Leaf(g, ox + 128, oy + 104, 60, 135, Print3);
                Palm(g, ox + 96, oy + 146, 74, Print3);
                Palm(g, ox + 20, oy + 70, 40, Print1);
                Flower(g, ox + 134, oy + 36, 21, Print2);
                Flower(g, ox + 52, oy + 112, 16, Print1);
            }
        }
        g.ResetTransform();
    }
    void Palm(Graphics g, float bx, float by, float h, Color c)
    {
        float tx = bx + h * 0.10f, ty = by - h;
        Color col = Color.FromArgb(Math.Min(255, PrintAlpha + 35), c);
        using (var pen = new Pen(col, Math.Max(2f, h * 0.075f)))
        {
            pen.StartCap = LineCap.Round; pen.EndCap = LineCap.Round;
            g.DrawBezier(pen, bx, by, bx - h * 0.07f, by - h * 0.4f, bx + h * 0.18f, by - h * 0.72f, tx, ty);
        }
        float L = h * 0.66f;
        float[] ang = { -172, -142, -110, -75, -40, -8, 20, 160 };
        using (var br = new SolidBrush(col))
        {
            foreach (float a in ang)
            {
                float rad = a * (float)Math.PI / 180f, dx = (float)Math.Cos(rad), dy = (float)Math.Sin(rad);
                float len = L * (Math.Abs(dy) > 0.9f ? 0.95f : 1f);
                float px = tx + dx * len, py = ty + dy * len + 0.30f * len * Math.Abs(dx);
                using (var p = new GraphicsPath())
                {
                    p.AddBezier(tx, ty, tx + dx * len * 0.45f, ty + dy * len * 0.45f - 0.30f * len, tx + dx * len * 0.85f, ty + dy * len * 0.85f - 0.18f * len, px, py);
                    p.AddBezier(px, py, tx + dx * len * 0.78f, ty + dy * len * 0.78f + 0.04f * len, tx + dx * len * 0.5f, ty + dy * len * 0.5f - 0.02f * len, tx, ty);
                    g.FillPath(br, p);
                }
            }
            g.FillEllipse(br, tx - h * 0.05f, ty - h * 0.02f, h * 0.10f, h * 0.10f);
        }
    }    void Leaf(Graphics g, float cx, float cy, float len, float ang, Color c)
    {
        var st = g.Save();
        g.TranslateTransform(cx, cy); g.RotateTransform(ang);
        using (var p = new GraphicsPath())
        {
            p.AddBezier(-len / 2, 0, -len / 4, -len / 3, len / 4, -len / 3, len / 2, 0);
            p.AddBezier(len / 2, 0, len / 4, len / 3, -len / 4, len / 3, -len / 2, 0);
            using (var b = new SolidBrush(Color.FromArgb(PrintAlpha, c))) g.FillPath(b, p);
            using (var pen = new Pen(Color.FromArgb(Math.Min(255, PrintAlpha + 30), Print2), 1.2f)) g.DrawLine(pen, -len / 2, 0, len / 2, 0);
        }
        g.Restore(st);
    }
    void Flower(Graphics g, float cx, float cy, float r, Color c)
    {
        using (var b = new SolidBrush(Color.FromArgb(PrintAlpha, c)))
        {
            for (int i = 0; i < 5; i++)
            {
                var st = g.Save();
                g.TranslateTransform(cx, cy); g.RotateTransform(i * 72);
                g.FillEllipse(b, -r * 0.32f, -r, r * 0.64f, r);
                g.Restore(st);
            }
        }
        using (var b2 = new SolidBrush(Color.FromArgb(Math.Min(255, PrintAlpha + 60), Print3))) g.FillEllipse(b2, cx - r * 0.17f, cy - r * 0.17f, r * 0.34f, r * 0.34f);
    }    void DrawSun(Graphics g, Rectangle r)
    {
        g.SmoothingMode = SmoothingMode.AntiAlias;
        int cx = Cx >= 0 ? Cx : r.Width / 2;
        int horizon = r.Height - HorizonOff;
        int rad = SunRad;
        int cy = horizon - 20;
        var sunRect = new Rectangle(cx - rad, cy - rad, rad * 2, rad * 2);
        var state = g.Save();
        g.SetClip(new Rectangle(0, 0, r.Width, horizon));
        using (var lb = new LinearGradientBrush(sunRect, Color.FromArgb(SunAlpha, Sun1), Color.FromArgb(SunAlpha, Sun3), 90f))
        {
            var cb = new ColorBlend(3);
            cb.Colors = new Color[] { Color.FromArgb(SunAlpha, Sun1), Color.FromArgb(SunAlpha, Sun2), Color.FromArgb(SunAlpha, Sun3) };
            cb.Positions = new float[] { 0f, 0.55f, 1f };
            lb.InterpolationColors = cb;
            g.FillEllipse(lb, sunRect);
        }
        {
            int y = cy + 10, h = 3;
            while (y < horizon) { using (var sb = new SolidBrush(LxUtil.Blend(ColTop, ColBottom, Math.Min(1.0, (double)y / Math.Max(1, r.Height))))) g.FillRectangle(sb, cx - rad - 2, y, rad * 2 + 4, h); y += h + Math.Max(3, rad / 10); h += 1 + rad / 40; }
        }
        g.Restore(state);
        using (var gb = new SolidBrush(GroundCol)) g.FillRectangle(gb, 0, horizon, r.Width, r.Height - horizon);
        using (var pen = new Pen(Color.FromArgb(220, GridCol), 1.2f))
        {
            g.DrawLine(pen, 0, horizon, r.Width, horizon);
            double[] hy = new double[] { 0.20, 0.45, 0.72 };
            foreach (double d in hy) { int yy = horizon + (int)(HorizonOff * d); if (yy < r.Height) g.DrawLine(pen, 0, yy, r.Width, yy); }
            for (int i = -9; i <= 9; i++) g.DrawLine(pen, cx, horizon, cx + i * Math.Max(40, r.Width / 5), r.Height);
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

public class LxLabel : Label
{
    public LxLabel() { UseCompatibleTextRendering = true; SetStyle(ControlStyles.OptimizedDoubleBuffer | ControlStyles.SupportsTransparentBackColor, true); }
    protected override void OnPaint(PaintEventArgs e)
    {
        e.Graphics.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAlias;
        base.OnPaint(e);
    }
}

public class LxLink : LinkLabel
{
    public LxLink() { UseCompatibleTextRendering = true; }
    protected override void OnPaint(PaintEventArgs e)
    {
        e.Graphics.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAlias;
        base.OnPaint(e);
    }
}

public class LxCheck : Control
{
    public Color Fore = Color.White, Box = Color.Black, BoxBorder = Color.Gray, Accent = Color.HotPink, AccentFore = Color.Black;
    bool chk;
    public event EventHandler CheckedChanged;
    public LxCheck()
    {
        SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw | ControlStyles.Selectable, true);
        Cursor = Cursors.Hand; TabStop = true;
    }
    public bool Checked { get { return chk; } set { if (chk != value) { chk = value; Invalidate(); if (CheckedChanged != null) CheckedChanged(this, EventArgs.Empty); } } }
    protected override void OnClick(EventArgs e) { Checked = !Checked; base.OnClick(e); }
    protected override void OnKeyDown(KeyEventArgs e) { if (e.KeyCode == Keys.Space) { Checked = !Checked; e.Handled = true; } base.OnKeyDown(e); }
    protected override void OnPaint(PaintEventArgs e)
    {
        var g = e.Graphics;
        if (Parent != null) { var st = g.Save(); g.TranslateTransform(-Left, -Top); InvokePaintBackground(Parent, new PaintEventArgs(g, Bounds)); g.Restore(st); }
        else g.Clear(LxUtil.Backdrop(this));
        g.SmoothingMode = SmoothingMode.AntiAlias;
        int s = 18, y = (Height - s) / 2;
        var r = new Rectangle(1, y, s, s);
        using (var p = LxUtil.Round(r, 5))
        {
            using (var b = new SolidBrush(chk ? Accent : Box)) g.FillPath(b, p);
            using (var pen = new Pen(chk ? Accent : BoxBorder, 1.4f)) g.DrawPath(pen, p);
        }
        if (chk) using (var pen = new Pen(AccentFore, 2.2f) { StartCap = LineCap.Round, EndCap = LineCap.Round, LineJoin = LineJoin.Round })
            g.DrawLines(pen, new PointF[] { new PointF(r.X + 4.5f, r.Y + 9.5f), new PointF(r.X + 7.8f, r.Y + 12.8f), new PointF(r.X + 13.8f, r.Y + 5.8f) });
        g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAlias;
        using (var sf = new StringFormat { LineAlignment = StringAlignment.Center, Trimming = StringTrimming.EllipsisCharacter })
        using (var b = new SolidBrush(Fore)) g.DrawString(Text, Font, b, new RectangleF(s + 9, 0, Width - s - 9, Height), sf);
        if (Focused && ShowFocusCues) using (var pen = new Pen(Accent) { DashStyle = DashStyle.Dot }) g.DrawRectangle(pen, 0, 0, Width - 1, Height - 1);
    }
}

public class LxMenuRenderer : ToolStripRenderer
{
    public Color Back = Color.Black, Fore = Color.White, Hot = Color.HotPink, HotFore = Color.Black, Sel = Color.DimGray, Border = Color.Gray;
    protected override void OnRenderToolStripBackground(ToolStripRenderEventArgs e) { using (var b = new SolidBrush(Back)) e.Graphics.FillRectangle(b, e.AffectedBounds); }
    protected override void OnRenderToolStripBorder(ToolStripRenderEventArgs e) { using (var p = new Pen(Border)) e.Graphics.DrawRectangle(p, 0, 0, e.ToolStrip.Width - 1, e.ToolStrip.Height - 1); }
    protected override void OnRenderImageMargin(ToolStripRenderEventArgs e) { }
    protected override void OnRenderMenuItemBackground(ToolStripItemRenderEventArgs e)
    {
        var mi = e.Item as ToolStripMenuItem;
        bool cur = mi != null && mi.Checked;
        if (!e.Item.Selected && !cur) return;
        e.Graphics.SmoothingMode = SmoothingMode.AntiAlias;
        var r = new Rectangle(4, 1, e.Item.Width - 8, e.Item.Height - 2);
        using (var p = LxUtil.Round(r, 6)) using (var b = new SolidBrush(e.Item.Selected ? Hot : Sel)) e.Graphics.FillPath(b, p);
    }
    protected override void OnRenderItemCheck(ToolStripItemImageRenderEventArgs e) { }
    protected override void OnRenderItemText(ToolStripItemTextRenderEventArgs e)
    {
        e.Graphics.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAlias;
        using (var b = new SolidBrush(e.Item.Selected ? HotFore : Fore))
        using (var sf = new StringFormat { LineAlignment = StringAlignment.Center, Trimming = StringTrimming.EllipsisCharacter, FormatFlags = StringFormatFlags.NoWrap })
            e.Graphics.DrawString(e.Text, e.TextFont, b, new RectangleF(14, 0, e.Item.Width - 22, e.Item.Height), sf);
    }
}

public class LxCombo : Control
{
    public System.Collections.ArrayList Items = new System.Collections.ArrayList();
    public Color Fill = Color.Black, Fore = Color.White, Border = Color.Gray, Hover = Color.DimGray, Arrow = Color.White;
    public LxMenuRenderer Renderer = new LxMenuRenderer();
    public int DropDownWidth = 0, ItemHeight = 20;
    int sel = -1; bool over;
    public event EventHandler SelectedIndexChanged;
    public LxCombo()
    {
        SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw | ControlStyles.Selectable, true);
        Cursor = Cursors.Hand; TabStop = true;
    }
    public int SelectedIndex
    {
        get { return sel; }
        set { int v = (value >= 0 && value < Items.Count) ? value : -1; if (v != sel) { sel = v; Invalidate(); if (SelectedIndexChanged != null) SelectedIndexChanged(this, EventArgs.Empty); } }
    }
    public object SelectedItem { get { return sel >= 0 && sel < Items.Count ? Items[sel] : null; } set { SelectedIndex = value == null ? -1 : Items.IndexOf(value); } }
    public override string Text { get { var o = SelectedItem; return o == null ? "" : o.ToString(); } set { } }
    protected override void OnMouseEnter(EventArgs e) { over = true; Invalidate(); base.OnMouseEnter(e); }
    protected override void OnMouseLeave(EventArgs e) { over = false; Invalidate(); base.OnMouseLeave(e); }
    protected override void OnEnabledChanged(EventArgs e) { Invalidate(); base.OnEnabledChanged(e); }
    protected override void OnKeyDown(KeyEventArgs e)
    {
        if (e.KeyCode == Keys.Down && sel < Items.Count - 1) { SelectedIndex = sel + 1; e.Handled = true; }
        else if (e.KeyCode == Keys.Up && sel > 0) { SelectedIndex = sel - 1; e.Handled = true; }
        else if (e.KeyCode == Keys.Enter || e.KeyCode == Keys.Space || (e.Alt && e.KeyCode == Keys.Down)) { OpenList(); e.Handled = true; }
        base.OnKeyDown(e);
    }
    protected override void OnMouseDown(MouseEventArgs e) { base.OnMouseDown(e); Focus(); if (e.Button == MouseButtons.Left) OpenList(); }
    public void OpenList()
    {
        if (!Enabled || Items.Count == 0) return;
        var m = new ContextMenuStrip();
        m.Renderer = Renderer; m.ShowImageMargin = false; m.ShowCheckMargin = false; m.Font = Font; m.Padding = new Padding(0, 4, 0, 4);
        int w = Math.Max(Width, DropDownWidth);
        for (int i = 0; i < Items.Count; i++)
        {
            var it = new ToolStripMenuItem(Items[i].ToString());
            it.AutoSize = false; it.Size = new Size(w - 2, Math.Max(ItemHeight + 8, Font.Height + 12)); it.Checked = (i == sel); it.Tag = i;
            it.Click += (s, a) => { SelectedIndex = (int)((ToolStripMenuItem)s).Tag; };
            m.Items.Add(it);
        }
        m.Closed += (s, a) => { var cm = (ContextMenuStrip)s; BeginInvoke(new Action(() => cm.Dispose())); };
        m.Show(this, new Point(0, Height + 2));
    }
    protected override void OnPaint(PaintEventArgs e)
    {
        var g = e.Graphics; Color bd = LxUtil.Backdrop(this); g.Clear(bd);
        g.SmoothingMode = SmoothingMode.AntiAlias;
        var r = new Rectangle(0, 0, Width - 1, Height - 1);
        Color f = !Enabled ? LxUtil.Blend(Fill, bd, 0.5) : (over ? Hover : Fill);
        using (var p = LxUtil.Round(r, 8))
        {
            using (var b = new SolidBrush(f)) g.FillPath(b, p);
            using (var pen = new Pen(Focused ? Arrow : Border)) g.DrawPath(pen, p);
        }
        g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAlias;
        Color fc = Enabled ? Fore : LxUtil.Blend(Fore, bd, 0.5);
        using (var sf = new StringFormat { LineAlignment = StringAlignment.Center, Trimming = StringTrimming.EllipsisCharacter, FormatFlags = StringFormatFlags.NoWrap })
        using (var b = new SolidBrush(fc)) g.DrawString(Text, Font, b, new RectangleF(10, 0, Width - 38, Height), sf);
        float cx = Width - 16, cy = Height / 2f;
        using (var pen = new Pen(Enabled ? Arrow : fc, 1.8f) { StartCap = LineCap.Round, EndCap = LineCap.Round, LineJoin = LineJoin.Round })
            g.DrawLines(pen, new PointF[] { new PointF(cx - 4.5f, cy - 2f), new PointF(cx, cy + 2.5f), new PointF(cx + 4.5f, cy - 2f) });
    }
}

public class LxInner : Panel
{
    public LxInner() { SetStyle(ControlStyles.OptimizedDoubleBuffer, true); }
    protected override void SetVisibleCore(bool value) { base.SetVisibleCore(value); if (Parent != null && Parent.Visible != value) Parent.Visible = value; }
}

public class LxVBar : Control
{
    public Color Track = Color.FromArgb(20, 255, 255, 255), Thumb = Color.Gray, ThumbHot = Color.White;
    public LxScrollHost Host;
    int total = 1, view = 1, pos = 0; bool hot, drag; int dragOff;
    public LxVBar() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); }
    public void Set(int t, int v, int p) { if (t != total || v != view || p != pos) { total = Math.Max(1, t); view = Math.Max(1, v); pos = Math.Max(0, p); Invalidate(); } }
    Rectangle ThumbRect()
    {
        int h = Math.Max(36, (int)((long)Height * view / total));
        int range = Math.Max(1, total - view);
        int y = (int)((long)(Height - h) * pos / range);
        return new Rectangle(0, y, Width, h);
    }
    protected override void OnMouseEnter(EventArgs e) { hot = true; Invalidate(); base.OnMouseEnter(e); }
    protected override void OnMouseLeave(EventArgs e) { hot = false; Invalidate(); base.OnMouseLeave(e); }
    protected override void OnMouseDown(MouseEventArgs e)
    {
        var t = ThumbRect();
        if (t.Contains(e.Location)) { drag = true; dragOff = e.Y - t.Y; }
        else if (Host != null) Host.ScrollTo(pos + (e.Y < t.Y ? -view : view));
        base.OnMouseDown(e);
    }
    protected override void OnMouseUp(MouseEventArgs e) { drag = false; base.OnMouseUp(e); }
    protected override void OnMouseMove(MouseEventArgs e)
    {
        if (drag && Host != null)
        {
            var t = ThumbRect(); int free = Math.Max(1, Height - t.Height);
            Host.ScrollTo((int)((long)(e.Y - dragOff) * Math.Max(1, total - view) / free));
        }
        base.OnMouseMove(e);
    }
    protected override void OnMouseWheel(MouseEventArgs e) { if (Host != null) Host.ScrollTo(pos - e.Delta); base.OnMouseWheel(e); }
    protected override void OnPaint(PaintEventArgs e)
    {
        var g = e.Graphics; g.Clear(LxUtil.Backdrop(this)); g.SmoothingMode = SmoothingMode.AntiAlias;
        using (var p = LxUtil.Round(new Rectangle(1, 0, Width - 3, Height - 1), (Width - 3) / 2)) using (var b = new SolidBrush(Track)) g.FillPath(b, p);
        var t = ThumbRect();
        using (var p = LxUtil.Round(new Rectangle(1, t.Y, Width - 3, t.Height - 1), (Width - 3) / 2)) using (var b = new SolidBrush(hot || drag ? ThumbHot : Thumb)) g.FillPath(b, p);
    }
}

public class LxScrollHost : Panel
{
    public LxInner Inner = new LxInner();
    public LxVBar Bar = new LxVBar();
    Timer tm = new Timer();
    public LxScrollHost()
    {
        Inner.AutoScroll = true; Controls.Add(Inner);
        Bar.Host = this; Controls.Add(Bar); Bar.BringToFront();
        tm.Interval = 80; tm.Tick += (s, e) => Sync(); tm.Start();
    }
    protected override void OnResize(EventArgs e) { base.OnResize(e); Inner.SetBounds(0, 0, Width + SystemInformation.VerticalScrollBarWidth, Height); Bar.SetBounds(Width - 10, 4, 8, Height - 8); }
    public void ScrollTo(int y) { Inner.AutoScrollPosition = new Point(0, Math.Max(0, y)); Sync(); }
    public void Sync()
    {
        if (!Visible || !Inner.IsHandleCreated) return;
        int total = Inner.DisplayRectangle.Height, view = Inner.ClientSize.Height, p = -Inner.AutoScrollPosition.Y;
        bool need = total > view + 2;
        if (Bar.Visible != need) Bar.Visible = need;
        if (need) Bar.Set(total, view, p);
    }
}

public class LxPill : Control
{
    public Color Fill = Color.DimGray, Fore = Color.White, Dot = Color.Empty;
    public LxPill() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); }
    public void AutoWidth()
    {
        using (var g = CreateGraphics()) { g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAlias; var sz = g.MeasureString(Text, Font); Width = (int)Math.Ceiling(sz.Width) + (Dot.IsEmpty ? 22 : 34); }
    }
    protected override void OnPaint(PaintEventArgs e)
    {
        var g = e.Graphics; g.Clear(LxUtil.Backdrop(this)); g.SmoothingMode = SmoothingMode.AntiAlias;
        using (var p = LxUtil.Round(new Rectangle(0, 0, Width - 1, Height - 1), (Height - 1) / 2)) using (var b = new SolidBrush(Fill)) g.FillPath(b, p);
        int tx = 11;
        if (!Dot.IsEmpty) { using (var b = new SolidBrush(Dot)) g.FillEllipse(b, 11, Height / 2f - 4f, 8, 8); tx = 24; }
        g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.AntiAlias;
        using (var sf = new StringFormat { LineAlignment = StringAlignment.Center, FormatFlags = StringFormatFlags.NoWrap })
        using (var b = new SolidBrush(Fore)) g.DrawString(Text, Font, b, new RectangleF(tx, 0, Width - tx, Height), sf);
    }
}

public class LxForm : Form
{
    // evita restos de tela (ghosting) ao trocar de tela/aba: a janela inteira passa a ser pintada em buffer unico
    protected override CreateParams CreateParams { get { var cp = base.CreateParams; cp.ExStyle |= 0x02000000; return cp; } }
}

public class LxSpark : Control
{
    public double[] Vals = new double[0];
    public double Target = 0;
    public Color Ok = Color.LightGreen, Warn = Color.Orange, Line = Color.Gray, Grid = Color.DimGray;
    public LxSpark() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); }
    protected override void OnPaint(PaintEventArgs e)
    {
        var g = e.Graphics; g.Clear(LxUtil.Backdrop(this)); g.SmoothingMode = SmoothingMode.AntiAlias;
        int n = Vals.Length; if (n < 2) return;
        double lo = Target, hi = Target;
        for (int i = 0; i < n; i++) { if (Vals[i] < lo) lo = Vals[i]; if (Vals[i] > hi) hi = Vals[i]; }
        lo -= 2; hi += 2; double rng = hi - lo; if (rng < 1) rng = 1;
        float pad = 6f, w = Width - 2 * pad, h = Height - 2 * pad;
        Func<double, float> Y = v => pad + h - (float)((v - lo) / rng) * h;
        using (var gp = new Pen(Grid, 1f) { DashStyle = DashStyle.Dash }) g.DrawLine(gp, pad, Y(Target), Width - pad, Y(Target));
        var pts = new PointF[n];
        for (int i = 0; i < n; i++) pts[i] = new PointF(pad + w * i / (n - 1), Y(Vals[i]));
        using (var lp = new Pen(Line, 1.5f)) g.DrawLines(lp, pts);
        for (int i = 0; i < n; i++) using (var b = new SolidBrush(Vals[i] >= Target ? Ok : Warn)) g.FillEllipse(b, pts[i].X - 3f, pts[i].Y - 3f, 6f, 6f);
    }
}

public static class LxFontLoad
{
    [System.Runtime.InteropServices.DllImport("gdi32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
    public static extern int AddFontResourceEx(string f, uint fl, IntPtr r);
}

'@
Add-Type -ReferencedAssemblies System.Windows.Forms,System.Drawing -TypeDefinition $cs

$lxDir = Split-Path -Parent $MyInvocation.MyCommand.Path   # pasta do launcher (launcher.json, backups)
# fontes do tema (Sora e Pacifico): carregadas só para este processo, nada é instalado no Windows
$script:Pfc = New-Object Drawing.Text.PrivateFontCollection; $script:FamMap = @{}
$fontDir = Join-Path $lxDir 'assets\fonts'
if (Test-Path $fontDir) {
    foreach ($ff in (Get-ChildItem $fontDir -Filter *.ttf)) { try { [void][LxFontLoad]::AddFontResourceEx($ff.FullName, 0x10, [IntPtr]::Zero); $script:Pfc.AddFontFile($ff.FullName) } catch {} }
    foreach ($fm in $script:Pfc.Families) { $script:FamMap[$fm.Name] = $fm }
}
$here = $lxDir                                              # pasta do Larp (options.ini, bin, data, cache...)
$script:SelfPath = $MyInvocation.MyCommand.Path
$ldf = Join-Path $lxDir 'larp-dir.txt'
if (Test-Path $ldf) { $here = (Get-Content $ldf -TotalCount 1).Trim().TrimStart([char]0xFEFF) } elseif (-not (Test-Path (Join-Path $lxDir 'bin\larp.exe'))) { $here = Join-Path (Split-Path -Parent $lxDir) 'LARP-AMD' }

# ======================= Builds cadastradas (builds.json) =======================
# Cada build = nome + link dos releases (GitHub) + pasta de instalação (+ log opcional).
$script:BuildsPath = Join-Path $lxDir 'builds.json'
function Read-GameOf($d) { $f = Join-Path $d 'game-dir.txt'; if (Test-Path $f) { (Get-Content $f -TotalCount 1).Trim().TrimStart([char]0xFEFF) } else { '' } }
function Read-Builds {
    $def = @{ Active = 'principal'; Items = @(@{ id = 'principal'; name = 'Larp principal'; dir = $here; url = 'https://github.com/larpcity/larp/releases'; log = ''; game = (Read-GameOf $here) }) }
    if (-not (Test-Path $script:BuildsPath)) { return $def }
    try {
        $j = Get-Content $script:BuildsPath -Raw | ConvertFrom-Json
        $items = @()
        foreach ($b in @($j.items)) { if ($b.id -and $b.dir) { $items += @{ id = [string]$b.id; name = [string]$b.name; dir = [string]$b.dir; url = [string]$b.url; log = [string]$b.log; game = $(if ($b.game) { [string]$b.game } else { Read-GameOf ([string]$b.dir) }) } } }
        if ($items.Count -eq 0) { return $def }
        $act = [string]$j.active; if (-not ($items | Where-Object { $_.id -eq $act })) { $act = $items[0].id }
        return @{ Active = $act; Items = $items }
    } catch { return $def }
}
function Write-Builds {
    $o = @{ active = $script:Builds.Active; items = @($script:Builds.Items | ForEach-Object { @{ id = $_.id; name = $_.name; dir = $_.dir; url = $_.url; log = $_.log; game = $_.game } }) }
    ConvertTo-Json -InputObject $o -Depth 5 | Set-Content -Encoding UTF8 $script:BuildsPath
}
function Get-ActiveBuild { $script:Builds.Items | Where-Object { $_.id -eq $script:Builds.Active } | Select-Object -First 1 }
$script:Builds = Read-Builds
$ab = Get-ActiveBuild; if ($ab -and $ab.dir) { $here = $ab.dir }
$iniPath = Join-Path $here 'options.ini'
$cfgPath = Join-Path $lxDir 'launcher.json'
$gameFile = Join-Path $here 'game-dir.txt'
$shot = [bool]$Screenshot
function Col($hex) { [Drawing.ColorTranslator]::FromHtml($hex) }

# ======================= Paletas =======================
$PAL = [ordered]@{
    tommy = @{ label = 'Tommy (Vice City)'; sw1 = '#ff4fa3'; sw2 = '#7ff0dd'
        dark  = @{ win = '#052b2f'; win2 = '#0b4a54'; side = '#042126'; card = '#073a40'; bd = '#14707a'; bd2 = '#2a9aa4'; ctl = '#0a454d'; tx = '#fff6ee'; tx2 = '#c2ebe5'; acc = '#ff4fa3'; accfg = '#2a0418'; hover = '#0d5560'; ok = '#7ff0dd'; warn = '#ffd166'; s1 = '#ff4fa3'; s2 = '#ff9f45'; s3 = '#ffd166'; s4 = '#7ff0dd'; sun1 = '#ffd166'; sun2 = '#ff4fa3'; sun3 = '#ff9f45'; grid = '#7ff0dd'; print1 = '#ff6fb5'; print2 = '#ffd166'; print3 = '#19e0c4'; hdr1 = '#042126'; hdr2 = '#073a40'; sky1 = '#150a3a'; sky2 = '#8a2478'; ground = '#0a1630'; palm = '#070418'; hero1 = '#0e5560'; hero2 = '#073a40' }
        light = @{ win = '#f1fbf9'; win2 = '#d5f1ec'; side = '#e2f5f1'; card = '#ffffff'; bd = '#bfe3dc'; bd2 = '#8fcfc5'; ctl = '#ffffff'; tx = '#052b2f'; tx2 = '#3d6f73'; acc = '#d6246e'; accfg = '#ffffff'; hover = '#cdeee8'; ok = '#0a8f6a'; warn = '#a05a00'; s1 = '#ff4fa3'; s2 = '#ff9f45'; s3 = '#ffd166'; s4 = '#19b8a6'; sun1 = '#ffd166'; sun2 = '#ff4fa3'; sun3 = '#ff9f45'; grid = '#0a8f86'; print1 = '#ff8cc0'; print2 = '#ff9f45'; print3 = '#19b8a6'; hdr1 = '#0b6f7a'; hdr2 = '#19b8a6'; sky1 = '#2a1170'; sky2 = '#ff5fa8'; ground = '#2a1048'; palm = '#1a0838'; hero1 = '#ffffff'; hero2 = '#dff3ef' } }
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
    $c = @{ pal = 'tommy'; theme = 'dark'; mode = $null; backup = $true; nvApplied = $null; hdr = 'off' }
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

# traducao (pt-BR) dos rotulos e descricoes das opcoes do settings.ini que o jogo traz em ingles
$script:IniPt = @{
    desired_fps = @('Taxa de quadros desejada', 'Taxa que o jogo mantém ao lado do limite; nenhum leitor dela foi encontrado.')
    directional_shadow_quality = @('Qualidade da sombra do sol', 'Qualidade das sombras do sol.')
    global_illumination_quality = @('Qualidade da iluminação global', 'Qualidade da iluminação global.')
    graphics_quality_preset = @('Predefinição de qualidade', 'Número da predefinição gráfica do jogo; nenhum leitor dela foi encontrado.')
    lighting_quality = @('Qualidade da iluminação', 'Qualidade da iluminação.')
    local_shadow_quality = @('Qualidade das sombras locais', 'Qualidade das sombras das luzes locais.')
    mirror_quality = @('Qualidade dos espelhos', 'Qualidade dos reflexos nos espelhos.')
    particle_quality = @('Qualidade das partículas', 'Qualidade das partículas.')
    reflection_quality = @('Qualidade dos reflexos', 'Qualidade dos reflexos.')
    subsurface_scatter_quality = @('Espalhamento subsuperficial', 'Qualidade do espalhamento sob a superfície (pele e similares).')
    tessellation = @('Tesselação', 'Nível de tesselação.')
    texture_quality = @('Qualidade das texturas', 'Qualidade das texturas; nenhum leitor dela foi encontrado.')
    volumetrics_quality = @('Qualidade volumétrica', 'Qualidade dos efeitos volumétricos (névoa, feixes de luz).')
    water_quality = @('Qualidade da água', 'Qualidade da água.')
    async_compute_enabled = @('Computação assíncrona', 'Deixa o jogo usar a fila de computação assíncrona.')
    alpha_transmission = @('Luz através de superfícies finas', 'Qualidade da luz que atravessa superfícies finas (folhas, tecido).')
    bvh_quality = @('Qualidade das estruturas de ray tracing', 'Qualidade das estruturas usadas no ray tracing.')
    damage_models_enabled = @('Modelos de dano', 'Modelos de dano de veículos e objetos.')
    decal_quality = @('Qualidade dos decalques', 'Qualidade dos decalques.')
    decoration_texture_shift = @('Redução das texturas de decoração', 'Resolução das texturas de decoração, como deslocamento de potência de dois para baixo.')
    deepsurface_quality = @('Qualidade de superfícies profundas', 'Qualidade de superfícies profundas (neve, lama e areia que se deformam).')
    directional_screen_space_shadow_quality = @('Sombras do sol no espaço da tela', 'Qualidade das sombras do sol calculadas no espaço da tela.')
    fur_display_quality = @('Qualidade dos pelos', 'Qualidade dos pelos.')
    grass_lod = @('Distância de detalhe da grama', 'Escala da distância de detalhe da grama.')
    hair_gpu_memory_budget = @('Memória dos cabelos', 'Orçamento de memória dos cabelos na placa de vídeo.')
    hair_simulation_quality = @('Simulação de cabelo', 'Qualidade da simulação dos cabelos.')
    object_detail_distance = @('Distância de detalhe dos objetos', 'Escala da distância de detalhe dos objetos.')
    texture_distance_all = @('Distância de textura, todas', 'Escala da distância de detalhe, todas as texturas.')
    texture_distance_high_mat = @('Distância de textura, mat. alto', 'Escala da distância de detalhe, materiais de alto detalhe.')
    texture_distance_medium_mat = @('Distância de textura, mat. médio', 'Escala da distância de detalhe, materiais de detalhe médio.')
    texture_distance_low_mat = @('Distância de textura, mat. baixo', 'Escala da distância de detalhe, materiais de baixo detalhe.')
    texture_distance_buildings = @('Distância de textura, prédios', 'Escala da distância de detalhe, prédios.')
    texture_distance_objects = @('Distância de textura, objetos', 'Escala da distância de detalhe, objetos.')
    texture_distance_hd_models = @('Distância de textura, modelos HD', 'Escala da distância de detalhe, modelos de alto detalhe.')
    texture_distance_lone_hd = @('Distância de textura, HD isolado', 'Escala da distância de detalhe, modelos de alto detalhe sem modelo pai.')
    texture_distance_distant = @('Distância de textura, distantes', 'Escala da distância de detalhe, modelos distantes.')
    texture_distance_far_1 = @('Distância de textura, longe 1', 'Escala da distância de detalhe, modelos longe, nível 1.')
    texture_distance_far_2 = @('Distância de textura, longe 2', 'Escala da distância de detalhe, modelos longe, nível 2.')
    texture_distance_far_3 = @('Distância de textura, longe 3', 'Escala da distância de detalhe, modelos longe, nível 3.')
    texture_distance_far_4 = @('Distância de textura, longe 4', 'Escala da distância de detalhe, modelos longe, nível 4.')
    small_cull_threshold = @('Tamanho mínimo de objeto pequeno', 'Tamanho abaixo do qual objetos pequenos não são desenhados.')
    texture_upgrades_a_frame = @('Melhorias de textura por quadro', 'Máximo de melhorias de detalhe de textura que o carregador faz por quadro.')
    texture_streaming_quality = @('Qualidade do streaming de texturas', 'Qualidade do carregamento de texturas.')
    lens_flares_screen_res_div_exponent = @('Resolução do lens flare', 'Resolução do lens flare, como divisão da tela por potência de dois.')
    people_texture_limit = @('Limite de textura de pessoas', 'Maior qualidade de textura das pessoas.')
    people_props_texture_limit = @('Limite de textura de acessórios', 'Maior qualidade de textura dos acessórios das pessoas.')
    pom_quality = @('Qualidade do parallax occlusion', 'Qualidade do parallax occlusion mapping.')
    rt_directional_shadows = @('Sombras do sol com ray tracing', 'Sombras do sol calculadas com ray tracing.')
    rt_local_shadows = @('Sombras locais com ray tracing', 'Sombras das luzes locais calculadas com ray tracing.')
    rt_lod_light_shadows = @('Luzes distantes com ray tracing', 'Sombras das luzes distantes calculadas com ray tracing.')
    rt_dynamic_shadows = @('Sombras em movimento com ray tracing', 'Sombras de objetos em movimento calculadas com ray tracing.')
    shadow_alpha_shadow_quality = @('Qualidade de sombras translúcidas', 'Qualidade das sombras de superfícies translúcidas.')
    shadow_alpha_tinted_shadows = @('Sombras translúcidas coloridas', 'Sombras coloridas de superfícies translúcidas.')
    shadow_grass_shadows = @('Sombras da grama', 'Qualidade das sombras da grama.')
    shadow_long_shadows = @('Sombras longas', 'Sombras longas.')
    shadow_particle_shadows = @('Sombras de partículas', 'Sombras das partículas.')
    shadow_soft_shadows = @('Sombras suaves', 'Sombras suaves.')
    sharpen_intensity = @('Intensidade de nitidez (avanç.)', 'Segunda intensidade de nitidez, da parte avançada; nenhum leitor dela foi encontrado.')
    ssro_sample_count = @('Amostras no espaço da tela', 'Amostras do reflexo e da oclusão no espaço da tela.')
    transfer_queues_enabled = @('Filas de transferência', 'Deixa o jogo usar as filas de transferência.')
    tree_quality = @('Qualidade das árvores', 'Qualidade das árvores.')
    tree_tessellation_enabled = @('Tesselação das árvores', 'Tesselação das árvores.')
    imposter_quality = @('Qualidade dos imposters', 'Qualidade dos imposters (substitutos planos de objetos distantes).')
    vehicle_lod_bias = @('Viés de detalhe dos veículos', 'Viés de nível de detalhe dos veículos.')
    vehicle_texture_limit = @('Limite de textura de veículos', 'Maior qualidade de textura dos veículos.')
    vehicle_hd_count = @('Veículos em alto detalhe', 'Quantidade de veículos em alto detalhe ao mesmo tempo.')
    volumetrics_lighting_quality = @('Iluminação volumétrica', 'Qualidade da iluminação dos efeitos volumétricos.')
    volumetrics_raymarch_resolution_unclamped = @('Volumétrico em resolução total', 'Ray marching dos efeitos volumétricos sem limite de resolução.')
    water_lighting_quality = @('Iluminação da água', 'Qualidade da iluminação da água.')
    water_reflection_res_x = @('Largura do reflexo da água', 'Largura do reflexo da água.')
    water_reflection_res_y = @('Altura do reflexo da água', 'Altura do reflexo da água.')
    water_reflection_ssr = @('Reflexo da água no espaço da tela', 'Reflexos no espaço da tela na água.')
    water_simulation_quality = @('Simulação da água', 'Qualidade da simulação da água.')
    water_surface_wave_sim_quality = @('Simulação de ondas', 'Qualidade da simulação das ondas da superfície da água.')
    water_tessellation_quality = @('Tesselação da água', 'Tesselação da água.')
    weapon_texture_limit = @('Limite de textura de armas', 'Maior qualidade de textura das armas.')
    world_height_shadow_quality = @('Sombras do mapa de altura', 'Qualidade das sombras do mapa de altura do mundo.')
    map_msaa = @('Multisampling do mapa', 'Multisampling do mapa.')
    vrs_enabled = @('Shading de taxa variável', 'Shading de taxa variável (VRS).')
    timecycle_quality = @('Qualidade do ciclo do dia', 'Qualidade dos efeitos do ciclo do dia.')
    texture_level_bias = @('Viés de nível de textura', 'Viés de nível de textura somado à mão (abaixo de 0 mais nítido, acima de 0 mais borrado).')
    pipeline_cache_dir = @('Pasta do cache de pipelines', 'Onde ficam os pipelines compilados e as listas de pipelines do jogo.')
    keep_graphics_pipelines = @('Manter pipelines gráficos na RAM', 'Ative só em PCs com 64 GB ou mais de RAM e folga de memória comprometida.')
}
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
            if ($script:IniPt.ContainsKey($key)) { $label = $script:IniPt[$key][0]; $desc = $script:IniPt[$key][1] }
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
function Get-PlayLog { $b = Get-ActiveBuild; if ($b -and $b.log) { if ([IO.Path]::IsPathRooted($b.log)) { return $b.log } else { return (Join-Path $here $b.log) } }; (Join-Path $here 'logs\play.log') }
function Get-PlayLogErr { (Get-PlayLog) + '.err' }
function Get-RepoFromUrl($u) {
    if ("$u" -match 'github\.com[/:]+([^/\s]+)/([^/\s#?]+)') { return ($Matches[1] + '/' + ($Matches[2] -replace '\.git$', '')) }
    $null
}
# Descobre o tipo da build pela propria pasta (BUILD.txt, bin\fsr, bin\dlss).
function Get-BuildInfo($dir) {
    $i = [ordered]@{ Exists = $false; Kind = 'Outro'; Title = ''; Version = ''; Channel = ''; Branch = ''; Pack = ''; Desc = 'Pasta sem larp.exe' }
    if (-not $dir -or -not (Test-Path (Join-Path $dir 'bin\larp.exe'))) { return [pscustomobject]$i }
    $i.Exists = $true
    $bt = Join-Path $dir 'BUILD.txt'
    $first = ''; if (Test-Path $bt) { $first = [string](Get-Content $bt -TotalCount 1) ; $m = Select-String -Path $bt -Pattern '^Branch:\s*(\S+)' | Select-Object -First 1; if ($m) { $i.Branch = $m.Matches[0].Groups[1].Value } }
    $i.Title = $first.Trim().TrimStart([char]0xFEFF)
    $v = Parse-Ver $first; if ($v) { $i.Version = $v.Text }
    $hasFsr = Test-Path (Join-Path $dir 'bin\fsr'); $hasDlss = Test-Path (Join-Path $dir 'bin\dlss')
    if ($first -match '\bAMD\b|-amd') { $i.Kind = 'AMD' } elseif ($first -match 'NVIDIA|\bRTX\b') { $i.Kind = 'NVIDIA' } elseif ($hasDlss) { $i.Kind = 'NVIDIA' } elseif ($hasFsr) { $i.Kind = 'AMD' }
    $i.Channel = if ($first -match '\[Test\]|rc\.\d+') { 'teste (release candidate)' } else { 'estável' }
    $i.Pack = if ($hasFsr -or $hasDlss) { 'instalação FULL (com ' + $(if ($i.Kind -eq 'NVIDIA') { 'DLSS' } else { 'FSR' }) + ')' } else { '' }
    $os = if ($first -match 'Windows') { 'Windows' } else { 'Windows' }
    $i.Desc = "LarpCity $os $($i.Kind)" + $(if ($i.Version) { " $($i.Version)" } else { '' })
    [pscustomobject]$i
}
function Test-GameDir($d) {
    $r = New-Object Collections.ArrayList
    if (-not $d -or -not (Test-Path $d)) { return @([pscustomobject]@{ L = 'err'; T = 'Pasta não encontrada.' }) }
    if (Test-Path (Join-Path $d 'game_scarlett_master.exe')) { [void]$r.Add([pscustomobject]@{ L = 'ok'; T = 'game_scarlett_master.exe encontrado' }) } else { [void]$r.Add([pscustomobject]@{ L = 'err'; T = 'game_scarlett_master.exe não está nessa pasta' }) }
    $miss = @('levels.rpf', 'audio.rpf', 'packs.rpf', 'data.rpf') | Where-Object { -not (Test-Path (Join-Path $d $_)) }
    if ($miss) { [void]$r.Add([pscustomobject]@{ L = 'warn'; T = ('Arquivos do jogo faltando: ' + ($miss -join ', ')) }) } else { [void]$r.Add([pscustomobject]@{ L = 'ok'; T = 'Arquivos .rpf principais presentes (levels, audio, packs, data)' }) }
    if (Test-Path (Join-Path $here 'bin\larp.exe')) { [void]$r.Add([pscustomobject]@{ L = 'ok'; T = 'Pacote Larp encontrado (bin\larp.exe)' }) } else { [void]$r.Add([pscustomobject]@{ L = 'err'; T = 'bin\larp.exe não encontrado ao lado do launcher' }) }
    $r.ToArray()
}
# tamanho do cache de shaders: ~100 mil arquivos (2-3 s para somar), entao e calculado em segundo plano
$script:CacheSync = [hashtable]::Synchronized(@{ GB = $null; At = [datetime]::MinValue; Busy = $false })
$script:CacheShown = [datetime]::MinValue
function Get-CacheSumGB($dir) { [math]::Round((Get-ChildItem $dir -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum / 1GB, 2) }
function Start-CacheScan {
    $cache = Join-Path $here 'cache'
    if ($script:CacheSync.Busy -or -not (Test-Path $cache)) { return }
    $script:CacheSync.Busy = $true
    $ps = [powershell]::Create()
    [void]$ps.AddScript({ param($dir, $sync)
            try { $sync.GB = [math]::Round((Get-ChildItem $dir -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum / 1GB, 2); $sync.At = Get-Date } catch {}
            $sync.Busy = $false }).AddArgument($cache).AddArgument($script:CacheSync)
    [void]$ps.BeginInvoke()
}
function Get-CacheGB {
    $c = $script:CacheSync
    if ($null -eq $c.GB -and $shot) { $c.GB = Get-CacheSumGB (Join-Path $here 'cache'); $c.At = Get-Date }   # modo screenshot: sincrono
    if ($null -eq $c.GB -or ((Get-Date) - $c.At).TotalMinutes -gt 10) { Start-CacheScan }
    $c.GB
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
        } elseif (Test-Path (Join-Path $here 'bin\SDL3.dll')) { add 'warn' ('Controle encontrado (' + ($pad.Names -join ', ') + ') fora do XInput; SDL3.dll já instalado (se falhar, use o modo Xbox).') }
        else { add 'warn' ('Controle encontrado (' + ($pad.Names -join ', ') + ') fora do XInput: use o modo Xbox ou instale o SDL3 (botão acima)') }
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
        $gb = Get-CacheGB
        if ($null -eq $gb) { add 'info' 'Cache de shaders: calculando o tamanho...' }
        elseif ($gb -lt 0.3) { add 'warn' "Cache de shaders pequeno ($gb GB): a 1a abertura demora (30-60 min)" } else { add 'ok' "Cache de shaders: $gb GB" }
    } else { add 'warn' 'Sem cache: a 1a abertura constrói os shaders (30-60 min)' }
    $log = Get-PlayLog
    if (Test-Path $log) {
        $t = Get-Content $log -Raw
        if ([regex]::IsMatch($t, '(?i:0x887A0005|device (lost|removed)|out of memory|panicked)|\sERROR\s')) { add 'warn' 'Última sessão registrou erros (veja logs\play.log)' } else { add 'ok' 'Última sessão sem crash no log' }
        $pc = [regex]::Matches($t, 'host pads: connected: ([^\r\n]{1,90})') | Select-Object -Last 1
        if ($pc) { add 'ok' ('Larp reconheceu controle na última sessão: ' + $pc.Groups[1].Value.Trim()) }
        elseif ($t -match 'host pads: SDL did not open a pad') { add 'warn' 'Na última sessão o SDL não conseguiu abrir o controle (veja logs\play.log)' }
        $ps2 = [regex]::Matches($t, 'picked the button style controls="([^"]*)" style="([^"]*)"') | Select-Object -Last 1
        if ($ps2) { add 'info' ('Ícones de botão na última sessão: ' + $ps2.Groups[2].Value + ' (modo ' + $ps2.Groups[1].Value + ')') }
        $f = [regex]::Matches($t, 'in the world ([\d\.]+) fps') | Select-Object -Last 1
        if ($f) { add 'info' ('Último fps médio no mundo: ' + $f.Groups[1].Value) }
    }
    add 'info' 'Dica: atualize o driver da placa e feche navegador e outros programas pesados antes de jogar.'
    add 'info' 'Dica: ligue o Modo de Jogo do Windows e deixe o plano de energia em Alto desempenho.'
    add 'info' 'Dica: rode o 2b-Optional-Defender-Exclusion-RunAsAdmin.bat (pasta do Larp) para excluir o jogo do Defender.'
    add 'info' 'Dica: se o fps cair depois de uma hora, feche e abra o jogo de novo (problema conhecido da versão de teste).'
    if ($hw.VramGB -le 8.5) { add 'info' 'Dica: com 8 GB de VRAM ou menos, use o preset Desempenho e acompanhe a VRAM no painel F9.' }
    $L
}

# ======================= Estado =======================
$script:FakeGpu = $FakeGpu
$script:Cfg = Read-Cfg
$firstRun = -not (Test-Path $cfgPath)
if ($ShotPal) { $script:Cfg.pal = $ShotPal }
if ($ShotTheme) { $script:Cfg.theme = $ShotTheme }
if ($script:Cfg.pal -eq 'vice') { $script:Cfg.pal = 'tommy' }
if (-not $PAL.Contains($script:Cfg.pal)) { $script:Cfg.pal = 'tommy' }
if ($script:Cfg.theme -notin 'dark', 'light') { $script:Cfg.theme = 'dark' }
$script:HW = Get-Hardware
$script:Rec = Get-Recommendation $script:HW
Load-Ini
$opt = Read-Options
$S = @{ mode = $(if ($script:Cfg.mode) { $script:Cfg.mode } else { $script:Rec.Mode }); fps = [int]$opt.frame_rate; bdef = ($opt.stream_budget -notmatch '^\d+$')
    budget = $(if ($opt.stream_budget -match '^\d+$') { [int]$opt.stream_budget } else { $script:Rec.Budget }); fg = $opt.fsr_fg_version
    nvmb = $(if ($script:Cfg.nvApplied) { [int]$script:Cfg.nvApplied } else { $script:Rec.NvMb }); prof = $(if ($null -ne $script:Cfg.prof) { [int]$script:Cfg.prof } else { $script:Rec.Prof })
    ptarget = $(if ($script:Cfg.perfTarget) { [int]$script:Cfg.perfTarget } elseif ($script:Rec.Fps -lt 60) { 40 } else { 60 }); plow = $(if ($script:Cfg.perfLow) { [int]$script:Cfg.perfLow } elseif ($script:Rec.Fps -lt 60) { 30 } else { 40 }); prompts = $(if ($script:Cfg.prompts) { [string]$script:Cfg.prompts } else { 'auto' }); f10 = @{}; backup = [bool]$script:Cfg.backup; tab = 'rec'; sub = 'img' }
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
    if (-not $script:Fonts.ContainsKey($k)) {
        $fam = $null; $sz = [single]$size
        if ($script:FamMap.Count -gt 0) {
            if ($family -eq 'Segoe UI') { $fam = $script:FamMap[$(if ($bold) { 'Inter SemiBold' } else { 'Inter' })]; $sz = [single][math]::Max(8.8, $size * 1.04) }
            elseif ($family -eq 'xb') { $fam = $script:FamMap['Sora ExtraBold']; $sz = [single]($size * 0.96) }
            elseif ($family -eq 'brand') { $fam = $script:FamMap['Pacifico'] }
        }
        if ($fam) { $script:Fonts[$k] = New-Object Drawing.Font($fam, $sz, [Drawing.FontStyle]::Regular) }
        else { if ($family -in 'xb', 'brand') { $family = 'Segoe UI' }; $script:Fonts[$k] = New-Object Drawing.Font($family, [single]$size, $(if ($bold) { [Drawing.FontStyle]::Bold } else { [Drawing.FontStyle]::Regular })) }
    }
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
    $l = New-Object LxLabel; $l.Text = $text; $l.SetBounds($x, $y, $w, $h); $l.BackColor = [Drawing.Color]::Transparent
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
    $c = New-Object LxCombo; $c.SetBounds($x, $y, $w, 30); $c.Font = Get-Font 8.5 $false
    $parent.Controls.Add($c); Reg $c 'combo' $list
}
function Mk-Scroll($parent, $x, $y, $w, $h) { $hs = New-Object LxScrollHost; $hs.SetBounds($x, $y, $w, $h); $parent.Controls.Add($hs); Reg $hs 'scroll' | Out-Null; Reg $hs.Inner 'win' | Out-Null; $hs }
function Mk-Link($parent, $x, $y, $w, $h, $list = $script:Reg) {
    $l = New-Object LxLink; $l.SetBounds($x, $y, $w, $h); $l.BackColor = [Drawing.Color]::Transparent; $l.Font = Get-Font 8 $false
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
$form = New-Object LxForm
$icoPath = Join-Path $lxDir 'assets\tommy-laucher.ico'
if (Test-Path $icoPath) { try { $form.Icon = New-Object System.Drawing.Icon -ArgumentList $icoPath } catch {} }
$form.Text = 'Tommy Laucher'; $form.StartPosition = 'CenterScreen'; $form.ClientSize = New-Object Drawing.Size(1060, 858)
$form.FormBorderStyle = 'FixedSingle'; $form.MaximizeBox = $false; $form.Font = Get-Font 9 $false

$strip = New-Object LxStrip; $strip.SetBounds(0, 0, 1060, 0); $form.Controls.Add($strip); Reg $strip 'strip' | Out-Null; $strip.Visible = $false
$head = New-Object LxBg; $head.SetBounds(0, 0, 1060, 0); $form.Controls.Add($head); Reg $head 'hdr' | Out-Null; $head.Visible = $false

$root = New-Object LxBg; $root.SetBounds(0, 0, 1060, 858); $form.Controls.Add($root); Reg $root 'bg' | Out-Null

# ---------- Tela 1: pasta do jogo ----------
$scrFolder = Mk-Panel $root 0 0 1060 858 'tp'
$fCard = Mk-Card $scrFolder 220 276 620 440 'card' $script:Reg 12
Mk-Label $fCard 'Passo 1 de 3  ·  Pasta do jogo   ›   Hardware   ›   Jogar' 28 24 564 20 'muted' 9 | Out-Null
Mk-Label $fCard 'Onde está o seu jogo?' 28 48 564 48 'head' 22 $true | Out-Null
Mk-Label $fCard 'Selecione a pasta que contém o game_scarlett_master.exe. Isso é pedido só na primeira vez; depois fica salvo e você pode trocar em "Alterar pasta".' 28 104 564 48 'muted' 9.5 | ForEach-Object { $_.AutoEllipsis = $false }
$txtPath = New-Object Windows.Forms.TextBox; $txtPath.SetBounds(28, 168, 456, 30); $txtPath.ReadOnly = $true; $txtPath.TabStop = $false; $txtPath.Font = Get-Font 10 $false; $fCard.Controls.Add($txtPath); Reg $txtPath 'ctl' | Out-Null
$btnBrowse = Mk-Btn $fCard 'Procurar...' 496 164 96 34 'btn'
$chkCard = Mk-Card $fCard 28 214 564 108 'cardctl' $script:Reg 8
$chkLbls = @()
foreach ($i in 0..2) { $chkLbls += , @((Mk-Label $chkCard '' 14 (10 + $i * 30) 22 24 'ok' 10 $true), (Mk-Label $chkCard '' 40 (10 + $i * 30) 510 24 'text' 9.5)) }
$btnContinue = Mk-Btn $fCard 'Continuar' 402 340 190 46 'btnacc' 11
$btnFolderBack = Mk-Btn $fCard 'Voltar' 204 340 190 46 'btn' 11; $btnFolderBack.Visible = $false
$fArt = New-Object LxBg; $fArt.SetBounds(220, 120, 620, 140); $scrFolder.Controls.Add($fArt); Reg $fArt 'fart' | Out-Null
$fArt.Region = New-Object Drawing.Region([LxUtil]::Round((New-Object Drawing.Rectangle(0, 0, 620, 140)), 18))

# ---------- Tela 2: launcher ----------
$scrMain = Mk-Panel $root 0 0 1060 858 'tp'
$side = Mk-Panel $scrMain 0 0 210 858 'side'
Mk-Panel $scrMain 209 0 1 858 'sep' | Out-Null
$lblBr1 = Mk-Label $side 'Tommy' 20 14 180 46 'ok' 20 $false; $lblBr1.Font = Get-Font 21 $false 'brand'; $lblBr1.AutoEllipsis = $false
$lblBr2 = Mk-Label $side 'Laucher' 20 54 180 46 'acc' 20 $false; $lblBr2.Font = Get-Font 21 $false 'brand'; $lblBr2.AutoEllipsis = $false
$navTabs = @{}
$ni = 0
foreach ($t in @(@('rec', 'Início'), @('manual', 'Gráficos'), @('perf', 'Desempenho'), @('check', 'Diagnóstico'), @('builds', 'Instalações'))) {
    $b = Mk-Btn $side $t[1] 12 (116 + $ni * 48) 186 42 'nav' 10; $b.TabStop = $false; $b.AccessibleName = $t[0]; $navTabs[$t[0]] = $b
    $b.Add_Click({ param($s, $e) Show-Tab $s.AccessibleName }); $ni++
}
$art = New-Object LxBg; $art.SetBounds(0, 560, 209, 200); $side.Controls.Add($art); Reg $art 'art' | Out-Null
$lblSbCap = Mk-Label $side 'PORT ATIVO (LARP)' 16 520 178 16 'muted' 8 $true; $lblSbCap.Visible = $false
$lblBuildName = Mk-Label $side '' 16 538 180 20 'text' 10 $true; $lblBuildName.Visible = $false
$lblBuildKind = Mk-Label $side '' 16 560 180 60 'muted' 8; $lblBuildKind.AutoEllipsis = $false; $lblBuildKind.Visible = $false
$lblSbBuild = Mk-Label $side 'BUILD (INSTALL)' 16 372 178 16 'muted' 8 $true; $lblSbBuild.Visible = $false
$lblPath = Mk-Label $side '' 16 390 180 44 'text' 8; $lblPath.AutoEllipsis = $false; $lblPath.Visible = $false
$btnChange = Mk-Btn $side 'Alterar pasta' 16 438 178 30 'btn' 8.5; $btnChange.Visible = $false
$btnDark = Mk-Btn $side 'Escuro' 16 776 86 32 'seg' 9
$btnLight = Mk-Btn $side 'Claro' 108 776 86 32 'seg' 9
$btnLight.Add_Click({ $script:Cfg.theme = 'light'; Apply-Theme; if (-not $script:shot) { Write-Cfg } })
$btnDark.Add_Click({ $script:Cfg.theme = 'dark'; Apply-Theme; if (-not $script:shot) { Write-Cfg } })

$topbar = Mk-Panel $scrMain 210 0 850 64 'side'
Mk-Panel $topbar 0 63 850 1 'sep' | Out-Null
Mk-Label $topbar 'Port ativo' 24 20 76 24 'muted' 9.5 | ForEach-Object { $_.TextAlign = 'MiddleLeft'; $_ } | Out-Null
$lblTopPort = Mk-Label $topbar '' 98 20 380 24 'text' 9.5 $true; $lblTopPort.TextAlign = 'MiddleLeft'
$lblMsg = Mk-Label $topbar '' 480 22 340 20 'ok' 8.5 $true; $lblMsg.TextAlign = 'MiddleRight'
$btnUpd = Mk-Btn $topbar 'Atualização disponível' 606 14 220 34 'btnacc' 8.5; $btnUpd.Visible = $false
$btnUpd.Add_Click({ Do-Update })
$btnPlayTop = Mk-Btn $topbar 'JOGAR' 650 8 176 48 'play' 14; $btnPlayTop.Visible = $false
$foot = Mk-Panel $scrMain 210 794 850 64 'side'
Mk-Panel $foot 0 0 850 1 'sep' | Out-Null
Mk-Label $foot 'Port a executar (onde o Larp está)' 16 6 230 16 'muted' 7.5 | Out-Null
$cmbBuild = Mk-Combo $foot 16 24 230; $cmbBuild.DropDownWidth = 380; $cmbBuild.Font = Get-Font 8.5 $true; $cmbBuild.ItemHeight = 22; $cmbBuild.Height = 32
$bldCard = Mk-Card $foot 256 8 170 50 'cardctl' $script:Reg 8; $bldCard.Cursor = [Windows.Forms.Cursors]::Hand
Mk-Label $bldCard 'Build (jogo instalado)' 10 5 150 16 'muted' 7.5 | Out-Null
$lblBldVal = Mk-Label $bldCard '' 10 23 150 20 'text' 8.5 $true
$script:Tip0 = New-Object Windows.Forms.ToolTip
foreach ($cc in @($bldCard) + @($bldCard.Controls)) { $cc.Cursor = [Windows.Forms.Cursors]::Hand; $script:Tip0.SetToolTip($cc, 'Clique para trocar a pasta do jogo'); $cc.Add_Click({ Show-Screen 'folder' }) }
$chkBackup = New-Object LxCheck; $chkBackup.Text = 'Backup do save ao abrir'; $chkBackup.SetBounds(438, 18, 168, 30); $chkBackup.Font = Get-Font 8.5 $false
$foot.Controls.Add($chkBackup); Reg $chkBackup 'chk' | Out-Null
$btnSave = Mk-Btn $foot 'Salvar alterações' 610 9 112 46 'btn' 8.5
$btnPlay = Mk-Btn $foot 'JOGAR' 730 7 108 50 'play' 13

# ---- aba Início ----
$pnlRec = Mk-Panel $scrMain 210 64 850 730 'tp'
$pnlHid = Mk-Panel $pnlRec 0 0 10 10 'tp'; $pnlHid.Visible = $false   # guarda rótulos antigos que ainda recebem texto
$heroCard = Mk-Card $pnlRec 24 18 802 320 'hero' $script:Reg 20
$heroArt = New-Object LxBg; $heroArt.SetBounds(470, 1, 331, 318); $heroCard.Controls.Add($heroArt); Reg $heroArt 'hart' | Out-Null
$heroArt.Region = New-Object Drawing.Region([LxUtil]::Round((New-Object Drawing.Rectangle(-60, 0, 391, 318)), 19))
$pillStatus = New-Object LxPill; $pillStatus.SetBounds(32, 28, 150, 28); $pillStatus.Font = Get-Font 8.5 $true; $heroCard.Controls.Add($pillStatus); Reg $pillStatus 'pillok' | Out-Null
$btnHeroGo = Mk-Btn $heroCard 'Ver diagnóstico' 322 28 138 28 'btn' 8.5; $btnHeroGo.Add_Click({ Show-Tab 'check' })
$lblHeroTitle = Mk-Label $heroCard '' 30 66 430 96 'head' 26 $true; $lblHeroTitle.AutoEllipsis = $false
$lblHeroSub = Mk-Label $heroCard '' 32 166 430 44 'muted' 9.5; $lblHeroSub.AutoEllipsis = $false
$lblNotes = Mk-Label $heroCard '' 32 290 430 20 'warn' 8 $true; $lblNotes.AutoEllipsis = $false
$lblHeroChip = Mk-Label $pnlHid '' 0 0 10 10 'ok' 9
$lblHeroChecks = Mk-Label $pnlHid '' 0 0 10 10 'text' 9
$script:HeroPills = New-Object Collections.ArrayList
# bloco 1: Seu PC
$hwCard = Mk-Card $pnlRec 24 354 258 360 'card' $script:Reg 18
Mk-Panel $hwCard 8 21 3 16 'accbar' | Out-Null; Mk-Label $hwCard 'Seu PC' 18 16 220 26 'text' 10.5 $true | Out-Null
$lblBadge = New-Object Windows.Forms.Label; $lblBadge.SetBounds(0, 0, 10, 10); $pnlHid.Controls.Add($lblBadge)
$lblTier = Mk-Label $pnlHid '' 0 0 10 10 'muted' 8
$lblGpu = Mk-Label $pnlHid '' 0 0 10 10 'text' 9
$hwKeys = @(); $hwVals = @()
foreach ($i in 0..4) {
    $yy = 56 + $i * 46
    if ($i -gt 0) { Mk-Panel $hwCard 18 ($yy - 10) 222 1 'sep' | Out-Null }
    $hk = Mk-Label $hwCard '' 18 $yy 100 26 'muted' 8.5; $hk.TextAlign = 'MiddleLeft'; $hwKeys += $hk
    $hv = Mk-Label $hwCard '' 112 $yy 128 26 'text' 9 $true; $hv.TextAlign = 'MiddleRight'; $hwVals += $hv
}
$btnDetect = Mk-Btn $hwCard 'Reidentificar PC' 18 304 222 36 'btn' 8.5
# bloco 2: Perfil de qualidade (os botoes sao criados junto dos presets)
$cardPerfil = Mk-Card $pnlRec 298 354 258 360 'card' $script:Reg 18
Mk-Panel $cardPerfil 8 21 3 16 'accbar' | Out-Null; Mk-Label $cardPerfil 'Perfil de qualidade' 18 16 220 26 'text' 10.5 $true | Out-Null
# bloco 3: Ultima sessao
$cardVal = Mk-Card $pnlRec 572 354 254 360 'card' $script:Reg 18
Mk-Panel $cardVal 8 21 3 16 'accbar' | Out-Null; Mk-Label $cardVal 'Última sessão' 18 16 220 26 'text' 10.5 $true | Out-Null
$lblLsScore = Mk-Label $cardVal '--' 14 48 120 60 'warn' 30 $true; $lblLsScore.Font = Get-Font 30 $true 'xb'; $lblLsScore.AutoEllipsis = $false; $lblLsScore.AutoSize = $true
$lblLsOf = Mk-Label $cardVal 'de 10' 120 80 100 24 'muted' 9.5
$barLs = New-Object LxBar; $barLs.SetBounds(18, 120, 218, 10); $cardVal.Controls.Add($barLs); Reg $barLs 'bar' | Out-Null; $barLs.AccessibleName = 'warnfill'
$lsRows = @()
foreach ($i in 0..1) {
    $yy = 146 + $i * 46
    if ($i -gt 0) { Mk-Panel $cardVal 18 ($yy - 10) 218 1 'sep' | Out-Null }
    $lk = Mk-Label $cardVal $(if ($i -eq 0) { 'Média' } else { '1% mais lento' }) 18 $yy 100 26 'muted' 8.5; $lk.TextAlign = 'MiddleLeft'
    $lv = Mk-Label $cardVal '' 108 $yy 128 26 'text' 9 $true; $lv.TextAlign = 'MiddleRight'; $lsRows += $lv
}
$lblLsWhen = Mk-Label $cardVal '' 18 240 218 40 'muted' 8; $lblLsWhen.AutoEllipsis = $false
$btnLsMore = Mk-Btn $cardVal 'Ver desempenho' 18 304 218 36 'btn' 8.5
$btnLsMore.Add_Click({ Show-Tab 'perf' })
$cfgCards = $null
$lblRecState = Mk-Label $pnlHid '' 0 0 10 10 'ok' 8.5 $true
$btnApply = Mk-Btn $pnlHid 'Aplicar recomendado' 0 0 10 10 'btn' 9
# rotulos antigos (nao exibidos)
$lblVT = Mk-Label $pnlHid '' 0 0 10 10 'acc' 9
$vdKeys = @(); $vdVals = @(); foreach ($i in 0..2) { $vdKeys += Mk-Label $pnlHid '' 0 0 10 10 'muted' 8; $vdVals += Mk-Label $pnlHid '' 0 0 10 10 'text' 9 }
$lblTip = Mk-Label $pnlHid '' 0 0 10 10 'text' 9

# ---- aba Gráficos ----
$pnlMan = Mk-Panel $scrMain 210 64 850 730 'tp'
Mk-Label $pnlMan 'Gráficos' 24 18 440 34 'head' 16 $true | Out-Null
$lblManSub = Mk-Label $pnlMan 'Comece pelo recomendado. "Jogo (F10)" edita as mesmas opções do menu F10 antes de você entrar no jogo.' 24 54 440 36 'muted' 9; $lblManSub.AutoEllipsis = $false
$subBtns = @{}
$sx = 494
foreach ($t in @(@('basic', 'Básico', 96), @('img', 'Jogo (F10)', 112), @('adv', 'Avançado', 112))) {
    $b = Mk-Btn $pnlMan $t[1] $sx 24 $t[2] 34 'seg'; $b.AccessibleName = $t[0]; $subBtns[$t[0]] = $b
    $b.Add_Click({ param($s, $e) Show-Sub $s.AccessibleName }); $sx += $t[2] + 6
}
# Básico
$pnlBasic = Mk-Panel $pnlMan 24 104 802 610 'tp'
$bl = Mk-Card $pnlBasic 0 0 394 440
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
$chkBud = New-Object LxCheck; $chkBud.Text = 'Usar o padrão do jogo (sem limite)'; $chkBud.SetBounds(140, 216, 240, 26); $chkBud.Font = Get-Font 8.5 $false; $bl.Controls.Add($chkBud); Reg $chkBud 'chk' | Out-Null
Mk-Label $bl 'Limita a VRAM usada para texturas e geometria. Valor alto demais pode fechar o jogo por falta de memória; baixo demais deixa as texturas borradas.' 16 252 362 60 'muted' 8 | ForEach-Object { $_.AutoEllipsis = $false }
Mk-Label $bl 'Ícones dos botões no jogo' 16 324 220 18 'text' 9 $true | Out-Null
New-Seg $bl 'prompts' @(@('auto', 'Automático', 100), @('xbox', 'Xbox', 66), @('ps', 'PlayStation', 100), @('keys', 'Teclado', 80)) 16 348 30
Mk-Label $bl 'Automático: usa ícones de controle quando o launcher detecta um controle conectado; sem controle, o jogo decide.' 16 384 362 34 'muted' 8 | ForEach-Object { $_.AutoEllipsis = $false }
$br = Mk-Card $pnlBasic 408 0 394 440
$lblVendTitle = Mk-Label $br '' 16 14 360 20 'acc' 9.5 $true
$grpAmd = Mk-Panel $br 0 40 394 300 'tp'
Mk-Label $grpAmd 'FSR frame generation (versão)' 16 6 362 18 'text' 9 $true | Out-Null
$lnkFg = Mk-Link $grpAmd 16 26 362 18
New-Seg $grpAmd 'fg' @(@('default', 'default', 100), @('3.1', '3.1', 100)) 16 50
Mk-Label $grpAmd '"default" usa a versão mais nova que o driver oferece. Em placas RX 9000, se a geração de quadros falhar, use 3.1.' 16 92 362 50 'muted' 8 | ForEach-Object { $_.AutoEllipsis = $false }
$grpNv = Mk-Panel $br 0 40 394 300 'tp'
Mk-Label $grpNv 'Perfil NVIDIA (shader heap)' 16 6 362 18 'text' 9 $true | Out-Null
$lnkNv = Mk-Link $grpNv 16 26 362 18
New-Seg $grpNv 'nvmb' @(@(1024, '1024 MB', 100), @(2048, '2048 MB', 100)) 16 50
Mk-Label $grpNv 'Evita crash por falta de VRAM (Device Lost). O launcher aplica com larp.exe nv-profile (pede permissão de administrador ao jogar).' 16 90 362 44 'muted' 8 | ForEach-Object { $_.AutoEllipsis = $false }
Mk-Label $grpNv 'Perfil de shaders (comunidade)' 16 144 230 18 'text' 9 $true | Out-Null
$lnkProf = Mk-Link $grpNv 16 162 362 18
New-Seg $grpNv 'prof' @(@(0, 'Baixo/Médio', 112), @(1, 'Intermediário', 118), @(2, 'Alto/Ultra', 104)) 16 186
$lblProfD = Mk-Label $grpNv '' 16 228 362 54 'muted' 8; $lblProfD.AutoEllipsis = $false
$stCap = Mk-Label $br 'Estado detectado' 16 0 360 18 'acc' 9.5 $true; $stKeys = @(); $stVals = @()
foreach ($i in 0..4) {
    $sk = Mk-Label $br '' 16 0 150 22 'muted' 8.5; $sk.TextAlign = 'MiddleLeft'; $stKeys += $sk
    $sv2 = Mk-Label $br '' 150 0 228 22 'text' 9 $true; $sv2.TextAlign = 'MiddleRight'; $stVals += $sv2
}
$sumCard = Mk-Card $pnlBasic 0 456 802 96
Mk-Label $sumCard 'Configuração efetiva (o que será gravado ao salvar)' 16 10 500 18 'acc' 9.5 $true | Out-Null
$sumKeys = @(); $sumVals = @()
foreach ($i in 0..4) {
    $x = 16 + $i * 156
    $sk = Mk-Label $sumCard '' $x 34 148 16 'muted' 8.5; $sumKeys += $sk
    $sv2 = Mk-Label $sumCard '' $x 54 148 28 'text' 10.5 $true; $sv2.AutoEllipsis = $true; $sumVals += $sv2
}
# F10
$pnlF10 = Mk-Panel $pnlMan 24 104 802 610 'tp'
$lblF10Note = Mk-Label $pnlF10 '' 0 0 480 40 'muted' 8.5; $lblF10Note.AutoEllipsis = $false
$lblFilter = Mk-Label $pnlF10 'Filtrar:' 560 8 56 20 'muted' 8.5; $lblFilter.Visible = $false
$txtFilter = New-Object Windows.Forms.TextBox; $txtFilter.SetBounds(492, 5, 200, 26); $txtFilter.Font = Get-Font 9.5 $false; $pnlF10.Controls.Add($txtFilter); Reg $txtFilter 'ctl' | Out-Null
Add-Type -Namespace W -Name M -MemberDefinition '[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, string lParam);'
$txtFilter.Add_HandleCreated({ try { [void][W.M]::SendMessage($txtFilter.Handle, 0x1501, [IntPtr]1, 'Buscar opção...') } catch {} })
$btnFClear = Mk-Btn $pnlF10 ([string][char]0x00D7) 696 5 28 26 'btn' 11; $btnFClear.Add_Click({ $txtFilter.Text = ''; $txtFilter.Focus() })
$lblFCount = Mk-Label $pnlF10 '' 728 5 74 26 'muted' 8.5; $lblFCount.TextAlign = 'MiddleRight'; $lblFCount.AutoEllipsis = $false
$script:F10Chip = 'all'; $chipBtns = @{}; $cx = 0
foreach ($cd in @(@('all', 'Todos', 74), @('changed', 'Alterados', 104), @('untested', 'Não testados', 120))) {
    $cb2 = Mk-Btn $pnlF10 $cd[1] $cx 46 $cd[2] 28 'seg' 8.5; $cb2.AccessibleName = 'chip:' + $cd[0]; $chipBtns[$cd[0]] = $cb2; $cx += $cd[2] + 6
}
$chipBtns['all'].Selected = $true
$btnFRestore = Mk-Btn $pnlF10 'Restaurar tudo ao recomendado' 560 46 242 28 'btn' 8.5
$pnlList = (Mk-Scroll $pnlF10 0 82 802 528).Inner

# ---- aba Diagnóstico ----
$pnlChk = Mk-Panel $scrMain 210 64 850 730 'tp'
Mk-Label $pnlChk 'Diagnóstico' 24 18 440 34 'head' 16 $true | Out-Null
$lblChkSum = Mk-Label $pnlChk '' 24 54 300 20 'muted' 9
$chkOnly = New-Object LxCheck; $chkOnly.Text = 'Só problemas'; $chkOnly.SetBounds(340, 51, 160, 26); $chkOnly.Font = Get-Font 8.5 $false; $pnlChk.Controls.Add($chkOnly); Reg $chkOnly 'chk' | Out-Null
$btnSdl = Mk-Btn $pnlChk 'Instalar suporte a controle (SDL3)' 220 22 270 34 'btnacc' 8.5; $btnSdl.Visible = $false
$btnChkRe = Mk-Btn $pnlChk 'Reverificar' 556 22 120 34 'btn' 9
$btnChkCopy = Mk-Btn $pnlChk 'Copiar relatório' 684 22 142 34 'btn' 9
$chkList = Mk-Card $pnlChk 24 90 802 636

# ---- aba Builds e fontes (configurador de importação) ----
$script:DynB = New-Object Collections.ArrayList
$script:DynBS = New-Object Collections.ArrayList
$script:BSel = $null
function Mk-Text($parent, $x, $y, $w) { $t = New-Object Windows.Forms.TextBox; $t.Multiline = $true; $t.WordWrap = $false; $t.AcceptsReturn = $false; $t.ScrollBars = 'None'; $t.SetBounds($x, $y, $w, 28); $t.Font = Get-Font 9.5 $false; $parent.Controls.Add($t); Reg $t 'ctl' }
$pnlBld = Mk-Panel $scrMain 210 64 850 730 'tp'
Mk-Label $pnlBld 'Instalações' 24 18 560 34 'head' 16 $true | Out-Null
Mk-Label $pnlBld 'PORT = onde está o Larp (larp.exe + releases). BUILD = onde o jogo está instalado (INSTALL). Escolha o par ao lado do JOGAR.' 24 54 802 20 'muted' 9 | Out-Null
$bsList = Mk-Btn $pnlBld 'Ports cadastrados' 24 84 180 30 'seg' 9; $bsList.AccessibleName = 'list'
$bsSrc = Mk-Btn $pnlBld 'Fontes da análise' 210 84 180 30 'seg' 9; $bsSrc.AccessibleName = 'src'
$bsList.Add_Click({ Show-BSub 'list' }); $bsSrc.Add_Click({ Show-BSub 'src' })
# -- sub-aba: builds cadastradas --
$bPnlList = Mk-Panel $pnlBld 0 124 850 604 'tp'
$bListCard = Mk-Card $bPnlList 24 0 340 600
Mk-Label $bListCard 'Ports (Larp) + build (INSTALL)' 16 10 300 20 'acc' 10 $true | Out-Null
Mk-Panel $bListCard 16 34 308 1 'sep' | Out-Null
$btnBNew = Mk-Btn $bListCard '+ Novo port' 16 552 308 36 'btn' 9.5
$bForm = Mk-Card $bPnlList 376 0 450 600
$lblBFormT = Mk-Label $bForm 'Dados da build' 16 10 270 20 'acc' 10 $true
Mk-Panel $bForm 16 34 418 1 'sep' | Out-Null
$btnBAdv = Mk-Btn $bForm 'Avançado  ▾' 314 6 120 24 'btn' 8
Mk-Label $bForm 'Nome (para escolher depois)' 16 38 400 16 'muted' 8 $true | Out-Null
$txtBName = Mk-Text $bForm 16 56 418
$lblBUrlT = Mk-Label $bForm 'Link dos releases do port (GitHub)' 16 92 400 16 'muted' 8 $true
$txtBUrl = Mk-Text $bForm 16 110 418
$lblBUrlH = Mk-Label $bForm 'Ex.: https://github.com/larpcity/larp/releases  (vazio = sem atualização)' 16 142 418 16 'muted' 8
$lblBDirT = Mk-Label $bForm 'Pasta do PORT (onde está o Larp: bin\larp.exe, options.ini)' 16 160 400 16 'muted' 8 $true
$txtBDir = Mk-Text $bForm 16 178 330
$btnBBrowse = Mk-Btn $bForm 'Procurar...' 354 178 80 28 'btn' 8.5
$lblBGameT = Mk-Label $bForm 'Pasta da BUILD (onde o jogo está instalado: INSTALL)' 16 212 400 16 'muted' 8 $true
$txtBGame = Mk-Text $bForm 16 230 330
$btnBBrowseG = Mk-Btn $bForm 'Procurar...' 354 230 80 28 'btn' 8.5
$lblBLogT = Mk-Label $bForm 'Arquivo de log do port (opcional; vazio = logs\play.log do port)' 16 264 400 16 'muted' 8 $true
$txtBLog = Mk-Text $bForm 16 282 418
$bInfo = Mk-Card $bForm 16 318 418 104 'cardctl' $script:Reg 8
$lblBiT = Mk-Label $bInfo '' 12 8 394 20 'acc' 9.5 $true
$lblBiL = Mk-Label $bInfo '' 12 28 394 74 'text' 8; $lblBiL.AutoEllipsis = $false
$lblBMsg = Mk-Label $bForm '' 16 426 418 26 'muted' 8.5; $lblBMsg.AutoEllipsis = $false
$btnBSave = Mk-Btn $bForm 'Salvar' 16 456 134 36 'btn' 9.5
$btnBTest = Mk-Btn $bForm 'Testar link' 158 456 134 36 'btn' 9.5
$btnBDel = Mk-Btn $bForm 'Remover' 300 456 134 36 'btn' 9.5
$btnBUse = Mk-Btn $bForm 'Usar este port' 16 500 418 40 'btnacc' 10.5
$btnBOpen = Mk-Btn $bForm 'Abrir pasta' 16 548 418 32 'btn' 8.5
$script:BAdv = $false
function Set-BAdv([bool]$show) {
    $script:BAdv = $show
    foreach ($c in @($lblBUrlT, $txtBUrl, $lblBUrlH, $lblBLogT, $txtBLog)) { $c.Visible = $show }
    if ($show) { $dy = 0; $btnBAdv.Text = 'Avançado  ▴' } else { $dy = -68; $btnBAdv.Text = 'Avançado  ▾' }
    $lblBDirT.Top = 160 + $dy; $txtBDir.Top = 178 + $dy; $btnBBrowse.Top = 178 + $dy
    $lblBGameT.Top = 212 + $dy; $txtBGame.Top = 230 + $dy; $btnBBrowseG.Top = 230 + $dy
    $dy2 = $(if ($show) { 0 } else { -112 })
    $bInfo.Top = 318 + $dy2; $lblBMsg.Top = 426 + $dy2
    foreach ($c in @($btnBSave, $btnBTest, $btnBDel, $btnBUse, $btnBOpen)) { $c.Top = $(if ($c -eq $btnBUse) { 500 } elseif ($c -eq $btnBOpen) { 548 } else { 456 }) + $dy2 }
    $bForm.Invalidate($true)
}
$btnBAdv.Add_Click({ Set-BAdv (-not $script:BAdv) })
Set-BAdv $false
# -- sub-aba: fontes da análise --
$bPnlSrc = Mk-Panel $pnlBld 0 124 850 604 'tp'; $bPnlSrc.Visible = $false
$srcHead = Mk-Card $bPnlSrc 24 0 802 78
$lblSrcT = Mk-Label $srcHead '' 16 8 770 22 'acc' 10 $true
$lblSrcD = Mk-Label $srcHead '' 16 32 770 42 'muted' 8.5; $lblSrcD.AutoEllipsis = $false
$srcList = (Mk-Scroll $bPnlSrc 24 86 802 514).Inner
# ---- aba Otimizar ----
$pnlOpt = Mk-Panel $scrMain 210 64 850 730 'tp'
Mk-Label $pnlOpt 'Otimizar para a sua placa' 24 18 560 34 'head' 16 $true | Out-Null
$lblOptInfo = Mk-Label $cardPerfil '' 18 292 222 56 'muted' 8; $lblOptInfo.AutoEllipsis = $false
$script:OptCards = @{}
$PRESETS = [ordered]@{
    quality = @{ N = 'Qualidade'; D = 'Imagem mais nítida e detalhada.'; Gain = 'nitidez e detalhe'; Cost = 'fps'; Note = ''
        F10 = [ordered]@{ upscaler_mode = 'quality'; motion_blur = 'default'; texture_detail = 'default'; frame_generation = '2x' } }
    balanced = @{ N = 'Equilibrado'; D = 'Bom visual com fps estável (o recomendado).'; Gain = 'equilíbrio imagem/fps'; Cost = 'nenhum'; Note = ''
        F10 = [ordered]@{ upscaler_mode = 'balanced'; upscaler_sharpening = '0.3'; motion_blur = 'default'; texture_detail = 'default'; frame_generation = '2x' } }
    perf = @{ N = 'Desempenho'; D = 'Mais fps usando resolução interna e VRAM menores.'; Gain = 'fps, 1% low e VRAM'; Cost = 'nitidez e textura'; Note = ''
        F10 = [ordered]@{ upscaler_mode = 'performance'; upscaler_sharpening = '0.4'; motion_blur = 'off'; texture_detail = '1 level down'; frame_generation = '2x' } }
    max = @{ N = 'Máximo desempenho'; D = 'Para ficar abaixo de 40 fps: bem mais fps com imagem mais suave.'; Gain = 'fps (bem mais)'; Cost = 'nitidez, sombras e efeitos'; Note = 'As opções de sombras, reflexos, volumétricos e partículas são "não testadas" no jogo: o efeito delas não foi confirmado.'
        F10 = [ordered]@{ upscaler_mode = 'ultra performance'; upscaler_sharpening = '0.5'; motion_blur = 'off'; texture_detail = '2 levels down'; frame_generation = '2x'; resolution = '1664x936'; directional_shadow_quality = 'low'; volumetrics_quality = 'low'; reflection_quality = 'low'; particle_quality = 'low' } }
}
$script:Tip = New-Object Windows.Forms.ToolTip; $script:Tip.AutoPopDelay = 20000; $script:Tip.InitialDelay = 300
$ci = 0
foreach ($k in $PRESETS.Keys) {
    $bt = Mk-Btn $cardPerfil ($PRESETS[$k].N -replace 'Máximo desempenho', 'Máximo') 14 (54 + $ci * 58) 230 48 'seg' 9.5; $bt.LeftAlign = $true; $bt.AccessibleName = $k
    $bt.Add_Click({ param($s, $e) Apply-Preset $s.AccessibleName })
    $script:OptCards[$k] = @{ Btn = $bt }
    $ci++
}
$tipCard2 = Mk-Card $pnlOpt 24 474 802 100
$lblOptTips = Mk-Label $tipCard2 '' 16 10 770 82 'text' 8.5; $lblOptTips.AutoEllipsis = $false

# ---- aba Desempenho ----
$script:DynS = New-Object Collections.ArrayList
$pnlPerf = Mk-Panel $scrMain 210 64 850 730 'tp'
$pbCard = Mk-Card $pnlPerf 24 18 802 108 'card' $script:Reg 16
Mk-Label $pbCard 'Desempenho' 24 6 300 40 'head' 16 $true | Out-Null
$lblPerfInfo = Mk-Label $pbCard '' 24 46 600 20 'muted' 8.5
Mk-Label $pbCard 'Meta de média' 24 72 96 24 'muted' 8.5 $true | Out-Null
New-Seg $pbCard 'ptarget' @(@(30, '30', 40), @(40, '40', 40), @(60, '60', 40)) 122 70 28
Mk-Label $pbCard '1% mais lento' 272 72 96 24 'muted' 8.5 $true | Out-Null
New-Seg $pbCard 'plow' @(@(24, '24', 40), @(30, '30', 40), @(40, '40', 40)) 370 70 28
$btnPerfRe = Mk-Btn $pbCard 'Analisar de novo' 524 70 130 28 'btn' 8.5
$pbArt = New-Object LxBg; $pbArt.SetBounds(662, 10, 126, 88); $pbCard.Controls.Add($pbArt); Reg $pbArt 'bart' | Out-Null
$pbArt.Region = New-Object Drawing.Region([LxUtil]::Round((New-Object Drawing.Rectangle(0, 0, 126, 88)), 12))
function Mk-Tile($x, $cap) { $c = Mk-Card $pnlPerf $x 142 190 100; Mk-Label $c $cap 16 12 158 16 'muted' 8.5 | Out-Null; $c }
$tNota = Mk-Tile 24 'Nota (0 a 10)'
$lblScore = Mk-Label $tNota '--' 16 34 90 54 'text' 28 $true
$lblScoreTxt = Mk-Label $tNota '' 100 52 84 22 'muted' 9 $true; $lblScoreTxt.TextAlign = 'MiddleRight'
$tAvg = Mk-Tile 228 'Média de fps'; $tvAvg = Mk-Label $tAvg '--' 16 28 160 50 'text' 28 $true; $tmAvg = Mk-Label $tAvg '' 16 76 166 16 'muted' 8.5 $true
$tLow = Mk-Tile 432 '1% mais lento'; $tvLow = Mk-Label $tLow '--' 16 28 160 50 'text' 28 $true; $tmLow = Mk-Label $tLow '' 16 76 166 16 'muted' 8.5 $true
$tVram = Mk-Tile 636 'Memória de vídeo (pico)'; $tvVram = Mk-Label $tVram '--' 16 34 160 54 'text' 28 $true
$sgCard = Mk-Card $pnlPerf 24 258 500 456
Mk-Label $sgCard 'O que fazer agora' 16 12 300 22 'ok' 11 $true | Out-Null
Mk-Label $sgCard 'cada sugestão mostra o que melhora e o que custa' 16 34 360 16 'muted' 8.5 | Out-Null
$btnSgAll = Mk-Btn $sgCard 'Aplicar todas' 376 10 108 26 'btn' 8.5; $btnSgAll.Visible = $false
$script:SuggAll = @()
$btnSgAll.Add_Click({ if (@($script:SuggAll).Count -gt 0) { Apply-Sugg $script:SuggAll } })
$script:Tip0.SetToolTip($btnSgAll, 'Aplica as sugestões de fps e estabilidade. As de "mais qualidade" ficam de fora porque contradizem as outras.')
$mtCard = Mk-Card $pnlPerf 540 258 286 232
Mk-Label $mtCard 'Como a nota foi calculada' 16 12 250 22 'ok' 11 $true | Out-Null
$script:PerfBars = @()
$bn = 'Fluidez', 'Estabilidade', 'Memória de vídeo', 'Shaders', 'Sem falhas'
foreach ($i in 0..4) {
    $yy = 42 + $i * 26
    Mk-Label $mtCard $bn[$i] 16 $yy 118 20 'text' 8.5 | Out-Null
    $br = New-Object LxBar; $br.SetBounds(138, ($yy + 4), 84, 12); $mtCard.Controls.Add($br); Reg $br 'bar' | Out-Null
    $vl = Mk-Label $mtCard '' 224 $yy 52 20 'muted' 8; $vl.TextAlign = 'MiddleRight'
    $script:PerfBars += , @($br, $br, $vl)
}
$lblScoreSub = Mk-Label $mtCard '' 16 176 256 44 'muted' 8; $lblScoreSub.AutoEllipsis = $false
$lblMetrics = Mk-Label $pnlHid '' 0 0 10 10 'muted' 8
$btnPerfRe.Add_Click({ Update-PerfTab })
$hsCard = Mk-Card $pnlPerf 540 506 286 208
Mk-Label $hsCard 'Últimas sessões' 16 12 250 22 'ok' 11 $true | Out-Null
$spark = New-Object LxSpark; $spark.SetBounds(16, 38, 254, 44); $hsCard.Controls.Add($spark); Reg $spark 'spark' | Out-Null
$lblHist = New-Object LxLabel; $lblHist.SetBounds(16, 86, 262, 116); $lblHist.Font = New-Object Drawing.Font('Consolas', 9); $lblHist.AutoEllipsis = $false; $lblHist.BackColor = [Drawing.Color]::Transparent; $hsCard.Controls.Add($lblHist); Reg $lblHist 'text' | Out-Null

# ======================= Tema =======================
function Style-Btn($b) {
    $t = $script:TC
    switch ($b.Tag) {
        'btn' { $b.Fill = $t.ctl; $b.Hover = $t.hover; $b.Fore = $t.tx; $b.Border = $t.bd2 }
        'play' { $b.Fill = $t.acc; $b.Fill2 = (Col '#ff9f45'); $b.Hover = [LxUtil]::Blend($t.acc, [Drawing.Color]::White, 0.2); $b.Fore = (Col '#2a0418'); $b.Border = $t.acc }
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
function Style-Art($c) {
    $t = $script:TC
    $c.ColTop = $t.sky1; $c.ColBottom = $t.sky2; $c.BackColor = $t.sky1; $c.GroundCol = $t.ground; $c.PalmCol = $t.palm
    if ($c.Tag -eq 'hart') { $c.ColTop = $t.hero1; $c.ColBottom = $t.hero1; $c.BackColor = $t.hero1; $c.GroundCol = [LxUtil]::Blend($t.hero1, $t.side, 0.55) }
    if ($c.Tag -eq 'art') { $c.ColTop = $t.side; $c.ColBottom = $t.side; $c.BackColor = $t.side; $c.GroundCol = $t.side }
    $c.Vice = $true; $c.SunAlpha = 255; $c.Sun1 = $t.sun1; $c.Sun2 = $t.sun2; $c.Sun3 = $t.sun3; $c.GridCol = $t.grid; $c.BigPalms = $true
    switch ($c.Tag) { 'art' { $c.SunRad = 62; $c.HorizonOff = 56 } 'hart' { $c.SunRad = 104; $c.HorizonOff = 54 } 'fart' { $c.SunRad = 48; $c.HorizonOff = 34 } 'bart' { $c.SunRad = 26; $c.HorizonOff = 24 } }
    $c.Invalidate()
}
function Apply-Role($c) {
    $t = $script:TC
    switch ($c.Tag) {
        'bg' { $c.ColTop = $t.win; $c.ColBottom = $t.win2; $c.BackColor = $t.win; $c.Vice = ($script:isVice -and $scrFolder.Visible); $c.Vice = $false; $c.Print = $false; if ($t.ContainsKey('print1')) { $c.Print1 = $t.print1; $c.Print2 = $t.print2; $c.Print3 = $t.print3 }; $c.PrintAlpha = $(if ($scrFolder.Visible) { if ($script:Cfg.theme -eq 'dark') { 105 } else { 120 } } else { if ($script:Cfg.theme -eq 'dark') { 16 } else { 34 } }); $c.SunAlpha = $(if ($script:Cfg.theme -eq 'dark') { 130 } else { 150 }); $c.Invalidate() }
        'hdr' { $c.ColTop = $t.hdr1; $c.ColBottom = $t.hdr2; $c.BackColor = $t.hdr1; $c.Print = $true; $c.PrintScale = 0.42; $c.Print1 = $t.print1; $c.Print2 = $t.print2; $c.Print3 = $t.win; $c.PrintAlpha = $(if ($script:Cfg.theme -eq 'dark') { 55 } else { 170 }); $c.Invalidate() }
        { $_ -in 'art', 'hart', 'fart', 'bart' } { Style-Art $c }
        'hero' { $c.Fill = $t.hero1; $c.Fill2 = [Drawing.Color]::Empty; $c.Border = $t.bd2; $c.BackColor = $t.hero1; $c.Invalidate() }
        { $_ -in 'pillok', 'pillwarn', 'pillerr' } { $dc = switch ($c.Tag) { 'pillok' { $t.ok } 'pillwarn' { $t.warn } default { Col '#e5484d' } }; $c.Fill = [LxUtil]::Blend($t.hero1, $dc, 0.16); $c.Fore = $dc; $c.Dot = $dc; $c.Invalidate() }
        'pillchk' { $c.Fill = [LxUtil]::Blend($t.hero1, $t.tx, 0.10); $c.Fore = $t.tx; $c.Invalidate() }
        'strip' { $cols = @($t.s1, $t.s2, $t.s3, $t.s4) | Where-Object { $_ -is [Drawing.Color] }; $c.Colors = [Drawing.Color[]]$cols; $c.Invalidate() }
        'side' { $c.BackColor = $t.side }
        'win' { $c.BackColor = $t.win }
        'sep' { $c.BackColor = $t.bd }
        'accbar' { $c.BackColor = $t.acc }
        'spark' { $c.Ok = $t.ok; $c.Warn = $t.warn; $c.Line = $t.tx2; $c.Grid = $t.bd2; $c.Invalidate() }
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
            $c.Font = Get-Font $sz $true 'xb'
        }
        'chk' { $c.ForeColor = $t.tx; if ($c -is [LxCheck]) { $c.Fore = $t.tx; $c.Box = $t.ctl; $c.BoxBorder = $t.bd2; $c.Accent = $t.acc; $c.AccentFore = $t.accfg; $c.Invalidate() } }
        'combo' { $c.Fill = $t.ctl; $c.Fore = $t.tx; $c.Border = $t.bd2; $c.Hover = $t.hover; $c.Arrow = $t.ok; $r2 = $c.Renderer; $r2.Back = $t.side; $r2.Fore = $t.tx; $r2.Hot = $t.acc; $r2.HotFore = $t.accfg; $r2.Sel = $t.hover; $r2.Border = $t.bd2; $c.Invalidate() }
        'scroll' { $c.BackColor = $t.win; $c.Bar.Track = [Drawing.Color]::FromArgb(40, $t.bd2); $c.Bar.Thumb = $t.bd2; $c.Bar.ThumbHot = $t.acc; $c.Bar.Invalidate() }
        'ctl' { $c.BackColor = $t.ctl; $c.ForeColor = $t.tx }
        'link' { $c.LinkColor = $t.acc; $c.ActiveLinkColor = $t.acc; $c.ForeColor = $t.tx2 }
        { $_ -in 'btn', 'btnacc', 'play', 'seg', 'nav', 'swatch' } { Style-Btn $c }
    }
}
function Apply-Theme {
    $pal = $script:Cfg.pal; $th = $script:Cfg.theme
    $t = @{}
    foreach ($k in $script:PAL[$pal][$th].Keys) { $v = $script:PAL[$pal][$th][$k]; if ($v) { $t[$k] = Col $v } }
    $script:TC = $t; $script:isVice = ($pal -eq 'tommy')
    $form.SuspendLayout()
    $form.BackColor = $t.win
    foreach ($c in @($script:Reg) + @($script:Dyn) + @($script:DynF.img) + @($script:DynF.adv) + @($script:DynS) + @($script:DynB) + @($script:DynBS) + @($script:HeroPills)) { Apply-Role $c }
    $btnLight.Selected = ($th -eq 'light'); $btnDark.Selected = ($th -eq 'dark'); Style-Btn $btnLight; Style-Btn $btnDark
    Update-Badge
    Set-Status
    $form.ResumeLayout($true); $form.Invalidate($true)
}

# ======================= Logica =======================
# ---- tela de atualizacao (sobreposicao) ----
$pnlUpd = Mk-Panel $form 0 0 1060 858 'win'; $pnlUpd.Visible = $false
$uCard = Mk-Card $pnlUpd 250 130 560 520 'card' $script:Reg 12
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
$pnlLoad = Mk-Panel $form 0 0 1060 858 'win'; $pnlLoad.Visible = $false
$lCard = Mk-Card $pnlLoad 250 160 560 440 'card' $script:Reg 12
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
$script:Lists = @{ img = $pnlList; adv = (Mk-Scroll $pnlF10 0 82 802 528).Inner }
$script:Lists.adv.AutoScroll = $true; $script:Lists.adv.Visible = $false; $script:Lists.adv.Parent.Visible = $false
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
    $lblBadge.Text = switch ($v) { 'AMD' { 'AMD RADEON' } 'NVIDIA' { 'NVIDIA GEFORCE' } default { ("GPU $v").ToUpper() } }
    if ($script:TC) { $lblBadge.BackColor = $script:TC.acc; $lblBadge.ForeColor = $script:TC.accfg }
    else { $lblBadge.BackColor = [Drawing.ColorTranslator]::FromHtml('#19b8a6'); $lblBadge.ForeColor = [Drawing.ColorTranslator]::FromHtml('#04252b') }
}
function Update-Applied {
    if (-not $cfgCards) { return }
    $S = $script:S
    $up = [string]$S.f10['upscaler']; if (-not $up) { $up = 'fsr' }
    $upT = if ($up -in 'fsr', 'dlss') { $up.ToUpper() } else { Tr $up }
    $md = [string]$S.f10['upscaler_mode']
    $keys = 'Modo de console', 'Taxa de quadros', 'Limite de VRAM', 'Upscaler'
    $vals = (ModeName $S.mode), "$($S.fps) fps", $(if ($S.bdef) { 'padrão do Larp' } else { "$($S.budget) MB" }), ($upT + $(if ($md) { ' · ' + (Tr $md) } else { '' }))
    foreach ($i in 0..3) { $cfgCards[$i][1].Text = $keys[$i]; $cfgCards[$i][2].Text = $vals[$i] }
}
function Set-Status {
    $S = $script:S; $rec = $script:Rec
    $ok = ($S.mode -eq $rec.Mode -and $S.fps -eq $rec.Fps -and -not $S.bdef -and $S.budget -eq $rec.Budget)
    if ($script:HW.Vendor -eq 'NVIDIA') { $ok = $ok -and $S.nvmb -eq $rec.NvMb -and $S.prof -eq $rec.Prof } else { $ok = $ok -and $S.fg -eq 'default' }
    if ($script:Ini) { foreach ($k in $rec.F10.Keys) { if ($script:Ini.ByKey.ContainsKey($k) -and $S.f10[$k] -ne $rec.F10[$k]) { $ok = $false } } }
    if ($ok) { $lblRecState.Text = ([string][char]0x2714) + ' Recomendado aplicado'; $lblRecState.Tag = 'ok' } else { $lblRecState.Text = 'Você alterou valores manualmente'; $lblRecState.Tag = 'warn' }
    if ($script:TC) { Apply-Role $lblRecState }
    Update-Applied
}

# ---------- aba Recomendado ----------
function Update-LastSession {
    $h = @(); try { $h = @(Read-Hist | Where-Object { $_.Enough }) } catch {}
    if ($h.Count -eq 0) {
        $lblLsScore.Text = '--'; $lblLsOf.Left = $lblLsScore.Right + 6; $barLs.Ratio = 0; $barLs.Invalidate()
        $lsRows[0].Text = '--'; $lsRows[1].Text = '--'; $lsRows[0].Tag = 'text'; $lsRows[1].Tag = 'text'; if ($script:TC) { Apply-Role $lsRows[0]; Apply-Role $lsRows[1] }; $lblLsWhen.Text = 'Jogue uma sessão para o launcher dar a nota.'; return
    }
    $e = $h[-1]; $sc = [double]$e.Score
    $lblLsScore.Text = ('{0:N1}' -f $sc); $lblLsOf.Left = $lblLsScore.Right + 6
    $barLs.Ratio = [math]::Max(0.03, [math]::Min(1.0, $sc / 10.0)); $barLs.AccessibleName = $(if ($sc -ge 7.5) { 'okfill' } elseif ($sc -ge 4.5) { 'warnfill' } else { 'errfill' })
    if ($script:TC) { Apply-Role $barLs }
    $low = $null; $pth = Join-Path $script:sessDir $e.File
    if ($script:LsCache -and $script:LsCache.F -eq $pth) { $low = $script:LsCache.L }
    elseif (Test-Path $pth) { try { $pp = Get-Perf (Read-LogFull $pth); if ($pp.Enough) { $low = $pp.Low1 } } catch {}; $script:LsCache = @{ F = $pth; L = $low } }
    $okA = ([double]$e.AvgFps -ge [double]$script:S.ptarget)
    $lsRows[0].Text = ($(if ($okA) { [string][char]0x2713 } else { [string][char]0x25BC }) + ' {0:N0} fps · meta {1}' -f [double]$e.AvgFps, $script:S.ptarget); $lsRows[0].Tag = $(if ($okA) { 'ok' } else { 'warn' })
    if ($null -ne $low) { $okL = ([double]$low -ge [double]$script:S.plow); $lsRows[1].Text = ($(if ($okL) { [string][char]0x2713 } else { [string][char]0x25BC }) + ' {0:N0} fps · meta {1}' -f [double]$low, $script:S.plow); $lsRows[1].Tag = $(if ($okL) { 'ok' } else { 'warn' }) }
    else { $lsRows[1].Text = '--'; $lsRows[1].Tag = 'text' }
    if ($script:TC) { Apply-Role $lsRows[0]; Apply-Role $lsRows[1] }
    $lblLsWhen.Text = 'Sessão de ' + ([datetime]$e.When).ToString('dd/MM') + ' às ' + ([datetime]$e.When).ToString('HH:mm') + '.'
}
function Update-Hero {
    $chk = @(); try { $chk = @(Get-Checks) } catch {}
    $nW = @($chk | Where-Object { $_.L -eq 'warn' }).Count; $nE = @($chk | Where-Object { $_.L -eq 'err' }).Count
    if ($nE -gt 0) { $st = 'err'; $pillStatus.Text = 'Precisa de atenção'; $lblHeroTitle.Text = 'Falta resolver algo antes de jogar' }
    elseif ($nW -gt 0) { $st = 'warn'; $pillStatus.Text = 'Pronto, com avisos'; $lblHeroTitle.Text = 'Quase tudo certo com o seu PC' }
    else { $st = 'ok'; $pillStatus.Text = 'Pronto para jogar'; $lblHeroTitle.Text = 'Tudo certo com o seu PC' }
    $pillStatus.Tag = 'pill' + $st; $pillStatus.Dot = [Drawing.Color]::White; $pillStatus.AutoWidth()
    if ($script:TC) { Apply-Role $pillStatus }
    $btnHeroGo.Text = $(if ($nE -gt 0) { 'Resolver problemas' } elseif ($nW -gt 0) { 'Resolver avisos' } else { 'Ver diagnóstico' })
    $act = $null; foreach ($k in $script:PRESETS.Keys) { if (Test-PresetActive $k) { $act = $script:PRESETS[$k].N; break } }
    $up = if ($script:HW.Vendor -eq 'NVIDIA') { 'DLSS' } else { 'FSR' }
    $lblHeroSub.Text = ("Perfil {0}, {1} fps, {2} com geração de quadros." -f $(if ($act) { $act } else { 'personalizado' }), $script:S.fps, $up) + $(if ($nE -gt 0) { ' Veja os problemas em Diagnóstico.' } elseif ($nW -gt 0) { ' Veja os avisos em Diagnóstico.' } else { ' Nada precisa de ajuste.' })
    foreach ($p in @($script:HeroPills)) { $heroCard.Controls.Remove($p); $p.Dispose() }
    $script:HeroPills.Clear()
    $groups = @(@('Arquivos do jogo', 'game_scarlett|\.rpf|Pacote Larp'), @($up, 'FSR|DLSS|Streamline'), @('Controle', 'ontrole'), @('Espaço em disco', 'Espaço livre'))
    $x = 32; $y = 222
    foreach ($gp in $groups) {
        $m = @($chk | Where-Object { $_.T -match $gp[1] -and $_.L -in 'ok', 'warn', 'err' })
        if ($m.Count -eq 0) { continue }
        $lv = if (@($m | Where-Object { $_.L -eq 'err' }).Count) { 'err' } elseif (@($m | Where-Object { $_.L -eq 'warn' }).Count) { 'warn' } else { 'ok' }
        $txt = $gp[0]; if ($txt -eq 'Controle') { $txt = $(if ($lv -eq 'ok') { 'Controle conectado' } else { 'Controle sem XInput' }) }
        $pl = New-Object LxPill; $pl.Text = $txt; $pl.Font = Get-Font 8.5 $true; $pl.Height = 28; $pl.Tag = 'pill' + $lv; $pl.Dot = [Drawing.Color]::White
        $heroCard.Controls.Add($pl); $pl.AutoWidth()
        if ($x + $pl.Width -gt 460) { $x = 32; $y += 36 }
        $pl.Location = New-Object Drawing.Point($x, $y); $x += $pl.Width + 8
        $pl.Cursor = [Windows.Forms.Cursors]::Hand; $pl.Add_Click({ Show-Tab 'check' }); $script:Tip0.SetToolTip($pl, (@($m | ForEach-Object { $_.T }) -join "`r`n"))
        [void]$script:HeroPills.Add($pl); if ($script:TC) { Apply-Role $pl }
    }
    Update-LastSession
}
function Update-RecTab {
    $hw = $script:HW; $rec = $script:Rec
    Update-Badge
    $lblTier.Text = $rec.Tier; $lblGpu.Text = $hw.Gpu
    $k = 'Placa de vídeo', 'Processador', 'Memória', 'Controle', 'Driver da placa'
    $gs = ($hw.Gpu -replace '^(AMD Radeon|NVIDIA GeForce|AMD|NVIDIA)\s+', '')
    $cs2 = (($hw.Cpu -replace '\(R\)|\(TM\)|\bAMD\b|\bIntel\b|\d+-Core Processor|\bProcessor\b|\bCPU\b.*$', '') -replace '\s+', ' ').Trim()
    $pad = $null; try { $pad = Get-PadInfo } catch {}
    $pt = if ($pad -and $pad.Slots.Count -gt 0) { 'XInput conectado' } elseif ($pad -and $pad.Names.Count -gt 0) { 'sem XInput' } else { 'nenhum' }
    $v = "$gs · $($hw.VramGB) GB", $cs2, "$($hw.RamGB) GB", $pt, $(if ($hw.Driver) { [string]$hw.Driver } else { $hw.Vendor })
    foreach ($i in 0..4) { $hwKeys[$i].Text = $k[$i]; $hwVals[$i].Text = $v[$i] }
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
        @('Limite de VRAM', "$($rec.Budget) MB", 'limite de VRAM para texturas e geometria'),
        @('Upscaler', "$up · $(Tr $rec.UpM)", $(if ($isNv) { 'geração de quadros 2x com Reflex' } else { 'geração de quadros 2x' }))
    )
    if ($cfgCards) { foreach ($i in 0..3) { $cfgCards[$i][1].Text = $cc[$i][0]; $cfgCards[$i][2].Text = $cc[$i][1]; $cfgCards[$i][3].Text = $cc[$i][2] } }
    $lblTip.Text = "Menu F10 do jogo: upscaler $up em modo $($rec.Up) (evite ""nativo"") e geração de quadros 2x. Esses valores já ficam preenchidos na aba ""Ajustes manuais""."
    $lblNotes.Text = ($rec.Notes -join "`r`n")
    $lblPath.Text = Get-GameDir; $lblBldVal.Text = Get-GameDir
    Set-Status
    Update-Hero
}

# ---------- aba Gráficos: Básico ----------
function Get-PadText {
    if (-not $script:PadTxt) {
        $r = @{ T = 'nenhum detectado'; R = 'text' }
        try {
            $pd = Get-PadInfo
            if ($pd.Slots.Count -gt 0) { $r = @{ T = 'XInput conectado'; R = 'ok' } }
            elseif ($pd.Names.Count -gt 0) { $r = @{ T = $(if (Test-Path (Join-Path $here 'bin\SDL3.dll')) { 'fora do XInput (SDL3 instalado)' } else { 'fora do XInput (falta SDL3)' }); R = 'warn' } }
        } catch {}
        $script:PadTxt = $r
    }
    $script:PadTxt
}
function Update-BasicState {
    $hw = $script:HW; $S = $script:S; $isNv = ($hw.Vendor -eq 'NVIDIA')
    $gs = ($hw.Gpu -replace '^(AMD Radeon|NVIDIA GeForce|AMD|NVIDIA)\s+', '')
    $rows = @(@('Placa de vídeo', "$gs · $($hw.VramGB) GB", 'text'), @('Driver', $(if ($hw.Driver) { [string]$hw.Driver } else { 'não identificado' }), 'text'))
    if ($isNv) {
        $okN = (Test-Path (Join-Path $here 'bin\dlss')) -and (Test-Path (Join-Path $here 'bin\streamline'))
        $rows += , @('DLSS / Streamline', $(if ($okN) { 'presentes no pacote' } else { 'faltando no pacote' }), $(if ($okN) { 'ok' } else { 'err' }))
    } else {
        $okF = Test-Path (Join-Path $here 'bin\fsr\amd_fidelityfx_upscaler_dx12.dll')
        $rows += , @('FSR (upscaler)', $(if ($okF) { 'presente (bin\fsr)' } else { 'ausente: use o pacote FULL' }), $(if ($okF) { 'ok' } else { 'err' }))
        $rows += , @('Frame generation', ('FSR · versão ' + $S.fg), 'text')
        $pt = Get-PadText; $rows += , @('Controle', $pt.T, $pt.R)
    }
    $top = 440 - 14 - $rows.Count * 24 - 26
    $stCap.Top = $top
    foreach ($i in 0..4) {
        if ($i -lt $rows.Count) {
            $stKeys[$i].Visible = $true; $stVals[$i].Visible = $true
            $stKeys[$i].Text = $rows[$i][0]; $stVals[$i].Text = $rows[$i][1]; $stVals[$i].Tag = $rows[$i][2]
            $stKeys[$i].Top = $top + 26 + $i * 24; $stVals[$i].Top = $top + 26 + $i * 24
            if ($script:TC) { Apply-Role $stVals[$i] }
        } else { $stKeys[$i].Visible = $false; $stVals[$i].Visible = $false }
    }
    $dflt = { param($k) $v = [string]$S.f10[$k]; if (-not $v -or $v -eq 'default') { 'padrão do jogo' } else { Tr $v } }
    $cap = 'Resolução', 'Upscaler', 'Taxa de quadros', 'Geração de quadros', 'Stream budget'
    $up = (& $dflt 'upscaler'); $um = (& $dflt 'upscaler_mode')
    $val = (& $dflt 'resolution'), $(if ($um -eq 'padrão do jogo') { $up } else { "$up · $um" }), "$($S.fps) fps", (& $dflt 'frame_generation'), $(if ($S.bdef) { 'padrão do jogo' } else { "$($S.budget) MB" })
    foreach ($i in 0..4) { $sumKeys[$i].Text = $cap[$i]; $sumVals[$i].Text = $val[$i] }
}
function Sync-Basic {
    $S = $script:S; $rec = $script:Rec
    foreach ($c in $script:Reg) {
        if ($c.Tag -eq 'seg' -and $c.AccessibleName -match '^(mode|fps|fg|nvmb|prof|ptarget|plow|prompts)\|(.+)$') {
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
    Update-BasicState
}
function Set-SegValue($group, $value) {
    if ($group -in 'fps', 'nvmb', 'prof', 'ptarget', 'plow') { $script:S[$group] = [int]$value } else { $script:S[$group] = [string]$value }
    if ($group -in 'ptarget', 'plow') { $script:Cfg.perfTarget = $script:S.ptarget; $script:Cfg.perfLow = $script:S.plow; if (-not $script:shot) { Write-Cfg }; Sync-Basic; Update-PerfTab; return }
    Sync-All
}
function Sync-All { Sync-Basic; Sync-F10Values; Set-Status }

# ---------- aba Gráficos: F10 ----------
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
    if ($row.Card) { $row.Card.Mark = [bool]$differs; if ($script:TC) { $row.Card.MarkColor = $script:TC.acc }; $row.Card.Invalidate() }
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
        $card = Mk-Card $list 0 0 384 74 'card' $dl 8
        Mk-Label $card $d.Label 12 6 224 18 'text' 9 $true $dl | Out-Null
        $ds = Mk-Label $card $d.Desc 12 26 222 28 'muted' 7.5 $false $dl; $ds.AutoEllipsis = $false; $script:Tip0.SetToolTip($ds, [string]$d.Desc)
        $lvl = Get-F10Impact $d.Key
        if ($lvl -gt 0) { $il3 = Mk-Label $card ('Impacto: ' + @('', 'baixo', 'médio', 'alto')[$lvl]) 12 56 100 14 @('', 'ok', 'warn', 'err')[$lvl] 7.5 $true $dl; $il3.AutoEllipsis = $false; $script:Tip0.SetToolTip($il3, 'Estimativa do launcher de quanto esta opção pesa no fps (não é medida).') }
        $cb = Mk-Combo $card 240 8 134 $dl; $cb.Name = "$which|$($d.Key)"
        $lk = Mk-Link $card 110 54 266 18 $dl
        $vals = @($d.Values)
        if ($d.Locked) { $cb.Enabled = $false }
        $disp = @($vals | ForEach-Object { Tr $_ })
        if ($disp.Count -gt 0) { $cb.Items.AddRange([object[]]$disp) }
        $cb.Add_SelectedIndexChanged({ param($s, $e)
                if ($script:inSync -or $null -eq $s.SelectedItem) { return }
                $p = $s.Name.Split('|', 2); $script:S.f10[$p[1]] = TrBack ([string]$s.SelectedItem)
                Update-RowRec $p[0] $p[1]; Set-Status })
        $script:F10Rows[$which][$d.Key] = @{ Combo = $cb; Link = $lk; Locked = $d.Locked; Card = $card }
        [void]$items.Add(@{ T = 'row'; Ctl = $card; Group = $d.Group; Text = ("$($d.Key) $($d.Label) $($d.Desc)").ToLower() })
    }
    $script:F10Items[$which] = $items
    $list.ResumeLayout($true)
    foreach ($c in $dl) { Apply-Role $c }
    Sync-F10Values
    Layout-F10 $which
}
function Set-F10Chip($name) {
    $script:F10Chip = $name
    foreach ($k in $chipBtns.Keys) { $chipBtns[$k].Selected = ($k -eq $name); Style-Btn $chipBtns[$k] }
}
function Restore-F10All {
    $w = $script:S.sub; if ($w -notin 'img', 'adv' -or -not $script:F10Rows[$w]) { return }
    $n = 0
    foreach ($k in @($script:F10Rows[$w].Keys)) {
        if ($script:F10Rows[$w][$k].Locked) { continue }
        $rc = Get-RecF10 $k
        if ([string]$script:S.f10[$k] -ne $rc) { $script:S.f10[$k] = $rc; $n++ }
    }
    Sync-F10Values; Set-Status; Layout-F10 $w
    Show-Msg ($(if ($n -eq 0) { 'Tudo já estava no recomendado' } else { "$n opç" + $(if ($n -eq 1) { 'ão restaurada' } else { 'ões restauradas' }) + ': clique em Salvar ou JOGAR' }))
}
function Get-F10Impact($key) {
    # estimativa do launcher pelo nome da opcao (0 = sem destaque, 1 baixo, 2 medio, 3 alto); nao e medida
    $rules = @(
        @(0, '^(language|frame_rate|desired_fps|graphics_quality_preset|pipeline_cache_dir|keep_graphics_pipelines|damage_models_enabled|first_person|hud_)'),
        @(3, '^(resolution|upscaler_mode|scaling_mode|global_illumination|volumetrics_(quality|lighting|raymarch)|rt_|bvh_|reflection_quality|directional_shadow_quality|ssro_|frame_generation|frame_generator)'),
        @(1, '^(motion_blur|texture_|upscaler_sharpening|sharpen|exposure|gamma|sync_interval|map_msaa|vrs_|timecycle|small_cull|object_detail|grass_lod|people_|weapon_|imposter|decoration_|lens_flares|async_|transfer_|nvapi|reflex|antilag)'),
        @(2, '(shadow|lighting|water_|tessellation|tree_|mirror|particle|subsurface|taa|vehicle|hair|fur_|decal|pom_|alpha_transmission|deepsurface|world_height)')
    )
    foreach ($r in $rules) { if ($key -match $r[1]) { return [int]$r[0] } }
    0
}
function Layout-F10($which) {
    $list = $script:Lists[$which]; $items = $script:F10Items[$which]
    $f = $txtFilter.Text.Trim().ToLower()
    $pass = { param($it) ((-not $f) -or $it.Text.Contains($f)) -and ($script:F10Chip -eq 'all' -or ($script:F10Chip -eq 'changed' -and $it.Ctl.Mark) -or ($script:F10Chip -eq 'untested' -and [string]$it.Group -like 'NÃO TESTADAS*')) }
    $list.SuspendLayout()
    $y = 0; $col = 0; $nVis = 0; $nTot = 0
    foreach ($it in $items) {
        if ($it.T -eq 'head') {
            $any = @($items | Where-Object { $_.T -eq 'row' -and $_.Group -eq $it.Group -and (& $pass $_) }).Count -gt 0
            if ($col -eq 1) { $col = 0; $y += 82 }
            $it.Ctl.Visible = $any
            if ($any) { $it.Ctl.Location = New-Object Drawing.Point(0, ($y + 4)); $y += 28 }
        } else {
            $show = [bool](& $pass $it); $nTot++; if ($show) { $nVis++ }
            $it.Ctl.Visible = $show
            if ($show) { $it.Ctl.Location = New-Object Drawing.Point(($col * 394), $y); $col++; if ($col -eq 2) { $col = 0; $y += 82 } }
        }
    }
    if ($col -eq 1) { $y += 82 }
    $lblFCount.Text = "$nVis de $nTot"
    $list.AutoScrollMinSize = New-Object Drawing.Size(0, ($y + 8))
    $list.ResumeLayout($true)
}
function Show-Sub($sub) {
    $script:S.sub = $sub
    foreach ($k in $subBtns.Keys) { $subBtns[$k].Selected = ($k -eq $sub); Style-Btn $subBtns[$k] }
    $pnlBasic.Visible = ($sub -eq 'basic'); $pnlF10.Visible = ($sub -ne 'basic')
    $chipBtns['untested'].Visible = ($sub -eq 'adv'); if ($sub -ne 'adv' -and $script:F10Chip -eq 'untested') { Set-F10Chip 'all' }
    if ($sub -ne 'basic') {
        if (-not $script:Ini) {
            $lblF10Note.Text = 'O settings.ini do jogo ainda não existe. Abra o jogo uma vez para ele ser criado e depois volte aqui.'
            foreach ($w in 'img', 'adv') { $script:Lists[$w].Visible = $false; $script:Lists[$w].Parent.Visible = $false }
            return
        }
        $lblF10Note.Text = $(if ($sub -eq 'adv') { 'Todas as outras opções do settings.ini (nomes originais do jogo). As marcadas como "não testadas" podem não ter efeito: use por sua conta.' } else { 'Gravadas em data\<jogo>\settings.ini, as mesmas opções do menu F10. "padrão do jogo" deixa o valor original. Valem ao abrir o jogo e também dentro dele.' })
        if (-not $script:F10Items[$sub] -or $script:F10Items[$sub].Count -eq 0) { Build-F10 $sub } else { Layout-F10 $sub }
        $script:Lists.img.Parent.Visible = ($sub -eq 'img'); $script:Lists.adv.Parent.Visible = ($sub -eq 'adv'); $script:Lists.img.Visible = ($sub -eq 'img'); $script:Lists.adv.Visible = ($sub -eq 'adv')
    }
}
function Show-Tab($tab) {
    $script:S.tab = $tab
    $form.SuspendLayout()
    foreach ($k in $navTabs.Keys) { $navTabs[$k].Selected = ($k -eq $tab); Style-Btn $navTabs[$k] }
    $pnlRec.Visible = ($tab -eq 'rec'); $pnlMan.Visible = ($tab -eq 'manual'); $pnlOpt.Visible = ($tab -eq 'opt'); $pnlPerf.Visible = ($tab -eq 'perf'); $pnlChk.Visible = ($tab -eq 'check'); $pnlBld.Visible = ($tab -eq 'builds')
    if ($tab -eq 'manual') { Show-Sub $script:S.sub }
    if ($tab -eq 'check') { Update-Checks }
    if ($tab -eq 'builds') { Update-BuildsTab }
    if ($tab -eq 'rec') { Update-OptTab; Update-Hero }
    if ($tab -eq 'perf') { Update-PerfTab }
    $form.ResumeLayout($true); $scrMain.Invalidate($true)
}
function Click-Ctl($c) { [void]$c.GetType().GetMethod('OnClick', [Reflection.BindingFlags]'NonPublic,Instance').Invoke($c, @([EventArgs]::Empty)) }
function Get-CheckAction($c) {
    if ($c.L -notin 'warn', 'err') { return $null }
    $t = [string]$c.T
    if ($t -match 'Pasta não encontrada|game_scarlett_master\.exe não está') { return @{ N = 'Trocar pasta'; A = { Show-Screen 'folder' } } }
    if ($t -match 'ontrole.*(XInput|SDL3)|SDL3') {
        if (Test-NeedSdl) { return @{ N = 'Instalar SDL3'; A = { Click-Ctl $btnSdl } } }
        return @{ N = 'Ver opções'; A = { Set-F10Chip 'all'; $script:S.sub = 'basic'; Show-Tab 'manual' } }
    }
    if ($t -match 'disponível') { return @{ N = 'Atualizar'; A = { Do-Update } } }
    if ($t -match 'SHA-256|larp\.exe não encontrado') { return @{ N = 'Ver port'; A = { Show-Tab 'builds' } } }
    if ($t -match 'streamline') { return @{ N = 'Abrir pasta'; A = { $d = Join-Path (Split-Path -Parent $lxDir) 'CONFIGURAÇÃO'; if (Test-Path $d) { Start-Process explorer.exe -ArgumentList ('"' + $d + '"') } } } }
    if ($t -match 'stream_budget|bin\\(fsr|dlss)|Perfil') { return @{ N = 'Ajustar'; A = { $script:S.sub = 'basic'; Show-Tab 'manual' } } }
    $null
}
function Get-CheckGroup($c) {
    $t = [string]$c.T
    if ($t -match '^Dica') { 'Dicas' }
    elseif ($t -match 'ontrole|SDL3|XInput') { 'Controle' }
    elseif ($t -match 'GPU|RAM|Espaço|Pouco espaco|stream_budget|Perfil para|VRAM') { 'Hardware' }
    elseif ($t -match 'sessão|Última|Último|play\.log|crash') { 'Sessão' }
    else { 'Jogo' }
}
function Update-Checks {
    try { $btnSdl.Visible = [bool](Test-NeedSdl) } catch {}
    $chkList.Controls.Clear(); $script:Dyn.Clear()
    $items = @(Get-Checks); $warn = 0; $err = 0
    foreach ($c in $items) { if ($c.L -eq 'warn') { $warn++ } elseif ($c.L -eq 'err') { $err++ } }
    # agrupa por categoria; grupos com erro/aviso primeiro; dentro do grupo, erros e avisos antes; dicas por ultimo
    $rank = @{ err = 0; warn = 1; ok = 2; info = 3 }; $order = @('Jogo', 'Hardware', 'Controle', 'Sessão'); $idx = 0
    $rows = @($items | ForEach-Object { [pscustomobject]@{ I = $idx++; G = (Get-CheckGroup $_); R = $rank[[string]$_.L]; C = $_ } })
    $only = [bool]$chkOnly.Checked
    if ($only) { $rows = @($rows | Where-Object { $_.C.L -in 'warn', 'err' }) }
    $groups = @(foreach ($g in $order) {
        $m = @($rows | Where-Object { $_.G -eq $g } | Sort-Object R, I)
        if ($m.Count) { [pscustomobject]@{ Name = $g; Worst = [math]::Min(2, ($m | Measure-Object R -Minimum).Minimum); Ord = [array]::IndexOf($order, $g); Rows = $m } }
    })
    $groups = @($groups | Sort-Object Worst, Ord)
    $dicas = @($rows | Where-Object { $_.G -eq 'Dicas' } | Sort-Object I)
    $nRows = [math]::Max(1, $rows.Count - $dicas.Count)
    $avail = 626 - 8 - $groups.Count * 34 - $(if ($dicas.Count) { 28 + $dicas.Count * 20 } else { 0 })
    $rh = [int][math]::Max(18, [math]::Min(24, [math]::Floor($avail / $nRows)))
    $script:ChkY = 8; $view = New-Object Collections.ArrayList
    $symFont = New-Object Drawing.Font('Segoe UI Symbol', 10, [Drawing.FontStyle]::Bold)
    $mkHead = {
        param($title, $role)
        $h = Mk-Label $chkList $title 16 $script:ChkY 700 18 $role 8.5 $true $script:Dyn; $h.AutoEllipsis = $false
        Mk-Panel $chkList 16 ($script:ChkY + 20) 770 1 'sep' $script:Dyn | Out-Null
    }
    foreach ($g in $groups) {
        $cnt = @{ ok = 0; warn = 0; err = 0; info = 0 }; foreach ($r in $g.Rows) { $cnt[[string]$r.C.L]++ }
        $parts = @(); if ($cnt.err) { $parts += "$($cnt.err) " + $(if ($cnt.err -eq 1) { 'erro' } else { 'erros' }) }; if ($cnt.warn) { $parts += "$($cnt.warn) " + $(if ($cnt.warn -eq 1) { 'aviso' } else { 'avisos' }) }; if ($cnt.ok) { $parts += "$($cnt.ok) ok" }
        $role = $(if ($cnt.err) { 'err' } elseif ($cnt.warn) { 'warn' } else { 'muted' })
        & $mkHead ($g.Name.ToUpper() + '   ·   ' + ($parts -join '  ·  ')) $role
        $script:ChkY += 28
        foreach ($r in $g.Rows) {
            $c = $r.C; [void]$view.Add($c); $y = $script:ChkY
            $role = switch ($c.L) { 'ok' { 'ok' } 'warn' { 'warn' } 'err' { 'err' } default { 'muted' } }
            $sym = switch ($c.L) { 'ok' { [string][char]0x2714 } 'warn' { [string][char]0x26A0 } 'err' { [string][char]0x2716 } default { [string][char]0x2139 } }
            $a = Mk-Label $chkList $sym 16 $y 22 20 $role 10 $true $script:Dyn
            $b = Mk-Label $chkList $c.T 44 $y 740 20 'text' 9 $false $script:Dyn
            $a.Font = $symFont; $a.AutoEllipsis = $false
            $a.TextAlign = 'MiddleCenter'; $b.TextAlign = 'MiddleLeft'; $b.AutoEllipsis = $true
            $script:Tip0.SetToolTip($b, [string]$c.T)
            $act = Get-CheckAction $c
            if ($act) { $b.Width = 636; $ab = Mk-Btn $chkList $act.N 690 ($y - 1) 94 22 'btn' 8 $true $script:Dyn; $ab.Add_Click($act.A) }
            $script:ChkY += $rh
        }
        $script:ChkY += 6
    }
    if ($only -and $rows.Count -eq 0) { $ne = Mk-Label $chkList 'Nenhum problema encontrado.' 16 12 500 20 'ok' 10 $true $script:Dyn }
    if ($dicas.Count) {
        & $mkHead 'DICAS' 'muted'; $script:ChkY += 28
        foreach ($r in $dicas) {
            $c = $r.C; [void]$view.Add($c)
            $t = [string]$c.T -replace '^Dica:\s*', ''; $t = $t.Substring(0, 1).ToUpper() + $t.Substring(1)
            $b = Mk-Label $chkList ([string][char]0x2022 + '  ' + $t) 20 $script:ChkY 764 18 'muted' 8.5 $false $script:Dyn; $b.AutoEllipsis = $true
            $script:Tip0.SetToolTip($b, $t)
            $script:ChkY += 20
        }
    }
    $script:ChkView = @($view)
    foreach ($c in $script:Dyn) { Apply-Role $c }
    $ok = $items.Count - $warn - $err
    $lblChkSum.Text = "$ok ok  ·  $warn " + $(if ($warn -eq 1) { 'aviso' } else { 'avisos' }) + "  ·  $err " + $(if ($err -eq 1) { 'erro' } else { 'erros' })
    $lblChkSum.Font = Get-Font 10 $true
    $lblChkSum.Tag = $(if ($err -gt 0) { 'err' } elseif ($warn -gt 0) { 'warn' } else { 'ok' }); if ($script:TC) { Apply-Role $lblChkSum }
    $items
}

# ---------- aba Otimizar ----------
function Get-LastFps {
    $log = Get-PlayLog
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
    $fps = $null; try { $hh = @(Read-Hist | Where-Object { $_.Enough }); if ($hh.Count -gt 0) { $fps = [double]$hh[-1].AvgFps } } catch {}
    if ($null -eq $fps) { $fps = Get-LastFps }
    $hw = $script:HW
    $sug = $null
    if ($null -ne $fps) {
        $tg = [double]$script:S.ptarget; $sug = if ($fps -lt $tg * 0.8) { 'max' } elseif ($fps -lt $tg * 1.05) { 'perf' } elseif ($fps -lt $tg * 1.5) { 'balanced' } else { 'quality' }
        $lblOptInfo.Text = ("Média da última sessão: {0:N0} fps. Sugestão: {1}. Clique em um perfil e depois em Salvar." -f $fps, $script:PRESETS[$sug].N)
    } else {
        $lblOptInfo.Text = "Ainda não há medição de fps. Para a $($hw.Gpu), o perfil Equilibrado é o ponto de partida."
    }
    foreach ($k in $script:PRESETS.Keys) {
        $pr = $script:PRESETS[$k]; $card = $script:OptCards[$k]
        $lines = @(); foreach ($f in $pr.F10.Keys) { $lines += ("{0} = {1}" -f $f, (Tr ([string]$pr.F10[$f]))) }
        $script:Tip.SetToolTip($card.Btn, ("Melhora: $($pr.Gain)`r`nCusto: $($pr.Cost)`r`n`r`nO que muda ao aplicar:`r`n" + ($lines -join "`r`n")))
        $active = Test-PresetActive $k
        $subs = @{ quality = 'mais nítido'; balanced = 'recomendado'; perf = 'mais fps'; max = 'bem mais fps' }
        $card.Btn.Text = ($pr.N -replace 'Máximo desempenho', 'Máximo'); $card.Btn.Sub = $(if ($active) { [string][char]0x2714 + ' ativo' } elseif ($k -eq $sug) { 'sugerido' } else { $subs[$k] })
        $card.Btn.Selected = $active; if ($script:TC) { Style-Btn $card.Btn }
        $card.Btn.Enabled = [bool]$script:Ini
    }
    if (-not (@($script:PRESETS.Keys | Where-Object { Test-PresetActive $_ }).Count) -and $script:Ini) { $lblOptInfo.Text += ' Perfil atual: personalizado (nenhum dos quatro).' }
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
    if ($pr.Note) { [void][Windows.Forms.MessageBox]::Show($pr.Note + "`r`n`r`nClique em Salvar ou JOGAR para gravar. Para desfazer, use ""Aplicar recomendado"" ou o preset Equilibrado.", 'Tommy Laucher', 'OK', 'Information') }
}
# ---------- Desempenho: analise do log (regras fixas, sem IA) ----------
$script:sessDir = $(if ($script:Builds.Active -eq 'principal') { Join-Path $lxDir 'sessions' } else { Join-Path $lxDir ('sessions\' + $script:Builds.Active) })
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
    function sug($t, $acts, $kind = 'perf', $gain = '', $cost = '') { [void]$L.Add(@{ Text = $t; Actions = @($acts); Kind = $kind; Gain = $gain; Cost = $cost }) }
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
        if ($p.DropFrac -gt 0.02) { sug 'Houve quadros sem pipeline (shaders ainda sendo compilados). Deixe o jogo aberto até a barra de pipelines terminar; as próximas sessões ficam mais lisas.' @() 'perf' 'estabilidade nas próximas sessões' 'nenhum' }
        else { sug ("Os picos de tempo de quadro são grandes (p99 = {0}x a mediana). Ligue o Modo de Jogo do Windows, feche apps em segundo plano e reinicie o jogo a cada ~1 hora." -f $p.P99Ratio) @() 'perf' 'estabilidade (menos picos)' 'nenhum' }
    }
    if ($p.Trend -lt 0.85) { sug ("O fps caiu {0:P0} ao longo da sessão (problema conhecido da versão de teste). Reinicie o jogo a cada 60 minutos." -f (1 - $p.Trend)) @() 'perf' 'fps ao longo da sessão' 'precisa reabrir o jogo' }
    if ($p.LowTarget -le 30 -and $p.AvgFps -ge 33 -and $p.Low1 -lt $p.LowTarget -and [int]$S.fps -gt 30) { sug ("O jogo roda a {0} fps em média, mas o 1% low é {1}. Limitar o jogo a 30 fps deixa o ritmo dos quadros constante e sobra folga na GPU." -f $p.AvgFps, $p.Low1) @(@{ Type = 'fps'; Value = 30 }) }
    if ($L.Count -eq 0) { sug 'Nenhuma melhoria de desempenho óbvia nesta sessão.' @() 'perf' 'nada a corrigir' 'nenhum' }
    # ---- sugestoes de MAIS QUALIDADE (aceitando perder fps) ----
    $scale = @{ 'native' = 1.0; 'ultra quality' = 0.77; 'quality' = 0.667; 'balanced' = 0.58; 'performance' = 0.5; 'ultra performance' = 0.333 }
    $mcur = if ($mode -in $script:ModeOrder) { $mode } else { 'balanced' }
    $up = Get-ModeStep $mcur -1
    if ($up -and (& $has 'upscaler_mode')) {
        $ratio = [math]::Pow($scale[$up] / $scale[$mcur], 2)
        $g = [math]::Min(1.0, [math]::Max(0.0, $p.Busy / 100.0))
        $div = 1 + ($ratio - 1) * $g
        $estAvg = $p.AvgFps / $div; $estLow = $p.Low1 / $div
        $warn = if ($estAvg -lt 20) { ' Fica abaixo de 20 fps, o que já é difícil de jogar.' } else { '' }
        sug ("Mais qualidade: suba o modo do upscaler de ""{0}"" para ""{1}"" (a imagem renderiza em resolução interna maior). Estimativa: média de {2:N0} para ~{3:N0} fps e 1% low de {4:N0} para ~{5:N0}.{6}" -f (Tr $mcur), (Tr $up), $p.AvgFps, $estAvg, $p.Low1, $estLow, $warn) @(@{ Type = 'f10'; Key = 'upscaler_mode'; Value = $up }) 'quality'
    }
    if ((& $has 'texture_detail') -and $tex -in '1 level down', '2 levels down' -and $p.VramPeak -gt 0 -and $p.VramPeak -lt 0.85) {
        sug ("Mais qualidade: há folga de VRAM (pico de {0:P0}). Volte o detalhe de textura para o padrão do jogo para texturas mais nítidas; quase não custa fps." -f $p.VramPeak) @(@{ Type = 'f10'; Key = 'texture_detail'; Value = 'default' }) 'quality'
    }
    if ((& $has 'motion_blur') -and [string]$S.f10['motion_blur'] -eq 'off' -and -not $up) {
        sug 'Mais qualidade: o modo do upscaler já está no máximo. Se quiser mais suavidade de movimento, ligue o motion blur.' @(@{ Type = 'f10'; Key = 'motion_blur'; Value = 'on' }) 'quality'
    }    $L
}
function Get-Impact($s) {
    if ($s.Gain) { return @($s.Gain, $s.Cost) }
    $g = New-Object Collections.ArrayList; $c2 = New-Object Collections.ArrayList
    $cur = [string]$script:S.f10['upscaler_mode']; $ci = [array]::IndexOf($script:ModeOrder, $(if ($cur -in $script:ModeOrder) { $cur } else { 'balanced' }))
    foreach ($a in @($s.Actions)) {
        if ($a.Type -eq 'fps') { [void]$g.Add('constância (1% low)'); [void]$c2.Add('fps máximo limitado a 30') }
        elseif ($a.Type -eq 'budget') {
            $bcur = if ($script:S.bdef) { $script:Rec.Budget } else { $script:S.budget }
            if ([int]$a.Value -lt $bcur) { [void]$g.Add('estabilidade (menos travada/crash por VRAM)'); [void]$c2.Add('texturas mais borradas ao longe') } else { [void]$g.Add('nitidez das texturas'); [void]$c2.Add('mais VRAM usada') }
        }
        elseif ($a.Type -eq 'f10') {
            switch ($a.Key) {
                'upscaler_mode' { $ni = [array]::IndexOf($script:ModeOrder, [string]$a.Value); if ($ni -gt $ci) { [void]$g.Add('fps médio e 1% low'); [void]$c2.Add('nitidez e detalhe da imagem') } else { [void]$g.Add('nitidez e detalhe da imagem'); [void]$c2.Add('fps médio e 1% low') } }
                'texture_detail' { if ([string]$a.Value -in 'default', 'full') { [void]$g.Add('nitidez das texturas'); [void]$c2.Add('mais VRAM (quase sem custo de fps)') } else { [void]$g.Add('uso de VRAM e carregamento de texturas'); [void]$c2.Add('nitidez das texturas') } }
                'frame_generation' { [void]$g.Add('fluidez (mais quadros na tela)'); [void]$c2.Add('um pouco mais de latência') }
                'resolution' { [void]$g.Add('fps'); [void]$c2.Add('nitidez (resolução menor)') }
                'directional_shadow_quality' { [void]$g.Add('fps'); [void]$c2.Add('qualidade das sombras') }
                'motion_blur' { [void]$g.Add('suavidade de movimento'); [void]$c2.Add('nitidez em movimento') }
            }
        }
    }
    @((($g | Select-Object -Unique) -join ', '), (($c2 | Select-Object -Unique) -join ', '))
}function Apply-Sugg($acts) {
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
    $log = Get-PlayLog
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
        elseif (Test-Path (Get-PlayLog)) { $path = Get-PlayLog; $src = 'log atual' }
        if ($path -and (Test-Path $path)) { $perf = Get-Perf (Read-LogFull $path) }
    }
    # limpar sugestoes anteriores
    foreach ($c in @($script:DynS)) { $c.Parent.Controls.Remove($c); $c.Dispose() }; $script:DynS.Clear()
    $btnSgAll.Visible = $false; $script:SuggAll = @()
    if (-not $perf) { $lblScore.Text = '--'; $lblScore.Tag = 'muted'; $lblScoreTxt.Text = 'Sem dados'; $lblScoreSub.Text = 'Jogue uma sessão e volte aqui: o launcher lê o log do Larp (play.log).'; $lblPerfInfo.Text = 'Nenhum log de sessão encontrado.'; $lblMetrics.Text = ''; foreach ($b in $script:PerfBars) { $b[1].Ratio = 0; $b[1].Invalidate(); $b[2].Text = '' }; Apply-Role $lblScore; $lblHist.Text = ''; foreach ($tv in $tvAvg, $tvLow, $tvVram) { $tv.Text = '--'; $tv.Tag = 'text'; if ($script:TC) { Apply-Role $tv } }; foreach ($tm in $tmAvg, $tmLow) { $tm.Text = ''; $tm.Tag = 'muted'; if ($script:TC) { Apply-Role $tm } }; return }
    $lblPerfInfo.Text = $(if ($live) { ([string][char]0x25CF) + " Jogo em execução, monitorando ao vivo ($($perf.N) amostras no mundo). A nota é parcial até o fim da sessão." } else { "Analisando: $src." })
    if (-not $perf.Enough) {
        $lblScore.Text = '--'; $lblScore.Tag = 'muted'; Apply-Role $lblScore; $lblScoreTxt.Text = 'Poucos dados'
        $lblScoreSub.Text = "Só $($perf.N) amostras dentro do mundo. É preciso pelo menos 1 minuto jogando (fora do menu)."
        $lblMetrics.Text = ''; foreach ($b in $script:PerfBars) { $b[1].Ratio = 0; $b[1].Invalidate(); $b[2].Text = '' }; foreach ($tv in $tvAvg, $tvLow, $tvVram) { $tv.Text = '--'; $tv.Tag = 'text'; if ($script:TC) { Apply-Role $tv } }; foreach ($tm in $tmAvg, $tmLow) { $tm.Text = ''; $tm.Tag = 'muted'; if ($script:TC) { Apply-Role $tm } }
    } else {
        $lblScore.Text = ('{0:N1}' -f $perf.Score); $lblScore.Tag = $(if ($perf.Score -ge 7.5) { 'ok' } elseif ($perf.Score -ge 4.5) { 'warn' } else { 'err' }); Apply-Role $lblScore
        $lblScoreTxt.Text = $perf.Label; $lblScoreSub.Text = "média $($perf.AvgFps) (meta $($perf.Target))  ·  1% low $($perf.Low1) (meta $($perf.LowTarget))`r`nGPU $($perf.Busy)%"
        foreach ($i in 0..4) {
            $pt = $perf.Parts[$i][0]; $mx = $perf.Parts[$i][1]; $r = Clamp ($pt / $mx) 0 1
            $b = $script:PerfBars[$i]; $b[1].Ratio = [math]::Max(0.03, $r)
            $b[1].AccessibleName = $(if ($r -ge 0.75) { 'okfill' } elseif ($r -ge 0.45) { 'warnfill' } else { 'errfill' }); Apply-Role $b[1]
            $b[2].Text = $(if ($i -eq 2 -and $perf.VramPeak -le 0) { 'sem dado' } else { '{0:N1}/{1}' -f $pt, $mx })
        }
        $tvAvg.Text = ('{0:N0}' -f $perf.AvgFps); $tvLow.Text = ('{0:N0}' -f $perf.Low1); $tvVram.Text = $(if ($perf.VramPeak -gt 0) { '{0:P0}' -f $perf.VramPeak } else { '--' })
        $dA = [double]$perf.AvgFps - [double]$perf.Target; $dL = [double]$perf.Low1 - [double]$perf.LowTarget
        $tmAvg.Text = $(if ($dA -ge 0) { 'meta ' + $perf.Target + ' · atingida' } else { 'meta ' + $perf.Target + ' · ' + ('{0:N0}' -f [math]::Abs($dA)) + ' abaixo' }); $tmAvg.Tag = $(if ($dA -ge 0) { 'ok' } else { 'warn' })
        $tmLow.Text = $(if ($dL -ge 0) { 'meta ' + $perf.LowTarget + ' · atingida' } else { 'meta ' + $perf.LowTarget + ' · ' + ('{0:N0}' -f [math]::Abs($dL)) + ' abaixo' }); $tmLow.Tag = $(if ($dL -ge 0) { 'ok' } else { 'warn' })
        $tvAvg.Tag = $tmAvg.Tag; $tvLow.Tag = $tmLow.Tag
        foreach ($tc in $tmAvg, $tmLow, $tvAvg, $tvLow) { if ($script:TC) { Apply-Role $tc } }
        $vtxt = if ($perf.VramPeak -gt 0) { ('{0:P0} de {1} MB' -f $perf.VramPeak, $perf.VramBudget) } else { 'sem dado' }
        $lblMetrics.Text = ("média {0} fps  ·  1% low {1} fps  ·  constância {2:P0} das janelas com 1% low ≥ meta  ·  GPU {3}%  ·  VRAM pico {4}  ·  tendência {5:P0}" -f $perf.AvgFps, $perf.Low1, $perf.Frac, $perf.Busy, $vtxt, $perf.Trend)
        # sugestoes
        $sg = @(Get-Suggestions $perf); $y = 60
        $qq = @($sg | Where-Object { $_.Kind -eq 'quality' } | Select-Object -First 2); $pf = @($sg | Where-Object { $_.Kind -ne 'quality' } | Select-Object -First (4 - $qq.Count))
        foreach ($s in (@($pf) + @($qq))) {
            $t = Mk-Label $sgCard ([string][char]0x2022 + ' ' + $s.Text) 16 $y 380 48 'text' 8.5 $false $script:DynS; $t.AutoEllipsis = $false
            $imp = Get-Impact $s; $itxt = ''; if ($imp[0]) { $itxt = 'Melhora: ' + $imp[0] }; if ($imp[1]) { $itxt += '   ·   Custo: ' + $imp[1] }
            if ($imp[0]) { $il = Mk-Label $sgCard ('Melhora: ' + $imp[0]) 28 ($y + 48) 440 16 'ok' 8.5 $false $script:DynS; $il.AutoEllipsis = $true }
            if ($imp[1]) { $il2 = Mk-Label $sgCard ('Custo: ' + $imp[1]) 28 ($y + 64) 440 16 'warn' 8.5 $false $script:DynS; $il2.AutoEllipsis = $true }
            if ($s.Actions.Count -gt 0) {
                $bt = Mk-Btn $sgCard 'Aplicar' 408 ($y + 2) 76 26 'btn' 8.5 $true $script:DynS
                $acts = $s.Actions; $bt.Add_Click({ param($sn, $ev) Apply-Sugg $script:SuggMap[$sn.Name] }); $script:uid++; $bt.Name = "sg$($script:uid)"
                if (-not $script:SuggMap) { $script:SuggMap = @{} }; $script:SuggMap[$bt.Name] = $acts
            }
            $y += 94
        }
        $script:SuggAll = @(foreach ($s in $pf) { @($s.Actions) })
        $btnSgAll.Visible = (@($pf | Where-Object { $_.Actions.Count -gt 0 }).Count -gt 1)
        foreach ($c in $script:DynS) { Apply-Role $c }
    }
    # historico
    $h = @(Read-Hist); $lines = @(); $prev = $null
    foreach ($e in $h) {
        $arrow = ' '; if ($prev -ne $null -and $e.Score -ne $null) { if ($e.Score -gt $prev + 0.3) { $arrow = [string][char]0x25B2 } elseif ($e.Score -lt $prev - 0.3) { $arrow = [string][char]0x25BC } else { $arrow = '=' } }
        $mt = if ($e.Enough) { $(if ([double]$e.AvgFps -ge [double]$script:S.ptarget) { [string][char]0x25CF } else { [string][char]0x25CB }) } else { ' ' }
        $txt = if ($e.Enough) { ('{0,4:N1} {1} {2,3} fps {3}' -f $e.Score, $arrow, [math]::Round([double]$e.AvgFps), $mt) } else { 'poucos dados' }
        $lines += ('{0}  {1}' -f ([datetime]$e.When).ToString('dd/MM HH:mm'), $txt)
        if ($e.Score -ne $null) { $prev = $e.Score }
    }
    $sv = @($h | Where-Object { $_.Enough } | Select-Object -Last 12 | ForEach-Object { [double]$_.AvgFps }); $spark.Vals = [double[]]$sv; $spark.Target = [double]$script:S.ptarget; $spark.Invalidate()
    $lblHist.Text = $(if ($lines.Count) { (@($lines | Select-Object -Last 6) -join "`r`n") + "`r`n`r`n" + [char]0x25CF + ' meta de média atingida   ' + [char]0x25CB + ' abaixo' } else { 'Ainda sem sessões registradas.' })
}
function Start-Monitor {
    $st = New-LogState; $st.MinTs = (Get-Date).ToUniversalTime().AddSeconds(-3).ToString('yyyy-MM-ddTHH:mm:ss')
    $script:Live = @{ St = $st; Seen = $false; Start = Get-Date; Path = (Get-PlayLogErr) }
    $btnPlay.Enabled = $false; $btnPlay.Text = 'JOGANDO...'; $btnPlayTop.Enabled = $false; $btnPlayTop.Text = 'JOGANDO...'; $cmbBuild.Enabled = $false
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
    $script:LiveTimer.Stop(); $script:Live = $null; $btnPlay.Enabled = $true; $btnPlay.Text = 'JOGAR'; $btnPlayTop.Enabled = $true; $btnPlayTop.Text = 'JOGAR'; $cmbBuild.Enabled = $true; Close-LoadScreen
    if ($finished) {
        $t0 = Get-Date; $errf = Get-PlayLogErr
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
    $ab = Get-ActiveBuild; $repo = Get-RepoFromUrl $ab.url; if (-not $repo) { return $null }
    $includePre = if ($null -ne $script:Cfg.updPre) { [bool]$script:Cfg.updPre } else { $cur.Text -match 'rc' }
    $best = Find-Release $repo (Get-BuildInfo $here).Kind $includePre
    if ($best -and (Compare-Ver $best.Ver $cur) -gt 0) {
        $notes = [string]$best.Rel.body; if ($notes.Length -gt 700) { $notes = $notes.Substring(0, 700) + '...' }
        return [pscustomobject]@{ Version = $best.Ver.Text; Tag = $best.Rel.tag_name; Name = $best.Asset.name; Url = $best.Asset.browser_download_url; Size = $best.Asset.size; Digest = [string]$best.Asset.digest; Notes = $notes; Page = $best.Rel.html_url; Current = $cur.Text }
    }
    $null
}
# Procura no GitHub a release mais nova (asset *-windows-*UPDATE.zip) para o tipo de build (AMD/NVIDIA).
function Find-Release($repo, $kind, $includePre) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $rels = Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/releases?per_page=30" -Headers @{ 'User-Agent' = 'LarpLauncher'; 'Accept' = 'application/vnd.github+json' } -TimeoutSec 8
    $vendor = if ($kind -in 'AMD', 'NVIDIA') { $kind } else { $script:HW.Vendor }; $best = $null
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
    $best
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
$form.Add_FormClosing({ param($s, $e) if ($script:updBusy) { $e.Cancel = $true; [void][Windows.Forms.MessageBox]::Show('Atualização em andamento. Aguarde terminar (ou clique em Cancelar durante o download).', 'Tommy Laucher', 'OK', 'Warning') } })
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
$btnSdl.Add_Click({ try { if (Install-Sdl3 $null) { [void][Windows.Forms.MessageBox]::Show("SDL3.dll instalado em bin\. Feche e abra o jogo para o Larp carregá-lo.", 'Tommy Laucher', 'OK', 'Information'); Update-Checks } } catch { [void][Windows.Forms.MessageBox]::Show('Falha ao instalar o SDL3: ' + $_.Exception.Message, 'Tommy Laucher', 'OK', 'Warning') } })
$lBtn.Add_Click({ Close-LoadScreen; if ($script:Live) { Show-Tab 'perf' } })
# ---------- Suporte a controle: SDL3.dll oficial ----------
function Test-NeedSdl {
    $pad = Get-PadInfo
    $has = (Test-Path (Join-Path $here 'bin\SDL3.dll'))
    (-not $has) -and ($pad.Slots.Count -eq 0) -and ($pad.Names.Count -gt 0)
}
function Get-SdlRelease {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $rels = Invoke-RestMethod -Uri 'https://api.github.com/repos/libsdl-org/SDL/releases?per_page=15' -Headers @{ 'User-Agent' = 'LarpLauncher'; 'Accept' = 'application/vnd.github+json' } -TimeoutSec 10
    foreach ($r in $rels) {
        if ($r.prerelease -or $r.draft -or $r.tag_name -notmatch '^release-3\.') { continue }
        $a = $r.assets | Where-Object { $_.name -match '^SDL3-[\d\.]+-win32-x64\.zip$' } | Select-Object -First 1
        if ($a) { return [pscustomobject]@{ Tag = $r.tag_name; Name = $a.name; Url = $a.browser_download_url; Size = $a.size; Digest = [string]$a.digest } }
    }
    $null
}
function Install-Sdl3($destBin, [switch]$Silent) {
    if (-not $destBin) { $destBin = Join-Path $here 'bin' }
    $rel = Get-SdlRelease
    if (-not $rel) { throw 'Não encontrei uma versão do SDL3 para Windows x64.' }
    if ($rel.Digest -notmatch '^sha256:([0-9a-fA-F]{64})$') { throw 'O GitHub não informou o SHA-256 do SDL3; instalação cancelada por segurança.' }
    $want = $Matches[1].ToUpper()
    if (-not $Silent) {
        $m = "Instalar o SDL3 ($($rel.Tag)) em bin\SDL3.dll?`r`n`r`nÉ a biblioteca oficial de controles (libsdl-org/SDL, $([math]::Round($rel.Size / 1KB)) KB). O SHA-256 será conferido. O Larp carrega esse arquivo ao abrir o jogo e passa a enxergar controles além do XInput (como DualShock/DualSense).`r`n`r`nNão é garantido que todo controle seja reconhecido."
        if ([Windows.Forms.MessageBox]::Show($m, 'Suporte a controle', 'YesNo', 'Question') -ne 'Yes') { return $false }
    }
    $tmp = Join-Path $env:TEMP ('sdl3-' + $rel.Tag); New-Item -ItemType Directory -Force $tmp | Out-Null
    try {
        $zip = Join-Path $tmp $rel.Name; $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -Uri $rel.Url -OutFile $zip -UseBasicParsing -Headers @{ 'User-Agent' = 'LarpLauncher' } -TimeoutSec 120
        $got = (Get-FileHash $zip -Algorithm SHA256).Hash
        if ($got -ne $want) { throw "SHA-256 não confere (esperado $($want.Substring(0, 12))..., recebido $($got.Substring(0, 12))...). Nada foi instalado." }
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $za = [IO.Compression.ZipFile]::OpenRead($zip)
        try {
            $e = $za.Entries | Where-Object { $_.Name -eq 'SDL3.dll' } | Select-Object -First 1
            if (-not $e) { throw 'SDL3.dll não está dentro do pacote.' }
            New-Item -ItemType Directory -Force $destBin | Out-Null
            $dest = Join-Path $destBin 'SDL3.dll'
            if (Test-Path $dest) { $bk = Join-Path $lxDir ('backups\SDL3-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.dll'); New-Item -ItemType Directory -Force (Split-Path $bk) | Out-Null; Copy-Item $dest $bk -Force }
            [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $dest, $true)
        } finally { $za.Dispose() }
    } finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    $true
}
function Update-SdlBtn { $btnSdl.Visible = [bool](Test-NeedSdl) }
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
    try { Update-OptTab } catch {}
}
function Save-All {
    $S = $script:S; $hw = $script:HW
    if ($S.fg -notmatch '^(default|[0-9]+(\.[0-9]+){0,2})$') { [void][Windows.Forms.MessageBox]::Show('Versão do FSR frame generation: use "default" ou um número como 3.1.', 'Tommy Laucher', 'OK', 'Warning'); return $false }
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
    $script:Cfg.mode = $S.mode; $script:Cfg.prompts = $S.prompts; $script:Cfg.backup = $chkBackup.Checked; $script:Cfg.hdr = $S.f10['@hdr']; $script:Cfg.prof = $S.prof
    if ($hw.Vendor -eq 'NVIDIA') { $script:Cfg.nvTarget = $S.nvmb }
    Write-Cfg
    $env = @()
    if ($S.f10['@hdr'] -eq 'on') { $env += 'LARP_HDR=1' }
    if ($hw.Vendor -eq 'NVIDIA') {
        $p = $script:PROF[[int]$S.prof]
        $env += "LARP_PIPELINE_WAIT_MS=$($p.Wait)", "LARP_SHADER_WORKERS=$($p.Work)", "LARP_DSTORAGE_STAGING_MB=$($p.Stage)", "LARP_RETAIN_DRAWN_PIPELINES=$($p.Retain)"
        if (Test-Path (Join-Path $here 'bin\streamline')) { $env += 'LARP_FG_BACKEND=streamline' }
    }
    $padNow = Get-PadInfo
    $anyPad = ($padNow.Slots.Count -gt 0) -or ($padNow.Names.Count -gt 0)
    $psPad = (($padNow.Names -join ' ') -match 'dualsense|dualshock|wireless controller')
    $pv = switch ([string]$S.prompts) {
        'xbox' { 'xbox' }
        'ps' { 'ps' }
        'keys' { 'keycaps' }
        default { if ($anyPad) { $(if ($psPad) { 'ps' } else { 'xbox' }) } else { $null } }
    }
    if ($pv) { $env += "LARP_PROMPTS=$pv" }    $cp = Get-CompileProfile $hw.RamGB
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
    if (Get-Process larp -ErrorAction SilentlyContinue) { [void][Windows.Forms.MessageBox]::Show('O jogo já está aberto. Feche antes de abrir outro.', 'Tommy Laucher', 'OK', 'Warning'); return }
    $errs = @(Get-Checks | Where-Object { $_.L -eq 'err' })
    if ($errs.Count -gt 0) { [void][Windows.Forms.MessageBox]::Show("Corrija antes de jogar:`r`n`r`n" + (($errs | ForEach-Object { '- ' + $_.T }) -join "`r`n"), 'Tommy Laucher', 'OK', 'Error'); Show-Tab 'check'; return }
    if ($chkBackup.Checked) {
        $sv = Get-ChildItem (Join-Path $here 'data') -Recurse -Directory -Filter saves -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($sv -and (Get-ChildItem $sv.FullName -Recurse -File)) {
            $bk = Join-Path $lxDir 'backups'; New-Item -ItemType Directory -Force $bk | Out-Null
            Copy-Item $sv.FullName (Join-Path $bk ('saves-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))) -Recurse -Force
            Get-ChildItem $bk -Directory -Filter 'saves-*' | Sort-Object Name -Descending | Select-Object -Skip 5 | Remove-Item -Recurse -Force
        }
    }
    try {
        if (-not $script:Cfg.sdlAsked -and (Test-NeedSdl)) {
            $script:Cfg.sdlAsked = $true; Write-Cfg
            $a0 = [Windows.Forms.MessageBox]::Show('Há um controle conectado que o Larp não enxerga pelo XInput (' + ((Get-PadInfo).Names -join ', ') + ').' + [Environment]::NewLine + [Environment]::NewLine + 'Quer instalar o SDL3 (biblioteca oficial de controles) agora? Também dá para fazer depois, na aba Diagnóstico.', 'Suporte a controle', 'YesNo', 'Question')
            if ($a0 -eq 'Yes') { try { [void](Install-Sdl3 $null -Silent) } catch { [void][Windows.Forms.MessageBox]::Show('Falha ao instalar o SDL3: ' + $_.Exception.Message, 'Tommy Laucher', 'OK', 'Warning') } }
        }
    } catch {}
    if ($script:HW.Vendor -eq 'NVIDIA' -and "$($script:Cfg.nvApplied)" -ne "$($script:S.nvmb)") {
        try {
            $pr = Start-Process -FilePath (Join-Path $here 'bin\larp.exe') -ArgumentList @('nv-profile', '--mb', "$($script:S.nvmb)") -Verb RunAs -Wait -PassThru
            if ($pr.ExitCode -eq 0) { $script:Cfg.nvApplied = $script:S.nvmb; Write-Cfg }
        } catch { [void][Windows.Forms.MessageBox]::Show('Não foi possível aplicar o perfil NVIDIA (precisa de administrador). O jogo abre mesmo assim.', 'Tommy Laucher', 'OK', 'Warning') }
    }
    $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + (Join-Path $here 'bin\launch.ps1') + '"'))
    if ($script:S.mode -eq 'S') { $a += '-SeriesS' }
    try { Sync-Sessions } catch {}
    Start-Process powershell.exe -ArgumentList $a -WorkingDirectory $here
    Start-Monitor
}

# ---------- Builds e fontes (configurador de importacao) ----------
function Build-Label($b) {
    $i = Get-BuildInfo $b.dir
    if ($i.Exists) { $b.name + '  ·  ' + $i.Kind + $(if ($i.Version) { ' ' + $i.Version } else { '' }) } else { $b.name + '  ·  pasta não encontrada' }
}
function Refresh-BuildCombo {
    $script:inSync = $true
    $cmbBuild.Items.Clear()
    $idx = 0; $k = 0
    foreach ($b in @($script:Builds.Items)) { [void]$cmbBuild.Items.Add((Build-Label $b)); if ($b.id -eq $script:Builds.Active) { $idx = $k }; $k++ }
    $cmbBuild.SelectedIndex = $idx
    $script:inSync = $false
    $ab = Get-ActiveBuild; $i = Get-BuildInfo $here
    $lblBuildName.Text = $ab.name; $lblTopPort.Text = $ab.name + '  ·  ' + $(if ($i.Exists) { $i.Kind + ' ' + $i.Version } else { 'pasta não encontrada' })
    $lblBuildKind.Text = $(if ($i.Exists) { "Larp $($i.Kind) · $($i.Version)`r`nCanal: " + $i.Channel } else { 'Pasta sem larp.exe' })
}
function Set-BMsg($role, $text) { $lblBMsg.Tag = $role; $lblBMsg.Text = $text; if ($script:TC) { Apply-Role $lblBMsg } }
function Restart-Launcher {
    if ($script:shot) { return }
    $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-File', ('"' + $script:SelfPath + '"'))
    Start-Process powershell.exe -ArgumentList $a -WorkingDirectory $lxDir
    $form.Close()
}
function Switch-Build($id) {
    if ($id -eq $script:Builds.Active) { return }
    $nb = @($script:Builds.Items | Where-Object { $_.id -eq $id })[0]
    if (-not $nb) { return }
    if (Get-Process larp -ErrorAction SilentlyContinue) { [void][Windows.Forms.MessageBox]::Show('Feche o jogo antes de trocar de port.', 'Tommy Laucher', 'OK', 'Warning'); Refresh-BuildCombo; return }
    if (-not (Test-Path (Join-Path $nb.dir 'bin\larp.exe'))) { [void][Windows.Forms.MessageBox]::Show("Não encontrei bin\larp.exe em:`r`n$($nb.dir)`r`n`r`nCorrija a pasta na aba Instalações.", 'Tommy Laucher', 'OK', 'Warning'); Refresh-BuildCombo; return }
    $script:Builds.Active = $id; Write-Builds
    try { if ($nb.game) { [IO.File]::WriteAllText((Join-Path $nb.dir 'game-dir.txt'), $nb.game, (New-Object Text.UTF8Encoding $false)) } } catch {}
    try { [IO.File]::WriteAllText($ldf, $nb.dir, (New-Object Text.UTF8Encoding $false)) } catch {}
    Restart-Launcher
}
function Rebuild-BuildList {
    foreach ($c in @($script:DynB)) { $bListCard.Controls.Remove($c) }
    $script:DynB.Clear()
    $y = 38
    foreach ($b in @($script:Builds.Items)) {
        $act = ($b.id -eq $script:Builds.Active)
        $bt = Mk-Btn $bListCard (($(if ($act) { [string][char]0x25CF + ' ' } else { '    ' })) + (Build-Label $b)) 12 $y 316 44 'seg' 8.5 $true $script:DynB
        $bt.LeftAlign = $true; $bt.AccessibleName = $b.id; $bt.Selected = ($b.id -eq $script:BSel)
        $bt.Add_Click({ param($s, $e) $script:BSel = $s.AccessibleName; Rebuild-BuildList; Fill-BuildForm })
        if ($script:TC) { Apply-Role $bt }
        $y += 50
    }
    $btnBNew.Selected = $false
}
function Update-BuildInfo {
    $d = $txtBDir.Text.Trim(); $i = Get-BuildInfo $d; $repo = Get-RepoFromUrl $txtBUrl.Text
    if (-not $d) { $lblBiT.Tag = 'muted'; $lblBiT.Text = 'Informe a pasta do port'; $lblBiL.Text = 'Escolha a pasta que contém bin\larp.exe. O launcher descobre sozinho o tipo (AMD ou NVIDIA), a versão e o canal.' }
    elseif (-not $i.Exists) { $lblBiT.Tag = 'warn'; $lblBiT.Text = 'Pasta sem larp.exe'; $lblBiL.Text = 'Não encontrei bin\larp.exe aqui. Escolha a pasta onde ficam bin, options.ini e BUILD.txt.' }
    else {
        $lblBiT.Tag = 'acc'; $lblBiT.Text = $i.Desc
        $asset = if ($i.Kind -eq 'AMD') { '*-windows-amd-*UPDATE.zip' } else { '*-windows-*UPDATE.zip' }
        $lines = @("Port: Larp $($i.Kind) para Windows · $($i.Channel)")
        if ($i.Pack) { $lines += "Pacote: $($i.Pack)" }
        if ($i.Branch) { $lines += "Branch: $($i.Branch)" }
        $lines += $(if ($repo) { "Atualização: releases de $repo ($asset)" } else { 'Atualização automática desligada (sem link de releases)' })
        $gd = $txtBGame.Text.Trim()
        $lines += $(if (-not $gd) { 'Build (INSTALL): não informada' } elseif (Test-Path (Join-Path $gd 'game_scarlett_master.exe')) { 'Build (INSTALL): game_scarlett_master.exe encontrado' } else { 'Build (INSTALL): game_scarlett_master.exe NÃO está nessa pasta' })
        $lblBiL.Text = ($lines -join "`r`n")
    }
    if ($script:TC) { Apply-Role $lblBiT }
}
function Fill-BuildForm {
    $isNew = ($script:BSel -eq '__new')
    $b = if ($isNew) { $null } else { @($script:Builds.Items | Where-Object { $_.id -eq $script:BSel })[0] }
    $lblBFormT.Text = $(if ($b) { 'Dados do port' + $(if ($b.id -eq $script:Builds.Active) { '  ·  em uso' } else { '' }) } else { 'Novo port' })
    $txtBName.Text = $(if ($b) { $b.name } else { '' }); $txtBUrl.Text = $(if ($b) { $b.url } else { '' })
    $txtBDir.Text = $(if ($b) { $b.dir } else { '' }); $txtBGame.Text = $(if ($b) { $b.game } else { Get-GameDir }); $txtBLog.Text = $(if ($b) { $b.log } else { '' })
    $btnBDel.Enabled = ([bool]$b -and @($script:Builds.Items).Count -gt 1)
    $btnBUse.Enabled = ([bool]$b -and $b.id -ne $script:Builds.Active)
    $btnBUse.Text = $(if ($b -and $b.id -eq $script:Builds.Active) { 'Este port já está em uso' } else { 'Usar este port' })
    Set-BAdv ($isNew -or ($b -and [bool]$b.log))
    $btnBOpen.Enabled = [bool]$b
    Set-BMsg 'muted' ''
    Update-BuildInfo
}
function Save-BuildForm {
    $name = $txtBName.Text.Trim(); $dir = $txtBDir.Text.Trim().TrimEnd('\'); $url = $txtBUrl.Text.Trim(); $log = $txtBLog.Text.Trim(); $game = $txtBGame.Text.Trim().TrimEnd('')
    if (-not $name) { Set-BMsg 'err' 'Dê um nome ao port (é o que aparece ao lado do JOGAR).'; return }
    if (@($script:Builds.Items | Where-Object { $_.name -eq $name -and $_.id -ne $script:BSel }).Count -gt 0) { Set-BMsg 'err' 'Já existe um port com esse nome.'; return }
    if (-not $dir -or -not (Test-Path (Join-Path $dir 'bin\larp.exe'))) { Set-BMsg 'err' 'Pasta inválida: não encontrei bin\larp.exe dentro dela.'; return }
    if (-not $game -or -not (Test-Path (Join-Path $game 'game_scarlett_master.exe'))) { Set-BMsg 'err' 'Pasta da build inválida: não encontrei game_scarlett_master.exe nela.'; return }
    if ($url -and -not (Get-RepoFromUrl $url)) { Set-BMsg 'err' 'O link precisa ser de um repositório do GitHub, ex.: https://github.com/larpcity/larp/releases'; return }
    $restart = $false
    if ($script:BSel -eq '__new') {
        $id = 'b' + (Get-Date -Format 'yyMMddHHmmss')
        $script:Builds.Items = @($script:Builds.Items) + @(, @{ id = $id; name = $name; dir = $dir; url = $url; log = $log; game = $game })
        $script:BSel = $id
    } else {
        $b = @($script:Builds.Items | Where-Object { $_.id -eq $script:BSel })[0]
        if ($b.id -eq $script:Builds.Active -and ($b.dir -ne $dir -or $b.log -ne $log -or $b.url -ne $url)) { $restart = $true }
        $b.name = $name; $b.dir = $dir; $b.url = $url; $b.log = $log; $b.game = $game
    }
    Write-Builds
    try { [IO.File]::WriteAllText((Join-Path $dir 'game-dir.txt'), $game, (New-Object Text.UTF8Encoding $false)) } catch {}
    if ($restart) {
        try { [IO.File]::WriteAllText($ldf, $dir, (New-Object Text.UTF8Encoding $false)) } catch {}
        [void][Windows.Forms.MessageBox]::Show('O port em uso foi alterado. O launcher será reaberto para usar os novos dados.', 'Tommy Laucher', 'OK', 'Information')
        Restart-Launcher; return
    }
    Refresh-BuildCombo; Rebuild-BuildList; Fill-BuildForm; $lblPath.Text = Get-GameDir; $lblBldVal.Text = Get-GameDir
    Set-BMsg 'ok' ('Port salvo. Escolha-o ao lado do JOGAR ou clique em "Usar este port".')
}
function Test-BuildLink {
    $repo = Get-RepoFromUrl $txtBUrl.Text
    if (-not $repo) { Set-BMsg 'err' 'Informe um link do GitHub, ex.: https://github.com/larpcity/larp/releases'; return }
    $kind = (Get-BuildInfo $txtBDir.Text.Trim()).Kind
    Set-BMsg 'muted' 'Consultando o GitHub...'; [Windows.Forms.Application]::DoEvents(); $form.Cursor = [Windows.Forms.Cursors]::WaitCursor
    try {
        $r = Find-Release $repo $kind $true
        if ($r) { Set-BMsg 'ok' ("$repo acessível. Última versão compatível: $($r.Ver.Text)  ($($r.Asset.name))") }
        else { Set-BMsg 'warn' "$repo acessível, mas não há arquivo *-windows-*UPDATE.zip compatível com o tipo $kind. A atualização automática não vai funcionar com esse link (o port continua utilizável)." }
    } catch { Set-BMsg 'err' ('Não consegui consultar o GitHub: ' + $_.Exception.Message) }
    finally { $form.Cursor = [Windows.Forms.Cursors]::Default }
}
function Remove-BuildEntry {
    $b = @($script:Builds.Items | Where-Object { $_.id -eq $script:BSel })[0]
    if (-not $b -or @($script:Builds.Items).Count -le 1) { return }
    $q = [Windows.Forms.MessageBox]::Show("Remover o port ""$($b.name)"" da lista?`r`n`r`nIsso NÃO apaga nenhum arquivo da pasta dela.", 'Tommy Laucher', 'YesNo', 'Question')
    if ($q -ne 'Yes') { return }
    $wasActive = ($b.id -eq $script:Builds.Active)
    if ($wasActive -and (Get-Process larp -ErrorAction SilentlyContinue)) { Set-BMsg 'err' 'Feche o jogo antes de remover o port em uso.'; return }
    $script:Builds.Items = @($script:Builds.Items | Where-Object { $_.id -ne $b.id })
    if ($wasActive) {
        $script:Builds.Active = $script:Builds.Items[0].id; Write-Builds
        try { [IO.File]::WriteAllText($ldf, $script:Builds.Items[0].dir, (New-Object Text.UTF8Encoding $false)) } catch {}
        Restart-Launcher; return
    }
    Write-Builds; $script:BSel = $script:Builds.Active; Refresh-BuildCombo; Rebuild-BuildList; Fill-BuildForm
}
function Get-Sources {
    $ab = Get-ActiveBuild; $repo = Get-RepoFromUrl $ab.url; $kind = (Get-BuildInfo $here).Kind
    $L = New-Object Collections.ArrayList
    function AddSrc($g, $n, $p, $u, $k = 'file') { [void]$L.Add(@{ G = $g; N = $n; P = $p; U = $u; K = $k }) }
    $g1 = 'DENTRO DO PORT EM USO (LARP)  ·  ' + $here
    AddSrc $g1 'BUILD.txt' (Join-Path $here 'BUILD.txt') 'Tipo do port (AMD/NVIDIA), versão, canal e branch; traz também o SHA-256 do larp.exe usado na verificação de integridade.'
    AddSrc $g1 'bin\larp.exe' (Join-Path $here 'bin\larp.exe') 'Conferido contra o SHA-256 do BUILD.txt; o processo larp.exe indica se o jogo está aberto.'
    AddSrc $g1 'bin\launch.ps1' (Join-Path $here 'bin\launch.ps1') 'Script oficial que abre o jogo; o Tommy Laucher grava as opções e o chama.'
    if ($kind -eq 'NVIDIA') { AddSrc $g1 'bin\dlss' (Join-Path $here 'bin\dlss') 'Verificação do pacote FULL (DLSS).' 'dir'; AddSrc $g1 'bin\streamline' (Join-Path $here 'bin\streamline') 'Necessário para Frame Generation na NVIDIA.' 'dir' }
    else { AddSrc $g1 'bin\fsr' (Join-Path $here 'bin\fsr') 'Verificação do pacote FULL (FSR + frame generation da AMD).' 'dir' }
    AddSrc $g1 'bin\SDL3.dll' (Join-Path $here 'bin\SDL3.dll') 'Suporte a controles PlayStation e outros fora do XInput (instalado pela aba Diagnóstico).'
    AddSrc $g1 'options.ini' (Join-Path $here 'options.ini') 'Taxa de quadros, stream budget e versão do FSR frame generation (lê e grava).'
    $si = if ($script:SetIniPath) { $script:SetIniPath } else { Join-Path $here 'data\<jogo>\settings.ini' }
    AddSrc $g1 ($si.Replace($here + '\', '')) $si 'Opções do menu F10 do jogo: upscaler, nitidez, geração de quadros... (lê e grava, com backup).'
    AddSrc $g1 'user.env' (Join-Path $here 'user.env') 'Variáveis de ambiente: HDR, ícones dos botões, threads de shaders. O launcher altera só o bloco dele.'
    $lg = Get-PlayLog
    AddSrc $g1 ($lg.Replace($here + '\', '')) $lg 'Análise de desempenho: fps médio, 1% low, VRAM, shaders e erros → nota 0–10, sugestões e histórico. Criado/atualizado a cada sessão.'
    AddSrc $g1 (($lg + '.err').Replace($here + '\', '')) ($lg + '.err') 'Monitor ao vivo e tela de carregamento enquanto o jogo roda (o Larp junta no log principal ao fechar).'
    AddSrc $g1 'cache\' (Join-Path $here 'cache') 'Cache de pipelines/shaders: indica se o jogo já compilou tudo e o progresso do carregamento.' 'dir'
    $sv = Get-ChildItem (Join-Path $here 'data') -Recurse -Directory -Filter saves -ErrorAction SilentlyContinue | Select-Object -First 1
    AddSrc $g1 'data\...\saves\' $(if ($sv) { $sv.FullName } else { Join-Path $here 'data\<jogo>\saves' }) 'Save do jogo: copiado para LAUCHER_LARP\backups antes de abrir (se a opção estiver marcada).' 'dir'
    AddSrc $g1 'game-dir.txt' $gameFile 'Aponta para a pasta da BUILD (INSTALL) usada por este port.'
    $gb = Get-GameDir; $gg = 'NA BUILD (INSTALL)  ·  ' + $gb
    AddSrc $gg 'game_scarlett_master.exe' (Join-Path $gb 'game_scarlett_master.exe') 'Confirma que a pasta é a do jogo; o Larp abre este executável.'
    foreach ($rp in 'levels.rpf', 'audio.rpf', 'packs.rpf', 'data.rpf') { AddSrc $gg $rp (Join-Path $gb $rp) 'Arquivos principais do jogo: a verificação avisa se algum faltar.' }
    $g2 = 'FONTES NA INTERNET (somente leitura)'
    if ($repo) { AddSrc $g2 "api.github.com/repos/$repo/releases" '' 'Atualização: lista as releases e escolhe o arquivo UPDATE.zip compatível; confere o SHA-256 informado pelo GitHub antes de aplicar.' 'remote' }
    else { AddSrc $g2 'Sem link de releases' '' 'Este port não tem link cadastrado: a atualização automática fica desligada.' 'noremote' }
    AddSrc $g2 'api.github.com/repos/libsdl-org/SDL/releases' '' 'SDL3.dll oficial (só consultado quando você pede o suporte a controle).' 'info'
    $g3 = 'ARQUIVOS DO TOMMY LAUCHER  ·  ' + $lxDir
    AddSrc $g3 'launcher.json' $cfgPath 'Suas preferências: tema, metas de fps, modo de console, backup.'
    AddSrc $g3 'builds.json' $script:BuildsPath 'Esta lista de ports (nome, link, pasta, build e log).'
    AddSrc $g3 ($script:sessDir.Replace($lxDir + '\', '') + '\') $script:sessDir 'Logs arquivados de cada sessão + history.json: base das notas e do histórico (uma pasta por port).' 'dir'
    AddSrc $g3 'backups\' (Join-Path $lxDir 'backups') 'Cópias de saves, settings.ini e arquivos substituídos por atualizações.' 'dir'
    $g4 = 'DO WINDOWS (hardware, nada é enviado)'
    AddSrc $g4 'Placa de vídeo' '' "WMI Win32_VideoController + Registro (Class\{4d36e968...}) → $($script:HW.Gpu), $($script:HW.VramGB) GB. Define a recomendação e o tipo AMD/NVIDIA." 'info'
    AddSrc $g4 'Processador e memória' '' "WMI Win32_Processor / Win32_ComputerSystem → $($script:HW.Cpu), $($script:HW.RamGB) GB de RAM. Define o perfil de carregamento de shaders." 'info'
    AddSrc $g4 'Controles' '' 'XInput (xinput1_4.dll) e dispositivos PnP conectados → verificação do controle e ícones dos botões.' 'info'
    AddSrc $g4 'Disco do port' '' "Espaço livre em $($script:HW.Drive): ($($script:HW.FreeGB) GB livres) → verificação de espaço para o cache." 'info'
    $L
}
function Update-Sources {
    foreach ($c in @($script:DynBS)) { $srcList.Controls.Remove($c) }
    $script:DynBS.Clear()
    $ab = Get-ActiveBuild; $i = Get-BuildInfo $here; $repo = Get-RepoFromUrl $ab.url
    $lblSrcT.Text = 'Port em uso: ' + $ab.name + '  ·  ' + $i.Desc
    $lblSrcD.Text = "Tipo: Larp $($i.Kind) para Windows  ·  canal: $($i.Channel)" + $(if ($i.Pack) { '  ·  ' + $i.Pack } else { '' }) + $(if ($i.Branch) { '  ·  branch ' + $i.Branch } else { '' }) + "`r`nAs análises usam só os arquivos abaixo. Cada port cadastrado tem os seus próprios; troque o port ao lado do JOGAR para ver os da outra."
    $y = 6; $last = $null
    foreach ($s in (Get-Sources)) {
        if ($s.G -ne $last) {
            if ($last) { $y += 8 }
            $h = Mk-Label $srcList $s.G 8 $y 760 20 'acc' 8 $true $script:DynBS; $y += 26; $last = $s.G
        }
        $st = 'ok'; $det = ''
        switch ($s.K) {
            'file' { if (Test-Path -LiteralPath $s.P) { $f = Get-Item -LiteralPath $s.P; $det = ('{0:N1} MB  ·  {1:dd/MM/yy HH:mm}' -f ($f.Length / 1MB), $f.LastWriteTime); if ($f.Length -lt 1048576) { $det = ('{0:N0} KB  ·  {1:dd/MM/yy HH:mm}' -f ($f.Length / 1KB), $f.LastWriteTime) } } else { $st = 'warn'; $det = 'ainda não existe' } }
            'dir' { if (Test-Path -LiteralPath $s.P) { $det = 'pasta  ·  ' + ('{0:dd/MM/yy HH:mm}' -f (Get-Item -LiteralPath $s.P).LastWriteTime) } else { $st = 'warn'; $det = 'ainda não existe' } }
            'remote' { $det = 'consulta pública, sem login' }
            'noremote' { $st = 'warn'; $det = 'não cadastrado' }
            default { $det = '' }
        }
        $sym = if ($st -eq 'ok') { [string][char]0x2714 } else { [string][char]0x26A0 }
        $a = Mk-Label $srcList $sym 8 $y 20 20 $st 10 $true $script:DynBS; $a.TextAlign = 'MiddleCenter'
        Mk-Label $srcList $s.N 34 $y 300 18 'text' 8.5 $true $script:DynBS | Out-Null
        Mk-Label $srcList $det 34 ($y + 18) 300 16 'muted' 7.5 $false $script:DynBS | Out-Null
        $u = Mk-Label $srcList $s.U 344 $y 430 38 'muted' 8.5 $false $script:DynBS; $u.AutoEllipsis = $false
        $y += 44
    }
    foreach ($c in @($script:DynBS)) { Apply-Role $c }
    $srcList.AutoScrollMinSize = New-Object Drawing.Size(0, ($y + 10))
}
function Show-BSub($s) {
    $script:BSubSel = $s
    $bsList.Selected = ($s -eq 'list'); $bsSrc.Selected = ($s -eq 'src'); Style-Btn $bsList; Style-Btn $bsSrc
    $bPnlList.Visible = ($s -eq 'list'); $bPnlSrc.Visible = ($s -eq 'src')
    if ($s -eq 'src') { Update-Sources }
}
function Update-BuildsTab {
    if ($script:BSel -ne '__new' -and (-not $script:BSel -or @($script:Builds.Items | Where-Object { $_.id -eq $script:BSel }).Count -eq 0)) { $script:BSel = $script:Builds.Active }
    Rebuild-BuildList; Fill-BuildForm
    Show-BSub $(if ($script:BSubSel) { $script:BSubSel } else { 'list' })
}
$btnBNew.Add_Click({ $script:BSel = '__new'; Rebuild-BuildList; Fill-BuildForm; $txtBUrl.Text = 'https://github.com/larpcity/larp/releases'; $txtBName.Focus() })
$btnBBrowse.Add_Click({
        $d = New-Object Windows.Forms.FolderBrowserDialog; $d.Description = 'Escolha a pasta do port (a que contém bin\larp.exe)'
        if ($txtBDir.Text -and (Test-Path $txtBDir.Text)) { $d.SelectedPath = $txtBDir.Text }
        if ($d.ShowDialog() -eq 'OK') {
            $txtBDir.Text = $d.SelectedPath
            if (-not $txtBName.Text.Trim()) { $txtBName.Text = (Split-Path $d.SelectedPath -Leaf) }
            if (-not $txtBUrl.Text.Trim()) { $bt = Join-Path $d.SelectedPath 'BUILD.txt'; if (Test-Path $bt) { $m = Select-String -Path $bt -Pattern 'come only from (https://github\.com/\S+/releases)' | Select-Object -First 1; if ($m) { $txtBUrl.Text = $m.Matches[0].Groups[1].Value } } }
        }
    })
$btnBBrowseG.Add_Click({
        $d = New-Object Windows.Forms.FolderBrowserDialog; $d.Description = 'Escolha a pasta da build (a que contém game_scarlett_master.exe)'
        if ($txtBGame.Text -and (Test-Path $txtBGame.Text)) { $d.SelectedPath = $txtBGame.Text }
        if ($d.ShowDialog() -eq 'OK') { $txtBGame.Text = $d.SelectedPath }
    })
$txtBGame.Add_TextChanged({ Update-BuildInfo }); $txtBDir.Add_TextChanged({ Update-BuildInfo }); $txtBUrl.Add_TextChanged({ Update-BuildInfo })
$btnBSave.Add_Click({ Save-BuildForm })
$btnBTest.Add_Click({ Test-BuildLink })
$btnBDel.Add_Click({ Remove-BuildEntry })
$btnBUse.Add_Click({ Switch-Build $script:BSel })
$btnBOpen.Add_Click({ $d = $txtBDir.Text.Trim(); if ($d -and (Test-Path $d)) { Start-Process explorer.exe -ArgumentList ('"' + $d + '"') } })
$cmbBuild.Add_SelectedIndexChanged({ if ($script:inSync) { return }; $k = $cmbBuild.SelectedIndex; if ($k -ge 0) { Switch-Build @($script:Builds.Items)[$k].id } })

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
    $form.SuspendLayout()
    $scrFolder.Visible = ($name -eq 'folder'); $scrMain.Visible = ($name -eq 'main')
    $root.Cx = 530; $root.Vice = $false; $root.Print = $false; $root.PrintAlpha = $(if ($name -eq 'folder') { if ($script:Cfg.theme -eq 'dark') { 105 } else { 120 } } else { if ($script:Cfg.theme -eq 'dark') { 16 } else { 34 } }); $root.Invalidate()
    if ($name -eq 'folder') { $txtPath.Text = Get-GameDir; Update-FolderChecks $txtPath.Text; $btnFolderBack.Visible = ((-not $script:firstRun) -and (Test-Path (Join-Path (Get-GameDir) 'game_scarlett_master.exe'))) }
    if ($name -eq 'main') { $lblPath.Text = Get-GameDir; $lblBldVal.Text = Get-GameDir }
    $form.ResumeLayout($true); $form.Invalidate($true); $form.Update()
}

# ---------- eventos ----------
$btnBrowse.Add_Click({
        $d = New-Object Windows.Forms.FolderBrowserDialog; $d.Description = 'Escolha a pasta do jogo (a que contém game_scarlett_master.exe)'
        $cur = $txtPath.Text; if ($cur -and (Test-Path $cur)) { $d.SelectedPath = $cur }
        if ($d.ShowDialog() -eq 'OK') { $txtPath.Text = $d.SelectedPath; Update-FolderChecks $d.SelectedPath }
    })
$btnFolderBack.Add_Click({ Show-Screen 'main' })
$btnContinue.Add_Click({
        [IO.File]::WriteAllText($gameFile, $txtPath.Text, (New-Object Text.UTF8Encoding $false))
        try { $ae = Get-ActiveBuild; if ($ae) { $ae.game = $txtPath.Text; Write-Builds } } catch {}
        $script:HW = Get-Hardware
        if ($script:firstRun) { $script:firstRun = $false; Apply-Rec; [void](Save-All) }
        Update-RecTab; Show-Screen 'main'; Show-Tab 'rec'
    })
$btnChange.Add_Click({ Show-Screen 'folder' })
$btnDetect.Add_Click({ $script:PadTxt = $null; Do-Detect $false })
$btnApply.Add_Click({ Apply-Rec; Show-Msg 'Valores recomendados aplicados' })
$btnSave.Add_Click({ [void](Save-All) })
$btnPlay.Add_Click({ Do-Play }); $btnPlayTop.Add_Click({ Do-Play })
$chkBackup.Add_CheckedChanged({ $script:S.backup = $chkBackup.Checked })
$numBud.Add_ValueChanged({ if (-not $script:inSync) { $script:S.budget = [int]$numBud.Value; $script:S.bdef = $false; Sync-Basic; Set-Status } })
$chkBud.Add_CheckedChanged({ if (-not $script:inSync) { $script:S.bdef = $chkBud.Checked; Sync-Basic; Set-Status } })
$txtFilter.Add_TextChanged({ if ($script:S.sub -ne 'basic' -and $script:F10Items[$script:S.sub].Count -gt 0) { Layout-F10 $script:S.sub } })
$script:firstRun = $firstRun

$btnChkRe.Add_Click({ $script:PadTxt = $null; $script:CacheSync.GB = $null; [void](Update-Checks) })
$chkOnly.Add_CheckedChanged({ [void](Update-Checks) })
$btnChkCopy.Add_Click({
    try {
        $lines = @('Tommy Laucher - relatório de diagnóstico (' + (Get-Date -Format 'dd/MM/yyyy HH:mm') + ')', $lblChkSum.Text, '')
        foreach ($c in @($script:ChkView)) { $lines += ('[' + ([string]$c.L).ToUpper() + '] ' + $c.T) }
        [Windows.Forms.Clipboard]::SetText(($lines -join "`r`n"))
        $lblChkSum.Text = $lblChkSum.Text + '   ·   relatório copiado'
    } catch { [void][Windows.Forms.MessageBox]::Show('Não consegui copiar: ' + $_.Exception.Message, 'Tommy Laucher', 'OK', 'Warning') }
})
foreach ($k in @($chipBtns.Keys)) { $chipBtns[$k].Add_Click({ param($s, $e) Set-F10Chip ($s.AccessibleName -replace '^chip:', ''); Layout-F10 $script:S.sub }) }
$btnFRestore.Add_Click({ Restore-F10All })
# ======================= Inicio =======================
Update-RecTab
if ($ShotSub -eq 'src') { $script:BSubSel = 'src' }

Apply-Theme
Refresh-BuildCombo
try { Sync-Sessions } catch {}
$chkBackup.Checked = $S.backup
$S.sub = $(if ($ShotSub) { $ShotSub } else { 'img' })
Sync-All
if (-not $shot) {
    Start-CacheScan
    $script:cacheTimer = New-Object Windows.Forms.Timer; $script:cacheTimer.Interval = 1500
    $script:cacheTimer.Add_Tick({
            if ($script:CacheSync.At -gt $script:CacheShown) {
                $script:CacheShown = $script:CacheSync.At
                try { if ($script:S.tab -eq 'check') { [void](Update-Checks) } elseif ($script:S.tab -eq 'rec') { Update-Hero } } catch {}
            } })
    $script:cacheTimer.Start()
}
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
            if ($ShotScreen -eq 'load') { $b2 = New-Object Drawing.Bitmap(1060, 858); $pnlLoad.DrawToBitmap($b2, (New-Object Drawing.Rectangle(0, 0, 1060, 858))); $b2.Save($Screenshot); $form.Close(); return }
            if ($ShotScreen -eq 'update') { $b2 = New-Object Drawing.Bitmap(1060, 858); $pnlUpd.DrawToBitmap($b2, (New-Object Drawing.Rectangle(0, 0, 1060, 858))); $b2.Save($Screenshot); $form.Close(); return }
            $r = $form.Bounds
            $bmp = New-Object Drawing.Bitmap($r.Width, $r.Height)
            if ($env:LARP_SHOTREAL) { $form.TopMost = $true; $form.Activate(); [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 600; [Windows.Forms.Application]::DoEvents(); $gg = [Drawing.Graphics]::FromImage($bmp); $gg.CopyFromScreen($r.Location, [Drawing.Point]::Empty, $r.Size); $gg.Dispose() }
            else { $form.DrawToBitmap($bmp, (New-Object Drawing.Rectangle(0, 0, $r.Width, $r.Height))) }
            $bmp.Save($Screenshot)
            if ($script:F10Rows.img.Count) { ($script:F10Rows.img.GetEnumerator() | ForEach-Object { "$($_.Key)=[$($_.Value.Combo.Text)] items=$($_.Value.Combo.Items.Count)" }) | Set-Content ($Screenshot + '.txt') }
            $form.Close()
        })
        $script:tm.Start()
    })
}if ($env:LARP_SELFTEST) { . $env:LARP_SELFTEST; return }
try { [void]$form.ShowDialog() }
catch { [void][Windows.Forms.MessageBox]::Show($_.Exception.Message + "`r`n" + $_.ScriptStackTrace, 'Tommy Laucher - erro', 'OK', 'Error') }
