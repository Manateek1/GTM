"""Art and construction for a condensed, original Galveston Island set in 2016."""
from math import ceil, atan2, cos, degrees, hypot, pi, sin
from random import Random
from facade_detail import register
from gulf_layout import X_ROADS, Z_ROADS, ROADS, NATURE, POINTS, MARSH_CREEKS, GULF_LAND

BRICK=("995B46","B67955","B88D69","A36D51","B27C62")
STUCCO=("D5C1A0","C3B99D","A2B9AA","D2AD97","9FB4B3")
TEAL, IRON, SEA, IVORY, TERRA = "407D78","364A4B","648891","E8D6B1","BB654E"
PINK, SKY, SUNNY, BLACK = "CF8D7F","83A6A7","D8A85E","273842"


def road_rect(entry):
    _,x0,z0,x1,z1,w=entry;h=w/2
    return min(x0,x1)-h,min(z0,z1)-h,max(x0,x1)+h,max(z0,z1)+h


ROAD_RECTS=[road_rect(e) for e in ROADS]


def union_rects(rects):
    cuts=sorted({z for r in rects for z in (r[1],r[3])})
    done=[];active={}
    for top,bottom in zip(cuts,cuts[1:]):
        xs=sorted((l,r) for l,t,r,b in rects if t<=top and b>=bottom)
        merged=[]
        for lo,hi in xs:
            if merged and merged[-1][1]>=lo:merged[-1]=(merged[-1][0],max(hi,merged[-1][1]))
            else:merged.append((lo,hi))
        new={}
        for span in merged:new[span]=active.pop(span,(span[0],top,span[1],bottom))
        done.extend(active.values())
        active={key:(l,t,r,bottom) for key,(l,t,r,_) in new.items()}
    return done+list(active.values())


def overlap(r,s,pad=0):
    return r[0]<s[2]+pad and r[2]>s[0]-pad and r[1]<s[3]+pad and r[3]>s[1]-pad


def subtract_rects(source,cuts):
    result=list(source)
    for box in cuts:
        updated=[]
        for left,top,right,bottom in result:
            if not overlap((left,top,right,bottom),box):
                updated.append((left,top,right,bottom));continue
            l,t,r,b=max(left,box[0]),max(top,box[1]),min(right,box[2]),min(bottom,box[3])
            updated.extend(piece for piece in ((left,top,right,t),(left,b,right,bottom),(left,t,l,b),(r,t,right,b))
                           if piece[2]-piece[0]>.01 and piece[3]-piece[1]>.01)
        result=updated
    return result


def create_streets(a,g):
    ground=a.model(g,"Island grades")
    # Break at the Studio part-size limit; the skirts sit below drivable asphalt.
    for block in GULF_LAND:
        for l,t,r,b in subtract_rects([block],MARSH_CREEKS):
            a.part(ground,"Island subgrade",((l+r)/2,-5.42,(t+b)/2),(r-l,10,b-t),"B4A489",a.GRASS,solid=True)
    roads=a.model(g,"Galveston roadways")
    # Every intersection uses one coplanar slab. The legacy road owns its southern 24 studs.
    for l,t,r,b in union_rects(ROAD_RECTS):
        t=max(t,264)
        if b<=t:continue
        nx=max(1,ceil((r-l)/1024));nz=max(1,ceil((b-t)/1024))
        for i in range(nx):
            for j in range(nz):
                w,h=(r-l)/nx,(b-t)/nz
                a.part(roads,"Island asphalt",(l+w*(i+.5),-.42,t+h*(j+.5)),(w,.84,h),"4A4E51",a.ASPHALT,solid=True)
    for number,e in enumerate(ROADS):
        name,x0,z0,x1,z1,w=e; horizontal=z0==z1
        lo,hi=sorted((x0,x1) if horizontal else (z0,z1));fixed=z0 if horizontal else x0
        if not horizontal:lo=max(lo,264)
        breaks=[(lo,hi)]
        for other in ROADS:
            _,xx,zz,xend,zend,ow=other
            if (zz==zend)==horizontal:continue
            cross=xx if horizontal else zz
            if not min(zz,zend)-ow/2<=fixed<=max(zz,zend)+ow/2 and horizontal:continue
            if not min(xx,xend)-ow/2<=fixed<=max(xx,xend)+ow/2 and not horizontal:continue
            cut=(cross-ow/2-5,cross+ow/2+5)
            breaks=[v for l,r in breaks for v in ((l,min(r,cut[0])),(max(l,cut[1]),r)) if v[1]>v[0]+2]
        for lo,hi in breaks:
            def stripe(local,length,off,width,name,color):
                pos=(local,.031,fixed+off) if horizontal else (fixed+off,.031,local)
                size=(length,.027,width) if horizontal else (width,.027,length)
                a.part(roads,name,pos,size,color)
            for offset in ((-.58,.58) if w>=46 else (0,)):
                stripe((lo+hi)/2,hi-lo,offset,.36,"Butter yellow divider","E1B566")
            if w>=46:
                for side in (-1,1):
                    stripe((lo+hi)/2,hi-lo,side*(w/2-2.25),.3,"Edge stripe","DAD7BE")
            if hi-lo>76 and (number%3==0 or name=='The Strand'):
                for edge in (lo+3,hi-3):
                    for u in range(-int(w/2)+4,int(w/2)-2,5):
                        stripe(edge,4.6,u,2.2,"Painted crossing","DBD5BC")
    for (xgap1,xgap2,cz) in ((-1080,-740,480),(-740,-460,480),(-460,-240,480),(-240,0,480)):
        # Tactile town approaches feature street blades visible to drivers entering from downtown.
        loc=a.Site("Civic street blades",xgap2-30,cz-30,0,g)
        loc.link("Galvanized standard",(0,0,0),(0,8.5,0),.38,IRON)
        loc.sign("HARBORSIDE DR",(0,8,0),(9.3,1.5,.26),TEAL,IVORY)
    return ground


