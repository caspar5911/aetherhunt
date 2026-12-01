"""Root-only launcher. Every qdisc is contained in a fresh unshared net namespace."""
import argparse
import json
import math
import os
import pwd
import shutil
from pathlib import Path
import statistics
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
GODOT = os.environ.get('GODOT_BIN') or shutil.which('godot') or '/home/casparlzk/.local/bin/godot'

def scan(path):
    data = path.read_text(errors='replace')
    if 'SCRIPT ERROR' in data or any(x.startswith('ERROR:') for x in data.splitlines()):
        raise RuntimeError(data[-4000:])
    return data

def worker(parent_ns, rtt, loss, duration, project, run_user):
    if os.readlink('/proc/self/ns/net') == parent_ns:
        raise RuntimeError('Refusing to modify a nonisolated network namespace')
    subprocess.run(['ip', 'link', 'set', 'lo', 'up'], check=True)
    subprocess.run(['tc', 'qdisc', 'add', 'dev', 'lo', 'root', 'netem',
                    'delay', f'{rtt / 2:g}ms', 'loss', f'{loss:g}%'], check=True)
    measured = subprocess.run(['runuser', '-u', run_user, '--', sys.executable,
        __file__, '--measure', str(rtt), str(loss), str(duration), str(project)], capture_output=True, text=True,
        timeout=duration / 1000 + 50)
    if measured.returncode:
        raise RuntimeError(measured.stderr + measured.stdout)
    result = json.loads(next(x[7:] for x in measured.stdout.splitlines() if x.startswith('RESULT ')))
    result['netem_stats'] = subprocess.run(['tc', '-s', 'qdisc', 'show', 'dev', 'lo'],
        capture_output=True, text=True, check=True).stdout
    if (rtt, loss) != (100, 2) or duration < 60000:
        result['criterion_pass'] = None
    return result

def measure(rtt, loss, duration, project):
    procs = []
    with tempfile.TemporaryDirectory(prefix='aether-netem-') as directory:
        directory = Path(directory)
        def launch(name, script, *args):
            path = directory / f'{name}.log'
            with path.open('w') as log:
                proc = subprocess.Popen([GODOT, '--headless', '--max-fps', '120', '--path',
                    str(project / 'game'), '--script', script, '--', *map(str, args)],
                    stdout=log, stderr=subprocess.STDOUT,
                    env={**os.environ, 'XDG_DATA_HOME': str(directory / ('data-' + name))})
            procs.append((proc, path))
            return proc, path
        try:
            server, log = launch('authority', 'res://tests/enet_probe.gd', 'server', directory)
            deadline = time.monotonic() + 15
            port = None
            while port is None and time.monotonic() < deadline:
                port = next((x.split()[1] for x in scan(log).splitlines() if x.startswith('READY ')), None)
                if server.poll() is not None:
                    raise RuntimeError('Authority exited: ' + scan(log))
                time.sleep(.05)
            if not port:
                raise TimeoutError('Authority startup')
            clients = [launch(f'client-{i}', 'res://tests/enet_probe.gd', 'client', directory, port,
                              f'loopback-test-{i}', duration) for i in range(4)]
            deadline = time.monotonic() + duration / 1000 + 35
            for proc, _ in clients:
                proc.wait(timeout=max(1, deadline - time.monotonic()))
            results = []
            for proc, path in clients:
                content = scan(path)
                line = next((x[6:] for x in content.splitlines() if x.startswith('PROBE ')), None)
                if not line:
                    raise RuntimeError('Probe omitted results: ' + content[-3000:])
                result = json.loads(line)
                samples = sorted(result.pop('samples_ms'))
                result.update(exit_code=proc.returncode, ack_samples=len(samples),
                    median_ms=statistics.median(samples) if samples else None,
                    p95_ms=samples[math.ceil(len(samples)*.95)-1] if samples else None,
                    max_ms=max(samples) if samples else None,
                    stalls_over_250_ms=sum(x > 250 for x in samples))
                results.append(result)
            scan(log)
            return dict(rtt_ms=rtt, packet_loss_percent=loss,
                        mechanism='ENet with verified DTLS; Linux tc netem isolated loopback; half delay each direction; 20ms ack retries',
                        duration_ms=duration, clients=results,
                        criterion_pass=(rtt == 100 and loss == 2 and all(
                            x['failure'] == '' and x['pending'] == 0 and x['p95_ms'] is not None
                            and x['p95_ms'] <= 150 and x['stalls_over_250_ms'] <= duration / 60000
                            for x in results)))
        finally:
            for proc, _ in reversed(procs):
                if proc.poll() is None:
                    proc.terminate()
                    try:
                        proc.wait(timeout=3)
                    except subprocess.TimeoutExpired:
                        proc.kill()
                        proc.wait(timeout=3)

