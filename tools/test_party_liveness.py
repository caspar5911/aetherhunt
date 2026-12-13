#!/usr/bin/env python3
"""Trusted same-owner recovery through a live TCP proxy dropping data AND close frames."""
import argparse
import json
import os
from pathlib import Path
import secrets
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time
from test_network import Peer, ROOT, wait_for
from test_dtls_link import LossProxy

sys.path.insert(0,str(ROOT/"services/progression"))
from store import Store
import slow_store_relay # (AETHERHUNT_TEST_SLOW_STORE: hold back some store replies)


class Blackhole:
    def __init__(self, upstream):
        self.listener=socket.socket()
        self.listener.bind(("127.0.0.1",0))
        self.listener.listen()
        self.port=self.listener.getsockname()[1]
        self.upstream=upstream
        self.drop=threading.Event()
        self.stopped=threading.Event()
        self.sockets=[]
        self.thread=threading.Thread(target=self.run,daemon=True)
        self.thread.start()

    def run(self):
        client,_=self.listener.accept()
        server=socket.create_connection(("127.0.0.1",self.upstream))
        self.sockets=[client,server]
        workers=[]
        def pump(source,target):
            source.settimeout(.1)
            while not self.stopped.is_set():
                try:data=source.recv(65536)
                except socket.timeout:continue
                except OSError:return
                # EOF/close must not close the other leg while blackholed.
                if not data:
                    if self.drop.is_set():
                        self.stopped.wait(.1)
                        continue
                    return
                if not self.drop.is_set():
                    try:target.sendall(data)
                    except OSError:return
        for pair in ((client,server),(server,client)):
            worker=threading.Thread(target=pump,args=pair,daemon=True)
            worker.start();workers.append(worker)
        for worker in workers:worker.join()

    def close(self):
        self.stopped.set()
        for sock in self.sockets:
            try:sock.shutdown(socket.SHUT_RDWR)
            except OSError:pass
            sock.close()
        self.listener.close()
        self.thread.join(2)


