import zipfile, plistlib, sys
sys.stdout.reconfigure(encoding='utf-8')
ipa = r'C:\Users\alex_\Aura_Output\Aura-unsigned-IPA\Aura.ipa'
z = zipfile.ZipFile(ipa)
print('zip ok:', z.testzip() is None)
names = z.namelist()
print('entries:', len(names))
print('has Aura.app:', any(n.startswith('Payload/Aura.app/') for n in names))
print('has _CodeSignature:', any('_CodeSignature' in n for n in names))
p = plistlib.loads(z.read('Payload/Aura.app/Info.plist'))
for k in ['CFBundleName','CFBundleDisplayName','CFBundleIdentifier','CFBundleExecutable','MinimumOSVersion']:
    print(k, '=', p.get(k))
pats = [b'Swiss', b'swiss', b'Knife', b'knife', b'werpon', b'Werpon', b'iosfreedom']
bad = []
for n in names:
    if n.endswith('/'): continue
    d = z.read(n)
    h = [x.decode() for x in pats if x in d]
    if h: bad.append((n, h))
print('files with old brand:', len(bad))
for n,h in bad[:10]: print(' ', n, h)
