#!/usr/bin/env python3
# Tommy Laucher (Linux) - interface Tkinter.
# Copyright (c) 2026 TOMMY-LAUCHER DEV - Licenca MIT (arquivo LICENSE)
"""Janela do launcher para Linux. Precisa so de Python 3.8+ com Tkinter (python3-tk).
Os dados do launcher ficam em ~/.config/tommy-laucher (launcher.json, builds.json, backups/)."""
import os
import subprocess
import sys
import threading
import time
import tkinter as tk
from tkinter import filedialog, messagebox, ttk

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tommy_core as core  # noqa: E402

CFG_DIR = os.path.join(os.environ.get('XDG_CONFIG_HOME') or os.path.expanduser('~/.config'), 'tommy-laucher')
CFG_PATH = os.path.join(CFG_DIR, 'launcher.json')
BUILDS_PATH = os.path.join(CFG_DIR, 'builds.json')
PAL = dict(win='#052b2f', side='#042126', card='#073a40', bd='#14707a', ctl='#0a454d', tx='#fff6ee', tx2='#c2ebe5',
           acc='#ff4fa3', accfg='#2a0418', hover='#0d5560', ok='#7ff0dd', warn='#ffd166', err='#ff6b6b')
LEVEL_TAG = {'ok': ('[ OK ]', 'ok'), 'warn': ('[AVISO]', 'warn'), 'err': ('[ERRO]', 'err'), 'info': ('[ .. ]', 'info')}


