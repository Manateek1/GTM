"""Street-front vernacular, island ecology, Seawall and the western causeway."""
from facade_detail import register
from math import cos, sin, pi
from random import Random
from gulf_layout import X_ROADS,Z_ROADS,NATURE,MARSH_CREEKS
from gulf_city import subtract_rects, site, interior, fit_shop, overlap, ROAD_RECTS, IVORY, IRON, TERRA, TEAL, SUNNY, BLACK, SKY, SEA, BRICK, STUCCO

# Coordinates are occupied by public interiors, the port, and airside clearances.
RESERVED=[(-166,486,-74,581),(56,1027,131,1092),(-174,934,-86,1011),
          (-580,1649,-488,1732),(40,355,164,459),(98,581,194,685),(-382,1133,-296,1188),
          (36,674,201,725),(255,470,428,812),(-1020,808,-767,1437),
          (-88,1180,-6,1263),(62,1801,206,1966),(-642,914,-551,1018)]
BANNERS=("Salt House","Byrd Trading Co.","Pelican Books","Strand Sundries","Third Coast Press","Causeway Cycles",
         "Café Oleander","Rose & Reed","Anchor Supply","Bay Mercantile","Shell Records","Island Shoe Co.",
         "Salt Water Taffy","Pelican Clothiers","West Bay Radio","Amelia Antiques","The Gilded Heron","Island Oddities",
         "Lemon Ice","Gull & Finch","Daymark Books","Bay Area Cameras","Postoffice Print","Long Tide Denim",
         "Beach Comber","Port City Brass","Mariner's Bread","The Strand Record Room","Harbor Honey","Reef Outfitters",
         "Tide Clock","Porch Coffee","Evangeline Art","Palmetto Paper","The Lantern Room","Bluebonnet Bakes")
HOMES=("Bayou cottage","Captain’s house","Raised bungalow","Gable cottage","Oleander house")
ROAD_NAMES=("HARBORSIDE","STRAND","POSTOFFICE","PIER","CAUSEWAY","ISLAND PARK")


def street_tree(a,s,x,z,height,kind):
    if kind=='palm':
        s.link("Palm trunk",(x,.1,z),(x+.55,height,z+.4),.92,"96795C",a.WOOD,shadow=True)
        for i in range(6):
            ang=i*pi/3+.24
            end=(x+cos(ang)*5.8,height-.9,z+sin(ang)*5.8)
            s.link("Palmetto blade",(x+.55,height+.8,z+.4),end,.68,"778C6C",flat=1.5)
    elif kind=='oak':
        s.link("Live oak trunk",(x,0,z),(x+.4,height*.46,z),1.5,"7F7058",a.WOOD,shadow=True)
        for i,(dx,dz) in enumerate(((-2.1,-.8),(1.55,.9),(0,1.3))):
            s.box("Spreading live oak",(x+dx,height*.53+i*.65,z+dz),(height*.88,height*.44,height*.75),
                  ("718468","7C8C6D","8C9977")[i],a.GRASS,shape=0,shadow=True)
    else:
        s.box("Coastal scrub",(x,1,z),(4.5,2.3,3.8),"92A180",a.GRASS,shape=0)


