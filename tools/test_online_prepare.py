#!/usr/bin/env python3
"""Online preparation (RPG-04 slice) with the real trusted service: a real party field visit closed by an explicit
leave, then crafting, equipping and socketing through the preparation server; exact retries spend nothing twice;
wrong-scope, reused and in-hunt tickets are refused; only preparation actions are accepted; replies are views."""
import argparse
import json
import os
from pathlib import Path
import secrets
import subprocess
import sys
import tempfile
from test_network import Peer, wait_for, ROOT

sys.path.insert(0,str(ROOT/"services/progression"))
from store import Store

HUNT="online-field-1"
PREPARE="prepare"

def seed(exe,db,owner):
    out=subprocess.run([exe,"--headless","--path",str(ROOT/"game"),"-s","res://tests/seed_profile.gd","--",owner,"1","stocked"],
        capture_output=True,text=True,timeout=60)
    profile=json.loads(next(l[8:] for l in out.stdout.splitlines() if l.startswith("PROFILE ")))
    store=Store(db)
    try:store.commit(owner,f"seed:{owner}","seed",{},0,profile,{})
    finally:store.close()

def ticket(db,owner,scope):
    store=Store(db)
    try:return store.issue_ticket(owner,scope,lifetime=120)
    finally:store.close()

def profile(db,owner):
    store=Store(db)
    try:return store.profile(owner)
    finally:store.close()

