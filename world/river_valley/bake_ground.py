"""Bake the trial ground and its matching water mask from the valley plan."""
from pathlib import Path
import json
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

DIR = Path(__file__).resolve().parent
WORLD = DIR.parent
layout = json.loads((DIR / "layout.json").read_text(encoding="utf-8-sig"))
S = 3
W, H = 1080, 930
AXES = [np.array(layout["distance_scale"][axis]) for axis in ("x","y")]
BOUNDS = tuple(int(axis[-1,1]) for axis in AXES)
SIZE = tuple(n*S for n in BOUNDS)
rng = np.random.default_rng(485)

def smooth(points):
    keys = np.array([points[0], *points, points[-1]], dtype=float)
    result = []
    for a,b,c,d in zip(keys,keys[1:],keys[2:],keys[3:]):
        for t in np.arange(16)/16:
            result.append((2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3)/2)
    return np.array([*result, points[-1]])

def compact(p):
    a=np.asarray(p)
    return np.stack([np.interp(a[...,i], axis[:,0],axis[:,1]) for i,axis in enumerate(AXES)],axis=-1)

def points(p):
    return [tuple(row) for row in np.round(compact(p)*S).astype(int)]

def mask():
    return Image.new("L",SIZE)

def line(im,p,width,value=255):
    ImageDraw.Draw(im).line(points(p),fill=value,width=round(width*S),joint="curve")

def tile(file, span):
    art=Image.open(WORLD/file).convert("RGB").resize((span*S,span*S),Image.Resampling.LANCZOS)
    out=Image.new("RGB",SIZE)
    # Reflect adjoining samples so their edges share exactly the same texels.
    flipped=art.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    for row,y in enumerate(range(0,SIZE[1],art.height)):
        pair=(art,flipped) if row%2==0 else (art.transpose(Image.Transpose.FLIP_TOP_BOTTOM),flipped.transpose(Image.Transpose.FLIP_TOP_BOTTOM))
        for col,x in enumerate(range(0,SIZE[0],art.width)):out.paste(pair[col%2],(x,y))
    return out

def mottled(im, blur):
    signal=np.asarray(im.filter(ImageFilter.GaussianBlur(blur*S)),dtype=np.float32)/255
    # Vary only the edge so the main walking surface stays continuous.
    return Image.fromarray(np.clip((signal+(noise-.5)*2.3*signal*(1-signal))*255,0,255).astype('uint8'))

