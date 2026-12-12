#!/usr/bin/python3 -I
"""Small offline checks. Engine/model downloads belong to explicit extended tests."""
import hashlib
import json
import os
from pathlib import Path
import re
import runpy
import signal
import socket
import subprocess
import sys
import tempfile
import time


def require(ok, message):
    if not ok:
        raise RuntimeError(message)


def call(stage, argv, *, expected=0, timeout=80):
    result = subprocess.run(argv, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            text=True, timeout=timeout)
    if result.returncode != expected:
        print(f'qupath-smoke: stage={stage} exit={result.returncode}', file=sys.stderr)
        print('\n'.join(result.stdout.splitlines()[-50:]), file=sys.stderr)
        raise RuntimeError('unexpected exit in ' + stage)
    return result.stdout


def identity():
    text = call('version', ['QuPath', '--version'])
    require('QuPath v0.7.1' in text.splitlines() and 'Latest commit tag: "e0df3f6"' in text.splitlines(), text)
    require('convert-ome' in call('help', ['QuPath', '--help']), 'CLI help missing')
    require('Runs script for a given image or project.' in call('script-help', ['QuPath', 'script', '--help']), 'script help missing')
    require('OME-Zarr' in call('convert-help', ['QuPath', 'convert-ome', '--help']), 'conversion help missing')
    require('QuPath desktop' in call('gui-help', ['qupath-gui', '--help']), 'GUI help missing')
    require('explicit' in call('resource-help', ['qupath-resources', '--help']), 'resource help missing')
    for name in ['qupath-extension-bioformats-0.7.1.jar', 'qupath-extension-openslide-0.7.1.jar',
                 'qupath-extension-djl-0.4.2.jar', 'qupath-extension-training-0.1.0.jar',
                 'LICENSE', 'licenses/THIRD-PARTY.txt']:
        require((Path('/opt/QuPath/lib/app') / name).stat().st_size > 0, name)
    source = Path('/usr/share/qupath-source/qupath-v0.7.1-source.tar.gz')
    require(hashlib.sha256(source.read_bytes()).hexdigest() == 'cc9e3345a6f2be3e81d44615712e829660101baccaeb089178b55f1ffed54f2a', 'source identity')
    require('upstream_commit=e0df3f61c833a728e72a79d388251fcbb2c9a0be' in Path('/usr/share/qupath-taffish/source.txt').read_text().splitlines(), 'commit identity')
    require('not found' not in call('ldd', ['ldd', '/opt/QuPath/bin/QuPath']), 'missing runtime library')


def core(work):
    props = ['-Duser.home=' + str(work / 'home'), '-Djava.util.prefs.userRoot=' + str(work / 'prefs')]
    cli = ['QuPath'] + props
    source = work / 'input 中文 with spaces.png'
    output = work / 'output image.ome.tif'
    script = ('def img=new java.awt.image.BufferedImage(512,384,java.awt.image.BufferedImage.TYPE_INT_RGB); '
              'def g=img.createGraphics(); g.setColor(java.awt.Color.WHITE); g.fillRect(0,0,512,384); '
              'g.setColor(java.awt.Color.RED); g.fillOval(64,64,180,180); g.dispose(); '
              'javax.imageio.ImageIO.write(img,"PNG",new File(args[0])); println("QUPATH_SCRIPT_OK")')
    require('QUPATH_SCRIPT_OK' in call('synthetic-image', cli + ['script', '-a', str(source), '-c', script]).splitlines(), 'script output missing')
    probe = 'println("IMAGE_SIZE="+getCurrentServer().getWidth()+"x"+getCurrentServer().getHeight())'
    require('IMAGE_SIZE=512x384' in call('image-read', cli + ['script', '--image', str(source), '-c', probe]).splitlines(), 'image size mismatch')
    call('ome-tiff', cli + ['convert-ome', str(source), str(output), '--overwrite', '--no-parallelize', '--tile-size', '128', '--compression', 'LZW'])
    require(output.read_bytes()[:4] in (b'II*\x00', b'MM\x00*'), 'not a TIFF')
    require('IMAGE_SIZE=512x384' in call('tiff-read', cli + ['script', '--image', str(output), '-c', probe]).splitlines(), 'OME TIFF size mismatch')
    zarr = work / 'output image.ome.zarr'
    call('ome-zarr', cli + ['convert-ome', str(source), str(zarr), '--overwrite', '--no-parallelize', '--tile-size', '128'])
    require(zarr.is_dir() and any(zarr.rglob('*')), 'OME Zarr output missing')
    require('IMAGE_SIZE=512x384' in call('zarr-read', cli + ['script', '--image', str(zarr), '-c', probe]).splitlines(), 'OME Zarr size mismatch')


