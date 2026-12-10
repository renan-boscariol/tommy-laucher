# Gera "Tommy Laucher.exe" na pasta do launcher a partir de tools\launcher-stub.cs.
# Usa o compilador C# que ja vem no Windows (.NET Framework 4); nao precisa instalar nada.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$csc = @("$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe", "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $csc) { throw 'csc.exe (.NET Framework 4) nao encontrado.' }
$ico = Join-Path $root 'assets\tommy-laucher.ico'
$out = Join-Path $root 'Tommy Laucher.exe'
$args2 = @('/nologo', '/target:winexe', '/optimize+', '/codepage:65001', "/out:$out", '/reference:System.dll', '/reference:System.Windows.Forms.dll')
if (Test-Path $ico) { $args2 += "/win32icon:$ico" }
$args2 += (Join-Path $PSScriptRoot 'launcher-stub.cs')
& $csc @args2
if ($LASTEXITCODE -ne 0) { throw "Falha ao compilar (codigo $LASTEXITCODE)." }
Write-Host "Gerado: $out"
