#!/usr/bin/env python3
"""Actual native party scenes driven by Controls, against independent authority processes."""
import argparse
import json
import shutil
import time
from pathlib import Path
import tempfile
from test_network import Peer,wait_for,run,ROOT


def static_reach(exe,directory,weapon="sword_and_shield",dtls=None):
    peers=[]
    client=None
    try:
        server=Peer(exe,directory,"static-"+weapon+"-server","res://tests/party_static_enet_authority.gd" if dtls else "res://tests/party_static_authority.gd","0","--fixtures","--field","--party-size=1","--trace",
            *([f"--certificate={dtls['certificate']}",f"--key={dtls['key']}"] if dtls else []))
        peers.append(server)
        port=wait_for(lambda:next((line.split()[1] for line in server.lines() if line.startswith("READY ")),None),"static authority startup")
        client=Peer(exe,directory,"static-"+weapon+"-client","res://tests/party_scene_peer.gd",port,"loopback-test-0",weapon,
            *([f"--dtls-ca={dtls['certificate']}"] if dtls else []))
        peers.append(client)
        wait_for(lambda:any(m.get("type")=="snapshot" and any(c["monster"]["state"]=="dead" for c in m["state"].get("creatures",[])) for m in client.messages()),f"native {weapon} Controls must close to real attack reach and defeat a stationary creature",timeout=20)
        return dict(clients=1,weapon=weapon,native_client=True,stationary_reach=True,real_defeat=True)
    except Exception as error:
        evidence=ROOT/"build/verification/party-client-failures"/str(time.time_ns())
        shutil.copytree(directory,evidence)
        states=[m["state"] for m in client.messages() if m.get("type")=="snapshot"] if client else []
        summary={"hunter":states[-1]["hunters"],"creature_hp":[c["monster"]["hp"] for c in states[-1]["creatures"]]} if states else {}
        raise AssertionError(f"{error}; retained {evidence}; {summary}") from error
    finally:
        for peer in reversed(peers):peer.stop()
        for peer in peers:peer.lines()


if __name__=="__main__":
    parser=argparse.ArgumentParser();parser.add_argument("--godot",required=True)
    parser.add_argument("--output",type=Path,default=ROOT/"build/verification/party-client.json")
    args=parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="aether-native-party-") as directory:
        weapons=("sword_and_shield","aether_staff","marksman","crusher")
        results=[static_reach(args.godot,directory,weapon) for weapon in weapons]
        results.append(run(args.godot,directory,2,"field","res://tests/party_scene_peer.gd"))
        results.append(run(args.godot,directory,4,"field","res://tests/party_scene_peer.gd",weapons))
    args.output.parent.mkdir(parents=True,exist_ok=True)
    args.output.write_text(json.dumps(results,indent=2)+"\n")
    print(json.dumps(results))
