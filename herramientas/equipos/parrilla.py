# Parrilla "fiel a la realidad" (temporada 2026). Reescribe nombre, siglas, colores, diseño, pilotos y nivel de coche de cada equipo
# en index.html, equipos.json y la herramienta de render. Conserva id, patrocinadores y (en karting) las fichas de los pilotos.
#  - Karting y F4: equipos reales, pilotos inventados.
#  - Fórmula GP (F1), GT (GT World Challenge Europe) y Fórmula América (IndyCar): equipos y pilotos inventados pero reconocibles.
# Equipo: nombre|siglas|color|secundario|detalle|diseño 0-9|logo 0-4|coche m,a,c,t|pilotos "Nombre:edad:media:títulos:temporadas" separados por coma
import json,re,sys,os
N={
'kart':'''Tony Kart Racing Team|TKR|#0d8a5f|#ffffff|#16181c|2|2|0011
CRG Racing Team|CRG|#f07a10|#16181c|#ffffff|3|3|0001
Birel ART Racing|BRL|#e10600|#ffffff|#16181c|0|0|2100
Kart Republic|KR|#e9eaec|#1f6bff|#e10600|5|0|0110
Parolin Motorsport|PAR|#1b3fa8|#e10600|#ffffff|1|1|1210
Energy Corse|ENG|#12b5c9|#ffffff|#0c3a5a|7|2|0001
Sodikart|SDK|#c3c8cf|#e10600|#16181c|9|4|0000
Kosmic Racing|KSM|#16181c|#e10600|#ffffff|4|4|2101
Praga Kart Racing|PRG|#8e44d6|#ffd400|#ffffff|8|3|1100
Exprit Racing Team|EXP|#f2c40f|#16181c|#e10600|6|1|0020''',
'f4':'''Prema Racing|PRE|#c8102e|#ffffff|#16181c|9|2|2110
Campos Racing|CAM|#e9eaec|#c8102e|#f2c40f|1|3|1101
MP Motorsport|MPM|#f07a10|#1b2a4a|#ffffff|2|1|0110
Van Amersfoort Racing|VAR|#16181c|#f07a10|#ffffff|3|0|1011
US Racing|USR|#c3c8cf|#1b3fa8|#e10600|4|4|1110
R-ace GP|RAC|#1b3fa8|#e10600|#ffffff|6|4|0101
Rodin Motorsport|ROD|#0b1f3a|#c8a25a|#ffffff|5|2|0010
Jenzer Motorsport|JNZ|#12b5c9|#ffffff|#e10600|0|3|0100
Drivex|DRX|#3fae2a|#16181c|#ffffff|7|1|0001
Monlau Motorsport|MON|#1f6bff|#f07a10|#ffffff|8|0|0000''',
'f1':'''Scuderia Rossa|ROS|#dc0000|#9b0000|#ffffff|9|2|1111|Leclair:28:93:0:8,Hampton:41:91:7:19
Taurus Racing|TAU|#1b2a4a|#24365e|#e10600|5|0|1011|Verstraeten:28:96:4:11,Hadjal:21:85:0:1
Silberpfeil|SIL|#c3c8cf|#16181c|#00d1c7|0|4|2110|Rossell:28:92:0:7,Antonini:19:88:0:1
Papaya Racing|PAP|#ff8000|#e06c00|#16181c|2|1|1200|Norwood:26:94:1:7,Pastrini:25:93:0:3
Ashton Green|ASH|#0d6b4b|#095038|#d9e021|8|3|0100|Alonzo:44:90:2:22,Strohl:27:82:0:9
Écurie Alpes|ALP|#1f6bff|#ff4fa3|#ffffff|1|2|1001|Gasley:30:87:0:9,Colapietro:23:83:0:1
Grove Racing|GRV|#1f4fd8|#0b1f3a|#12b5c9|6|0|1000|Sáenz:31:89:0:11,Albion:30:87:0:6
Taurus Junior|TJR|#e9eaec|#1b3fa8|#e10600|8|4|0101|Larson:24:84:0:2,Lindblom:18:82:0:0
Hawke Racing|HWK|#f2f2f2|#16181c|#e10600|9|1|0110|Okon:29:85:0:9,Bearmont:20:85:0:1
Vierring Werk|VRW|#8a8e94|#e10600|#16181c|3|3|0010|Hülsenberg:38:86:0:14,Bortolato:21:83:0:1
Detroit Crest GP|DET|#16181c|#f2f2f2|#c8a25a|4|2|0000|Peres:36:86:0:14,Bottaz:36:86:0:12''',
'gt':'''Team WRB|WRB|#e9eaec|#1f6bff|#e10600|2|4|1111|Marcello:31:91:1:8,Rosso:47:86:0:4
Eifel Grello|EIF|#3fae2a|#d9e021|#16181c|1|3|1021|Estrée:37:91:1:12,Vanthuyne:35:90:1:11
AF Corsa|AFC|#c8102e|#9b0000|#f2c40f|5|2|0211|Pierguido:42:89:2:15,Riviera:30:88:0:6
Boutin VDS|BVD|#12b5c9|#16181c|#ffffff|0|0|1100|Engels:40:89:1:14,Goetze:39:88:1:13
Garage 95|G95|#f07a10|#16181c|#ffffff|8|4|0110|Kirchner:30:87:0:7,Gothe:23:84:0:3
Comtoyo Racing|CMT|#0d6b4b|#d9e021|#ffffff|6|1|1001|Thimm:37:88:1:12,Sorenson:36:88:1:11
GRT Toro|GRT|#f2c40f|#16181c|#3fae2a|3|3|1010|Bortolucci:36:90:1:11,Engstrom:26:85:0:4
Tentativo Racing|TEN|#c3c8cf|#e10600|#16181c|9|2|0101|Fellner:26:89:0:5,Hase:38:88:1:14
Iron Ladies|IRL|#ff4fa3|#16181c|#ffffff|4|1|1000|Pinot:22:85:0:2,Gattung:32:84:0:8
Hauptmann Racing|HRT|#1b3fa8|#ffffff|#e10600|7|0|0000|Stolze:30:87:0:7,Maine:28:84:0:5''',
'indy':'''Gianelli Racing|GNR|#d40f0f|#ffffff|#16181c|1|2|2110|Palau:29:95:4:7,Dickson:46:90:6:25,Simmons:21:80:0:2
Team Penrose|PNR|#e9eaec|#e10600|#16181c|9|4|1111|Newgarten:35:91:2:14,McLachlan:33:91:0:5,Malukos:24:85:0:4
Arrow Papaya|ARP|#ff8000|#16181c|#12b5c9|8|0|0211|O'Warden:27:92:0:7,Lundgren:25:88:0:5,Siegler:21:80:0:2
Andrada Global|AND|#f2c40f|#16181c|#ffffff|3|3|1101|Kirkland:27:90:0:6,Powers:45:89:2:18,Eriksson:36:86:0:7
Mayer Shanks Racing|MSR|#ff4fa3|#16181c|#ffffff|7|1|0110|Rosenkvist:34:87:0:7,Armitage:26:86:0:3,Castronovo:51:83:0:24
Rayhall Racing|RHL|#c3c8cf|#1b3fa8|#e10600|4|3|0010|Rayhall:37:84:0:18,Schumann:27:83:0:0,Forster:22:82:0:1
Carpentier Racing|CPR|#16181c|#3fae2a|#ffffff|2|2|0101|Rossini:34:87:0:10,Rasmusson:26:85:0:3,Carpentier:45:78:0:20
Foyle Racing|FOY|#1b3fa8|#e10600|#ffffff|8|1|1100|Ferruccio:28:86:0:6,Colette:24:82:0:0,Abell:25:79:0:1
Dale Coin Racing|DCR|#0d8a5f|#ffffff|#f2c40f|6|0|0000|Granjean:40:85:0:5,Haugen:23:83:0:0,Ilcott:27:84:0:3'''}
def build(T):
    for cat,rows in N.items():
        rows=rows.split('\n');assert len(rows)==len(T[cat]),(cat,len(rows),len(T[cat]))
        tags=set()
        for i,r in enumerate(rows):
            f=r.split('|');t=T[cat][i];assert f[1] not in tags;tags.add(f[1])
            t.update(name=f[0],tag=f[1],col=f[2],c2=f[3],c3=f[4],ds=int(f[5]),g=int(f[6]),car=[int(x) for x in f[7]])
            if len(f)>8:
                d=[x.split(':') for x in f[8].split(',')];t['drv']=[x[0] for x in d];t['dv']=[[int(v) for v in x[1:]] for x in d]
    return T
if __name__=='__main__':
    root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..');files=[os.path.join(root,'index.html'),os.path.join(root,'herramientas','render-coches','mrender-hq.html')]+sys.argv[1:]
    src=open(files[0],encoding='utf8').read();m=re.search(r'const TEAMS=(\{.*?\});\n',src,re.S);T=build(json.loads(m.group(1)));js=json.dumps(T,ensure_ascii=False,separators=(',',':'))
    for f in files:
        s=open(f,encoding='utf8').read();s2,n=re.subn(r'const TEAMS=\{.*?\};\n',lambda _:'const TEAMS='+js+';\n',s,count=1,flags=re.S);assert n==1,f;open(f,'w',encoding='utf8').write(s2)
    json.dump(T,open(os.path.join(root,'herramientas','equipos','equipos.json'),'w',encoding='utf8'),ensure_ascii=False,separators=(',',':'));print('ok',{k:len(v) for k,v in T.items()})