def site(a,g,name,x,z,yaw=0):
    return a.Site(name,x,z,yaw,g)


def interior(a,s,w,d,h,body,sign,gap=14,level=.35):
    register(s,w,d,h, "pier" if "P A L A C E" in sign else "retail",level)
    floor=level
    s.box("Accessible floor",(0,floor-.27,0),(w,.54,d),"C5B9A1",a.CONCRETE,solid=True)
    for u in (-1,1):
        s.box("Physical exterior wall",(u*(w/2-.6),floor+h/2,0),(1.2,h,d),body,a.BRICK,solid=True,shadow=True)
        wall=(w-gap)/2
        s.box("Doorway flank",(u*(gap/2+wall/2),floor+h/2,-d/2+.55),(wall,h,1.1),body,a.CONCRETE,solid=True,shadow=True)
        s.box("Shopfront glazing",(u*(gap/2+wall/2),floor+5.5,-d/2-.09),(wall-3.1,6.5,.23),SEA,a.METAL,sheen=.17)
        for px in (-.24,.24):
            s.box("Sash",(u*(gap/2+wall/2)+wall*px,floor+5.6,-d/2-.28),(.36,7.3,.23),IRON,a.METAL)
    s.box("Rear exterior wall",(0,floor+h/2,d/2-.55),(w,h,1.1),body,a.CONCRETE,solid=True,shadow=True)
    s.box("Door header",(0,floor+(h+9.5)/2,-d/2+.55),(gap,h-9.5,1.1),body,a.CONCRETE,solid=True)
    s.box("Ceiling and roof",(0,floor+h+.5,0),(w+1.1,1,d+1.1),body,a.CONCRETE,solid=True,shadow=True)
    s.box("Shade rail",(0,floor+9.3,-d/2-1.3),(w+1,.7,3.2),IRON,a.METAL,shadow=True)
    s.sign(sign,(0,floor+h-1.8,-d/2-.37),(w*.79,2.9,.35),IRON,IVORY)
    for dx in (-w*.31,w*.31):
        s.box("Interior strip light",(dx,floor+h-.17,0),(1.8,.26,d*.62),"FFE3A9",a.NEON)
    return s


def fit_shop(a,s,w,d,theme):
    for dx in (-1,1):
        for j in range(3):
            z=(j-1)*d*.24
            s.box("Display displaycase",(dx*(w/2-4),2.1,z),(4.4,3.55,d*.17),
                  "999787" if theme=="market" else "A18A71",a.WOOD,solid=True)
            for n in range(3):
                s.box("Local goods",(dx*(w/2-4),4.22,z+(n-1)*1.45),
                      (2.5,.8,1.0),(TERRA,SUNNY,TEAL)[n],a.SMOOTH)
        s.box("Counter lighting",(dx*(w/2-1.1),8.5,0),(.22,.28,d*.76),SUNNY,a.NEON)
    s.box("Back bar",(-w*.22,2.3,d/2-4.7),(w*.37,4,4.4),IRON,a.WOOD,solid=True)


def covered_stall(a,s,x,z,width,color):
    for side in (-1,1):
        s.box("Timber trestle",(x+side*(width/2-1),2.2,z),(1.1,4,2.4),IRON,a.WOOD)
    s.box("Trading counter",(x,3.8,z),(width,.64,4.4),IVORY,a.WOOD,solid=True)
    for side in (-1,1):
        s.box("Canopy pole",(x+side*(width/2-.55),4.7,z+1.25),(.27,9,.27),IRON,a.METAL)
    for k in range(5):
        s.box("Market canvas",(x+(k-2)*width/5,9.25,z), (width/5-.03,.58,7.2),
              color if k%2==0 else IVORY,shadow=True)


