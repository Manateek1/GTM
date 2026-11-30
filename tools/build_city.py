"""Build the original, asset-free Puerto Lumbre set as a Roblox Studio model."""
from collections import Counter
from itertools import count
from math import cos, sin, pi, sqrt, radians
from pathlib import Path
import random
import sys
import facade_detail
import coast_road
from coast_district import build_district
import gulf_layout
from gulf_city import build_galveston
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
rng = random.Random(7429)
xml = ET.Element("roblox", {"version": "4"})
ids = count()
stats = Counter()

ASPHALT, CONCRETE, BRICK, METAL = 1376, 816, 848, 1088
SMOOTH, NEON, GRASS, WOOD, SAND, SLATE = 272, 288, 1280, 528, 1296, 800
INK, DARK, AZURE = "26363E", "243743", "436675"
CREAM, SALT, CORAL = "E9CDA6", "EAE2CB", "C65A46"
JADE, AQUA, BRASS = "39766F", "77B9A8", "C89253"
SUN, RED, GLOW = "F4AF60", "C74536", "FFCE87"
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)


def scalar(n):
    return str(round(n, 4)) if n else "0"


def make(parent, kind, name):
    item = ET.SubElement(parent, "Item", {"class": kind, "referent": f"GTM{next(ids)}"})
    props = ET.SubElement(item, "Properties")
    prop(props, "string", "Name", name)
    stats[kind] += 1
    return item, props


def prop(props, kind, name, value):
    el = ET.SubElement(props, kind, {"name": name})
    el.text = str(value)


def fields(props, kind, name, keys, values):
    el = ET.SubElement(props, kind, {"name": name})
    for key, value in zip(keys, values):
        ET.SubElement(el, key).text = scalar(value)


def rgb(props, name, color):
    fields(props, "Color3", name, "RGB", (int(color[i:i+2], 16) / 255 for i in (0, 2, 4)))


def plus(a, b):
    return tuple(i+j for i, j in zip(a, b))


def sub(a, b):
    return tuple(i-j for i, j in zip(a, b))


def mul(a, k):
    return tuple(i*k for i in a)


def cross(a, b):
    return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])


def norm(a):
    return sqrt(sum(i*i for i in a))


def unit(a):
    return mul(a, 1/norm(a))


def yaw(angle):
    c, s = cos(radians(angle)), sin(radians(angle))
    return ((c, 0, -s), Y, (s, 0, c))


def transform(axes, v):
    return tuple(sum(v[j]*axes[j][i] for j in range(3)) for i in range(3))


def model(parent, name):
    group,properties=make(parent, "Model", name)
    if name in ("Turbine rotor", "Moored lateen", "Solana Pier"):
        prop(properties, "token", "ModelStreamingMode", 1)
    return group


def part(parent, name, pos, size, color, mat=SMOOTH, *, axes=(X,Y,Z), shape=None,
         solid=False, shadow=False, sheen=0, kind="Part"):
    item, p = make(parent, kind, name)
    prop(p, "bool", "Anchored", "true")
    prop(p, "bool", "CanCollide", str(solid).lower())
    prop(p, "bool", "CanQuery", str(solid).lower())
    prop(p, "bool", "CanTouch", "false")
    prop(p, "bool", "CastShadow", str(shadow).lower())
    prop(p, "Color3uint8", "Color3uint8", int("FF"+color,16))
    prop(p, "token", "Material", mat)
    if shape is not None:
        prop(p, "token", "shape", shape)
    prop(p, "token", "TopSurface", 0)
    prop(p, "token", "BottomSurface", 0)
    if sheen:
        prop(p, "float", "Reflectance", sheen)
    matrix = tuple(axes[j][i] for i in range(3) for j in range(3))
    fields(p, "CoordinateFrame", "CFrame",
           ("X","Y","Z","R00","R01","R02","R10","R11","R12","R20","R21","R22"), (*pos,*matrix))
    fields(p, "Vector3", "size", "XYZ", size)
    return item


