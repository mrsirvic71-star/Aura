import os, re
D = r'C:\Users\alex_\Aura_Source'
p = os.path.join(D, 'Aura.xcodeproj', 'project.pbxproj')
s = open(p, encoding='utf-8', errors='replace').read()
# find LICENSE file refs and their build file ids
for m in re.finditer(r'([0-9A-F]{24}) /\* LICENSE \*/ = \{isa = PBXFileReference;[^\n]*path = ([^;]+);', s):
    print('FILE', m.group(1), m.group(2))
# Find build phases containing LICENSE
for m in re.finditer(r'([0-9A-F]{24}) /\* LICENSE in Resources \*/ = \{isa = PBXBuildFile; fileRef = ([0-9A-F]{24})', s):
    print('BUILD', m.group(1), 'ref', m.group(2))
