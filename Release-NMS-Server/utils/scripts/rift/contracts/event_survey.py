"""Rebuild provisional event anchors from the local EQNAVMESH files.

VF 2026-12-22: run from utils/scripts/rift (python -B contracts/event_survey.py); needs heist/tests/survey.py and the
local .nav files it reads. It REPLACES paradox_hunt/.../paradoxhunt_maps.lua and salvage_run/.../salvage_maps.lua.
"""
from pathlib import Path
import sys,math
sys.path.insert(0,str(Path("heist/tests").resolve()))
from survey import surface
def survey(zone,city):
    step=4 if city else 20
    grid=surface(zone,step)
    floor={p:max(h) for p,h in grid.items()}
    # Reject the broad flat planes below city streets and the deep water or ravine floors.
    limits={"qeynos":(-9,10),"freportw":(-9,10),"overthere":(-70,90),"firiona":(-5,110),"swampofnohope":(5,120),"eastwastes":(90,230),"burningwood":(-370,50)}
    low,high=limits.get(zone,(-130,200))
    floor={p:h for p,h in floor.items() if low<h<high}
    del grid
    def nearby(p):
        x,y=p
        for dx,dy in ((0,step),(0,-step),(step,0),(-step,0)):
            q=x+dx,y+dy
            if q in floor and abs(floor[p]-floor[q])<step*.65: yield q
    unseen=set(floor)
    best=[]
    while len(unseen)>len(best):
        todo=[unseen.pop()]
        for p in todo:
            for q in nearby(p):
                if q in unseen:
                    unseen.remove(q)
                    todo.append(q)
        if len(todo)>len(best):best=todo
    valid=set(best)
    center=tuple(sum(c)/len(best) for c in zip(*best))
    def closest(p,options):return min(options,key=lambda q:(math.dist(q,p),q))
    open_area=sorted(p for p in best if len(list(nearby(p)))==4)
    hub=closest(center,open_area)
    radius=210 if city else 620
    candidates=[p for p in open_area if math.dist(p,hub)<radius*1.6]
    centers=[]
    for i in range(5 if city else 3):
        a=i*math.tau/(5 if city else 3)
        goal=(hub[0]+radius*math.cos(a),hub[1]+radius*math.sin(a))
        centers.append(closest(goal,[p for p in candidates if all(math.dist(p,q)>radius*.47 for q in centers+[hub])]))
    def loc(p):return "{%d,%d,%.1f,0}"%(p[0],p[1],floor[p]+2)
    out=[loc(hub)]
    for i,p in enumerate(centers):
        local=[q for q in best if math.dist(p,q)<radius*.68 and min(centers,key=lambda x:math.dist(x,q))==p]
        spots=[p]
        for j in range(8):
            a=j*math.pi/4
            r=(45+15*(j%2)) if city else (110+100*(j%2))
            goal=(p[0]+r*math.cos(a),p[1]+r*math.sin(a))
            spots.append(closest(goal,[q for q in local if all(math.dist(q,x)>=step*2 for x in spots)]))
        assert all(q in valid for q in spots)
        out.append("{"+",".join(map(loc,spots))+"}")
    print(zone,len(valid),hub,centers,flush=True)
    return zone+"={\n    "+",\n    ".join(out)+"\n  }"
for folder,name,zones in [("salvage_run","salvage","qeynos freportw"),("paradox_hunt","paradoxhunt","dreadlands swampofnohope burningwood eastwastes firiona overthere")]:
    entries=[survey(zone,name=="salvage") for zone in zones.split()]
    Path(folder,"quests/lua_modules",name+"_maps.lua").write_text("-- Surveyed XYZ + heading. Entry, then clusters with a central anchor and eight satellites.\nreturn {\n  "+",\n  ".join(entries)+"\n}\n")

