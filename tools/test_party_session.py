#!/usr/bin/env python3
"""Real authenticated party processes, readiness, reserved-owner loot and rejoin."""
import argparse
import json
import os
from pathlib import Path
import secrets
import shutil
import subprocess
import sys
import tempfile
import time
from test_network import Peer, wait_for, ROOT

sys.path.insert(0,str(ROOT/"services/progression"))
from store import Store
import slow_store_relay # (AETHERHUNT_TEST_SLOW_STORE: hold back some store replies)


def run(exe, directory, size, client_script="res://tests/network_peer.gd", dtls=None):
    path=Path(directory)/str(size)
    path.mkdir()
    db=path/"party.db"
    owners=[f"party-{size}-{i}" for i in range(size)]
    scope=f"party-session-{size}"
    store=Store(db)
    tickets=[store.issue_ticket(owner,scope) for owner in owners]
    store.close()
    env={**os.environ,"AETHERHUNT_AUTHORITY_TOKEN":secrets.token_urlsafe(40),"AETHERHUNT_HUNT_SCOPE":scope}
    if dtls:env.update(AETHERHUNT_DTLS_CERTIFICATE=dtls['certificate'],AETHERHUNT_DTLS_KEY=dtls['key'])
    proof=path/"reserved-reward-ack.json"
    service=subprocess.Popen([sys.executable,str(ROOT/"tools/fixtures/lost_finish_ack_server.py"),
        "--db",str(db),"--proof",str(path/"finish-ack.json"),"--field-proof",str(proof),
        "--field-owner",owners[0],"--field-drop-after","2"],env=env,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
    peers=[]
    try:
        line=service.stdout.readline()
        assert line.startswith("READY "),"trusted service failed to start"
        env["AETHERHUNT_PROGRESSION_PORT"]=str(slow_store_relay.wrap(line.split()[1]))
        server=Peer(exe,path,"server","res://network/authority_enet_server.gd" if dtls else "res://network/authority_server.gd","0","--field",f"--party-size={size}","--trace",
            *([f"--certificate={dtls['certificate']}",f"--key={dtls['key']}"] if dtls else []),env=env)
        peers.append(server)
        port=wait_for(lambda:next((line.split()[1] for line in server.lines() if line.startswith("READY ")),None),"authority startup")

        def connect(label, slot, ticket, manual_ready=False):
            peer=Peer(exe,path,label,client_script,port,ticket,
                "aether_staff" if slot%2 else "sword_and_shield","--field",f"--leave-file={path/(label+'.leave')}",
                *([f"--dtls-ca={dtls['certificate']}"] if dtls else []),
                *(["--pause-after-first",f"--resume-file={path/(label+'.resume')}"] if dtls and manual_ready else []),
                *([f"--ready-file={path/(label+'.ready')}"] if manual_ready else []))
            peers.append(peer)
            return peer

        clients=[None]*size
        # Join the drop-ACK owner last: other owners commit the second defeat first,
        # so rejoin attempts exercise the service's live backoff after its lost ACK.
        for i in [*range(1,size),0]:
            clients[i]=connect(f"client-{i}",i,tickets[i],True)
            wait_for(lambda i=i:any(m.get("type")=="joined" for m in clients[i].messages()),"ordered trusted admission")
        joined=[wait_for(lambda peer=peer:next((m for m in peer.messages() if m.get("type")=="joined"),None),"trusted owner admission") for peer in clients]
        actor=joined[0]["actor_id"]

        def latest():
            states=[m["state"] for m in server.messages() if m.get("type")=="snapshot"]
            return states[-1] if states else {}

        waiting=wait_for(lambda:latest() if len(latest().get("hunters",[]))==size and latest().get("tick",0)>=12 else None,"full unready party")
        assert waiting["phase"]=="waiting" and waiting["combat_tick"]==0,waiting
        (path/"client-0.ready").touch()
        wait_for(lambda:any(m["id"]==actor and m["ready"] for m in latest().get("members",[])),"waiting owner's readiness")
        clients[0].stop()
        wait_for(lambda:any(m["id"]==actor and not m["connected"] and not m["ready"] for m in latest().get("members",[])),"waiting reservation clears readiness")
        store=Store(db)
        try:waiting_ticket=store.issue_ticket(owners[0],scope)
        finally:store.close()
        clients[0]=connect("waiting-replacement",0,waiting_ticket,True)
        waiting_join=wait_for(lambda:next((m for m in clients[0].messages() if m.get("type")=="joined"),None),"same-owner waiting rejoin")
        assert waiting_join["resumed"] and waiting_join["actor_id"]==actor and waiting_join["progress"]["revision"]==1,waiting_join
        assert latest()["combat_tick"]==0,"waiting rejoin advanced combat"
        ready_paths=[path/"waiting-replacement.ready",*[path/f"client-{i}.ready" for i in range(1,size)]]
        for i in range(size-1):ready_paths[i].touch()
        wait_for(lambda:latest() if sum(m["ready"] for m in latest().get("members",[]))==size-1 else None,"partial readiness")
        assert latest()["combat_tick"]==0,"combat started before final readiness"
        ready_paths[-1].touch()

        def profiles():
            saved=Store(db)
            try:return [saved.profile(owner) for owner in owners]
            finally:saved.close()

        first=wait_for(lambda:profiles() if min(p["adventure"]["xp"] for p in profiles())>=20 else None,"first real durable party defeat",timeout=40)
        before=first[0]["adventure"]["xp"]
        if dtls:assert before==20 and not proof.exists(),"protected fixture must pause before the reserved-owner defeat"
        clients[0].stop()
        reservation=wait_for(lambda:next((m for m in latest().get("members",[]) if m["id"]==actor and not m["connected"]),None),"transport-loss reservation")
        assert reservation["reserved_until"]>latest()["tick"]
        if dtls:
            assert all(p["adventure"]["xp"]==20 for p in profiles()),"no second defeat before actual reservation"
            for i in range(1,size):(path/f"client-{i}.resume").touch()
        wait_for(lambda:proof.exists(),"lost reward ACK while owner is reserved",timeout=25)
        lost=json.loads(proof.read_text())
        assert lost=={"dropped":True,"durable_xp_before_ack":40},lost
        earned=wait_for(lambda:profiles() if min(p["adventure"]["xp"] for p in profiles())>before else None,"reserved-owner reward retry",timeout=8)
        assert all(p["active"]==scope and p["wins"]==0 for p in earned)
        store=Store(db)
        try:ticket=store.issue_ticket(owners[0],scope)
        finally:store.close()
        replacement=connect("replacement",0,ticket)
        def rejoined():
            messages=replacement.messages()
            for message in messages:
                if message.get("ok") is False and message.get("reason")!="progression_busy":
                    raise AssertionError(f"valid rejoin ticket misclassified: {message}")
            if replacement.proc.poll() is not None:raise AssertionError(f"rejoin client ended: {messages[-3:]}")
            return next((m for m in messages if m.get("type")=="joined"),None)
        rebound=wait_for(rejoined,"authenticated same-owner rejoin")
        assert rebound["resumed"] and rebound["actor_id"]==actor and rebound["next_seq"]>1,rebound
        # The durable store already holds the earned 40 XP. The authority's own copy may still be collecting that
        # save's reply (trusted saves are asynchronous, RPG-10); then the rejoin says so, and the progress follows.
        if rebound["progress"]["adventure"]["xp"]<40:
            assert rebound["saving"] is True,f"a rejoin view behind the durable store must say it is saving: {rebound}"
            wait_for(lambda:next((m for m in replacement.messages() if m.get("type")=="progress" and m["view"]["adventure"]["xp"]>=40),None),
                "earned progress delivered to the rejoined member",timeout=8)
        wait_for(lambda:any(m.get("type")=="ack" and m.get("ok") for m in replacement.messages()),"resumed input sequence accepted")
        clients[0]=replacement
        # Stop inputs/leave together, so compare durable final scope records after closure.
        for i in range(size):(path/(("replacement" if i==0 else f"client-{i}")+".leave")).touch()
        for peer in clients:
            wait_for(lambda peer=peer:any(m.get("type")=="left" for m in peer.messages()),"explicit leave acknowledgement")
        final=wait_for(lambda:profiles() if all(p["active"]=="" for p in profiles()) else None,"durable scope closure")
        records=[p["hunts"][scope] for p in final]
        assert all(r["nodes"]==records[0]["nodes"] for r in records),records
        count=sum(r for r in records[0]["nodes"].values())
        assert count>=2 and all(p["adventure"]["xp"]==count*20 and p["wins"]==0 for p in final),final
        store=Store(db)
        try:
            try:store.redeem(ticket,scope)
            except ValueError:pass
            else:raise AssertionError("rejoin ticket must remain single-use")
            operations=store.db.execute("SELECT count(*) FROM ledger").fetchone()[0]
        finally:store.close()
        return dict(clients=size,transport="dtls" if dtls else "websocket",native_client=client_script!="res://tests/network_peer.gd",ready_gate=True,waiting_rejoin=True,same_actor_rejoin=True,reserved_reward_xp=40,
            lost_reward_ack=True,busy_retries=sum(m.get("reason")=="progression_busy" for m in replacement.messages()),shared_defeats=count,explicit_leave=True,durable_owners=size,ledger_operations=operations)
    except Exception as error:
        evidence=ROOT/"build/verification/party-session-failures"/str(time.time_ns())
        shutil.copytree(path,evidence)
        detail="\n".join(peer.path.name+": "+peer.path.read_text(errors="replace")[-1200:] for peer in peers)
        raise AssertionError(str(error)+f"\nRetained failure evidence: {evidence}\n"+detail) from error
    finally:
        for peer in reversed(peers):peer.stop()
        service.terminate()
        service.communicate(timeout=5)
        for peer in peers:peer.lines()


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--godot",required=True)
    parser.add_argument("--output",type=Path,default=ROOT/"build/verification/party-session.json")
    parser.add_argument("--native-client",action="store_true")
    args=parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="aether-party-session-") as directory:
        results=[run(args.godot,directory,size,"res://tests/party_scene_peer.gd" if args.native_client else "res://tests/network_peer.gd") for size in (2,4)]
    args.output.parent.mkdir(parents=True,exist_ok=True)
    args.output.write_text(json.dumps(results,indent=2)+"\n")
    print(json.dumps(results))
