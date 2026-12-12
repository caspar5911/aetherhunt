#!/usr/bin/env python3
"""Exercise independent Godot authority and clients on an ephemeral loopback port."""
import argparse
import json
import os
from pathlib import Path
import shutil
import statistics
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]


class Peer:
    def __init__(self, exe, directory, label, script, *args, env=None, rendered=False, resolution="1280x720"):
        self.path = Path(directory) / (label + ".log")
        self.stopped=False
        isolated={**os.environ,**(env or {}),
            "XDG_DATA_HOME":str(Path(directory)/(label+"-data")),
            "AETHERHUNT_LOCAL_PROFILE":str(Path(directory)/(label+"-solo.json"))}
        with self.path.open("w") as log:
            self.proc = subprocess.Popen(
                [exe, *(["--rendering-method","gl_compatibility","--resolution",resolution] if rendered else ["--headless"]), "--max-fps", "60" if rendered else "120", "--path", str(ROOT / "game"),
                 "--script", script, "--", *args], stdout=log, stderr=subprocess.STDOUT,env=isolated)

    def lines(self):
        lines = self.path.read_text(errors="replace").splitlines()
        for i,line in enumerate(lines):
            if "SCRIPT ERROR" in line or line.startswith(("ERROR:","FAIL ")):
                raise RuntimeError("\n".join(lines[i:i+10]))
        if not self.stopped and self.proc.poll() not in (None,0):
            raise RuntimeError(f"{self.path.name} exited {self.proc.returncode}: "+"\n".join(lines[-12:]))
        return lines

    def messages(self):
        result = []
        for line in self.lines():
            if line.startswith("WIRE "):
                try:
                    result.append(json.loads(line[5:]))
                except json.JSONDecodeError:
                    continue  # log writer may be halfway through the last line
        return result

    def stop(self):
        self.stopped=True
        if self.proc.poll() is None:
            self.proc.terminate()
            try:
                self.proc.wait(timeout=3)
            except subprocess.TimeoutExpired:
                self.proc.kill()
                self.proc.wait(timeout=3)


def wait_for(function, description, timeout=12):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        value = function()
        if value:
            return value
        time.sleep(0.04)
    raise TimeoutError(description)


def state_differences(expected, actual, path="$", limit=5):
    """Keep canonical agreement strict, but retain the exact mismatched fields."""
    differences=[]
    if isinstance(expected,dict) and isinstance(actual,dict):
        if expected.keys()!=actual.keys():return [(path+".keys",sorted(expected),sorted(actual))]
        pairs=((key,expected[key],actual[key]) for key in expected)
    elif isinstance(expected,list) and isinstance(actual,list):
        if len(expected)!=len(actual):return [(path+".length",len(expected),len(actual))]
        pairs=((f"[{index}]",left,right) for index,(left,right) in enumerate(zip(expected,actual)))
    else:return [] if expected==actual else [(path,expected,actual)]
    for key,left,right in pairs:
        differences.extend(state_differences(left,right,path+(str(key) if str(key).startswith("[") else "."+str(key)),limit-len(differences)))
        if len(differences)>=limit:break
    return differences


