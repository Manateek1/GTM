"""The boulevard workshop, street-front trim and the island's additional town centers."""
from random import Random
from gulf_city import site,interior,fit_shop,covered_stall,overlap,ROAD_RECTS,TEAL,IRON,IVORY,TERRA,SUNNY,SKY,SEA,BLACK,STUCCO,BRICK
from gulf_layout import EAST_X,EAST_Z,MAIN_X,MAIN_Z,NATURE
from gulf_neighborhoods import gabled,business_block,shoprow,street_tree


def garage_detail(a,g):
    # Existing Caldera bays are part of the first player's northbound approach.
    s=site(a,g,"Caldera service floor",58,146,90)
    s.box("Epoxy shop floor",(0,.24,0),(82,.48,41),"9CA7A0",a.CONCRETE,solid=True)
    for px in (-26,22):
        s.box("Service workbench",(px,3.1,8),(16,4.1,4.6),TEAL,a.METAL,solid=True)
        s.box("Tool board",(px,7.2,10.6),(14,5.2,.6),IRON,a.METAL)
        for i in range(6):
            s.box("Hanging tool",(px+(i-2.5)*1.9,7.0+(i%2)*.45,10.22),(.34,1.65+(i%3)*.27,.2),IVORY,a.METAL)
    for x in (-11,12):
        s.box("Two post lift",(x,4.25,-.8),(1.05,7.5,1.45),SUNNY,a.METAL,solid=True)
        s.box("Swing arm",(x*.8,1.1,-.8),(4.4,.7,1.1),SUNNY,a.METAL,solid=True)
    for i in range(3):
        s.link("Ceiling lamp",(-29,13.9,-10+i*9),(24,13.9,-10+i*9),.35,"FFE4AC",a.NEON)
    s.sign("CALDERA    SERVICE",(0,8.5,19.8),(31,4.5,.34),IRON,IVORY)
    for i in range(4):
        s.box("Parts locker",(33,4.8,-4+i*4.4),(6.1,8.5,3.8),TERRA if i%2 else TEAL,a.METAL,solid=True)
        s.box("Latch",(29.85,4.9,-4+i*4.4),(.2,.9,.25),IVORY,a.METAL)
    for xx in (-35,-14,10,32):
        s.box("Bay number marker",(xx,11.4,-21.9),(2.6,2.6,.2),SUNNY,a.METAL)
    for xx in (-29,-18,5,16,32):
        s.box("Forecourt markings",(xx,.59,-25.3),(.4,.05,6.3),IVORY)
    s.box("Air cabinet",(39,3.6,-21.6),(4.3,6.1,2.3),TEAL,a.METAL,solid=True)
    s.sign("AIR",(39,4.7,-22.85),(3.7,1.6,.15),TEAL,IVORY)
    for j in range(3):
        s.link("Vent conduit",(34,15.9,3+j*2),(38,19.5,3+j*2),.49,IRON)
    blade=site(a,g,"Caldera illuminated blade",32,108,180)
    blade.box("Blade column",(0,6.4,0),(1.9,12.9,1.9),IRON,a.METAL,solid=True)
    blade.box("Wing casing",(0,15.7,0),(6.3,7.5,1.2),TEAL,a.METAL,shadow=True)
    blade.sign("C M C",(0,16.1,-.7),(5.9,2.5,.24),TEAL,IVORY)
    for n in range(3):
        blade.box("Wing feather",(-2.1-n*.65,18.2+n*.63,0),(3.7-n*.65,.46,.95),SUNNY,a.NEON)