def main():
    if len(sys.argv) > 1 and sys.argv[1] == '--measure':
        print('RESULT ' + json.dumps(measure(int(sys.argv[2]), float(sys.argv[3]), int(sys.argv[4]), Path(sys.argv[5]))))
        return
    if len(sys.argv) > 1 and sys.argv[1] == '--worker':
        print('RESULT ' + json.dumps(worker(sys.argv[2], int(sys.argv[3]), float(sys.argv[4]), int(sys.argv[5]), Path(sys.argv[6]), sys.argv[7])))
        return
    parser = argparse.ArgumentParser()
    parser.add_argument('--duration-ms', type=int, default=60000)
    parser.add_argument('--cases', default='0:0,0:1,0:5,100:2,200:1,200:5')
    parser.add_argument('--output', type=Path, default=ROOT / 'build/verification/enet-dtls-netem.json')
    parser.add_argument('--project', type=Path, default=ROOT)
    parser.add_argument('--run-user', help='Unprivileged account; defaults to project owner')
    args = parser.parse_args()
    args.project = args.project.resolve()
    run_user = args.run_user or pwd.getpwuid(args.project.stat().st_uid).pw_name
    if pwd.getpwnam(run_user).pw_uid == 0 or not 1000 <= args.duration_ms <= 600000:
        parser.error('Require unprivileged game user and duration1000..600000ms')
    cases = [tuple(map(int, case.split(':'))) for case in args.cases.split(',')]
    if not cases or any(not (0 <= rtt <= 2000 and 0 <= loss <= 50) for rtt, loss in cases):
        parser.error('Require RTT0..2000ms and loss0..50%')
    if os.getuid() != 0:
        raise RuntimeError('Launch as WSL root; only isolated worker configures netem')
    args.output.parent.mkdir(parents=True, exist_ok=True)
    results = []
    for rtt, loss in cases:
        run = subprocess.run(['unshare', '--net', '--', sys.executable, __file__, '--worker',
            os.readlink('/proc/self/ns/net'), str(rtt), str(loss), str(args.duration_ms), str(args.project), run_user],
            capture_output=True, text=True, timeout=args.duration_ms / 1000 + 65)
        print(f'case RTT={rtt} loss={loss}: exit={run.returncode}', flush=True)
        if run.returncode:
            result = dict(rtt_ms=rtt, packet_loss_percent=loss, error=run.stderr[-3000:] + run.stdout[-1000:])
        else:
            result = json.loads(next(x[7:] for x in run.stdout.splitlines() if x.startswith('RESULT ')))
        results.append(result)
        args.output.write_text(json.dumps(results, indent=2) + '\n')
        print('p95_ms=' + str([c.get('p95_ms') for c in result.get('clients', [])]) +
              ' stalls=' + str([c.get('stalls_over_250_ms') for c in result.get('clients', [])]), flush=True)
    print('Wrote ' + str(args.output), flush=True)
    raise SystemExit(1 if any('error' in r or r.get('criterion_pass') is False or any(
        c.get('exit_code') != 0 for c in r.get('clients', [])) for r in results) else 0)

if __name__ == '__main__':
    main()