def shoprow(a,s,w,d,floors,col,ink,shopname,open_shop):
    base=13
    if open_shop:
        interior(a,s,w,d,base,col,shopname.upper(),gap=12)
        for u in (-1,1):
            s.box("Display counter",(u*(w/2-3.7),2.15,1),(3.8,3.8,d*.55),"917C66",a.WOOD,solid=True)
    else:
        s.box("Masonry storefront",(0,6.6,0),(w,13.2,d),col,a.BRICK,solid=True,shadow=True)
        s.box("Dark display panes",(0,4.8,-d/2-.12),(w-3,7.2,.34),SEA,a.METAL,sheen=.12)
        s.sign(shopname.upper(),(0,10.4,-d/2-.34),(w*.9,3.1,.45),ink,IVORY)
    register(s,w,d,base+floors*7.6,"row")
    for level in range(floors):
        y=base+4+level*7.6
        s.box("Brick upper storey",(0,y,0),(w,7.8,d),col,a.BRICK,solid=True,shadow=True)
        s.box("Tall sash windows",(0,y+.12,-d/2-.17),(w-4,4.65,.4),SEA,a.METAL,sheen=.1)
        if level==0:
            s.box("Iron-gallery floor",(0,y-2.9,-d/2-1.7),(w+.5,.55,3.8),ink,a.METAL,shadow=True)
            s.box("Balcony rail",(0,y-.8,-d/2-3.35),(w,.28,.28),ink,a.METAL)
        for n in range(5):
            xx=(n-2)*w*.179
            s.box("Window pier",(xx,y,-d/2-.48),(1.35,6,.64),col,a.BRICK)
            if level==0:s.box("Baluster",(xx,y-1.85,-d/2-3.36),(.28,2.4,.28),ink,a.METAL)
    h=base+floors*7.6
    s.box("Dentil cornice",(0,h+.45,0),(w+1.8,1.2,d+1.6),IVORY,a.CONCRETE,shadow=True)
    s.box("Parapet crest",(0,h+2.0,-d/2+.7),(w*.43,2.8,2.1),col,a.BRICK)
    for u in (-1,1):
        for z in (-d*.28,d*.13):
            s.box("Gallery side window",(u*(w/2+.12),base+3.6,z),(.36,4.1,5.2),SEA,a.METAL)
            s.box("Stone hood",(u*(w/2+.46),base+6,z),(.76,.7,6.3),IVORY,a.CONCRETE)
    s.box("Parapet coping",(0,h+3.7,-d/2+.71),(w*.44,.7,2.4),IVORY,a.CONCRETE)
    for x in (-w*.42,w*.42):
        s.box("Pilaster cap",(x,h+1.6,-d/2+.65),(2.6,2.4,2.7),IVORY,a.CONCRETE)


def gabled(a,s,w,d,h,body,roof):
    register(s,w,d,h+1.2,"home")
    # A hipped roof built from two wedge halves, ridge along local z.
    s.box("Raised siding",(0,h/2+1.1,0),(w,h,d),body,a.WOOD,solid=True,shadow=True)
    for n in (-1,1):
        s.box("Shuttered window",(n*w*.27,h*.60+1,-d/2-.25),(w*.19,h*.46,.35),SEA,a.METAL)
        for q in (-1,1):
            s.box("Board shutter",(n*w*.27+q*w*.135,h*.60+1,-d/2-.4),(w*.063,h*.47,.28),TEAL,a.WOOD)
    roof_y=h+1.2;half=w*.52;rise=4.5
    for direction in (-1,1):
        # Wedge local Z points toward the higher, inner edge.
        local=((0,0,direction),(0,1,0),(-direction,0,0))
        axes=tuple(a.transform(s.axes,axis) for axis in local)
        a.part(s.group,"Pitched roof",s.at((direction*half/2,roof_y+rise/2,0)),(d+2,rise,half),
               roof,a.METAL,axes=axes,kind="WedgePart",solid=True,shadow=True)
    s.box("Porch deck",(0,1.1,-d/2-2.4),(w*.92,.9,5.3),"B09A79",a.WOOD,solid=True)
    s.box("Porch roof",(0,8.5,-d/2-2.8),(w*.99,.7,6.7),roof,a.METAL,shadow=True)
    for x in (-w*.42,0,w*.42):
        s.box("Porch column",(x,4.85,-d/2-4.7),(.83,7.4,.83),IVORY,a.WOOD,shadow=True)


def business_block(a,s,w,d,floors,col,accent):
    h=10+floors*6.3
    register(s,w,d,h,"office")
    s.box("Commercial core",(0,h/2,0),(w,h,d),col,a.CONCRETE,solid=True,shadow=True)
    for i in range(floors):
        s.box("Window band",(0,11+i*6.3,0),(w+.22,3.5,d+.22),SEA,a.METAL,sheen=.15)
    for xx in (-w*.29,w*.29):
        s.box("Sunbreak",(xx,h*.59,-d/2-.49),(1.3,h*.78,1.25),accent,a.CONCRETE)
    s.box("Rooftop chiller",(-w*.28,h+1.8,d*.22),(w*.17,3.6,d*.21),IRON,a.METAL,shadow=True)
    for j in (-1,1):
        s.box("Chiller fan",(-w*.28+j*w*.041,h+3.72,d*.22),(2.0,.25,2.0),SKY,a.METAL,shape=0)
    s.box("Plant room",(w*.12,h+2.3,1),(w*.45,4.6,d*.54),col,a.CONCRETE,shadow=True)
    s.box("Roofline",(0,h+.3,0),(w+1.1,.9,d+1.2),accent,a.METAL)
    s.box("Entrance canopy",(0,7,-d/2-2.5),(w*.8,1.3,5.3),accent,a.METAL,shadow=True)