def span(parent, name, a, b, width, color, mat=METAL, *, flat=None, **kwargs):
    axis = unit(sub(b,a))
    side = unit(cross(Z if abs(axis[1]) > .92 else Y, axis))
    up = cross(axis, side)
    return part(parent, name, mul(plus(a,b), .5), (norm(sub(b,a)), width, flat or width),
                color, mat, axes=(axis,side,up), shape=2 if flat is None else None, **kwargs)


def lettering(board, text, color=SALT, font=19, *, back=False, distance=260):
    gui, props = make(board, "SurfaceGui", "Enamel lettering")
    prop(props, "token", "Face", 2 if back else 5)
    prop(props, "token", "SizingMode", 1)
    prop(props, "float", "PixelsPerStud", 15)
    prop(props, "float", "MaxDistance", distance)
    prop(props, "float", "LightInfluence", .3)
    _, p = make(gui, "TextLabel", "Inscription")
    prop(p, "string", "Text", text)
    prop(p, "bool", "TextScaled", "true")
    prop(p, "float", "BackgroundTransparency", 1)
    prop(p, "token", "Font", font)
    rgb(p, "TextColor3", color)
    fields(p, "UDim2", "Size", ("XS","XO","YS","YO"), (.93,0,.86,0))
    fields(p, "UDim2", "Position", ("XS","XO","YS","YO"), (.035,0,.07,0))


class Site:
    """Local facade coordinates. A building's entrance faces its local negative Z."""
    def __init__(self, name, x, z, angle=0, parent=None):
        self.group = model(parent if parent is not None else city, name)
        self.origin = (x,0,z)
        self.axes = yaw(angle)

    def at(self, pos):
        return plus(self.origin, transform(self.axes,pos))

    def box(self, name, pos, size, color, mat=SMOOTH, **kwargs):
        return part(self.group,name,self.at(pos),size,color,mat,axes=self.axes,**kwargs)

    def link(self, name, a, b, width, color, mat=METAL, **kw):
        return span(self.group,name,self.at(a),self.at(b),width,color,mat,**kw)

    def sign(self, text, pos, size, bg, fg=SALT, font=19, **kw):
        board = self.box(text, pos, size, bg, METAL)
        lettering(board,text,fg,font,**kw)
        return board


city = model(xml,"Puerto Lumbre")
street = model(city,"Surveyed streets")
# The single asphalt deck avoids coplanar surfaces at the nine intersections.
part(street,"Boulevard asphalt", (0,-1,0), (528,2,528), "47484D", ASPHALT,solid=True)
part(street,"Coastal shelf", (-142,-8,0),(900,13,1070),"AB9677",CONCRETE,solid=True)
for x in (-120,120):
    for z in (-120,120):
        part(street,"Raised city block",(x,-.19,z),(192,1.5,192),"C6B59C",CONCRETE,solid=True)
        part(street,"Block interior",(x,.59,z),(171,.08,171),"B3A287",CONCRETE)
for lane in (-240,0,240):
    for center in (-120,120):
        for axis in ("NS","EW"):
            def stripe(name, lateral, along, wide, long, color):
                p = (lane+lateral,.031,center+along)
                sz = (wide,.036,long)
                if axis == "EW":
                    p, sz = (p[2],p[1],p[0]),(sz[2],sz[1],sz[0])
                part(street,name,p,sz,color)
            for shift in (-.55,.55):
                stripe("Double ochre",shift,0,.36,164,"CFA25A")
            for edge in (-21.2,21.2):
                stripe("Shoulder",edge,0,.27,170,"DAD0B6")
            for end in (-90,90):
                for lateral in (-17,-12,-7,-2,3,8,13,18):
                    stripe("Piano crossing",lateral,end,2.6,5,"DCCEB6")
            for side in (-1,1):
                stripe("Stop bar",side*11.1,side*84,19.3,.8,"E2D4BA")
