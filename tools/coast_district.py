"""Native road surfaces and art for the Sierra Brava / Cabo Cobre coastal loop."""
from math import atan2, cos, degrees, hypot, pi, sin
from random import Random
import coast_road as survey


def dot(a, b):
    return sum(i*j for i,j in zip(a,b))


def wedge_triangle(a, parent, points, name, color, material, depth):
    # Divide an arbitrary 3D triangle at the altitude to its longest edge. The
    # broad triangular side of each native WedgePart is the physical road top.
    p,q,r=points
    p,q,r=max(((p,q,r),(q,r,p),(r,p,q)),key=lambda t:a.norm(a.sub(t[1],t[0])))
    edge=a.unit(a.sub(q,p))
    foot=a.plus(p,a.mul(edge,dot(a.sub(r,p),edge)))
    rise=a.sub(r,foot)
    for end in (p,q):
        run=a.sub(end,foot)
        if a.norm(run)<.015 or a.norm(rise)<.015: continue
        yaxis=a.unit(rise);zaxis=a.mul(a.unit(run),-1)
        xaxis=a.cross(yaxis,zaxis)
        up=xaxis if xaxis[1]>0 else a.mul(xaxis,-1)
        middle=a.plus(a.mul(a.plus(r,end),.5),a.mul(up,-depth/2))
        a.part(parent,name,middle,(depth,a.norm(rise),a.norm(run)),color,material,
               axes=(xaxis,yaxis,zaxis),kind="WedgePart",solid=True)


def surface_quad(a, parent, corners, name, color, material, thickness=1):
    p,q,r,s=corners
    wedge_triangle(a,parent,(p,q,r),name,color,material,thickness)
    wedge_triangle(a,parent,(p,r,s),name,color,material,thickness)


def road_ribbon(a,group,name,first,last,width,thick,color,material):
    length=a.norm(a.sub(last,first)); ahead=a.unit(a.sub(last,first))
    right=a.unit(a.cross(a.Y,ahead)); up=a.cross(ahead,right)
    a.part(group,name,a.mul(a.plus(first,last),.5),(width,thick,length),color,material,
           axes=(right,up,ahead))


def point_y(x,z,corners):
    # Barycentric interpolation on the same two faces used by the collision deck.
    for p,q,r in ((corners[0],corners[1],corners[2]),(corners[0],corners[2],corners[3])):
        den=(q[2]-r[2])*(p[0]-r[0])+(r[0]-q[0])*(p[2]-r[2])
        u=((q[2]-r[2])*(x-r[0])+(r[0]-q[0])*(z-r[2]))/den
        v=((r[2]-p[2])*(x-r[0])+(p[0]-r[0])*(z-r[2]))/den
        if min(u,v,1-u-v)>=-.0001:
            return u*p[1]+v*q[1]+(1-u-v)*r[1]
    raise ValueError(f"Paint outside roadway at {x},{z}")


