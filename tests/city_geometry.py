"""Ray-test the shipped Roblox colliders, including every joint of the graded route."""
from collections import defaultdict
from math import ceil, floor, hypot, sqrt
from pathlib import Path
import sys
import unittest
import xml.etree.ElementTree as ET

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
import coast_road as survey
from coast_district import point_y


class Collider:
    def __init__(self,node):
        p=node.find('Properties')
        self.name=p.findtext("string[@name='Name']")
        cf=p.find('CoordinateFrame')
        self.center=[float(cf.findtext(k)) for k in 'XYZ']
        self.axes=[[float(cf.findtext(f'R{i}{j}')) for i in range(3)] for j in range(3)]
        self.radius=[float(p.find('Vector3').findtext(k))/2 for k in 'XYZ']
        self.shape='wedge' if node.get('class')=='WedgePart' else p.findtext("token[@name='shape']",'1')
        self.bbox=[sum(abs(axis[k])*r for axis,r in zip(self.axes,self.radius)) for k in range(3)]

    def vertical(self,x,z):
        """Interval of global heights inside this oriented primitive at X,Z."""
        dx,dz=x-self.center[0],z-self.center[2]
        if abs(dx)>self.bbox[0]+.002 or abs(dz)>self.bbox[2]+.002:return None
        # Normalized local position as a function of height above center.
        g=[(d[0]*dx+d[2]*dz)/r for d,r in zip(self.axes,self.radius)]
        h=[d[1]/r for d,r in zip(self.axes,self.radius)]
        low,high=-100000,100000
        inequalities=[(g[i]*side,h[i]*side,1) for i in range(3) for side in (-1,1)]
        if self.shape=='wedge':inequalities.append((g[1]-g[2],h[1]-h[2],0))
        for intercept,slope,limit in inequalities:
            limit+=.00045
            if abs(slope)<1e-10:
                if intercept>limit:return None
            elif slope<0:low=max(low,(limit-intercept)/slope)
            else: high=min(high,(limit-intercept)/slope)
        if self.shape in ('0','2'):
            axes=range(3) if self.shape=='0' else (1,2)
            a=sum(h[i]*h[i] for i in axes)
            b=sum(2*h[i]*g[i] for i in axes)
            c=sum(g[i]*g[i] for i in axes)-1
            if a<1e-10:
                if c>0:return None
            else:
                disc=b*b-4*a*c
                if disc<0:return None
                low=max(low,(-b-sqrt(disc))/(2*a));high=min(high,(-b+sqrt(disc))/(2*a))
        if low>high:return None
        return low+self.center[1],high+self.center[1]


class GeometryTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.cells=defaultdict(list);cls.count=0
        root=ET.parse(ROOT/'world/City.rbxmx')
        for node in root.iter('Item'):
            cls_name=node.get('class')
            if cls_name not in ('Part','WedgePart'):continue
            cls.count+=1
            if node.findtext("Properties/bool[@name='CanCollide']")!='true':continue
            c=Collider(node)
            for xx in range(floor((c.center[0]-c.bbox[0]-.01)/32),ceil((c.center[0]+c.bbox[0]+.01)/32)+1):
                for zz in range(floor((c.center[2]-c.bbox[2]-.01)/32),ceil((c.center[2]+c.bbox[2]+.01)/32)+1):
                    cls.cells[(xx,zz)].append(c)

    def check_lane(self,x,y,z,expected_name=None):
        hits=[]
        for c in self.cells[(floor(x/32),floor(z/32))]:
            interval=c.vertical(x,z)
            if interval is not None:hits.append((c.name,*interval))
        obstacles=[name for name,lo,hi in hits if lo<y+8 and hi>y+.22]
        self.assertFalse(obstacles,f'Headroom blocked at ({x:.2f}, {y:.2f}, {z:.2f}): {obstacles}')
        self.assertTrue(any(abs(hi-y)<.08 and (name==expected_name or not expected_name)
                            for name,_,hi in hits),f'Gap at ({x:.3f}, {y:.3f}, {z:.3f}): {hits}')

    def test_all_highway_joins_and_lanes(self):
        start=survey.SAMPLES.index((-264,0,0));end=survey.SAMPLES.index((240,-264,0))
        for i in range(start,end):
            corners=(survey.offset(i,-23),survey.offset(i,23),survey.offset(i+1,23),survey.offset(i+1,-23))
            for lateral in (-22.6,-11,0,11,22.6):
                a=survey.offset(i,lateral);b=survey.offset(i+1,lateral)
                # Both sides of every seam plus several positions inside each section.
                for t in (0,.007,.28,.58,.84,.993,1):
                    x=a[0]+(b[0]-a[0])*t; z=a[2]+(b[2]-a[2])*t
                    self.check_lane(x,point_y(x,z,corners),z,'Carriageway')

    def test_existing_grid_and_transitions(self):
        for lane in (-240,0,240):
            for lateral in (-22,0,22):
                for longitudinal in range(-263,264,8):
                    self.check_lane(lane+lateral,0,longitudinal)
                    self.check_lane(longitudinal,0,lane+lateral)
        for dx in (-21,0,21):
            for d in (-.08,0,.08):
                self.check_lane(-264+d,0,dx)
                self.check_lane(240+dx,0,-264+d)

    def test_landmark_pullouts_are_rideable(self):
        for control,side,depth,level in (
            ((-1095,-352,52),70,21,-4),((-752,-615,29),83,12.5,-4),
            ((200,-805,0),-79,20.5,4),((135,-553,0),-62,20.5,.65),
        ):
            i=survey.SAMPLES.index(control);sign=1 if side>0 else -1
            edge=survey.offset(i,sign*23,-.015)
            terrace=survey.offset(i,side-sign*(depth+.1),level+.035)
            for t in (.015,.22,.52,.78,.985):
                p=[a+(b-a)*t for a,b in zip(edge,terrace)]
                self.check_lane(*p,expected_name='Access apron')

    def test_survey_envelope(self):
        stretches=[(hypot(b[0]-a[0],b[1]-a[1]),b[2]-a[2]) for a,b in zip(survey.SAMPLES,survey.SAMPLES[1:])]
        self.assertGreater(sum(s[0] for s in stretches),3500)
        self.assertGreaterEqual(max(p[2] for p in survey.SAMPLES),50)
        self.assertLess(max(abs(dh)/length for length,dh in stretches),.10)
        self.assertTrue(set(survey.CONTROLS)<=set(survey.SAMPLES))


if __name__=='__main__':
    unittest.main()