# Open the esplanade at Marea's west gate and Malecón's north gate.
for pos, size in [((-24,-.21,-278),(480,1.5,28)), ((-120,-.21,278),(188,1.5,28)), ((145,-.21,278),(238,1.5,28)),
                  ((-278,-.21,-158),(28,1.5,268)), ((-278,-.21,158),(28,1.5,268)),
                  ((281,-.21,0),(34,1.5,584))]:
    part(street,"Esplanade",pos,size,"CAAD90",CONCRETE,solid=True)

# West coast work bays, custom corrugated roller doors, pylons and enamel shop signs.
garage = Site("Caldera Motor Club",58,146,90)
facade_detail.register(garage,84,42,16,"workshop")
garage.box("Workshop rear wall",(0,8.2,20.45),(84,15.5,1.1),"D6BC94",CONCRETE,solid=True,shadow=True)
for side in (-1,1):
    garage.box("Workshop side wall",(41.4*side,8.2,0),(1.2,15.5,42),"D6BC94",CONCRETE,solid=True,shadow=True)
garage.box("Bay header",(0,13.55,-20.1),(84,5.05,1.8),"D6BC94",CONCRETE,solid=True,shadow=True)
for u,w in ((-39,6),(-15.5,4.5),(7.6,4.5),(34.7,14.6)):
    garage.box("Service bay pier",(u,5.77,-20.1),(w,11,1.8),"D6BC94",CONCRETE,solid=True,shadow=True)
garage.box("Raised work roof",(0,16.7,0),(86,1.8,44),INK,METAL,shadow=True)
garage.box("Signal red fascia",(0,15.2,-21.1),(85,1.15,1.1),RED)
for i in (-27,-4,19):
    if i==-4:
        garage.box("Raised shutter",(i,10.85,-21.35),(17.1,1.4,.42),"75837E",METAL)
        continue
    garage.box("Workshop opening",(i,6.35,-21.16),(18.5,10.8,.6),INK,METAL,solid=True)
    garage.box("Brushed roller shutter",(i,6.3,-21.56),(16.9,9.65,.35),"75837E",METAL)
    for h in (3.4,5.2,7,8.8):
        garage.box("Shutter seam",(i,h,-21.78),(16.8,.14,.15),"425B59")
    garage.box("Inspection lights",(i,8.1,-21.85),(11,.84,.12),DARK)
garage.sign("CALDERA   /   MOTOR CLUB",(-3,13,-21.7),(69,3.45,.42),INK,CREAM)
garage.box("Rooftop monitor",(0,19.8,2),(49,4.6,12),"54726E",METAL,shadow=True)
garage.box("Monitor cap",(0,22.3,2),(52,.65,13.4),"A3B9A7",METAL)
for i in (-18,-9,0,9,18):
    garage.box("Roof vent pane",(i,19.8,-4.16),(7.9,2.6,.36),DARK)
pylon = Site("Roadside garage totem",32,178,180)
pylon.box("Finned base",(0,7,0),(2.2,13,2.4),INK,METAL,solid=True)
pylon.box("Enamel fin",(0,16.4,0),(8.6,13,1.7),RED,METAL,shadow=True)
pylon.sign("C M C",(0,17.3,-.95),(8.4,3.8,.28),RED,CREAM)
pylon.sign("MOTO",(0,14.2,-.95),(7.9,1.7,.28),RED,CREAM)
for i in (-2.7,0,2.7):
    pylon.box("Wing",(i,22.3,0),(.48,3.8-abs(i)*.42,1.1),SUN,NEON)