def gui(work, early=False):
    log = work / 'session.log'
    logs = work / 'logs'
    number = 19 if early else 18
    port, vnc = 5800 + number, 5900 + number
    argv = ['qupath-gui', '--demo', '--bind-address', '127.0.0.1', '--display', ':' + str(number),
            '--port', str(port), '--vnc-port', str(vnc), '--log-dir', str(logs), '--startup-timeout', '100']
    child = None
    try:
        with log.open('wb') as stream:
            child = subprocess.Popen(argv, stdout=stream, stderr=subprocess.STDOUT, start_new_session=True)
            deadline = time.monotonic() + (15 if early else 110)
            marker = 'starting;' if early else 'ready;'
            while marker not in log.read_text(errors='replace'):
                require(child.poll() is None, 'GUI exited before ' + marker)
                require(time.monotonic() < deadline, 'GUI timeout before ' + marker)
                time.sleep(0.05)
            child.send_signal(signal.SIGINT if early else signal.SIGTERM)
            code = child.wait(timeout=15)
        text = log.read_text(errors='replace')
        require(code == (130 if early else 143), 'GUI signal exit=' + str(code))
        require('stopped; owned' in text and 'cleanup incomplete' not in text, 'cleanup not confirmed')
        require('no TLS' in text and 'SSH:' in text and 'Ctrl-C' in text, 'startup instructions missing')
        if early:
            require('ready;' not in text, 'early interrupt was too late')
        for root in logs.iterdir():
            require(not (root / 'home').exists() and not (root / 'web').exists(), 'private state remains')
            if (root / 'processes.json').exists():
                for pid in json.loads((root / 'processes.json').read_text()).values():
                    require(not Path('/proc', str(pid)).exists(), 'owned child remains: ' + str(pid))
        for path in (Path('/tmp/.X' + str(number) + '-lock'), Path('/tmp/.X11-unix/X' + str(number))):
            require(not os.path.lexists(path), 'X11 endpoint remains')
        for p in (port, vnc):
            with socket.socket() as check:
                check.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
                check.bind(('127.0.0.1', p))
    except BaseException:
        if log.exists():
            print(log.read_text(errors='replace')[-16000:], file=sys.stderr)
        if logs.exists():
            for item in logs.glob('*/*.log'):
                print(str(item) + '\n' + item.read_text(errors='replace')[-6000:], file=sys.stderr)
        raise
    finally:
        if child is not None and child.poll() is None:
            child.terminate()
            try:
                child.wait(timeout=15)
            except subprocess.TimeoutExpired:
                child.kill(); child.wait(timeout=5)


def errors():
    for args in (['--unknown'], ['--geometry', 'invalid'], ['--port'], ['--port', '0'],
                 ['--port', '65536'], ['--demo', '--', '--image', 'missing.svs'], ['--allow-network']):
        require('error:' in call('invalid-gui-args', ['qupath-gui'] + args, expected=2), 'error diagnostic missing')
    for args in (['install'], ['verify']):
        require('error:' in call('invalid-resource-args', ['qupath-resources'] + args, expected=2), 'resource error diagnostic missing')


def resources(work):
    module = runpy.run_path('/usr/local/bin/qupath-resources')
    source = work / 'source'; source.mkdir()
    root = work / 'resources'; root.mkdir(mode=0o755); root.chmod(0o755)
    payload = b'TAFFISH synthetic fixture; not a scientific model\n'
    (source / 'model.pt').write_bytes(payload)
    checksum = hashlib.sha256(payload).hexdigest()
    recipe = dict(schema='taffish.qupath.recipe.v1', id='synthetic', version='1',
                  source='https://example.invalid/fixture', license='CC0-1.0 synthetic test data only',
                  files=[dict(name='model.pt', url='https://example.invalid/model.pt', size=len(payload), sha256=checksum,
                              compression='none', output_size=len(payload), output_sha256=checksum)],
                  binding=dict(kind='model', format='torchscript'))
    module['recipe_validate'](recipe)
    module['install'](root, recipe, source, 1024**2)
    module['install'](root, recipe, source, 1024**2)
    module['verify_root'](root)
    target = root / 'synthetic--1/model.pt'
    target.write_bytes(b'bad')
    try:
        module['verify_root'](root)
    except ValueError:
        pass
    else:
        raise RuntimeError('corrupt resource accepted')
    target.write_bytes(payload)
    module['verify_root'](root)


def main():
    mode = sys.argv[1] if len(sys.argv) == 2 else ''
    if mode in ('buildtime', 'identity'):
        identity()
    elif mode == 'errors':
        errors()
    elif mode in ('core', 'gui', 'gui-interrupt', 'resources'):
        with tempfile.TemporaryDirectory(prefix='qupath-smoke-') as temporary:
            work = Path(temporary)
            if mode == 'core': core(work)
            elif mode == 'resources': resources(work)
            else: gui(work, early=mode == 'gui-interrupt')
    else:
        raise RuntimeError('usage: qupath-smoke {buildtime|identity|core|gui|gui-interrupt|errors|resources}')
    print('QUPATH_SMOKE_PASS ' + mode)


if __name__ == '__main__':
    try:
        main()
    except Exception as error:
        print('qupath-smoke: FAILED: ' + repr(error), file=sys.stderr)
        sys.exit(1)
