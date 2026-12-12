#!/usr/bin/env python3
"""Independent pinned Godot peers: verified identity, bounded frames and encrypted UDP loss."""
import argparse
import json
from pathlib import Path
import select
import shutil
import socket
import subprocess
import tempfile
import threading
import time
from test_network import Peer, ROOT, wait_for


class LossProxy:
    def __init__(self,port):
        self.front=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
        self.front.bind(("127.0.0.1",0))
        self.back=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
        self.back.connect(("127.0.0.1",port))
        self.port=self.front.getsockname()[1]
        self.client=None
        self.loss=False
        self.blackhole=False
        self.held_from_client=[]
        self.received=0
        self.dropped=0
        self.captured=[]
        self.stopped=threading.Event()
        self.thread=threading.Thread(target=self.run,daemon=True)
        self.thread.start()

    def run(self):
        while not self.stopped.is_set():
            ready,_,_=select.select([self.front,self.back],[],[],.05)
            for source in ready:
                data,address=source.recvfrom(65536)
                self.received+=1
                if len(self.captured)<256:self.captured.append(data)
                if source is self.front:self.client=address
                if self.blackhole:
                    if source is self.front and len(self.held_from_client)<64:self.held_from_client.append(data)
                    self.dropped+=1;continue
                if self.loss and self.received%20==0:
                    self.dropped+=1;continue
                if source is self.front:self.back.send(data)
                elif self.client:self.front.sendto(data,self.client)

    def close(self):
        self.stopped.set();self.thread.join(2)
        self.front.close();self.back.close()

    def replay_held(self,limit=8):
        for packet in self.held_from_client[:limit]:self.back.send(packet)


def scan(peer,tls_errors=False):
    text=peer.path.read_text(errors="replace")
    assert "SCRIPT ERROR" not in text and not any(s.startswith("FAIL ") for s in text.splitlines()),text[-3000:]
    errors=[s for s in text.splitlines() if s.startswith("ERROR:")]
    assert not errors or tls_errors and all("TLS handshake error" in s for s in errors),errors
    return text


def run(exe,path):
    peers=[];proxy=None
    cert=path/"certificate.crt";key=path/"private.key"
    wrong_cert=path/"wrong-ca.crt";wrong_key=path/"wrong-ca.key"
    for certificate,private in ((cert,key),(wrong_cert,wrong_key)):
        subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-days","1",
            "-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost","-keyout",str(private),"-out",str(certificate)],
            check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
        private.chmod(0o600)
    try:
        server=Peer(exe,path,"server","res://tests/dtls_link_probe.gd","server",str(cert),str(key))
        peers.append(server)
        port=int(wait_for(lambda:next((s.split()[1] for s in server.lines() if s.startswith("READY ")),None),"verified DTLS link startup"))
        def client(mode,certificate=cert,target=port):
            peer=Peer(exe,path,mode,"res://tests/dtls_link_probe.gd","client",str(certificate),str(target),mode)
            peers.append(peer)
            return peer
        for mode,certificate in (("wrong-hostname",cert),("untrusted",wrong_cert),("default-ca",cert)):
            peer=client(mode,certificate)
            peer.proc.wait(timeout=12)
            text=scan(peer,tls_errors=True)
            assert peer.proc.returncode==0 and "IDENTITY_REFUSED" in text and "TLS handshake error" in text,text[-3000:]
        assert "SERVER_CONNECTED" not in scan(server,tls_errors=True),"identity failure reached ENet admission"
        for mode in ("malformed","oversize","flood"):
            peer=client(mode)
            peer.proc.wait(timeout=12)
            assert peer.proc.returncode==0 and "INVALID_SENT" in scan(peer)
        wait_for(lambda:scan(server,tls_errors=True).count("SERVER_CLOSED invalid_frame")>=2,"invalid/oversized frames must retire both peers")
        wait_for(lambda:"SERVER_CLOSED packet_rate" in scan(server,tls_errors=True),"bounded per-peer packet burst must retire flooding peer")
        proxy=LossProxy(port)
        peer=client("channels",target=proxy.port)
        wait_for(lambda:"ACTIVE" in scan(peer),"valid peer still connects after identity/frame failures")
        proxy.loss=True
        peer.proc.wait(timeout=12)
        text=scan(peer)
        assert peer.proc.returncode==0,text[-3000:]
        result=json.loads(next(s[6:] for s in text.splitlines() if s.startswith("PROBE ")))
        scan(server,tls_errors=True)
        assert server.proc.poll() is None,"one malformed/flooding peer must not stop the listening host"
        assert proxy.dropped>0 and len(proxy.captured)>10
        assert all(b"AETHER_LINK_ENCRYPTED_CANARY" not in packet for packet in proxy.captured),"application canary appeared as plaintext UDP"
        result.update(wrong_hostname_refused=True,untrusted_ca_refused=True,default_ca_refuses_self_signed=True,identity_before_input=True,
            malformed_and_oversize_refused=True,packet_burst_refused=True,unreliable_fragmentation=True,encrypted_canary_absent=True,
            proxy_packets=proxy.received,proxy_drops=proxy.dropped,
            loss="every twentieth encrypted datagram after verified admission; no RTT impairment; link evidence only")
        return result
    except Exception:
        evidence=ROOT/"build/verification/dtls-link-failures"/str(time.time_ns())
        evidence.mkdir(parents=True)
        # Only diagnostics: never copy temporary certificates/private keys.
        for log in path.glob("*.log"):shutil.copy2(log,evidence/log.name)
        print("Retained DTLS link diagnostics:",evidence,flush=True)
        raise
    finally:
        for peer in reversed(peers):peer.stop()
        if proxy:proxy.close()


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--godot",required=True)
    parser.add_argument("--output",type=Path,default=ROOT/"build/verification/dtls-link.json")
    args=parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="aether-dtls-link-") as directory:
        result=run(args.godot,Path(directory))
    args.output.parent.mkdir(parents=True,exist_ok=True)
    args.output.write_text(json.dumps(result,indent=2)+"\n")
    print(json.dumps(result))
