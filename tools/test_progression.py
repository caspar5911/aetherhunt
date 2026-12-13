#!/usr/bin/env python3
"""Isolated real-process solo relaunch plus Godot authority -> authenticated SQLite service."""
import argparse
import json
import os
from pathlib import Path
import secrets
import socket
import subprocess
import time
import sys
import tempfile
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"services/progression"))
from store import Store
import slow_store_relay # (AETHERHUNT_TEST_SLOW_STORE: hold back some store replies)

def godot(exe,script,*args,env=None,rendered=False):
    command = [exe,*([] if rendered else ["--headless"]),"--rendering-method","gl_compatibility","--fixed-fps","60","--path",str(ROOT/"game"),"-s",script,"--",*map(str,args)]
    result = subprocess.run(command,capture_output=True,text=True,timeout=180,env=env)
    # The trusted store gives each request 100 ms; on a slow shared runner a late ack makes the operator
    # recovery tool ask for the exact same command again. Do what it says (only for that message).
    attempts = 1
    while script.endswith("recover_interrupted_hunt.gd") and result.returncode and "retry the exact command" in result.stderr and attempts < 5:
        print(f"RETRY recovery after: {result.stderr.strip().splitlines()[-1]}")
        time.sleep(2.5) # (past the store client's 2 s backoff)
        result = subprocess.run(command,capture_output=True,text=True,timeout=180,env=env)
        attempts += 1
    print(result.stdout,end="")
    if result.returncode or "SCRIPT ERROR" in result.stderr or "ERROR:" in result.stderr or "FAIL " in result.stderr:
        raise AssertionError(result.stderr+result.stdout)

def request(port,token,method,args):
    with socket.create_connection(("127.0.0.1",port),timeout=3) as sock:
        sock.sendall((json.dumps({"token":token,"method":method,"args":args})+"\n").encode())
        return json.loads(sock.makefile("rb").readline())

def recovery_refused(exe,env,*args):
    result = subprocess.run([exe,"--headless","--path",str(ROOT/"game"),"-s","res://network/recover_interrupted_hunt.gd","--",*args],capture_output=True,text=True,env=env,timeout=10)
    assert result.returncode != 0 and "SCRIPT ERROR" not in result.stderr,result.stdout+result.stderr