def run(exe,d):
    db=d/"prepare.db"
    for owner in ("prep-0","prep-1","prep-2","prep-3"):seed(exe,db,owner)
    env={**os.environ,"AETHERHUNT_AUTHORITY_TOKEN":secrets.token_urlsafe(40),"AETHERHUNT_HUNT_SCOPE":HUNT,"AETHERHUNT_PREPARE_SCOPE":PREPARE}
    service=subprocess.Popen([sys.executable,str(ROOT/"services/progression/server.py"),"--db",str(db)],env=env,
        stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
    peers=[]
    try:
        line=service.stdout.readline()
        assert line.startswith("READY "),"trusted service failed to start"
        env["AETHERHUNT_PROGRESSION_PORT"]=line.split()[1]
        # 1. The real path: a party field visit through the authority, closed by an explicit leave.
        authority=Peer(exe,d,"authority","res://network/authority_server.gd","0","--field","--party-size=2",env=env)
        peers.append(authority)
        hport=wait_for(lambda:next((l.split()[1] for l in authority.lines() if l.startswith("READY ")),None),"hunt authority startup")
        leave=d/"prep-0.leave"
        hunter=Peer(exe,d,"hunter","res://tests/network_peer.gd",hport,ticket(db,"prep-0",HUNT),"sword_and_shield","--field",f"--leave-file={leave}")
        stayer=Peer(exe,d,"stayer","res://tests/network_peer.gd",hport,ticket(db,"prep-1",HUNT),"aether_staff","--field")
        peers+= [hunter,stayer]
        for p in (hunter,stayer):wait_for(lambda p=p:any(m.get("type")=="joined" for m in p.messages()),"hunt admission")
        assert profile(db,"prep-0")["active"]==HUNT,"the party visit is begun at join"
        leave.write_text("leave")
        closed=wait_for(lambda:(lambda p:p if p["active"]=="" else None)(profile(db,"prep-0")),"the visit closed by the explicit leave",timeout=30)
        assert closed["hunts"][HUNT]["result"]=="failed",closed["hunts"][HUNT]
        # 2. Preparation through the preparation server.
        prep=Peer(exe,d,"prepare","res://network/prepare_server.gd","0",env=env)
        peers.append(prep)
        pport=wait_for(lambda:next((l.split()[1] for l in prep.lines() if l.startswith("READY ")),None),"preparation server startup")
        def drive(label,tick,steps,port=None,extra=()):
            script=d/f"{label}.json";script.write_text(json.dumps(steps))
            peer=Peer(exe,d,label,"res://tests/prepare_peer.gd",port or pport,tick,str(script),*extra)
            peers.append(peer)
            wait_for(lambda:any(l.startswith("DONE") for l in peer.lines()),f"{label} finished",timeout=40)
            return [json.loads(l[6:]) for l in peer.lines() if l.startswith("REPLY ")]
        item="prep-0:prep-0:prepare:c1"
        t0=ticket(db,"prep-0",PREPARE)
        replies=drive("p0",t0,[
            {"type":"prepare","op":"c1","action":"craft","payload":{"recipe":"bogfrog_helm","source":""}},
            {"type":"prepare","op":"e1","action":"equip","payload":{"slot":"helm","item":item}},
            {"type":"prepare","op":"s1","action":"socket","payload":{"item":item,"card":"bogfrog_card"}},
            {"type":"prepare","op":"s1","action":"socket","payload":{"item":item,"card":"bogfrog_card"}},
            {"type":"prepare","op":"f1","action":"finish","payload":{"hunt":HUNT,"result":"won","ticks":1,"roll":0,"date":""}},
            {"type":"prepare","op":"q1","action":"claim","payload":{"quest":"wins","date":"2026-12-13"}},
            {"type":"prepare","op":"a:b","action":"equip","payload":{"slot":"helm","item":""}},
        ])
        assert len(replies)==8,replies
        assert [r.get("ok") for r in replies]==[True,True,True,True,True,False,False,False],replies
        assert [r.get("reason") for r in replies[5:]]==["schema","schema","schema"],replies[5:]
        for r in replies[:5]:assert set(r["view"])>={"items","inventory","equipped"} and not {"hunts","ledger","active"}&set(r["view"]),r["view"].keys()
        saved=profile(db,"prep-0")
        assert saved["items"][item]["card"]=="bogfrog_card",saved["items"][item]
        assert saved["equipped"].get("helm")==item,saved["equipped"]
        assert saved["inventory"].get("bogfrog_card")==0,"the exact retry spent the card once: %s" % saved["inventory"].get("bogfrog_card")
        # 3. Refusals.
        reused=drive("reused",t0,[])
        assert reused and reused[0].get("reason")=="invalid_ticket",reused
        wrong=drive("wrong-scope",ticket(db,"prep-0",HUNT),[])
        assert wrong and wrong[0].get("reason")=="invalid_ticket",wrong
        busy=drive("in-hunt",ticket(db,"prep-1",PREPARE),[])
        assert busy and busy[0].get("reason")=="interrupted_hunt_requires_recovery",busy
        cross=Peer(exe,d,"cross","res://tests/network_peer.gd",hport,ticket(db,"prep-0",PREPARE),"sword_and_shield","--field")
        peers.append(cross)
        reason=wait_for(lambda:next((m.get("reason") for m in cross.messages() if m.get("ok") is False),None),"a prepare ticket at the hunt authority")
        assert reason=="invalid_ticket",reason
        # 4. Over WSS through a TLS terminator (as the WSS party authority is served), with the certificate verified.
        key,cert=d/"tls.key",d/"tls.crt"
        subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-days","1","-subj","/CN=localhost",
            "-addext","subjectAltName=DNS:localhost,IP:127.0.0.1","-keyout",str(key),"-out",str(cert)],capture_output=True,check=True)
        os.chmod(key,0o600)
        bridge_log=open(d/"bridge.log","w+")
        bridge=subprocess.Popen([sys.executable,str(ROOT/"tools/fixtures/tls_bridge.py"),"--port","0","--upstream",str(pport),
            "--certificate",str(cert),"--key",str(key)],stdout=subprocess.PIPE,stderr=bridge_log,text=True)
        try:
            sport=(bridge.stdout.readline().split() or [""])[-1]
            assert sport.isdigit(),"TLS terminator failed to start"
            secure=drive("wss",ticket(db,"prep-0",PREPARE),[],port=sport,extra=[f"--wss-ca={cert}"])
            assert secure and secure[0].get("ok") is True and secure[0]["view"]["items"].get(item,{}).get("card")=="bogfrog_card",secure
        finally:
            bridge.terminate();bridge.wait(timeout=10);bridge_log.close()
        # 5. The real screen: party screen → Online hunter → pasted invitation → Upgrade armor → Socket.
        scene=Peer(exe,d,"forge","res://tests/online_forge_peer.gd",pport,ticket(db,"prep-2",PREPARE))
        peers.append(scene)
        def forge_lines():
            return [json.loads(l[6:]) for l in scene.lines() if l.startswith("FORGE ")]
        done=wait_for(lambda:next((f for f in forge_lines() if f["stage"] in ("socketed","timeout")),None),"the Online Forge's own buttons",timeout=60)
        assert done["stage"]=="socketed" and done["card"]=="bogfrog_card",forge_lines()
        assert forge_lines()[0]["input_cleared"],"the pasted invitation is cleared from the field"
        forged=profile(db,"prep-2")
        helm=forged["equipped"].get("helm","")
        assert helm and forged["items"][helm]["card"]=="bogfrog_card" and forged["inventory"]["bogfrog_card"]==0,forged["items"]
        # 6. The same from Mossbrook's Online hunter entry (separate characters, owner's decision): the town pauses under
        # the forge, resumes after Back, and its solo save is untouched.
        town=Peer(exe,d,"forge-town","res://tests/online_forge_peer.gd",pport,ticket(db,"prep-3",PREPARE),"--from-town")
        peers.append(town)
        def town_lines():
            return [json.loads(l[6:]) for l in town.lines() if l.startswith("FORGE ")]
        resumed=wait_for(lambda:next((f for f in town_lines() if f["stage"] in ("town_resumed","timeout","no_town_entry")),None),"the town's Online Forge",timeout=60)
        stages={f["stage"]:f for f in town_lines()}
        assert stages.get("town_paused",{}).get("paused") is True,town_lines()
        assert stages.get("socketed",{}).get("card")=="bogfrog_card",town_lines()
        assert resumed["stage"]=="town_resumed" and resumed["resumed"] and resumed["solo_untouched"],town_lines()
        town_saved=profile(db,"prep-3")
        assert town_saved["items"][town_saved["equipped"]["helm"]]["card"]=="bogfrog_card",town_saved["items"]
        return dict(visit_closed_by_leave=True,online_forge_screen=True,online_forge_from_town=True,wss_verified_join=True,prepared=["craft","equip","socket"],retry_spent_once=True,
            refused=dict(reused=reused[0]["reason"],wrong_scope=wrong[0]["reason"],in_hunt=busy[0]["reason"],hunt_authority=reason,
                non_preparation=[r["reason"] for r in replies[5:]]))
    finally:
        for p in peers:p.stop()
        service.terminate();service.wait(timeout=10)

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--godot",required=True)
    args=parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="aether-online-prepare-") as d:
        print(json.dumps(run(args.godot,Path(d))))
