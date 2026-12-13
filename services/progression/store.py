"""Trusted development storage. No gameplay formulas and no client grant endpoint."""
import hashlib
import json
import os
from pathlib import Path
import secrets
import sqlite3
import time

class Conflict(ValueError):
    pass

def canonical(value):
    def normalize(v):
        if isinstance(v,float) and v.is_integer(): return int(v)
        if isinstance(v,list): return [normalize(entry) for entry in v]
        if isinstance(v,dict): return {key:normalize(entry) for key,entry in v.items()}
        return v
    value = normalize(value)
    return json.dumps(value, sort_keys=True, separators=(",", ":"), allow_nan=False)

def text(value):
    return isinstance(value, str) and 0 < len(value) <= 160

class Store:
    VERSION = 2

    def __init__(self, path):
        self.path = Path(path)
        existing = self.path.exists()
        self.db = sqlite3.connect(self.path, timeout=3)
        try:
            self.db.execute("PRAGMA synchronous=FULL")
            self.db.execute("PRAGMA journal_mode=DELETE")
            if self.db.execute("PRAGMA integrity_check").fetchone()[0] != "ok":
                raise ValueError("corrupt_database")
            version = self.db.execute("PRAGMA user_version").fetchone()[0]
            if version > self.VERSION or (existing and version not in (1,2)):
                raise ValueError("unsupported_database_schema")
            if existing:
                required = {"profiles":{"owner","revision","blob"},"ledger":{"op","binding","receipt"}}
                if version == 2: required["tickets"] = {"hash","owner","scope","expires","used"}
                for table, columns in required.items():
                    actual = {row[1] for row in self.db.execute(f"PRAGMA table_info({table})")}
                    if actual != columns: raise ValueError("invalid_database_schema")
            if version == 1:
                backup = self.path.with_suffix(self.path.suffix + ".pre-v2.bak")
                if backup.exists():
                    raise ValueError("migration_backup_exists")
                target = sqlite3.connect(backup)
                try:
                    self.db.backup(target)
                finally:
                    target.close()
            with self.db:
                self.db.execute("CREATE TABLE IF NOT EXISTS profiles(owner TEXT PRIMARY KEY, revision INTEGER NOT NULL, blob TEXT NOT NULL)")
                self.db.execute("CREATE TABLE IF NOT EXISTS ledger(op TEXT PRIMARY KEY, binding TEXT NOT NULL, receipt TEXT NOT NULL)")
                self.db.execute("CREATE TABLE IF NOT EXISTS tickets(hash TEXT PRIMARY KEY, owner TEXT NOT NULL, scope TEXT NOT NULL, expires REAL NOT NULL, used INTEGER NOT NULL DEFAULT 0)")
                self.db.execute("PRAGMA user_version=2")
        except Exception:
            self.db.close()
            raise

    def close(self):
        self.db.close()

    def profile(self, owner):
        if not text(owner): raise ValueError("owner")
        row = self.db.execute("SELECT blob FROM profiles WHERE owner=?", (owner,)).fetchone()
        return json.loads(row[0]) if row else None

    def commit(self, owner, op, type, payload, expected, profile, receipt, *, fault=None):
        if not all(text(v) for v in (owner,op,type)) or not isinstance(payload,dict) or not isinstance(receipt,dict):
            raise ValueError("schema")
        binding = canonical({"owner":owner,"type":type,"payload":payload})
        self.db.execute("BEGIN IMMEDIATE")
        try:
            old = self.db.execute("SELECT binding,receipt FROM ledger WHERE op=?",(op,)).fetchone()
            if old:
                if old[0] != binding: raise Conflict("operation_conflict")
                self.db.rollback()
                return json.loads(old[1])
            if not isinstance(expected,int) or isinstance(expected,bool) or expected < 0 or not isinstance(profile,dict) or profile.get("owner") != owner or profile.get("schema") not in (2,3,4,5) or profile.get("revision") != expected+1:
                raise ValueError("profile_schema")
            row = self.db.execute("SELECT revision FROM profiles WHERE owner=?",(owner,)).fetchone()
            if (row[0] if row else 0) != expected: raise Conflict("stale_revision")
            self.db.execute("INSERT INTO profiles VALUES(?,?,?) ON CONFLICT(owner) DO UPDATE SET revision=excluded.revision,blob=excluded.blob",(owner,expected+1,canonical(profile)))
            self.db.execute("INSERT INTO ledger VALUES(?,?,?)",(op,binding,canonical(receipt)))
            if fault == "before_commit": os._exit(71)  # explicit subprocess test hook, not exposed by service
            self.db.commit()
            if fault == "after_commit": os._exit(72)
            return receipt
        except BaseException:
            self.db.rollback()
            raise

    def issue_ticket(self, owner, scope, lifetime=60):
        if not text(owner) or not text(scope) or not 0 < lifetime <= 120: raise ValueError("ticket_schema")
        ticket = secrets.token_urlsafe(32)
        digest = hashlib.sha256(ticket.encode()).hexdigest()
        with self.db:
            self.db.execute("INSERT INTO tickets(hash,owner,scope,expires) VALUES(?,?,?,?)",(digest,owner,scope,time.time()+lifetime))
        return ticket

    def redeem(self, ticket, scope):
        if not text(ticket) or not text(scope): raise ValueError("ticket_schema")
        self.db.execute("BEGIN IMMEDIATE")
        try:
            digest = hashlib.sha256(ticket.encode()).hexdigest()
            row = self.db.execute("SELECT owner,scope,expires,used FROM tickets WHERE hash=?",(digest,)).fetchone()
            if not row or row[1] != scope or row[2] <= time.time() or row[3]: raise ValueError("invalid_ticket")
            self.db.execute("UPDATE tickets SET used=1 WHERE hash=?",(digest,))
            self.db.commit()
            return row[0]
        except BaseException:
            self.db.rollback()
            raise