def run(exe,rendered=False):
    captures = ROOT/"build/verification/progression"
    captures.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="aetherhunt-progression-") as directory:
        path = Path(directory)
        profile = path/"solo.json"
        godot(exe,"res://tests/progression_e2e.gd",profile,captures)
        godot(exe,"res://tests/progression_e2e.gd",profile,"--verify")
        if rendered:
            godot(exe,"res://tests/capture_progression.gd",path/"capture.json",captures,rendered=True)
        db = path/"online.db"
        store = Store(db)
        scope = "fixture-hunt-"+secrets.token_hex(8)
        ticket = store.issue_ticket("fixture-alice",scope)
        store.close()
        env = {**os.environ,"AETHERHUNT_AUTHORITY_TOKEN":secrets.token_urlsafe(40),"AETHERHUNT_HUNT_SCOPE":scope,"AETHERHUNT_FIXTURE_TICKET":ticket}
        ack_proof = path/"lost-finish-ack.json"
        field_ack_proof = path/"lost-field-ack.json"
        # Same production handler/storage, with one committed finish ACK deliberately lost.
        server = subprocess.Popen([sys.executable,str(ROOT/"tools/fixtures/lost_finish_ack_server.py"),"--db",str(db),"--proof",str(ack_proof),"--field-proof",str(field_ack_proof)],env=env,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
        try:
            line = server.stdout.readline()
            if not line.startswith("READY "): raise AssertionError("trusted service refused startup")
            port = int(line.split()[1])
            env["AETHERHUNT_PROGRESSION_PORT"] = str(slow_store_relay.wrap(port))
            assert not request(port,"wrong","profile",{"owner":"fixture-alice"})["ok"]
            assert not request(port,env["AETHERHUNT_AUTHORITY_TOKEN"],"grant",{"owner":"fixture-alice"})["ok"]
            assert not request(port,env["AETHERHUNT_AUTHORITY_TOKEN"],"redeem",{"ticket":ticket,"scope":scope,"owner":"impersonator"})["ok"]
            godot(exe,"res://tests/progression_authority.gd",env=env)
            assert json.loads(ack_proof.read_text()) == {"dropped":True,"durable_wins_before_ack":1}
            print("Lost finish ACK: durable win confirmed before ACK; authority recovered and crafted once")
            godot(exe,"res://tests/progression_lifecycle.gd","disconnect",env=env)
            godot(exe,"res://tests/progression_lifecycle.gd","crash",env=env)
            godot(exe,"res://tests/progression_lifecycle.gd","blocked",env=env)
            recovery_refused(exe,env,"fixture-crash","crashed-scope")
            recovery_refused(exe,env,"fixture-crash","wrong-scope","--confirm-authority-stopped")
            godot(exe,"res://network/recover_interrupted_hunt.gd","fixture-crash","crashed-scope","--confirm-authority-stopped",env=env)
            godot(exe,"res://network/recover_interrupted_hunt.gd","fixture-crash","crashed-scope","--confirm-authority-stopped",env=env)
            godot(exe,"res://tests/progression_lifecycle.gd","admit",env=env)
            godot(exe,"res://tests/field_progression_authority.gd",env=env)
            assert json.loads(field_ack_proof.read_text()) == {"dropped":True,"durable_xp_before_ack":20}
            print("Lost field ACK: durable20XP confirmed before ACK; ordered retry committed five defeats once")
            godot(exe,"res://tests/field_progression_authority.gd","--party",env=env)
            godot(exe,"res://tests/field_progression_authority.gd","--interrupt",env=env)
            godot(exe,"res://network/recover_interrupted_hunt.gd","fixture-field","field-interrupted","--confirm-authority-stopped",env=env)
            godot(exe,"res://tests/field_progression_authority.gd","--verify",env=env)
            godot(exe,"res://network/recover_interrupted_hunt.gd","fixture-alice",scope,"--confirm-authority-stopped",env=env)
            store = Store(db)
            before = store.profile("fixture-alice")
            assert before["wins"] == 1 and len(before["items"]) == 1
            with store.db:
                store.db.execute("CREATE TRIGGER fail_write BEFORE INSERT ON ledger BEGIN SELECT RAISE(ABORT,'fixture'); END")
            store.close()
            failed = request(port,env["AETHERHUNT_AUTHORITY_TOKEN"],"commit",{"owner":"fixture-alice","op":"write-failure","type":"equip","payload":{},"expected":before["revision"],"profile":{**before,"revision":before["revision"]+1},"receipt":{}})
            assert not failed["ok"],"write failure must not acknowledge success"
        finally:
            server.terminate()
            server.communicate(timeout=5)
        with socket.socket() as reservation:
            reservation.bind(("127.0.0.1",0))
            retry_port = reservation.getsockname()[1]
        env["AETHERHUNT_PROGRESSION_PORT"] = str(slow_store_relay.wrap(retry_port))
        peer = subprocess.Popen([exe,"--headless","--path",str(ROOT/"game"),"-s","res://tests/progression_retry.gd"],env=env,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
        while True:
            line = peer.stdout.readline()
            if line.startswith("READY_RETRY"): break
            if not line: raise AssertionError("outage test did not reach pending state: "+peer.stderr.read())
        server = subprocess.Popen([sys.executable,str(ROOT/"services/progression/server.py"),"--db",str(path/"retry.db"),"--port",str(retry_port)],env=env,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
        try:
            assert server.stdout.readline().startswith("READY ")
            output,error = peer.communicate(timeout=15)
            assert peer.returncode == 0 and "FAIL " not in error and "SCRIPT ERROR" not in error,error+output
            print(output,end="")
            retry_store = Store(path/"retry.db")
            assert retry_store.profile("fixture-retry")["revision"] == 1
            assert retry_store.db.execute("SELECT count(*) FROM ledger").fetchone()[0] == 1
            retry_store.close()
        finally:
            server.terminate()
            server.communicate(timeout=5)
            if peer.poll() is None:
                peer.kill()
                peer.communicate(timeout=5)
        # Restart actual service; previously acknowledged profile survives.
        server = subprocess.Popen([sys.executable,str(ROOT/"services/progression/server.py"),"--db",str(db)],env=env,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
        try:
            port = int(server.stdout.readline().split()[1])
            env["AETHERHUNT_PROGRESSION_PORT"] = str(slow_store_relay.wrap(port))
            godot(exe,"res://tests/field_progression_authority.gd","--verify",env=env)
            result = request(port,env["AETHERHUNT_AUTHORITY_TOKEN"],"profile",{"owner":"fixture-alice"})
            assert result["ok"] and result["profile"] == before
            assert not request(port,env["AETHERHUNT_AUTHORITY_TOKEN"],"redeem",{"ticket":ticket,"scope":scope})["ok"]
        finally:
            server.terminate()
            server.communicate(timeout=5)
    print("Real-process progression: solo hunt/Forge/combat/relaunch + trusted authority/service restart passed")

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot",required=True)
    parser.add_argument("--rendered",action="store_true")
    args = parser.parse_args()
    run(args.godot,args.rendered)