def build_highway(a,group):
    deck=a.model(group,"Sierra asphalt");markings=a.model(group,"Paint and reflectors")
    banks=a.model(group,"Cut and fill")
    start=survey.SAMPLES.index((-264,0,0));end=survey.SAMPLES.index((240,-264,0))
    half=survey.WIDTH/2
    for i in range(start,end):
        left=survey.offset(i,-half);right=survey.offset(i,half)
        left2=survey.offset(i+1,-half);right2=survey.offset(i+1,half)
        corners=(left,right,right2,left2)
        surface_quad(a,deck,corners,"Carriageway", "444B50", a.ASPHALT,1.15)
        for sign in (-1,1):
            rim=survey.offset(i,sign*half,-.045);next_rim=survey.offset(i+1,sign*half,-.045)
            radius=36+min(30,survey.SAMPLES[i][2]*.7)
            radius2=36+min(30,survey.SAMPLES[i+1][2]*.7)
            toe=survey.offset(i,sign*radius); toe=(toe[0],-1.65,toe[2])
            toe2=survey.offset(i+1,sign*radius2);toe2=(toe2[0],-1.65,toe2[2])
            surface_quad(a,banks,(rim,next_rim,toe2,toe),"Road embankment",
                         "B19A71" if i<68 else "A8A079", a.SAND, .8)
            # A narrow solid white line picks out the route after sunset.
            p=survey.offset(i,sign*(half-1.65),.07);q=survey.offset(i+1,sign*(half-1.65),.07)
            road_ribbon(a,markings,"Fog line",p,q,.34,.025,"DAD8C1",a.SMOOTH)
        # Map road paint to the actual triangular grade where the road sweeps.
        p=survey.offset(i,0);q=survey.offset(i+1,0)
        dash=[]
        for t in (.27,.52,.77):
            v=a.plus(p,a.mul(a.sub(q,p),t)); dash.append((v[0],point_y(v[0],v[2],corners)+.041,v[2]))
        for e,f in zip(dash,dash[1:]):
            road_ribbon(a,markings,"Ochre dash",e,f,.48,.018,"E1AD57",a.SMOOTH)
        if i%4==1:
            for side in (-1,1):
                x,y,z=survey.offset(i,side*(half+2))
                a.part(markings,"Granite bollard",(x,y+.72,z),(.72,2.65,.72),"CDC5AC",a.CONCRETE)
                a.part(markings,"Amber reflector",(x,y+1.8,z),(.78,.38,.78),"E39442",a.NEON)
        # Steel-backed rails on the most exposed outer bends.
        if 24<=i<=47 or 72<=i<=80:
            edge=1 if i<=47 else -1
            p=survey.offset(i,edge*(half+1.8),1.45)
            q=survey.offset(i+1,edge*(half+1.8),1.45)
            road_ribbon(a,markings,"Guardrail",p,q,.37,.78,"ADB2A0",a.METAL)
            a.part(markings,"Guard post",(p[0],p[1]-.78,p[2]),(.53,2,.53),"796C57",a.WOOD)


def landmark_site(a,group,name,control,side,level=0,across=False):
    i=survey.SAMPLES.index(control)
    x,y,z=survey.offset(i,side,level)
    rx,rz=survey.right_at(i)
    vx,vz=(rz,-rx) if across else ((rx,rz) if side>=0 else (-rx,-rz))
    s=a.Site(name,x,z,degrees(atan2(vx,vz)),group);s.origin=(x,y,z)
    return s


def plinth(a,s,w,d):
    y=s.origin[1]
    s.box("Foundation terrace",(0,-(y+2)/2,0),(w,y+2,d),"AB9071",a.CONCRETE,solid=True,shadow=True)
    s.box("Paving rim",(0,-.12,0),(w+.5,.25,d+.5),"D6BE96",a.CONCRETE,solid=True)


def build_viaduct(a,group):
    s=landmark_site(a,group,"Arcos del Agua",(-555,105,9),0,across=True)
    # A retired three-span aqueduct crosses the first climb. The central arch has
    # at least fifteen studs of clear headroom over the entire riding corridor.
    for side in (-1,1):
        for x in (34,102):
            s.box("Travertine pier",(side*x,0,0),(6.8,30,9),"B99875",a.CONCRETE,solid=True,shadow=True)
            s.box("Pier capital",(side*x,5.5,0),(8.8,2.2,10.4),"E2C69B",a.CONCRETE,shadow=True)
    for center in (-68,0,68):
        for n in range(13):
            theta0=pi*n/13;theta1=pi*(n+1)/13
            p=(center+34*cos(theta0),5.2+21*sin(theta0),0)
            q=(center+34*cos(theta1),5.2+21*sin(theta1),0)
            p3=s.at(p);q3=s.at(q)
            road_ribbon(a,s.group,"Limestone voussoir",p3,q3,7.9,3.2,
                        "D9B88B" if n%2 else "CFAC81",a.CONCRETE)
            # The short strips join with a continuous parapet overhead.
            midx=(p[0]+q[0])/2; arch=(p[1]+q[1])/2
            if arch < 25.1:
                s.box("Spandrel",(midx,(arch+27.3)/2,0),
                      (abs(p[0]-q[0])+.15,27.3-arch,6.4),"BFA180",a.CONCRETE,shadow=True)
    s.box("Crown cornice",(0,28.1,0),(213,2,9.4),"F0D2A0",a.CONCRETE,solid=True,shadow=True)
    s.box("Brick water channel",(0,30.05,0),(212,2.1,6.9),"A7684C",a.BRICK,shadow=True)
    sign=landmark_site(a,group,"Sierra park gate",(-445,34,3),32)
    sign.box("Gatepost",(0,3.6,0),(1.2,7,1.2),a.INK,a.METAL,solid=True)
    sign.sign("RUTA  7   /   SIERRA BRAVA",(0,6.2,0),(20,3.3,.48),a.JADE,a.CREAM)


