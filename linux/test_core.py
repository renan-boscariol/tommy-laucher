import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tommy_core as c


class Options(unittest.TestCase):
    def test_parse_and_validate(self):
        o = c.parse_options('frame_rate = 40 ; x\n# c\nstream_budget=2200\nlixo=1\n')
        self.assertEqual(o, {'frame_rate': '40', 'stream_budget': '2200', 'fsr_fg_version': 'default'})
        self.assertEqual(c.validate_options(o), [])
        self.assertEqual(len(c.validate_options({'frame_rate': '50', 'stream_budget': '0', 'fsr_fg_version': 'x'})), 3)

    def test_write_preserves_and_backs_up(self):
        with tempfile.TemporaryDirectory() as d:
            p = os.path.join(d, 'options.ini')
            with open(p, 'w', newline='') as f:
                f.write('; nota\r\nframe_rate = 60\r\noutra = 1\r\n')
            c.write_options(p, '30', '2200', '3.1')
            with open(p, newline='') as f:
                t = f.read()
            self.assertEqual(t, '; nota\r\nframe_rate = 30\r\noutra = 1\r\nstream_budget = 2200\r\nfsr_fg_version = 3.1\r\n')
            self.assertTrue(os.path.exists(p + '.bak'))

    def test_write_new_file(self):
        with tempfile.TemporaryDirectory() as d:
            p = os.path.join(d, 'options.ini')
            c.write_options(p, '60', 'default', 'default')
            self.assertEqual(c.read_options(p), c.DEFAULT_OPTIONS)


class Builds(unittest.TestCase):
    def test_default_and_roundtrip(self):
        with tempfile.TemporaryDirectory() as d:
            p = os.path.join(d, 'builds.json')
            b = c.read_builds(p, '/x/larp')
            self.assertEqual(b['active'], 'principal')
            b['items'].append({'id': 'b', 'name': 'B', 'dir': '/y', 'url': '', 'log': '', 'game': ''})
            b['active'] = 'b'
            c.write_builds(p, b)
            self.assertEqual(c.active_build(c.read_builds(p, '/x/larp'))['dir'], '/y')

    def test_windows_launcher_file_is_accepted(self):
        with tempfile.TemporaryDirectory() as d:
            p = os.path.join(d, 'builds.json')
            with open(p, 'w', encoding='utf-8-sig') as f:
                f.write('{"active":"zz","items":[{"id":"a","name":"A","dir":"/a"}]}')
            self.assertEqual(c.read_builds(p, '/')['active'], 'a')