def old_frontages(a,g):
    gallery=site(a,g,"Marea street arcade",-76,78,-90)
    for end in (-1,1):
        for z in (-15,-4,7,18):
            gallery.box("Shutter",(end*35.2,7.1,z),(.34,6.4,6.1),TEAL,a.WOOD)
            gallery.box("Window cap",(end*35.5,10.7,z),(.68,.6,7.15),IVORY,a.CONCRETE)
    for xx in (-30,-18,18,30):
        gallery.box("Market arcade post",(xx,4.5,-28.2),(.7,8.2,.7),IRON,a.METAL,solid=True)
    west=site(a,g,"Marea retail kiosk",-33,143,-90)
    covered_stall(a,west,0,0,12,TEAL)
    for x,col in ((-3,TERRA),(0,SUNNY),(3,SKY)):
        west.box("Vendor crate",(x,4.8,-.5),(2.3,1.3,2.1),col,a.WOOD)
    signs=site(a,g,"Club district direction sign",-32,189,180)
    signs.link("Blade pole",(0,.4,0),(0,9.15,0),.48,IRON)
    signs.sign("MAREA  AVE",(0,8.3,0),(8.8,1.4,.23),TEAL,IVORY)
    signs.sign("GALVESTON  ↓",(0,6.6,0),(8.8,1.4,.23),IVORY,IRON)
    for x,z,angle in ((-35,125,-90),(34,67,90),(-34,-47,-90),(38,-188,90),(-78,206,180),(133,-206,0)):
        s=site(a,g,"Downtown street furniture",x,z,angle)
        s.box("Cast litter bin",(0,2.15,0),(2,3.3,2),TEAL,a.METAL,solid=True)
        s.box("Slatted bench",(5,1.9,0),(6.5,.55,2),SUNNY,a.WOOD,solid=True)
        for u in (2.7,7.3):s.box("Bench leg",(u,1.28,0),(.4,1.7,1.6),IRON,a.METAL)
    for x,z in ((26,28),(-27,212),(-212,-29),(214,-214)):
        s=site(a,g,"Puerto signal",x,z)
        s.link("Street signal standard",(0,.5,0),(0,13.6,0),.45,IRON)
        s.link("Traffic mast",(0,13.6,0),(-7,13.6,0),.42,IRON)
        s.box("Signal head",(-5.7,11.8,0),(1.28,3.7,.79),IRON,a.METAL)
        for k,col in enumerate(("894C43",SUNNY,"497A62")):
            s.box("Signal lens",(-5.7,12.8-k, -.48),(.72,.72,.19),col,shape=0)
    for x,z in ((-17,89),(17,146),(-18,-62),(217,-104)):
        s=site(a,g,"Municipal drain",x,z)
        s.box("Storm drain",(0,.047,0),(1.9,.03,3.1),IRON,a.METAL)
        for xx in (-.6,0,.6):s.box("Grate",(xx,.074,0),(.15,.03,2.65),SKY,a.METAL)
    # Restore frontage around outer streets with small storefronts facing the ride.
    for x,z,ang,title in ((-67,-278,180,"MIRADOR   NEWS"),(-170,-278,180,"HARBOR   FLORAL"),
                          (91,-278,180,"SOL   SNOWBALLS"),(153,278,0,"CLUB   SUPPLY"),
                          (-113,278,0,"POSTAL   COUNTER"),(-278,-89,-90,"SIERRA   CYCLE")):
        st=site(a,g,"Puerto promenade kiosk",x,z,ang)
        interior(a,st,22,12,10.8,STUCCO[0],title,gap=8,level=.59)
        st.box("Till counter",(7,2.35,2),(5,3.5,3),TEAL,a.METAL,solid=True)


def specialty(a,g):
    surf=interior(a,site(a,g,"East End Surf House",-144,2638),55,44,15,STUCCO[2],"EAST   END   SURF   HOUSE")
    fit_shop(a,surf,55,44,"market")
    for j,col in enumerate((TEAL,SUNNY,TERRA)):
        surf.box("Longboard",(-24,6.1,-10+j*4),(1.57,9.7,.56),col,shape=0)
    deli=interior(a,site(a,g,"Bolivar Landing Café",-2240,1285,180),60,50,16,BRICK[1],"BOLIVAR   LANDING   CAFÉ")
    fit_shop(a,deli,60,50,"cafe")
    for d in (-22,22):covered_stall(a,deli,d,-28,9,TEAL)
    beach=site(a,g,"East Beach Pavilion",279,3020)
    beach.box("Raised pavilion floor",(0,.03,0),(30,.64,28),"B29E79",a.WOOD,solid=True)
    for x in (-13,13):
        for z in (-12,12):beach.box("Beach pillar",(x,6,z),(1.4,11.5,1.4),IVORY,a.CONCRETE,solid=True)
    beach.box("Pavilion canopy",(0,12.1,0),(33,1.33,31),TEAL,a.METAL,shadow=True)
    beach.sign("E A S T    B E A C H",(0,10.5,-13),(23,1.9,.38),IRON,IVORY)


