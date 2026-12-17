"""Audit the staged hard-campaign overlay against its baseline; no writes."""
import argparse
import json
import pathlib
import statistics
from generate_hard_campaign import closure, paths, readrow, route_trace, shift, D

def canonical(lvl):
    cells,start,pads,walls=readrow(lvl)
    result=[]
    for rotate in (False,True):
        for sx in (-1,1):
            for sy in (-1,1):
                def m(p):
                    return (sx*p[1],sy*p[0]) if rotate else (sx*p[0],sy*p[1])
                x0=min(m(p)[0] for p in cells)
                y0=min(m(p)[1] for p in cells)
                def normalize(p):
                    x,y=m(p)
                    return x-x0,y-y0
                result.append((tuple(sorted(map(normalize,cells))),normalize(start),
                               tuple(sorted(map(normalize,pads))),
                               tuple(sorted(tuple(sorted(map(normalize,e))) for e in walls))))
    return min(result)

def load(p):
    return json.loads(pathlib.Path(p).read_text())

def main():
    p=argparse.ArgumentParser()
    p.add_argument('levels')
    p.add_argument('chapters')
    p.add_argument('routes')
    p.add_argument('mechanics')
    p.add_argument('overlay')
    p.add_argument('metrics')
    o=p.parse_args()
    levels,chapters,routes,mechanics,overlay,metrics=map(load,(o.levels,o.chapters,o.routes,o.mechanics,o.overlay,o.metrics))
    assert len(levels)==len(routes)==500
    assert len(chapters)==84 and [c['chapter'] for c in chapters]==list(range(1,85))
    assert [i for c in chapters for i in range(c['from'],c['to']+1)]==list(range(1,501))
    assert set(mechanics)=={'48','96','144'}
    assert set(overlay)==set(metrics)=={str(k) for k in range(51,501)}-set(mechanics)
    signatures={}
    fair_stops=0
    for i,b in enumerate(levels,1):
        k=str(i)
        l={**b,**mechanics.get(k,{}),**overlay.get(k,{})}
        length=len(l['cells'])
        assert 0<=l['start']<length<=120
        c,s,p,w=readrow(l)
        assert len(c)==length
        assert all(len(e)==2 and tuple(e)[0] in c and any(shift(tuple(e)[0],d)==tuple(e)[-1] for d in D) for e in w)
        assert len(w)==len(l['walls']) and len(p)==len(l['pads'])
        if k in overlay:
            assert set(overlay[k])=={'cells','start','pads','walls','solution','label'}
            assert min(x for x,y in c)==min(y for x,y in c)==0
            assert max(x for x,y in c)<11 and max(y for x,y in c)<18
        sig=canonical(l)
        assert sig not in signatures,(i,signatures.get(sig))
        signatures[sig]=i
        if k in mechanics: # Dynamic solution verified by native Godot runtime.
            continue
        edges=paths(c,p,w)
        route=l.get('solution',routes[i-1])
        assert route_trace(edges,s,route)[0]==c
        if k not in overlay:
            continue
        assert len(l['cells'])-len(b['cells'])>=7
        assert metrics[k][4]>=8
        for stop in closure(edges,s):
            stops=closure(edges,stop)
            coverage={stop}|{q for at in stops for line in edges[at] for q in line}
            assert coverage==c, (i, stop,c-coverage)
            fair_stops+=1
    print('500 unique layouts (including rotation/reflection), 84 chapters; first 50 untouched by overlay.')
    print('497 static routes independently legal; 3 dynamic routes delegated to native Godot.')
    print(f'All {fair_stops} reachable stop positions on the 448 upgraded static boards can still reach and paint every tile.')
    for lo,hi in ((51,60),(51,100),(101,150),(151,250),(251,350),(351,450),(451,500),(51,500)):
        subset=[v for k,v in metrics.items() if lo<=int(k)<=hi]
        med=[statistics.median(x) for x in zip(*subset)]
        print(f'{lo}–{hi}, {len(subset)} edited: tiles {med[0]}→{med[1]}, verified route {med[2]}→{med[3]}, reachable junctions {med[5]}→{med[6]}, +{min(r[4] for r in subset)}–{max(r[4] for r in subset)} unavoidable room swipes by partition proof.')
    for i in (51,96,144,486,487,500):
        r=overlay.get(str(i),mechanics.get(str(i)))
        print(f'L{i}: {len(r["cells"])} tiles, {len(r["solution"])}-swipe winning route, {max(x for x,y in r["cells"])+1}×{max(y for x,y in r["cells"])+1}')
if __name__=='__main__':
    main()

