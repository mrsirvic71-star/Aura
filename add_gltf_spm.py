import re
p = r'C:\Users\alex_\Aura_Source\Aura.xcodeproj\project.pbxproj'
s = open(p, encoding='utf-8').read()

# unique 24-hex IDs (not present elsewhere)
IDS = {
    'ref': 'BB0000000000000000000001',   # XCRemoteSwiftPackageReference
    'prod': 'BB0000000000000000000002',  # XCSwiftPackageProductDependency
    'build': 'BB0000000000000000000003', # PBXBuildFile
}
for v in IDS.values():
    assert v not in s, f'ID collision {v}'

# 1) PBXBuildFile
s = s.replace(
    'AF0E330E306EED89005F6EDD /* ZIPFoundation in Frameworks */ = {isa = PBXBuildFile; productRef = AF0E330D306EED89005F6EDD /* ZIPFoundation */; };',
    'AF0E330E306EED89005F6EDD /* ZIPFoundation in Frameworks */ = {isa = PBXBuildFile; productRef = AF0E330D306EED89005F6EDD /* ZIPFoundation */; };\n\t\t'
    + f'{IDS["build"]} /* GLTFSceneKit in Frameworks */ = {{isa = PBXBuildFile; productRef = {IDS["prod"]} /* GLTFSceneKit */; }};'
)

# 2) Frameworks build phase
s = s.replace(
    'AF0E330E306EED89005F6EDD /* ZIPFoundation in Frameworks */,',
    'AF0E330E306EED89005F6EDD /* ZIPFoundation in Frameworks */,\n\t\t\t\t'
    + f'{IDS["build"]} /* GLTFSceneKit in Frameworks */,'
)

# 3) packageReferences
s = s.replace(
    'AF0E330C306EED89005F6EDD /* XCRemoteSwiftPackageReference "ZIPFoundation" */,',
    'AF0E330C306EED89005F6EDD /* XCRemoteSwiftPackageReference "ZIPFoundation" */,\n\t\t\t\t'
    + f'{IDS["ref"]} /* XCRemoteSwiftPackageReference "GLTFSceneKit" */,'
)

# 4) XCRemoteSwiftPackageReference section (before XCSwiftPackageProductDependency section)
marker = '/* Begin XCSwiftPackageProductDependency section */'
assert marker in s
ref_block = (
    f'{IDS["ref"]} /* XCRemoteSwiftPackageReference "GLTFSceneKit" */ = {{\n'
    '\t\t\tisa = XCRemoteSwiftPackageReference;\n'
    '\t\t\trepositoryURL = "https://github.com/magicien/GLTFSceneKit";\n'
    '\t\t\trequirement = {\n'
    '\t\t\t\tkind = upToNextMajorVersion;\n'
    '\t\t\t\tminimumVersion = 1.5.0;\n'
    '\t\t\t};\n'
    '\t\t};\n'
)
s = s.replace(marker, ref_block + marker)

# 5) XCSwiftPackageProductDependency section
end_marker = '/* End XCSwiftPackageProductDependency section */'
assert end_marker in s
prod_block = (
    f'{IDS["prod"]} /* GLTFSceneKit */ = {{\n'
    '\t\t\tisa = XCSwiftPackageProductDependency;\n'
    f'\t\t\tpackage = {IDS["ref"]} /* XCRemoteSwiftPackageReference "GLTFSceneKit" */;\n'
    '\t\t\tproductName = GLTFSceneKit;\n'
    '\t\t};\n'
)
s = s.replace(end_marker, prod_block + end_marker)

open(p, 'w', encoding='utf-8', newline='\n').write(s)
print('pbxproj patched with GLTFSceneKit SPM dependency')