def town_centers(a,g):
    east=site(a,g,"East End • beach neighborhoods",0,0)
    west=site(a,g,"Bolivar • mainland landing",0,0)
    habitat=[(l,t,r,b) for _,l,t,r,b in NATURE]
    reserves=[(-190,2599,-101,2672),(-2280,1250,-2198,1321),(-2060,1800,-1908,1905)]
    rng=Random(20161024)
    for sx,sz,parent in ((EAST_X,EAST_Z,east.group),(MAIN_X,MAIN_Z,west.group)):
        for ix,(l,r) in enumerate(zip(sx,sx[1:])):
            for iz,(t,b) in enumerate(zip(sz,sz[1:])):
                for k,(x,z,angle) in enumerate(((l+61,t+65,0),(r-59,t+69,0),(l+67,b-65,180),(r-63,b-69,180),
                                                 ((l+r)/2,(t+b)/2,90))):
                    w=rng.randrange(44,63);d=rng.randrange(29,43)
                    rect=(x-w/2-7,z-d/2-8,x+w/2+7,z+d/2+8)
                    if any(overlap(rect,other,4) for other in habitat+reserves+ROAD_RECTS):continue
                    idx=ix*19+iz*7+k
                    island=parent is east.group
                    s=site(a,parent,"East End frontage" if island else "Bolivar frontage",x,z,angle)
                    s.box("Parcel paving",(0,-.16,0),(w+6,.68,d+13),"C3B49A",a.CONCRETE,solid=True)
                    if (idx%5==0 and island) or (idx%4==0 and not island):
                        business_block(a,s,w,d,2+idx%5,STUCCO[idx%5],TEAL)
                    elif not island and iz==1 and k<2:
                        shoprow(a,s,w,d,1+idx%2,BRICK[idx%5],IRON,
                                ("Ferry Market","Harbor Outfitters","Pelican Prints","Ship Supply","Bolivar Books")[idx%5],k==0)
                    else:gabled(a,s,w*.83,d,10+idx%3*2,STUCCO[idx%5],(IRON,TEAL,TERRA)[idx%3])
                    if k%2==0:street_tree(a,s,w*.42,-d*.67,rng.uniform(8,12),'oak')
    # Recessed seawall bays continue to the terminal beach road.
    shore=site(a,g,"East End shore",285,2770)
    shore.box("Beach walk",(0,-.16,0),(36,.32,1050),"CABA9F",a.CONCRETE,solid=True)
    shore.box("Bulkhead",(21.7,-2.55,0),(2.7,5.1,1050),"B0AD98",a.CONCRETE,solid=True)
    for i,z in enumerate(range(2315,3300,83)):
        if abs(z-3020)<30:continue
        s=site(a,g,"Island esplanade",280,z)
        street_tree(a,s,0,0,12+i%5,'palm')
    for x in (-2420,-1960):
        f=site(a,g,"Marshfront storehouse",x,2247)
        interior(a,f,54,34,14,STUCCO[1],"WEST   BAY   SUPPLY")
    specialty(a,g)


def legacy_trails(a,g):
    routes=site(a,g,"Laguna Sierra • trailhead",-1077,56,-11)
    routes.sign("LAGUNA   SIERRA   TRAIL",(0,4.6,0),(22,2.8,.48),TEAL,IVORY)
    for u in (-8,8):
        routes.box("Trail sign post",(u,1.6,0),(.72,7.4,.72),"947854",a.WOOD)
    trail=[(-126,99),(-74,72),(-27,41),(0,2),(29,-36),(53,-79)]
    for i,((x,z),(xx,zz)) in enumerate(zip(trail,trail[1:])):
        a0=routes.at((x,-1.78,z));b0=routes.at((xx,-1.78,zz))
        # A narrow graded path loops through the open cypress valley, away from vehicles.
        axis=a.unit(a.sub(b0,a0));side=a.unit(a.cross(a.Y,axis));up=a.cross(axis,side)
        a.part(routes.group,"Footpath",a.mul(a.plus(a0,b0),.5),(6.5,.055,a.norm(a.sub(b0,a0))),
               "B3A079",a.SAND,axes=(side,up,axis))
        routes.box("Trail bollard",(x+3.7,-.57,z),(.55,2.5,.55),"8D7759",a.WOOD)
        for n in range(2):
            sx=x+(-1 if n else 1)*(13+4*i);sz=z+7*n
            # Tree silhouettes follow the unbuilt valley between the existing ridges.
            street_tree(a,routes,sx,sz,8+i,'oak' if i%2 else 'scrub')
    hut=site(a,g,"Sierra birding shelter",-1088,60)
    hut.box("Viewing deck",(0,-1.43,0),(13,.8,10),"A28866",a.WOOD,solid=True)
    for x in (-5,5):
        for z in (-4,4):hut.box("Hide post",(x,2.6,z),(.55,8,.55),IRON,a.METAL)
    hut.box("Shade sail",(0,6.7,0),(15,.65,12),TEAL,a.METAL,shadow=True)
