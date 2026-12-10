# Tommy Laucher (Linux) - nucleo sem interface grafica.
# Copyright (c) 2026 TOMMY-LAUCHER DEV - Licenca MIT (arquivo LICENSE)
"""Logica do launcher para Linux: builds, options.ini, hardware, verificacoes,
montagem do comando (Proton/Wine/nativo) e leitura do log. Sem dependencias externas."""
import glob
import hashlib
import json
import os
import posixpath
import re
import shlex
import shutil
import subprocess
import time

GAME_EXE = 'game_scarlett_master.exe'
DEFAULT_OPTIONS = {'frame_rate': '60', 'stream_budget': 'default', 'fsr_fg_version': 'default'}
DEFAULT_URL = 'https://github.com/larpcity/larp/releases'
PROBLEM_RE = re.compile(r'(?i:0x887A0005|device (lost|removed)|out of memory|panicked)|\sERROR\s')
FPS_RE = re.compile(r'in the world ([\d.]+) fps')


# ----------------------------------------------------------------- arquivos simples
def read_first_line(path):
    try:
        with open(path, encoding='utf-8-sig') as f:
            return f.readline().strip()
    except OSError:
        return ''


def read_json(path, default):
    try:
        with open(path, encoding='utf-8-sig') as f:
            return json.load(f)
    except (OSError, ValueError):
        return default


def write_json(path, data):
    tmp = path + '.tmp'
    with open(tmp, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
    os.replace(tmp, path)


# ----------------------------------------------------------------- builds.json
# Mesmo formato do launcher do Windows: {"active": id, "items": [{id,name,dir,url,log,game}]}
def read_builds(path, default_dir):
    d = read_json(path, None)
    items = []
    if isinstance(d, dict):
        for b in d.get('items') or []:
            if isinstance(b, dict) and b.get('id') and b.get('dir'):
                items.append({k: str(b.get(k) or '') for k in ('id', 'name', 'dir', 'url', 'log', 'game')})
    if not items:
        items = [{'id': 'principal', 'name': 'Larp principal', 'dir': default_dir, 'url': DEFAULT_URL, 'log': '',
                  'game': read_first_line(os.path.join(default_dir, 'game-dir.txt')) if default_dir else ''}]
        return {'active': 'principal', 'items': items}
    act = str(d.get('active') or '')
    if act not in [i['id'] for i in items]:
        act = items[0]['id']
    return {'active': act, 'items': items}


def write_builds(path, builds):
    write_json(path, builds)


def active_build(builds):
    for b in builds['items']:
        if b['id'] == builds['active']:
            return b
    return builds['items'][0]


# ----------------------------------------------------------------- options.ini
def parse_options(text):
    o = dict(DEFAULT_OPTIONS)
    for line in text.splitlines():
        t = re.sub(r'[;#].*$', '', line).strip()
        if not t or '=' not in t:
            continue
        k, v = (x.strip().lower() for x in t.split('=', 1))
        if k in o:
            o[k] = v
    return o


def read_options(path):
    try:
        with open(path, encoding='utf-8-sig') as f:
            return parse_options(f.read())
    except OSError:
        return dict(DEFAULT_OPTIONS)


def validate_options(o):
    """Lista de mensagens de erro (vazia se estiver tudo certo)."""
    e = []
    if o['frame_rate'] not in ('30', '40', '60'):
        e.append('frame_rate deve ser 30, 40 ou 60')
    if not re.fullmatch(r'default|[1-9][0-9]{0,6}', o['stream_budget']):
        e.append('stream_budget deve ser default ou um numero em MB')
    if not re.fullmatch(r'default|[0-9]+(\.[0-9]+){0,2}', o['fsr_fg_version']):
        e.append('fsr_fg_version deve ser default ou uma versao (ex.: 3.1)')
    return e


def write_options(path, fps, budget, fg):
    """Grava so as tres chaves conhecidas, preservando o resto do arquivo. Faz backup .bak."""
    txt = ''
    if os.path.exists(path):
        with open(path, encoding='utf-8-sig', newline='') as f:
            txt = f.read()
        shutil.copy2(path, path + '.bak')
    nl = '\r\n' if '\r\n' in txt else '\n'
    for k, v in (('frame_rate', fps), ('stream_budget', budget), ('fsr_fg_version', fg)):
        pat = re.compile(r'(?m)^[ \t]*' + k + r'[ \t]*=[^\r\n]*')
        if pat.search(txt):
            txt = pat.sub(lambda m: '%s = %s' % (k, v), txt, count=1)
        else:
            txt = (txt.rstrip('\r\n') + nl if txt.strip() else '') + '%s = %s%s' % (k, v, nl)
    with open(path, 'w', encoding='utf-8', newline='') as f:
        f.write(txt)


# ----------------------------------------------------------------- hardware
def _run(cmd, timeout=4):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout).stdout
    except (OSError, subprocess.SubprocessError):
        return ''