def build_lookout(a,group):
    s=landmark_site(a,group,"Mirador de Cobre",(-1095,-352,52),70,-4)
    plinth(a,s,64,42)
    pullout(a,s,(-1095,-352,52),70,21,24)
    s.box("Open café",(3.5,5.65,4),(34,11.2,18),"C8A383",a.CONCRETE,solid=True,shadow=True)
    s.box("Sea glass panorama",(3.5,5.8,-5.25),(31,7.2,.5),a.AZURE,a.METAL,sheen=.16)
    for x in (-8,1,10,18):
        s.box("Window mullion",(x,5.9,-5.65),(.46,7.6,.48),a.INK,a.METAL)
    s.box("Cantilever shelter",(3.5,12.2,.5),(48,1.5,31),a.CREAM,a.CONCRETE,shadow=True)
    for x in (-16,24):
        s.link("Canopy pilotis",(x,.4,-13),(x,11.8,-11),.8,a.BRASS)
    s.sign("M I R A D O R",(3.5,10.45,-5.55),(30.5,2.4,.45),a.CORAL,a.CREAM)
    for x in (-20,20):
        for z in (-12,12):
            s.box("Picnic bench",(x,1.55,z),(6.7,.55,1.9),a.BRASS,a.WOOD,shadow=True)
    s.box("Observation blade",(-23,12.5,2),(5.3,25,4.3),"BC523D",a.CONCRETE,solid=True,shadow=True)
    s.sign("7",(-23,20.6,-.28),(4.7,6.3,.5),a.CORAL,a.SALT,11)
    for z in (-19.5,19.5):
        s.link("Viewing rail",(-30,2.85,z),(30,2.85,z),.34,a.JADE)
        for x in (-29,-13,2,17,29):
            s.link("Rail upright",(x,.1,z),(x,2.8,z),.3,a.JADE)


def build_quarry(a,group):
    s=landmark_site(a,group,"Cantera Colorada",(-752,-615,29),83,-4)
    for i in range(5):
        # Benches step up as they recede from the road, with a distinct red seam.
        s.box("Cut sandstone",(i*2.9,-4.7+i*3.2,8+i*8),
              (87-i*9,11+i*4.1,23),"AF795B" if i%2 else "CB966D",a.SLATE,solid=True,shadow=True)
        s.box("Mineral seam",(i*2.9,1.15+i*5.24,8+i*8),(86-i*9,.67,23.2),
              "E0B684",a.SLATE)
    plinth(a,s,63,25)
    pullout(a,s,(-752,-615,29),83,12.5,23)
    for x in (-16,17):
        s.link("Conveyor support",(x,.1,0),(x,8+x*.20,0),1,a.INK)
        s.link("Trestle brace",(x-4,.2,0),(x,7+x*.20,0),.62,a.INK)
    s.link("Transfer conveyor",(-24,3.2,0),(25,14.4,0),2.1,a.BRASS,flat=3.4)
    s.sign("C A N T E R A   /   04",(0,5.3,-12.9),(27,4.4,1),a.INK,a.CREAM)
    s.box("Loading tower",(24,8.3,0),(8.2,16.5,8.2),a.CORAL,a.METAL,shadow=True)
    s.box("Loading hood",(24,17.1,0),(9.8,1.5,9.8),a.INK,a.METAL)
    for i in range(6):
        s.box("Tower stair rung",(24,3+i*2.15,-4.36),(3.8,.2,.33),a.BRASS,a.METAL)


