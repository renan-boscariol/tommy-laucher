// Tommy Laucher.exe: iniciador pequeno. Abre o launcher-gui.ps1 que fica ao lado dele,
// sem janela de console, e avisa se o launcher fechar com erro logo ao abrir.
// O programa em si continua sendo o script (texto, editavel). Compile com tools\build-exe.cmd.
using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Text;
using System.Windows.Forms;

[assembly: AssemblyTitle("Tommy Laucher")]
[assembly: AssemblyProduct("Tommy Laucher")]
[assembly: AssemblyCompany("TOMMY-LAUCHER DEV")]
[assembly: AssemblyCopyright("Copyright (c) 2026 TOMMY-LAUCHER DEV")]
[assembly: AssemblyDescription("Iniciador do Tommy Laucher")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]

static class Program
{
    [STAThread]
    static int Main(string[] args)
    {
        string dir = AppDomain.CurrentDomain.BaseDirectory;
        string script = Path.Combine(dir, "launcher-gui.ps1");
        if (!File.Exists(script))
        {
            MessageBox.Show("Não encontrei o launcher-gui.ps1 ao lado deste executável:\r\n" + dir +
                "\r\n\r\nMantenha o .exe na mesma pasta dos arquivos do Tommy Laucher.",
                "Tommy Laucher", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            return 1;
        }

        string ps = Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe");
        if (!File.Exists(ps)) ps = "powershell.exe";

        var sb = new StringBuilder("-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File \"" + script + "\"");
        foreach (string a in args) sb.Append(" \"").Append(a.Replace("\"", "\\\"")).Append('"');

        var psi = new ProcessStartInfo(ps, sb.ToString());
        psi.UseShellExecute = false;
        psi.CreateNoWindow = true;
        psi.WorkingDirectory = dir;

        try
        {
            using (Process p = Process.Start(psi))
            {
                // se o launcher abrir normalmente, ele continua rodando e este iniciador termina
                if (p.WaitForExit(6000) && p.ExitCode != 0)
                {
                    MessageBox.Show("O Tommy Laucher fechou com erro ao abrir (código " + p.ExitCode + ").\r\n\r\n" +
                        "Abra o JOGAR-console.cmd para ver os detalhes.",
                        "Tommy Laucher", MessageBoxButtons.OK, MessageBoxIcon.Error);
                    return p.ExitCode;
                }
            }
        }
        catch (Exception ex)
        {
            MessageBox.Show("Não consegui iniciar o PowerShell:\r\n" + ex.Message,
                "Tommy Laucher", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
        return 0;
    }
}
