import tempfile
import unittest
import subprocess
import sys
import sqlite3
import json
import time
from pathlib import Path

class StoreTests(unittest.TestCase):
    def test_commit_retry_conflict(self):
        from store import Store, Conflict
        with tempfile.TemporaryDirectory() as directory:
            store = Store(Path(directory)/"progress.db")
            p = {"schema":2,"owner":"alice","revision":1}
            first = store.commit("alice", "op-1", "finish", {"hunt":"h1"}, 0, p, {"ok":True})
            self.assertEqual(first, store.commit("alice", "op-1", "finish", {"hunt":"h1"}, 0, p, {"ok":True}))
            self.assertEqual(store.profile("alice"), p)
            with self.assertRaises(Conflict):
                store.commit("bob", "op-1", "finish", {"hunt":"h1"}, 0, {**p,"owner":"bob"}, {})
            with self.assertRaises(Conflict):
                store.commit("alice", "op-1", "finish", {"hunt":"other"}, 0, p, {})
            self.assertEqual(first,store.commit("alice","op-1","finish",{"hunt":"h1"},999,{"changed":"derived"},{"changed":True}))
            with self.assertRaises(Conflict):
                store.commit("alice","op-1","craft",{"hunt":"h1"},0,p,{})
            with self.assertRaises(Conflict):
                store.commit("alice","op-2","finish",{},0,p,{})
            store.close()

    def test_crash_boundaries_and_restart_retry(self):
        from store import Store
        script = "from store import Store; import sys; s=Store(sys.argv[1]); s.commit('alice','op-1','finish',{'hunt':'h'},0,{'schema':2,'owner':'alice','revision':1},{'earned':3},fault=sys.argv[2])"
        for fault,exitcode in (("before_commit",71),("after_commit",72)):
            with self.subTest(fault=fault),tempfile.TemporaryDirectory() as directory:
                path = Path(directory)/"p.db"
                result = subprocess.run([sys.executable,"-c",script,str(path),fault],cwd=Path(__file__).parent,capture_output=True,text=True)
                self.assertEqual(result.returncode,exitcode,result.stderr)
                store = Store(path)
                self.assertEqual(store.profile("alice") is not None,fault == "after_commit")
                receipt = store.commit("alice","op-1","finish",{"hunt":"h"},0,{"schema":2,"owner":"alice","revision":1},{"earned":3})
                self.assertEqual(receipt,{"earned":3})
                self.assertEqual(store.db.execute("SELECT count(*) FROM ledger").fetchone()[0],1)
                self.assertEqual(store.profile("alice")["revision"],1)
                store.close()

    def test_write_failure_rolls_back_no_receipt(self):
        from store import Store
        with tempfile.TemporaryDirectory() as directory:
            store = Store(Path(directory)/"p.db")
            self.assertEqual(store.db.execute("PRAGMA synchronous").fetchone()[0],2)
            store.db.execute("CREATE TRIGGER write_failure BEFORE INSERT ON ledger BEGIN SELECT RAISE(ABORT,'disk-write-fixture'); END")
            with self.assertRaises(sqlite3.DatabaseError):
                store.commit("alice","op","finish",{},0,{"schema":2,"owner":"alice","revision":1},{"ok":True})
            self.assertIsNone(store.profile("alice"))
            self.assertEqual(store.db.execute("SELECT count(*) FROM ledger").fetchone()[0],0)
            store.close()

    def test_tickets_scope_expiry_hash_and_replay(self):
        from store import Store
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory)/"p.db"
            store = Store(path)
            ticket = store.issue_ticket("alice","hunt-1")
            self.assertNotIn(ticket,path.read_bytes().decode(errors="ignore"))
            with self.assertRaises(ValueError): store.redeem(ticket,"hunt-2")
            self.assertEqual(store.redeem(ticket,"hunt-1"),"alice")
            store.close()
            store = Store(path)
            with self.assertRaises(ValueError): store.redeem(ticket,"hunt-1")
            expired = store.issue_ticket("alice","hunt-1")
            with store.db: store.db.execute("UPDATE tickets SET expires=0")
            with self.assertRaises(ValueError): store.redeem(expired,"hunt-1")
            with self.assertRaises(ValueError): store.redeem("alice","hunt-1")
            store.close()

    def test_migration_backup_and_refusal(self):
        from store import Store
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory)/"p.db"
            store = Store(path)
            with store.db:
                store.db.execute("DROP TABLE tickets")
                store.db.execute("PRAGMA user_version=1")
            store.close()
            store = Store(path)
            self.assertTrue(Path(str(path)+".pre-v2.bak").exists())
            self.assertEqual(store.db.execute("PRAGMA user_version").fetchone()[0],2)
            with store.db: store.db.execute("PRAGMA user_version=99")
            store.close()
            with self.assertRaises(ValueError): Store(path)
            db = sqlite3.connect(path)
            db.execute("PRAGMA user_version=1")
            db.close()
            with self.assertRaises(ValueError): Store(path)  # never overwrite migration backup
            path.write_bytes(b"corrupt fixture")
            with self.assertRaises(sqlite3.DatabaseError): Store(path)

    def test_profile_validation(self):
        from store import Store
        with tempfile.TemporaryDirectory() as directory:
            store = Store(Path(directory)/"p.db")
            for p in ({"schema":99,"owner":"alice","revision":1},{"schema":2,"owner":"bob","revision":1},{"schema":2,"owner":"alice","revision":2}):
                with self.assertRaises(ValueError): store.commit("alice","op","finish",{},0,p,{})
            store.close()

if __name__ == "__main__":
    unittest.main()
