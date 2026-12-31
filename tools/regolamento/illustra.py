#!/usr/bin/env python3
"""Illustrazioni in italiano per il regolamento: composizioni con le carte e le plance tradotte,
scene del gioco (prima e dopo un'azione), schemi e tabelle disegnati con didascalie italiane.

Uso: python3 tools/regolamento/illustra.py CARTELLA_SCENE
(le scene si fotografano con tools/regolamento/scene.gd). Scrive assets/regolamento/ill/*.jpg"""
import json, math, os, sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

QUI = os.path.dirname(os.path.abspath(__file__))
R = os.path.dirname(os.path.dirname(QUI))
SCENE = sys.argv[1] if len(sys.argv) > 1 else "/tmp/scene"
OUT = os.path.join(R, "assets", "regolamento", "ill")
os.makedirs(OUT, exist_ok=True)

PERG = (236, 222, 190)
INCH = (52, 34, 18)
ORO = (176, 128, 56)
SCURO = (34, 24, 14)


def F(nome, dim):
    return ImageFont.truetype(os.path.join(R, "assets", "font", nome), dim)


def titolo_f(d):
    return F("Cinzel.ttf", d)


def testo_f(d, b=False):
    return F("Philosopher-Bold.ttf" if b else "Philosopher-Regular.ttf", d)


def img(p):
    p = p if os.path.isabs(p) else os.path.join(R, p)
    return Image.open(p).convert("RGB")


def scena(nome):
    return img(os.path.join(SCENE, nome + ".png"))


def scena_z(nome, f=0.62, dx=0.0, dy=0.0):
    """Scena ingrandita al centro (le scene con più terre sono inquadrate larghe)."""
    im = scena(nome)
    w, h = im.size
    cw, ch = w * f, h * f
    x = (w - cw) / 2 + dx * w
    y = (h - ch) / 2 + dy * h
    return im.crop((int(x), int(y), int(x + cw), int(y + ch)))


def ritratto(sid):
    return img("assets/spiriti/%s/ritratto.webp" % sid)


def tela(w, h):
    """Pergamena con cornice dorata."""
    t = Image.new("RGB", (w, h), PERG)
    d = ImageDraw.Draw(t)
    for i in range(0, h, 3):
        c = int(6 * math.sin(i * 0.05) + 4 * math.sin(i * 0.013))
        d.line([(0, i), (w, i)], fill=(PERG[0] + c, PERG[1] + c, PERG[2] + c))
    d.rectangle([4, 4, w - 5, h - 5], outline=ORO, width=5)
    d.rectangle([12, 12, w - 13, h - 13], outline=(120, 86, 40), width=2)
    return t


def adatta(im, w, h):
    im = im.copy()
    im.thumbnail((w, h), Image.LANCZOS)
    return im


def copri(im, w, h):
    r = max(w / im.width, h / im.height)
    im = im.resize((int(im.width * r + 1), int(im.height * r + 1)), Image.LANCZOS)
    x = (im.width - w) // 2
    y = (im.height - h) // 2
    return im.crop((x, y, x + w, y + h))


def ombra_incolla(t, im, x, y, raggio=8):
    om = Image.new("RGBA", (im.width + 24, im.height + 24), (0, 0, 0, 0))
    ImageDraw.Draw(om).rectangle([12, 12, 12 + im.width, 12 + im.height], fill=(0, 0, 0, 120))
    om = om.filter(ImageFilter.GaussianBlur(raggio))
    t.paste(om, (x - 8, y - 6), om)
    t.paste(im, (x, y))
    ImageDraw.Draw(t).rectangle([x - 1, y - 1, x + im.width, y + im.height], outline=SCURO, width=2)


def scrivi_centro(d, cx, y, testo, font, colore=INCH, larg=None):
    righe = a_capo(d, testo, font, larg) if larg else [testo]
    for r in righe:
        w = d.textlength(r, font=font)
        d.text((cx - w / 2, y), r, font=font, fill=colore)
        y += font.size + 4
    return y


def a_capo(d, testo, font, larg):
    righe, cur = [], ""
    for p in testo.split():
        prova = (cur + " " + p).strip()
        if d.textlength(prova, font=font) <= larg or not cur:
            cur = prova
        else:
            righe.append(cur)
            cur = p
    if cur:
        righe.append(cur)
    return righe


