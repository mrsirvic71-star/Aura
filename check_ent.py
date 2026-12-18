import zipfile, plistlib, subprocess, os, sys
sys.stdout.reconfigure(encoding='utf-8')
ipa = r'C:\Users\alex_\Aura_Output\Aura-unsigned-IPA\Aura.ipa'
z = zipfile.ZipFile(ipa)
names = z.namelist()
# embedded.mobileprovision?
prov = [n for n in names if 'embedded.mobileprovision' in n]
print('provisioning profiles:', prov)
# entitlements inside CodeResources / signatures are binary; look for entitlement plist files
for n in names:
    if 'entitlement' in n.lower():
        print('entitlement file:', n)
