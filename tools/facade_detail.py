"""Near-field facade detailing. Recipes stream with one physical wall of each building."""
import base64
import json
from math import ceil, cos, pi, sin

FACADES={}
# ID, RGB and surface are also serialized into each recipe's compact palette index.
WARM,FRAME,GLASS,LIGHT,RUST,COPPER,PAINT,WOOD,WHITE,BRICK,BLACK=range(11)
PALETTE=[
    ("D1BA92","Concrete"),("415756","Metal"),("5C8089","Metal"),("ADC4BB","Metal"),
    ("995A42","CorrodedMetal"),("AA8156","Metal"),("568A7F","Wood"),
    ("9A8162","WoodPlanks"),("E9D9B7","Concrete"),("A5785E","Brick"),("343E43","Metal")
]


def register(s,w,d,h,style,base=0):
    FACADES[s.group]=(s,w,d,h,style,base)


def recipe(entry):
    s,w,d,h,style,base=entry
    parts=[]
    def add(pal,x,y,z,sx,sy,sz,yaw=0,tilt=0,text=None):
        record=[pal,*[round(val,2) for val in (x,y+base,z,sx,sy,sz)]]
        if yaw or tilt or text is not None:record.append(round(yaw,2))
        if tilt or text is not None:record.append(round(tilt,2))
        if text is not None:record.append(text)
        parts.append(record)
    def face(side,u,y,out,dx,dy,dz,mat,roll=0,text=None):
        # Face local -Z points out of the wall. "u" follows its tangent to the right.
        angle=(0,90,180,-90)[side]
        depth=(d if side%2==0 else w)/2+out
        ax=angle*pi/180
        add(mat,u*cos(ax)-depth*sin(ax),y,-u*sin(ax)-depth*cos(ax),dx,dy,dz,angle,roll,text)
    def sash(side,u,y,bw,bh,shutter=False):
        face(side,u,y,.18,bw+.59,bh+.65,.43,WARM)
        face(side,u,y,.44,bw,bh,.22,GLASS)
        face(side,u,y,.58,.21,bh,.15,FRAME)
        face(side,u,y+.16,.61,bw,.19,.16,LIGHT)
        face(side,u,y-bh/2-.25,.46,bw+.94,.46,.9,WARM)
        if shutter:
            for sign in (-1,1):
                face(side,u+sign*(bw/2+.66),y,.32,1.02,bh,.4,PAINT)
    def ghost(side,msg):
        span=(d if side%2 else w)
        width=min(span*.64,26)
        face(side,0,7.55,.12,width,5.9,.24,BRICK)
        face(side,0,7.55,.25,width-.65,5.05,.18,WARM,text=msg)
        for k in (-1,1):
            face(side,k*(width/2-.73),7.55,.4,.19,4.2,.09,RUST)
    def service():
        face(2,-w*.31,max(3,h*.49),.32,.41,max(5,h-.7),.55,COPPER)
        face(2,-w*.31,3.3,.62,1.9,2.7,.63,FRAME)
        face(2,-w*.31,3.6,1.0,1.05,.83,.16,LIGHT)
        face(2,w*.32,h*.52,.31,.3,max(5,h-.8),.47,FRAME)
    if style=='home':
        for side in (1,3):
            for k in (-1,1): sash(side,k*d*.23,5.5,3.7,4.65,True)
        for k in (-1,1):
            face(0,k*w*.41,7.5,3.95,.41,2.05,.46,WHITE,roll=k*26)
            face(0,k*w*.41,7.85,4.02,1.16,.22,.55,WHITE)
        for k in range(4):
            face(2,0,h-1.9+k*.28,.34,2.9,.13,.5,FRAME)
        service()
    else:
        tall=style in ('office','deco','row')
        levels=min(3,max(1,int((h-6)/7))) if tall else 1
        levels_y=[min(h-3.0,8.1+7.6*n) for n in range(levels)]
        for side in (1,3):
            bays=max(2,min(5,int(d/9)))
            for floor,y in enumerate(levels_y):
                for k in range(bays):
                    u=(k-(bays-1)/2)*min(9.2,(d-5)/bays)
                    if side==1 and floor==0 and style in ('row','retail','deco','pier','workshop'):
                        continue
                    sash(side,u,y,4.45 if tall else 4.85,4.7 if tall else 4.0,style in ('retail','row') and k%2==0)
            face(side,0,min(h-.28,levels_y[-1]+3.14),.32,d+.4,.51,.78,WARM)
        if style in ('row','retail','deco','pier','workshop'):
            name=s.group.findtext("Properties/string[@name='Name']","")
            msg=("ISLAND MARKET" if "Island Market" in name else "PELICAN   PALACE" if style=='pier' else
                 "CALDERA   MOTOR WORKS" if style=='workshop' else "GULF   MERCANTILE" if style=='row' else "ISLAND   TRADING  CO.")
            if "Island Market" not in name:ghost(1,msg)
        if tall or style=='pier':
            # Rear-facing service stair with coherent tread, landing and guard geometry.
            spans=min(3,max(1,int((h-6)/8)))
            u=-w*.13
            for floor in range(spans):
                y=5.6+floor*7
                if y>h-1:break
                face(2,u,y,2.0,8.3,.32,3.75,FRAME)
                face(2,u,y+2.25,3.73,8.4,.21,.21,FRAME)
                for off in (-3.7,-1.2,1.2,3.7):
                    face(2,u+off,y+1.22,3.73,.15,2.4,.18,FRAME)
                for tread in range(5):
                    face(2,u+3.1-tread*1.14,y-.7-tread*.79,2.1,1.2,.22,2.9,FRAME)
                face(2,u+.72,y-2.22,3.62,7,.24,.24,FRAME,roll=34.7)
            # Compressed Art Deco lintels and small brise-soleil brackets along the main frontage.
            step=max(4.8,min(7.5,w/8))
            for i in range(max(3,int(w/step)-1)):
                u=(i-(max(3,int(w/step)-1)-1)/2)*step
                face(0,u,h-.35,.59,.46,.76,1.24,WARM)
        elif style=='industrial':
            for k in range(5): face(2,w*.18,5.6+k*.42,.49,6.4,.16,.72,FRAME)
            face(2,-w*.15,h*.72,.43,8.5,.44,.63,COPPER)
        service()
    return parts


def bind(a):
    count=0
    for idx,entry in enumerate(FACADES.values()):
        s,w,d,h,style,base=entry
        anchor=next((n for n in s.group.findall("Item") if n.get("class") in ("Part","WedgePart")),None)
        if anchor is None:continue
        angle=round(__import__('math').degrees(__import__('math').atan2(s.axes[2][0],s.axes[2][2])),2)
        parts=recipe(entry)
        payload={'o':[round(n,2) for n in s.origin]+[angle],'w':w,'d':d,'h':h,'s':style,'p':parts}
        a.prop(anchor.find('Properties'),'BinaryString','Tags',base64.b64encode(b'GTMFacadeAnchor').decode())
        value,props=a.make(anchor,'StringValue','FacadeRecipe')
        a.prop(props,'string','Value',json.dumps(payload,ensure_ascii=False,separators=(',',':')))
        count+=len(parts)
    print(f'Facade kit: {len(FACADES)} authored frontages, {count:,} optional exterior pieces')