noise=np.asarray(Image.fromarray(rng.integers(0,256,(H//2,W//2),dtype='uint8')).resize(SIZE,Image.Resampling.BICUBIC),dtype=np.float32)/255
grass=tile("overhead/painted-grass.png",100)
earth=tile("overhead/painted-earth.png",73)
water=tile("overhead/painted-water.png",89)
sand=tile("painted/material-sand.png",96)
def market_stone():
    # Lay staggered courses with hand-cut corners, a sunlit lip and fine stone grain.
    rand=np.random.default_rng(838)
    width,height=420,198
    swatch=Image.new("RGB",(width,height),(173,148,115))
    brush=ImageDraw.Draw(swatch)
    y=0
    while y<height:
        h=min(int(rand.integers(8,13)),height-y)
        x=-int(rand.integers(5,20))
        while x<width:
            w=int(rand.integers(12,23))
            shade=rand.choice([(207,183,148),(210,182,143),(195,174,146),(219,194,158),(194,170,142),(209,188,159)])
            r,b=x+w-1,y+h-2
            brush.polygon([(x+2,y),(r-2,y),(r,y+1),(r-1,b),(x+1,b),(x,y+2)],fill=tuple(shade))
            brush.line([(x+2,y),(r-3,y)],fill=tuple(min(255,c+10) for c in shade))
            x+=w
        y+=h
    grain=rand.normal(0,3,(height,width,1))
    swatch=Image.fromarray(np.clip(np.asarray(swatch)+grain,0,255).astype("uint8"))
    surface=Image.new("RGB",SIZE)
    for y in range(0,SIZE[1],height):
        for x in range(0,SIZE[0],width):
            surface.paste(swatch,(x,y))
    return surface
paving=market_stone()
shore=smooth(layout["coast"])
river=smooth(layout["river"])
paths=mask()
for family,width in [('main',14),('minor',8)]:
    for road in layout[family]:line(paths,smooth(road),width)
road_samples=compact(np.concatenate([smooth(road) for road in layout['main']+layout['minor']]))
for name,x,y,width in layout['buildings']:
    if name in ['Home','Barn']:line(paths,[(x,y),(x,604),(141,604),(114,604)],8)
    elif name in ['Tea Farmhouse','Tea Processing Shed']:line(paths,[(x,y),(x,239),(902,239)],8)
    else:
        door=compact([x,y])
        landing=compact([x,y+8])
        ahead=road_samples[road_samples[:,1]>=landing[1]]
        nearest=ahead[np.argmin(np.linalg.norm(ahead-landing,axis=1))]
        # Keep the approach in front of the facade as it fans into the nearest lane.
        way=[door,landing]
        if np.linalg.norm(nearest-landing)<32:way.append(nearest)
        else:way.append(compact([x,y+15]))
        ImageDraw.Draw(paths).line([tuple(p) for p in np.rint(np.array(way)*S).astype(int)],fill=255,width=8*S,joint="curve")
# Light shifts in grass colour follow the pasture, glades and tea terraces.
for color,ellipses in [
    ((123,150,83),[(155,453,102,51),(131,594,85,62),(899,196,110,46)]),
    ((130,154,108),[(310,318,43,90),(291,577,44,89),(615,277,143,49)]),
    ((182,171,93),[(531,674,91,47),(786,439,74,65),(220,552,42,60)])]:
    meadow=mask()
    for x,y,rx,ry in ellipses:
        ImageDraw.Draw(meadow).ellipse(points([(x-rx,y-ry),(x+rx,y+ry)]),fill=94)
    grass.paste(color,(0,0),meadow.filter(ImageFilter.GaussianBlur(12*S)))
# Worn grass at the verge carries one road surface through every district.
verge=mottled(paths.filter(ImageFilter.MaxFilter(15)),3.1)
ground=Image.composite(Image.blend(grass,earth,.42),grass,verge)
ground.paste(earth,(0,0),mottled(paths,2.15))
street=mask()
for p in [[(463,345),(635,345)],[(795,568),(948,568)]]:
    line(street,p,8)
# Market forecourt, civic gardens and the gravel apron in front of the bandstand.
for polygon in [
    [(476,485),(494,471),(514,464),(549,464),(575,468),(605,467),(644,464),(661,472),(665,485),(655,493),(648,504),(656,517),(652,536),(636,542),(610,539),(592,535),(571,536),(549,543),(507,544),(492,535),(495,521),(489,511),(475,508)],
    [(464,327),(492,322),(599,322),(636,328),(644,340),(620,347),(477,348),(453,340)],
    [(797,550),(822,546),(933,546),(953,552),(948,570),(794,570)]]:
    ImageDraw.Draw(street).polygon(points(polygon),fill=240)
# The dirt shoulder shows between the last loose stones at each approach.
shoulder=street.filter(ImageFilter.MaxFilter(19))
ground.paste(earth,(0,0),mottled(shoulder,2.2))
distance=np.asarray(street.filter(ImageFilter.GaussianBlur(3.2*S)),dtype=np.float32)/255
chips=(noise-.5)*.75
coverage=np.clip((distance+chips-.23)*2.4,0,1)
ground.paste(paving,(0,0),Image.fromarray((coverage*255).astype('uint8')))
# Narrow darker courses mark the shop walks. Planted islands sit outside the
# through-route and leave the center line of each doorway clear.
inlay=mask()
for y,ends in [(481,(501,650)),(528,(506,646))]:
    line(inlay,[(ends[0],y),(ends[1],y)],1.3,100)
ground.paste(Image.blend(paving,Image.new("RGB",SIZE,(135,112,81)),.55),(0,0),inlay)
beds=ImageDraw.Draw(ground)
for x,y,rx,ry in [(489,494,6,2.7),(661,493,6,2.7),(578,468,11,3.0),(546,521,8,2.4),(626,522,7,2.4)]:
    for inset,color in [(0,"#947b57"),(.55,"#dbc398"),(1.15,"#675d38")]:
        bounds=points([(x-rx+inset,y-ry+inset),(x+rx-inset,y+ry-inset)])
        beds.rounded_rectangle(bounds,radius=max(1,round((ry-inset)*S)),fill=color)
paths=Image.fromarray(np.maximum(np.asarray(paths),np.asarray(street)))
festival=mask()
ImageDraw.Draw(festival).ellipse(points([(448,663),(523,695)]),fill=225)
ground.paste(earth,(0,0),mottled(festival,2.2))
paths=Image.fromarray(np.maximum(np.asarray(paths),np.asarray(festival)))
dry=mask(); ImageDraw.Draw(dry).polygon(points([[-40,-40],[W+40,-40],*reversed(shore)]),fill=255)
beach=mask();line(beach,shore,91)
dune=mottled(beach.filter(ImageFilter.MaxFilter(25)),7)
ground.paste(Image.blend(grass,sand,.54),(0,0),dune)
ground.paste(sand,(0,0),mottled(beach,6.0))
# A sandy trace of the harbor trail stays visible through the dunes.
shore_trail=Image.fromarray((np.asarray(beach,dtype=float)*np.asarray(mottled(paths,2.3))/255).astype("uint8"))
ground.paste(Image.blend(sand,earth,.26),(0,0),shore_trail)
wet=Image.eval(dry,lambda x:255-x);line(wet,river,25)
ImageDraw.Draw(wet).ellipse(points([(260,133),(304,167)]),fill=255)
for rad,color in [(6,(166,191,155)),(3,(131,180,165))]:
    edge=wet.filter(ImageFilter.MaxFilter(2*rad*S+1)).filter(ImageFilter.GaussianBlur(S))
    ground.paste(color,(0,0),Image.blend(mask(),edge,.57))
ground.paste(water,(0,0),mottled(wet,1))
edge=np.asarray(wet,dtype='int16')-np.asarray(wet.filter(ImageFilter.MinFilter(17)),dtype='int16')
ground.paste((175,218,203),(0,0),Image.fromarray((edge*.56).astype('uint8')).filter(ImageFilter.GaussianBlur(3)))
# Shallow sand bars and small broken wavelets follow the same bank used by walking.
coastal_water=Image.eval(dry,lambda v:255-v)
shallow=coastal_water.filter(ImageFilter.GaussianBlur(10*S))
depth=np.asarray(shallow,dtype=np.float32)/255
ocean=np.asarray(coastal_water,dtype=np.float32)/255
wash=np.clip(1.9*(1-depth),0,1)*ocean
water_glaze=Image.blend(water,Image.new('RGB',SIZE,(146,212,195)),.76)
ground.paste(water_glaze,(0,0),Image.fromarray((wash*220).astype('uint8')))
shore_px=compact(shore)*S
surf=Image.new("RGBA",SIZE)
surf_brush=ImageDraw.Draw(surf)
waves=np.random.default_rng(915)
for i in range(0,len(shore)-3,2):
    if waves.random()<.29 or 180<shore[i,0]<222:continue
    for offset in (0,3.8):
        if offset and waves.random()<.6:continue
        a,b=shore_px[i],shore_px[i+2]
        run=b-a
        normal=np.array([-run[1],run[0]])/max(np.linalg.norm(run),.1)
        crest=a+normal*(offset+waves.uniform(.15,1.1))*S
        arc=[tuple(crest+run*t+normal*np.sin(t*math.pi)*S*.5) for t in (0,.25,.55,.75)]
        surf_brush.line(arc,fill=(235,245,215,int(waves.integers(85,178))),width=max(1,S//2+1))
ground.paste(surf,(0,0),surf)
# Furrows belong to the ground, so the same beds read clearly at either zoom.
field=mask()
for j in range(7):
    for i in range(16):
        x,y=76+i*6,610+j*4
        ImageDraw.Draw(field).rounded_rectangle(points([(x,y),(x+4.8,y+2.8)]),radius=S,fill=255)
ground.paste(Image.blend(earth,Image.new('RGB',SIZE,'#805936'),.58),(0,0),mottled(field,.55))
# The mountain ridgeline and coastal water mark the edge of playable ground.
ridge=[(x,79+9*math.sin(x/40)+4*math.sin(x/17)) for x in range(-12,W+24,12)]
cliffs=mask();ImageDraw.Draw(cliffs).polygon(points([[-20,-20],[W+20,-20],*reversed(ridge)]),fill=255)
ridge_art=tile("overhead/painted-earth.png",120)
ridge_art=Image.blend(ridge_art,Image.new('RGB',SIZE,'#617866'),.72)
ground.paste(ridge_art,(0,0),cliffs)
ridge_draw=ImageDraw.Draw(ground)
for x in range(-55,W+70,62):
    y=62+10*math.sin(x*.021);h=int(rng.integers(50,93))
    ridge_draw.polygon(points([(x-69,y),(x,y-h),(x+72,y)]),fill='#93a393')
    ridge_draw.polygon(points([(x,y-h),(x+72,y),(x+16,y-7),(x+6,y-h*.48)]),fill='#72877b')
    ridge_draw.polygon(points([(x-18,y-h*.73),(x,y-h),(x+18,y-h*.74),(x+4,y-h*.82),(x-8,y-h*.77)]),fill='#dfdec8')
# Low wildflowers in meadow patches and stones along the river margin remain walkable.
garden=Image.open(WORLD/'overhead/painted-garden.png').convert('RGBA')
rects=json.loads((WORLD/'overhead/painted-garden-regions.json').read_text())
def plant(i):
    x,y,w,h=rects[i]
    return garden.crop((x,y,x+w,y+h))
plants=[plant(2),plant(4)]
tiles={}
clear_paths=paths.resize(BOUNDS,Image.Resampling.BILINEAR)
shore_mask=wet.resize(BOUNDS,Image.Resampling.BILINEAR)
sand_mask=beach.resize(BOUNDS,Image.Resampling.BILINEAR)
cliff_mask=cliffs.resize(BOUNDS,Image.Resampling.BILINEAR)
def free(x,y):
    if not (8<x<W-8 and 84<y<H-8):return False
    pt=tuple(compact([x,y]).astype(int))
    if sand_mask.getpixel(pt)>70:return False
    if clear_paths.getpixel(pt)>18 or shore_mask.getpixel(pt)>8 or cliff_mask.getpixel(pt)>8:return False
    if 70<x<183 and 593<y<648 or ((x-384)/53)**2+((y-806)/34)**2<1:return False
    return all(abs(x-bx)>width*.7 or y<by-width*1.25 or y>by+15 for _,bx,by,width in layout['buildings'])
def plant_at(i,x,y,w,flip):
    key=i,w,flip
    if key not in tiles:
        src=plants[i]
        tile=src.resize((w*S,max(1,round(w*S*src.height/src.width))),Image.Resampling.LANCZOS)
        tiles[key]=tile.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if flip else tile
    tile=tiles[key]
    x,y=compact([x,y])
    ground.paste(tile,(int(x*S-tile.width/2),int(y*S-tile.height*.94)),tile)
def scatter(cx,cy,n,stony,spread):
    for _ in range(n):
        x=int(cx+rng.normal(0,spread));y=int(cy+rng.normal(0,spread*.63))
        if free(x,y):plant_at(1 if stony else 0,x,y,int(rng.integers(4,9)),rng.random()<.5)
for _ in range(340):
    x=int(rng.integers(12,W-12));y=int(rng.integers(92,828))
    scatter(x,y,int(rng.integers(3,9)),rng.random()<(.68 if y<210 else .24),9)
for p in river[::6]:
    for side in [-1,1]:scatter(p[0]+side*rng.uniform(17,24),p[1],4,True,4.2)
ground.save(DIR/'ground.webp',quality=87,method=4)
barrier=np.maximum(np.asarray(wet.resize(BOUNDS,Image.Resampling.NEAREST)),np.asarray(cliffs.resize(BOUNDS,Image.Resampling.NEAREST)))
Image.fromarray(barrier).save(DIR/'barriers.png')