def urban_blocks(a,g):
    urban=a.model(g,"Island neighborhoods")
    rng=Random(20160917);accepted=[];number=0;front=0
    for ix,(xl,xr) in enumerate(zip(X_ROADS,X_ROADS[1:])):
        for iz,(zt,zb) in enumerate(zip(Z_ROADS,Z_ROADS[1:])):
            for side,(x,z,angle) in enumerate((
                (xl+63,zt+70,0),(xr-65,zt+73,0),(xl+65,zb-71,180),(xr-64,zb-74,180),
                ((xl+xr)/2,(zt+zb)/2,90 if ix%2 else -90),
                (xl+62,(zt+zb)/2,90),(xr-59,(zt+zb)/2,-90),
            )):
                number+=1
                w,d=rng.randint(43,66),rng.randint(31,49)
                hw,hd=(d/2,w/2) if abs(angle)==90 else (w/2,d/2)
                rect=(x-hw-5,z-hd-7,x+hw+5,z+hd+7)
                if any(overlap(rect,r,5) for r in RESERVED+ROAD_RECTS+accepted):continue
                if any(overlap(rect,(l,t,r,b),0) for _,l,t,r,b in NATURE):continue
                accepted.append(rect)
                kind=('strand' if iz<=1 and ix>=2 else
                      'office' if ix>=3 and iz in (2,3) else
                      'industrial' if ix<=1 and iz<3 else 'homes')
                title=BANNERS[front%len(BANNERS)]
                if kind=="strand":front+=1
                s=site(a,urban,title if kind=='strand' else (HOMES[number%len(HOMES)] if kind=='homes' else "Island commercial block"),x,z,angle)
                s.box("Frontage paving",(0,-.09,0),(w+9,.68,d+13),"BFB29A",a.CONCRETE,solid=True)
                if kind=='strand':
                    shoprow(a,s,w,d,1+number%3,BRICK[number%5],(IRON,TEAL,TERRA)[number%3],title,number%3==0)
                elif kind=='homes':
                    gabled(a,s,w*.83,d*.80,9.5+number%3*2.2,STUCCO[number%5],(IRON,TERRA,TEAL)[number%3])
                    street_tree(a,s,w*.48,-d*.47,8+number%4,'oak')
                elif kind=='office':
                    business_block(a,s,w,d,3+number%5,STUCCO[number%5],(IRON,IVORY,TEAL)[number%3])
                else:
                    register(s,w,d,15.5,"industrial")
                    s.box("Warehouse",(0,7.8,0),(w,15.5,d),"AAA79B",a.METAL,solid=True,shadow=True)
                    s.box("Loading shutter",(0,5.3,-d/2-.23),(w*.57,9,.4),IRON,a.METAL)
                    for y in (3.1,4.7,6.3,7.9):
                        s.box("Shutter corrugation",(0,y,-d/2-.49),(w*.55,.15,.12),SKY)
                    s.box("Vented roof",(0,16.5,0),(w+1.4,1.8,d+1.4),TEAL,a.METAL,shadow=True)
    return urban