class Launch(unittest.TestCase):
    OPTS = {'frame_rate': '60', 'stream_budget': '3500', 'fsr_fg_version': '3.1'}

    def plan(self, kind, mode='S', cfg=None, env=None):
        r = {'kind': kind, 'path': '/opt/proton' if kind == 'proton' else '/usr/bin/wine', 'steam': '/home/u/.steam/steam', 'label': ''}
        return c.build_launch_plan('/g/port', '/g/game', self.OPTS, mode, r, cfg or {'prefix': '/pfx'}, env or {'PATH': '/bin', 'LARP_X': '1'})

    def test_proton(self):
        p = self.plan('proton')
        self.assertEqual(p['cmd'][:3], ['/opt/proton', 'run', '/g/port/bin/larp.exe'])
        self.assertEqual(p['cmd'][3:], ['run', 'Z:\\g\\game\\game_scarlett_master.exe', '--execute', '--console', 'series-s',
                                        '--stream-budget', '3500', '--', '-skipToIIS'])
        e = p['env']
        self.assertEqual(e['STEAM_COMPAT_DATA_PATH'], '/pfx')
        self.assertEqual(e['LARP_CACHE_DIR'], 'Z:\\g\\port\\cache')
        self.assertEqual(e['LARP_FSR_FG_VERSION'], '3.1')
        self.assertNotIn('LARP_X', e)

    def test_wine_series_x_default_budget(self):
        o = dict(self.OPTS, stream_budget='default', fsr_fg_version='default')
        r = {'kind': 'wine', 'path': '/usr/bin/wine', 'steam': '', 'label': ''}
        p = c.build_launch_plan('/g/port', '/g/game', o, 'X', r, {'prefix': '/pfx'}, {})
        self.assertEqual(p['cmd'], ['/usr/bin/wine', '/g/port/bin/larp.exe', 'run', 'Z:\\g\\game\\game_scarlett_master.exe',
                                    '--execute', '--', '-skipToIIS'])
        self.assertEqual(p['env']['WINEPREFIX'], '/pfx')
        self.assertNotIn('LARP_FSR_FG_VERSION', p['env'])

    def test_native_keeps_unix_paths(self):
        p = self.plan('native')
        self.assertEqual(p['env']['LARP_DATA_DIR'], '/g/port/data')
        self.assertEqual(p['cmd'][0], '/g/port/bin/larp')

    def test_user_env(self):
        self.assertEqual(c.parse_user_env('# c\nA=1\nB="x y"\nC=\nruim\n'), [('A', '1'), ('B', 'x y'), ('C', None)])
        with tempfile.TemporaryDirectory() as d:
            with open(os.path.join(d, 'user.env'), 'w') as f:
                f.write('LARP_HDR=1\nPATH=\n')
            r = {'kind': 'native', 'path': '', 'steam': '', 'label': ''}
            p = c.build_launch_plan(d, '/g', self.OPTS, 'X', r, {}, {'PATH': '/bin'})
            self.assertEqual(p['env']['LARP_HDR'], '1')
            self.assertNotIn('PATH', p['env'])

    def test_pick_runner(self):
        rs = [{'kind': 'proton', 'path': '/a/proton'}, {'kind': 'wine', 'path': '/w'}]
        self.assertEqual(c.pick_runner({'runner_path': '/w'}, rs)['kind'], 'wine')
        self.assertEqual(c.pick_runner({}, rs)['path'], '/a/proton')
        self.assertIsNone(c.pick_runner({}, []))


class Misc(unittest.TestCase):
    def test_recommendation(self):
        self.assertEqual(c.recommendation({'vram_gb': 8})['budget'], 2200)
        self.assertEqual(c.recommendation({'vram_gb': 16})['mode'], 'X')
        self.assertEqual(c.recommendation({'vram_gb': 24})['budget'], 10000)

    def test_log(self):
        fps, bad = c.analyze_log('a\nin the world 41.5 fps\nx\nin the world 55.0 fps\n 0x887A0005 DEVICE LOST')
        self.assertEqual(fps, 55.0)
        self.assertEqual(bad, ['0x887a0005', 'device lost'])
        self.assertEqual(c.analyze_log(''), (None, []))

    def test_saves_backup_rotation(self):
        with tempfile.TemporaryDirectory() as d:
            root, ld = os.path.join(d, 'port'), os.path.join(d, 'l')
            sv = os.path.join(root, 'data', 'p', 'saves')
            os.makedirs(sv)
            with open(os.path.join(sv, 's'), 'w') as f:
                f.write('x')
            self.assertEqual(c.find_saves(root), sv)
            os.makedirs(os.path.join(ld, 'backups'))
            for i in range(6):
                os.makedirs(os.path.join(ld, 'backups', 'saves-2020010%d-000000' % i))
            self.assertTrue(c.backup_saves(root, ld))
            names = [n for n in os.listdir(os.path.join(ld, 'backups')) if n.startswith('saves-')]
            self.assertEqual(len(names), 5)

    def test_checks_run_on_empty_dir(self):
        with tempfile.TemporaryDirectory() as d:
            hw = {'gpu': 'X', 'vendor': 'AMD', 'vram_gb': 8.0, 'driver': '', 'ram_gb': 16, 'cpu': 'c', 'cores': 4, 'free_gb': 50}
            res = c.run_checks(d, hw, None, '')
            self.assertTrue(any(l == 'err' for l, _, _ in res))


if __name__ == '__main__':
    unittest.main()
