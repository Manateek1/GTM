"""Shared survey of Galveston roads, public interiors, berths and navigable water."""
from pathlib import Path

WATER_Y=-6.5
X_ROADS=(-1080,-740,-460,-240,0,240)
Z_ROADS=(480,800,1120,1450,1770,2110)
# name, x0,z0,x1,z1,width in studs. All appended roads are flat at y=0.
ROADS=[
    ('Tremont link',0,240,0,480,46),('Broadway link',-240,240,-240,480,46),
    *[(name,x,480,x,2110,w) for x,name,w in zip(X_ROADS,
      ('West Bay Avenue','Airport Boulevard','Avenue O','Broadway','Tremont Street','Seawall Boulevard'),
      (42,48,40,48,48,48))],
    *[(name,-740 if z==1120 else -1080,z,310 if z in (480,800,1450) else 240,z,w)
      for z,name,w in zip(Z_ROADS,('Harborside Drive','The Strand','Postoffice Street','Pier Avenue','Causeway Parkway','Island Park Road'),(48,46,40,48,50,42))],
    ('Galveston Causeway',-2000,1770,-1080,1770,50),
    ('Mainland turn',-2000,1650,-2000,1920,44),('West landing',-2000,1650,-1860,1650,40),
    ('Landing road',-1860,1650,-1860,1770,40),
    ('Scholes terminal approach',-740,952,-777,952,30),
    ('Port access',292,480,292,800,24),
]
EAST_X=(-1080,-740,-460,-240,0,240)
EAST_Z=(2110,2400,2700,3000,3250)
MAIN_X=(-2610,-2370,-2150,-1920)
MAIN_Z=(925,1340,1640,1960,2190)
ROADS.extend((name,x,2110,x,3250,w) for x,name,w in zip(EAST_X,
             ('Lagoon Road','Dune Drive','Stewart Street','Broadway East','Tremont Extension','East Beach Boulevard'),(40,44,40,48,48,48)))
ROADS.extend((name,-1080,z,240,z,44) for name,z in zip(
             ('Surfside Drive','Avenue U','East Beach Road','Boddeker Canal Road'),EAST_Z[1:]))
ROADS.extend((name,x,925,x,2190,44) for x,name in zip(MAIN_X,
             ('Prairie Avenue','Pelican Street','Bolivar Boulevard','Terminal Avenue')))
ROADS.extend((name,-2610,z,-1920,z,44) for z,name in zip(MAIN_Z,
             ('North Landing','Ferry Road','Saltgrass Street','Wharf Drive','Bayou Road')))
ROADS.append(('Causeway approach',-2610,1770,-2000,1770,50))
GULF_LAND=[(-1160,297,308,1269),(-1160,1269,308,2283),(-1160,2283,308,3343),(-2720,740,-1775,2330)]

POINTS={
    'strand':(-120,538,.35),'strandDoor':(-120,510,.35),'cafe':(93,1058,.35),
    'fishMarket':(-535,1690,.35),'loft':(-130,972,.35),'loftDoor':(-130,943,.35),
    'warehouse':(148,635,.35),'warehouseDoor':(181,635,.35),'crew':(-340,1160,0),
    'pier':(305,1450,0),'casino':(393,1450,1.0),'casinoDoor':(371,1450,1.0),'vault':(427,1463,1.0),
    'showroom':(102,397,.35),'showroomDoor':(102,426,.35),'jobs':(52,451,0),'busker':(290,1270,0),
    'marsh':(-1030,2160,.7),'causeway':(-1970,1770,0),'airport':(-816,952,1),
    'pickup':(118,438,0),'muscle':(86,438,0),'jetSki':(355,541,WATER_Y),
    'speedboat':(387,546,WATER_Y),'yacht':(385,652,WATER_Y),'cutter':(395,752,WATER_Y),
    'oilA':(875,980,16),'oilB':(1020,1800,16),'eastSurf':(-144,2638,.35),
    'bolivarCafe':(-2240,1285,.35),'beachPavilion':(279,3020,.35),
}
WATER_ZONES=[(352,1450,-920,348),(313,1450,348,3450),(-1780,-1152,1290,2310),
             (-1775,1450,3355,3580),(-1770,-1162,2300,3460),(-1775,-1165,330,1300)]
