#!/usr/bin/env python3
"""Real-process party barrow: a verified DTLS authority on Thornveil Barrow and two native party clients that walk
and fight through the real screen. Proves the barrow world reaches the clients, the Warden wakes only after the
nine chambers' monsters fall, and the party wins. Creature health is cut by the test authority for run time."""
import hashlib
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
carded_hp={}

def card_dropped(op,salt):
    """The rules' card roll (Rules.card_roll): SHA-256 of the operation id and the visit's salt, first 32 bits, mod 100."""
    return int(hashlib.sha256((op+salt).encode()).hexdigest()[:8],16)%100<4

def seed_owners(exe,db,owners,scope,level=3):
    """Level-3 profiles committed into a temporary trusted store, and one invitation (ticket) each."""
    store=Store(db)
    try:
        for index,owner in enumerate(owners):
            # (the first owner wears a Bogfrog helm holding a Bogfrog card: the authority must apply it)
            out=subprocess.run([exe,"--headless","--path",str(ROOT/"game"),"-s","res://tests/seed_profile.gd","--",owner,str(level),*(["carded"] if index==0 else [])],
                capture_output=True,text=True,timeout=60)
            profile=json.loads(next(l[8:] for l in out.stdout.splitlines() if l.startswith("PROFILE ")))
            kit=next((l.split()[1:] for l in out.stdout.splitlines() if l.startswith("KIT_HP ")),None)
            if kit:carded_hp[owner]=(int(kit[0]),int(kit[1]))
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
            # Cards online: every saved defeat follows the salted roll (the authority generated the salt), and the
            # socketed card raised the first member's health at the authority.
            cards=0
            for p in profiles:
                salt=p["hunts"][scope]["salt"]
                assert len(salt)>=16,"the authority salts the visit"
                for op,entry in p["ledger"].items():
                    if entry["receipt"]["type"]!="field_kill":continue
                    species=json.loads(entry["binding"])["payload"]["species"]
                    got=int(entry["receipt"]["rewards"].get(species+"_card",0))
                    assert got==int(card_dropped(op,salt)),f"{op}: card {got} disagrees with the salted roll"
                    cards+=got
            with_card,without=carded_hp[owners[0]]
            assert with_card==without+18,carded_hp
            seen=[h["max_hp"] for c in clients[:1] for m in c.messages() if m.get("type")=="snapshot" for h in m["state"]["hunters"] if h["weapon_id"]=="sword_and_shield"]
            assert seen and all(int(v)==with_card for v in seen),f"the authority applies the socketed card: {set(seen)} vs {with_card}"
            summary.update(trusted=True,saved_wins=[p["wins"] for p in profiles],saved_xp=[p["adventure"]["xp"] for p in profiles],
                carded_max_hp=with_card,card_drops=cards)
        return summary
    finally:
        for p in peers:p.stop()
        if service:service.terminate();service.wait(timeout=10)

