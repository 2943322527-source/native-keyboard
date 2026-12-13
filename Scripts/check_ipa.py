#!/usr/bin/env python3
"""Check unsigned package structure; cannot validate device registration/signature."""
import sys, zipfile, plistlib
with zipfile.ZipFile(sys.argv[1]) as z:
    names = set(z.namelist())
    apps = [n for n in names if n.startswith('Payload/') and n.count('/') == 2 and n.endswith('.app/Info.plist')]
    assert len(apps) == 1, apps
    app = apps[0].removesuffix('Info.plist')
    parent = plistlib.loads(z.read(apps[0]))
    ext = app + 'PlugIns/NativeKeysKeyboard.appex/'
    p = plistlib.loads(z.read(ext+'Info.plist'))
    attrs = p['NSExtension']['NSExtensionAttributes']
    assert p['NSExtension']['NSExtensionPointIdentifier'] == 'com.apple.keyboard-service'
    assert p['NSExtension']['NSExtensionPrincipalClass'] == 'NativeKeysKeyboard.KeyboardController'
    assert attrs['PrimaryLanguage'] == 'zh-Hans' and attrs['RequestsOpenAccess'] is False
    assert p['CFBundlePackageType'] == 'XPC!'
    assert p['CFBundleIdentifier'].startswith(parent['CFBundleIdentifier']+'.')
    assert p['CFBundleVersion'] == parent['CFBundleVersion']
    assert p['CFBundleShortVersionString'] == parent['CFBundleShortVersionString']
    for file in (app+parent['CFBundleExecutable'], ext+p['CFBundleExecutable'], ext+'Pinyin.tsv', ext+'DictionaryLicense.txt'):
        assert file in names and z.getinfo(file).file_size > 0, file
    print('PASS: embedded keyboard extension, executable, metadata, version, bundle ID prefix, dictionary and license.')
    print('Host:', parent['CFBundleIdentifier'], 'Extension:', p['CFBundleIdentifier'])
    print('Unsigned archive check only. SideStore signing and iOS registration not verified.')
