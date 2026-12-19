mport tomllib,subprocess as sp,pathlib as p,zipfile,hashlib,json,os,sys
P=p.Path
sources={'pro':('U-C4N/Autocad-MCP','fb2d517ed0442b3d44b3c8fe7dd6cfcc7c915896','server.py'),'water':('puran-water/autocad-mcp','4e5aa9c6480a2096f739ff191cc5b25306c90281','-m'),'cad':('daobataotie/CAD-MCP','daf7502951175e01aba9126a702400186ba2d4f9','src/server.py'),'multi':('AnCode666/multiCAD-mcp','d724ee4cbc49dffc0f51f61608d02dbc5e1ed3a8','src/server.py')}
for key in ['link',*sources]:
 out=P('public/profiles'); dest=out/(key+'.zip'); deps=['mcp>=1.24,<2','pywin32','openpyxl','pypdf']; repo='CADLink'; rev='0.1.0'; entry='server.py'; files={}
 if key in sources:
  repo,rev,entry=sources[key]; root=P(os.getenv('CLONES','/tmp'))/repo.split('/')[0]
  if sp.check_output(['git','rev-parse','HEAD'],cwd=root,text=True).strip()!=rev or sp.check_output(['git','status','--porcelain'],cwd=root): raise ValueError(repo)
  deps=tomllib.loads((root/'pyproject.toml').read_text())['project']['dependencies']+['pywin32','pillow']
  for name in sp.check_output(['git','ls-files','-z'],cwd=root).decode().split('\0'):
   if name and (name.split('/')[0] in ('src','lisp-code','backends','discovery','engineering','templates') or ('/' not in name and (name.endswith('.py') or name in ['LICENSE','NOTICE','uv.lock','pyproject.toml','README.md']))): files[name]=(root/name).read_bytes()
 else: files['server.py']=P('server.py').read_bytes() if P('server.py').exists() else b''
 lock=out/(key+'.txt'); flags=['--python-platform','windows','--python-version','3.12','--only-binary',':all:']
 if not lock.exists(): sp.run(['uv','pip','compile','-',*flags,'--generate-hashes','--no-annotate','--no-header','-q','-o',str(lock)],input='\n'.join(deps),text=True,check=True)
 sp.run(['uv','pip','install','--dry-run','--python',sys.executable,*flags,'--require-hashes','--no-deps','-r',str(lock)],check=True,stderr=None)
 files['requirements.txt']=lock.read_bytes(); files['profile.json']=json.dumps(dict(id=key,repo=repo,revision=rev,entry=entry,hashes={n:hashlib.sha256(b).hexdigest() for n,b in files.items()})).encode()
 with zipfile.ZipFile(dest,'w') as z:
  for n,b in files.items(): z.writestr(zipfile.ZipInfo(n),b,zipfile.ZIP_DEFLATED)
 print(key,len(files),'wheel dry run passed',dest.stat().st_size)
