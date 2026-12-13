#!/usr/bin/env python3
"""Real-process party barrow: a verified DTLS authority on Thornveil Barrow and two native party clients that walk
and fight through the real screen. Proves the barrow world reaches the clients, the Warden wakes only after the
nine chambers' monsters fall, and the party wins. Creature health is cut by the test authority for run time."""
import argparse
import json
import os
import secrets
import subprocess
import sys
import tempfile
from pathlib import Path
from test_network import Peer,wait_for,ROOT
from test_party_enet import certificate

sys.path.insert(0,str(ROOT/"services/progression"))
from store import Store
import slow_store_relay

seeded={}
def seed_owners(exe,db,owners,scope,level=3):
    """Level-3 profiles committed into a temporary trusted store, and one invitation (ticket) each."""
    store=Store(db)
    try:
        for owner in owners:
            out=subprocess.run([exe,"--headless","--path",str(ROOT/"game"),"-s","res://tests/seed_profile.gd","--",owner,str(level)],
                capture_output=True,text=True,timeout=60)
            profile=json.loads(next(l[8:] for l in out.stdout.splitlines() if l.startswith("PROFILE ")))
            store.commit(owner,f"seed:{owner}","seed",{},0,profile,{})
            seeded[owner]=profile["adventure"]["xp"]
        return [store.issue_ticket(owner,scope,lifetime=120) for owner in owners]
    finally:store.close()

def barrow_run(exe,directory,size=2,trusted=False):
    tls=certificate(directory/"tls")
    peers=[]
    service=None
    env=None
    owners=[f"barrow-{i}" for i in range(size)]
    scope="party-barrow-trusted-1"
    tickets=[f"loopback-test-{i}" for i in range(size)]
    try:
        if trusted:
            db=directory/"barrow.db"
            tickets=seed_owners(exe,db,owners,scope)
            env={**os.environ,"AETHERHUNT_AUTHORITY_TOKEN":secrets.token_urlsafe(40),"AETHERHUNT_HUNT_SCOPE":scope,
                "AETHERHUNT_DTLS_CERTIFICATE":tls['certificate'],"AETHERHUNT_DTLS_KEY":tls['key']}
            service=subprocess.Popen([sys.executable,str(ROOT/"services/progression/server.py"),"--db",str(db)],env=env,
                stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
            line=service.stdout.readline()
            assert line.startswith("READY "),"trusted service failed to start"
            env["AETHERHUNT_PROGRESSION_PORT"]=str(slow_store_relay.wrap(line.split()[1]))
        server=Peer(exe,directory,"server","res://tests/party_barrow_authority.gd","0","--trace",*([] if trusted else ["--fixtures"]),"--field",
            "--world=thornveil_barrow",f"--party-size={size}",f"--certificate={tls['certificate']}",f"--key={tls['key']}",env=env)
        peers.append(server)
        port=wait_for(lambda:next((s.split()[1] for s in server.lines() if s.startswith("READY ")),None),"barrow authority startup")
        clients=[Peer(exe,directory,f"client{i}","res://tests/party_barrow_peer.gd",port,tickets[i],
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
        denied=[next((l.split()[1] for l in c.lines() if l.startswith("DENIED_SHOWN ")),None) for c in clients]
        assert all(denied),f"every client shows the authority's camp refusal on its touch button: {denied}"
        for c in clients:c.lines()
        summary=dict(clients=size,transport="dtls",world="thornveil_barrow",refusal_shown=denied,ordinary_kills=len(kills),warden_awake_tick=awake[0]["tick"],result=result["result"],result_tick=result["tick"])
        if trusted:
            def settled():
                store=Store(directory/"barrow.db")
                try:profiles=[store.profile(o) for o in owners]
                finally:store.close()
                return profiles if all(p["active"]=="" and p["wins"]==1 for p in profiles) else None
            profiles=wait_for(settled,"every member's won barrow saved",timeout=30)
            for owner,p in zip(owners,profiles):
                visit=p["hunts"].get(scope,{})
                assert visit.get("tier")=="dungeon",visit
                assert int(p["inventory"].get("moss_golem_rare",0))>=1,"the Warden's guaranteed rare is saved"
                assert p["adventure"]["xp"]>=seeded[owner]+40,f"barrow experience is saved: {seeded[owner]} -> {p['adventure']['xp']}"
            summary.update(trusted=True,saved_wins=[p["wins"] for p in profiles],saved_xp=[p["adventure"]["xp"] for p in profiles])
        return summary
    finally:
        for p in peers:p.stop()
        if service:service.terminate();service.wait(timeout=10)

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--godot",required=True)
    parser.add_argument("--trusted",action="store_true",help="real trusted store: level-3 owners, tickets, saved rewards")
    args=parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="aether-party-barrow-") as d:
        print(json.dumps(barrow_run(args.godot,Path(d),trusted=args.trusted)))