# Four complementary street-level architectural families.
def apartments(name,x,z,angle,w,d,floors,body,trim):
    site = Site(name,x,z,angle)
    h = 10 + floors*6
    facade_detail.register(site,w,d,h,"deco")
    site.box("Stucco wing",(0,(h+1)/2,0),(w,h-1,d),body,CONCRETE,solid=True,shadow=True)
    site.box("Lobby glazing",(0,4.5,-d/2-.16),(w-4,6.8,.4),AZURE,METAL,sheen=.08)
    site.box("Entrance canopy",(0,8.4,-d/2-1.5),(w+1.8,.95,5.3),trim,CONCRETE,shadow=True)
    cells = max(3,round(w/9))
    for k in range(cells+1):
        i=(k/cells-.5)*(w-5)
        site.box("Vertical mullion",(i,4.4,-d/2-.5),(.34,6.7,.38),DARK,METAL)
    for floor in range(floors):
        y = 12 + 6*floor
        site.box("Wraparound windows",(0,y,0),(w+.14,3.65,d+.14),AZURE,METAL,sheen=.09)
        site.box("Terrace rail",(0,y-1.55,-d/2-.65),(w+1,.68,1.8),trim,CONCRETE)
    for u in (-.37,-.13,.13,.37):
        site.box("Facade shade fin",(u*w,(h+9)/2,-d/2-.45),(.72,h-9,1.55),body,CONCRETE)
    site.box("Penthouse",(0,h+2.9,2),(w*.69,5.9,d*.72),body,CONCRETE,shadow=True)
    site.box("Penthouse cap",(0,h+6.1,2),(w*.72,.7,d*.76),trim)
    site.box("Cornice",(0,h,0),(w+1.5,1.1,d+1.5),trim,CONCRETE)
    return site


def shops(name,x,z,angle,w,d,color,trim,sign,awning=False):
    site=Site(name,x,z,angle)
    facade_detail.register(site,w,d,15,"retail")
    site.box("Rendered masonry",(0,7.8,0),(w,14.8,d),color,CONCRETE,solid=True,shadow=True)
    site.box("Parapet",(0,15.7,0),(w+1.1,1.5,d+.9),trim,CONCRETE,shadow=True)
    site.box("Shop glazing",(0,5.0,-d/2-.18),(w-4,7.9,.45),DARK,METAL,sheen=.08)
    for fx in (-.4,-.2,0,.2,.4):
        site.box("Glazing frame",(fx*w,4.9,-d/2-.55),(.54,8.3,.5),trim,METAL)
    site.sign(sign,(0,12.25,-d/2-.42),(w-4,3.4,.5),trim,CREAM)
    if awning:
        for n in range(7):
            site.box("Canvas valance",((n-3)*(w-2)/7,9.65,-d/2-2.45),
                     ((w-2)/7-.025,.95,5.0),CREAM if n%2 else color,SMOOTH,shadow=True)
    else:
        site.box("Shade ledge",(0,9.5,-d/2-1.6),(w+1,.6,4.5),trim,METAL,shadow=True)
    site.box("Extract hood",(w*.21,17.2,1),(6.4,2.1,5.3),"82918B",METAL)
    return site


# The marquee faces east across Marea Avenue, the tall blade is legible northbound.
cinema = Site("Teatro Sol",-70,-97,-90)
facade_detail.register(cinema,79,59,30,"deco")
cinema.box("Auditorium",(0,15,0),(79,29,59),"B66A51",BRICK,solid=True,shadow=True)
cinema.box("Fly tower",(21,23,12),(29,45,35),"A05C4B",BRICK,solid=True,shadow=True)
cinema.box("Facade pilaster block",(0,16,-27),(83,31,9),CREAM,CONCRETE,shadow=True)
cinema.box("Entrance doors",(0,6.3,-31.7),(61,10,.6),DARK,METAL)
for dx in (-25,-12.5,0,12.5,25):
    cinema.box("Bronze door rail",(dx,6.15,-32.16),(.7,9,.6),BRASS,METAL)
cinema.box("Marquee canopy",(0,12.7,-34.2),(75,4.5,9.2),INK,METAL,shadow=True)
cinema.sign("T E A T R O    S O L",(0,12.7,-39.05),(72.5,3.1,.38),CREAM,INK,7)
for height in (10.65,14.66):
    cinema.box("Marquee edge",(0,height,-38.9),(75,.3,.65),GLOW,NEON)