def run(exe,path,dtls=None):
    db=path/"liveness.db"
    scope="liveness-field"
    owners=["liveness-owner", "liveness-observer"]
    store=Store(db)
    tickets=[store.issue_ticket(owner,scope) for owner in owners]
    store.close()
    env={**os.environ,"AETHERHUNT_AUTHORITY_TOKEN":secrets.token_urlsafe(40),"AETHERHUNT_HUNT_SCOPE":scope}
    if dtls:env.update(AETHERHUNT_DTLS_CERTIFICATE=dtls['certificate'],AETHERHUNT_DTLS_KEY=dtls['key'])
    service=subprocess.Popen([sys.executable,str(ROOT/"services/progression/server.py"),"--db",str(db)],env=env,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
    peers=[];proxies=[]
    try:
        line=service.stdout.readline()
        assert line.startswith("READY "),"trusted service startup"
        env["AETHERHUNT_PROGRESSION_PORT"]=str(slow_store_relay.wrap(line.split()[1]))
        server=Peer(exe,path,"server","res://tests/party_liveness_enet_authority.gd" if dtls else "res://tests/party_liveness_authority.gd","0","--field","--party-size=2","--trace",env=env)
        peers.append(server)
        port=int(wait_for(lambda:next((s.split()[1] for s in server.lines() if s.startswith("READY ")),None),"authority startup"))
        def connect(label,ticket,via):
            control=path/(label+".json")
            peer=Peer(exe,path,label,"res://tests/party_liveness_peer.gd",str(via),ticket,str(control),*([f"--dtls-ca={dtls['certificate']}"] if dtls else []))
            peers.append(peer)
            admission=wait_for(lambda:next((m for m in peer.messages() if m.get("type")=="joined"),None),"trusted admission "+label)
            return peer,control,admission
        def latest():
            states=[m["state"] for m in server.messages() if m.get("type")=="snapshot"]
            return states[-1] if states else {}
        def member(actor):return next((m for m in latest().get("members",[]) if m["id"]==actor),{})
        def audit():
            rows=[json.loads(s[6:]) for s in server.lines() if s.startswith("AUDIT ")]
            return rows[-1] if rows else {}
        def command(path,seq):path.write_text(json.dumps(dict(type="input",command=dict(seq=seq,move=[1,0],aim=[0,1],guard=True,attack_held=True,action=""))))
        def ticket():
            saved=Store(db)
            try:return saved.issue_ticket(owners[0],scope)
            finally:saved.close()
        proxy=LossProxy(port) if dtls else Blackhole(port);proxies.append(proxy)
        initial_sequence=1 if dtls else 7
        old,old_control,joined=connect("old",tickets[0],proxy.port)
        actor=int(joined["actor_id"])
        observer,observer_control,_=connect("observer",tickets[1],port)
        # Waiting peers must stay alive without gameplay inputs.
        start=time.monotonic()
        while time.monotonic()-start<6:
            assert old.proc.poll() is None and member(actor).get("connected",False)
            time.sleep(.05)
        assert latest()["combat_tick"]==0
        for control in (old_control,observer_control):control.write_text('{"type":"ready"}')
        wait_for(lambda:latest().get("phase")=="active","party active")
        command(old_control,initial_sequence)
        wait_for(lambda:any(m.get("type")=="ack" and m.get("seq")==initial_sequence for m in old.messages()),"held input accepted")
        if dtls:
            proxy.blackhole=True
            command(old_control,initial_sequence+1) # Retain authentic old-session frames for late replay.
        else:proxy.drop.set()
        lost_at=time.monotonic()
        reserved=wait_for(lambda:member(actor) if member(actor) and not member(actor)["connected"] else None,"half-open connection must reserve within 7 seconds",timeout=7)
        assert time.monotonic()-lost_at<7 and old.proc.poll() is None
        frozen=audit()["members"][str(actor)]
        assert frozen["input"]["move"]==[0,0] and not frozen["input"]["guard"] and not frozen["input"]["attack_held"] and frozen["actions"]==0,frozen
        replacement_proxy=LossProxy(port) if dtls else Blackhole(port);proxies.append(replacement_proxy)
        replacement,replacement_control,rejoined=connect("replacement",ticket(),replacement_proxy.port)
        assert rejoined["resumed"] and rejoined["actor_id"]==actor and rejoined["next_seq"]==initial_sequence+1,rejoined
        saved=Store(db)
        try:assert saved.profile(owners[0])["active"]==scope
        finally:saved.close()
        # Release the stale leg and send a much higher command. Its old binding
        # must neither advance the new owner's sequence nor suspend the actor.
        if dtls:
            assert audit().get("retired_active"),"replay must exercise an authenticated retired peer, not merely an expired TLS key"
            assert proxy.held_from_client,"real old-session commands must be captured during blackhole"
            proxy.replay_held()
        else:command(old_control,900)
        # Keep BOTH legs blackholed through cleanup: no close ACK can help.
        wait_for(lambda:audit() if audit().get("peers")==2 else None,"stalled closing peer forcibly removed",timeout=3)
        if not dtls:proxy.drop.clear()
        time.sleep(.3)
        assert member(actor)["connected"] and audit()["members"][str(actor)]["seq"]==initial_sequence
        if dtls:assert audit().get("retired_inputs_seen",0)>0,"retired binding must explicitly ignore an authenticated old input"
        command(replacement_control,initial_sequence+1)
        wait_for(lambda:any(m.get("type")=="ack" and m.get("seq")==initial_sequence+1 for m in replacement.messages()),"new binding remains usable")
        # A second silent outage without rejoin must expire the same reservation
        # and durably close its scope, without stopping the old process.
        if dtls:replacement_proxy.blackhole=True
        else:replacement_proxy.drop.set()
        wait_for(lambda:member(actor) if member(actor) and not member(actor)["connected"] else None,"second blackhole reservation",timeout=7)
        wait_for(lambda:latest() if not member(actor) else None,"reservation eventually expires",timeout=33)
        def closed_scope():
            saved=Store(db)
            try:return saved.profile(owners[0])["active"]==""
            finally:saved.close()
        wait_for(closed_scope,"durable scope closed on expiry")
        assert replacement.proc.poll() is None and observer.proc.poll() is None
        return dict(transport="dtls" if dtls else "websocket",half_open=True,waiting_heartbeat=True,trusted_same_actor=True,neutral_inputs=True,late_old_socket_ignored=True,forced_close=True,expiry=True)
    except Exception:
        evidence=ROOT/"build/verification/party-liveness-failures"/str(time.time_ns())
        shutil.copytree(path,evidence)
        print("Retained liveness evidence:",evidence,file=sys.stderr)
        raise
    finally:
        for peer in reversed(peers):peer.stop()
        for proxy in proxies:proxy.close()
        service.terminate();service.communicate(timeout=5)


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--godot",required=True)
    args=parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="aether-liveness-") as directory:
        print(json.dumps(run(args.godot,Path(directory))))
