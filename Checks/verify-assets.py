from pathlib import Path
import hashlib,json,sys,re
base=Path(__file__).resolve().parents[1]
assets=json.loads((base/'Checks/assets-806.json').read_text())
roots=[base]+[Path(arg)/'Contents/Resources' for arg in sys.argv[1:]]
for root in roots:
    for name,digest in assets.items():
        p=root/name
        if not p.is_file() or p.is_symlink() or hashlib.sha256(p.read_bytes()).hexdigest()!=digest:
            sys.exit(f'Missing or modified resource: {p}')
    print(f'Checked {len(assets)} resources in {root}')
import subprocess
subprocess.run([sys.executable,str(base/'Checks/embed-scripts.py')],check=True)
for file,count in [('Inspector',2),('BrowserControls',1)]:
    s=(base/'Source'/(file+'.swift')).read_text()
    if s.count('Assets.appVersion')!=count or '8.0.2' in s: sys.exit('Check About version in '+file)
