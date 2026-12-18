import xml.etree.ElementTree as ET,math,json
from PIL import Image,ImageDraw
def load(nm):
    r=ET.parse(nm+'.osm').getroot();N={n.get('id'):(float(n.get('lat')),float(n.get('lon'))) for n in r.findall('node')}
    W={w.get('id'):([x.get('ref') for x in w.findall('nd')],{x.get('k'):x.get('v') for x in w.findall('tag')}) for w in r.findall('way')}
    return N,W
def proj(N,ids):
    lat0=sum(N[i][0] for i in ids)/len(ids);lon0=sum(N[i][1] for i in ids)/len(ids);k=111320*math.cos(math.radians(lat0))
    return [((N[i][1]-lon0)*k,-(N[i][0]-lat0)*110950) for i in ids]
out={}
for nm,wid in [('lonato','75490872'),('genk','67660672'),('sarno','643206090'),('lemans','482284812')]:
    N,W=load(nm);ids=W[wid][0][:-1];out[nm]=proj(N,ids)
# PFi: unir los tramos "Sector n" por sus extremos
N,W=load('pfi');segs=[v[0] for k,v in W.items() if (v[1].get('name') or '').startswith('Sector')]
print('pfi tramos',[(s[0],s[-1],len(s)) for s in segs])
chain=segs.pop(0)[:]
while segs:
    for s in segs:
        if s[0]==chain[-1]:chain+=s[1:];segs.remove(s);break
        if s[-1]==chain[-1]:chain+=s[::-1][1:];segs.remove(s);break
        if s[-1]==chain[0]:chain=s[:-1]+chain;segs.remove(s);break
        if s[0]==chain[0]:chain=s[::-1][:-1]+chain;segs.remove(s);break
    else:print('sin unir',len(segs));break
print('pfi cerrado',chain[0]==chain[-1],len(chain))
out['pfi']=proj(N,chain[:-1] if chain[0]==chain[-1] else chain)
json.dump(out,open('tracks.json','w'))
im=Image.new('RGB',(2100,460),'white');d=ImageDraw.Draw(im)
for k,(nm,P) in enumerate(out.items()):
    xs=[p[0] for p in P];ys=[p[1] for p in P];s=380/max(max(xs)-min(xs),max(ys)-min(ys));Q=[(k*420+20+(x-min(xs))*s,50+(y-min(ys))*s) for x,y in P]
    L=sum(math.dist(P[i],P[(i+1)%len(P)]) for i in range(len(P)));d.line(Q+[Q[0]],fill='black',width=3);d.ellipse([Q[0][0]-6,Q[0][1]-6,Q[0][0]+6,Q[0][1]+6],fill='red');d.line([Q[0],Q[3]],fill='red',width=5)
    d.text((k*420+20,10),'%s  %d pts  %.0f m  %.0fx%.0f m'%(nm,len(P),L,max(xs)-min(xs),max(ys)-min(ys)),fill='blue')
im.save('tracks.png')
