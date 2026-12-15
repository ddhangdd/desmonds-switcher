#!/usr/bin/env python3
"""Build Desmond’s Switcher with the Apple Command Line Tools on Apple silicon."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from tempfile import TemporaryDirectory
import argparse, os, plistlib, shutil, subprocess, sys

default_local_cert = 'Desmond Local Code Signing'

def detect_signing_identity():
    env_identity = os.environ.get('DESMOND_SIGN_IDENTITY')
    if env_identity:
        return env_identity
    try:
        out = subprocess.check_output(['security', 'find-identity', '-v', '-p', 'codesigning'], text=True)
        if f'"{default_local_cert}"' in out:
            return default_local_cert
    except (OSError, subprocess.CalledProcessError):
        pass
    return '-'

parser = argparse.ArgumentParser(description='Build Desmond’s Switcher with Apple Command Line Tools.')
parser.add_argument('--quick', action='store_true', help='Unoptimized fast development build (-Onone)')
parser.add_argument('--test', action='store_true', help='Run --self-test against the built binary')
parser.add_argument('--sign', default=None,
                    help='Code-signing identity name, SHA-1, or "-" for ad hoc (defaults to DESMOND_SIGN_IDENTITY, local cert if present, else "-")')
args = parser.parse_args()

os.chdir(Path(__file__).resolve().parent)
run = subprocess.check_call
name = 'Desmond’s Switcher'
bundle_id = 'local.personal.AltTabLocal'
target = 'arm64-apple-macosx14.0'
sr = Path('vendor/ShortcutRecorder/Sources/ShortcutRecorder')
sdk = Path(subprocess.check_output(['xcrun', '--sdk', 'macosx', '--show-sdk-path'], text=True).strip())
private_frameworks = sdk/'System/Library/PrivateFrameworks'
quick = args.quick
sign_identity = args.sign if args.sign is not None else detect_signing_identity()
dest = Path('build')/(name+'.app')
if dest.exists():
    raise SystemExit('Move the previous build out of build/ before rebuilding.')
dest.parent.mkdir(exist_ok=True)

def plist(path, **data):
    path.write_bytes(plistlib.dumps(data))

def resources(app):
    contents = app/'Contents'
    res = contents/'Resources'
    (contents/'MacOS').mkdir(parents=True)
    res.mkdir()
    plist(contents/'Info.plist', CFBundleIdentifier=bundle_id, CFBundleName=name,
          CFBundleExecutable=name, CFBundleDisplayName=name, CFBundlePackageType='APPL',
          CFBundleInfoDictionaryVersion='6.0', CFBundleDevelopmentRegion='en',
          CFBundleShortVersionString='11.11.0', CFBundleVersion='11.11.0', CFBundleIconFile='app.png',
          LSMinimumSystemVersion='14.0', LSUIElement=True, NSPrincipalClass='Desmond.App',
          NSSupportsAutomaticTermination=False, NSSupportsSuddenTermination=False, ATSApplicationFontsPath='',
          NSHumanReadableCopyright='GPL-3.0 license', Domain='alt-tab.app')
    for path in Path('resources/l10n').glob('*.lproj'):
        shutil.copytree(path,res/path.name)
    for path in [*Path('resources/icons').glob('*/*.*'),*Path('resources').glob('*.otf'),
                 *Path('resources').glob('*.md'),Path('LICENCE.md')]:
        shutil.copy2(path,res/path.name)
    shutil.copytree('resources/native-illustrations',res/'native-illustrations')
    recorder = res/'ShortcutRecorder_ShortcutRecorder.bundle/Contents'
    images = recorder/'Resources'
    images.mkdir(parents=True)
    plist(recorder/'Info.plist', CFBundleIdentifier=bundle_id+'.ShortcutRecorder',
          CFBundlePackageType='BNDL', CFBundleDevelopmentRegion='en', CFBundleVersion='1')
    for path in sr.glob('*.lproj'):
        shutil.copytree(path,images/path.name)
    for path in sr.glob('Images.xcassets/*.imageset/*.png'):
        shutil.copy2(path, images/path.name)
    for path in sr.glob('Images.xcassets/*.dataset/info.json'):
        shutil.copy2(path,images/(path.parent.stem+'.json'))
    return contents/'MacOS'/name

def compile_objc(path):
    obj = folder/(path.stem+'.o')
    run(['xcrun','clang','-target',target,'-isysroot',sdk,'-fobjc-arc','-fmodules','-fmodule-name=ShortcutRecorder','-Wno-deprecated-declarations','-Os',
         '-I',sr/'include','-I',sr/'include/ShortcutRecorder','-c',path,'-o',obj])
    return obj

with TemporaryDirectory(dir='build') as tmp:
    folder = Path(tmp)
    app = folder/dest.name
    binary = resources(app)
    with ThreadPoolExecutor(max_workers=4) as pool:
        objects = list(pool.map(compile_objc,[*sorted(sr.glob('*.m')),Path('src/vendors/ObjCExceptionCatcher.m')]))
    swift = sorted(Path('src').rglob('*.swift'))
    print('Compiling',len(swift),'Swift sources',flush=True)
    run(['xcrun','swiftc','-swift-version','5','-target',target,'-sdk',sdk,
         '-module-name','Desmond','-whole-module-optimization','-Onone' if quick else '-Osize',
         '-num-threads','4','-import-objc-header','src/vendors/ObjCExceptionCatcher.h',
         '-I',sr/'include','-F',private_frameworks,'-framework','SkyLight','-framework','Carbon',
         '-framework','AppKit','-framework','ScreenCaptureKit','-Xlinker','-dead_strip',
         *swift,*objects,'-o',binary])
    print('Signing with', 'ad hoc (-)' if sign_identity == '-' else sign_identity, flush=True)
    run(['codesign','--force','--sign',sign_identity,'--timestamp=none',app])
    run(['codesign','--verify','--strict','--deep',app])
    if args.test:
        run([binary,'--self-test'])
    app.rename(dest)
    print('Built',dest)
