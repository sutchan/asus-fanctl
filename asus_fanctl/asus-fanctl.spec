# -*- mode: python ; coding: utf-8 -*-
import os

_spec_dir = os.path.dirname(os.path.abspath(SPECPATH))
_project_dir = os.path.dirname(_spec_dir)

a = Analysis(
    ['main.py'],
    pathex=[_spec_dir, _project_dir],
    binaries=[],
    datas=[
        ('wwwroot', 'wwwroot'),
    ],
    hiddenimports=[
        'loguru',
        'fastapi',
        'uvicorn',
        'tomllib',
        'tomli_w',
        'asyncio',
        'apscheduler',
        'apscheduler.schedulers.background',
    ],
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],
    excludes=[],
    noarchive=False,
    optimize=0,
)
pyz = PYZ(a.pure)

exe = EXE(
    pyz,
    a.scripts,
    a.binaries,
    a.datas,
    [],
    name='asus-fanctl',
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=True,
    upx_exclude=[],
    runtime_tmpdir=None,
    console=True,
    disable_windowed_traceback=False,
    argv_emulation=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
)