for dx in (-31,-27,27,31):
    cinema.box("Facade reeds",(dx,23.1,-32.1),(1.1,15.4,1.45),BRASS,METAL)
blade = Site("Teatro fin",-36,-88,180)
blade.box("Golden cinema blade",(0,28.9,0),(8.2,26,2.1),CORAL,METAL,shadow=True)
blade.sign("S\nO\nL",(0,28.6,-1.14),(7.5,21.9,.26),CORAL,GLOW,7)
for dx in (-3.85,3.85):
    blade.box("Vertical light",(dx,29,0),(.28,26.4,2.3),SUN,NEON)
apartments("Casa Agave",-155,-180,180,67,42,4,"C5AA86",JADE)
apartments("Casa Lucero",-175,-74,-90,51,47,5,"A9A897",CREAM)
shops("Discos Brasa",-81,-186,180,65,35,CORAL,INK,"D I S C O S   B R A S A")
shops("Azotea bakery",-176,-135,90,45,39,"D6B682",JADE,"PAN   AZOTEA",True)
shops("Mercado Sur",-76,78,-90,70,49,"CB7A56",INK,"M E R C A D O    S U R",True)
shops("La Palma",-161,60,0,68,39,"A1B6A4",JADE,"CAFÉ   LA PALMA",True)
apartments("Miraflor courts",-173,154,90,88,52,4,"B9AD92",JADE)
shops("Marea records",-79,181,180,66,39,"B27768",DARK,"MAREA   •   DISCOS",True)
shops("Riviera surf works",161,182,180,80,40,"B9C1AA",JADE,"RIVIERA   /   SURF")
apartments("Estrella terraces",164,90,-90,72,43,3,"C2AB8A","8C5144")
shops("Courier office",76,58,0,67,42,"ADC3B3",INK,"CORREO   LUMBRE")
shops("Faro marine supply",171,-61,-90,65,42,"A4B9AB",DARK,"FARO   /   MARINA")
apartments("Plaza Sombra",163,-164,180,80,48,5,"CDB398",CREAM)

hotel=Site("Hotel Marisol",74,-124,90)
facade_detail.register(hotel,99,63,16.2,"deco")
hotel.box("Podium",(0,8.5,0),(99,16.2,63),CREAM,CONCRETE,solid=True,shadow=True)
hotel.box("Lobby glass",(0,5.6,-31.8),(90,8,.65),AZURE,METAL,sheen=.12)
hotel.box("Arrival canopy",(0,10.2,-33.1),(84,1.4,6.5),"C28C58",METAL,shadow=True)
hotel.sign("HOTEL    M A R I S O L",(0,13.45,-31.9),(76,3.7,.5),CREAM,JADE,7)
for offset,w,base,h in ((0,71,16,48),(0,54,64,26),(0,34,90,12)):
    hotel.box("Stepped tower",(offset,base+h/2,4),(w,h,39),CREAM,CONCRETE,solid=True,shadow=True)
    for y in range(base+4,base+h,6):
        hotel.box("Continuous sea glass",(offset,y,4),(w+.25,3.1,39.25),AZURE,METAL,sheen=.12)
    hotel.box("Terrace lip",(0,base+h,4),(w+2,.9,41),AQUA,METAL)
for xx in (-20,-16,16,20):
    hotel.box("Deco ribs",(xx,53.5,-15.9),(1.3,73,2.4),SALT,CONCRETE)
hotel.box("Lantern house",(0,107,4),(14,10,15),JADE,METAL)
hotel.box("Lantern",(0,114.6,4),(8.8,5.3,9.8),GLOW,NEON)
hotel.box("Lantern cap",(0,118,4),(11,1.1,12),BRASS,METAL)
hotel.link("Radio aerial",(0,118,4),(0,129,4),.48,BRASS)

