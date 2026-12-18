#!/usr/bin/env python3
"""Check regeneration and stale-timing rejection in an isolated project copy."""
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile


def main():
    root = Path(__file__).resolve().parents[1]
    with tempfile.TemporaryDirectory(prefix='missile-timing-') as name:
        work = Path(name)
        (work / 'tools').mkdir()
        for path in (root / 'missile.asm', root / 'Makefile', *root.glob('*.inc'),
                     root / 'tools/gen-gameplay-timing.py', root / 'tools/gen-cmd.py',
                     root / 'tools/gen-intro-music.py', root / 'tools/gen-instructions-music.py'):
            target = work / 'tools' / path.name if path.parent.name == 'tools' else work / path.name
            shutil.copyfile(path, target)

        def run(*command, success=True):
            result = subprocess.run(command, cwd=work, text=True, capture_output=True)
            assert (result.returncode == 0) == success, result.stdout + result.stderr
            return result.stdout + result.stderr

        run('make')
        before = json.loads((work / '.tmp/gameplay-timing.json').read_text())
        digest = hashlib.sha256((work / 'missile.cmd').read_bytes()).digest()
        run('make', '-B', '-j2')
        assert hashlib.sha256((work / 'missile.cmd').read_bytes()).digest() == digest
        source = work / 'missile.asm'
        original = source.read_text()
        source.write_text(re.sub(r'(?m)^(g2_LOOP:[^\n]*\n)', r'\1\tnop\n', original))
        error = run('python3', 'tools/gen-gameplay-timing.py', '--verify', success=False)
        assert 'changed: rebuild' in error
        run('make')
        after = json.loads((work / '.tmp/gameplay-timing.json').read_text())
        assert before['source_hashes']['missile.asm'] != after['source_hashes']['missile.asm']
        assert [site['cycles'] for site in before['sites']] != [site['cycles'] for site in after['sites']]
        run('python3', 'tools/gen-gameplay-timing.py', '--verify')
        source.write_text(re.sub(r'(?m)^(g2_LOOP:[^\n]*\n)', r'\1\tld iy,0\n', original))
        error = run('make', success=False)
        assert 'reserved IY' in error
        source.write_text(re.sub(r'(?m)^(g1_D2:[^\n]*\n)', r'\1' + '\tnop\n'*30, original))
        run('make')
        expanded = json.loads((work / '.tmp/gameplay-timing.json').read_text())
        branch = next(site for site in expanded['sites']
                      if any('@snd_djnz g1_D2,' in instruction for instruction in site['instructions']))
        assert branch['branch_taken_T'] == 23  # Outgrowing a short loop selects the safe trampoline.
        source.write_text(re.sub(r'(?m)^(g1_D2:[^\n]*\n)', r'\1\tld b,b\n', original))
        run('make')
        changed = json.loads((work / '.tmp/gameplay-timing.json').read_text())
        branch = next(site for site in changed['sites']
                      if any('@snd_djnz_native g1_D2,' in instruction for instruction in site['instructions']))
        assert branch['djnz_work'] == 0  # A potential B write prevents speculative branch selection.
        source.write_text(original.replace('mvs_merge_quiet:\n', 'mvs_merge_quiet:\n\tout (0ffh),a\n'))
        error = run('make', success=False)
        assert 'Quiet path may affect sound' in error
        run('pasmo', '--bin', 'missile.asm', 'untimed.bin', success=False)
    print('build: deterministic clean rebuild, automatic NOP timing update, stale-analysis rejection, '
          'reserved-register rejection, native DJNZ growth/fusion checks, quiet-path safety '
          'and untimed-assembly guard passed')


if __name__ == '__main__':
    main()
