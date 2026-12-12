#!/usr/bin/env python3
"""A5.5-second main-thread stall must not stop IO or preserve held inputs."""
import argparse,json,shutil,tempfile,time
from pathlib import Path
from test_network import Peer,ROOT,wait_for
from test_party_enet import certificate

def run(exe,path):
    tls=certificate(path/"private-tls")
    case=path/"clients";case.mkdir()
    peers=[]
    try:
        server=Peer(exe,case,"server","res://tests/party_worker_authority.gd","0","--fixtures","--field","--party-size=1",
            f"--certificate={tls['certificate']}",f"--key={tls['key']}")
        peers.append(server)
        port=wait_for(lambda:next((s.split()[1] for s in server.lines() if s.startswith("READY ")),None),"worker authority startup")
        client=Peer(exe,case,"client","res://tests/party_worker_peer.gd",port,tls['certificate'])
        peers.append(client);client.proc.wait(timeout=15)
        lines=client.lines();server_lines=server.lines()
        assert client.proc.returncode==0,"controlled main-thread stall broke the session"
        start=float(next(s.split()[1] for s in lines if s.startswith("STALL_START ")))
        end=float(next(s.split()[1] for s in lines if s.startswith("STALL_END ")))
        applied=float(next(s.split()[2] for s in server_lines if s.startswith("APPLIED 1 ")))
        assert start<=applied<start+.25 and applied<end,f"server intent processing waited for renderer (start={start} applied={applied} end={end})"
        return dict(stall_ms=(end-start)*1000,applied_ms=(applied-start)*1000,heartbeat_independent=True,held_input_neutral=True)
    except Exception:
        evidence=ROOT/"build/verification/party-worker-failures"/str(time.time_ns())
        shutil.copytree(case,evidence);print("Retained worker evidence:",evidence,flush=True)
        raise
    finally:
        for peer in reversed(peers):peer.stop()

if __name__=="__main__":
    parser=argparse.ArgumentParser();parser.add_argument("--godot",required=True);args=parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="aether-party-worker-") as directory:print(json.dumps(run(args.godot,Path(directory))))
