#!/usr/bin/env python3
"""Current native field acceptance over WSS or verified DTLS; kernel impairment only in a fresh net namespace."""
import argparse
import json
import math
import os
from pathlib import Path
import pwd
import shutil
import statistics
import subprocess
import sys
import tempfile
import time
from test_network import ROOT,wait_for

TLS_PORT=28443
DTLS_PORT=28444
GODOT=os.environ.get("GODOT_BIN","/home/casparlzk/.local/bin/godot")

def summary(samples):
    samples=sorted(samples)
    return dict(ack_samples=len(samples),median_ms=statistics.median(samples) if samples else None,
        p95_ms=samples[math.ceil(len(samples)*.95)-1] if samples else None,
        max_ms=max(samples) if samples else None,stalls_over_250_ms=sum(x>250 for x in samples))

def action_processing(sent,applied,resolved=(),last_tick=None):
    """Authority-applied original actions: wall time from the native sender to the real
    Session.step that applied them, exact aim, exactly-once application and the authored outcome."""
    by_seq={}
    duplicates=0
    for entry in applied:
        if entry["seq"] in by_seq:duplicates+=1
        by_seq[entry["seq"]]=entry
    resolved_by_seq={r["seq"]:r for r in resolved}
    latencies=[];missing=0;wrong=0;no_outcome=0;outcomes={};silent={};silent_at=[];buffered={};pending_at_end=0
    for entry in sent:
        done=by_seq.get(entry["seq"])
        if done is None:missing+=1;continue
        if done["action"]!=entry["action"] or any(abs(a-b)>1e-6 for a,b in zip(done["aim"],entry["aim"])):wrong+=1
        if not done["outcome"]:
            no_outcome+=1;silent[entry["action"]]=silent.get(entry["action"],0)+1
            silent_at.append(dict(index=len(latencies),of=len(sent),seq=entry["seq"],action=entry["action"],detail=done.get("detail")))
        for outcome in done["outcome"]:outcomes[outcome]=outcomes.get(outcome,0)+1
        if done["outcome"]==["queued"] and done["action"]!="attack":
            # A buffered skill is only accounted for once it later plays or reports a refusal.
            later=resolved_by_seq.get(entry["seq"])
            if later is not None:buffered[later["outcome"]]=buffered.get(later["outcome"],0)+1
            elif last_tick is not None and done.get("tick",0)+60>last_tick:pending_at_end+=1
            else:
                no_outcome+=1;silent[entry["action"]]=silent.get(entry["action"],0)+1
                silent_at.append(dict(index=len(latencies),of=len(sent),seq=entry["seq"],action=entry["action"],detail="buffered, never resolved"))
        latencies.append((done["at"]-entry["at"])*1000)
    result=summary(latencies)
    result.update(sent=len(sent),applied=len(by_seq),missing=missing,duplicated=duplicates,wrong_action_or_aim=wrong,
        without_outcome=no_outcome,silent_actions=silent,silent_at=silent_at,outcomes=outcomes,
        buffered_resolution=buffered,buffered_pending_at_end=pending_at_end)
    return result

