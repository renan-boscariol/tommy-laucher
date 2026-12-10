# Launcher com verificacoes antes de abrir o jogo (LarpCity AMD).
# Tommy Laucher - Copyright (c) 2026 TOMMY-LAUCHER DEV - Licenca MIT (arquivo LICENSE)
# Uso: JOGAR.cmd            -> verifica, faz backup do save e pergunta Series S / X
#      JOGAR.cmd -CheckOnly -> so verifica, nao abre o jogo
param([switch]$CheckOnly, [ValidateSet('ask','S','X')][string]$Mode = 'ask', [switch]$NoBackup)
$ErrorActionPreference = 'Continue'
$lxDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$here = (Get-Content (Join-Path $lxDir 'larp-dir.txt') -TotalCount 1).Trim()
$script:erros = 0; $script:avisos = 0

function Ok($t)   { Write-Host "  [ OK ] $t" -ForegroundColor Green }
function Aviso($t){ Write-Host "  [AVISO] $t" -ForegroundColor Yellow; $script:avisos++ }
function Erro($t) { Write-Host "  [ERRO] $t" -ForegroundColor Red; $script:erros++ }
function Info($t) { Write-Host "  [ .. ] $t" -ForegroundColor Gray }
function Titulo($t){ Write-Host ""; Write-Host "== $t" -ForegroundColor Cyan }

Write-Host ""
$build = Join-Path $here 'BUILD.txt'
$versao = if (Test-Path $build) { (Get-Content $build -TotalCount 1).Trim() } else { 'versao desconhecida' }
Write-Host "LARP LAUNCHER - $versao" -ForegroundColor White

# ---------- 1. Jogo ----------
Titulo 'Jogo'
$gameFile = Join-Path $here 'game-dir.txt'
$gameDir = $null
if (-not (Test-Path $gameFile)) { Erro 'game-dir.txt nao existe. Rode configure.cmd.' }
else {
    $gameDir = (Get-Content $gameFile -TotalCount 1).Trim()
    $exe = Join-Path $gameDir 'game_scarlett_master.exe'
    if (Test-Path $exe) { Ok "game_scarlett_master.exe encontrado em $gameDir" }
    else { Erro "game_scarlett_master.exe nao esta em $gameDir" }
    $rpf = @('levels.rpf','audio.rpf','packs.rpf','data.rpf') | Where-Object { -not (Test-Path (Join-Path $gameDir $_)) }
    if ($rpf) { Erro ("Arquivos do jogo faltando: " + ($rpf -join ', ')) } else { Ok 'Arquivos .rpf principais presentes' }
}

# ---------- 2. Larp ----------
Titulo 'Larp'
$larp = Join-Path $here 'bin\larp.exe'
if (-not (Test-Path $larp)) { Erro 'bin\larp.exe nao encontrado' }
else {
    $hash = (Get-FileHash $larp -Algorithm SHA256).Hash
    $esperado = $null
    if (Test-Path $build) { $m = Select-String -Path $build -Pattern 'larp\.exe SHA-256:\s*([0-9A-Fa-f]{64})'; if ($m) { $esperado = $m.Matches[0].Groups[1].Value } }
    if ($esperado) { if ($hash -eq $esperado) { Ok 'larp.exe confere com o SHA-256 do BUILD.txt' } else { Aviso 'SHA-256 do larp.exe difere do BUILD.txt (o BUILD.txt pode ser de outro pacote)' } }
    else { Info "SHA-256 do larp.exe: $hash (BUILD.txt nao traz hash)" }
}
if (Test-Path (Join-Path $here 'bin\fsr\amd_fidelityfx_upscaler_dx12.dll')) { Ok 'bin\fsr presente (FSR e frame generation)' } else { Erro 'bin\fsr faltando: use o pacote FULL' }
if (Test-Path (Join-Path $here 'bin\D3D12\D3D12Core.dll')) { Ok 'bin\D3D12 presente' } else { Aviso 'bin\D3D12 faltando' }
if (Get-Process larp -ErrorAction SilentlyContinue) { Erro 'O jogo ja esta aberto (larp.exe rodando). Feche antes de abrir outro.' } else { Ok 'Nenhuma instancia aberta' }

