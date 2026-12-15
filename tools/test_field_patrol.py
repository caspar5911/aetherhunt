#!/usr/bin/env python3
"""Original-HP two-client DTLS patrol through native controls, trusted settlement and exact final-kill replay."""
import argparse
import json
import os
import secrets
import subprocess
import sys
import tempfile
from pathlib import Path

from test_network import Peer, ROOT, wait_for
from test_party_enet import certificate

sys.path.insert(0, str(ROOT / "services/progression"))
from store import Store


def run(exe, directory):
    tls = certificate(directory / "tls")
    db = directory / "patrol.db"
    scope = "patrol-trusted"
    owners = ["patrol-one", "patrol-two"]
    store = Store(db)
    try:
        tickets = [store.issue_ticket(owner, scope, lifetime=120) for owner in owners]
    finally:
        store.close()
    env = {**os.environ, "AETHERHUNT_AUTHORITY_TOKEN": secrets.token_urlsafe(40), "AETHERHUNT_HUNT_SCOPE": scope,
           "AETHERHUNT_DTLS_CERTIFICATE": tls["certificate"], "AETHERHUNT_DTLS_KEY": tls["key"]}
    peers = []
    service = subprocess.Popen([sys.executable, str(ROOT / "services/progression/server.py"), "--db", str(db)],
                               env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    try:
        line = service.stdout.readline()
        assert line.startswith("READY "), "trusted service did not start"
        env["AETHERHUNT_PROGRESSION_PORT"] = line.split()[1]
        server = Peer(exe, directory, "authority", "res://network/authority_enet_server.gd", "0", "--field",
                      "--party-size=2", f"--certificate={tls['certificate']}", f"--key={tls['key']}", env=env)
        peers.append(server)
        port = wait_for(lambda: next((s.split()[1] for s in server.lines() if s.startswith("READY ")), None), "patrol authority startup")
        clients = [Peer(exe, directory, f"client-{i}", "res://tests/party_patrol_peer.gd", port, tickets[i],
                        ("sword_and_shield", "crusher")[i], "--field", f"--dtls-ca={tls['certificate']}") for i in range(2)]
        peers.extend(clients)
        wait_for(lambda: all("PATROL_VIEW 6" in c.lines() for c in clients), "both native patrol views complete", timeout=240)

        def saved():
            store = Store(db)
            try:
                profiles = [store.profile(owner) for owner in owners]
                return profiles if all(p and p["inventory"].get("bristleback_part") == 1 for p in profiles) else None
            finally:
                store.close()

        profiles = wait_for(saved, "patrol bonus persisted for both owners", timeout=20)
        store = Store(db)
        try:
            for owner, p in zip(owners, profiles):
                assert p["adventure"]["xp"] == 180, (owner, p["adventure"])
                assert p["wins"] == 0
                assert len(p["hunts"][scope]["nodes"]) == 6
                for species in ("bristleback", "bogfrog", "sporeling"):
                    assert p["inventory"][species + "_part"] == 1
                paid = [(op, entry) for op, entry in p["ledger"].items() if entry["receipt"]["rewards"].get("bristleback_part")]
                assert len(paid) == 1, paid
                op, entry = paid[0]
                payload = json.loads(entry["binding"])["payload"]
                receipt = store.commit(owner, op, "field_kill", payload, p["revision"] - 1, p, entry["receipt"])
                assert receipt == entry["receipt"] and store.profile(owner) == p, "lost-ACK replay changed saved rewards"
        finally:
            store.close()
        for peer in peers:
            peer.lines()  # Scan diagnostics in every child, not only the clients.
        for client in clients:
            hp = next(json.loads(line[14:]) for line in client.lines() if line.startswith("PATROL_MAX_HP "))
            assert hp == [170] * 6, hp
        return {"world": "emerald_forest", "clients": 2, "original_monster_hp": True,
                "saved_xp": [p["adventure"]["xp"] for p in profiles], "parts_each": 3, "exact_retry": True}
    finally:
        for peer in peers:
            peer.stop()
        service.terminate()
        service.wait(timeout=10)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", required=True)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="aether-patrol-") as directory:
        print(json.dumps(run(args.godot, Path(directory))))
