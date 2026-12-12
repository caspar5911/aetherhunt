#!/usr/bin/env python3
"""Capture real rendered2/4-player native clients with canonical state/rejoin proof."""
import argparse,json,os,tempfile,time
from pathlib import Path
from test_network import run,ROOT
from test_party_enet import certificate
if __name__=="__main__":
    parser=argparse.ArgumentParser();parser.add_argument("--godot",required=True)
    parser.add_argument("--clients",type=int,choices=(2,4),required=True)
    parser.add_argument("--wide",action="store_true")
    parser.add_argument("--cutout",action="store_true")
    parser.add_argument("--dtls",action="store_true",help="Use verified native datagrams with a temporary fixture CA")
    parser.add_argument("--render-scale",type=float,default=1.0,choices=(1.0,0.5))
    parser.add_argument("--rendered-slot",type=int,choices=range(4),help="Render this party member; others still use real native headless scenes")
    args=parser.parse_args()
    if args.rendered_slot is not None and args.rendered_slot>=args.clients:parser.error("rendered slot must be a member")
    os.environ["AETHER_CAPTURE_3D_SCALE"]=str(args.render_scale)
    os.environ["AETHER_CAPTURE_CUTOUT"]="1" if args.cutout else "0"
    destination=ROOT/"build/verification/party-rendered"/("cutout" if args.cutout else ("wide" if args.wide else "standard"))/str(time.time_ns())
    destination.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="aether-rendered-party-") as directory:
        temporary=Path(directory)
        trust=certificate(temporary/"private-tls") if args.dtls else None
        case=temporary/"clients";case.mkdir()
        result=run(args.godot,case,args.clients,"field","res://tests/party_scene_peer.gd",
            ("sword_and_shield","aether_staff","marksman","crusher") if args.clients==4 else None,
            rendered_clients=True,capture_dir=destination,resolution="1600x720" if args.wide else "1280x720",
            rendered_slots=None if args.rendered_slot is None else [args.rendered_slot],dtls=trust)
    result["render_scale"]=args.render_scale
    result["simulated_cutout"]=args.cutout
    (destination/f"party-{args.clients}.json").write_text(json.dumps(result,indent=2)+"\n")
    print(json.dumps({**result,"captures":str(destination)}))