def run(exe, directory, size, mode="boss", client_script="res://tests/network_peer.gd", weapons=None, rendered_clients=False, capture_dir=None, resolution="1280x720", rendered_slots=None, server_script="res://network/authority_server.gd", dtls=None):
    children = []
    failed=False
    weapons=weapons or ("sword_and_shield","aether_staff")
    expected_weapons={weapons[i%len(weapons)] for i in range(size)}
    rendered_slots=set(range(size) if rendered_slots is None else rendered_slots) if rendered_clients else set()
    protected_args=[f"--dtls-ca={dtls['certificate']}"] if dtls else []
    if dtls and server_script=="res://network/authority_server.gd":server_script="res://network/authority_enet_server.gd"

    def renders(label):
        return label=="replacement" and 0 in rendered_slots or label.startswith("client") and int(label[6:]) in rendered_slots

    def launch(label, script, *args):
        peer = Peer(exe, directory, f"{mode}-{size}-{label}", script, *args,
                    rendered=script==client_script and renders(label),resolution=resolution)
        children.append(peer)
        return peer

    try:
        config = ["--field", f"--party-size={size}"] if mode == "field" else ["--species=moss_golem" if size == 4 else "--species=bristleback"]
        server = launch("server", server_script, "0", "--trace", "--fixtures", *config,
            *([f"--certificate={dtls['certificate']}",f"--key={dtls['key']}"] if dtls else []))
        port = wait_for(lambda: next((s.split()[1] for s in server.lines()
                                      if s.startswith("READY ")), None), "server startup")

        legacy = launch("legacy", "res://tests/network_compatibility.gd", port,*protected_args)
        def legacy_refused():
            if "LEGACY_REJECTED" in legacy.lines():
                return True
            if legacy.proc.poll() is not None:
                raise AssertionError("legacy client was not rejected before admission: " + "\n".join(legacy.lines()))
            return False
        wait_for(legacy_refused, "legacy content rejection")

        def connect(label, slot):
            ticket = f"loopback-test-{slot}" + ("-reconnect" if label == "replacement" else "")
            return launch(label, client_script, port, ticket,
                          weapons[slot%len(weapons)], *( ["--field"] if mode == "field" else []),
                          *protected_args,
                          f"--leave-file={Path(directory)/f'{mode}-{size}-{label}.leave'}",
                          *([f"--capture={Path(capture_dir)/f'party-{size}-{label}.png'}",f"--capture-size={resolution}"] if capture_dir is not None and renders(label) else []))

        clients = [connect(f"client{i}", i) for i in range(size)]

        def shared():
            sets = []
            for peer in [server, *clients]:
                states = {m["state"]["tick"]: m["state"] for m in peer.messages()
                          if m.get("type") == "snapshot" and len(m["state"]["hunters"]) == size
                          and {h["weapon_id"] for h in m["state"]["hunters"]} == expected_weapons
                          and (m["state"].get("mode") == "field" and len(m["state"]["creatures"]) == 6
                               and any(c["monster"]["state"] == "dead" or c["generation"] > 1 for c in m["state"]["creatures"])
                               if mode == "field" else m["state"]["monster"]["id"] == ("moss_golem" if size == 4 else "bristleback"))
                          and all(h["ack"] >= 3 and h.get("gear") == dict(weapon="",helm="",body="",boots="")
                                  and (client_script=="res://tests/network_peer.gd" or h["aether"]>0) for h in m["state"]["hunters"])}
                sets.append(states)
            ticks = set.intersection(*(set(s) for s in sets))
            if len(ticks) < 3:
                return None
            for tick in ticks:
                for peer,states in zip(clients,sets[1:]):
                    if states[tick]!=sets[0][tick]:
                        raise ValueError(f"divergent snapshot at {tick} from {peer.path.name}: "+json.dumps(state_differences(sets[0][tick],states[tick])))
            return sorted(ticks)

        ticks = wait_for(shared, "canonical field snapshots after actual defeat" if mode == "field" else "canonical snapshots", timeout=30 if mode == "field" else 12)
        if capture_dir is not None:
            wait_for(lambda:all((Path(capture_dir)/f"party-{size}-client{i}.png").is_file() for i in rendered_slots),"rendered native party captures",timeout=30)
        if size == 4:
            fifth = connect("fifth", 4)
            wait_for(lambda: any(m.get("reason") == "capacity_or_profile" for m in fifth.messages()),
                     "fifth client rejection")

        first = clients[0]
        previous_id = next(m["actor_id"] for m in first.messages() if m.get("type") == "joined")
        first.stop()
        if mode == "field":
            wait_for(lambda: any(m["state"]["tick"] > ticks[-1] and
                                 any(p["id"] == previous_id and not p["connected"] for p in m["state"].get("members",[]))
                                 for m in server.messages() if m.get("type") == "snapshot"), "field reservation after transport loss")
            replacement = connect("replacement", 0)
            joined = wait_for(lambda: next((m for m in replacement.messages() if m.get("type") == "joined"),None), "field reservation rejoin")
            assert joined["actor_id"] == previous_id and joined["resumed"] and joined["next_seq"] > 1, joined
            clients[0] = replacement
            ticks = wait_for(shared,"canonical snapshots after same-actor field rejoin")
            if capture_dir is not None and 0 in rendered_slots:
                wait_for(lambda:(Path(capture_dir)/f"party-{size}-replacement.png").is_file(),"rendered rejoin capture",timeout=30)
            (Path(directory)/f"{mode}-{size}-replacement.leave").touch()
            wait_for(lambda: any(m.get("type") == "left" for m in replacement.messages()), "explicit leave acknowledged")
        wait_for(lambda: any(m["state"]["tick"] > ticks[-1] and
                             all(h["id"] != previous_id for h in m["state"]["hunters"])
                             for m in server.messages() if m.get("type") == "snapshot"),
                 "old actor removal")
        if mode == "boss":
            replacement = connect("replacement", 0)
            wait_for(lambda: any(m.get("type") == "ack" and m.get("seq") == 1 and m["ok"]
                                 for m in replacement.messages()), "reconnect fresh ack")
        samples = [int(line.split()[1]) for peer in clients for line in peer.lines()
                   if line.startswith("LATENCY_US ")]
        return dict(mode=mode, clients=size, transport="dtls" if dtls else "websocket", native_client=client_script!="res://tests/network_peer.gd", rendered_clients=rendered_clients, rendered_slots=sorted(rendered_slots), shared_ticks=ticks[-3:], ack_samples=len(samples),
                    median_ack_ms=statistics.median(samples)/1000,
                    max_ack_ms=max(samples)/1000, reconnect=True, reservation=mode == "field", explicit_leave=mode == "field", actor_removal=True, field_defeat=mode == "field", rejected_fifth=size == 4, legacy_rejected=True)
    except Exception as error:
        failed=True
        evidence=ROOT/"build/verification/network-failures"/str(time.time_ns())
        shutil.copytree(directory,evidence)
        (evidence/"processes.json").write_text(json.dumps([{ "log":p.path.name,"pid":p.proc.pid,"exit_code":p.proc.poll()} for p in children],indent=2)+"\n")
        raise AssertionError(f"{error}; retained network evidence: {evidence}") from error
    finally:
        for peer in reversed(children):
            peer.stop()
        if not failed:
            for peer in children:peer.lines()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN") or shutil.which("godot"))
    parser.add_argument("--output", type=Path, default=ROOT/"build/verification/network.json")
    parser.add_argument("--field-only", action="store_true")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as directory:
        results = [run(args.godot, directory, count, mode) for mode in (("field",) if args.field_only else ("boss","field")) for count in (2,4)]
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(results, indent=2) + "\n")
    print(json.dumps(results))