def _read(path):
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return ''


def vendor_of(name):
    if re.search(r'AMD|Radeon|ATI', name):
        return 'AMD'
    if re.search(r'NVIDIA|GeForce|RTX|GTX', name):
        return 'NVIDIA'
    if re.search(r'Intel|Arc', name):
        return 'Intel'
    return 'Outro'


def detect_gpus():
    """Lista de GPUs: {name, vendor, vram_gb, driver}. Usa /sys, lspci e nvidia-smi quando existirem."""
    gpus = []
    lspci = _run(['lspci', '-mm'])
    names = {}
    for line in lspci.splitlines():
        try:
            parts = shlex.split(line)
        except ValueError:
            continue
        if len(parts) >= 4 and re.search(r'VGA|3D|Display', parts[1]):
            names[parts[0]] = (parts[3] if parts[3] else parts[2]).strip()
    for card in sorted(glob.glob('/sys/class/drm/card[0-9]'), key=str):
        dev = os.path.join(card, 'device')
        vid = _read(os.path.join(dev, 'vendor'))
        if not vid:
            continue
        slot = os.path.basename(os.path.realpath(dev))
        short = slot.split(':', 1)[1] if slot.count(':') == 2 else slot
        name = names.get(short) or names.get(slot) or _read(os.path.join(dev, 'label')) or 'GPU ' + vid
        vram = 0.0
        raw = _read(os.path.join(dev, 'mem_info_vram_total'))
        if raw.isdigit():
            vram = int(raw) / 1024 ** 3
        driver = os.path.basename(os.path.realpath(os.path.join(dev, 'driver'))) if os.path.exists(os.path.join(dev, 'driver')) else ''
        v = {'0x1002': 'AMD', '0x10de': 'NVIDIA', '0x8086': 'Intel'}.get(vid, vendor_of(name))
        gpus.append({'name': name, 'vendor': v, 'vram_gb': round(vram, 1), 'driver': driver})
    smi = _run(['nvidia-smi', '--query-gpu=name,memory.total,driver_version', '--format=csv,noheader,nounits'])
    for line in smi.splitlines():
        p = [x.strip() for x in line.split(',')]
        if len(p) == 3 and p[1].replace('.', '').isdigit():
            hit = next((g for g in gpus if g['vendor'] == 'NVIDIA' and g['vram_gb'] == 0), None)
            if hit is None:
                hit = {'name': p[0], 'vendor': 'NVIDIA', 'vram_gb': 0.0, 'driver': ''}
                gpus.append(hit)
            hit.update(name=p[0], vram_gb=round(float(p[1]) / 1024, 1), driver='nvidia ' + p[2])
    return gpus


def get_hardware(path_for_disk):
    gpus = [g for g in detect_gpus() if not re.search(r'Basic|Virtual|llvmpipe', g['name'])]
    best = max(gpus, key=lambda g: g['vram_gb'], default=None)
    hw = {'gpu': 'desconhecida', 'vendor': 'Outro', 'vram_gb': 0.0, 'driver': '', 'ram_gb': 0, 'cpu': '',
          'cores': os.cpu_count() or 0, 'free_gb': 0}
    if best:
        hw.update(gpu=best['name'], vendor=best['vendor'], vram_gb=best['vram_gb'], driver=best['driver'])
    m = re.search(r'MemTotal:\s+(\d+) kB', _read('/proc/meminfo'))
    if m:
        hw['ram_gb'] = round(int(m.group(1)) / 1024 ** 2)
    m = re.search(r'model name\s*:\s*(.+)', _read('/proc/cpuinfo'))
    if m:
        hw['cpu'] = re.sub(r'\s+', ' ', m.group(1)).strip()
    try:
        hw['free_gb'] = round(shutil.disk_usage(path_for_disk).free / 1024 ** 3)
    except OSError:
        pass
    return hw


def detect_gamepad():
    txt = _read('/proc/bus/input/devices')
    names = re.findall(r'N: Name="([^"]*(?:Xbox|Controller|Gamepad|DualSense|DualShock|Pro Controller)[^"]*)"', txt, re.I)
    return names[0] if names else ''


