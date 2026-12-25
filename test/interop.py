#!/usr/bin/env python3
"""Holds this package against the Protobuf library of Google (pip install grpcio-tools).

  interop.py <interop program> [rounds] [seed]

protoc compiles the `.proto` text the package writes. Then both sides read the same messages, whole and broken ones: they must
agree on which are valid, on the values in them, and on what they write.
"""
import importlib, subprocess, sys, tempfile, os
from google.protobuf.message import DecodeError

program, rounds, seed = sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else "5000", sys.argv[3] if len(sys.argv) > 3 else "1"


def run(*args):
    return subprocess.run([program, *args], check=True, capture_output=True, text=True).stdout


def words(m):
    out = [m.a, m.b, m.c, m.d, int(m.e), m.h, m.i, m.m, m.k.hex(), *m.w]
    kind = m.WhichOneof("u")
    if kind in ("tick", "step", "number"):
        out.append(f"{kind}_{getattr(m, kind)}")
    return ",".join(map(str, out))


with tempfile.TemporaryDirectory() as work:
    with open(os.path.join(work, "peer.proto"), "w") as f:
        f.write(run("proto"))
    subprocess.run([sys.executable, "-m", "grpc_tools.protoc", "-I", work, "--python_out", work, "peer.proto"], check=True)
    sys.path.insert(0, work)
    Root = importlib.import_module("peer_pb2").Root
    path = os.path.join(work, "lines")
    with open(path, "w") as f:
        for i, line in enumerate(run("make", rounds, seed).splitlines()):
            try:
                m = Root.FromString(bytes.fromhex(line))
            except DecodeError:
                f.write(f"{line} bad\n")
                continue
            if i % 2 == 1 and m.z:
                continue  # a map made by accident
            f.write(f"{line} {m.SerializeToString().hex()} {words(m)}\n")
    sys.exit(subprocess.run([program, "check", path]).returncode)
