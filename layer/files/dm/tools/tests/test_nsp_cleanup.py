"""NSP script: --cleanup after a successful build (cleanup). 'unused' deletes other versions' extracted files and rewritten modules, *.partial folders, tmp/ (tmp.noindex/ now) and the survey;
'all' deletes everything in <id>_build but logs/, profile/ and run/. Neither touches the NSPs, the keys or the built app. No game files needed."""
import ast
import importlib.util
from pathlib import Path
import shutil
import tempfile
import unittest

REPO = Path(__file__).resolve().parents[3]
spec = importlib.util.spec_from_file_location('build_ipa_from_nsp', REPO / 'scripts/build_ipa_from_nsp.py')
assert spec and spec.loader
nsp = importlib.util.module_from_spec(spec); spec.loader.exec_module(nsp)

DIRS = ('extract/v0/RomFS', 'extract/v1179648/RomFS', 'extract/v1507328/RomFS', 'extract/v65536.partial', 'patched_v1507328', 'patched_v1179648', 'nro_v1507328', 'nro_v1179648',
        'patched_v1507328.partial', 'logs', 'profile/X', 'run/save', 'shader/cache', 'tools', 'tmp', 'tmp.noindex', 'nsp', 'aoc/1')
FILES = ('patched_v1507328.key', 'patched_v1179648.key', 'shader/pkg.key')


class Cleanup(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp()); self.addCleanup(shutil.rmtree, self.tmp)
        self.work, self.survey = self.tmp / 'X_build', self.tmp / 'X_survey'
        for d in DIRS: (self.work / d).mkdir(parents=True)
        for f in FILES: (self.work / f).touch()
        self.survey.mkdir()
        self.outside = [self.tmp / 'Game [v0].nsp', self.tmp / 'Game [v1507328].nsp', self.tmp / 'prod.keys', self.tmp / 'Game.app/Contents/MacOS/nxnative']
        for f in self.outside: f.parent.mkdir(parents=True, exist_ok=True); f.touch()

    def left(self):
        return sorted(str(p.relative_to(self.work)) for p in self.work.iterdir()) + sorted('extract/' + p.name for p in (self.work / 'extract').glob('*'))

    def test_unused_keeps_what_the_build_used(self):
        nsp.cleanup_build('unused', self.work, ['v1507328'], 'v1507328', self.survey)
        self.assertEqual(self.left(), sorted(['aoc', 'extract', 'logs', 'nro_v1507328', 'nsp', 'patched_v1507328', 'patched_v1507328.key', 'profile', 'run', 'shader', 'tools'])
                         + ['extract/v1507328'])
        self.assertFalse(self.survey.exists())
        self.assertTrue(all(f.exists() for f in self.outside))

    def test_all_keeps_logs_profile_and_save(self):
        nsp.cleanup_build('all', self.work, ['v1507328'], 'v1507328', self.survey, everything=True)
        self.assertEqual(sorted(p.name for p in self.work.iterdir()), ['logs', 'profile', 'run'])
        self.assertTrue((self.work / 'run/save').is_dir())
        self.assertTrue(all(f.exists() for f in self.outside))

    def test_shaders_keeps_the_shader_work(self):   # NXForge: --cleanup shaders = 'all' but the shader work, which the next build reuses
        work = self.tmp / 'Y_build'
        for d in ('extract/v0/RomFS', 'patched_v0', 'app/data', 'tools', 'font', 'tmp.noindex', 'logs', 'profile/Y', 'run/save', 'shader.noindex/cache', 'pso/mac-work/batches.applegpu_g16s/00001', 'pso/mac'):
            (work / d).mkdir(parents=True)
        for f in ('patched_v0.key', 'font.key', 'shader.noindex/pkg.key', 'shader.noindex/cache/cas-0123456789ab.db', 'pso/mac/applegpu_g16s.mtl4a', '._pso', '._shader.noindex', '._extract'):
            (work / f).touch()
        nsp.cleanup_build('shaders', work, ['v0'], 'v0', None, everything=True)
        self.assertEqual(sorted(p.name for p in work.iterdir()), ['._pso', '._shader.noindex', 'logs', 'profile', 'pso', 'run', 'shader.noindex'])
        self.assertTrue((work / 'shader.noindex/cache/cas-0123456789ab.db').is_file())
        self.assertTrue((work / 'pso/mac-work/batches.applegpu_g16s/00001').is_dir())
        self.assertTrue(all(f.exists() for f in self.outside))

    def test_provisional_survey_is_kept(self):
        nsp.cleanup_build('unused', self.work, ['v0'], 'v0', None)
        self.assertTrue(self.survey.is_dir())


class MainCallsTheRealCleanup(unittest.TestCase):
    """0.64.2: upstream's main() passes its ExitStack to _main as `cleanup`, which hid NXForge's cleanup() there, so every build with --cleanup on
    built the app and then died with "'ExitStack' object is not callable". No name _main calls may be one of its own parameters that is also a module function."""
    def test_no_module_function_is_shadowed_in_main(self):
        tree = ast.parse((REPO / 'scripts/build_ipa_from_nsp.py').read_text())
        funcs = {n.name for n in tree.body if isinstance(n, ast.FunctionDef)}
        main = next(n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == '_main')
        params = {a.arg for a in main.args.args + main.args.kwonlyargs}
        bad = sorted({c.func.id for c in ast.walk(main) if isinstance(c, ast.Call) and isinstance(c.func, ast.Name) and c.func.id in params & funcs})
        self.assertEqual(bad, [], f'_main calls {bad}, which its own parameters hide')
        self.assertTrue(callable(nsp.cleanup_build))


if __name__ == '__main__':
    unittest.main()