def recommendation(hw):
    v = hw['vram_gb']
    r = {'mode': 'S', 'fps': 30, 'budget': 3500, 'tier': ''}
    if v <= 6.5:
        r.update(fps=30, budget=1800, tier='Entrada - ate 6 GB')
    elif v <= 8.5:
        r.update(fps=30, budget=2200, tier='Entrada - 8 GB')
    elif v <= 12.5:
        r.update(tier='Intermediaria - 10 a 12 GB')
    elif v <= 16.5:
        r.update(mode='X', fps=60, budget=6500, tier='Alta - 16 GB')
    else:
        r.update(mode='X', fps=60, budget=10000, tier='Ultra - 20 GB ou mais')
    return r


def budget_for_vram(v):
    return 2200 if v <= 8 else 3500 if v <= 12 else 6500 if v <= 16 else 10000


# ----------------------------------------------------------------- execucao do jogo
def find_runners():
    """Procura Proton (Steam/GE) e Wine. Retorna lista de {kind, path, label}."""
    out = []
    home = os.path.expanduser('~')
    roots = [home + '/.steam/steam', home + '/.local/share/Steam', home + '/.var/app/com.valvesoftware.Steam/.local/share/Steam']
    seen = set()
    for r in roots:
        real = os.path.realpath(r)
        if real in seen or not os.path.isdir(real):
            continue
        seen.add(real)
        pats = [real + '/compatibilitytools.d/*/proton', real + '/steamapps/common/Proton*/proton']
        for pat in pats:
            for p in sorted(glob.glob(pat), reverse=True):
                out.append({'kind': 'proton', 'path': p, 'steam': real, 'label': 'Proton: ' + os.path.basename(os.path.dirname(p))})
    w = shutil.which('wine') or shutil.which('wine64')
    if w:
        out.append({'kind': 'wine', 'path': w, 'steam': '', 'label': 'Wine: ' + w})
    return out


def to_win_path(p):
    """/home/u/x -> Z:\\home\\u\\x (como o Wine/Proton enxergam o disco do Linux)."""
    return 'Z:' + p.replace('/', '\\')


def parse_user_env(text):
    """NAME=valor; '#' ou ';' abre comentario; valor vazio remove a variavel (None)."""
    out = []
    for line in text.splitlines():
        t = line.strip()
        if not t or t[0] in '#;':
            continue
        m = re.fullmatch(r'([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)', t)
        if not m:
            continue
        v = m.group(2)
        if len(v) >= 2 and v[0] == v[-1] and v[0] in '"\'':
            v = v[1:-1]
        out.append((m.group(1), v or None))
    return out


def build_launch_plan(root, game_dir, opts, mode, runner, cfg, base_env):
    """Monta (cmd, env, cwd, log) sem tocar no disco. runner = item de find_runners() ou {'kind':'native'}.
    Em Wine/Proton os caminhos entregues ao jogo viram Z:\\... (o larp.exe e um programa Windows)."""
    kind = runner['kind']
    conv = to_win_path if kind in ('wine', 'proton') else (lambda p: p)
    env = {k: v for k, v in base_env.items() if not k.startswith('LARP_')}
    env.update({
        'LARP_CACHE_DIR': conv(root + '/cache'), 'LARP_DATA_DIR': conv(root + '/data'),
        'LARP_FRAME_RATE': opts['frame_rate'],
        'LARP_DLSS_PATH': conv(root + '/bin/dlss'), 'LARP_FSR_PATH': conv(root + '/bin/fsr'),
        'LARP_DS_TRIGGERS': '1', 'LARP_PROMPTS': 'auto', 'LARP_TRAINER': '1',
    })
    if opts['fsr_fg_version'] != 'default':
        env['LARP_FSR_FG_VERSION'] = opts['fsr_fg_version']
    user = os.path.join(root, 'user.env')
    if os.path.isfile(user):
        try:
            with open(user, encoding='utf-8-sig') as f:
                for k, v in parse_user_env(f.read()):
                    if v is None:
                        env.pop(k, None)
                    else:
                        env[k] = v
        except OSError:
            pass
    args = ['run', conv(game_dir + '/' + GAME_EXE), '--execute']
    if mode == 'S':
        args += ['--console', 'series-s']
    if opts['stream_budget'] != 'default':
        args += ['--stream-budget', opts['stream_budget']]
    args += ['--', '-skipToIIS']
    prefix = cfg.get('prefix') or os.path.expanduser('~/.local/share/tommy-laucher/prefix')
    if kind == 'proton':
        env['STEAM_COMPAT_DATA_PATH'] = prefix
        env['STEAM_COMPAT_CLIENT_INSTALL_PATH'] = runner.get('steam') or os.path.expanduser('~/.steam/steam')
        cmd = [runner['path'], 'run', root + '/bin/larp.exe'] + args
    elif kind == 'wine':
        env['WINEPREFIX'] = prefix
        cmd = [runner['path'], root + '/bin/larp.exe'] + args
    else:
        cmd = [root + '/bin/larp'] + args
    if cfg.get('gamemode') and shutil.which('gamemoderun'):
        cmd = ['gamemoderun'] + cmd
    return {'cmd': cmd, 'env': env, 'cwd': root, 'log': root + '/logs/play.log', 'prefix': prefix, 'kind': kind}


