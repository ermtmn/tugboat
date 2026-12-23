import re,sys,collections as C
rows=[]
for f in sys.argv[1:]:
    for l in open(f):
        if l.startswith("R|MAÇ") and "maç1 " not in l:
            g=dict(re.findall(r'(\S+?)=(\S+)',l)); h=eval(l[l.index("hasar=")+6:]); rows.append((g,h,"ölüm= hasar" in l.replace("ölüm=  ","ölüm= ") or "ölüm= " in l, "kendi" in l))
by=C.defaultdict(list)
for r in rows: by[r[0]["rakip"]].append(r)
for k,v in by.items():
    n=len(v); a=lambda x:sum(float(r[0][x].rstrip("sn")) for r in v)/n
    print(k,"n",n,"ort.sıra %.1f"%a("sıra"),"ilk3 %%%d"%(100*sum(int(r[0]["sıra"])<=3 for r in v)/n),"kazanma %%%d"%(100*sum(r[0]["sıra"]=="1" for r in v)/n),"eleme %.1f süre %.0f"%(a("eleme"),a("süre")),"30sn altı ölüm %%%d"%(100*sum(float(r[0]["süre"])<32 and r[0]["sıra"]!="1" for r in v)/n),"kendi hatası %%%d"%(100*sum(r[3] for r in v)/n),"halat isabet %%%d"%(100*sum(int(r[0]["halat"].split("/")[0]) for r in v)/max(1,sum(int(r[0]["halat"].split("/")[1]) for r in v))))
    t=C.Counter()
    for r in v: t.update(r[1])
    s=sum(t.values()); print("   hasar:",{a:"%%%d"%(100*b/s) for a,b in t.most_common()})