class App(tk.Tk):
    def __init__(self, port_arg=None):
        super().__init__()
        self.title('Tommy Laucher')
        self.geometry('900x620')
        self.minsize(820, 560)
        os.makedirs(CFG_DIR, exist_ok=True)
        self.cfg = core.read_json(CFG_PATH, {})
        if not isinstance(self.cfg, dict):
            self.cfg = {}
        guess = port_arg or self._guess_port()
        self.builds = core.read_builds(BUILDS_PATH, guess)
        self.runners = core.find_runners()
        self.proc = None
        self.hw = core.get_hardware(os.path.expanduser('~'))
        self.checks = []
        self._style()
        self._build_ui()
        self.refresh_all()
        self.after(2000, self._tick)

    # ------------------------------------------------------------ estado
    @property
    def build(self):
        return core.active_build(self.builds)

    @property
    def root_dir(self):
        return self.build['dir']

    @property
    def game_dir(self):
        return self.build['game'] or core.read_first_line(os.path.join(self.root_dir, 'game-dir.txt'))

    def runner(self):
        return core.pick_runner(self.cfg, self.runners)

    def save_cfg(self):
        core.write_json(CFG_PATH, self.cfg)

    def _guess_port(self):
        here = os.path.dirname(os.path.abspath(__file__))
        for cand in (os.path.join(os.path.dirname(here), 'LARP-AMD'), os.path.join(os.path.dirname(os.path.dirname(here)), 'LARP-AMD')):
            if os.path.isfile(os.path.join(cand, 'bin', 'larp.exe')):
                return cand
        return os.path.expanduser('~/larp')

    # ------------------------------------------------------------ visual
    def _style(self):
        P = PAL
        self.configure(bg=P['win'])
        s = ttk.Style(self)
        s.theme_use('clam')
        s.configure('.', background=P['win'], foreground=P['tx'], fieldbackground=P['ctl'], bordercolor=P['bd'],
                    lightcolor=P['bd'], darkcolor=P['bd'], troughcolor=P['side'], font=('Sans', 10))
        s.configure('TFrame', background=P['win'])
        s.configure('Card.TFrame', background=P['card'])
        s.configure('TLabel', background=P['win'], foreground=P['tx'])
        s.configure('Card.TLabel', background=P['card'])
        s.configure('Muted.TLabel', background=P['win'], foreground=P['tx2'])
        s.configure('H1.TLabel', font=('Sans', 15, 'bold'))
        s.configure('TNotebook', background=P['win'], borderwidth=0)
        s.configure('TNotebook.Tab', background=P['side'], foreground=P['tx2'], padding=(16, 8))
        s.map('TNotebook.Tab', background=[('selected', P['card'])], foreground=[('selected', P['tx'])])
        s.configure('TButton', background=P['ctl'], foreground=P['tx'], padding=(12, 6), borderwidth=1)
        s.map('TButton', background=[('active', P['hover'])])
        s.configure('Play.TButton', background=P['acc'], foreground=P['accfg'], font=('Sans', 13, 'bold'), padding=(28, 10))
        s.map('Play.TButton', background=[('active', '#ff72b8'), ('disabled', P['ctl'])])
        s.configure('TEntry', insertcolor=P['tx'])
        s.configure('TCombobox', arrowcolor=P['tx'])
        s.map('TCombobox', fieldbackground=[('readonly', P['ctl'])], foreground=[('readonly', P['tx'])])
        s.configure('TCheckbutton', background=P['win'])
        s.configure('TRadiobutton', background=P['win'])
        self.option_add('*TCombobox*Listbox.background', P['ctl'])
        self.option_add('*TCombobox*Listbox.foreground', P['tx'])

    def _text(self, parent, height=10):
        t = tk.Text(parent, height=height, bg=PAL['side'], fg=PAL['tx'], insertbackground=PAL['tx'], relief='flat',
                    wrap='word', font=('Monospace', 9), padx=8, pady=6, highlightthickness=1,
                    highlightbackground=PAL['bd'], state='disabled')
        for tag, col in (('ok', PAL['ok']), ('warn', PAL['warn']), ('err', PAL['err']), ('info', PAL['tx2']), ('grp', PAL['acc'])):
            t.tag_configure(tag, foreground=col)
        t.tag_configure('grp', font=('Sans', 10, 'bold'))
        return t

    def _set_text(self, t, parts):
        t.configure(state='normal')
        t.delete('1.0', 'end')
        for text, tag in parts:
            t.insert('end', text, tag)
        t.configure(state='disabled')

    def _build_ui(self):
        top = ttk.Frame(self)
        top.pack(fill='x', padx=16, pady=(12, 4))
        ttk.Label(top, text='Tommy Laucher', style='H1.TLabel').pack(side='left')
        self.lbl_port = ttk.Label(top, text='', style='Muted.TLabel')
        self.lbl_port.pack(side='left', padx=14)
        self.nb = ttk.Notebook(self)
        self.nb.pack(fill='both', expand=True, padx=12, pady=6)
        self.tab = {}
        for key, title in (('home', 'Início'), ('gfx', 'Gráficos'), ('perf', 'Desempenho'), ('diag', 'Diagnóstico'),
                           ('inst', 'Instalações'), ('run', 'Executor')):
            f = ttk.Frame(self.nb, padding=16)
            self.nb.add(f, text=title)
            self.tab[key] = f
        self._tab_home()
        self._tab_gfx()
        self._tab_perf()
        self._tab_diag()
        self._tab_inst()
        self._tab_run()
        self.status = ttk.Label(self, text='', style='Muted.TLabel', anchor='w')
        self.status.pack(fill='x', padx=16, pady=(0, 8))

    def say(self, msg):
        self.status.configure(text=msg)

    # ------------------------------------------------------------ abas
    def _tab_home(self):
        f = self.tab['home']
        self.lbl_hw = ttk.Label(f, text='', justify='left')
        self.lbl_hw.pack(anchor='w')
        self.lbl_rec = ttk.Label(f, text='', style='Muted.TLabel', justify='left')
        self.lbl_rec.pack(anchor='w', pady=(10, 0))
        self.lbl_sum = ttk.Label(f, text='', font=('Sans', 11, 'bold'))
        self.lbl_sum.pack(anchor='w', pady=(14, 0))
        self.lbl_last = ttk.Label(f, text='', style='Muted.TLabel')
        self.lbl_last.pack(anchor='w', pady=(4, 0))
        row = ttk.Frame(f)
        row.pack(anchor='w', pady=(22, 0))
        self.mode = tk.StringVar(value=self.cfg.get('mode') or core.recommendation(self.hw)['mode'])
        ttk.Label(row, text='Abrir como Xbox').pack(side='left')
        for v, t in (('S', 'Series S'), ('X', 'Series X')):
            ttk.Radiobutton(row, text=t, value=v, variable=self.mode, command=self._mode_changed).pack(side='left', padx=8)
        self.btn_play = ttk.Button(f, text='JOGAR', style='Play.TButton', command=self.play)
        self.btn_play.pack(anchor='w', pady=(14, 0))
        ttk.Button(f, text='Aplicar configuração recomendada', command=self.apply_rec).pack(anchor='w', pady=(14, 0))

    def _tab_gfx(self):
        f = self.tab['gfx']
        ttk.Label(f, text='options.ini', style='H1.TLabel').grid(row=0, column=0, columnspan=3, sticky='w')
        self.v_fps, self.v_bud, self.v_fg = tk.StringVar(), tk.StringVar(), tk.StringVar()
        rows = (('Limite de fps', 'fps'), ('stream_budget (MB ou default)', 'bud'), ('Versão do FSR frame generation (ou default)', 'fg'))
        self.ent = {}
        for i, (lbl, k) in enumerate(rows, start=1):
            ttk.Label(f, text=lbl).grid(row=i, column=0, sticky='w', pady=8, padx=(0, 16))
            if k == 'fps':
                w = ttk.Combobox(f, textvariable=self.v_fps, values=['30', '40', '60'], state='readonly', width=14)
            else:
                w = ttk.Entry(f, textvariable=self.v_bud if k == 'bud' else self.v_fg, width=16)
            w.grid(row=i, column=1, sticky='w')
        self.lbl_ini = ttk.Label(f, text='', style='Muted.TLabel')
        self.lbl_ini.grid(row=5, column=0, columnspan=3, sticky='w', pady=(14, 0))
        btns = ttk.Frame(f)
        btns.grid(row=6, column=0, columnspan=3, sticky='w', pady=14)
        ttk.Button(btns, text='Salvar alterações', command=self.save_options).pack(side='left')
        ttk.Button(btns, text='Recarregar do arquivo', command=self.load_options).pack(side='left', padx=8)
        ttk.Label(f, text='As opções do menu F10 do jogo são alteradas dentro do jogo (tecla F10).', style='Muted.TLabel').grid(
            row=7, column=0, columnspan=3, sticky='w')

    def _tab_perf(self):
        f = self.tab['perf']
        self.lbl_perf = ttk.Label(f, text='', font=('Sans', 11, 'bold'))
        self.lbl_perf.pack(anchor='w')
        self.lbl_perf2 = ttk.Label(f, text='', style='Muted.TLabel')
        self.lbl_perf2.pack(anchor='w', pady=(2, 8))
        self.txt_log = self._text(f, 18)
        self.txt_log.pack(fill='both', expand=True)
        ttk.Button(f, text='Atualizar', command=self.refresh_perf).pack(anchor='w', pady=(8, 0))

    def _tab_diag(self):
        f = self.tab['diag']
        bar = ttk.Frame(f)
        bar.pack(fill='x')
        ttk.Button(bar, text='Reverificar', command=self.refresh_checks).pack(side='left')
        ttk.Button(bar, text='Copiar relatório', command=self.copy_report).pack(side='left', padx=8)
        ttk.Button(bar, text='Medir cache de shaders', command=self.measure_cache).pack(side='left')
        self.only_prob = tk.BooleanVar(value=False)
        ttk.Checkbutton(bar, text='Só problemas', variable=self.only_prob, command=self._render_checks).pack(side='left', padx=12)
        self.txt_diag = self._text(f, 20)
        self.txt_diag.pack(fill='both', expand=True, pady=(10, 0))

    def _tab_inst(self):
        f = self.tab['inst']
        ttk.Label(f, text='PORT = onde está o Larp (bin/larp.exe, options.ini). JOGO = pasta onde o jogo está instalado.',
                  style='Muted.TLabel').grid(row=0, column=0, columnspan=3, sticky='w', pady=(0, 10))
        ttk.Label(f, text='Instalação').grid(row=1, column=0, sticky='w')
        self.cb_build = ttk.Combobox(f, state='readonly', width=40)
        self.cb_build.grid(row=1, column=1, columnspan=2, sticky='w', pady=6)
        self.cb_build.bind('<<ComboboxSelected>>', self._build_selected)
        self.v_bname, self.v_bdir, self.v_bgame, self.v_burl = (tk.StringVar() for _ in range(4))
        for i, (lbl, var, browse) in enumerate((('Nome', self.v_bname, False), ('Pasta do PORT', self.v_bdir, True),
                                                ('Pasta do JOGO', self.v_bgame, True), ('Link dos releases', self.v_burl, False)), start=2):
            ttk.Label(f, text=lbl).grid(row=i, column=0, sticky='w', pady=6, padx=(0, 12))
            ttk.Entry(f, textvariable=var, width=58).grid(row=i, column=1, sticky='w')
            if browse:
                ttk.Button(f, text='Procurar…', command=lambda v=var: self._browse(v)).grid(row=i, column=2, padx=8)
        btns = ttk.Frame(f)
        btns.grid(row=6, column=0, columnspan=3, sticky='w', pady=14)
        ttk.Button(btns, text='Salvar', command=self.save_build).pack(side='left')
        ttk.Button(btns, text='Nova instalação', command=self.new_build).pack(side='left', padx=8)
        ttk.Button(btns, text='Remover', command=self.remove_build).pack(side='left')
        self.lbl_binfo = ttk.Label(f, text='', style='Muted.TLabel')
        self.lbl_binfo.grid(row=7, column=0, columnspan=3, sticky='w')

    def _tab_run(self):
        f = self.tab['run']
        ttk.Label(f, text='O jogo é um programa Windows: ele roda via Proton (recomendado, ex.: Proton-GE) ou Wine.',
                  style='Muted.TLabel').grid(row=0, column=0, columnspan=3, sticky='w', pady=(0, 10))
        ttk.Label(f, text='Executor').grid(row=1, column=0, sticky='w', pady=6, padx=(0, 12))
        self.cb_run = ttk.Combobox(f, state='readonly', width=60)
        self.cb_run.grid(row=1, column=1, sticky='w')
        self.cb_run.bind('<<ComboboxSelected>>', self._runner_selected)
        ttk.Button(f, text='Outro…', command=self._pick_runner_file).grid(row=1, column=2, padx=8)
        ttk.Label(f, text='Prefixo (WINEPREFIX)').grid(row=2, column=0, sticky='w', pady=6)
        self.v_prefix = tk.StringVar(value=self.cfg.get('prefix') or os.path.expanduser('~/.local/share/tommy-laucher/prefix'))
        ttk.Entry(f, textvariable=self.v_prefix, width=62).grid(row=2, column=1, sticky='w')
        ttk.Button(f, text='Procurar…', command=lambda: self._browse(self.v_prefix)).grid(row=2, column=2, padx=8)
        self.v_gm = tk.BooleanVar(value=bool(self.cfg.get('gamemode')))
        ttk.Checkbutton(f, text='Usar gamemoderun (se instalado)', variable=self.v_gm).grid(row=3, column=1, sticky='w', pady=8)
        self.v_bk = tk.BooleanVar(value=self.cfg.get('backup', True))
        ttk.Checkbutton(f, text='Fazer backup do save antes de jogar', variable=self.v_bk).grid(row=4, column=1, sticky='w')
        ttk.Button(f, text='Salvar', command=self.save_runner).grid(row=5, column=1, sticky='w', pady=14)
        self.lbl_cmd = ttk.Label(f, text='', style='Muted.TLabel', wraplength=780, justify='left')
        self.lbl_cmd.grid(row=6, column=0, columnspan=3, sticky='w')
        self.cb_run.configure(values=[r['label'] for r in self.runners] or ['(nenhum encontrado)'])
        cur = self.runner()
        if cur:
            self.cb_run.set(cur['label'])

    # ------------------------------------------------------------ atualizacao
    def refresh_all(self):
        self.lbl_port.configure(text=self.build['name'] + '  ·  ' + self.root_dir)
        hw = self.hw
        self.lbl_hw.configure(text='GPU: %s (%s), %s GB de VRAM\nCPU: %s (%s threads)\nRAM: %s GB   ·   Livre: %s GB\nControle: %s' % (
            hw['gpu'], hw['vendor'], hw['vram_gb'] or '?', hw['cpu'] or '?', hw['cores'], hw['ram_gb'], hw['free_gb'],
            core.detect_gamepad() or 'nenhum detectado'))
        rec = core.recommendation(hw)
        self.lbl_rec.configure(text='Faixa: %s\nRecomendado: Series %s, %s fps, stream_budget %s' % (rec['tier'], rec['mode'], rec['fps'], rec['budget']))
        self.load_options()
        self.refresh_checks()
        self.refresh_perf()
        self._fill_builds()
        self._preview_cmd()

    def refresh_checks(self):
        self.checks = core.run_checks(self.root_dir, self.hw, self.runner(), self.game_dir)
        n_err = sum(1 for l, _, _ in self.checks if l == 'err')
        n_warn = sum(1 for l, _, _ in self.checks if l == 'warn')
        self.lbl_sum.configure(
            text='Pronto para jogar' if not n_err and not n_warn else '%d erro(s), %d aviso(s): veja Diagnóstico' % (n_err, n_warn),
            foreground=PAL['err'] if n_err else PAL['warn'] if n_warn else PAL['ok'])
        self._render_checks()

    def _render_checks(self):
        parts, last = [], None
        order = {'err': 0, 'warn': 1, 'ok': 2, 'info': 3}
        items = sorted(self.checks, key=lambda c: (c[2], order[c[0]]))
        for lvl, text, grp in items:
            if self.only_prob.get() and lvl not in ('err', 'warn'):
                continue
            if grp != last:
                parts.append(('\n' if last else '', None))
                parts.append((grp + '\n', 'grp'))
                last = grp
            lab, tag = LEVEL_TAG[lvl]
            parts.append(('  %s %s\n' % (lab, text), tag))
        self._set_text(self.txt_diag, parts or [('Nada a mostrar.', 'info')])

    def refresh_perf(self):
        log = os.path.join(self.root_dir, 'logs', 'play.log')
        text = core.read_log(log)
        if not text:
            self.lbl_perf.configure(text='Sem log da sessão ainda')
            self.lbl_perf2.configure(text=log)
            self._set_text(self.txt_log, [('', None)])
            return
        fps, bad = core.analyze_log(text)
        o = core.read_options(os.path.join(self.root_dir, 'options.ini'))
        self.lbl_perf.configure(text=('Último fps médio no mundo: %s (meta %s)' % (fps, o['frame_rate'])) if fps else 'Ainda sem medição de fps no log')
        self.lbl_perf2.configure(text=('Problemas citados: ' + ', '.join(bad)) if bad else 'Sem crash/device lost no log', foreground=PAL['warn'] if bad else PAL['tx2'])
        tail = '\n'.join(text.splitlines()[-60:])
        self._set_text(self.txt_log, [(tail, 'info')])
        self.txt_log.see('end')

    def copy_report(self):
        lines = ['Tommy Laucher (Linux) - relatorio', 'GPU: %s, %s GB' % (self.hw['gpu'], self.hw['vram_gb']), '']
        for lvl, text, grp in self.checks:
            lines.append('[%s] %s: %s' % (lvl.upper(), grp, text))
        self.clipboard_clear()
        self.clipboard_append('\n'.join(lines))
        self.say('Relatório copiado.')

    def measure_cache(self):
        self.say('Medindo o cache de shaders…')
        path = os.path.join(self.root_dir, 'cache')

        def work():
            gb = core.dir_size_gb(path) if os.path.isdir(path) else 0.0
            self.after(0, lambda: self.say('Cache de shaders: %.2f GB' % gb))
        threading.Thread(target=work, daemon=True).start()

    # ------------------------------------------------------------ opcoes
    def _ini(self):
        return os.path.join(self.root_dir, 'options.ini')

    def load_options(self):
        o = core.read_options(self._ini())
        self.v_fps.set(o['frame_rate'])
        self.v_bud.set(o['stream_budget'])
        self.v_fg.set(o['fsr_fg_version'])
        self.lbl_ini.configure(text=self._ini() + ('' if os.path.exists(self._ini()) else '  (ainda não existe: será criado ao salvar)'))

    def save_options(self):
        o = {'frame_rate': self.v_fps.get().strip(), 'stream_budget': self.v_bud.get().strip().lower() or 'default',
             'fsr_fg_version': self.v_fg.get().strip().lower() or 'default'}
        err = core.validate_options(o)
        if err:
            messagebox.showerror('Tommy Laucher', '\n'.join(err))
            return False
        try:
            os.makedirs(self.root_dir, exist_ok=True)
            core.write_options(self._ini(), o['frame_rate'], o['stream_budget'], o['fsr_fg_version'])
        except OSError as e:
            messagebox.showerror('Tommy Laucher', 'Não consegui gravar o options.ini:\n%s' % e)
            return False
        self.say('options.ini salvo (backup em options.ini.bak).')
        self.refresh_checks()
        return True

    def apply_rec(self):
        rec = core.recommendation(self.hw)
        self.v_fps.set(str(rec['fps']))
        self.v_bud.set(str(rec['budget']))
        self.mode.set(rec['mode'])
        self._mode_changed()
        if self.save_options():
            self.say('Configuração recomendada aplicada: Series %s, %s fps, stream_budget %s.' % (rec['mode'], rec['fps'], rec['budget']))

    def _mode_changed(self):
        self.cfg['mode'] = self.mode.get()
        self.save_cfg()

    # ------------------------------------------------------------ instalacoes
    def _fill_builds(self):
        self.cb_build.configure(values=['%s  (%s)' % (b['name'], b['id']) for b in self.builds['items']])
        idx = [b['id'] for b in self.builds['items']].index(self.builds['active'])
        self.cb_build.current(idx)
        self._show_build(self.build)

    def _show_build(self, b):
        self.v_bname.set(b['name'])
        self.v_bdir.set(b['dir'])
        self.v_bgame.set(b['game'])
        self.v_burl.set(b['url'])
        ok = os.path.isfile(os.path.join(b['dir'], 'bin', 'larp.exe'))
        self.lbl_binfo.configure(text='larp.exe encontrado no PORT.' if ok else 'bin/larp.exe não encontrado nessa pasta de PORT.',
                                 foreground=PAL['ok'] if ok else PAL['warn'])

    def _build_selected(self, _e=None):
        if core.is_game_running():
            messagebox.showwarning('Tommy Laucher', 'Feche o jogo antes de trocar de instalação.')
            self._fill_builds()
            return
        self.builds['active'] = self.builds['items'][self.cb_build.current()]['id']
        core.write_builds(BUILDS_PATH, self.builds)
        self.refresh_all()

    def save_build(self):
        b = self.build
        b.update(name=self.v_bname.get().strip() or b['id'], dir=self.v_bdir.get().strip(), game=self.v_bgame.get().strip(),
                 url=self.v_burl.get().strip())
        if not b['dir']:
            messagebox.showerror('Tommy Laucher', 'Informe a pasta do PORT.')
            return
        core.write_builds(BUILDS_PATH, self.builds)
        if b['game'] and os.path.isdir(b['dir']):
            try:
                with open(os.path.join(b['dir'], 'game-dir.txt'), 'w', encoding='utf-8') as f:
                    f.write(b['game'] + '\n')
            except OSError:
                pass
        self.refresh_all()
        self.say('Instalação salva.')

    def new_build(self):
        n = 1
        ids = {b['id'] for b in self.builds['items']}
        while 'port%d' % n in ids:
            n += 1
        self.builds['items'].append({'id': 'port%d' % n, 'name': 'Nova instalação %d' % n, 'dir': '', 'url': core.DEFAULT_URL, 'log': '', 'game': ''})
        self.builds['active'] = 'port%d' % n
        self._fill_builds()

    def remove_build(self):
        if len(self.builds['items']) < 2:
            messagebox.showinfo('Tommy Laucher', 'Precisa existir ao menos uma instalação.')
            return
        if core.is_game_running():
            messagebox.showwarning('Tommy Laucher', 'Feche o jogo antes de remover.')
            return
        if not messagebox.askyesno('Tommy Laucher', 'Remover "%s" da lista? (nenhum arquivo é apagado)' % self.build['name']):
            return
        self.builds['items'] = [b for b in self.builds['items'] if b['id'] != self.builds['active']]
        self.builds['active'] = self.builds['items'][0]['id']
        core.write_builds(BUILDS_PATH, self.builds)
        self.refresh_all()

    def _browse(self, var):
        d = filedialog.askdirectory(initialdir=var.get() or os.path.expanduser('~'))
        if d:
            var.set(d)

    # ------------------------------------------------------------ executor
    def _runner_selected(self, _e=None):
        i = self.cb_run.current()
        if 0 <= i < len(self.runners):
            self.cfg['runner_path'] = self.runners[i]['path']

    def _pick_runner_file(self):
        p = filedialog.askopenfilename(title='Escolha o script "proton" ou o executável "wine"')
        if p:
            kind = 'proton' if os.path.basename(p) == 'proton' else 'wine'
            self.runners.append({'kind': kind, 'path': p, 'steam': '', 'label': '%s: %s' % (kind.capitalize(), p)})
            self.cb_run.configure(values=[r['label'] for r in self.runners])
            self.cb_run.set(self.runners[-1]['label'])
            self.cfg['runner_path'] = p

    def save_runner(self):
        self.cfg['prefix'] = self.v_prefix.get().strip()
        self.cfg['gamemode'] = bool(self.v_gm.get())
        self.cfg['backup'] = bool(self.v_bk.get())
        self.save_cfg()
        self._preview_cmd()
        self.refresh_checks()
        self.say('Executor salvo.')

    def _plan(self):
        r = self.runner()
        if r is None:
            return None
        return core.build_launch_plan(self.root_dir, self.game_dir, core.read_options(self._ini()), self.mode.get(), r, self.cfg, dict(os.environ))

    def _preview_cmd(self):
        p = self._plan()
        self.lbl_cmd.configure(text=('Comando: ' + ' '.join(p['cmd'])) if p else '')

    # ------------------------------------------------------------ jogar
    def play(self):
        if self.proc and self.proc.poll() is None:
            return
        self.refresh_checks()
        errs = [t for l, t, _ in self.checks if l == 'err']
        if errs:
            messagebox.showerror('Tommy Laucher', 'Corrija antes de jogar:\n\n- ' + '\n- '.join(errs))
            self.nb.select(self.tab['diag'])
            return
        if core.is_game_running():
            messagebox.showwarning('Tommy Laucher', 'O jogo já está aberto.')
            return
        if not os.path.exists(self._ini()) and not self.save_options():
            return
        plan = self._plan()
        if self.cfg.get('backup', True):
            try:
                core.backup_saves(self.root_dir, CFG_DIR)
            except OSError as e:
                self.say('Aviso: backup do save falhou (%s)' % e)
        for d in ('cache', 'data', 'logs'):
            os.makedirs(os.path.join(self.root_dir, d), exist_ok=True)
        os.makedirs(plan['prefix'], exist_ok=True)
        try:
            logf = open(plan['log'], 'wb')
            self.proc = subprocess.Popen(plan['cmd'], env=plan['env'], cwd=plan['cwd'], stdout=logf, stderr=subprocess.STDOUT)
        except OSError as e:
            messagebox.showerror('Tommy Laucher', 'Não consegui abrir o jogo:\n%s' % e)
            return
        self._t0 = time.time()
        self.btn_play.configure(text='JOGANDO…', state='disabled')
        self.say('Jogo aberto (%s). Log: %s' % (plan['kind'], plan['log']))

    def _tick(self):
        if self.proc is not None:
            code = self.proc.poll()
            if code is None:
                if self.nb.index('current') == 2:
                    self.refresh_perf()
            else:
                self.proc = None
                self.btn_play.configure(text='JOGAR', state='normal')
                self.say('Jogo fechado (código %s) após %d min.' % (code, (time.time() - self._t0) / 60))
                self.refresh_perf()
                self.refresh_checks()
        self.after(2000, self._tick)


def main():
    port = None
    if len(sys.argv) > 2 and sys.argv[1] == '--port':
        port = os.path.abspath(sys.argv[2])
    try:
        app = App(port)
    except tk.TclError as e:
        sys.exit('Não foi possível abrir a janela (sem ambiente gráfico?): %s' % e)
    app.mainloop()


if __name__ == '__main__':
    main()