def skyline(a,g):
    ex=site(a,g,"Gulf Exchange Tower",-594,965,0)
    business_block(a,ex,66,67,10,BRICK[1],IVORY)
    ex.box("Tower setbacks",(0,79,0),(51,11,46),BRICK[2],a.CONCRETE,solid=True,shadow=True)
    ex.box("Clock lantern",(0,91,0),(19,14,19),IVORY,a.CONCRETE,solid=True,shadow=True)
    for yy in (84.5,98.5):
        ex.box("Clock cornice",(0,yy,0),(22,1.15,22),IRON,a.METAL)
    ex.sign("XII",(0,94.5,-9.61),(10,4,.24),IVORY,BLACK,7)
    ex.box("Clock minute hand",(0,90.4,-9.68),(.4,4.5,.16),IRON,a.METAL)
    ex.box("Clock hour hand",(1.4,89,-9.72),(3,.42,.2),IRON,a.METAL)
    ex.link("Finial",(0,99,0),(0,107,0),.6,TEAL)
    glass=site(a,g,"Pelican Bank Building",-49,1217,90)
    business_block(a,glass,63,53,14,"8BA5A2",TEAL)
    for n in range(3):
        glass.box("Lantern tiers",(0,101+n*5,0),(46-n*9,5.3,38-n*7),TEAL if n%2==0 else SKY,a.METAL,shadow=True)
    hotel=site(a,g,"Hotel Oleander",133,1889,-90)
    business_block(a,hotel,122,71,7,STUCCO[3],IVORY)
    for xx in (-48,48):
        hotel.box("Tiled hotel tower",(xx,52.4,0),(25,21,55),STUCCO[0],a.CONCRETE,solid=True,shadow=True)
        hotel.box("Spanish roof",(xx,64.5,0),(27,4,57),TERRA,a.CONCRETE,shadow=True)
        hotel.box("Bellhouse",(xx,69,0),(12,6.5,14),IVORY,a.CONCRETE)
        hotel.box("Bellhouse cap",(xx,73,0),(14,2,16),TERRA,a.CONCRETE)
    hotel.sign("H O T E L     O L E A N D E R",(0,9.1,-36),(75,3,.4),IRON,IVORY,7)
    for xx in (-38,0,38):street_tree(a,hotel,xx,-47,18,'palm')


def public_realm(a,g):
    streets=a.model(g,"Street fronts and squares")
    habitats=[(l,t,r,b) for _,l,t,r,b in NATURE]
    for ix,(l,r) in enumerate(zip(X_ROADS,X_ROADS[1:])):
        for iz,(t,b) in enumerate(zip(Z_ROADS,Z_ROADS[1:])):
            if ix==0 and iz in (1,2):continue
            lo,hi=l+26,r-26;top,bottom=t+26,b-26
            site_rect=(lo,top,hi,bottom)
            if ix>=2 and iz<4:
                for x0,z0,x1,z1 in subtract_rects([site_rect],habitats):
                    a.part(streets,"Urban paving",((x0+x1)/2,-.49,(z0+z1)/2),
                           (x1-x0,.43,z1-z0),"ACA99A" if iz>1 else "B3A28A",a.CONCRETE,solid=True)
            borders=[(lo,top,hi,top+13),(lo,bottom-13,hi,bottom),
                     (lo,top+13,lo+12,bottom-13),(hi-12,top+13,hi,bottom-13)]
            for x0,z0,x1,z1 in subtract_rects(borders,habitats):
                a.part(streets,"Civic sidewalk",((x0+x1)/2,-.18,(z0+z1)/2),
                       (x1-x0,.72,z1-z0),"C3B8A2",a.CONCRETE,solid=True)
    for x in (-460,-240,0,240):
        for z in (480,800,1450,1770):
            s=site(a,streets,"Signalized junction",x-29,z-29,180)
            s.link("Signal mast",(0,0,0),(0,13,0),.47,IRON)
            s.link("Signal arm",(0,12.6,0),(-9,13,0),.39,IRON)
            s.box("Traffic head",(-8.3,11.4,0),(1.45,4.5,1.15),BLACK,a.METAL)
            for idx,col in enumerate(("744A43","DDA862","46695C")):
                s.box("Signal aspect",(-8.3,12.6-idx*1.2,-.67),(.76,.8,.23),col,
                      a.NEON if idx==1 else a.SMOOTH,shape=0)
    for x,z in ((-187,511),(-31,725),(42,854),(-444,1232),(207,1544),(-712,929)):
        s=site(a,streets,"Street hydrant",x,z)
        s.link("Cast hydrant",(0,.15,0),(0,2.2,0),.96,TERRA,a.METAL)
        s.link("Outlet",(-.77,1.2,0),(.77,1.2,0),.49,SUNNY,a.METAL)
        s.box("Hydrant crown",(0,2.23,0),(1.1,.72,1.1),TERRA,a.METAL,shape=0)


