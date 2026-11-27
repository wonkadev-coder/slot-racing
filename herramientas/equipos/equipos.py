# Equipos del juego: 10 por categoría. Genera equipos.json, que usan el juego y la herramienta de render.
# Campos: nombre | siglas | color principal | secundario | detalle | diseño de decoración (0-9) | forma del logo (0-4)
import json
RAW={
'kart':('''Rayo Kart|RAY|#e10600|#ffd400|#ffffff|0|0
Volta Junior|VLT|#1f6bff|#ffffff|#ffd400|1|1
Tramontana KT|TRM|#0d8a5f|#ffffff|#0b2e24|2|2
Garbí Racing|GRB|#f07a10|#16181c|#ffffff|3|3
Cierzo Kart|CRZ|#16181c|#00d1c7|#ffffff|4|4
Lince Motorsport|LNC|#e9eaec|#c8102e|#16181c|5|0
Aneto Kart Team|ANT|#f2c40f|#16181c|#e10600|6|1
Brisa Competición|BRS|#12b5c9|#ffffff|#0c3a5a|7|2
Halcón KT|HLC|#8e44d6|#ffd400|#ffffff|8|3
Nord Kart|NRD|#c3c8cf|#1f6bff|#e10600|9|4''','Arlandis Bertrán Colomer Dorval Esquivel Ferriol Garmendia Hask Ibarrola Jorba Kessel Lindqvist Moraga Novak Orriols Pallarés Quintero Rasmus Soler Tárrega'),
'f4':('''Academia Levante|LEV|#f07a10|#1b2a4a|#ffffff|2|1
Volta Racing|VLT|#1f6bff|#ffd400|#ffffff|5|0
Scuderia Aurora|AUR|#c8102e|#ffffff|#f2c40f|9|2
Team Kessler|KSL|#e9eaec|#0d8a5f|#16181c|1|3
Écurie Mistral|MIS|#1b3fa8|#e10600|#ffffff|6|4
Nordwind Junior|NWD|#16181c|#ffd400|#c3c8cf|3|0
Atlas Racing|ATL|#0d8a5f|#f2c40f|#ffffff|0|2
Corsa Verde|CVD|#3fae2a|#16181c|#ffffff|7|1
Blue Harbour|BHB|#12b5c9|#1b2a4a|#ffffff|4|3
Sierra Motorsport|SRA|#8e44d6|#ffffff|#f07a10|8|4''','Albrecht Bianchini Castell Delacroix Eriksen Fontana Gallagher Hartmann Ivanov Jansen Kovacs Lemaire Montoro Nyberg Oliveira Petrov Quiroga Rossetti Svensson Thackeray'),
'f1':('''Scuderia Vulcano|VUL|#d40f0f|#16181c|#ffd400|9|2
Kestrel Grand Prix|KES|#1b2a4a|#e10600|#ffd400|1|0
Silberwerk|SIL|#c3c8cf|#16181c|#00d1c7|4|4
Aurora Racing|AUR|#f07a10|#1f6bff|#ffffff|2|1
Team Meridian|MER|#0d6b4b|#d9e021|#ffffff|6|3
Écurie Lumière|LUM|#1f6bff|#ffffff|#e10600|5|2
Nippon Kaze|KAZ|#e9eaec|#c8102e|#16181c|7|0
Orion GP|ORI|#16181c|#c8a24a|#ffffff|3|4
Atlas-Sable|SAB|#ff4fa3|#1b2a4a|#ffffff|8|1
Volta F|VLT|#12b5c9|#16181c|#ffd400|0|3''','Adler Beaumont Cordero Dragovic Ekstrom Falcone Greaves Hoshino Imai Juarez Keller Lazzari Morel Nakamoto Okafor Prescott Rinaldi Santoro Tanaka Voss'),
'gt':('''Tormenta GT|TOR|#f2c40f|#16181c|#e10600|3|3
Ironwood Racing|IRW|#0d6b4b|#f07a10|#ffffff|0|0
Scuderia Notte|NOT|#16181c|#e10600|#c3c8cf|9|2
Polar Motorsport|POL|#e9eaec|#12b5c9|#1b2a4a|2|4
Team Hanami|HAN|#ff4fa3|#ffffff|#16181c|6|1
Écurie Rouge|ROU|#c8102e|#ffffff|#1b2a4a|5|2
Eifel Werk|EIF|#c3c8cf|#3fae2a|#16181c|1|3
Southern Cross|SCX|#1b3fa8|#ffd400|#ffffff|7|0
Desert Fox Racing|FOX|#f07a10|#ffffff|#16181c|8|4
Bravo Endurance|BRV|#8e44d6|#d9e021|#16181c|4|1''','Ashcroft Baumann Carvalho Duval Engel Ferreira Gruber Holloway Ishikawa Jacobs Kramer Leclair Mackenzie Nolan Ortega Pereira Reinhardt Stroud Tavares Whitlock'),
'indy':('''Lakeshore Racing|LKS|#1f6bff|#ffffff|#e10600|5|0
Thunder Road|THR|#16181c|#ffd400|#e10600|3|3
Bayou Motorsports|BYU|#0d8a5f|#ffd400|#ffffff|8|1
Red Rock Racing|RRK|#d40f0f|#ffffff|#16181c|1|2
Liberty Autosport|LIB|#e9eaec|#1b3fa8|#c8102e|9|4
Prairie Wind|PRW|#f2c40f|#1b3fa8|#ffffff|6|0
Motor City GP|MCG|#c3c8cf|#e10600|#16181c|4|3
Copperhead Racing|CPH|#f07a10|#16181c|#ffffff|2|2
Sunset Speed|SUN|#ff4fa3|#f2c40f|#1b2a4a|7|1
Great Lakes Racing|GLR|#12b5c9|#1b2a4a|#ffffff|0|4''','Abbott Brennan Calloway Dawson Ellis Foster Grayson Hayes Irving Jennings Kowalski Lawson Mercer Navarro Odell Parker Ramsey Sutton Turner Vasquez')}
T={}
for cat,(rows,drv) in RAW.items():
    d=drv.split();T[cat]=[]
    for i,r in enumerate(rows.split('\n')):
        n,s,c1,c2,c3,ds,g=r.split('|');T[cat].append({'id':str(i),'name':n,'tag':s,'col':c1,'c2':c2,'c3':c3,'ds':int(ds),'g':int(g),'drv':[d[2*i],d[2*i+1]]})
    assert len(T[cat])==10 and len(d)==20
