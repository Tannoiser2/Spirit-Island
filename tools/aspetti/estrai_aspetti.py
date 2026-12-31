# Estrazione degli Aspetti (carte nelle borse degli Spiriti) dal modulo TTS.
import json,re,os,collections
src=open('estrai_je.py').read()
cut=src.index("je=next(find(top,'Jagged Earth'))")
exec(src[:cut].replace("OUT='je'","OUT='aspetti'"))
NOMI=['Sunshine','Travel','Haven','Pandemonium','Wind','Immense','Sparking','Mentor','Intensify','Dark Fire','Foreboding','Madness','Amorphous','Reach','Nourishing','Might','Resilience','Warrior','Tactician','Deeps','Lair','Tangles','Regrowth','Violence','Enticing','Stranded','Spreading Hostility','Unconstrained','Encircle','Transforming','Locus']
backcount=collections.Counter()
allc=[]
def walk(o,chain):
    if isinstance(o,dict):
        n=str(o.get('Nickname',''))
        if o.get('Name') in('Card','CardCustom') and n in NOMI and 'Spirit Randomizer' not in chain and 'Trash Can' not in chain:
            allc.append((o,chain[-1] if chain else ''))
        if o.get('Name') in('Card','CardCustom'):
            for v in (o.get('CustomDeck') or {}).values(): backcount[v.get('BackURL')]+=1
        for k,v in o.items(): walk(v, chain+([n] if n else []))
    elif isinstance(o,list):
        for v in o: walk(v,chain)
walk(d,[])
seen=set(); res=[]
for o,sp in allc:
    cd=list(o['CustomDeck'].values())[0]
    key=(o['Nickname'],cd['FaceURL'],o['CardID'])
    if key in seen: continue
    seen.add(key)
    k=sum(1 for r in res if r['name']==o['Nickname'])
    nome=o['Nickname']+('' if k==0 else '_%d'%k)
    card(o,'carte',{'spirito':sp},nome=nome)
    e=man[-1]
    # retro proprio (non condiviso): lo salvo
    if backcount[cd['BackURL']]<=2 and cd.get('BackIsHidden') is not True:
        b=img(cd['BackURL'])
        if b:
            w=b.width//cd['NumWidth']; h=b.height//cd['NumHeight']; i=o['CardID']%100
            if not cd.get('UniqueBack'):
                bb=b if (cd['NumWidth']==1 and cd['NumHeight']==1) else b.crop(((i%cd['NumWidth'])*w,(i//cd['NumWidth'])*h,(i%cd['NumWidth']+1)*w,(i//cd['NumWidth']+1)*h))
            else:
                bb=b.crop(((i%cd['NumWidth'])*w,(i//cd['NumWidth'])*h,(i%cd['NumWidth']+1)*w,(i//cd['NumWidth']+1)*h))
            e['retro']=save(bb,'carte',nome,'_retro')
    res.append({'name':o['Nickname'],'file':e['file'],'retro':e.get('retro'),'spirito':sp})
json.dump(res,open('aspetti/manifest.json','w'),indent=1,ensure_ascii=False)
print(len(res),'carte; mancanti',miss)
for r in res: print(r['name'],'|',r['spirito'],'|',bool(r['retro']))
