"""Audit the saved island's physical dry footprint, road coverage and named habitats."""
from math import hypot
from pathlib import Path
import xml.etree.ElementTree as ET
from gulf_city import ROAD_RECTS, union_rects
import gulf_layout as gulf
import coast_road


def area(rectangles):
    return sum((r-l)*(b-t) for l,t,r,b in union_rects(rectangles))


def intersect(first,second):
    return [(max(l,x),max(t,z),min(r,u),min(b,v)) for l,t,r,b in first for x,z,u,v in second
            if max(l,x)<min(r,u) and max(t,z)<min(b,v)]


def clip(poly,axis,limit,orientation):
    result=[]
    for i,current in enumerate(poly):
        previous=poly[i-1]
        q=(current[axis]-limit)*orientation>=0
        p=(previous[axis]-limit)*orientation>=0
        if p!=q:
            t=(limit-previous[axis])/(current[axis]-previous[axis])
            result.append(tuple(a+(b-a)*t for a,b in zip(previous,current)))
        if q:result.append(current)
    return result


def polygon_area(poly):
    return abs(sum(u[0]*v[1]-u[1]*v[0] for u,v in zip(poly,poly[1:]+poly[:1]))/2)


def sample_highway(protected):
    road=reserve=0
    start=coast_road.SAMPLES.index((-264,0,0))
    end=coast_road.SAMPLES.index((240,-264,0))
    for i in range(start,end):
        pts=[coast_road.offset(j,side) for j,side in ((i,-23),(i,23),(i+1,23),(i+1,-23))]
        poly=[(p[0],p[2]) for p in pts]
        road+=polygon_area(poly)
        for l,t,r,b in protected:
            inside=poly[:]
            for k,v,sign in ((0,l,1),(0,r,-1),(1,t,1),(1,b,-1)):
                inside=clip(inside,k,v,sign)
            reserve+=polygon_area(inside)
    return road,reserve


def audit(path):
    tree=ET.parse(path).getroot()
    def name(item):return item.findtext("Properties/string[@name='Name']")
    old=[];new=[]
    for node in tree.iter('Item'):
        if node.get('class')!='Part' or name(node) not in ('Coastal shelf','Sierra bedrock','Island subgrade'):continue
        p=node.find('Properties');cf=p.find('CoordinateFrame');size=p.find('Vector3')
        assert p.findtext("bool[@name='CanCollide']")=='true'
        x,z=[float(cf.findtext(k)) for k in 'XZ'];w,d=[float(size.findtext(k)) for k in 'XZ']
        (new if name(node)=='Island subgrade' else old).append((x-w/2,z-d/2,x+w/2,z+d/2))
    dry=union_rects(old+new)
    habitats=[(l,t,r,b) for _,l,t,r,b in gulf.NATURE+gulf.LEGACY_NATURE]
    protected=union_rects(intersect(habitats,dry))
    streets=[(l,max(t,264),r,b) for l,t,r,b in ROAD_RECTS if b>264]
    grid=[(x-24,-264,x+24,264) for x in (-240,0,240)]+[(-264,z-24,264,z+24) for z in (-240,0,240)]
    highway,covered=sample_highway(protected)
    nature=area(protected)-area(intersect(protected,streets+grid))-covered
    parts=[e for e in tree.iter('Item') if e.get('class') in ('Part','WedgePart')]
    root=next(e for e in tree.iter('Item') if name(e)=='Galveston Island')
    groups={name(e):e for e in root.iter('Item') if e.get('class')=='Model'}
    infill=sum(len([i for i in groups[k].findall('Item') if i.get('class')=='Model'])
               for k in ('Island neighborhoods','East End • beach neighborhoods','Bolivar • mainland landing'))
    return {'old_land':area(old),'land':area(dry),'protected_land':nature,'old_roads':area(grid)+highway,
            'roads':area(grid+streets)+highway,'infill':infill,'parts':len(parts),
            'enterable':sum(name(e)=='Accessible floor' for e in parts)+1,
            'models':sum(e.get('class')=='Model' for e in tree.iter('Item')),
            'landmarks':len(gulf.LANDMARKS),'all_roads':len(gulf.ROADS)}


if __name__=='__main__':
    result=audit(Path(__file__).resolve().parents[1]/'world/City.rbxmx')
    for key,value in result.items():
        print(f'{key}: {value:,.0f}')
    print(f"Dry footprint multiplier: {result['land']/result['old_land']:.3f}x")
    print(f"Protected dry land (excluding roads): {100*result['protected_land']/result['land']:.2f}%")
    print(f"Road coverage multiplier: {result['roads']/result['old_roads']:.3f}x")