def measure(project,duration,negative=False,dtls=False):
    children=[]
    with tempfile.TemporaryDirectory(prefix="aether-party-wss-") as temporary:
        directory=Path(temporary)
        def launch(label,command):
            path=directory/(label+".log")
            with path.open("w") as log:
                process=subprocess.Popen(command,stdout=log,stderr=subprocess.STDOUT,
                    env={**os.environ,"XDG_DATA_HOME":str(directory/(label+"-data"))})
            children.append((process,path))
            return process,path
        def read(path,expected_tls_failure=False):
            content=path.read_text(errors="replace")
            if any("SCRIPT ERROR" in line or line.startswith("FAIL ") or (not expected_tls_failure and line.startswith("ERROR:")) for line in content.splitlines()):
                raise AssertionError(content[-3000:])
            return content
        def port_of(pair):
            process,path=pair
            def ready():
                content=read(path)
                if process.poll() is not None:raise AssertionError(content[-3000:])
                return next((int(line.split()[1]) for line in content.splitlines() if line.startswith("READY ")),None)
            return wait_for(ready,"WSS authority/bridge startup")
        try:
            certificate=directory/"certificate.pem";key=directory/"key.pem"
            subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-days","1",
                "-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost,IP:127.0.0.1",
                "-keyout",str(key),"-out",str(certificate)],capture_output=True,check=True)
            os.chmod(key,0o600)
            filtered=bool(os.environ.get("AETHER_TLS_FILTER_PORT"))
            if dtls:
                # The protected authority terminates DTLS itself; no bridge.
                authority=launch("authority",[GODOT,"--headless","--max-fps","120","--path",str(project/"game"),
                    "--script","res://tests/party_action_authority.gd","--",str(DTLS_PORT if filtered else 0),"--fixtures","--field","--party-size=4",
                    f"--certificate={certificate}",f"--key={key}"])
                endpoint=f"dtls://localhost:{port_of(authority)}"
                bridge=None
            else:
                authority=launch("authority",[GODOT,"--headless","--max-fps","120","--path",str(project/"game"),
                    "--script","res://network/authority_server.gd","--","0","--fixtures","--field","--party-size=4"])
                upstream=port_of(authority)
                bridge=launch("tls",[sys.executable,str(ROOT/"tools/fixtures/tls_bridge.py"),"--port",str(TLS_PORT if filtered else 0),
                    "--upstream",str(upstream),"--certificate",str(certificate),"--key",str(key)])
                endpoint=f"wss://127.0.0.1:{port_of(bridge)}"
            clients=[launch("client-"+str(i),[GODOT,"--headless","--max-fps","120","--path",str(project/"game"),
                "--script","res://tests/party_transport_probe.gd","--",endpoint,
                f"loopback-test-{i}",str(certificate),str(duration),str(i),*(["--wrong-hostname"] if negative else [])])
                for i in range(1 if negative else 4)]
            deadline=time.monotonic()+duration/1000+30
            results=[]
            for process,path in clients:
                process.wait(timeout=max(1,deadline-time.monotonic()))
                content=read(path,expected_tls_failure=negative)
                line=next((x[6:] for x in content.splitlines() if x.startswith("PROBE ")),None)
                if line is None:raise AssertionError("Native WSS probe omitted results: "+content[-3000:])
                result=json.loads(line)
                if negative:result["tls_failure_logged"]="TLS handshake error" in content
                result.update(summary(result.pop("samples_ms")))
                result["action_latency"]=summary(result.pop("action_samples_ms"))
                if dtls and not negative:result["sent_actions"]=[json.loads(x[5:]) for x in content.splitlines() if x.startswith("SENT ")]
                result["exit_code"]=process.returncode
                results.append(result)
            authority_log=read(authority[1],expected_tls_failure=negative)
            if bridge:read(bridge[1])
            if dtls and not negative:
                applied=[json.loads(x[7:]) for x in authority_log.splitlines() if x.startswith("ACTION ")]
                resolved=[json.loads(x[9:]) for x in authority_log.splitlines() if x.startswith("RESOLVED ")]
                steps=[int(x.split()[1]) for x in authority_log.splitlines() if x.startswith("STEP ")]
                for result in results:result["actions_processed"]=action_processing(result.pop("sent_actions"),
                    [a for a in applied if a["actor"]==result["actor_id"]],
                    [r for r in resolved if r["actor"]==result["actor_id"]],max(steps) if steps else None)
            if negative:
                if not all(r["identity_refused"] and r["tls_failure_logged"] and r["sent"]==0 and r["exit_code"]==0 for r in results):
                    raise AssertionError("Wrong TLS hostname was not refused before input: "+str(results))
            elif any(r["exit_code"]!=0 or r["failure"] or r["pending"] or not r["ack_samples"] for r in results):
                raise AssertionError("Native party probe failed: "+str(results))
            return results
        except Exception as error:
            evidence=ROOT/"build/verification/party-transport-failures"/str(time.time_ns())
            evidence.mkdir(parents=True)
            # Retain diagnostics, never ephemeral private keys or player data.
            for path in directory.glob("*.log"):shutil.copy2(path,evidence/path.name)
            raise AssertionError(f"{error}; evidence {evidence}") from error
        finally:
            for process,_ in reversed(children):
                if process.poll() is None:
                    process.terminate()
                    try:process.wait(timeout=3)
                    except subprocess.TimeoutExpired:process.kill();process.wait(timeout=3)

