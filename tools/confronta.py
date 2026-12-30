#!/usr/bin/env python3
"""Confronta impostazioni della IA sulle stesse partite nuove.
Uso: python3 tools/confronta.py '<json pesi A>' ['<json pesi B>' ...] [--partite 96] [--inizio 1000]"""
import json, os, subprocess, sys, time
RADICE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = os.environ.get("GODOT", "godot")
args = sys.argv[1:]
N, INIZIO = 96, 1000
if "--partite" in args:
    i = args.index("--partite"); N = int(args[i + 1]); del args[i:i + 2]
if "--inizio" in args:
    i = args.index("--inizio"); INIZIO = int(args[i + 1]); del args[i:i + 2]
for conf in args:
    t0 = time.time()
    meta = N // 2
    procs = [subprocess.Popen([GODOT, "--headless", "--path", RADICE, "-s", "tools/allena.gd", "--", conf, str(a), str(q)],
                              stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True) for a, q in ((INIZIO, meta), (INIZIO + meta, N - meta))]
    vinte, turni, fl = 0, 0, 0
    for pr in procs:
        out, _ = pr.communicate()
        for r in out.splitlines():
            if r.startswith("RIS "):
                _, n, v, t, f = r.split(); vinte += int(v); turni += int(t); fl += max(0, int(f))
    print("%s vinte %d/%d turni medi %.1f flagello medio %.1f (%.0f min)" % (conf, vinte, N, turni / N, fl / N, (time.time() - t0) / 60), flush=True)
