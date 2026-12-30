#!/usr/bin/env python3
"""Confronto su partite nuove (mai viste dall'allenatore) tra i pesi di partenza e quelli allenati.
Uso: python3 tools/convalida.py [partite] [primo_indice]"""
import json, os, subprocess, sys
RADICE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = os.environ.get("GODOT", "godot")
N = int(sys.argv[1]) if len(sys.argv) > 1 else 96
INIZIO = int(sys.argv[2]) if len(sys.argv) > 2 else 1000
PARTENZA = {"PESO_PRESENZA": 1.0, "PESO_ENERGIA": 0.8, "PESO_GIOCATE": 1.2, "PESO_QUALITA": 0.2, "PESO_PAURA": 6.0,
            "PESO_MINACCIA": 1.0, "W_SALUTE": 0.6, "W_VILLAGGIO": 2.4, "W_CITTA": 3.8, "W_FLAGELLO_TERRA": 3.0,
            "W_DAHAN": 1.6, "W_PRESENZA": 2.5, "W_FLAGELLO": 8.0, "W_POCO_FLAGELLO": 12.0}
ALLENATI = dict(PARTENZA)
ALLENATI.update(json.load(open(os.path.join(RADICE, "dati/ia_pesi.json"))))


def lancia(pesi, a, q):
    return subprocess.Popen([GODOT, "--headless", "--path", RADICE, "-s", "tools/allena.gd", "--", json.dumps(pesi), str(a), str(q)],
                            stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)


def conta(procs):
    v = 0
    for pr in procs:
        out, _ = pr.communicate()
        v += sum(int(r.split()[2]) for r in out.splitlines() if r.startswith("RIS "))
    return v


meta = N // 2
for nome, pesi in (("partenza", PARTENZA), ("allenati", ALLENATI)):
    vinte = conta([lancia(pesi, INIZIO, meta), lancia(pesi, INIZIO + meta, N - meta)])
    print(nome, vinte, "/", N, flush=True)