def pick_runner(cfg, runners):
    """Escolhe o executor: o salvo em launcher.json, senao o primeiro encontrado, senao o larp nativo."""
    want = cfg.get('runner_path') or ''
    for r in runners:
        if r['path'] == want:
            return r
    if want and os.path.exists(want):
        return {'kind': 'proton' if os.path.basename(want) == 'proton' else 'wine', 'path': want, 'steam': '', 'label': want}
    return runners[0] if runners else None


def is_game_running():
    me = os.getpid()
    for p in glob.glob('/proc/[0-9]*/cmdline'):
        try:
            if int(p.split('/')[2]) == me:
                continue
            with open(p, 'rb') as f:
                c = f.read().replace(b'\0', b' ').lower()
        except (OSError, ValueError):
            continue
        if b'larp.exe' in c and b'tommy' not in c:
            return True
        if c.startswith(b'larp ') or c.startswith(b'/') and c.split(b' ')[0].endswith(b'/bin/larp'):
            return True
    return False


# ----------------------------------------------------------------- saves, cache, log
def find_saves(root):
    for dp, dns, _ in os.walk(os.path.join(root, 'data')):
        if 'saves' in dns:
            return os.path.join(dp, 'saves')
    return None


def backup_saves(root, launcher_dir, keep=5):
    s = find_saves(root)
    if not s or not any(files for _, _, files in os.walk(s)):
        return None
    bk = os.path.join(launcher_dir, 'backups')
    os.makedirs(bk, exist_ok=True)
    dest = os.path.join(bk, 'saves-' + time.strftime('%Y%m%d-%H%M%S'))
    shutil.copytree(s, dest)
    old = sorted(d for d in os.listdir(bk) if d.startswith('saves-'))[:-keep]
    for d in old:
        shutil.rmtree(os.path.join(bk, d), ignore_errors=True)
    return dest


def dir_size_gb(path):
    t = 0
    for dp, _, fs in os.walk(path):
        for f in fs:
            try:
                t += os.path.getsize(os.path.join(dp, f))
            except OSError:
                pass
    return t / 1024 ** 3