def road_furniture(a,g):
    props=a.model(g,"Boulevards and trolley stops")
    for i,x in enumerate((-240,0,240,-460,-740)):
        for j,z in enumerate((642,940,1291,1582,1936)):
            side=1 if (i+j)%2 else -1
            s=site(a,props,"Gulf boulevard lamp",x+side*27.4,z,90*side)
            s.link("Mast",(0,.2,0),(0,15.8,0),.46,IRON)
            s.link("Arm",(0,15.6,0),(0,17.2,-3.8),.38,IRON)
            s.box("Lamp hood",(0,17,-4),(1.4,.55,2.6),IRON,a.METAL)
            s.box("Lamp face",(0,16.65,-4),(1.14,.17,2.25),"FFE1A4",a.NEON)
            if (i+j)%3==0:
                s.box("Island banner",(1.37,10.4,0),(2.5,5.3,.2),TERRA if j%2 else TEAL)
                s.box("Banner line",(1.37,9.3,-.13),(2,.3,.09),IVORY)
    for x,z,angle in ((-62,833,180),(-269,1274,90),(209,1691,-90),(-712,1552,90)):
        t=site(a,props,"Island transit shelter",x,z,angle)
        for dx in (-7,7):
            t.box("Shelter post",(dx,4.5,0),(.5,9,.5),IRON,a.METAL,solid=True)
        t.box("Trolley stop canopy",(0,9.3,0),(17,.75,6.7),TEAL,a.METAL,shadow=True)
        t.box("Transit bench",(0,1.9,1),(11,.61,1.9),SUNNY,a.WOOD,solid=True)


def causeway(a,g):
    b=site(a,g,"Galveston Causeway",-1530,1770)
    b.box("Bridge soffit",(0,-1.5,0),(756,2.0,50),"B0B4A5",a.CONCRETE,solid=True,shadow=True)
    for side in (-1,1):
        b.box("Bridge parapet",(65,1.55,side*25.4),(626,3.15,1.25),"C0BDAA",a.CONCRETE,solid=True)
        b.box("Steel runner",(65,3.6,side*25.4),(626,.35,.65),IRON,a.METAL)
    for xx in range(-355,365,86):
        for zz in (-17,17):b.link("Bridge pile",(xx,-22,zz),(xx,-2.1,zz),3.4,"A29A82",a.CONCRETE,solid=True)
        b.box("Pier cap",(xx,-3.4,0),(6.4,3.1,43),"A6A18E",a.CONCRETE,solid=True)
    for span,xx in enumerate((-148,2,152)):
        for side in (-1,1):
            zz=side*26.5
            for k in range(5):
                l=xx-72+k*29;r=l+29
                yl=16+16*sin(k*pi/5);yr=16+16*sin((k+1)*pi/5)
                b.link("Riveted top chord",(l,yl,zz),(r,yr,zz),1.65,TEAL,shadow=True)
                b.link("Camelback brace",(l,3.5,zz),(r,yr,zz),1.13,IRON)
                b.link("Truss vertical",(l,3.5,zz),(l,yl,zz),1.08,TEAL)
            b.link("Truss end post",(xx+73,3.5,zz),(xx+73,16,zz),1.2,TEAL)
        for off,head in ((-43,25.4),(15,31.2)):
            b.link("Portal crossbeam",(xx+off,head,-26.5),(xx+off,head,26.5),1.3,TEAL,shadow=True)
    mainland=site(a,g,"Mainland landing café",-1822,1854)
    interior(a,mainland,48,38,14,STUCCO[1],"BAY   LANDING   CAFÉ")
    fit_shop(a,mainland,48,38,"cafe")