def places(a,g):
    st=interior(a,site(a,g,"Galveston Island Market • Strand",-120,538),66,56,18,BRICK[1],"STRAND   PUBLIC   MARKET")
    fit_shop(a,st,66,56,"market")
    st.box("Clerestory monitor",(0,21.8,2),(51,5.8,29),TEAL,a.METAL,shadow=True)
    st.box("Copper roof cap",(0,25,2),(53,.85,31),IRON,a.METAL,shadow=True)
    for side in (-1,1):
        for z in (-18,-6,6,18):
            st.box("Arcade side sash",(side*33.15,10.1,z),(.39,7.1,7.2),SEA,a.METAL)
            st.box("Side lintel",(side*33.47,14,z),(.8,.71,8.4),IVORY,a.CONCRETE)
        for xx in (-16,-6,6,16):
            st.box("Clerestory panes",(xx,22.2,2+side*14.62),(7,2.65,.42),SKY,a.METAL)
    for x in (-28,-18,18,28):
        st.box("Cast-iron arcade column",(x,4.7,-33.6),(.58,8.6,.58),IRON,a.METAL,solid=True)
    st.box("Front gallery canopy",(0,9.2,-30.6),(67,1.04,8.8),TEAL,a.METAL,shadow=True)
    st.box("Gallery frieze",(0,10.3,-34.7),(67,1.4,.46),IVORY,a.CONCRETE)
    # The exposed west return wall advertises fresh produce in painted enamel.
    mural=site(a,g,"Strand Market • painted brick", -153.3,537.5,90)
    mural.box("Painted field",(0,8.3,0),(36,11.6,.33),"7D6754",a.BRICK)
    mural.sign("I S L A N D   M A R K E T",(0,9.13,-.22),(33,4.15,.24),IVORY,TERRA,7)
    mural.sign("F I S H    •    P R O D U C E",(0,5.95,-.23),(29,1.95,.25),IVORY,IRON)
    for dx in (-16.4,16.4):
        mural.box("Pinstripe",(dx,8.6,-.24),(.23,8.1,.19),SUNNY)
    for u in (-29,29):
        st.box("Stone facade pier",(u,10.3,-28.4),(2.0,18.7,1.5),IVORY,a.CONCRETE,shadow=True)
        st.box("Facade cap",(u,19.85,-28.4),(3,1.95,2.2),TEAL,a.METAL)
    for n in range(12):
        st.box("Cornice dentil",(-27+n*4.9,18.6,-29.0),(1.18,.85,1.25),IVORY,a.CONCRETE)
    for n in range(6):
        st.box("Citrus basket",(-29+n*1.15,4.55,-31),(1.03,.72,2.9),SUNNY if n%2 else TERRA,a.WOOD)
    covered_stall(a,st,-26,-31,12,TERRA);covered_stall(a,st,27,-31,10,TEAL)
    cafe=interior(a,site(a,g,"Seawall Coffee House",93,1058),49,44,16,STUCCO[0],"GULF   COFFEE")
    fit_shop(a,cafe,49,44,"cafe")
    loft=interior(a,site(a,g,"Harborside Lofts",-130,972),65,58,17,BRICK[2],"HARBORSIDE   LOFTS")
    for n in range(3):
        loft.box("Upper apartments",(0,20+n*5.5,0),(61,5.5,55),STUCCO[0],a.BRICK,solid=True,shadow=True)
        loft.box("Apartment windows",(0,20+n*5.5,0),(61.2,3.1,55.2),SEA,a.METAL)
    loft.box("Condo reception",(-18,2.5,4),(12,4.3,6),"91694F",a.WOOD,solid=True)
    loft.box("Striped lobby rug",(0,.4,0),(18,.08,25),TEAL)
    f=interior(a,site(a,g,"Pelican Fish Exchange",-535,1690),62,58,15,STUCCO[2],"PELICAN   FISH   EXCHANGE")
    fit_shop(a,f,62,58,"market")
    for dx in (-18,18):covered_stall(a,f,dx,-32,16,TEAL)
    dealer=interior(a,site(a,g,"Gulf Motor Exchange",102,397,180),82,58,18,STUCCO[1],"GULF   MOTOR   EXCHANGE",gap=22)
    dealer.box("Sales desk",(25,2.6,8),(13,4.6,7),IRON,a.METAL,solid=True)
    dealer.box("Paint chips",(-25,5.4,20),(15,4.7,.5),TEAL)
    dealer.box("Sales court",(0,-.18,-40),(103,.36,29),"A9AAA0",a.CONCRETE,solid=True)
    jobs=site(a,g,"Island courier stand",45,449)
    jobs.box("Job notice mast",(0,4.6,0),(1.1,9,1.2),IRON,a.METAL,solid=True)
    jobs.sign("ISLAND   DISPATCH",(0,8,0),(13,2.6,.44),TEAL,IVORY)
    jobs.box("Dispatch counter",(0,2,2),(7,4,3.5),TERRA,a.WOOD,solid=True)
    warehouse=interior(a,site(a,g,"Pier 19 • Port warehouse",147,635,-90),81,68,24,"918E7F","PIER   19     •     RECEIVING",gap=20)
    for side in (-1,1):
        for j in range(3):
            xx,zz=side*27,(j-1)*16
            warehouse.box("Timber pallet",(xx,.97,zz),(12,1.1,11),"8D7055",a.WOOD,solid=True)
            warehouse.box("Baled shipment",(xx,4.2,zz),(10.8,5.4,9.9),[TEAL,TERRA,SUNNY][j],a.METAL,solid=True)
    warehouse.box("Receiving office",(29,4.4,23),(15,8,8.5),IVORY,a.CONCRETE,solid=True)
    crew=site(a,g,"Rook Street paint yard",-340,1160)
    crew.box("Skate court",(0,-.24,0),(68,.48,35),"929C92",a.CONCRETE,solid=True)
    crew.box("Mural brick wall",(20.75,6.1,0),(1.5,12.2,32),BRICK[0],a.BRICK,solid=True,shadow=True)
    mural=site(a,g,"Rook Street mural",-319.95,1160,90)
    mural.sign("G U L L S",(0,6.3,-.26),(26,7.4,.3),TEAL,IVORY,13)
    for i,k in enumerate((-10,-5,0,5,10)):
        mural.box("Paint stripe",(k,1.8,-.3),(4.5,.68,.2),[SUNNY,IVORY,TERRA,SKY,IVORY][i])
    crew.box("Bench",(-15,1.4,10),(9,.71,2.4),SUNNY,a.WOOD,solid=True)

