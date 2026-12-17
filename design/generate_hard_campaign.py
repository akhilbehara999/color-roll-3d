"""Generate bounded, independently provable extension rooms for Color Roll 3D."""
import argparse
import hashlib
import json
import pathlib
import random

D = ((0, -1), (1, 0), (0, 1), (-1, 0))
def shift(p, d):
    return p[0] + d[0], p[1] + d[1]

def paths(cells, pads, walls):
    out = {}
    for p in cells:
        row = []
        for d in D:
            q = p
            tiles = []
            while True:
                nxt = shift(q, d)
                if nxt not in cells or frozenset((q, nxt)) in walls:
                    break
                tiles.append(nxt)
                if nxt in pads:
                    break
                q = nxt
            row.append(tuple(tiles))
        out[p] = row
    return out

def readrow(record):
    coords = list(map(tuple, record['cells']))
    return set(coords), coords[record['start']], {coords[i] for i in record['pads']}, {frozenset(coords[i] for i in e) for e in record['walls']}

def route_trace(edges, start, route):
    seen = {start}
    stops = [start]
    p = start
    for d in route:
        line = edges[p][d]
        assert line, (p, d)
        seen.update(line)
        p = line[-1]
        stops.append(p)
    return seen, stops

def closure(edges, start):
    queue = [start]
    seen = {start}
    for p in queue:
        for line in edges[p]:
            if line and line[-1] not in seen:
                seen.add(line[-1])
                queue.append(line[-1])
    return seen

def shape_key(cells):
    variants = []
    for transpose in (False, True):
        for sx in (-1, 1):
            for sy in (-1, 1):
                arr = [(sx * (y if transpose else x), sy * (x if transpose else y)) for x, y in cells]
                lo_x = min(x for x,y in arr)
                lo_y = min(y for x,y in arr)
                variants.append(tuple(sorted((x-lo_x,y-lo_y) for x,y in arr)))
    return min(variants)

def solve_room(room, anchor, pads, walls):
    """Find exact open and closed coverage distances by complete BFS."""
    states = sorted(room | {anchor})
    bit = {p: 1 << i for i,p in enumerate(states)}
    target = (1 << len(states)) - 1
    raw = paths(set(states), pads, walls)
    accessible = closure(raw, anchor)
    if any(anchor not in closure(raw,p) for p in accessible):
        return None
    if len([p for p in accessible if sum(bool(line) for line in raw[p]) >= 3]) < 2:
        return None
    edges = {p: [(line[-1], sum(bit[q] for q in line), k) for k,line in enumerate(raw[p]) if line] for p in accessible}
    initial = (anchor,bit[anchor])
    queue = [initial]
    trail = {initial: None}
    open_length = None
    for pos, mask in queue:
        if mask == target and (open_length is None or pos == anchor):
            state = (pos,mask)
            route = []
            while trail[state] is not None:
                state, d = trail[state]
                route.append(d)
            if open_length is None:
                open_length = len(route)
            if pos == anchor:
                return route[::-1], open_length
        if len(trail) >= 100000:
            return None
        for q, gain, d in edges[pos]:
            next_state = q,mask | gain
            if next_state not in trail:
                trail[next_state] = ((pos,mask),d)
                queue.append(next_state)
    return None

def find_room(rng, current, source_board, anchors, excluded_shapes, desired, min_length, max_width, max_height, attempts):
    cells,start,pads,walls = current
    source_paths,reachable = source_board
    # No existing successful swipe may pass through a new turnaround pad.
    passed = {tile for p in reachable for path in source_paths[p] for tile in path[:-1]}
    options = sorted((p,q) for p in anchors if p not in passed for d in D if (q := shift(p,d)) not in cells)
    if not options:
        return None
    min_x,max_x=min(x for x,y in cells),max(x for x,y in cells)
    min_y,max_y=min(y for x,y in cells),max(y for x,y in cells)
    best=None
    for _ in range(attempts):
        anchor,first=rng.choice(options)
        room={first}
        extent=(min(min_x,first[0]),max(max_x,first[0]),min(min_y,first[1]),max(max_y,first[1]))
        if extent[1]-extent[0]>=max_width or extent[3]-extent[2]>=max_height:
            continue
        target=min(19, desired+rng.randint(-1,2), 120-len(cells))
        while len(room)<target:
            choices=[]
            for p in sorted(room):
                for d in D:
                    q=shift(p,d);x,y=q
                    if q in cells or q in room or max(extent[1],x)-min(extent[0],x)>=max_width or max(extent[3],y)-min(extent[2],y)>=max_height:
                        continue
                    joint=sum(shift(q,v) in room for v in D)
                    # Favor inlets and bends without forcing every room into the same outline.
                    weight=3 if joint==1 else 2 if joint==2 else 1
                    choices.extend([q]*weight)
            if not choices:
                break
            q=rng.choice(choices)
            room.add(q)
            extent=(min(extent[0],q[0]),max(extent[1],q[0]),min(extent[2],q[1]),max(extent[3],q[1]))
        if len(room)<max(7,desired-2):
            continue
        signature=shape_key(room)
        if signature in excluded_shapes:
            continue
        barrier={frozenset((p,q)) for p in room for d in D if (q:=shift(p,d)) in cells and (p,q)!=(first,anchor)}
        neighbors={p:[shift(p,d) for d in D if shift(p,d) in room] for p in room}
        connections=sum(map(len,neighbors.values()))//2
        if connections<len(room):  # at least one real loop, not a long offshoot
            continue
        possible=sorted(p for p,nbs in neighbors.items() if len(nbs)>=2)
        for _ in range(7):
            n=min(len(possible),rng.randrange(1,6))
            added_pads=set(rng.sample(possible,n)) | {anchor}
            closed=solve_room(room,anchor,added_pads,barrier)
            if closed is None:
                continue
            route,minimum=closed
            if minimum<min_length:
                continue
            new=(cells|room,start,pads|added_pads,walls|barrier)
            newpaths=paths(new[0],new[2],new[3])
            # Every original swipe must still have exactly the same stops and paint.
            # The only new exits from base stops are previously blocked launch directions.
            if any(newpaths[p][i]!=line for p in reachable for i,line in enumerate(source_paths[p]) if line):
                continue
            rank=(min(minimum,14),len(room),-len(barrier),len(route))
            if best is None or rank>best[0]:
                best=rank,new,anchor,route,minimum,signature
            if minimum >= min_length+2 and len(room) >= desired:
                return best
    return best