# A static observation wheel on timber piles. The rim is braced across two planes.
def pier_and_wheel():
    pier=Site("Solana Pier",328,-90,26)
    pier.box("Boardwalk landing",(0,.23,0),(79,2.2,69),"9C7960",WOOD,solid=True,shadow=True)
    c=(0,38,0)
    radius=31.5
    for v in (-7.6,7.6):
        for u in (-17.5,17.5):
            pier.link("Raked frame",(u,1.4,v),c,1.65,CREAM,shadow=True)
            pier.box("Foundation shoe",(u,1.7,v),(3.7,.8,3.5),DARK,METAL)
        for idx in range(20):
            a,b=2*pi*idx/20,2*pi*(idx+1)/20
            p=(radius*cos(a),c[1]+radius*sin(a),v*.37)
            q=(radius*cos(b),c[1]+radius*sin(b),v*.37)
            pier.link("Segmented sun rim",p,q,.63,BRASS)
            if idx%2==0:
                pier.link("Tension spoke",(0,c[1],v*.37),p,.27,CREAM)
            if idx%2==0 and v>0:
                pier.link("Cross axle",(p[0],p[1],-2.82),p,.52,RED)
                for off in (-1.55,1.55):
                    pier.link("Gondola hanger",(p[0],p[1],off),(p[0],p[1]-2.85,off),.3,INK)
                pier.box("Gondola glass",(p[0],p[1]-3.0,0),(3.5,2.5,4.5),AZURE,METAL)
                pier.box("Gondola cup",(p[0],p[1]-4.2,0),(4,1.5,4.9),CORAL if idx%4 else SUN)
                pier.box("Gondola canopy",(p[0],p[1]-1.45,0),(4.3,.48,5),CREAM)
    pier.link("Axle",(0,c[1],-4),(0,c[1],4),4.5,RED)
    for u in (-34,0,34):
        for v in (-29,29):
            pier.link("Timber pile",(u,-9,v),(u,-.6,v),2.3,"735949",WOOD)
    entry=Site("Boardwalk arch",279,-92,-90)
    for u in (-11,11):
        entry.box("Arch column",(u,6.0,0),(1.15,11,1.3),JADE,METAL,solid=True)
    entry.sign("S O L A N A    P I E R",(0,11.8,0),(24,4,1.55),JADE,CREAM,7)
pier_and_wheel()

# Coast, offshore sails, breakwater and beacon create long views from the four blocks.
bay=model(city,"Bahía del Sol")
part(bay,"Continental sandbar",(325,-5.8,0),(62,6,770),"D2B58A",SAND,solid=True)
part(bay,"Pacific water",(1148,-8.25,0),(1612,3.5,2048),"438B96",SMOOTH,sheen=.13)
part(bay,"Channel water",(318,-8.3,0),(49,3.5,2048),"518F94",SMOOTH,sheen=.07)
part(bay,"Harbor wall",(299,-.92,0),(2,3.4,596),"A59C84",CONCRETE,solid=True)
for z in range(-275,285,48):
    part(bay,"Breakwater cap",(299,1.6,z),(3,2,2.4),CREAM,CONCRETE,solid=True)
for i in range(42):
    x=rng.uniform(351,870)
    z=rng.uniform(-495,495)
    part(bay,"Tidal glint",(x,-6.43,z),(rng.uniform(.4,1.4),.075,rng.uniform(4,17)),
         rng.choice(("6CABB1","589DA7","88BFB9")),SMOOTH,axes=yaw(rng.uniform(-10,16)))
for x,z in ((446,-217),(510,43),(413,242)):
    boat=Site("Moored lateen",x,z,rng.uniform(-35,35),bay)
    boat.box("Hull",(0,-5.9,0),(5,1.45,14),CREAM)
    boat.link("Mast",(0,-5.3,0),(0,10,0),.24,BRASS)
    # Triangular sail using white spars and nested lengths of canvas.
    for index in range(6):
        y=-4.0+index*2.12
        w=(6-index)*1.12
        boat.box("Canvas sail",(0,y,w/2),(.22,2.14,w),SALT)
