#!/usr/bin/env python3
"""Allenatore della IA di Spirit Island: ricerca locale sui pesi con partite di prova fisse.

Ogni gruppo di pesi gioca le stesse N partite (stessi Spiriti, isole, semi): il confronto è a coppie.
Un mutante sostituisce il migliore solo se vince almeno MARGINE partite in più.
Il migliore viene salvato in dati/ia_pesi.json, che la IA carica all'avvio.
Uso: python3 tools/allena.py [minuti] [partite]
"""
import json, math, os, random, subprocess, sys, time

RADICE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = os.environ.get("GODOT", "godot")
MINUTI = float(sys.argv[1]) if len(sys.argv) > 1 else 60
N = int(sys.argv[2]) if len(sys.argv) > 2 else 96
MARGINE = 2
LOG = os.path.join(RADICE, "tools/allenamento/log.jsonl")
USCITA = os.path.join(RADICE, "dati/ia_pesi.json")

PESI = {"PESO_PRESENZA": 1.0, "PESO_ENERGIA": 0.8, "PESO_GIOCATE": 1.2, "PESO_QUALITA": 0.2, "PESO_PAURA": 6.0,
        "PESO_MINACCIA": 1.0, "W_SALUTE": 0.6, "W_VILLAGGIO": 2.4, "W_CITTA": 3.8, "W_FLAGELLO_TERRA": 3.0,
        "W_DAHAN": 1.6, "W_PRESENZA": 2.5, "W_FLAGELLO": 8.0, "W_POCO_FLAGELLO": 12.0}
if os.path.exists(USCITA):
    PESI.update(json.load(open(USCITA)))


def gioca(pesi, inizio, quante):
    cmd = [GODOT, "--headless", "--path", RADICE, "-s", "tools/allena.gd", "--", json.dumps(pesi), str(inizio), str(quante)]
    return subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)


def valuta(pesi):
    meta = N // 2
    procs = [gioca(pesi, 0, meta), gioca(pesi, meta, N - meta)]
    vinte, turni, fl = 0, 0, 0
    for pr in procs:
        out, _ = pr.communicate()
        for riga in out.splitlines():
            if riga.startswith("RIS "):
                _, n, v, t, f = riga.split()
                vinte += int(v); turni += int(t); fl += max(0, int(f))
    # spareggio: turni sopravvissuti e Flagello rimasto valgono poco rispetto alle vittorie
    return vinte, vinte + turni / (N * 20.0) + fl / (N * 40.0)


def muta(pesi):
    nuovi = dict(pesi)
    for k in random.sample(list(nuovi), random.choice([1, 2, 2, 3])):
        nuovi[k] = round(nuovi[k] * math.exp(random.gauss(0, 0.4)), 3)
    return nuovi


def registra(voce):
    with open(LOG, "a") as f:
        f.write(json.dumps(voce) + "\n")


fine = time.time() + MINUTI * 60
migliore = dict(PESI)
vb, sb = valuta(migliore)
registra({"tipo": "partenza", "vinte": vb, "punteggio": sb, "pesi": migliore})
print("partenza", vb, "/", N, flush=True)
gen = 0
while time.time() < fine:
    gen += 1
    cand = muta(migliore)
    vc, sc = valuta(cand)
    accettato = vc >= vb + MARGINE or (vc >= vb and sc > sb + 0.05)
    registra({"tipo": "prova", "gen": gen, "vinte": vc, "punteggio": sc, "accettato": accettato, "pesi": cand})
    print("gen", gen, "vinte", vc, "migliore", vb, "accettato" if accettato else "", flush=True)
    if accettato:
        migliore, vb, sb = cand, vc, sc
        json.dump(migliore, open(USCITA, "w"), indent=1, sort_keys=True)
print("FINE migliore", vb, "/", N, json.dumps(migliore), flush=True)
