#!/usr/bin/env python3
"""A loopback relay in front of the trusted progression service that holds back some replies.

Tests opt in with AETHERHUNT_TEST_SLOW_STORE="FRACTION:MILLISECONDS" (for example "0.3:150": three replies in ten
arrive 150 ms late). wrap(port) then returns the relay's port instead of the service's; without the variable it
returns the port unchanged. Requests are forwarded untouched; the delay is seeded, so a run is repeatable.
"""
import os
import random
import socket
import threading


def _relay(client, upstream_port, fraction, delay, rng, lock):
    with client:
        try:
            with socket.create_connection(("127.0.0.1", upstream_port), timeout=10) as upstream:
                request = client.makefile("rb").readline(1048577)
                upstream.sendall(request)
                reply = upstream.makefile("rb").readline(1048577)
                with lock:
                    late = rng.random() < fraction
                if late:
                    threading.Event().wait(delay)
                client.sendall(reply)
        except OSError:
            pass


def start(upstream_port, fraction, delay_ms, seed=1):
    """Starts the relay. Returns (port, stop)."""
    listener = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    listener.bind(("127.0.0.1", 0))
    listener.listen(64)
    rng, lock, stopped = random.Random(seed), threading.Lock(), threading.Event()

    def serve():
        while not stopped.is_set():
            try:
                client, _ = listener.accept()
            except OSError:
                return
            threading.Thread(target=_relay, args=(client, upstream_port, fraction, delay_ms / 1000.0, rng, lock),
                             daemon=True).start()

    threading.Thread(target=serve, daemon=True).start()

    def stop():
        stopped.set()
        listener.close()

    return listener.getsockname()[1], stop


def wrap(port):
    """The port a test should give the authority: the relay's when AETHERHUNT_TEST_SLOW_STORE is set."""
    setting = os.environ.get("AETHERHUNT_TEST_SLOW_STORE", "")
    if not setting:
        return int(port)
    fraction, delay_ms = setting.split(":")
    relay_port, _ = start(int(port), float(fraction), float(delay_ms))
    return relay_port
