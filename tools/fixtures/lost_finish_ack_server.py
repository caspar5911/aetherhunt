"""Test-only real progression handler: commit the first victory, then drop its ACK.
No alternate auth/schema/storage logic; used only by tools/test_progression.py.
"""
import argparse,json,os,socketserver,sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'services/progression'))
from server import Handler
from store import Store
class DropFirstFinish:
 def __init__(self,writer,server):self.writer,self.server=writer,server
 def __getattr__(self,name):return getattr(self.writer,name)
 def write(self,data):
  response=json.loads(data);receipt=response.get('receipt',{})
  if self.server.field_proof and not self.server.field_dropped and receipt.get('type')=='field_kill' and receipt.get('operation','').startswith(self.server.field_owner+':'):
   self.server.field_seen+=1
   if self.server.field_seen<self.server.field_drop_after:return self.writer.write(data)
   self.server.field_dropped=True
   store=Store(self.server.path)
   try:profile=store.profile(self.server.field_owner)
   finally:store.close()
   self.server.field_proof.write_text(json.dumps({'dropped':True,'durable_xp_before_ack':profile['adventure']['xp']}))
   return len(data)
  if not self.server.dropped and receipt.get('operation','').endswith(':finish'):
   self.server.dropped=True
   store=Store(self.server.path)
   try:profile=store.profile('fixture-alice')
   finally:store.close()
   self.server.proof.write_text(json.dumps({'dropped':True,'durable_wins_before_ack':profile['wins']}))
   return len(data)
  return self.writer.write(data)
class FixtureHandler(Handler):
 def setup(self):super().setup();self.wfile=DropFirstFinish(self.wfile,self.server)
def main():
 parser=argparse.ArgumentParser();parser.add_argument('--db',required=True);parser.add_argument('--port',type=int,default=0);parser.add_argument('--proof',required=True);parser.add_argument('--field-proof');parser.add_argument('--field-owner',default='fixture-field');parser.add_argument('--field-drop-after',type=int,default=1);args=parser.parse_args()
 token=os.environ.get('AETHERHUNT_AUTHORITY_TOKEN','')
 if not 32<=len(token)<=160:raise SystemExit('Authority credential required in environment')
 Store(args.db).close()
 with socketserver.TCPServer(('127.0.0.1',args.port),FixtureHandler) as server:
  server.token,server.path,server.proof,server.dropped=token,args.db,Path(args.proof),False
  server.field_proof=Path(args.field_proof) if args.field_proof else None
  server.field_dropped=False
  server.field_owner,server.field_drop_after,server.field_seen=args.field_owner,args.field_drop_after,0
  print('READY',server.server_address[1],flush=True);server.serve_forever()
if __name__=='__main__':main()
