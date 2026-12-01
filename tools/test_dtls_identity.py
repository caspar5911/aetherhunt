import json
import os
import shutil
from pathlib import Path
import subprocess
import tempfile
import time

godot = os.environ.get('GODOT_BIN') or shutil.which('godot') or '/home/casparlzk/.local/bin/godot'
root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(prefix='aether-dtls-identity-') as name:
    directory = Path(name)
    server_log = directory/'server.log'
    with server_log.open('w') as log:
        server = subprocess.Popen([godot,'--headless','--max-fps','120','--path',str(root/'game'),
            '--script','res://tests/enet_probe.gd','--','server',str(directory)],stdout=log,stderr=subprocess.STDOUT)
    try:
        port = None
        deadline = time.monotonic()+10
        while time.monotonic() < deadline and not port:
            port = next((x.split()[1] for x in server_log.read_text().splitlines() if x.startswith('READY ')),None)
            time.sleep(.05)
        if not port:
            raise RuntimeError(server_log.read_text())
        client = subprocess.run([godot,'--headless','--max-fps','120','--path',str(root/'game'),
            '--script','res://tests/enet_probe.gd','--','client',str(directory),port,
            'loopback-test-0','1000','wrong.invalid'],capture_output=True,text=True,timeout=8)
        print(client.stdout[-3000:]+client.stderr[-3000:])
        probe = json.loads(next(x[6:] for x in client.stdout.splitlines() if x.startswith('PROBE ')))
        if client.returncode != 1 or probe['sent'] != 0 or probe['failure'] != 'enet_error' or 'TLS handshake error' not in client.stderr:
            raise SystemExit('Wrong-hostname DTLS client unexpectedly admitted')
        print('PASS: trusted certificate with wrong expected hostname cannot join or send input')
    finally:
        server.terminate()
        server.wait(timeout=3)
