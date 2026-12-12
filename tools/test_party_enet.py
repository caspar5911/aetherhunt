#!/usr/bin/env python3
"""Current native Party Controls against verified DTLS authority; no host deployment."""
import argparse
import json
from pathlib import Path
import subprocess
import tempfile
from test_network import ROOT, run
from test_party_client import static_reach
from test_party_session import run as trusted_run
from test_party_liveness import run as liveness_run

def certificate(directory):
    directory.mkdir()
    cert=directory/"certificate.crt";key=directory/"private.key"
    subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-days","1",
        "-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost","-keyout",str(key),"-out",str(cert)],
        check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    key.chmod(0o600)
    return dict(certificate=str(cert),key=str(key))

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--godot",required=True)
    parser.add_argument("--quick",action="store_true")
    parser.add_argument("--liveness-only",action="store_true")
    parser.add_argument("--output",type=Path,default=ROOT/"build/verification/party-enet.json")
    args=parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="aether-party-enet-") as directory:
        path=Path(directory)
        tls=certificate(path/"private-tls")
        results=[]
        def record(result):
            results.append(result)
            args.output.parent.mkdir(parents=True,exist_ok=True)
            args.output.write_text(json.dumps(results,indent=2)+"\n")
            print("CASE "+json.dumps(result),flush=True)
        if not args.quick and not args.liveness_only:
            for weapon in ("sword_and_shield","aether_staff","marksman","crusher"):
                case=path/("reach-"+weapon);case.mkdir()
                record(static_reach(args.godot,case,weapon,dtls=tls))
        if not args.liveness_only:
            for size in ((2,) if args.quick else (2,4)):
                case=path/f"native-{size}";case.mkdir()
                record(run(args.godot,case,size,"field","res://tests/party_scene_peer.gd",
                    ("sword_and_shield","aether_staff","marksman","crusher"),dtls=tls))
        if not args.quick and not args.liveness_only:
            case=path/"trusted";case.mkdir()
            for size in (2,4):record(trusted_run(args.godot,case,size,"res://tests/party_scene_peer.gd",dtls=tls))
        if not args.quick:
            case=path/"blackhole";case.mkdir()
            record(liveness_run(args.godot,case,dtls=tls))
    args.output.parent.mkdir(parents=True,exist_ok=True)
    args.output.write_text(json.dumps(results,indent=2)+"\n")
    print(json.dumps(results))