def port_and_water(a,g):
    seas=a.model(g,"Gulf waterways")
    # Leave the older bay intact; these panels extend native ocean beyond it.
    for name,x,z,w,d in (
        ("Gulf of Mexico",1082,1724,1540,1400),("West Bay channel",-1467,1810,626,1040),
        ("San Luis shoal",-258,3463,2040,240),("Gulf inlet",1190,3463,864,240),
        ("West inlet",-1520,3463,484,240),("East Gulf",1082,2910,1540,1020),
        ("East Lagoon bay",-1467,2865,626,1080),
    ):
        a.part(seas,name,(x,-8.1,z),(w,3.2,d),"4A8D93",a.SMOOTH,sheen=.12)
    # Complete the island horizon. The western water joins West Bay and the
    # southern inlet continuously around the shore of the playable island.
    for name,(l,t,r,b) in (
        ("Upper West Bay",(-2150,300,-1160,1290)),("Outer West Bay",(-2150,-1160,-1403,300)),
        ("North shelf",(-2150,-1460,-210,-1160)),("North inlet",(-210,-1460,1838,-1160)),
        ("Northeast Gulf",(308,-1160,1852,-1024)),("Bolivar north bay",(-2840,300,-1770,740)),
        ("Outer mainland coast",(-2840,740,-2720,2330)),("Outer tideway",(-2840,2330,-1770,3580)),
    ):
        a.part(seas,name,((l+r)/2,-8.1,(t+b)/2),(r-l,3.2,b-t),"4A8D93",a.SMOOTH,sheen=.12)
    for l,t,r,b in union_rects(MARSH_CREEKS):
        a.part(seas,"Marsh tidal creek",((l+r)/2,-8.1,(t+b)/2),(r-l,3.2,b-t),"638E83",a.SMOOTH,sheen=.08)
    port=a.model(g,"Port of Galveston")
    a.part(port,"Receiving forecourt",(269,-.15,635),(43,.30,61),"A7A799",a.CONCRETE,solid=True)
    a.part(port,"Public freight walk",(203,-.15,635),(41,.30,17),"B5AE96",a.CONCRETE,solid=True)
    a.part(port,"Quayside",(295,-1.65,640),(36,3.3,344),"A49E89",a.CONCRETE,solid=True)
    for z in (532,633,730):
        berth=site(a,port,"Public fleet dock",363,z)
        berth.box("Timber pier",(0,-2.9,0),(120,1.8,8),"9E8263",a.WOOD,solid=True,shadow=True)
        for x in (-49,-23,4,31,55):
            for dz in (-3.5,3.5):
                berth.link("Pier pile",(x,-11,dz),(x,-1.95,dz),.85,"7A6A55",a.WOOD,solid=True)
        for i in range(4):
            berth.box("Quayside step",(-52-i*1.75,-1.79+i*.47,0),(1.76,.44,8.15),IVORY,a.CONCRETE,solid=True)
        for x in (-41,18,49):
            berth.box("Mooring cleat",(x,-1.69,-2.95),(1.4,.5,.34),IRON,a.METAL)
    for cx,cz,rot in ((279,588,5),(272,687,-4)):
        gantry=site(a,port,"Dockside crane",cx,cz,rot)
        for zz in (-10.5,10.5):
            for xx in (-7,7):
                gantry.link("Gantry leg",(xx*1.22,.5,zz),(xx,31,zz*.8),1.45,SUNNY,shadow=True)
            gantry.link("Diagonal foot brace",(-7,6,zz),(7,28,zz*.8),.92,IRON)
        gantry.box("Operator gantry",(0,31,0),(20,3.3,21),SUNNY,a.METAL,shadow=True)
        gantry.box("Cab",(-4,35.4,-6.5),(7.3,5.5,6.2),IVORY,a.METAL)
        gantry.box("Crane glass",(-4,35.7,-9.8),(6.4,2.6,.42),SEA,a.METAL)
        for zz in (-2,2):
            gantry.link("Cantilever boom",(-12,32,zz),(55,36,zz),1.12,SUNNY,shadow=True)
            gantry.link("Crane stay",(-8,48,zz),(54,36,zz),.38,IRON)
        gantry.link("Tower mast",(-8,32,0),(-8,48,0),1.6,SUNNY,shadow=True)
        gantry.link("Unloaded hoist",(45,35,0),(45,20,0),.24,BLACK)
        gantry.box("Spreader beam",(45,19.9,0),(7,.8,3.3),SUNNY,a.METAL)
    for n in range(18):
        x=55+(n%6)*23;z=684+(n//6)*13
        container=site(a,port,"Container stack",x,z)
        for j in range(1+(n%3==0)):
            color=(TEAL,TERRA,SKY,IVORY,SUNNY)[(n+j)%5]
            container.box("Corrugated cargo container",(0,3.8+j*7.5,0),(21.2,7.5,9.25),
                          color,a.METAL,solid=True,shadow=True)
            for rib in (-8,-4,0,4,8):
                container.box("Folded steel rib",(rib,3.9+j*7.5,-4.72),(.24,6.5,.22),color,a.METAL)
    # An original coastal freighter gives the working port a scale reference.
    ship=site(a,port,"M/V Oleander • coastal freighter",650,610)
    ship.box("Keel",(0,-5.2,0),(25,10,112),BLACK,a.METAL,shape=0,solid=True,shadow=True)
    ship.box("Freeboard",(0,-1.9,0),(25.7,6.2,98),TEAL,a.METAL,solid=True,shadow=True)
    ship.box("Promenade deck",(0,1.58,0),(26.9,.8,96),IVORY,a.METAL,solid=True)
    for dx in (-7,7):
        for i in range(4):
            for yy in range(1+(i%2)):
                ship.box("Laden container",(dx,4.7+yy*5.3,-29+i*13),(11.2,5.3,11.4),
                         (TERRA,SKY,TEAL,SUNNY)[(i+yy)%4],a.METAL,shadow=True)
    ship.box("Bridgehouse",(0,8,34),(21,12,16),IVORY,a.METAL,solid=True,shadow=True)
    ship.box("Pilothouse glass",(0,11.8,34),(21.3,2.55,16.3),SEA,a.METAL)
    ship.link("Funnel",(-6,14,36),(-6,20.5,36),4.5,TERRA,a.METAL,shadow=True)
    ship.link("VHF mast",(0,14,29),(0,25,29),.48,IRON)
    for n in range(12):
        x=480+(n%2)*96;z=460+n*144
        buoy=site(a,port,"Channel navigation buoy",x,z)
        color="A74B41" if n%2 else "578370"
        buoy.link("Buoy hull",(0,-7.25,0),(0,-4.8,0),2.2,color,a.METAL)
        buoy.link("Channel mark",(0,-4.8,0),(0,-2.4,0),.52,IVORY,a.METAL)
        buoy.box("Marine lamp",(0,-2.3,0),(.66,.58,.66),SUNNY,a.NEON)


def pleasure_pier(a,g):
    pier=site(a,g,"Galveston Island Historic Pleasure Pier",430,1450)
    pier.box("Ocean pier",(0,-.0,0),(248,2,80),"AD9171",a.WOOD,solid=True,shadow=True)
    for i in range(12):
        for z in (-35,35):
            x=-115+i*21
            pier.link("Saltwater piling",(x,-14,z),(x,-.8,z),2.35,"76644E",a.WOOD,solid=True)
    for z in (-39,39):
        pier.link("Pier guardrail",(-117,4.2,z),(120,4.2,z),.62,TEAL)
        for x in range(-115,121,17):
            pier.link("Rail stanchion",(x,1,z),(x,4.2,z),.42,IRON)
    for i in range(3):
        pier.box("Boardwalk threshold",(-125.2-i*1.5,.54-i*.3,0),(1.55,.34,24),IVORY,a.WOOD,solid=True)
    arch=site(a,g,"Pleasure Pier gateway",332,1450,90)
    for side in (-1,1):
        arch.box("Deco gate tower",(side*16,10.6,0),(3.6,19,3.2),TEAL,a.METAL,solid=True,shadow=True)
        arch.box("Beacon",(side*16,20.8,0),(2,1.7,2),SUNNY,a.NEON)
    arch.sign("P L E A S U R E    P I E R",(0,17,0),(34,4.5,1.5),TERRA,IVORY,7)
    c=interior(a,site(a,g,"Pelican Palace • former casino",405,1450,90),63,68,17,STUCCO[3],
               "P E L I C A N    P A L A C E",gap=17,level=1)
    # The curved-line boardwalk canopy and brass vestibule identify the hotel at street level.
    for dx in (-10.1,10.1):
        c.box("Vestibule pier",(dx,6.8,-34.8),(2.2,11.6,2.1),IVORY,a.CONCRETE,solid=True,shadow=True)
        for stripe in (-.55,.55):
            c.box("Fluted brass trim",(dx+stripe,7,-36.0),(.19,10.9,.4),SUNNY,a.METAL)
    c.box("Hotel porch canopy",(0,12.1,-38.2),(32,1.65,10),TEAL,a.METAL,shadow=True)
    c.box("Copper canopy edge",(0,12.25,-43.28),(32.4,1.48,.47),SUNNY,a.METAL)
    c.box("Marquee enamel",(0,12.3,-43.58),(28,1.62,.33),IRON,a.METAL)
    c.sign("P E L I C A N     H O T E L",(0,12.3,-43.83),(26.6,1.2,.2),IRON,IVORY,7)
    for i in range(11):
        c.box("Marquee bulb",(-14+i*2.8,11.30,-42.82),(.31,.36,.31),"FFE3A9",a.NEON,shape=0)
    for sign in (-1,1):
        for n in range(3):
            c.box("Stepped parapet fin",(sign*(6.8+n*2.2),18.5-n*.8,-32.8),
                  (1.2,6.9-n*.95,2.6),IVORY,a.CONCRETE,shadow=True)
    c.box("Sun crest",(0,20.7,-33.2),(9.3,5.7,2.7),TERRA,a.METAL,shape=0,shadow=True)
    for q in (-3,-1.5,0,1.5,3):
        c.box("Crest reed",(q,22.6,-34.2),(.39,4.3-abs(q)*.75,.65),SUNNY,a.METAL)
    for zz in (-15,4):
        c.link("Chandelier drop",(0,17.1,zz),(0,13.7,zz),.26,SUNNY)
        lamp=c.box("Opaline foyer light",(0,13.35,zz),(3.4,1.35,3.4),"FFE1A0",a.NEON,shape=0)
        _,props=a.make(lamp,"PointLight","Foyer light")
        a.prop(props,"float","Brightness",1.35);a.prop(props,"float","Range",22)
        a.prop(props,"bool","Shadows","false");a.rgb(props,"Color","FFDFAD")
    c.box("Hotel lobby runner",(0,1.035,-4),(13,.06,55),TERRA)
    # The closed venue has been cleared of games; the old hotel lobby remains.
    c.box("Hotel reception counter",(23,3.8,-4),(6,5.6,16),TEAL,a.WOOD,solid=True)
    c.box("Reception brass rail",(23,6.75,-4),(6.5,.42,16.6),SUNNY,a.METAL)
    c.sign("R E C E P T I O N",(23,5,-12.2),(5.8,1.3,.3),TEAL,IVORY)
    c.box("Concierge key rack",(29.6,8.7,-3),(.6,5.2,13),IVORY,a.WOOD)
    for n in range(4):
        c.box("Key hook",(29.12,8.55,-7+n*2.65),(.42,.45,.45),SUNNY,a.METAL)
    for zz in (-16,-1):
        c.box("Luggage trolley base",(-24,2.05,zz),(4.9,.7,6.4),TERRA,a.WOOD,solid=True)
        for ux in (-1,1):
            c.link("Trolley rail",(-24+ux*2,2.35,zz),(-24+ux*2,7.05,zz),.27,SUNNY)
            for uz in (-1,1):
                c.box("Trolley caster",(-24+ux*1.9,1.5,zz+uz*2.3),(.46,.75,.75),IRON,shape=0)
        c.link("Trolley handle",(-26,7.05,zz),(-22,7.05,zz),.27,SUNNY)
        c.box("Vintage suitcase",(-24,3.05,zz),(3.8,1.4,2.7),BRICK[1],a.WOOD)
    for side in (-1,1):
        c.box("Lit ceiling cove",(side*27,15.8,1),(.55,.4,55),SUNNY,a.NEON)
    # Interior partition, split for the actual passage, with a safe interaction bay at the back.
    for u,span in ((-25,10),(10,39)):
        c.box("Vault partition",(u,7.5,13),(span,13,1.4),STUCCO[1],a.CONCRETE,solid=True)
    c.box("Vault nameplate",(-13.3,12.4,12.1),(9.6,1.3,.34),SUNNY,a.METAL)
    c.box("Minted tile",(-13,1.045,23),(14,.08,14),TEAL)
    c.box("Vault safe",(-21,4.1,26),(6.7,6.1,5.6),IRON,a.METAL,solid=True)
    c.box("Roof marquee",(0,20.3,2),(49,4.5,19),TEAL,a.METAL,shadow=True)
    for q in (-15,-7,0,7,15):
        c.box("Marquee ribs",(q,22.4,2),(.55,3.3,14),IVORY,a.METAL)
    # The carousel uses a decorated drum, brass poles and wooden seahorses.
    car=site(a,g,"Gulf carousel",475,1458)
    car.link("Painted platform",(0,1,0),(0,2.1,0),29,IVORY,a.WOOD,solid=True)
    car.link("Organ drum",(0,2.1,0),(0,14.3,0),6.5,TERRA,a.WOOD,solid=True)
    for i in range(10):
        u=2*pi*i/10;x=11*cos(u);z=11*sin(u)
        car.link("Carousel pole",(x,2.1,z),(x,14,z),.39,SUNNY)
        car.box("Carved mount",(x,5.5,z),(2.4,2.2,4.1),[SKY,TERRA,IVORY][i%3],shape=0)
        car.box("Carved head",(x,6.7,z-1.4),(1.15,2,1.36),IVORY,shape=0)
    car.link("Canopy",(0,14.1,0),(0,15.6,0),30.5,TERRA,a.METAL,shadow=True)
    car.link("Crown",(0,15.6,0),(0,18.2,0),13,IVORY,a.METAL)
    wheel=site(a,g,"Pleasure Pier observation wheel",524,1449,26)
    for v in (-6,6):
        for u in (-12,12):wheel.link("Wheel trestle",(u,1.3,v),(0,25,v*.5),1.35,TEAL,shadow=True)
        for i in range(16):
            t,b=2*pi*i/16,2*pi*(i+1)/16
            p=(20*cos(t),25+20*sin(t),v*.38);q=(20*cos(b),25+20*sin(b),v*.38)
            wheel.link("Vermilion rim",p,q,.78,TERRA)
            if i%2==0:wheel.link("Cable spoke",(0,25,v*.38),p,.28,IVORY)
            if i%2==0 and v>0:
                wheel.box("Gondola",(p[0],p[1]-2,0),(3.2,2.6,4.2),[SUNNY,SKY,IVORY,TERRA][i//2%4],a.METAL)
                wheel.box("Shade",(p[0],p[1]-.4,0),(3.5,.42,4.4),IVORY,a.METAL)
    wheel.link("Wheel axle",(0,25,-4),(0,25,4),3.2,SUNNY)
    covered_stall(a,pier,23,-27,14,TERRA);covered_stall(a,pier,45,-27,14,TEAL)


def oil_platform(a,g,x,z,number):
    s=site(a,g,f"Gulf offshore platform {number}",x,z)
    for dx in (-24,24):
        for dz in (-18,18):
            s.link("Steel jacket",(dx*1.13,-22,dz*1.13),(dx,16,dz),2.6,SUNNY,a.METAL,solid=True)
        s.link("Jacket bracing",(dx,-7,-18),(dx,14,18),1.12,TERRA)
        s.link("Jacket bracing",(dx,14,-18),(dx,-7,18),1.12,TERRA)
    s.box("Production deck",(0,14.8,0),(72,2.4,52),"988A73",a.METAL,solid=True,shadow=True)
    for u in (-1,1):
        s.link("Pipe rack",(-29,18,23*u),(29,18,23*u),.64,SUNNY)
    for dx,dz,w,d,h,color in ((-16,6,22,17,10,IVORY),(13,-13,14,12,9,TERRA),(-19,-11,16,10,8,SKY)):
        s.box("Platform module",(dx,16+h/2,dz),(w,h,d),color,a.METAL,solid=True,shadow=True)
        s.box("Ribbon glazing",(dx,16+h*.65,dz-d/2-.1),(w-2,2.2,.23),IRON,a.METAL)
    for ux in (-1,1):
        for uz in (-1,1):s.link("Derrick chord",(8+ux*8,16,3+uz*7),(8+ux*2,51,3+uz*2),1.02,IVORY)
    for j in range(5):
        y=20+j*6.3;r=7-j*1.08
        for u in (-1,1):
            s.link("Derrick lattice",(8-r,y,3+u*r),(8+r*.88,y+6,3+u*r*.88),.44,SUNNY)
            s.link("Derrick tie",(8-r,y,3+u*r),(8+r,y,3+u*r),.55,IVORY)
    s.link("Signal mast",(-26,16,20),(-26,44,20),.94,TERRA)
    s.box("Obstruction red",(-26,44.5,20),(.92,.92,.92),"FF7255",a.NEON)
    s.link("Boat landing",(-29,-3.3,23),(-5,-3.3,23),1.8,IRON,flat=4.7)


def airfield(a,g):
    s=site(a,g,"Scholes International Airport",-920,1120)
    s.box("Runway 18-36",(0,-.12,0),(64,.84,580),"575B5C",a.ASPHALT,solid=True)
    for n in range(15):
        s.box("Runway center stripe",(0,.325,-250+n*35),(.92,.025,16),IVORY)
    for n in (-1,1):
        for u in (-22,-15,-8,8,15,22):
            s.box("Threshold marking",(u,.33,n*270),(2.7,.025,20),IVORY)
        s.box("Edge marking",(n*30,.33,0),(.6,.025,580),IVORY)
        for k in range(17):
            s.box("Edge light",(n*32.6,.58,-275+34*k),(.56,.48,.56),"B6E3E9",a.NEON)
    s.box("Concrete apron",(69,-.06,-50),(79,.66,321),"A4A6A1",a.CONCRETE,solid=True)
    heli=site(a,g,"Scholes helipad",-816,952)
    heli.link("Concrete helipad",(0,-.3,0),(0,1,0),36,IRON,a.CONCRETE,solid=True)
    for dx in (-1,1):
        heli.box("Landing marking",(dx*4,1.03,0),(1.4,.035,15),IVORY)
    heli.box("Landing marking",(0,1.03,0),(8,.035,1.6),IVORY)
    for i in range(12):
        t,b=i*2*pi/12,(i+1)*2*pi/12
        heli.link("Safety ring",(14*cos(t),1.07,14*sin(t)),(14*cos(b),1.07,14*sin(b)),.28,SUNNY)
    terminal=interior(a,site(a,g,"Scholes passenger terminal",-814,1056,-90),64,46,15,STUCCO[0],
                      "S C H O L E S    F I E L D",gap=16)
    for j in (-17,16):terminal.box("Terminal bench",(j,2.1,4),(10,2,3.5),TEAL,a.METAL,solid=True)
    terminal.box("ATC stem",(-21,25,13),(10,24,10),STUCCO[0],a.CONCRETE,solid=True,shadow=True)
    terminal.box("Control room",(-21,39.3,13),(17,5.8,17),SEA,a.METAL,shadow=True)
    terminal.box("ATC roof",(-21,42.7,13),(18.2,.9,18.2),IRON,a.METAL)
    for zz in (1190,1320):
        hang=interior(a,site(a,g,"Flightline hangar",-816,zz,90),84,57,22,"9FA69E","GULF   AVIATION",gap=36)
        hang.box("Ridge ventilator",(0,24.6,0),(57,3.2,10),TEAL,a.METAL,shadow=True)
    for dz in (884,1372):
        sign=site(a,g,"Taxiway sign",-867,dz,180)
        sign.sign("A  →",(0,1.62,0),(5,2.3,.6),SUNNY,BLACK)

def build_galveston(a):
    g=a.model(a.city,"Galveston Island")
    create_streets(a,g)
    places(a,g)
    port_and_water(a,g)
    pleasure_pier(a,g)
    oil_platform(a,g,875,980,"A-12")
    oil_platform(a,g,1020,1800,"B-09")
    airfield(a,g)
    from gulf_neighborhoods import populate
    populate(a,g)
    from gulf_oldtown import garage_detail, old_frontages, town_centers, legacy_trails
    garage_detail(a,g)
    old_frontages(a,g)
    town_centers(a,g)
    legacy_trails(a,g)