# Nivel de partida del coche (motor, aerodinámica, chasis, tracción) y ficha de cada piloto: edad, ritmo, qualy, regularidad, adelantamiento
CAR={'kart':[[2,1,0,0],[1,2,1,0],[0,0,1,1],[0,0,0,1],[2,1,0,1],[0,1,1,0],[0,0,2,0],[0,0,0,1],[1,1,0,0],[0,0,0,0]]}
# resto de categorías: tres equipos punteros, cuatro de media tabla y tres modestos; el reparto sigue la apuesta de cada equipo (motor, aero, chasis, tracción)
TOP={'f4':[1,2,4],'f1':[0,2,1],'gt':[2,5,6],'indy':[0,1,4]};LOW={'f4':[5,7,9],'f1':[6,8,9],'gt':[4,8,9],'indy':[2,7,8]}
for cat in TOP:
    CAR[cat]=[]
    for i in range(10):
        c=[0,0,0,0];p=i%4
        if i in TOP[cat]:c[p]+=2;c[(p+1)%4]+=1;c[(p+2)%4]+=1
        elif i in LOW[cat]:c[p]+=(1 if i!=LOW[cat][-1] else 0)
        else:c[p]+=1;c[(p+1)%4]+=1
        CAR[cat].append(c)
DRV={'kart':{'Arlandis':[15,86,84,80,82],'Bertrán':[14,78,80,74,76],'Colomer':[14,80,78,82,74],'Dorval':[15,84,88,76,78],'Esquivel':[15,76,74,80,78],'Ferriol':[13,72,76,66,70],
 'Garmendia':[16,70,68,78,72],'Hask':[14,68,72,62,74],'Ibarrola':[15,82,80,84,80],'Jorba':[14,79,82,70,77],'Kessel':[15,81,83,72,75],'Lindqvist':[14,74,72,78,70],
 'Moraga':[16,75,73,82,76],'Novak':[14,77,79,68,80],'Orriols':[15,69,66,76,71],'Pallarés':[13,66,70,60,68],'Quintero':[15,76,75,74,82],'Rasmus':[14,73,77,69,73],'Soler':[16,67,65,79,69],'Tárrega':[13,71,74,61,72]}}
for cat in CAR:
    for i,t in enumerate(T[cat]):
        t['car']=CAR[cat][i]
        if cat in DRV:t['st']=[DRV[cat][d] for d in t['drv']]
json.dump(T,open('equipos.json','w'),ensure_ascii=False,separators=(',',':'))
print({k:len(v) for k,v in T.items()})