for n in range(11):
    z=-283-n*.75
    part(bay,"Basalt breakwater",(300+n*8.1,-5.45,z),(12+rng.random()*3,7+rng.random()*3,12),"646A66",SLATE,
         axes=yaw(rng.randint(-35,35)),shape=0,solid=True)
beacon=Site("Harbor light",383,-292,0,bay)
for base,top,width,color in ((-3,1,12,"7D7770"),(1,11,6.5,CREAM),(11,15,6.5,CORAL),(15,19,6.5,CREAM),(19,19.9,8.8,INK),(19.9,23.5,4.4,GLOW),(23.5,24.6,7.7,INK)):
    beacon.link("Beacon",(0,base,0),(0,top,0),width,color,NEON if color==GLOW else CONCRETE)

# Planted medians, slender masts and gracefully drooping fronds.
def palm(x,z,h,seed):
    randomizer=random.Random(seed)
    group=model(city,"Canary palm")
    drift=randomizer.uniform(-2,2); slant=randomizer.uniform(-2,2)
    elbow=(x+drift*.23,h*.53,z+slant*.22)
    crown=(x+drift,h,z+slant)
    span(group,"Banded trunk",(x,.55,z),elbow,h*.097,"956D52",WOOD,solid=True,shadow=True)
    span(group,"Upper trunk",elbow,crown,h*.077,"A8815A",WOOD,solid=True,shadow=True)
    part(group,"Crownshaft",crown,(h*.17,h*.20,h*.17),"898453",GRASS,shape=0,shadow=True)
    start=randomizer.random()*pi
    for n in range(7):
        a=start+n*2*pi/7
        ray=(cos(a),0,sin(a))
        radius=h*randomizer.uniform(.36,.5)
        middle=plus(plus(crown,mul(ray,radius*.49)),(0,h*randomizer.uniform(.09,.16),0))
        tip=plus(plus(crown,mul(ray,radius)),(0,-h*randomizer.uniform(.10,.23),0))
        # Ellipsoid segments approximate a feather palm's keeled, drooping blades.
        color=randomizer.choice(("4D725B","567C5C","779263","528265"))
        for a1,b,span_width in ((crown,middle,h*.118),(middle,tip,h*.094)):
            axis=unit(sub(b,a1)); side=unit(cross(Y,axis)); up=cross(axis,side)
            part(group,"Palm blade",mul(plus(a1,b),.5),(norm(sub(b,a1))*1.17,span_width,h*.041),
                 color,SMOOTH,axes=(axis,side,up),shape=0,shadow=True)
for i,(x,z) in enumerate([(278,-229),(278,-158),(278,-49),(278,52),(278,147),(278,231),
                          (32,198),(35,93),(-34,35),(-32,-175),(-96,-30),(-173,-32),
                          (112,-32),(203,33),(-209,40),(-41,204),(-205,-204),(91,206)]):
    palm(x,z,rng.uniform(14,22),i+21)


def lamp(x,z,heading):
    s=Site("Boulevard lantern",x,z,heading)
    s.box("Plinth",(0,1.38,0),(1.22,1.6,1.22),DARK,METAL,solid=True)
    s.link("Pole",(0,2,0),(0,13.5,0),.44,JADE,shadow=True)
    s.link("Swan neck",(0,13.4,0),(0,15.2,-3.1),.34,JADE)
    s.box("Head",(0,15.0,-3.35),(1.58,.59,2.9),DARK,METAL)
    s.box("Diffuser",(0,14.64,-3.37),(1.26,.16,2.45),GLOW,NEON)
for n in (-240,0,240):
    for lane in (-165,150):
        lamp(n+27.2,lane,90)
        lamp(lane,n-27.2,180)
for x,z in ((-27,73),(-27,-66),(213,65),(213,-66),(-133,213),(61,-213)):
    lamp(x,z,-90)