# ---------- 3. Hardware ----------
Titulo 'Hardware'
$vramGB = $null
$gpu = Get-CimInstance Win32_VideoController | Where-Object { $_.Name -match 'AMD|Radeon|NVIDIA|GeForce|Intel' } | Select-Object -First 1
if ($gpu) {
    Info "GPU: $($gpu.Name), driver $($gpu.DriverVersion)"
    try {
        $k = Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}' -ErrorAction Stop |
            ForEach-Object { Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue } | Where-Object { $_.DriverDesc -eq $gpu.Name -and $_.'HardwareInformation.qwMemorySize' } | Select-Object -First 1
        if ($k) { $vramGB = [math]::Round([uint64]$k.'HardwareInformation.qwMemorySize' / 1GB) }
    } catch {}
    if ($vramGB) { Info "VRAM: $vramGB GB" } else { Info 'VRAM: nao foi possivel ler' }
    if ($gpu.Name -notmatch 'AMD|Radeon') { Aviso 'Esta e a build AMD, mas a GPU principal nao parece AMD' } else { Ok 'GPU AMD (build AMD correta)' }
}
$ram = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
if ($ram -ge 16) { Ok "RAM: $ram GB" } else { Aviso "RAM: $ram GB (recomendado 16 GB ou mais)" }
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
Info "CPU: $($cpu.Name.Trim()) ($($cpu.NumberOfCores) nucleos)"
$drv = (Get-Item $here).PSDrive
$livreGB = [math]::Round($drv.Free / 1GB)
if ($livreGB -ge 20) { Ok "Espaco livre em $($drv.Name): $livreGB GB" } else { Aviso "Pouco espaco livre em $($drv.Name): $livreGB GB (cache e saves precisam de espaco)" }

# ---------- 4. options.ini ----------
Titulo 'options.ini'
$ini = Join-Path $here 'options.ini'
$opt = @{}
if (Test-Path $ini) {
    foreach ($line in Get-Content $ini) {
        $t = ($line -replace '[;#].*$', '').Trim(); if (-not $t) { continue }
        $kv = $t -split '=', 2; if ($kv.Count -eq 2) { $opt[$kv[0].Trim().ToLower()] = $kv[1].Trim().ToLower() }
    }
    Info ("frame_rate = {0}, stream_budget = {1}, fsr_fg_version = {2}" -f $opt['frame_rate'], $opt['stream_budget'], $opt['fsr_fg_version'])
    if ($opt['frame_rate'] -notin '30','40','60') { Erro 'frame_rate deve ser 30, 40 ou 60' }
    if ($opt['stream_budget'] -notmatch '^(default|[1-9][0-9]{0,6})$') { Erro 'stream_budget deve ser default ou um numero em MB' }
    if ($vramGB -and $opt['stream_budget'] -match '^\d+$') {
        $rec = if ($vramGB -le 8) { 2200 } elseif ($vramGB -le 12) { 3500 } elseif ($vramGB -le 16) { 6500 } else { 10000 }
        $atual = [int]$opt['stream_budget']
        if ($atual -gt $rec) { Aviso "stream_budget $atual esta acima do recomendado ($rec) para $vramGB GB de VRAM: risco de crash por falta de VRAM" }
        elseif ($atual -lt ($rec * 0.6)) { Aviso "stream_budget $atual esta bem abaixo do recomendado ($rec): texturas podem ficar borradas" }
        else { Ok "stream_budget coerente com $vramGB GB de VRAM (recomendado ~$rec)" }
    } elseif ($vramGB -and $opt['stream_budget'] -eq 'default') {
        $rec = if ($vramGB -le 8) { 2200 } elseif ($vramGB -le 12) { 3500 } elseif ($vramGB -le 16) { 6500 } else { 10000 }
        Aviso "stream_budget esta em default; para $vramGB GB de VRAM o guia sugere $rec"
    }
} else { Aviso 'options.ini nao encontrado (valores padrao)' }