def emit_layout(current):
    cells,start,pads,walls=current
    x0=min(x for x,y in cells); y0=min(y for x,y in cells)
    ordered=sorted(cells,key=lambda p:(p[1],p[0]))
    idx={p:i for i,p in enumerate(ordered)}
    return {'cells':[[x-x0,y-y0] for x,y in ordered],
            'start':idx[start],
            'pads':sorted(idx[p] for p in pads),
            'walls':sorted(sorted(idx[p] for p in pair) for pair in walls)}

def modify(level, obj, route, signatures):
    cells,start,pads,walls=readrow(obj)
    edges=paths(cells,pads,walls)
    seen,stops=route_trace(edges,start,route)
    assert seen==cells,level
    rng=random.Random(3127500+level)
    reachable=closure(edges,start)
    base=edges,reachable
    wanted=2 if level<=60 else 1
    current=cells,start,pads,walls
    rooms={}
    for i in range(wanted):
        want=(15 if level<=100 else 11) if i==0 else 10
        minimum=(10 if level<=100 else 7) if i==0 else 6
        attempts=100 if level<=100 else 22
        result=find_room(rng,current,base,set(stops[:-1])-rooms.keys(),signatures,want,minimum,11,17,attempts)
        if result is None and i==0 and level<=100:
            result=find_room(rng,current,base,set(stops[:-1])-rooms.keys(),signatures,12,8,11,17,240)
        if result is None and i==0 and level>100:
            # Last-resort fit for the densest late boards; never widen beyond 11 columns.
            result=find_room(random.Random(153+level),current,base,set(stops[:-1]),signatures,10,8,11,18,600)
        if result is None:
            break
        _,current,p,room_route,minimum,sig=result
        rooms[p]=(room_route,minimum)
        signatures.add(sig)
    if not rooms:
        return None,None
    combined=[]
    inserted=set()
    for p,d in zip(stops,route):
        if p in rooms and p not in inserted:
            combined.extend(rooms[p][0])
            inserted.add(p)
        combined.append(d)
    assert inserted==rooms.keys()
    shifted=emit_layout(current)
    a,b,c,d=readrow(shifted)
    new_edges=paths(a,c,d)
    assert route_trace(new_edges,b,combined)[0]==a
    prefix=set([b]);p=b
    for k,direction in enumerate(combined):
        pth=new_edges[p][direction]
        prefix.update(pth);p=pth[-1]
        if prefix==a:
            combined=combined[:k+1];break
    # Any route projected onto the original board is still a valid base route.
    # Each unique room has exactly one connection: count unavoidable room moves,
    # allowing the final room to be left open instead of returning to its anchor.
    closing_distances=[len(route) for route,minimum in rooms.values()]
    open_savings=max(len(route)-minimum for route,minimum in rooms.values())
    added_floor=sum(closing_distances)-open_savings
    # Prior exact BFS proves base minima only through 100; later reference lengths
    # remain upper bounds. The added floor is valid relative to either base optimum.
    rank=[len(cells),len(a),len(route),len(combined),added_floor,
          sum(sum(bool(x) for x in edges[p])>=3 for p in reachable),
          sum(sum(bool(x) for x in new_edges[p])>=3 for p in closure(new_edges,b))]
    assert len(a)<=120
    label=obj['label']
    if level<=60 and label=='EXPERT':
        label='MASTER'
    return {**shifted,'solution':combined,'label':label},rank

def main():
    args=argparse.ArgumentParser()
    args.add_argument('levels',type=pathlib.Path)
    args.add_argument('routes',type=pathlib.Path)
    args.add_argument('output',type=pathlib.Path)
    args.add_argument('metrics',type=pathlib.Path)
    args.add_argument('--end',type=int,default=500)
    opt=args.parse_args()
    levels=json.loads(opt.levels.read_text())
    routes=json.loads(opt.routes.read_text())
    assert len(levels)==len(routes)==500
    out={};stats={};signatures=set()
    for i in range(51,opt.end+1):
        if i in (96,144):
            continue
        row,data=modify(i,levels[i-1],routes[i-1],signatures)
        if row:
            out[i]=row;stats[i]=data
        if i%10==0 or i==51:
            print(i,len(out),data,flush=True)
    output={str(k):v for k,v in out.items()}
    opt.output.write_text(json.dumps(output,separators=(',',':'))+'\n')
    opt.metrics.write_text(json.dumps(stats,separators=(',',':'))+'\n')
    print("sha256",hashlib.sha256(opt.output.read_bytes()).hexdigest())

if __name__=='__main__':
    main()