def ecology(a,g):
    park=a.model(g,"Galveston coastal habitats")
    rng=Random(20081916)
    for name,l,t,r,b in NATURE:
        patch=site(a,park,name,(l+r)/2,(t+b)/2)
        # Terrain is broken into small cells where a public road crosses a habitat.
        for x in range(l,r-20,45):
            for z in range(t,b-20,57):
                w=min(45,r-x);d=min(57,b-z)
                if any(overlap((x,z,x+w,z+d),road,3) for road in ROAD_RECTS):continue
                if any(overlap((x,z,x+w,z+d),creek,0) for creek in MARSH_CREEKS):continue
                xx,zz=x+w/2,z+d/2
                if name=='East Beach dunes':
                    a.part(patch.group,"Sand dune",(xx,-.55,zz),(w*.95,4.8,d*.87),"DBC49C",a.SAND,
                           shape=0,solid=True,shadow=True)
                elif name=='West Bay marsh':
                    if x>-1100 and z<2110 and (x//45+z//57)%4==0:
                        a.part(patch.group,"Marsh mud",(xx,-.30,zz),(w*.90,.5,d*.9),"A39870",a.SAND)
                    for i in range(3):
                        xx1=xx+rng.uniform(-w*.28,w*.28);zz1=zz+rng.uniform(-d*.31,d*.31)
                        a.part(patch.group,"Cordgrass clump",(xx1,.84,zz1),(rng.uniform(3,7),2.5,3.5),
                               ("999B6A","A6A775","829168")[i],a.GRASS,axes=a.yaw(rng.randrange(180)),shape=0)
                elif rng.random()<.76:
                    feature=site(a,patch.group,"Coastal native planting",xx,zz)
                    street_tree(a,feature,0,0,rng.uniform(8,15),'oak' if 'garden' in name or 'rookery' in name or 'bayou' in name or rng.random()<.28 else 'scrub')
    board=site(a,park,"Galveston Island State Park boardwalk",-1030,2160)
    board.box("Boardwalk",(0,.35,10),(15,.7,73),"A48B6B",a.WOOD,solid=True)
    board.box("Birding deck",(0,.35,47),(31,.7,18),"A48B6B",a.WOOD,solid=True)
    for ux in (-1,1):
        board.link("Trail rail",(ux*7.5,3.4,12),(ux*7.5,3.4,45),.37,IRON)
        for zz in (14,27,42):board.link("Marsh stanchion",(ux*7.5,.65,zz),(ux*7.5,3.4,zz),.44,IRON)
    board.sign("WEST  BAY  •  BIRD  TRAIL",(0,5.8,49),(19,2.5,.45),TEAL,IVORY)
    for islandx,islandz,w,d in ((-1654,2016,105,60),(-1510,1535,80,70)):
        a.part(park,"Salt marsh island",(islandx,-4.7,islandz),(w,10.9,d),"A29E72",a.GRASS,
               shape=0,solid=True,shadow=True)
        for j in range(6):
            a.part(park,"Salt reed",(islandx+rng.uniform(-w*.34,w*.34),.95,islandz+rng.uniform(-d*.32,d*.32)),
                   (4.7,3.5,3.7),"8B986E",a.GRASS,shape=0,shadow=True)
    shore=site(a,g,"The Seawall",292,1500)
    for lo,hi in ((817,1404),(1495,2253)):
        a.part(shore.group,"Seawall promenade",(289,-.18,(lo+hi)/2),(43,.36,hi-lo),"CCBBA0",a.CONCRETE,solid=True)
        a.part(shore.group,"Gulf seawall",(310,-2.0,(lo+hi)/2),(3.4,6.35,hi-lo),"BCB9A5",a.CONCRETE,solid=True)
        a.part(shore.group,"Beach berm",(331,-4.7,(lo+hi)/2),(38,6.7,hi-lo),"DBC89E",a.SAND,solid=True)
        for z in range(lo+27,hi-12,61):
            s=site(a,shore.group,"Beach palm",278,z)
            street_tree(a,s,0,0,13+rng.uniform(-1.5,3),'palm')
            if z%2:
                s.box("Seawall seat",(14,1.9,0),(2.2,.65,7.6),SUNNY,a.WOOD,solid=True)
    for z in (1012,1690,1950):
        st=site(a,g,"Beach bathhouse",275,z,90)
        st.box("Bath pavillion",(0,3.9,0),(11,7.8,7.4),IVORY,a.WOOD,solid=True,shadow=True)
        st.box("Pitched canopy",(0,8.4,0),(12.7,1.4,9.3),TERRA,a.METAL,shadow=True)


def populate(a,g):
    public_realm(a,g)
    urban_blocks(a,g)
    skyline(a,g)
    road_furniture(a,g)
    causeway(a,g)
    ecology(a,g)