# A low profile ring of set dressing screens the street endpoints while letting the
# landmark tower and central sightlines remain readable. Distant buildings omit interiors.
backdrop=model(city,"Mirador ridge and outer neighborhoods")
for i in range(22):
    north=i < 12
    x=(-520+i*85+rng.uniform(-30,30)) if north else (-435-rng.random()*120)
    z=(-415-rng.random()*110) if north else (-250+(i-12)*68)
    peak=rng.uniform(46,114)
    size=(rng.uniform(122,222),2*peak,rng.uniform(115,218))
    color=rng.choice(("647D72","79897B","6D8172","89937D"))
    axes=yaw(rng.uniform(-40,40))
    if 205<z<325 and coast_road.clearance(x,z)>max(size[0],size[2])*.52+31:
        part(backdrop,"Coastal foothill",(x,-12,z),size,color,GRASS,axes=axes,shape=0,solid=True,shadow=True)
for edge in ("west","south","north"):
    for i in range(8):
        along=-251+i*68+rng.randrange(-5,6)
        x,z={"west":(-325-rng.randrange(19),along),"south":(along,327+rng.randrange(14)),
             "north":(along,-322-rng.randrange(18))}[edge]
        w,d,h=rng.randrange(33,55),rng.randrange(22,40),rng.randrange(14,42)
        color=rng.choice(("BCA48F","B19882","AE9D87","B59C86"))
        if (z>280 and (abs(x)<w*.65+26 or abs(x+240)<w*.65+26)) or coast_road.clearance(x,z) < max(w,d)*.72+26:
            continue
        t=Site("Hillside walk-up",x,z,90 if edge=="west" else 0,backdrop)
        t.box("Facade",(0,h/2,0),(w,h,d),color,CONCRETE,solid=True,shadow=True)
        for yy in range(7,h-2,6):
            t.box("Window ribbon",(0,yy,0),(w+.1,2.75,d+.1),"707F7C",METAL)
        t.box("Cornice",(0,h,0),(w+1.4,.8,d+1.4),CREAM)
        t.box("Roof service",(w*.20,h+1.6,0),(w*.24,3.1,d*.45),"90938A",METAL)
lookout=Site("Mirador observatory",-248,-431,0,backdrop)
lookout.box("Observatory drum",(0,76,0),(38,18,32),"BBA895",CONCRETE,shadow=True)
part(lookout.group,"Copper dome",lookout.at((0,86,0)),(39,31,36),"829892",METAL,shape=0,shadow=True)
lookout.box("Aperture",(0,95,-.4),(2.35,8.6,25),"475954",METAL)
# Hill road retaining walls at the perimeter; footpaths remain open.
for x,z,w,d in ((-37.75,-291,505.5,2.1),(279.25,-291,22.5,2.1),(-280,291,21,2.1),(-120,291,184,2.1),(159.25,291,262.5,2.1),(-291,-158.75,2.1,263.5),(-291,158.75,2.1,263.5)):
    part(street,"Boundary wall",(x,2.3,z),(w,4.5,d),"A09B87",CONCRETE,solid=True,shadow=True)
    part(street,"Coping",(x,4.6,z),(w+.55,.42,d+.55),CREAM)

build_district(sys.modules[__name__])
coast_road.write_module(ROOT)
build_galveston(sys.modules[__name__])
gulf_layout.write_module(ROOT)
facade_detail.bind(sys.modules[__name__])

output=ROOT/"world"/"City.rbxmx"
output.parent.mkdir(exist_ok=True)
# Keep the checked-in file deterministic with one property group per line.
encoded=ET.tostring(xml,encoding="utf-8",xml_declaration=True)
output.write_bytes(encoded.replace(b"</Properties>",b"</Properties>\n").replace(b"</Item>",b"</Item>\n"))
print(f"{output.name}: {stats['Part']+stats['WedgePart']} anchored parts in {stats['Model']} models, {stats['SurfaceGui']} signs; {output.stat().st_size:,} bytes")