def build_windfarm(a,group):
    s=landmark_site(a,group,"Parque Eólico Sierra",(-568,-854,19),105,-3)
    for k,(x,z,h,phase) in enumerate(((-56,32,52,.32),(0,3,61,1.02),(57,44,48,.62))):
        s.box("Turbine base",(x,-6,z),(12,13,12),"BCA88C",a.CONCRETE,solid=True)
        s.link("Lower tower",(x,.5,z),(x,h*.55,z),3.2,a.SALT,a.METAL,shadow=True)
        s.link("Upper tower",(x,h*.55,z),(x,h,z),2.2,a.SALT,a.METAL,shadow=True)
        s.box("Nacelle",(x,h,z-.4),(3.8,3,6.8),a.CREAM,a.METAL)
        support=s.group
        s.group=a.model(support,"Turbine rotor")
        hub=s.box("Spinner",(x,h,z-4),(2.8,2.8,2.9),a.CREAM,a.METAL,shape=0)
        a.prop(s.group.find("Properties"),"Ref","PrimaryPart",hub.get("referent"))
        for n in range(3):
            arc=phase+2*pi*n/3
            ca,sa=cos(arc),sin(arc)
            mid=(x+ca*h*.22,h+sa*h*.22,z-4.5)
            tip=(x+ca*h*.39-sa*1.7,h+sa*h*.39+ca*1.7,z-4.8)
            s.link("Rotor blade",(x,h,z-4),mid,1.25,a.SALT,flat=2.0)
            s.link("Blade tip",mid,tip,.65,a.CREAM,flat=1.25)
        s.group=support


def build_cape(a,group):
    s=landmark_site(a,group,"Faro del Cobre",(200,-805,0),-79,4)
    plinth(a,s,50,41)
    pullout(a,s,(200,-805,0),-79,20.5,21)
    for bottom,top,size,color in ((0,3,18,"A2947D"),(3,17,12,a.CREAM),(17,24,10.7,a.CORAL),
                                   (24,33,10,a.CREAM),(33,39,8.5,a.CORAL),(39,40.2,12,a.INK)):
        s.link("Lighthouse drum",(-6,bottom,2),(-6,top,2),size,color,a.CONCRETE,shadow=True)
    s.link("Lantern room",(-6,40.25,2),(-6,45.6,2),7.2,"FFCF88",a.NEON)
    for n in range(8):
        x=-6+3.7*cos(n*pi/4);z=2+3.7*sin(n*pi/4)
        s.link("Lantern glazing bar",(x,40,z),(x,46,z),.33,a.INK)
    s.link("Copper cap",(-6,45.6,2),(-6,47.1,2),10,a.JADE)
    s.link("Finial",(-6,46.7,2),(-6,50.8,2),.45,a.BRASS)
    s.box("Keeper cottage",(12,3.35,5),(15,6.7,12),a.CREAM,a.CONCRETE,solid=True,shadow=True)
    s.box("Terracotta roof",(12,7.1,5),(16.5,.88,13.9),a.CORAL,a.CONCRETE,shadow=True)
    s.sign("FARO  DEL  COBRE",(8,4.4,-17),(18.5,3,.5),a.JADE,a.CREAM,7)
    for x in (2,14):
        s.box("Enamel signpost",(x,2.1,-16.8),(.4,4.8,.4),a.INK,a.METAL)
    b=a.model(group,"Cobre waterfront")
    a.part(b,"Coastal sandstrip",(322,-5.8,-691),(55,6,596),"D5B58C",a.SAND,solid=True)
    for x,z in ((327,-819),(319,-725),(337,-594),(348,-512)):
        a.part(b,"Weathered jetty",(x,-2.85,z),(36,3.1,5.5),"957858",a.WOOD,solid=True,shadow=True)
    for i in range(7):
        x,z=342+i*10,-821-i*3
        a.part(b,"Point rocks",(x,-4.4,z),(17,9+(i%3),15),"6B776F",a.SLATE,
               axes=a.yaw(i*21),shape=0,solid=True,shadow=True)
    for n in range(7):
        x=337+(n%3)*33;z=-891+n*46
        a.span(b,"Channel buoy",(x,-6.2,z),(x,-3.9,z),1.9,a.CORAL,a.METAL)
        a.span(b,"Buoy top",(x,-3.9,z),(x,-2.95,z),.55,a.CREAM,a.METAL)