WATER_OBSTACLES=[(275,389,-138,-42),(304,423,528,536),(304,423,629,637),(304,423,726,734),
                 (304,560,1410,1490),(635,665,553,667),(310,350,817,1404),(310,350,1495,2253),(830,920,945,1015),(973,1067,1763,1837),
                 (-2010,-1080,1744,1796),(-1705,-1600,1985,2045),(-1550,-1470,1500,1570)]
LANDMARKS=(('STRAND',-120,538),('PORT',292,611),('PIER',464,1450),('AIRFIELD',-920,1040),
           ('MARSH',-1030,2160),('CAUSEWAY',-1670,1770),('SEAWALL',285,1730),
           ('LANDING',-2240,1285),('EAST END',-144,2638),('BEACH',279,3020))
NATURE=[
    ('West Bay marsh',-1160,1785,-755,2295),('East Beach dunes',242,1540,306,2210),
    ('Island prairie',-1135,405,-835,773),('Palm gardens',-719,1480,-495,1730),
    ('Coastal reserve',-735,2142,275,2280),('Bayou dunes',-1125,1150,-995,1400),
    ('Oleander bayou',-715,514,-494,754),('Heron rookery',-450,1940,-260,2081),
    ('East Beach lagoon',-1137,2350,-772,2950),('Gulf prairie',-710,3015,-260,3230),
    ('Bolivar bird sanctuary',-2685,765,-2310,1190),('Horseshoe wetlands',-2140,1940,-1810,2265),
]


LEGACY_NATURE=[
    ('Sierra Brava preserve',-1235,-862,-708,-228),
    ('Cobre coastal uplands',-680,-1100,-160,-740),
    ('Mirador hillside',-665,-620,-260,-349),
    ('Laguna Sierra trail',-1330,-226,-835,160),
]
MARSH_CREEKS=[
    (-1160,1925,-898,1966),(-935,1894,-898,2044),(-1022,2020,-902,2048),
    (-696,599,-646,686),(-655,653,-559,677),(-580,643,-535,701),
    (-1160,2520,-918,2568),(-970,2472,-912,2650),(-998,2631,-923,2716),
    (-2015,2137,-1775,2169),(-2020,2097,-1985,2182),
]


def write_module(root:Path):
    lines=['-- Generated from tools/gulf_layout.py. World coordinates are in studs.', 'local Gulf = {',
           f'    waterY = {WATER_Y},','    bounds = { minX=-2770, maxX=1450, minZ=-1170, maxZ=3580 },',
           '    roads = {']
    for name,x0,z0,x1,z1,w in ROADS:
        lines.append(f'        {{ name="{name}", x0={x0}, z0={z0}, x1={x1}, z1={z1}, width={w} }},')
    lines.extend(('    },','    points = {'))
    for name,(x,z,y) in POINTS.items():
        lines.append(f'        {name} = {{ x={x}, z={z}, y={y:g} }},')
    lines.append('    },')
    for key,items in [('waterZones',WATER_ZONES),('waterObstacles',WATER_OBSTACLES),('tidalCreeks',[(l,r,t,b) for l,t,r,b in MARSH_CREEKS])]:
        lines.append(f'    {key} = {{')
        for x0,x1,z0,z1 in items:
            lines.append(f'        {{ minX={x0}, maxX={x1}, minZ={z0}, maxZ={z1} }},')
        lines.append('    },')
    lines.append('    nature = {')
    for name,x0,z0,x1,z1 in NATURE+LEGACY_NATURE:
        lines.append(f'        {{ name="{name}", minX={x0}, maxX={x1}, minZ={z0}, maxZ={z1} }},')
    lines.extend(('    },','    landmarks = {'))
    for name,x,z in LANDMARKS:lines.append(f'        {{ name="{name}", x={x}, z={z} }},')
    lines.extend(('    },','}','return Gulf',''))
    (root/'src/shared/GulfMap.luau').write_bytes('\n'.join(lines).encode())