def sha256_of(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    return h.hexdigest()


def analyze_log(text):
    """(fps medio no mundo mais recente ou None, lista de problemas unicos)."""
    fps = FPS_RE.findall(text)
    bad = sorted({m.group(0).strip().lower() for m in PROBLEM_RE.finditer(text)})
    return (float(fps[-1]) if fps else None), bad


def read_log(path, max_bytes=8 * 1024 * 1024):
    try:
        with open(path, 'rb') as f:
            f.seek(0, os.SEEK_END)
            size = f.tell()
            f.seek(max(0, size - max_bytes))
            return f.read().decode('utf-8', 'replace')
    except OSError:
        return ''


# ----------------------------------------------------------------- verificacoes
def run_checks(root, hw, runner, game_dir):
    """Lista de (nivel, texto, grupo). nivel: ok | warn | err | info."""
    r = []

    def add(level, text, group):
        r.append((level, text, group))

    exe = os.path.join(game_dir, GAME_EXE) if game_dir else ''
    if not game_dir:
        add('err', 'Pasta do jogo nao definida', 'Jogo')
    elif os.path.isfile(exe):
        add('ok', GAME_EXE + ' encontrado', 'Jogo')
        miss = [x for x in ('levels.rpf', 'audio.rpf', 'packs.rpf', 'data.rpf') if not os.path.isfile(os.path.join(game_dir, x))]
        add('err' if miss else 'ok', ('Arquivos do jogo faltando: ' + ', '.join(miss)) if miss else 'Arquivos .rpf principais presentes', 'Jogo')
    else:
        add('err', GAME_EXE + ' nao esta na pasta do jogo', 'Jogo')

    larp = os.path.join(root, 'bin', 'larp.exe')
    if os.path.isfile(larp):
        exp = None
        b = os.path.join(root, 'BUILD.txt')
        if os.path.isfile(b):
            m = re.search(r'larp\.exe SHA-256:\s*([0-9A-Fa-f]{64})', read_log(b))
            exp = m.group(1).lower() if m else None
        if exp:
            add('ok' if sha256_of(larp) == exp else 'warn',
                'larp.exe confere com o SHA-256 do BUILD.txt' if sha256_of(larp) == exp else 'SHA-256 do larp.exe difere do BUILD.txt', 'Jogo')
        else:
            add('ok', 'bin/larp.exe encontrado', 'Jogo')
    else:
        add('err', 'bin/larp.exe nao encontrado no port', 'Jogo')
    for sub, nm in (('fsr', 'FSR/frame generation'), ('dlss', 'DLSS')):
        add('ok' if os.path.isdir(os.path.join(root, 'bin', sub)) else 'info',
            'bin/%s presente (%s)' % (sub, nm) if os.path.isdir(os.path.join(root, 'bin', sub)) else 'bin/%s ausente (%s indisponivel)' % (sub, nm), 'Jogo')
    if is_game_running():
        add('warn', 'O jogo ja esta aberto', 'Sessao')

    if runner is None:
        add('err', 'Nenhum Proton ou Wine encontrado. Instale o Proton-GE (ou Wine) e escolha em Executor.', 'Executor')
    else:
        add('ok', 'Executor: ' + runner['label'], 'Executor')
        if runner['kind'] == 'wine':
            add('info', 'Wine puro precisa de vkd3d-proton no prefixo para D3D12; Proton-GE ja traz.', 'Executor')
    if not (_run(['vulkaninfo', '--summary'], 6) or glob.glob('/usr/lib*/libvulkan.so*') or glob.glob('/usr/lib/*/libvulkan.so*')):
        add('warn', 'Vulkan nao encontrado (instale os drivers Vulkan da sua GPU)', 'Executor')

    add('info', 'GPU: %s (%s), VRAM %s GB%s' % (hw['gpu'], hw['vendor'], hw['vram_gb'] or '?', ', driver ' + hw['driver'] if hw['driver'] else ''), 'Hardware')
    add('ok' if hw['ram_gb'] >= 16 else 'warn', 'RAM: %s GB%s' % (hw['ram_gb'], '' if hw['ram_gb'] >= 16 else ' (recomendado 16 GB ou mais)'), 'Hardware')
    add('info', 'CPU: %s (%s threads)' % (hw['cpu'] or '?', hw['cores']), 'Hardware')
    add('ok' if hw['free_gb'] >= 20 else 'warn', 'Espaco livre: %s GB%s' % (hw['free_gb'], '' if hw['free_gb'] >= 20 else ' (cache e saves precisam de espaco)'), 'Hardware')
    pad = detect_gamepad()
    add('ok' if pad else 'info', ('Controle: ' + pad) if pad else 'Nenhum controle detectado', 'Hardware')

    opts = read_options(os.path.join(root, 'options.ini'))
    for e in validate_options(opts):
        add('err', 'options.ini: ' + e, 'Opcoes')
    v = hw['vram_gb']
    if v and opts['stream_budget'].isdigit():
        rec, cur = budget_for_vram(v), int(opts['stream_budget'])
        if cur > rec:
            add('warn', 'stream_budget %d acima do recomendado (%d) para %s GB: risco de crash por falta de VRAM' % (cur, rec, v), 'Opcoes')
        elif cur < rec * 0.6:
            add('warn', 'stream_budget %d bem abaixo do recomendado (%d): texturas borradas' % (cur, rec), 'Opcoes')
        else:
            add('ok', 'stream_budget coerente com %s GB de VRAM' % v, 'Opcoes')
    elif v and opts['stream_budget'] == 'default':
        add('warn', 'stream_budget em default; para %s GB de VRAM o guia sugere %d' % (v, budget_for_vram(v)), 'Opcoes')

    s = find_saves(root)
    add('ok' if s else 'info', 'Save encontrado' if s else 'Nenhum save (jogo novo)', 'Sessao')
    cache = os.path.join(root, 'cache')
    if os.path.isdir(cache):
        add('info', 'Cache de shaders presente (use "Medir cache" para o tamanho)', 'Sessao')
    else:
        add('warn', 'Sem cache: a primeira abertura vai compilar shaders (pode levar de 30 a 60 min)', 'Sessao')
    logt = read_log(os.path.join(root, 'logs', 'play.log'))
    if logt:
        fps, bad = analyze_log(logt)
        add('warn' if bad else 'ok', ('Log da ultima sessao cita: ' + ', '.join(bad)) if bad else 'Log da ultima sessao sem crash/device lost', 'Sessao')
        if fps:
            add('info', 'Ultimo fps medio dentro do mundo: %s' % fps, 'Sessao')
    else:
        add('info', 'Sem log anterior', 'Sessao')
    return r
