# Spiriti di Branch & Claw: Custode delle Terre Selvagge Proibite, Zanne Affilate dietro le Foglie.
from minori import c, scelta, E, V, C, D
def u(*a, **k):
    r=c(*a, **k); r["tipo"]="unica"; return r
CARTE=[
 u("boon_of_growing_power","Boon of Growing Power",1,"lenta",["sole","luna","pianta"],None,"presenza","spirito",
   [{"op":"carta_potere"},{"op":"se_altro_spirito","eff":[{"op":"energia","n":1}]}]),
 u("regrow_from_roots","Regrow from Roots",1,"lenta",["acqua","terra","pianta"],1,"presenza",["giungla","palude"],
   [{"op":"se_al_massimo","pezzo":"flagello","n":2,"eff":[{"op":"rimuovi","pezzi":["flagello"],"n":1}]}]),
 u("sacrosanct_wilderness","Sacrosanct Wilderness",2,"veloce",["sole","terra","pianta"],1,"presenza","senza_flagello",
   [{"op":"spingi","pezzi":D,"n":2},scelta([{"op":"danno","per":"selvaggio","n":2}],[{"op":"aggiungi","pezzo":"selvaggio","n":1}])]),
 u("towering_wrath","Towering Wrath",3,"lenta",["sole","fuoco","pianta"],1,"luogo_sacro","qualsiasi",
   [{"op":"paura","n":2},{"op":"danno","per":"luoghi_sacri_vicini","n":2},{"op":"distruggi","pezzi":D,"n":99}]),
 u("prey_on_the_builders","Prey on the Builders",1,"veloce",["luna","fuoco","animale"],0,"presenza","qualsiasi",
   [{"op":"raduna","pezzi":["bestia"],"n":1,"fino":True},{"op":"se_presente","pezzo":"bestia","eff":[{"op":"speciale","id":"salta_costruzione"}]}]),
 u("teeth_gleam_from_darkness","Teeth Gleam from Darkness",1,"lenta",["luna","pianta","animale"],1,"presenza_giungla","senza_flagello",
   [scelta([{"op":"paura","n":1},{"op":"aggiungi","pezzo":"bestia","n":1}],[{"op":"se_presente","pezzo":"bestia","eff":[{"op":"se_invasori","eff":[{"op":"paura","n":3}]}]}])]),
 u("terrifying_chase","Terrifying Chase",1,"lenta",["sole","animale"],0,"presenza","qualsiasi",
   [{"op":"speciale","id":"caccia_terrificante"}]),
 u("too_near_the_jungle","Too Near the Jungle",0,"lenta",["pianta","animale"],1,"presenza_giungla","qualsiasi",
   [{"op":"paura","n":1},{"op":"distruggi","pezzi":E,"n":1}]),
]
SPIRITI={
 "keeper_of_the_forbidden_wilds":{
  "nome_en":"Keeper of the Forbidden Wilds","nome":"Il Custode delle Terre Selvagge Proibite","nome_breve":"Custode Selvaggio",
  "colore":"#6f8f2f","crescita_scelte":2,
  "crescita":[[{"op":"recupera_carte"},{"op":"energia","n":1}],[{"op":"carta_potere"}],
    [{"op":"presenza","g":3,"terreni":"selvaggio_o_presenza"},{"op":"energia","n":1}],
    [{"op":"costo","n":3},{"op":"carta_potere"},{"op":"presenza","g":3,"terreni":"senza_flagello"}]],
  "energia":[2,"sole",4,5,"pianta",7,8,9],"giocate":[1,2,2,3,4,"5r"],
  "regole_speciali":["terreno_proibito"],
  "carte_uniche":["boon_of_growing_power","regrow_from_roots","sacrosanct_wilderness","towering_wrath"],
  "preparazione":[{"terreno":"giungla","scelta":"piu_alta","segnalino":"selvaggio"}],
  "innati":[
   {"nome_en":"Punish Those Who Trespass","nome":"Punire Chi Oltrepassa","velocita":"lenta","gittata":0,"da":"presenza","bersaglio":"qualsiasi",
    "livelli":[{"el":{"sole":2,"fuoco":1,"pianta":2},"eff":[{"op":"danno","n":2},{"op":"distruggi","pezzi":D,"n":1}]},
               {"el":{"sole":2,"fuoco":2,"pianta":3},"eff":[{"op":"danno","per":"coppie_sole_pianta","n":1}]},
               {"el":{"pianta":4},"eff":[]}]},
   {"nome_en":"Spreading Wilds","nome":"Terre Selvagge che Dilagano","velocita":"lenta","gittata":1,"da":"presenza","bersaglio":"senza_flagello",
    "livelli":[{"el":{"sole":2},"eff":[{"op":"spingi","pezzi":E,"per_elemento_diviso":["sole",2],"n":1}]},
               {"el":{"pianta":1},"eff":[{"op":"se_assente","pezzo":"esploratore","eff":[{"op":"aggiungi","pezzo":"selvaggio","n":1}]}]},
               {"el":{"pianta":3},"eff":[{"op":"gittata","n":1}]},
               {"el":{"aria":1},"eff":[{"op":"gittata","n":1}]}]}]},
 "sharp_fangs_behind_the_leaves":{
  "nome_en":"Sharp Fangs Behind the Leaves","nome":"Zanne Affilate dietro le Foglie","nome_breve":"Zanne Affilate",
  "colore":"#b3262b","crescita_scelte":2,
  "crescita":[[{"op":"costo","n":1},{"op":"recupera_carte"},{"op":"carta_potere"}],
    [{"op":"presenza","g":3,"terreni":"giungla_o_bestie"}],
    [{"op":"carta_potere"},{"op":"energia","n":1}],[{"op":"energia","n":3}]],
  "energia":[1,"animale","pianta",2,"animale",3,4],"giocate":[2,2,3,"recupera_una",4,"5r"],
  "regole_speciali":["alleato_delle_bestie","richiamo_dei_predatori"],
  "carte_uniche":["prey_on_the_builders","teeth_gleam_from_darkness","terrifying_chase","too_near_the_jungle"],
  "preparazione":[{"terreno":"giungla","scelta":"piu_alta","segnalino":"bestia"},{"terreno":"","scelta":"con_bestie_ovunque"}],
  "innati":[
   {"nome_en":"Ranging Hunt","nome":"Caccia Errante","velocita":"veloce","gittata":1,"da":"presenza","bersaglio":"senza_flagello",
    "livelli":[{"el":{"animale":2},"eff":[{"op":"raduna","pezzi":["bestia"],"n":1,"fino":True}]},
               {"el":{"pianta":2,"animale":3},"eff":[{"op":"danno","per":"bestia","n":1}]},
               {"el":{"animale":2},"eff":[{"op":"spingi","pezzi":["bestia"],"n":2,"fino":True}]}]},
   {"nome_en":"Frenzied Assault","nome":"Assalto Frenetico","velocita":"lenta","gittata":1,"da":"presenza","bersaglio":"bestie",
    "livelli":[{"el":{"luna":1,"fuoco":1,"animale":4},"eff":[{"op":"paura","n":1},{"op":"danno","n":2},{"op":"rimuovi","pezzi":["bestia"],"n":1}]},
               {"el":{"luna":1,"fuoco":2,"animale":5},"eff":[{"op":"paura","n":1},{"op":"danno","n":1}]}]}]},
}
REGOLE={
 "terreno_proibito":"Ogni volta che crei un tuo Luogo Sacro, Spingi via tutti i Dahan da quella terra. Gli Eventi non spostano mai i Dahan nei tuoi Luoghi Sacri, ma i Poteri sì.",
 "alleato_delle_bestie":"La tua Presenza può muoversi con le Bestie: quando una Bestia lascia una tua terra per un'altra, porti con lei 1 tua Presenza.",
 "richiamo_dei_predatori":"In ogni fase degli Spiriti puoi sostituire 1 tua Presenza con 1 Bestia. La Presenza sostituita esce dal gioco.",
}