def salva(t, nome):
    t.save(os.path.join(OUT, nome + ".jpg"), quality=84)
    return "res://assets/regolamento/ill/%s.jpg" % nome


# ------------------------------------------------------------------ composizioni

def collage(nome, voci, colonne, larg=1300, alt_cella=None, titolo=None, didascalia=None):
    """Immagini in griglia, ognuna con la sua etichetta italiana sotto."""
    righe = math.ceil(len(voci) / colonne)
    margine, sep, eti = 40, 26, 64
    cw = (larg - 2 * margine - (colonne - 1) * sep) // colonne
    ch = alt_cella or int(cw * 1.0)
    top = 90 if titolo else 40
    h = top + righe * (ch + eti + sep) + (70 if didascalia else 20)
    t = tela(larg, h)
    d = ImageDraw.Draw(t)
    if titolo:
        scrivi_centro(d, larg // 2, 28, titolo, titolo_f(38))
    for i, (im, et) in enumerate(voci):
        r, c = divmod(i, colonne)
        n_r = min(colonne, len(voci) - r * colonne)
        off = (colonne - n_r) * (cw + sep) // 2
        x = margine + off + c * (cw + sep)
        y = top + r * (ch + eti + sep)
        a = adatta(im, cw, ch)
        ombra_incolla(t, a, x + (cw - a.width) // 2, y + (ch - a.height) // 2)
        scrivi_centro(d, x + cw // 2, y + ch + 10, et, testo_f(26, True), larg=cw)
    if didascalia:
        scrivi_centro(d, larg // 2, h - 60, didascalia, testo_f(25), larg=larg - 80)
    return salva(t, nome)


def prima_dopo(nome, a, b, eti_a, eti_b, didascalia, larg=1500):
    """Due scene affiancate con la freccia: prima e dopo un'azione."""
    margine, freccia = 36, 90
    cw = (larg - 2 * margine - freccia) // 2
    ch = int(cw * a.height / a.width)
    h = 70 + ch + 70 + 110
    t = tela(larg, h)
    d = ImageDraw.Draw(t)
    for i, (im, et) in enumerate([(a, eti_a), (b, eti_b)]):
        x = margine + i * (cw + freccia)
        scrivi_centro(d, x + cw // 2, 26, et, titolo_f(32))
        ombra_incolla(t, copri(im, cw, ch), x, 80)
    cx, cy = larg // 2, 80 + ch // 2
    d.polygon([(cx - 30, cy - 34), (cx + 32, cy), (cx - 30, cy + 34)], fill=ORO, outline=SCURO)
    scrivi_centro(d, larg // 2, 80 + ch + 24, didascalia, testo_f(27), larg=larg - 90)
    return salva(t, nome)


def foto(nome, im, didascalia, larg=1400, ritaglio=None):
    """Una scena del gioco con la sua didascalia."""
    if ritaglio:
        w, h = im.size
        im = im.crop((int(ritaglio[0] * w), int(ritaglio[1] * h), int(ritaglio[2] * w), int(ritaglio[3] * h)))
    cw = larg - 60
    ch = int(cw * im.height / im.width)
    t = tela(larg, ch + 60 + 100)
    ombra_incolla(t, im.resize((cw, ch), Image.LANCZOS), 30, 30)
    scrivi_centro(ImageDraw.Draw(t), larg // 2, ch + 56, didascalia, testo_f(28), larg=larg - 80)
    return salva(t, nome)


def annotata(nome, im, punti, legenda, larg_img=1000, titolo=None):
    """Immagine con cerchietti numerati e la legenda in italiano accanto."""
    s = larg_img / im.width
    a = im.resize((larg_img, int(im.height * s)), Image.LANCZOS)
    lw = 560
    top = 80 if titolo else 30
    righe_h = 0
    tmp = ImageDraw.Draw(Image.new("RGB", (10, 10)))
    blocchi = []
    for i, voce in enumerate(legenda):
        r = a_capo(tmp, voce, testo_f(26), lw - 80)
        blocchi.append(r)
        righe_h += len(r) * 31 + 16
    h = max(a.height + top + 30, righe_h + top + 30)
    t = tela(30 + larg_img + 30 + lw, h)
    d = ImageDraw.Draw(t)
    if titolo:
        scrivi_centro(d, t.width // 2, 24, titolo, titolo_f(36))
    ombra_incolla(t, a, 30, top)
    for i, (x, y) in enumerate(punti):
        px, py = 30 + x * s, top + y * s
        d.ellipse([px - 22, py - 22, px + 22, py + 22], fill=(150, 40, 30), outline=(255, 240, 210), width=3)
        scrivi_centro(d, px, py - 16, str(i + 1), testo_f(27, True), (255, 245, 225))
    y = top + 10
    x0 = 30 + larg_img + 40
    for i, r in enumerate(blocchi):
        d.ellipse([x0, y, x0 + 36, y + 36], fill=(150, 40, 30))
        scrivi_centro(d, x0 + 18, y + 4, str(i + 1), testo_f(24, True), (255, 245, 225))
        yy = y + 2
        for riga in r:
            d.text((x0 + 50, yy), riga, font=testo_f(26), fill=INCH)
            yy += 31
        y = yy + 16
    return salva(t, nome)


def copertina(nome, titolo, sottotitolo, sids, sfondo=None):
    """Copertina di capitolo: ritratti degli Spiriti e titolo italiano."""
    w, h = 1500, 900
    t = Image.new("RGB", (w, h), SCURO)
    if sfondo is not None:
        t.paste(copri(sfondo, w, h), (0, 0))
    else:
        n = len(sids)
        cols = min(n, 5)
        rows = math.ceil(n / cols)
        cw, chh = w // cols, h // rows
        for i, sid in enumerate(sids):
            r, c = divmod(i, cols)
            t.paste(copri(ritratto(sid), cw, chh), (c * cw, r * chh))
    vel = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dv = ImageDraw.Draw(vel)
    dv.rectangle([0, h // 2 - 130, w, h // 2 + 130], fill=(20, 14, 8, 205))
    t.paste(vel, (0, 0), vel)
    d = ImageDraw.Draw(t)
    d.line([(80, h // 2 - 118), (w - 80, h // 2 - 118)], fill=ORO, width=3)
    d.line([(80, h // 2 + 118), (w - 80, h // 2 + 118)], fill=ORO, width=3)
    scrivi_centro(d, w // 2, h // 2 - 95, titolo, titolo_f(88), (245, 215, 150))
    scrivi_centro(d, w // 2, h // 2 + 30, sottotitolo, testo_f(38), (240, 228, 200), larg=w - 200)
    return salva(t, nome)


def schema_turno(nome, compatto=False):
    fasi = [("1. Fase degli Spiriti", ["Crescita", "Guadagna Energia", "Scegli e paga le carte Potere"], (70, 120, 160)),
            ("2. Poteri Veloci", ["Risolvi i Poteri Veloci (carte e Innati)"], (190, 120, 40)),
            ("3. Fase degli Invasori", ["Isola Flagellata", "Paura", "Devastare", "Costruire", "Esplorare", "Scorrimento delle carte"], (150, 40, 30)),
            ("4. Poteri Lenti", ["Risolvi i Poteri Lenti (carte e Innati)"], (90, 70, 140)),
            ("5. Il Tempo Passa", ["Scarta le carte giocate", "Danni ed Elementi svaniscono"], (80, 110, 60))]
    w = 1500
    h = 560
    t = tela(w, h)
    d = ImageDraw.Draw(t)
    scrivi_centro(d, w // 2, 26, "Il turno di gioco", titolo_f(40))
    bw = (w - 80 - 4 * 30) // 5
    for i, (tit, voci, col) in enumerate(fasi):
        x = 40 + i * (bw + 30)
        y = 100
        d.rounded_rectangle([x, y, x + bw, h - 40], radius=18, fill=(250, 240, 215), outline=col, width=5)
        d.rounded_rectangle([x, y, x + bw, y + 90], radius=18, fill=col)
        scrivi_centro(d, x + bw // 2, y + 14, tit, testo_f(28, True), (255, 248, 230), larg=bw - 20)
        yy = y + 110
        for v in voci:
            for r in a_capo(d, "- " + v, testo_f(25), bw - 30):
                d.text((x + 16, yy), r, font=testo_f(25), fill=INCH)
                yy += 30
            yy += 6
        if i < 4:
            ax = x + bw + 4
            d.polygon([(ax, h // 2 - 16), (ax + 22, h // 2), (ax, h // 2 + 16)], fill=ORO)
    return salva(t, nome)


def tabella(nome, titolo, intest, righe, note=None):
    w = 1500
    rh = 52
    h = 120 + rh * (len(righe) + 1) + (80 if note else 30)
    t = tela(w, h)
    d = ImageDraw.Draw(t)
    scrivi_centro(d, w // 2, 26, titolo, titolo_f(38))
    cols = len(intest)
    cw = [260] + [(w - 80 - 260) // (cols - 1)] * (cols - 1)
    y = 100
    x = 40
    for j, c in enumerate(intest):
        d.rectangle([x, y, x + cw[j], y + rh], fill=(120, 70, 30), outline=SCURO)
        scrivi_centro(d, x + cw[j] // 2, y + 12, c, testo_f(24, True), (255, 245, 225), larg=cw[j] - 10)
        x += cw[j]
    for i, r in enumerate(righe):
        y += rh
        x = 40
        for j, c in enumerate(r):
            d.rectangle([x, y, x + cw[j], y + rh], fill=(248, 238, 214) if i % 2 == 0 else (236, 222, 192), outline=(140, 110, 70))
            f = testo_f(23, j == 0)
            for k, riga in enumerate(a_capo(d, c, f, cw[j] - 14)[:2]):
                scrivi_centro(d, x + cw[j] // 2, y + (12 if len(a_capo(d, c, f, cw[j] - 14)) == 1 else 2) + k * 25, riga, f)
            x += cw[j]
    if note:
        scrivi_centro(d, w // 2, h - 66, note, testo_f(24), larg=w - 100)
    return salva(t, nome)


ELEMENTI = [("sole", "Sole"), ("luna", "Luna"), ("fuoco", "Fuoco"), ("aria", "Aria"), ("acqua", "Acqua"), ("terra", "Terra"), ("pianta", "Pianta"), ("animale", "Animale")]
SIGNIF = {"sole": "luce, dominio, ordine", "luna": "notte, cicli, mutamento", "fuoco": "calore, distruzione, desiderio",
          "aria": "vento, velocità, distanza", "acqua": "fluidità, guarigione, malattia", "terra": "solidità, forza, immobilità",
          "pianta": "verde, crescita, fertilità", "animale": "bestie, sangue, istinto"}


def elementi(nome):
    voci = []
    for k, n in ELEMENTI:
        im = Image.open(os.path.join(R, "assets/ui/elementi/%s.png" % k)).convert("RGBA")
        bg = Image.new("RGB", im.size, PERG)
        bg.paste(im, (0, 0), im)
        voci.append((bg, "%s: %s" % (n, SIGNIF[k])))
    return collage(nome, voci, 4, alt_cella=150, titolo="Gli otto Elementi")


PEZZI = [("esploratore", "Esploratore"), ("villaggio", "Villaggio"), ("citta", "Città"), ("dahan", "Dahan"),
         ("flagello", "Flagello"), ("presenza", "Presenza")]
SEGN_BC = [("bestia", "Bestie"), ("malattia", "Malattia"), ("selvaggio", "Terre Selvagge"), ("terre_aride", "Terre Aride")]
SEGN_NI = [("vitalita", "Vitalità"), ("scossa", "Scossa"), ("abisso", "Abisso"), ("incarna", "Incarna")]


def pezzo(t):
    im = scena("pezzo_" + t)
    w, h = im.size
    return im.crop((int(w * 0.28), int(h * 0.12), int(w * 0.72), int(h * 0.78)))


def main():
    P = {}
    base_sids = ["river_surges_in_sunlight", "lightning_s_swift_strike", "shadows_flicker_like_flame", "vital_strength_of_the_earth",
                 "a_spread_of_rampant_green", "thunderspeaker", "bringer_of_dreams_and_nightmares", "ocean_s_hungry_grasp"]
    P["copertina"] = copertina("copertina", "Spirit Island", "Siete gli Spiriti dell'isola: difendetela dagli Invasori", base_sids, scena("isola_inizio"))
    P["pezzi"] = collage("pezzi", [(pezzo(t), n) for t, n in PEZZI], 3, titolo="I pezzi sull'isola")
    P["segnalini_bc"] = collage("segnalini_bc", [(pezzo(t), n) for t, n in SEGN_BC], 4, titolo="I segnalini")
    P["segnalini_ni"] = collage("segnalini_ni", [(pezzo(t), n) for t, n in SEGN_NI], 4, titolo="I segnalini di Nature Incarnate")
    P["componenti"] = collage("componenti", [
        (img("assets/spiriti_it/river_surges_in_sunlight/plancia.webp"), "Plancia dello Spirito"),
        (img("assets/carte_it/poteri_minori/call_to_migrate.jpg"), "Potere Minore"),
        (img("assets/carte_it/poteri_maggiori/wrap_in_wings_of_sunlight.jpg"), "Potere Maggiore"),
        (img("assets/carte_it/river_surges_in_sunlight/wash_away.jpg"), "Potere Unico"),
        (img("assets/carte_it/paura/dahan_raid.jpg"), "Carta Paura"),
        (img("assets/carte_it/invasori/j.jpg"), "Carta Invasore"),
        (img("assets/schede_it/prussia.jpg"), "Scheda dell'Avversario"),
        (img("assets/schede_it/blitz.jpg"), "Scheda dello Scenario"),
    ], 4, alt_cella=300, titolo="I componenti")
    P["plancia_invasori"] = collage("plancia_invasori", [
        (img("assets/carte_it/invasori/j.jpg"), "Fase I"), (img("assets/carte_it/invasori/je.jpg"), "Fase II (con Escalation)"),
        (img("assets/carte_it/invasori/jw.jpg"), "Fase III"), (img("assets/carte_it/paura/dahan_raid.jpg"), "Carta Paura")],
        4, alt_cella=360, titolo="Le carte Invasore e le carte Paura",
        didascalia="Il mazzo Invasori: 3 carte di fase I, 4 di fase II e 5 di fase III, mescolate per fase e impilate con la fase I in cima.")
    P["turno"] = schema_turno("turno")
    P["isola"] = foto("isola", scena("isola_inizio"), "L'isola pronta per la prima partita: Città, Villaggi, Dahan e il Flagello stampati sulla plancia, la Presenza dello Spirito e la prima Esplorazione.")
    P["devasta"] = prima_dopo("devasta", scena("devasta_prima"), scena("devasta_dopo"), "Prima", "Dopo la Devastazione",
                              "Esploratore e Villaggio fanno 3 Danni: la terra prende il Flagello e un Dahan muore. Il Dahan sopravvissuto contrattacca con 2 Danni.")
    P["costruisci"] = prima_dopo("costruisci", scena_z("costruisci_prima"), scena_z("costruisci_dopo"), "Prima", "Dopo la Costruzione",
                                 "Dove ci sono Invasori si costruisce: un Villaggio se nella terra non ce ne sono, altrimenti una Città.")
    P["esplora"] = prima_dopo("esplora", scena_z("esplora_prima"), scena_z("esplora_dopo"), "Prima", "Dopo l'Esplorazione",
                              "Gli Esploratori arrivano nelle terre del tipo della carta vicine al mare o a un Villaggio o una Città.")
    P["sposta"] = prima_dopo("sposta", scena_z("sposta_prima"), scena_z("sposta_dopo"), "Prima", "Dopo",
                             "Radunare porta i pezzi da una terra vicina nella terra bersaglio; Spingere li manda dalla terra bersaglio in una terra vicina.")
    P["cascata"] = prima_dopo("cascata", scena_z("cascata_prima"), scena_z("cascata_dopo"), "Prima", "Dopo",
                              "Il Flagello aggiunto a una terra che ne ha già si propaga a cascata in una terra vicina.")
    P["presenza"] = foto("presenza", scena_z("presenza", 0.75), "Due Presenze nella stessa terra ne fanno un Luogo Sacro; una Presenza sola segna una terra dello Spirito.")
    P["pezzi_terra"] = foto("pezzi_terra", scena("pezzi"), "Invasori, Dahan e Flagello nella stessa terra: Esploratore, Villaggio, Città, Dahan e Flagello.")
    P["segnalini_terra"] = foto("segnalini_terra", scena_z("segnalini", 0.6), "Bestie, Malattia, Terre Selvagge e Terre Aride in una terra; a destra un Villaggio con la Discordia.")
    P["plancia_spirito"] = annotata("plancia_spirito", img("assets/spiriti_it/river_surges_in_sunlight/plancia.webp"),
        [(905, 40), (545, 280), (545, 430), (735, 555), (22, 805), (22, 740)],
        ["Crescita: ogni turno si sceglie una delle opzioni.",
         "Traccia dell'Energia: il numero più alto scoperto è l'Energia di ogni turno.",
         "Traccia delle carte giocabili: quante carte Potere si giocano a ogni turno.",
         "Poteri Innati: si attivano con gli Elementi delle carte giocate.",
         "Regola speciale dello Spirito.",
         "Nome dello Spirito."], larg_img=1000, titolo="La plancia dello Spirito")
    P["carta"] = annotata("carta", img("assets/carte_it/poteri_minori/call_to_migrate.jpg"),
        [(90, 80), (380, 80), (200, 495), (370, 495), (530, 495), (85, 480), (380, 690)],
        ["Costo in Energia.", "Nome del Potere.", "Velocità: Veloce o Lenta.", "Gittata dalla Presenza o dal Luogo Sacro.",
         "Terra bersaglio (o Spirito bersaglio).", "Elementi della carta.", "Effetto del Potere."], larg_img=560, titolo="La carta Potere")
    P["elementi"] = elementi("elementi")
    P["paura"] = collage("paura", [(img("assets/carte_it/paura/" + f), "") for f in ["dahan_raid.jpg", "avoid_the_dahan.jpg", "belief_takes_root.jpg"]], 3,
                         alt_cella=440, titolo="Le carte Paura",
                         didascalia="Ogni carta Paura ha tre effetti, uno per Livello di Terrore: più cresce il Terrore, più gli Invasori se ne vanno.")
    P["avversari"] = collage("avversari", [(img("assets/schede_it/%s.jpg" % k), n) for k, n in
                             [("prussia", "Brandeburgo-Prussia"), ("inghilterra", "Inghilterra"), ("svezia", "Svezia")]], 3, alt_cella=300,
                             titolo="Gli Avversari del gioco base")
    P["scenari"] = collage("scenari", [(img("assets/schede_it/%s.jpg" % k), n) for k, n in
                           [("blitz", "Blitz"), ("cuore_isola", "Proteggere il cuore dell'isola"), ("rituali", "Rituali del Terrore"), ("insurrezione", "Insurrezione dei Dahan")]],
                           2, alt_cella=330, titolo="Gli Scenari del gioco base")
    P["difficolta"] = tabella("difficolta", "Difficoltà di Avversari e Scenari", ["Difficoltà", "Scenari", "Brandeburgo-Prussia", "Inghilterra", "Svezia"], [
        ["0", "Blitz, Proteggere il cuore dell'isola", "", "", ""], ["1", "", "Livello base", "Livello base", "Livello base"],
        ["2", "", "Livello 1", "", "Livello 1"], ["3", "Rituali del Terrore", "", "Livello 1", ""], ["4", "Insurrezione dei Dahan", "Livello 2", "Livello 2", "Livello 2"],
        ["5", "", "", "", "Livello 3"], ["6", "", "Livello 3", "", "Livello 4"], ["7", "", "Livello 4", "Livello 3", ""],
        ["8", "", "", "", "Livello 5"], ["9", "", "Livello 5", "Livello 4", ""], ["10", "", "Livello 6", "Livello 5", "Livello 6"], ["11", "", "", "Livello 6", ""]],
        note="La mappa tematica aumenta la difficoltà di 3. La difficoltà è una guida: alcuni Spiriti vanno meglio o peggio contro certi Avversari.")
    P["storia"] = copertina("storia", "La storia finora", "I Dahan, gli Spiriti e gli Invasori venuti dal mare", base_sids[4:] + base_sids[:4])
    P["interfaccia"] = foto("interfaccia", img("assets/regolamento/interfaccia.jpg"), "Nella versione digitale il gioco tiene il conto di Energia, Elementi, Danni e Difesa: basta toccare le carte.")
    P["poteri_veloci_lenti"] = collage("poteri_veloci_lenti", [(img("assets/carte_it/poteri_minori/call_to_isolation.jpg"), "Veloce: si risolve prima degli Invasori"),
                                       (img("assets/carte_it/poteri_minori/call_to_migrate.jpg"), "Lento: si risolve dopo gli Invasori")], 2, alt_cella=520,
                                       titolo="Poteri Veloci e Lenti")
    P["dahan"] = collage("dahan", [(pezzo("dahan"), "Dahan: Salute 2, contrattaccano con 2 Danni")], 1, larg=900, alt_cella=480)
    P["invasori"] = collage("invasori", [(pezzo("esploratore"), "Esploratore: Salute 1, Danno 1"), (pezzo("villaggio"), "Villaggio: Salute 2, Danno 2"),
                                         (pezzo("citta"), "Città: Salute 3, Danno 3")], 3, titolo="Gli Invasori")
    P["flagello"] = collage("flagello", [(pezzo("flagello"), "Flagello")], 1, larg=900, alt_cella=480)
    P["incarna"] = collage("incarna", [(pezzo("incarna"), "Un'Incarna sull'isola")], 1, larg=900, alt_cella=480)
    # copertine delle espansioni
    P["cop_bc"] = copertina("cop_bc", "Branch & Claw", "Bestie, Malattia, Discordia ed Eventi", ["keeper_of_the_forbidden_wilds", "sharp_fangs_behind_the_leaves"])
    P["cop_ff"] = copertina("cop_ff", "Feather & Flame", "Quattro Spiriti e il Regno di Scozia", ["heart_of_the_wildfire", "serpent_slumbering_beneath_the_island", "downpour_drenches_the_world", "finder_of_paths_unseen"])
    P["cop_je"] = copertina("cop_je", "Jagged Earth", "Dieci Spiriti, sei giocatori, nuovi Avversari", ["volcano_looming_high", "stone_s_unyielding_defiance", "lure_of_the_deep_wilderness", "grinning_trickster_stirs_up_trouble", "shroud_of_silent_mist",
                            "vengeance_as_a_burning_plague", "many_minds_move_as_one", "fractured_days_split_the_sky", "shifting_memory_of_ages", "starlight_seeks_its_form"])
    P["cop_hz"] = copertina("cop_hz", "Horizons", "Cinque Spiriti per imparare", ["devouring_teeth_lurk_underfoot", "eyes_watch_from_the_trees", "fathomless_mud_of_the_swamp", "rising_heat_of_stone_and_sand", "sun_bright_whirlwind"])
    P["cop_ni"] = copertina("cop_ni", "Nature Incarnate", "Incarna, Aspetti e la Spedizione Mineraria", ["hearth_vigil", "towering_roots_of_the_jungle", "ember_eyed_behemoth", "relentless_gaze_of_the_sun", "wandering_voice_keens_delirium",
                            "breath_of_darkness_down_your_spine", "dances_up_earthquakes", "wounded_waters_bleeding"])
    P["isola_je"] = collage("isola_je", [(img("assets/isole/isola_e.webp"), "Plancia E"), (img("assets/isole/isola_f.webp"), "Plancia F")], 2, alt_cella=420,
                            titolo="Le plance E e F di Jagged Earth")
    P["avversari_je"] = collage("avversari_je", [(img("assets/schede_it/russia.jpg"), "Zarato di Russia"), (img("assets/schede_it/asburgo.jpg"), "Monarchia Asburgica")], 2, alt_cella=420,
                                titolo="Gli Avversari di Jagged Earth")
    P["scenari_bc"] = collage("scenari_bc", [(img("assets/schede_it/%s.jpg" % k), n) for k, n in [("dimenticati", "Poteri Dimenticati"), ("seconda_ondata", "Seconda Ondata"), ("coste", "Custodire le Coste"), ("fiamma", "Rituali della Fiamma Distruttrice")]],
                              2, alt_cella=330, titolo="Gli Scenari di Branch & Claw")
    json.dump(P, open(os.path.join(OUT, "indice.json"), "w"), indent=1)
    print(len(P), "illustrazioni")


if __name__ == "__main__":
    main()
