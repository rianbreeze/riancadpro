from pathlib import Path
import hashlib, zipfile, json
out = Path('public')
with zipfile.ZipFile(out/'kit.zip','w',zipfile.ZIP_DEFLATED) as z:
    for f in sorted(Path('kit').rglob('*')):
        if f.is_file(): z.write(f, f.relative_to('kit'))
    for f in ['LICENSE','docs/TESTED.md']: z.write(f)
for f in (out/'profiles').glob('*.zip'):
    with zipfile.ZipFile(f) as z:
        data=json.loads(z.read('profile.json'))
        for path, expected in data['hashes'].items():
            assert hashlib.sha256(z.read(path)).hexdigest()==expected, path
        assert z.read('requirements.txt')==f.with_suffix('.txt').read_bytes()
        if f.stem=='link': assert z.read('server.py')==Path('server.py').read_bytes()
    print(f.stem, 'verified')
(out/'SHA256SUMS').write_text(''.join(f'{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.relative_to(out)}\n' for p in sorted(out.rglob('*.zip'))))

Path('src/checksums.json').write_text(json.dumps({str(p.relative_to(out).as_posix()):hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(out.rglob('*.zip'))}, indent=2))