def build_market(a,group):
    s=landmark_site(a,group,"Caleta Azul fish market",(135,-553,0),-62,.65)
    plinth(a,s,68,41)
    pullout(a,s,(135,-553,0),-62,20.5,27)
    for shop,(dx,dz,col) in enumerate(((-20,-2,a.JADE),(0,2,a.CORAL),(20,-2,a.BRASS))):
        s.box("Fishmonger's stall",(dx,2.7,dz),(15,5.4,14),a.CREAM,a.WOOD,solid=True,shadow=True)
        s.box("Open counter",(dx,3.4,dz-7.22),(12,2.7,.55),a.DARK,a.METAL)
        s.box("Counter shelf",(dx,2.45,dz-7.6),(13.7,.42,2.1),col,a.WOOD)
        for i in range(5):
            s.box("Striped awning",(dx+(i-2)*3.1,6.1,dz-1.7),(3.1,.85,15),
                  col if i%2==0 else a.CREAM,a.SMOOTH,shadow=True)
        for n in range(3):
            s.box("Wooden fish box",(dx+(n-1)*3.9,.74,dz-9.5),(3.3,1.55,2.65),"A77E59",a.WOOD)
    s.sign("C A L E T A    A Z U L",(0,10.7,7),(37,4.6,1.1),a.JADE,a.CREAM,7)
    for x in (-15,15):
        s.box("Pier sign post",(x,5.3,7),(1.16,10.6,1.16),a.BRASS,a.WOOD)

def ridge(a,group,rand,x,z,run,span,height,angle,terraced):
    # Two different crest heights avoid identical conical silhouettes. The
    # lower rock shoulders change slope at the strata instead of forming a dome.
    hill=a.Site("Talus and ridgeline",x,z,angle,group)
    outline=[(-1,-.10),(-.58,-.84),(.47,-1),(1,.03),(.66,.88),(-.50,.97)]
    bottom=[];middle=[]
    for xx,zz in outline:
        jitter=rand.uniform(.86,1.08)
        bottom.append(hill.at((xx*run*jitter,-2.1,zz*span*jitter)))
        middle.append(hill.at(((xx*.61+.03)*run,height*rand.uniform(.29,.52),(zz*.63-.03)*span)))
    crest=[hill.at((-.34*run,height*.87,-.08*span)),hill.at((.33*run,height,.06*span))]
    if terraced:
        for k in range(6):
            nxt=(k+1)%6
            surface_quad(a,hill.group,(bottom[k],bottom[nxt],middle[nxt],middle[k]),"Talus slope",
                         ("8F9071","9A9678","87896F")[k%3],a.GRASS,1.4)
    base=middle if terraced else bottom
    assign=(0,0,1,1,1,0)
    for k in range(6):
        nxt=(k+1)%6; l,r=crest[assign[k]],crest[assign[nxt]]
        color=("74816E","7E8A72","8B9176","87937B","798773","7B876F")[k]
        wedge_triangle(a,hill.group,(base[k],base[nxt],l),"Rock face",color,a.SLATE,1.3)
        if l!=r:
            wedge_triangle(a,hill.group,(base[nxt],r,l),"Rock face",color,a.SLATE,1.3)


def pullout(a,s,control,side,half_depth,half_opening):
    # Three points on the actual road edge connect to the front of the paved
    # landmark terrace. Visitors can ride to the building and rejoin either way.
    i=survey.SAMPLES.index(control)
    interior=[survey.offset(j,23 if side>0 else -23,-.015) for j in (i-1,i,i+1)]
    far=[s.at((u,.035,-half_depth-.1)) for u in (-half_opening,0,half_opening)]
    if a.norm(a.sub(interior[0],far[2]))<a.norm(a.sub(interior[0],far[0])):far.reverse()
    for k in range(2):
        surface_quad(a,s.group,(interior[k],interior[k+1],far[k+1],far[k]),
                     "Access apron","C1B297",a.CONCRETE,.65)
    for left,right in ((interior[0],far[0]),(far[2],interior[2])):
        basis1=(left[0],-1.8,left[2]);basis2=(right[0],-1.8,right[2])
        if min(left[1],right[1])>-.5:
            surface_quad(a,s.group,(left,right,basis2,basis1),"Apron retaining face","A18C73",a.CONCRETE,.4)