# ---------- 5. Saves e cache ----------
Titulo 'Saves e cache'
$dataDir = Join-Path $here 'data'
$saves = Get-ChildItem $dataDir -Recurse -Directory -Filter 'saves' -ErrorAction SilentlyContinue | Select-Object -First 1
if ($saves) {
    $arqs = Get-ChildItem $saves.FullName -Recurse -File
    $nSarc = @($arqs | Where-Object { $_.FullName -match 'SARC\d+~' } | ForEach-Object { ($_.FullName -split 'SARC')[1].Split('~')[0] } | Sort-Object -Unique).Count
    $kb = [math]::Round(($arqs | Measure-Object Length -Sum).Sum / 1KB)
    if ($nSarc -gt 0) { Ok "Save encontrado: $nSarc slot(s) de jogo, $kb KB" } else { Aviso "Pasta de saves existe ($kb KB), mas sem slots de jogo (SARC): pode ser um perfil novo" }
    if ($arqs) { Info ("Ultima alteracao: " + ($arqs | Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime.ToString('dd/MM/yyyy HH:mm')) }
    if (-not $NoBackup -and -not $CheckOnly -and $arqs) {
        $bk = Join-Path $lxDir 'backups'; New-Item -ItemType Directory -Force $bk | Out-Null
        $dest = Join-Path $bk ('saves-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
        Copy-Item $saves.FullName $dest -Recurse -Force
        Ok "Backup do save criado em backups\$(Split-Path -Leaf $dest)"
        Get-ChildItem $bk -Directory -Filter 'saves-*' | Sort-Object Name -Descending | Select-Object -Skip 5 | Remove-Item -Recurse -Force
    }
} else { Aviso 'Nenhum save em data\ (jogo novo)' }
$cache = Join-Path $here 'cache'
if (Test-Path $cache) {
    $cgb = [math]::Round((Get-ChildItem $cache -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum / 1GB, 2)
    if ($cgb -lt 0.3) { Aviso "Cache de shaders pequeno ($cgb GB): a primeira abertura pode demorar muito" } else { Ok "Cache de shaders: $cgb GB" }
} else { Aviso 'Sem cache: a primeira abertura vai construir os shaders (30 a 60 min)' }

# ---------- 6. Ultima sessao ----------
Titulo 'Ultima sessao'
$log = Join-Path $here 'logs\play.log'
if (Test-Path $log) {
    $txt = Get-Content $log -Raw
    $problemas = [regex]::Matches($txt, '(?i:0x887A0005|device (lost|removed)|out of memory|panicked)|\sERROR\s')
    if ($problemas.Count -gt 0) { Aviso ("Log da ultima sessao cita problemas (" + (($problemas | ForEach-Object { $_.Value.ToLower() } | Sort-Object -Unique) -join ', ') + "). Veja logs\play.log") }
    else { Ok 'Log da ultima sessao sem crash/device lost' }
    $fps = [regex]::Matches($txt, 'in the world ([\d\.]+) fps') | Select-Object -Last 1
    if ($fps) { Info ("Ultimo fps medio dentro do mundo: " + $fps.Groups[1].Value) }
} else { Info 'Sem log anterior' }

# ---------- Resumo ----------
Write-Host ""
Write-Host ("Resumo: {0} erro(s), {1} aviso(s)" -f $script:erros, $script:avisos) -ForegroundColor $(if ($script:erros) { 'Red' } elseif ($script:avisos) { 'Yellow' } else { 'Green' })
if ($CheckOnly) { exit 0 }
if ($script:erros -gt 0) { Write-Host 'Corrija os erros acima antes de abrir o jogo.' -ForegroundColor Red; exit 1 }

# ---------- Abrir ----------
$padrao = if ($vramGB -and $vramGB -gt 16) { 'X' } else { 'S' }
if ($Mode -eq 'ask') {
    $r = Read-Host "Abrir como Series S ou Series X? [S/X] (Enter = $padrao, recomendado para sua VRAM)"
    $Mode = if ($r -match '^[sSxX]$') { $r.ToUpper() } else { $padrao }
}
Write-Host "Abrindo como Xbox Series $Mode..." -ForegroundColor Cyan
$launch = Join-Path $here 'bin\launch.ps1'
if ($Mode -eq 'S') { & $launch -SeriesS } else { & $launch }
