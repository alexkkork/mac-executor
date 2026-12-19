#!/usr/bin/env python3
"""Send a Luau script to a running Rove (macOS) instance.

Rove listens on a loopback socket (first free port in 127.0.0.1:7243-7248).
Protocol: zlib.compress(b"RoveExec_vK29x" + script_utf8), send, half-close.

Usage:
    python3 send.py script.lua
    echo 'print("hello")' | python3 send.py -
"""
import socket
import sys
import zlib

KEY = b"RoveExec_vK29x"
PORTS = range(7243, 7249)


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: send.py <script.lua | ->", file=sys.stderr)
        return 2
    arg = sys.argv[1]
    src = sys.stdin.buffer.read() if arg == "-" else open(arg, "rb").read()

    payload = zlib.compress(KEY + src)
    for port in PORTS:
        try:
            s = socket.create_connection(("127.0.0.1", port), timeout=3)
        except OSError:
            continue
        with s:
            s.sendall(payload)
            s.shutdown(socket.SHUT_WR)
        print(f"sent {len(src)} bytes of script to Rove on port {port}")
        return 0

    print("could not reach Rove on 7243-7248 — is Roblox running and in a game?",
          file=sys.stderr)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