def ridge_run(exe,directory,kills_wanted=3):
    """Ember Ridge through the authority with the real trusted store: a level-3 member is refused at join before a
    slot is taken, then two level-4 members defeat ridge monsters and each saved defeat pays 30 XP."""
    tls=certificate(directory/"tls")
    peers=[]
    service=None
    owners=["ridge-0","ridge-1"]
    scope="party-ridge-trusted-1"
    db=directory/"ridge.db"
    try:
        tickets=seed_owners(exe,db,owners,scope,level=4)
        low=seed_owners(exe,db,["ridge-low"],scope,level=3)[0]
        env={**os.environ,"AETHERHUNT_AUTHORITY_TOKEN":secrets.token_urlsafe(40),"AETHERHUNT_HUNT_SCOPE":scope,
            "AETHERHUNT_DTLS_CERTIFICATE":tls['certificate'],"AETHERHUNT_DTLS_KEY":tls['key']}
        service=subprocess.Popen([sys.executable,str(ROOT/"services/progression/server.py"),"--db",str(db)],env=env,
            stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
        line=service.stdout.readline()
        assert line.startswith("READY "),"trusted service failed to start"
        env["AETHERHUNT_PROGRESSION_PORT"]=line.split()[1]
        server=Peer(exe,directory,"server","res://tests/party_barrow_authority.gd","0","--trace","--field",
            "--world=ember_ridge","--party-size=2",f"--certificate={tls['certificate']}",f"--key={tls['key']}",env=env)
        peers.append(server)
        port=wait_for(lambda:next((s.split()[1] for s in server.lines() if s.startswith("READY ")),None),"ridge authority startup")
        refused=Peer(exe,directory,"low","res://tests/party_barrow_peer.gd",port,low,"sword_and_shield","--field",f"--dtls-ca={tls['certificate']}")
        peers.append(refused)
        # The peer quits with exit 1 by design once refused, and Peer.lines() raises on any non-zero exit, so the
        # refusal is read from the log after that exit (reading it before raced the exit on CI).
        wait_for(lambda:refused.proc.poll() is not None,"the level-3 member's refusal and exit",timeout=60)
        log=refused.path.read_text(errors="replace")
        assert "SCRIPT ERROR" not in log,log[-1500:]
        assert refused.proc.returncode==1,f"a refused peer exits 1: {refused.proc.returncode}\n{log[-1500:]}"
        refusals=[json.loads(l[5:]) for l in log.splitlines() if l.startswith("WIRE ")]
        reason=next((m.get("reason") for m in refusals if m.get("ok") is False and m.get("reason")),None)
        assert reason=="level_gate",log[-1500:]
        refused.stop()
        clients=[Peer(exe,directory,f"client{i}","res://tests/party_barrow_peer.gd",port,tickets[i],
            ("sword_and_shield","crusher")[i%2],"--field",f"--dtls-ca={tls['certificate']}") for i in range(2)]
        peers.extend(clients)
        def kills():
            found=[json.loads(s[7:]) for s in server.lines() if s.startswith("BARROW ")]
            found=[e for e in found if e["type"]=="field_kill"]
            return found if len(found)>=kills_wanted else None
        events=wait_for(kills,"ridge defeats through the authority",timeout=240)
        assert all(11<=e["spawn"]<=16 for e in events),events
        def saved():
            store=Store(db)
            try:profiles=[store.profile(o) for o in owners]
            finally:store.close()
            counts=[sum(1 for entry in p["ledger"].values() if entry["receipt"]["type"]=="field_kill") for p in profiles]
            return (profiles,counts) if min(counts)>=kills_wanted else None
        profiles,counts=wait_for(saved,"ridge defeats saved for both members",timeout=30)
        for owner,p,count in zip(owners,profiles,counts):
            assert p["hunts"][scope]["tier"]=="field",p["hunts"][scope]
            assert p["adventure"]["xp"]==seeded[owner]+30*count,f"{owner}: {seeded[owner]} + 30 × {count} != {p['adventure']['xp']}"
            for op,entry in p["ledger"].items():
                if entry["receipt"]["type"]!="field_kill":continue
                species=json.loads(entry["binding"])["payload"]["species"]
                assert species in ("gloomling","emberwing"),species
                assert int(entry["receipt"]["rewards"].get(species+"_card",0))==int(card_dropped(op,p["hunts"][scope]["salt"]))
        return dict(world="ember_ridge",trusted=True,refused_low_level=reason,authority_kills=len(events),saved_kills=counts,
            saved_xp=[p["adventure"]["xp"] for p in profiles])
    finally:
        for p in peers:p.stop()
        if service:service.terminate();service.wait(timeout=10)

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--godot",required=True)
    parser.add_argument("--trusted",action="store_true",help="real trusted store: level-3 owners, tickets, saved rewards")
    parser.add_argument("--ridge",action="store_true",help="Ember Ridge instead of the barrow (always trusted)")
    args=parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="aether-party-barrow-") as d:
        print(json.dumps(ridge_run(args.godot,Path(d)) if args.ridge else barrow_run(args.godot,Path(d),trusted=args.trusted)))
