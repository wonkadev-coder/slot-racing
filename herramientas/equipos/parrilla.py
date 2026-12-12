# Parrilla "fiel a la realidad" (temporada 2026). Reescribe nombre, siglas, colores, diseño, pilotos y nivel de coche de cada equipo
# en index.html, equipos.json y la herramienta de render. Conserva id, patrocinadores y (en karting) las fichas de los pilotos.
#  - Karting y F4: equipos reales, pilotos inventados.
#  - Fórmula 1, GT (GT World Challenge Europe) y IndyCar: equipos y pilotos inventados pero reconocibles.
# Equipo: nombre|siglas|color|secundario|detalle|diseño 0-9|logo forma.composición.emblema.texto.bandera|coche m,a,c,t|pilotos "Nombre:edad:media:títulos:temporadas" separados por coma
import json,re,sys,os
N={
'kart':'''Tony Kart Racing Team|TKR|#0d8a5f|#ffffff|#16181c|2|6.w.15.TK.it|0011
CRG Racing Team|CRG|#f07a10|#16181c|#ffffff|3|4.d.22.CRG.it|0001
Birel ART Racing|BRL|#e10600|#ffffff|#16181c|0|1.e.0..it|2100
Kart Republic|KR|#e9eaec|#1f6bff|#e10600|5|0.r.2..it|0110
Parolin Motorsport|PAR|#1b3fa8|#e10600|#ffffff|1|9.w.3.PAROLIN.|1210
Energy Corse|ENG|#12b5c9|#ffffff|#0c3a5a|7|3.e.1..|0001
Sodikart|SDK|#c3c8cf|#e10600|#16181c|9|5.s.22.SODI.fr|0000
Kosmic Racing|KSM|#16181c|#e10600|#ffffff|4|8.e.11..|2101
Praga Kart Racing|PRG|#8e44d6|#ffd400|#ffffff|8|10.h.9.PRAGA.|1100
Exprit Racing Team|EXP|#f2c40f|#16181c|#e10600|6|2.s.22.EX.|0020''',
'f4':'''Prema Racing|PRE|#c8102e|#ffffff|#16181c|9|1.h.9.PREMA.|2110
Campos Racing|CAM|#e9eaec|#c8102e|#f2c40f|1|7.s.22.C.es|1101
MP Motorsport|MPM|#f07a10|#1b2a4a|#ffffff|2|4.d.22.MP.nl|0110
Van Amersfoort Racing|VAR|#16181c|#f07a10|#ffffff|3|6.w.14.VAR.|1011
US Racing|USR|#c3c8cf|#1b3fa8|#e10600|4|0.r.21..de|1110
R-ace GP|RAC|#1b3fa8|#e10600|#ffffff|6|5.w.15.R-ACE.|0101
Rodin Motorsport|ROD|#0b1f3a|#c8a25a|#ffffff|5|3.e.16..|0010
Jenzer Motorsport|JNZ|#12b5c9|#ffffff|#e10600|0|10.e.17..|0100
Drivex|DRX|#3fae2a|#16181c|#ffffff|7|8.d.22.DX.es|0001
Monlau Motorsport|MON|#1f6bff|#f07a10|#ffffff|8|2.h.6.MONLAU.|0000''',
'f1':'''Scuderia Ferrano|FER|#dc0000|#9b0000|#ffffff|9|11.h.2.SF.it|1111|C. Leclerk:28:93:0:8,L. Hamilten:41:91:7:19
Red Bold Racing|RBR|#1b2a4a|#24365e|#e10600|5|5.e.8..|1011|M. Verstapen:28:96:4:11,I. Hadjal:21:85:0:1
Merzedes|MER|#c3c8cf|#16181c|#00d1c7|0|0.r.11..|2110|G. Rusell:28:92:0:7,K. Antonelly:19:88:0:1
McLauren|MCL|#ff8000|#e06c00|#16181c|2|6.e.14..|1200|L. Noris:26:94:1:7,O. Piastro:25:93:0:3
Ashton Marten|AMR|#0d6b4b|#095038|#d9e021|8|9.e.0..|0100|F. Alonzo:44:90:2:22,L. Strol:27:82:0:9
Alpyne|ALP|#1f6bff|#ff4fa3|#ffffff|1|10.e.4..fr|1001|P. Gasley:30:87:0:9,F. Colapinta:23:83:0:1
Willians|WIL|#1f4fd8|#0b1f3a|#12b5c9|6|4.d.22.W.|1000|C. Sains:31:89:0:11,A. Albone:30:87:0:6
Racing Bolds|RCB|#e9eaec|#1b3fa8|#e10600|8|2.w.8.RB.|0101|L. Lowson:24:84:0:2,A. Lindblat:18:82:0:0
Haaz|HAA|#f2f2f2|#16181c|#e10600|9|3.s.22.H.|0110|E. Okon:29:85:0:9,O. Beerman:20:85:0:1
Audy|AUD|#8a8e94|#e10600|#16181c|3|8.e.12..|0010|N. Hulkenburg:38:86:0:14,G. Bortoletto:21:83:0:1
Cadillak|CAD|#16181c|#f2f2f2|#c8a25a|4|1.h.9.CDK.|0000|S. Peres:36:86:0:14,V. Botas:36:86:0:12''',
'gt':'''Team VRT|VRT|#e9eaec|#1f6bff|#e10600|2|6.s.22.VRT.be|1111|R. Marcielo:31:92:3:8,V. Rosi:47:86:0:4
Manthay Grello|MTH|#3fae2a|#d9e021|#16181c|1|0.d.22.M.de|1021|K. Estré:37:91:0:12,L. Vanthor:35:90:1:11
AF Corsa|AFC|#c8102e|#9b0000|#f2c40f|5|11.e.2..it|0211|A. Pierguido:42:89:1:15,A. Rovero:30:88:0:6
Boutsin VDS|BVD|#12b5c9|#16181c|#ffffff|0|2.e.5..|1100|M. Engels:40:89:0:14,M. Goetz:39:88:0:13
Garage 95|G95|#f07a10|#16181c|#ffffff|8|0.r.22.95.|0110|M. Kirchofer:30:87:0:7,B. Gothe:23:84:0:3
Comtoyo Racing|CMT|#0d6b4b|#d9e021|#ffffff|6|4.w.3.CTY.|1001|N. Thim:37:88:0:12,M. Sorenson:36:88:0:11
GRT Grazer|GRT|#f2c40f|#16181c|#3fae2a|3|10.e.8..at|1010|M. Bortoloti:36:90:1:11,L. Engsler:26:85:0:4
Atempto Racing|ATP|#c3c8cf|#e10600|#16181c|9|3.e.10..|0101|R. Feler:26:89:0:5,C. Hase:38:88:0:14
Iron Damas|IRD|#ff4fa3|#16181c|#ffffff|4|1.e.19..|1000|D. Pinn:22:85:0:2,M. Gattin:32:84:0:8
Haubt Racing|HRT|#1b3fa8|#ffffff|#e10600|7|9.w.15.HRT.de|0000|L. Stoltz:30:87:0:7,A. Mainy:28:84:0:5''',
'indy':'''Chip Ganazzi Racing|CGR|#d40f0f|#ffffff|#16181c|1|5.w.2.CGR.|2110|A. Palau:29:95:4:7,S. Dixen:46:90:6:25,K. Simson:21:80:0:2
Team Penski|PNK|#e9eaec|#e10600|#16181c|9|9.s.22.PENSKI.|1111|J. Newgarten:35:91:2:14,S. McLauglin:33:91:0:5,D. Malukos:24:85:0:4
Arrow McLauren|AMC|#ff8000|#16181c|#12b5c9|8|3.e.10..|0211|P. O'Warde:27:92:0:7,C. Lundgard:25:88:0:5,N. Siegl:21:80:0:2
Andreti Global|AND|#f2c40f|#16181c|#ffffff|3|1.d.22.A.us|1101|K. Kirkwod:27:90:0:6,W. Powers:45:89:2:18,M. Eriksson:36:86:0:7
Mayer Shenk Racing|MSR|#ff4fa3|#16181c|#ffffff|7|8.w.1.MSR.|0110|F. Rosenkvist:34:87:0:7,M. Armstrang:26:86:0:3,H. Castronevas:51:83:0:24
Rahall Letterson|RLL|#c3c8cf|#1b3fa8|#e10600|4|0.s.22.RLL.|0010|G. Rahall:37:84:0:18,Mick Schumaker:27:83:0:0,L. Forster:22:82:0:1
Ed Carpinter Racing|ECR|#16181c|#3fae2a|#ffffff|2|2.e.13..|0101|A. Rossy:34:87:0:10,C. Rasmusen:26:85:0:3,E. Carpinter:45:78:0:20
A. J. Foyd Racing|AJF|#1b3fa8|#e10600|#ffffff|8|10.h.2.AJF.us|1100|S. Ferruchi:28:86:0:6,C. Colet:24:82:0:0,J. Abell:25:79:0:1
Dale Coin Racing|DCR|#0d8a5f|#ffffff|#f2c40f|6|0.r.20..|0000|R. Grosjan:40:85:0:5,D. Haugen:23:83:0:0,C. Ilot:27:84:0:3'''}
def build(T):
    for cat,rows in N.items():
        rows=rows.split('\n');assert len(rows)==len(T[cat]),(cat,len(rows),len(T[cat]))
        tags=set()
        for i,r in enumerate(rows):
            f=r.split('|');t=T[cat][i];assert f[1] not in tags;tags.add(f[1])
            l=f[6].split('.');t.update(name=f[0],tag=f[1],col=f[2],c2=f[3],c3=f[4],ds=int(f[5]),lg=[int(l[0]),l[1],int(l[2]),l[3],l[4]],car=[int(x) for x in f[7]])
            if len(f)>8:
                d=[x.split(':') for x in f[8].split(',')];t['drv']=[x[0] for x in d];t['dv']=[[int(v) for v in x[1:]] for x in d]
    return T
if __name__=='__main__':
    root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..');files=[os.path.join(root,'index.html'),os.path.join(root,'herramientas','render-coches','mrender-hq.html')]+sys.argv[1:]
    src=open(files[0],encoding='utf8').read();m=re.search(r'const TEAMS=(\{.*?\});\n',src,re.S);T=build(json.loads(m.group(1)));js=json.dumps(T,ensure_ascii=False,separators=(',',':'))
    for f in files:
        s=open(f,encoding='utf8').read();s2,n=re.subn(r'const TEAMS=\{.*?\};\n',lambda _:'const TEAMS='+js+';\n',s,count=1,flags=re.S);assert n==1,f;open(f,'w',encoding='utf8').write(s2)
    json.dump(T,open(os.path.join(root,'herramientas','equipos','equipos.json'),'w',encoding='utf8'),ensure_ascii=False,separators=(',',':'));print('ok',{k:len(v) for k,v in T.items()})