def vegetation_and_topography(a,group):
    hills=a.model(group,"Sierra Brava landscape");rand=Random(17860)
    a.part(hills,"Sierra bedrock",(-547,-9.82,-430),(1710,16,1460),"9D9E79",a.GRASS,solid=True)
    # Surveyed terrain envelopes form a skyline that changes around each bend.
    for idx,(x,z,run,span,height,azimuth) in enumerate((
        (-1340,70,221,95,76,72), (-1310,-280,258,102,135,96),
        (-1300,-650,246,95,103,62), (-1100,-1005,207,98,129,19),
        (-765,-1110,224,97,102,-8), (-386,-1101,220,91,94,3),
        (-57,-1071,153,76,64,16), (-615,-261,130,78,63,28),
        (-506,-410,151,76,80,-38), (-865,-293,78,46,28,19),
        (-390,-637,152,86,54,33), (-119,-529,75,52,30,20),
        (-1100,-619,97,69,67,-24), (-248,-432,112,84,86,-12),
        (-389,180,80,55,32,24),
    )):
        scale=min(1,(survey.clearance(x,z)-33)/(max(run,span)*1.11))
        if scale<.25:continue
        ridge(a,hills,rand,x,z,run*scale,span*scale,height,azimuth,idx%3!=0)
    for k in range(13):
        # Small groups of cypress silhouette the outside of bends; leave access to landmarks.
        index=5+k*8
        for n in range(3):
            side=1 if k%2 else -1
            x,y,z=survey.offset(index,side*(43+rand.random()*6))
            x+=rand.uniform(-5,5); z+=rand.uniform(-5,5)
            if survey.clearance(x,z)<30:continue
            h=rand.uniform(7,15)
            # Visible trunk extends into the fill even at elevated sections.
            a.part(hills,"Cypress trunk",(x,y*.42+1,z),(1.08,max(5,y*.92+3),1.08),"7E6950",a.WOOD)
            a.part(hills,"Cypress",(x,y*.68+h*.36,z),(h*.28,h,h*.32),
                   rand.choice(("526E5B","6A795E","5C7964")),a.GRASS,shape=0,shadow=True)
    orchard=a.Site("Huerta Brava",-927,-302,12,group)
    orchard.box("Orchard earth",(0,-.82,0),(94,1.8,62),"9C855F",a.SAND,solid=True)
    for i in range(4):
        orchard.box("Irrigation furrow",((i-1.5)*20,.14,0),(7.7,.25,53),"947E5E",a.SAND)
        for j in range(4):
            x,z=(i-1.5)*20,(j-1.5)*13
            orchard.link("Olive trunk",(x,.1,z),(x+.2,3.5,z),.8,"88705A",a.WOOD)
            orchard.box("Olive canopy",(x,5.4,z),(8.5,6.35,8),"8B9A74",a.GRASS,shape=0,shadow=True)
    # The eastern approaches have sand, pale coastal grasses and rock shelves
    # instead of the taller highland tree silhouettes.
    for i in range(21):
        x=rand.uniform(248,303);z=rand.uniform(-935,-355)
        if survey.clearance(x,z)<33: continue
        sz=rand.uniform(4.8,9.3)
        a.part(hills,"Coastal scrub",(x,-.3,z),(sz,sz*.47,sz*.72),"91A17F",a.GRASS,shape=0,
               axes=a.yaw(rand.randint(-60,60)),shadow=True)


def build_district(a):
    group=a.model(a.city,"Sierra Brava and Cabo Cobre")
    vegetation_and_topography(a,group)
    build_highway(a,group)
    build_viaduct(a,group)
    build_lookout(a,group)
    build_quarry(a,group)
    build_windfarm(a,group)
    build_cape(a,group)
    build_market(a,group)
    for title,point,side,text in (
        ("Mirador trail marker",(-1017,-148,43),30,"MIRADOR   ↑"),
        ("Cabo trail marker",(-230,-795,8),30,"CABO COBRE   ↑"),
        ("Coastal trail marker",(221,-375,0),-30,"MALECÓN   ↑"),
    ):
        s=landmark_site(a,group,title,point,side,across=True)
        s.box("Signpost",(0,2.65,0),(.48,6,.48),a.INK,a.METAL)
        s.sign(text,(0,5.1,0),(10.5,2.45,.35),a.JADE,a.CREAM)
