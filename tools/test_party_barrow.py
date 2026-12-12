#!/usr/bin/env python3
"""Real-process party barrow: a verified DTLS authority on Thornveil Barrow and two native party clients that walk
and fight through the real screen. Proves the barrow world reaches the clients, the Warden wakes only after the
nine chambers' monsters fall, and the party wins. Creature health is cut by the test authority for run time."""
import argparse
import json
import tempfile
from pathlib import Path
from test_network import Peer,wait_for,ROOT
from test_party_enet import certificate

def barrow_run(exe,directory,size=2):
    tls=certificate(directory/"tls")
    peers=[]
    try:
        server=Peer(exe,directory,"server","res://tests/party_barrow_authority.gd","0","--trace","--fixtures","--field",
            "--world=thornveil_barrow",f"--party-size={size}",f"--certificate={tls['certificate']}",f"--key={tls['key']}")
        peers.append(server)
        port=wait_for(lambda:next((s.split()[1] for s in server.lines() if s.startswith("READY ")),None),"barrow authority startup")
        clients=[Peer(exe,directory,f"client{i}","res://tests/party_barrow_peer.gd",port,f"loopback-test-{i}",
            ("sword_and_shield","crusher")[i%2],"--field",f"--dtls-ca={tls['certificate']}") for i in range(size)]
        peers.extend(clients)
        def barrow_events():
            return [json.loads(s[7:]) for s in server.lines() if s.startswith("BARROW ")]
        result=wait_for(lambda:next((e for e in barrow_events() if e["type"]=="result"),None),"barrow result",timeout=240)
        events=barrow_events()
        kills=[e for e in events if e["type"]=="field_kill"]
        awake=[e for e in events if e["type"]=="boss_awakened"]
        assert result["result"]=="won",result
        assert sorted(e["spawn"] for e in kills)==list(range(1,10)),kills
        assert len(awake)==1 and awake[0]["tick"]>=max(e["tick"] for e in kills),"the Warden woke before the chambers were cleared"
        def client_saw():
            snaps=[m["state"] for c in clients for m in c.messages() if m.get("type")=="snapshot"]
            return all(any(s.get("world_id")=="thornveil_barrow" for s in [m["state"] for m in c.messages() if m.get("type")=="snapshot"]) for c in clients) and snaps
        wait_for(client_saw,"barrow snapshots at every client")
        for c in clients:c.lines()
        return dict(clients=size,transport="dtls",world="thornveil_barrow",ordinary_kills=len(kills),warden_awake_tick=awake[0]["tick"],result=result["result"],result_tick=result["tick"])
    finally:
        for p in peers:p.stop()

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--godot",required=True)
    args=parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="aether-party-barrow-") as d:
        print(json.dumps(barrow_run(args.godot,Path(d))))