def worker(parent_ns,rtt,loss,duration,project,user,dtls=False):
    if os.readlink("/proc/self/ns/net")==parent_ns:raise RuntimeError("Refusing nonisolated qdisc change")
    subprocess.run(["ip","link","set","lo","up"],check=True)
    # Only the encrypted client<->proxy leg is impaired. Applying netem to the
    # upstream loopback leg too would double the declared RTT.
    commands=[
        ["tc","qdisc","add","dev","lo","root","handle","1:","prio","bands","3"],
        ["tc","qdisc","add","dev","lo","parent","1:3","handle","30:","netem","delay",f"{rtt/2:g}ms","loss",f"{loss:g}%"]]
    for direction in ("sport","dport"):
        commands.append(["tc","filter","add","dev","lo","protocol","ip","parent","1:0","prio","1","u32",
            "match","ip","protocol","17" if dtls else "6","0xff","match","ip",direction,str(DTLS_PORT if dtls else TLS_PORT),"0xffff","flowid","1:3"])
    for command in commands:subprocess.run(command,check=True,capture_output=True)
    measured=subprocess.run(["runuser","-u",user,"--",sys.executable,__file__,"--measure",str(project),str(duration),*(["--dtls"] if dtls else [])],
        capture_output=True,text=True,timeout=duration/1000+45,env={**os.environ,"AETHER_TLS_FILTER_PORT":str(TLS_PORT)})
    if measured.returncode:raise RuntimeError(measured.stderr[-5000:]+measured.stdout[-1000:])
    clients=json.loads(next(x[7:] for x in measured.stdout.splitlines() if x.startswith("RESULT ")))
    critical=(rtt,loss)==(100,2)
    return dict(rtt_ms=rtt,packet_loss_percent=loss,duration_ms=duration,clients=clients,
        mechanism="Linux isolated netns tc netem, "+("DTLS UDP" if dtls else "TLS")+" port only, half RTT per direction; native Party Controls/"+("DTLS" if dtls else "WSS"),
        netem_stats=subprocess.run(["tc","-s","qdisc","show","dev","lo"],capture_output=True,text=True,check=True).stdout,
        criterion_pass=(duration>=60000 and all(_client_pass(r,duration,dtls) for r in clients)) if critical else None)

def _client_pass(result,duration,dtls):
    """WSS: input acknowledgement. DTLS: authority-applied actions plus delivery stalls."""
    stalls=result["stalls_over_250_ms"]<=duration/60000
    if not dtls:return result["p95_ms"]<=150 and stalls
    processed=result["actions_processed"]
    return (stalls and processed["p95_ms"] is not None and processed["p95_ms"]<=150 and processed["missing"]==0
        and processed["duplicated"]==0 and processed["wrong_action_or_aim"]==0 and processed["without_outcome"]==0)

def main():
    if len(sys.argv)>1 and sys.argv[1]=="--measure":
        print("RESULT "+json.dumps(measure(Path(sys.argv[2]),int(sys.argv[3]),dtls="--dtls" in sys.argv)));return
    if len(sys.argv)>1 and sys.argv[1]=="--worker":
        print("RESULT "+json.dumps(worker(sys.argv[2],float(sys.argv[3]),float(sys.argv[4]),int(sys.argv[5]),Path(sys.argv[6]),sys.argv[7],"--dtls" in sys.argv)));return
    parser=argparse.ArgumentParser()
    parser.add_argument("--duration-ms",type=int,default=60000)
    parser.add_argument("--project",type=Path,default=ROOT)
    parser.add_argument("--cases",default="0:0,0:1,0:5,100:2,200:1,200:5")
    parser.add_argument("--output",type=Path,default=ROOT/"build/verification/party-wss-netem.json")
    parser.add_argument("--local-smoke",action="store_true")
    parser.add_argument("--identity-only",action="store_true")
    parser.add_argument("--dtls",action="store_true",help="Verified native datagrams instead of WSS")
    args=parser.parse_args()
    if args.dtls and args.output==ROOT/"build/verification/party-wss-netem.json":args.output=ROOT/"build/verification/party-dtls-netem.json"
    args.project=args.project.resolve()
    if not 1000<=args.duration_ms<=600000:parser.error("duration must be1000..600000ms")
    if args.local_smoke or args.identity_only:
        print(json.dumps(measure(args.project,args.duration_ms,args.identity_only,args.dtls)));return
    if os.getuid()!=0:parser.error("use WSL root for isolated netns setup; game remains unprivileged")
    user=pwd.getpwuid(args.project.stat().st_uid).pw_name
    if pwd.getpwnam(user).pw_uid==0:parser.error("project owner must be unprivileged")
    results=[]
    for case in args.cases.split(","):
        rtt,loss=map(float,case.split(":"))
        if not 0<=rtt<=2000 or not 0<=loss<=50:parser.error("invalid RTT/loss")
        run=subprocess.run(["unshare","--net","--",sys.executable,__file__,"--worker",os.readlink("/proc/self/ns/net"),
            str(rtt),str(loss),str(args.duration_ms),str(args.project),user,*(["--dtls"] if args.dtls else [])],capture_output=True,text=True,timeout=args.duration_ms/1000+60)
        result=json.loads(next(x[7:] for x in run.stdout.splitlines() if x.startswith("RESULT "))) if run.returncode==0 else dict(rtt_ms=rtt,packet_loss_percent=loss,error=run.stderr[-4000:])
        results.append(result);args.output.parent.mkdir(parents=True,exist_ok=True)
        args.output.write_text(json.dumps(results,indent=2)+"\n")
        print(json.dumps(result),flush=True)
    raise SystemExit(1 if any("error" in r or r.get("criterion_pass") is False for r in results) else 0)

if __name__=="__main__":main()
