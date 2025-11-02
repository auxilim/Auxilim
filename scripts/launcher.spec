# -*- mode: python ; coding: utf-8 -*-

from PyInstaller.utils.hooks import collect_submodules, collect_data_files

hiddenimports = collect_submodules('undetected_chromedriver')
hiddenimports += collect_submodules('selenium')
hiddenimports += collect_submodules('woob.browser.selenium')
hiddenimports += collect_submodules('woob.browser.impersonate')
hiddenimports += collect_submodules('woob.browser.elements')

datas = (
    collect_data_files('selenium') +
    collect_data_files('urllib3') +
    collect_data_files('undetected_chromedriver') + [
        ('C:\\Users\\mouge\\PycharmProjects\\woob\\.venv\\Lib\\site-packages\\selenium-4.32.0.dist-info', 'selenium-4.32.0.dist-info'),
        ('C:\\Users\\mouge\\PycharmProjects\\woob\\.venv\\Lib\\site-packages\\urllib3-1.26.20.dist-info', 'urllib3-1.26.20.dist-info'),
        ('C:\\Users\\mouge\\PycharmProjects\\woob\\.venv\\Lib\\site-packages\\requests_curl-0.1.dist-info', 'requests_curl-0.1.dist-info'),
        ('C:\\Users\\mouge\\PycharmProjects\\woob\\.venv\\Lib\\site-packages\\pycurl-7.45.6.dist-info', 'pycurl-7.45.6.dist-info'),
        ('C:\\Users\\mouge\\PycharmProjects\\woob\\.venv\\Lib\\site-packages\\undetected_chromedriver-3.5.5.dist-info', 'undetected_chromedriver-3.5.5.dist-info')
    ]
)


binaries  = [
    ('C:\\Users\\mouge\\PycharmProjects\\woob\\.venv\\Lib\\site-packages\\tls_client\\dependencies\\tls-client-64.dll', '.')
    ]

print("Hidden imports:")
print(hiddenimports)

a = Analysis(
    ['launcher.py'],
    pathex=['.',  # Collect the libs of auxilim node
    'lib',
    '../woob',
    ],
    binaries=binaries,
    datas=datas,
    hiddenimports=hiddenimports,
    hookspath=['./hooks'],
    hooksconfig={},
    runtime_hooks=[],
    excludes=[],
    noarchive=False,
)
pyz = PYZ(a.pure)

exe = EXE(
    pyz,
    a.scripts,
    a.binaries,
    a.datas,
    [],
    name='AuxilimNode',
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=True,
    upx_exclude=[],
    runtime_tmpdir=None,
    console=False,
    disable_windowed_traceback=True,
    argv_emulation=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
    icon='../assets/logo/icon_launcher.png'
)

exe = EXE(
    pyz,
    a.scripts,
    a.binaries,
    a.datas,
    [],
    name='newRelease',
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=True,
    upx_exclude=[],
    runtime_tmpdir=None,
    console=False,
    disable_windowed_traceback=True,
    argv_emulation=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
    icon='../assets/logo/icon_launcher.png'
)


coll = COLLECT(
    exe,
    a.binaries,
    a.zipfiles,
    a.datas,
    strip=False,
    upx=True,
    upx_exclude=[],
    name='AuxilimNode'
)