# Motorsport Driver

Juego de Scalextric para navegador (HTML + JavaScript, sin dependencias). Abre `index.html` para jugar.

- `index.html` — versión actual: carrera de 20 coches en cuatro carriles con zonas de cambio de carril, tráfico y rebufo; 38 circuitos (ocho de Gran Premio, siete clásicos de GT, siete americanos con óvalo y dos urbanos, siete europeos para las fórmulas de ascenso, ocho de karting y la pista de prueba), dos controles (1 dedo, gas + freno), cámara que sigue al coche, minimapa y torre de posiciones.
- `cars/` — imágenes de los coches (48 giros por equipo): cinco categorías con diez equipos cada una, generadas a partir de los modelos 3D.
- `herramientas/equipos/` — define los 50 equipos (nombre, siglas, colores, diseño, logo, nivel del coche y pilotos iniciales).
- `modelos/` — modelos 3D de los dos monoplazas. Los del GT, el kart y el Fórmula América pesan demasiado para el repositorio y están en Google Drive.
- `herramientas/render-coches/` — genera las imágenes de `cars/` a partir del modelo.
- `versiones/scalextric-realista.html` — versión anterior: gatillo analógico (ruleta, barra, deslizar, escalones, pulsar) e imanes.
- `3d.html` — prototipo en 3D (Three.js): misma física y controles, con coches en volumen, luz, sombras, desnivel y cámara trasera.
- `herramientas/circuitos/` — convierte trazados de OpenStreetMap (© colaboradores de OpenStreetMap, licencia ODbL) en circuitos del juego.

## Contratos, sueldos y probador

Cada fichaje es un contrato con sueldo y duración (`SV.ct`, `SV.money`). El sueldo se cobra al acabar la temporada; irse con contrato en vigor cuesta una cláusula. Un test que se queda cerca del objetivo da una oferta de piloto probador (`SV.tp`): sin carreras, tres sesiones de vuelta lanzada y asiento de titular si se baten dos objetivos. El dinero compra entrenamientos (experiencia) y tests extra.

Especialidad por categoría: DRS en Fórmula GP, botón PUSH en Fórmula América, nada en karting, promoción y GT.

## Conducción, neumáticos y gasolina

Cada categoría tiene su carácter (`CLASSES`: empuje `acc`, frenos `brk`, agarre aerodinámico `aero`, tolerancia al derrape `tol`/`sl`). Antes de la carrera se elige neumático (`TY`: blando, medio, duro) con desgaste según distancia y carga. Salvo en karting hay mapa de motor (ahorro, normal, ataque) y gasolina justa para la carrera.

## Reputación, entrevistas y estilo de vida

Tras algunas carreras hay una entrevista: las respuestas mueven afición y equipo (`SV.rep`), la personalidad (`SV.per`) y los rivales (`SV.riv`). La experiencia y las primas dependen del resultado; los equipos cambian de nivel cada temporada según su campeonato (`SV.tc`). El dinero se gasta en estilo de vida (`LIFE`).

## Boxes, clima y abandonos

Parada en boxes al pasar por meta (botón BOXES, elige neumático). El desgaste depende del compuesto, del circuito (`trackWear`) y del coche (`c.wr`). Clima `WX` con lluvia que puede llegar o irse a mitad de carrera y neumático de lluvia. Los rivales cometen errores, y cualquier coche (también el tuyo) puede abandonar por accidente o rotura de motor (`retire`). Un accidente puede lesionarte y hacerte perder carreras, que se simulan (`simRace`).

## Calle de boxes, patrocinadores y partida

Cada pista tiene calle de boxes (`pitInfo`): en las que tienen edificio coincide con lo pintado en la recta; en las demás se dibuja el carril con una carpa por equipo (`drawPit`). El coche entra, frena en su box, los mecánicos cambian ruedas y vuelve a pista. Cada equipo tiene cuatro patrocinadores inventados (`sp` en `equipos.json`), que van en la decoración del coche, y un logo con emblema propio. Botones de Guardar (en la trayectoria) y Nueva partida (en el inicio).

## Safety car y sanciones

Cuando un coche abandona en pista puede salir el safety car (`SC`, `scCall`): rueda delante del líder, el pelotón se agrupa en fila y la velocidad queda limitada, así que no se puede adelantar. Sanciones de tiempo (`penal`) por salida anticipada, por causar colisiones y por salirse de la pista tres veces; se suman al tiempo final.

## Casco

El casco del piloto sale de un modelo 3D (`herramientas/render-casco`): se renderizan dos imágenes, luz (`casco/luz.png`) y posición de cada punto (`casco/pos.png`), y el juego proyecta encima el diseño elegido, la visera y los patrocinadores personales (`bake3`). Diez diseños, tres colores y cinco viseras. Los patrocinadores personales (`PSP`) pagan por carrera y piden un mínimo de afición.

## Clasificación, puntos y sonido por categoría

Formatos de clasificación (`qFmt`, `showQuali`): una vuelta en karting, promoción y GT; Q1, Q2 y Q3 en Fórmula GP; grupos, Fast 12 y Fast 6 en Fórmula América, y cuatro vueltas a la media en el óvalo. Puntos por campeonato en `PTSC`. El motor se sintetiza con parámetros por categoría (`SND`): cilindros, régimen, marchas, armónicos y silbido de turbo.

## Mundo y carrera de casa

Las categorías que no corres disputan una jornada por cada carrera tuya (`simRound`, `SV.wr`). La pestaña Mundo abre con un diario con el último resultado de las cinco categorías y permite ver clasificación, resultados y pilotos de cualquiera. Cuando el circuito está en tu país (`TRKNAT`) puedes pagar un casco especial con los colores de tu bandera para esa carrera.

## Tamaño de las parrillas

Pilotos por equipo según la categoría (`SPT`): karting y promoción 10 equipos de 3 (30 coches), Fórmula GP 11 de 2 (22), GT 10 de 2 (20) y Fórmula América 9 de 3 (27). Los asientos del mundo son `equipo*SPT+puesto`. Las partidas con parrillas de 20 se convierten al cargar (`migrate`).

## Aplicación instalable

El juego es una aplicación web instalable (`manifest.webmanifest`, `sw.js`, iconos en `app/`). Publicada con GitHub Pages desde esta rama, se añade a la pantalla de inicio y se abre a pantalla completa. El service worker pide siempre la última versión, así que cada cambio subido a la rama llega solo; sin conexión usa la última copia guardada.

## Safety car y reportero

Salen de modelos 3D sin textura, pintados por zonas y renderizados con `herramientas/render-modelos` (`vrender.html`, `vrun.js`): `img/sc0.png` y `img/sc1.png` (safety car desde arriba, con la luz a cada lado) e `img/reportero.png` (medio cuerpo, para las entrevistas).

## Neutralizaciones

Según lo que tarde en retirarse el coche parado sale virtual safety car o safety car (`scCall`, `scTick`). En virtual, y en safety car hasta alcanzar la fila, hay que respetar un delta (ritmo máximo) que se muestra en verde o rojo; pasarse un segundo es sanción. El safety car sale de boxes delante del líder, rueda al menos una vuelta, avisa de que entra, se mete en boxes y la carrera se relanza sin adelantar hasta la meta. Nadie gana posiciones mientras dura.

## Idioma, lluvia y abandono

- **Idioma** (Ajustes): español o inglés. El juego está escrito en español; en inglés, cada texto que llega a la pantalla pasa por el diccionario `herramientas/idioma/en.json` (incrustado en `index.html`). `herramientas/idioma/extraer-textos.js` saca los textos del juego para ver cuáles faltan por traducir.
- **Dificultad** (Ajustes): nivel de los rivales en la trayectoria. A los ajustes se llega desde el inicio y desde la trayectoria (⚙).
- **Neumático gastado**: además de agarrar menos, por debajo de la mitad de vida el coche perdona cada vez menos y trompea antes.
- **Lluvia**: mucho menos agarre y tracción incluso con neumático de agua (vuelta ~14 % más lenta) y menos margen antes de trompear; con liso es casi imposible.
- **Abandono**: si te retiras por accidente o avería aparece un cartel fijo con el motivo y un botón para saltar al resultado.

## Pantalla de carrera, ingeniero, clasificación en sesión y trofeos

- **Pantalla de carrera**: barra superior (posición, vuelta, última y mejor), torre con el logo de cada equipo a la izquierda, mapa a la derecha y panel del coche abajo a la derecha (agarre, distancia al de delante y al de detrás, neumático y gasolina). El safety car y el delta se muestran entre la torre y el mapa.
- **Ingeniero** (`radio`, `engStart`, `engLap`): al apagarse el semáforo da el parte del radar (lluvia entre qué vueltas) y, al acabar cada vuelta, lo más relevante: si el de detrás recorta, si alcanzas al de delante, vuelta rápida o ritmo frente a la vuelta anterior.
- **Delta (VSC y safety car)**: la referencia sigue el trazado (más lenta en las curvas), al soltar el dedo el coche ya no clava los frenos, la sanción llega a 1,5 s por encima y los rivales se mantienen cerca de cero.
- **Clasificación en sesión** (`qRun`, `renderGar`, `qOut`): cinco minutos y un solo intento. En el garaje se ve la tabla en directo (cada rival marca su tiempo en un momento distinto) y el reloj corre a ×4; la pista mejora con los minutos. Si se acaba el tiempo sin salir, no hay tiempo.
- **Ritmo de los rivales** (`pace`): la ficha del piloto y la dificultad se traducen en agarre, tracción y punta; antes solo cambiaban la trazada y apenas se notaba.
- **Podio, trofeos y logros** (`renderPodium`, `renderChamp`, `vitrina`, `achAll`, `achCheck`): escena de podio al acabar entre los tres primeros; celebración con trofeo y primas al ganar el campeonato de pilotos o el de equipos; vitrina y lista de 29 logros con premio en Piloto.

## Trofeos 3D

`img/copa.png` (campeón) e `img/trofeo-g|s|b.png` (oro, plata y bronce) salen de dos modelos 3D con `herramientas/render-trofeos` (`trender.html`, `trun.js`): el modelo no trae textura, el metal se pinta con un material «matcap» y la peana se oscurece por altura. Se usan en el podio, la celebración de campeón, la vitrina y los logros (`cup`).

## Historia del mundo y muro de los campeones

El mundo ya existía antes de la partida (`hof`, `SV.hof`): se generan 30 años de campeones de Fórmula GP, GT y Fórmula América, coherentes con los títulos de los pilotos en activo, y las leyendas retiradas con sus títulos, carreras, victorias y podios. A los pilotos en activo se les reparte un historial acorde con su trayectoria. Después la historia sigue sola: cada temporada añade su campeón (`hofCh`) y cada piloto que se retira pasa al muro (`hofLeg`). Se ve en Mundo › Leyendas: «Muro de campeones» (retirados, en activo y tú) y «Por año».

Las leyendas y los pilotos en activo tienen además su paso por el karting y la promoción (`hofJr`, `SV.hof.jr`), y esas dos categorías tienen también 30 años de campeones: casi siempre alguien que luego llegó arriba. En Mundo › Leyendas se ven las cinco categorías y, al tocar un piloto del muro, su ficha con el camino completo (`renderLeg`).

## Ajustes de pantalla de carrera y clasificación con tráfico

- El panel del coche (agarre, distancias, neumático y gasolina) es una franja bajo la barra superior, lejos del dedo.
- Las listas paginadas (`pager`, `xRows`) muestran más filas cuanto más alto es el móvil.
- La parrilla se guarda al acabar la clasificación (`SV.qres`, `qKept`): si sales, al volver vas directo a la estrategia.
- Clasificación: en el garaje hay mapa con los coches en pista, contadores y botones para avanzar 30 s o 1 min. Al salir hay tráfico real (`qPhase`, `qTraffic`, `qGhost`): los rivales que están rodando en ese momento; los que no van en vuelta rápida circulan despacio por el carril izquierdo.

## Menús a pantalla completa y versión

Los menús están dibujados para 360 × 620. `fitUI` los amplía en pantallas mayores (`--z`, zoom de `.scr`) y, si sobra altura, da más aire a paneles y filas (`--d`), hace crecer el circuito, el coche y la vitrina, y las listas muestran más filas (`xRows`). La versión (`VER`) se ve en el inicio y en Ajustes, donde «Actualizar» borra la copia guardada de la app y recarga.

## Estado del coche y accidentes

`c.dmg` (0 a 1) son los daños: restan agarre (hasta un 20 %) y punta (hasta un 7 %). Llegan por toques (`pairs`) y por salidas de pista a baja velocidad (`deslot`, `hurt`); en boxes se reparan a cambio de hasta 5 s. Una salida a más del 60 % de la velocidad punta es accidente: en carrera, abandono; en clasificación, se acaba el intento. El panel muestra agarre, neumático y coche con barra.

## Después de cada carrera

Siempre, en este orden: resultado → entrega de trofeos a los tres primeros (`renderPodium`) → logros nuevos → rueda de prensa de los tres primeros (`renderPress`; si estás entre ellos, eliges tu respuesta) → si no estás en el podio, entrevista en la zona mixta (`renderInt`) → titulares. Las rivalidades nacen de tus declaraciones, de los toques en pista y de acabar varias carreras pegado al mismo piloto (`rivAdd`, `SV.h2h` lleva el marcador); el ingeniero avisa de dónde sale tu rival.

## Aspecto propio de cada circuito

`THEMES` define 14 ambientes (verde, mediterráneo, bosque, británico, japonés, tropical, desierto, dorado, americano, arcilla, cemento, urbano, óvalo y el de franjas azules) y `TH_OF` asigna uno a cada circuito; los ocho de karting combinan pianos y césped distintos (`KTH`). `useTheme` cambia el césped o suelo, la grava, los pianos (dos o tres colores), la pintura tras el piano, las franjas de las escapatorias, el color de tribunas y boxes, la barrera de neumáticos, el tipo y la cantidad de árboles, los cultivos y el público en los taludes.

## Creación del piloto: países, dorsal y cascos

38 países en una lista paginada; 28 diseños de casco (`helmPat`, `HPAT`), elegidos por páginas; y dorsal con diez estilos y dos colores (`numSvg`, `numCtl`, `SV.ns`), que se ve en la tarjeta del piloto, en Casco › Dorsal y sobre tu coche en pista.

## Distancia de carrera

En Ajustes (y en el modo libre) se elige 3 vueltas, 5 vueltas o el 25, 50 o 100 % de la distancia real (`opt.dist`, `raceLaps`, `fullLaps`). Las vueltas de la carrera completa son las reales de cada circuito en Fórmula GP y Fórmula América (`FULLT`: 66 en el Vallès, 78 en el Rocher, 200 en el óvalo…) y, en karting, promoción y GT, las de una final de unos 20 min, media hora y una hora según lo larga que sea la pista. Con porcentajes, el desgaste (`wearK`) está calibrado para que a distancia completa salgan una o dos paradas (en el Vallès: blando ~20 vueltas, medio ~34, duro ~55 de 66); con 3 o 5 vueltas el neumático aguanta la carrera. Los rivales eligen compuesto según las vueltas que quedan.

## Decorado a partir de modelos 3D

`img/dec/` trae el decorado renderizado de modelos con textura (`herramientas/render-decorado`: `prender.html`, `prun.js` para vistas previas y `prun2.js` para las imágenes definitivas): cinco copas de árbol vistas desde arriba, la cubierta y la fachada del edificio de boxes, la cubierta y el frente de la tribuna y una pila de neumáticos. El juego las carga en `DCO`; mientras llegan, o si faltan, usa el dibujo de antes. Los modelos originales no están en el repositorio (pesan más de 1 GB).

## Coches con textura real

Los atlas de `cars/` son ahora `.webp` de 1536 × 1152 (celdas de 192 px) y salen de los modelos con textura (`herramientas/render-coches/mrender-textura.html`, `mrun-textura.js`): donde la textura es carrocería blanca manda la decoración del equipo con el sombreado de la textura; donde no (carbono, suspensión, ruedas, cristales, motor), se ve la textura. El safety car (`img/sc0.png`, `img/sc1.png`) sale igual, con las franjas y la barra de luces por píxel (`herramientas/render-modelos/vrender-textura.html`).

## Prueba «sin guías»

`opt.rails` (Ajustes › Guías, por defecto No): sin guías no se pintan los carriles metálicos ni las zonas azules, y el cambio de lado se puede pedir en cualquier punto con hueco. La conducción por dentro es la misma; con «Sí» todo vuelve a verse y a funcionar como antes.

## Prueba «trazada ideal» (versión 95)

Con las guías desactivadas (Ajustes › Guías: No), en **Circuit del Vallès**, **Circuit des Ardennes** y, desde la versión 96, el **Kartódromo La Hoya** (lista `RLN`, por nombre) el coche ya no va paralelo al centro de la pista: sigue solo la trazada (se abre antes de la curva, toca el vértice y sale abierto). El resto de circuitos sigue como en la versión 94.

- `RLT` es la lista de circuitos de prueba y `buildRL()` calcula la línea de mínima curvatura dentro de ±14 u del eje. Las dos líneas de ataque van siempre a 17 u de ella, una a cada lado.
- Deslizar el dedo saca el coche de la trazada para atacar o defender. Fuera de ella hay un 4,5 % menos de agarre (asfalto sucio) y el coche vuelve solo en cuanto cabe.
- Los rivales solo dejan la trazada para atacar de verdad (pegados, más rápidos, por el interior de la curva que viene); si se quedan emparejados, el de fuera levanta y se mete detrás.
- La goma oscura de la pista se pinta solo sobre la trazada.

### Versión 97: fluidez de la trazada

- El cálculo de la trazada pondera cada tramo con la distancia real entre puntos; antes se pegaba al interior en las horquillas y giraba más cerrado que el propio circuito, y el coche llegaba a derrapar ahí.
- Curvatura, avance y orientación se mezclan entre líneas según la posición real del coche (`rlMix`, `rlVal`): sin saltos al cambiar de línea.
- El morro sigue la línea por la que va el coche y el ángulo se interpola entre puntos de la pista (también con guías): el salto de giro medio entre fotogramas baja de 0,23° a 0,03°.
- La vuelta automática del jugador a la trazada espera 2,2 s en vez de 1,3.

### Versión 98: rendimiento en circuitos de karts

Los kartódromos son tan compactos que en pantalla cabe mucha más pista: se dibujaban entre 13.000 y 24.000 tramos de línea por fotograma, frente a unos 3.600 en un circuito grande. `runPath` y `maskPath` pintan ahora un punto de cada cuatro (`PST`, cada 8 u en vez de cada 2), sin diferencia visible. En la prueba con la CPU frenada ×4 se pasa de unos 4 a unos 9 fotogramas por segundo en todos los circuitos.

### Versión 99: se retira la conducción por trazada; queda la marca de goma

La prueba de trazada ideal se desactiva (las listas `RLT` y `RLN` quedan vacías, `RL` es siempre `null` y su código queda dormido por si se retoma). La conducción vuelve a ser la de la prueba «sin guías» en todos los circuitos.

La trazada se sigue calculando, sin guías y en todos los circuitos, solo para pintar la marca de goma sobre el asfalto (`RUB`): es decoración y no cambia cómo se conduce. Se resuelve con un punto de cada cuatro para que la carga de la pista apenas se alargue. Se mantienen las mejoras de fluidez de las versiones 97 y 98.

### Versión 100: sentido de giro de los circuitos

Revisado el sentido de los 37 circuitos frente al real. Estaban al revés el **Kartódromo La Hoya** y el **Karting Guadalteba** (se rodaban en antihorario y el trazado real es horario): se ha invertido el orden de sus puntos manteniendo la línea de meta. El resto coincide con su sentido habitual; los antihorarios correctos son Circuito de Levante, Autódromo Paulista, Autodromo del Santerno, Blue Mountain Circuit, Monterey Hills, Florida Speedway, Hoosier Speedway (óvalo) y Karting La Sarthe. Karting Les Alzines es de diseño propio.

### Versión 101: asfalto, pianos y boxes de karting

- **Asfalto**: la textura se genera al doble de resolución (1024 px, 4 px por unidad) con árido visible, paños de reasfaltado de borde difuminado, grietas finas y manchas. La goma de la trazada es un degradado de cinco pasadas en vez de dos bandas, y los bordes de la pista llevan un velo de polvo.
- **Pianos**: sombra sobre la hierba, relieve en diente de sierra (cada bloque arranca en luz y acaba en sombra), media caña central y goma en el lado que se pisa.
- **Boxes sin edificio** (kartódromos): detrás de las carpas hay una explanada de hormigón con valla, furgonetas de equipo, remolques, coches y pilas de neumáticos. `P.pad` es el fondo disponible (76, 48, 26 o 0 u) según quepa sin pisar otro tramo de pista; los árboles que caían encima se quitan. Las carpas son a cuatro aguas, con caras en luz y en sombra.

### Versión 102: asfalto que sigue a la pista

Además de la textura, el asfalto lleva detalle alineado con el trazado (`scn.asf`): paños reasfaltados en distinta época (más oscuros o más claros, cada 160-800 u) con su junta transversal, las dos juntas longitudinales de la extendedora, parches de reparación que siguen la curva y, sobre la trazada, las dos rodadas de goma separadas el ancho del coche (`RUB.t`) en lugar de una sola mancha.

### Versión 103: menos derrape a la vista

El ángulo con que el coche se cruza en curva era de rally (unos 14° al límite del agarre y hasta 34° al colear, por la clase). Ahora es de circuito: 3-5° al límite y 8-17° solo cuando se pasa del agarre. Es solo lo que se ve: velocidades de paso por curva, pérdida de tiempo al colear, salidas de pista y tiempos por vuelta no cambian.

### Versión 104: vuelve el derrape de antes

Se deshace el cambio de la versión 103: el ángulo con que el coche se cruza en curva vuelve a ser el de la 102.

## Versión 105 — Sonido de carrera

- **Ambiente y efectos nuevos**, todos sintetizados (sin archivos): chirrido de neumáticos al ir al límite y al derrapar (más agudo en kart, apagado sobre mojado), viento que crece con la velocidad, lluvia y agua levantada, público en la recta de meta con ovación en la salida y al cruzar la meta, y el motor del rival más cercano.
- **Semáforo con pitidos** (uno por luz y el largo de la salida), **pistolas de ruedas** al parar y antes de salir de boxes, y chasquido de radio antes de cada mensaje del ingeniero.
- **Voz del ingeniero (opcional)**: en Ajustes, Sonido pasa a tener tres estados: No / Sí / Voz. Con «Voz» los mensajes de radio se leen en voz alta con la voz del dispositivo, en el idioma del juego.

## Versión 106 — El ingeniero te pide decisiones

- **Dilemas por radio en plena carrera**: el ingeniero plantea una pregunta con dos botones y 10 segundos de cuenta atrás. Lo que eliges se ejecuta de verdad (pide la parada con el neumático adecuado, cambia el mapa de motor); si no contestas, se sigue en pista.
- **Situaciones**: lluvia inminente según el radar (con probabilidad, y a veces es una **falsa alarma**), pista que se seca, neutralización (parada barata), neumáticos muy gastados, daños (reparar o seguir), adelantar la parada para pasar en boxes al coche que te tapona, y gasolina justa.
- **Balance**: dos vueltas después el ingeniero te dice si la decisión salió bien o mal (posición antes y después).
- La parada pedida aparece en el botón BOXES, así que se puede cancelar. Con la opción «Voz» de sonido, la pregunta se oye.

## Versión 107 — Un paddock que sigue vivo

- **Radio paddock** (Mundo › Diario): tras cada jornada salen historias del resto del mundo: pilotos en racha, debutantes que ganan su primera carrera, luchas por el título, promesas del karting y de la promoción, y lo que se dice de ti según cómo vayas.
- **Retiradas anunciadas**: los veteranos anuncian a mitad de año que es su última temporada, y al acabar se retiran de verdad.
- **Mercado con rumores**: aparecen rumores de fichaje («X quiere a Y; el asiento de Z peligra») que semanas después se confirman («Oficial») o se caen («renueva»). Los fichajes confirmados se ejecutan al cerrar la temporada.
- Las retiradas por sorpresa siguen existiendo, pero son menos frecuentes.

## Versión 108 — Karts con más detalle

- **Imágenes nuevas del kart** (`cars/kart2-*.webp`): el mismo modelo 3D fotografiado al doble de nitidez (celdas de 256 px que abarcan 38 u, 32 giros), con luz más contrastada y sombras más marcadas.
- **Piloto detallado**: mono mate con mangas del color del equipo y franja blanca, botas y guantes oscuros, casco con franjas.
- **Cámara más cerca en karting** (×1,4): el kart ocupa más pantalla y se aprecia el detalle. Como va más despacio que los demás coches, se sigue viendo pista de sobra por delante.
- Herramienta: `herramientas/render-coches/mrender-hq.html` y `mrun-hq.js` (`MODEL=kart N=32 Q='&fr=38&cell=256&hq=1'`).

## Versión 109 — Más nitidez en toda la pantalla

- **Nitidez adaptativa mejorada**: el juego pintaba como mucho a 2 píxeles por punto y, si detectaba un tirón, bajaba la nitidez (hasta 1) y ya no la recuperaba. Ahora empieza en 2,5, le cuesta más bajar cuanto más baja está y al empezar cada carrera vuelve a probar medio punto más arriba.
- **Coches reescalados con filtro de alta calidad**, para que no pierdan detalle al reducirse.
- **Kart más grande en la pestaña Coche.**

## Versión 110 — Kart con iluminación más natural

- Las imágenes del kart se han vuelto a generar con **luz de cielo con sombra** (seis focos tenues repartidos por la bóveda): los huecos entre piezas y el contacto con el suelo quedan oscurecidos de forma suave, y la sombra del sol en el asfalto se calcula aparte para que no se ensucie.

## Versión 111 — Dorsal de cada piloto

- **Todos los coches llevan su número.** El tuyo es el que elegiste; el de cada rival sale de su nombre (siempre el mismo) y no se repite en la parrilla.
- **En el kart va en el carenado frontal**, sobre placa amarilla como en karting (antes solo lo llevabas tú, y detrás del casco). En el resto de categorías sigue detrás del casco.

## Versión 112 — Dorsal del kart como en uno real

- **El número del kart se lee desde delante**, como en la placa frontal de un kart de verdad (visto desde arriba queda invertido respecto a la marcha).
- **La placa de cada rival va a juego con su equipo** (color de acento del equipo y cifra en blanco o negro según contraste), en vez de la placa amarilla igual para todos. La tuya sigue usando los colores que elegiste.

## Versión 113 — Placa reglamentaria en karting

- **En karting todos llevan placa amarilla con número negro**, tú incluido (es lo reglamentario). En las categorías siguientes el dorsal vuelve a ser personalizable: el tuyo con tus colores y el de los rivales a juego con su equipo.
- **La placa ya forma parte del kart**: tiene la forma del carenado frontal (más ancha atrás), con borde y algo de volumen, en vez de un círculo superpuesto.

## Versión 114 — Casco y dorsal más visibles

- **Casco con su diseño real, visto desde arriba.** Antes era un círculo de dos colores; ahora se pinta el dibujo completo elegido en el editor (patrón, franjas y visera con su reflejo), con brillo y sombra para que tenga volumen.
- **Los rivales de karting también llevan casco propio**: colores de su equipo y un dibujo y una visera distintos para cada piloto (salen de su nombre, siempre los mismos).
- **Más grandes que a escala**: el casco y la placa amarilla del kart crecen alrededor de un 35 % para que se lean en pantallas de móvil.

## Versión 115 — Casco de los rivales en todas las categorías

- Los rivales llevan ahora su casco con diseño propio (colores del equipo, dibujo y visera por piloto) también fuera del karting, en todos los coches de cabina abierta. Los GT, al ser cerrados, no lo muestran.

## Versión 116 — Pulido general de menús y pantallas

- **Ambiente de fondo** en todas las pantallas: resplandor rojo, textura diagonal tipo fibra y franja de marca arriba, en lugar del fondo plano.
- **Tarjetas con relieve** (degradado, brillo superior y sombra) y paneles de circuito con rejilla de telemetría y trazado iluminado.
- **Botones** con degradado y destello que los recorre, respuesta al pulsar (se hunden y brillan) y botones secundarios con filo rojo.
- **Títulos** con marca roja inclinada, pestañas seleccionadas con volumen, barra inferior translúcida con resplandor en la pestaña activa y tu fila resaltada en las clasificaciones.
- **Transiciones**: al cambiar de pantalla el contenido entra escalonado; en la portada el logotipo entra deslizándose y la banda de cuadros se mueve.
- **Sonido de menú**: un toque corto en cada botón y dos notas en los botones principales (respeta el ajuste de sonido).
- Se respeta la preferencia del sistema de reducir animaciones.

## Versión 117 — Crear piloto paso a paso

- Al crear el piloto, el botón de abajo ahora dice **Siguiente** y te lleva de Piloto a Dorsal y de Dorsal a Casco. Solo en la última pestaña pasa a ser **Empezar trayectoria**, para que no empieces por error sin haber visto el número ni el casco.

## Versión 118 — Editor de casco y dorsal más visual

- **Diseño del casco**: en lugar de una lista de nombres, miniaturas del casco con cada dibujo pintado en tus colores, por páginas, con el elegido resaltado en rojo.
- **Colores**: tres zonas (Base, Dibujo, Detalle) que muestran el color actual y una carta de pintura con muestras grandes y brillo. Cinco colores nuevos: granate, oro, verde oscuro, azul marino y gris.
- **Visera**: cada opción se ve como una lente tintada con su reflejo.
- **Dorsal**: los estilos se eligen viendo tu número en cada uno, y las muestras de color pasan a ser pastillas con brillo.

## Versión 119 — Miniaturas de casco en 3D

- Las miniaturas de la pestaña Diseño del casco usan ahora el mismo casco 3D que la vista grande (con luz, brillo y visera), no el dibujo plano.
- Se pintan a media resolución y primero las que se ven; las de las otras páginas se preparan por detrás, para que cambiar de color no se note lento en el móvil.

## Versión 120 — Casco más realista

- **Nuevo horneado del modelo 3D** (a 480 px en lugar de 360): luz difusa con sombras propias, reflejos de barniz de un estudio fotográfico (caja de luz arriba, tiras laterales) y oclusión ambiental que oscurece ranuras, juntas y la bisagra. Herramienta en `herramientas/render-casco/hbake.html` + `hbake.js`.
- **Pintura con barniz**: los colores se calculan en luz real (lineal) y llevan encima el brillo blanco del barniz, como un casco de carreras.
- **Visera con su forma real** (trazada del contorno del modelo, con la pestaña hasta la bisagra), franja superior más oscura y reflejo del color de cada visera: las de espejo, iridio o color se distinguen de la oscura.
- **Tornillos de la bisagra** cromados, goma negra en el borde inferior.
- Dibujo del casco sin bordes dentados (posición del modelo suavizada y muestreo con suavizado).

## Versión 121 — Casco 3D en carrera y arreglo del casco blanco

- **Casco en blanco arreglado**: la aplicación guarda las imágenes en caché y, tras la versión 120, en el móvil podía mezclar los mapas antiguos del casco con el código nuevo, y el casco salía lavado en blanco. Los mapas tienen ahora nombres nuevos (`casco/luz3.png`, `casco/pos3.png`), así que no pueden mezclarse.
- **Casco 3D también en carrera**: el casco visto desde arriba usa un horneado cenital del mismo modelo (`casco/luzT.png`, `casco/posT.png`, 192 px) con el mismo sombreado que el menú: barniz, brillo, visera tintada delante y tu dibujo. Lo llevan tú y los rivales.
- La herramienta `herramientas/render-casco/hbake.js` acepta `top` como quinto argumento para generar la vista cenital.

## Versión 122 — El color de detalle se nota

- El color de detalle solo pintaba filetes finos del dibujo (en la mayoría de diseños, menos del 5 % del casco; en «Liso», nada). Ahora pinta también la **placa de la bisagra de la visera**, que siempre se ve, como en los cascos reales.

## Versión 123 — Pantalla de la jornada de pruebas

- Rediseñada la pantalla que aparece al empezar la trayectoria, antes del test: cartel de evento (Pretemporada · Karting · Temporada 1, «Jornada de pruebas»), ficha del piloto con casco y la placa amarilla de karting con tu dorsal, el circuito destacado con el kart del test, y datos de la sesión (3 vueltas, cuenta la mejor, número de pilotos).
- Nuevo bloque **«Lo que te juegas»**: qué equipos te ofrecerán contrato según el puesto (punteros, media parrilla, modestos) con sus logotipos. Los tramos de puestos se calculan con la misma regla que reparte las ofertas al acabar el test.

## Versión 124 — Kart en la recta de meta, desgaste en el test y marcador en mayúsculas

- **Mapa de la jornada de pruebas**: el kart, más pequeño, va sobre la trazada justo pasada la línea de meta (marcada en rojo) y mirando en el sentido de la carrera; se elige el dibujo del kart que corresponde a ese rumbo, como en pista.
- **Desgaste en el test**: el neumático blando se gasta de verdad (en torno a un 6 % por vuelta, más si derrapas) y el marcador muestra el porcentaje que queda.
- **Marcador**: durante el test pone «TESTS» en lugar de «qualy», y todo va en mayúsculas («CRONO», «SALIDA», «QUALY», «SOLO», «LÍDER», neumático).
- En la pantalla previa, «Sesión de clasificación» pasa a ser «Tanda de tests».

## Versión 125 — Mismo desgaste para rivales y jugador en el test

- El desgaste del test ya no depende del estilo de conducción: todos gastan lo mismo, un 6 % por vuelta, solo según la distancia recorrida. Antes la vuelta simulada de los rivales gastaba 3–5 veces más por sus derrapes.
- Los rivales también dan sus 3 vueltas y cuenta la mejor, igual que tú. Antes se tomaba su tercera vuelta, con la goma más gastada.

## Versión 126 — Cambio de carril más fluido y natural

- **Trayectoria en S**: al cambiar de carril el kart ya no se mueve de lado a velocidad constante. Sale suave de su línea, cruza más rápido por el medio y entra suave en la nueva, sin tirones al empezar ni al acabar. El movimiento sigue una curva de tirón mínimo, que va mezclando la línea de origen y la de destino en cada punto de la pista, así que funciona igual en curva.
- **Giro del kart realista**: antes el kart giraba de golpe un ángulo fijo y volvía recto de golpe al acabar. Ahora apunta hacia donde se mueve según su velocidad lateral: gira progresivamente, como mucho unos 12° a mitad del cambio, y se endereza solo, con un leve retraso como el de un volante.
- El cambio dura un poco más que antes, alrededor de medio segundo a ritmo de carrera. Vale igual para ti y para los rivales.

## Versión 127 — Conducción sin «guías»: el kart va adonde apunta

- **Dirección real en el cambio de carril**: se sustituye la curva en S de la versión 126, que movía el kart de lado y giraba el morro con retraso, así que parecía arrastrado. Ahora el morro gira primero, el kart avanza hacia donde apunta, contravolantea al llegar y se asienta con un mínimo pasarse de línea. Es un pequeño modelo de dirección: el ángulo del morro respecto a la línea se acerca al que pide el piloto, y la posición lateral sale de avanzar con ese ángulo. Ajustes en `LK` (lo rápido que busca su línea) y `LA` (lo rápido que mueve el volante).
- **Trazada visible dentro del carril**: los karts ya no van clavados en paralelo al centro de la pista. Cada uno abre antes de la curva, pisa el vértice y vuelve a abrir siguiendo la trazada de goma, unos ±7 px dentro de su carril. Los rivales añaden además un vaivén suave propio, y el morro sigue esa línea. Es solo visual: la física, los adelantamientos y los choques siguen usando el carril, así que el rendimiento y el reglaje no cambian. Con la opción de raíles activada no se aplica.

## Versión 128 — Cambio de carril suave y realista

- El cambio de carril es ahora **una sola maniobra suave de tirón mínimo**: el volante entra poco a poco, el kart cruza y se endereza sin rebotes. Sustituye al controlador de la versión 127, que dejaba pequeños vaivenes al final.
- La maniobra se mide en **distancia**, no en tiempo: si frenas a mitad del cambio, la curva que dibuja el kart no cambia. Dura alrededor de 0,9 s a ritmo de carrera (`LT`).
- El **morro apunta siempre hacia donde avanza el kart**, en la tangente del camino, así que nunca se ve deslizar de lado. El ángulo máximo baja a unos 8–10°.

## Versión 129 — Ofertas sin solapes y fichas de equipo y kart antes de firmar

- **Ofertas tras el test**: la imagen del kart ya no se monta sobre el sueldo. El texto de cada tarjeta deja sitio a la miniatura, y esto vale para todas las tarjetas de equipo.
- **Contrato con tres pestañas**: Contrato, Equipo y Kart (o Coche).
  - **Equipo**: cabecera con los colores, el logo, el puesto en el ranking y el nivel. Debajo, los pilotos actuales, tu compañero (edad y media), su mejor vuelta en el test comparada con la tuya y los patrocinadores.
  - **Kart / Coche**: la imagen del kart y su nivel en motor, aerodinámica, chasis y tracción (de 0 a 5). Indica su punto fuerte y en qué puesto está su kart frente al resto de la parrilla. En tu categoría muestra el desarrollo actual de cada equipo.
- El botón «Firmar el contrato» sigue abajo en las tres pestañas.

## Versión 130 — Pestañas de la trayectoria con tus iconos reales

- **Coche**: la pestaña muestra el coche de tu equipo en tu categoría, visto desde arriba y con el morro hacia arriba, usando el mismo dibujo que en pista (kart, F4, F1, GT, Indy). Cambia solo cuando cambias de equipo o de categoría.
- **Casco**: tu casco 3D, el mismo modelado del editor, con tu diseño, colores y visera.
- **Equipo**: el escudo del equipo en el que estás.
- Las pestañas que no están activas se ven algo más apagadas; la activa, a todo color y con brillo. Las demás pestañas mantienen su icono.

## Versión 131 — Tu casco 3D en el marcador de carrera

- El marcador superior de carreras, clasificaciones y tests lleva a la izquierda tu casco 3D, el mismo del editor, con un halo suave del color de tu equipo. Solo sale en Trayectoria y en los tests, no en Modo libre.
- En pantallas estrechas (400 px o menos) el casco y las cifras se reducen un poco, y las columnas se reparten según su contenido. Así caben «CRONO», «SALIDA» y tiempos de más de un minuto sin cortarse; antes, en 360 px, los tiempos largos ya se cortaban.

## Versión 132 — Menú de carrera tipo «briefing» y mapa de circuito profesional

- **Mapa de circuito nuevo** (`trackMap`): asfalto con borde, los tres sectores en su color (S1 rojo, S2 azul, S3 amarillo) con sus cortes, línea de meta a cuadros, flecha del sentido de marcha y curvas numeradas. Las curvas se detectan solas a partir del trazado (tramos que giran más de 28° hacia el mismo lado). Se usa en la pestaña Carrera, en Circuito, en el programa de probador y en Modo libre.
- **Pestaña Carrera rediseñada**: cartel «Ronda X de N», bandera del país y nombre del circuito en grande, vueltas destacadas, y junto al mapa una columna con número de curvas, vuelta aproximada y desgaste.
- **Tira de la temporada**: una casilla por carrera con tu resultado (oro, plata y bronce para el podio, «AB» si abandonaste) y la de hoy resaltada. Para esto se guarda tu puesto de cada carrera (`SV.rp`); las partidas anteriores muestran «—» en las carreras ya corridas.
- **Lucha del campeonato**: el piloto que tienes justo delante y el de detrás en la general, con los puntos de diferencia. En la primera carrera indica pilotos y carreras de la temporada.
- **Cabecera más compacta**: el nombre cabe en una línea, Guardar y Salir van apilados, y campeonato, puntos y dinero pasan a una tira fina. Así el mapa gana casi el doble de altura.
- La pestaña Circuito añade el mapa encima de las barras de rendimiento.

## Versión 133 — Claves del circuito en palabras y campeonato con logos, pilotos y equipos

- **Pestaña Circuito**: fuera las barras y los números. Ahora dice qué tipo de circuito es («Circuito de curvas rápidas») y ordena las cuatro partes del coche de más a menos importante, cada una con su etiqueta (Clave, Importante, Ayuda, Cuenta poco) y el tiempo que da por vuelta al máximo nivel. Debajo, un consejo: qué mejorar primero y cuánto puedes ganar aún (`circKeys`).
- **Pestaña Campeonato**: cada fila lleva el logo del equipo, y hay un selector Pilotos / Equipos. La clasificación de equipos suma los puntos de sus pilotos y resalta el tuyo.
- Arreglado un desborde de 4 px en la pantalla de contrato en móviles de 640 px de alto.

## Versión 134 — Campeonato a pantalla completa y franja amarilla sin tapar el puesto

- La lista del campeonato (pilotos y equipos) se estira hasta ocupar todo el hueco libre: se mide la pantalla una vez y se añaden las filas que quepan, así que en móviles altos salen más pilotos por página.
- El número de puesto se separa de la franja amarilla que marca tu fila; antes quedaba pegado y medio tapado. Vale para todas las tablas del juego.

## Versión 135 — Mapa del circuito por zonas del coche

- En la pestaña **Circuito** el mapa ya no repite los sectores (siguen en Carrera): cada tramo se pinta según la parte del coche que trabaja ahí. Rojo, motor (rectas a fondo); azul, aerodinámica (curvas rápidas); amarillo, chasis (curvas lentas); verde, tracción (salida de las curvas lentas).
- La lista de claves usa esos mismos colores en el número y el nombre, así que hace de leyenda del mapa. La importancia va en la etiqueta («Clave» resaltada en blanco).
- Las zonas se calculan con la curvatura real de la pista y la velocidad del coche de tu categoría (`trackMap(i,1)`), así que el mismo circuito cambia de un kart a un F1.

## Versión 136 — Pestaña Coche rediseñada

- **Cabecera del coche**: categoría y equipo en grande, tus puntos de desarrollo, la imagen del coche con un halo del color del equipo y, al lado, tres datos: su puesto entre los coches de la parrilla, el nivel total (de 20) y la diferencia con el mejor.
- **Mejoras**: cada parte lleva su color (los mismos del mapa de Circuito), para qué sirve y lo que pesa en la próxima carrera («Clave aquí», «Importante aquí»…). La mejora más rentable para ese circuito va marcada con una estrella cuando decides tú.
- **Equipos**: logo de cada equipo y los cuatro niveles en casillas de color con cabecera (MOT, AER, CHA, TRA), más el total. Antes eran cuatro números sueltos.
- **Ayuda**: los nombres de las partes en su color.
- En móviles bajos (700 px o menos) se ocultan las descripciones y el tercer dato para que todo quepa sin desplazarse.

## Versión 137 — El coche muestra sus mejoras

- En Coche › Mejoras, la imagen del coche lleva cuatro **zonas que brillan según su nivel**: motor detrás, aerodinámica en el morro, chasis en el centro y tracción en las ruedas traseras, cada una en su color. A nivel 0 la zona queda apagada.
- Cuatro **etiquetas** en las esquinas señalan cada zona con una línea y dicen su nivel. Tocar una etiqueta resalta su mejora en la lista; al comprar un nivel, la zona da un destello.
- Debajo del coche van tu dorsal y tu nombre, sobre un marco de box.
- Las posiciones se adaptan a cada tipo de coche (kart, monoplaza, GT). En pantallas muy bajas se ocultan las etiquetas y quedan solo los brillos (`carZones`).

## Versión 138 — Pretemporada: filosofía del coche y tests

- Al empezar cada temporada en F4, Fórmula GP, GT e Indy (no en karting ni de probador) la pestaña Carrera abre con la **pretemporada**.
- **Filosofía del coche**: se elige hacia dónde va el coche nuevo. Motor, aerodinámica, chasis o tracción dan +2 niveles en esa parte y −1 en su contraria (motor↔aerodinámica, chasis↔tracción); «Equilibrado» da +1 en la más floja. Arriba se ve qué parte manda en cada carrera del calendario y cada opción enseña cómo quedaría el coche.
- Decide el piloto n.º 1. Si eres n.º 2, elige tu compañero (lo que más pide el calendario) y tú solo confirmas.
- Los equipos rivales también orientan su coche hacia su punto fuerte (`teamUps` con `SV.psd`).
- **Tests**: dos en F1, GT e Indy y uno en F4, en los primeros circuitos del calendario, a una vuelta lanzada con el coche nuevo. Batir el tiempo objetivo del equipo da 2 puntos de desarrollo; al acabar sale la tabla de tiempos con un coche por equipo. Se pueden saltar (+1 punto por test).
- Estado en `SV.ps` (`st` 0 filosofía, 1 tests); funciones `psHTML`, `psCal`, `applyDir` y acciones `psdir`, `pstest`, `psskip`, `psnext`.

## Versión 139 — Logo del equipo en la pestaña Coche

- La cabecera de Coche › Mejoras lleva el logo del equipo a la izquierda del nombre.

## Versión 140 — Etiqueta legible en equipos de color claro

- En la cabecera de Coche, la etiqueta de categoría va sobre el color del equipo: si ese color es claro, el texto pasa a oscuro (`inkOn`).

## Versión 141 — El dorsal pasa a la pestaña Piloto

- El apartado **Dorsal** (estilo y colores del número) sale de Casco y entra en Piloto, entre Stats e Imagen. Casco queda con Diseño, Colores, Visera y Patrocinadores.
- La cabecera de Piloto muestra tu dorsal con su diseño; la experiencia para repartir va dentro de Stats.

## Versión 142 — Valoración automática en lugar de stats

- Desaparecen las cuatro stats del piloto (ritmo, qualy, regularidad, adelantamiento) y la experiencia para repartir. Tu coche ya no recibe agarre, margen ni rebufo extra por ellas: en la trayectoria se conduce igual que en carrera libre y el tiempo depende de ti y de las mejoras.
- En su lugar hay una **valoración** (50–99) que se mueve sola (`myVal`, `addVal`): ganar +0,9, podio +0,6, entre los diez primeros +0,25, peor −0,2, abandono −0,4; ±0,2 según acabes delante o detrás de tu compañero. También suman los tests de pretemporada batidos (+0,3), las sesiones de probador, el entrenamiento (+0,3) y el simulador (+0,5 por temporada).
- Cada categoría tiene techo (su exigencia + 8): las subidas se frenan al acercarse, así que para seguir creciendo hay que ascender. La edad suma un punto por temporada hasta los 25 y lo resta desde los 34.
- La valoración sigue contando para ofertas y sueldos, como antes la media. Las partidas guardadas se convierten solas: media de las stats más un cuarto de punto por experiencia sin gastar.
- **Piloto** abre con la **Ficha**: valoración, nivel (Novato… Leyenda), tendencia de la temporada, lo que piden en la categoría siguiente, resultados del año, afición, equipo, personalidad, rivales y trayectoria. Quedan seis apartados (Ficha, Dorsal, Camino, Vitrina, Logros, Ayuda).
- Tras cada carrera el resumen muestra cuánto ha subido o bajado la valoración.
- **Inglés mucho más rápido al arrancar**: el traductor recorría también el código de la página (medio millón de caracteres) y tardaba unos 30 s en abrir el juego en inglés; ahora se salta `<script>` y `<style>` y abre en torno a un segundo.

## Versión 143 — Icono de Piloto y pestaña Equipo rediseñada

- **Icono de Piloto** en la barra inferior: un busto con el mono en los colores de tu equipo y tu casco puesto, en lugar del volante plano (`tabIco`).
- **Equipo** sigue el diseño de Coche: cabecera con logo, categoría y nombre, y el puesto en el campeonato de equipos. Dentro, el **duelo con tu compañero** (cascos, rol, valoración, puntos, diferencia y barra de reparto) y a la derecha los puntos del equipo, su nivel en la parrilla y tu relación con él.
- Debajo: dinero, sueldo y fin de contrato; patrocinadores con las primas por victoria y podio; y el entrenamiento.
- De probador se muestra el titular en lugar del duelo de puntos.

## Versión 144 — Volante 3D de tu categoría en el icono de Piloto

- El icono de Piloto de la barra inferior es ahora el **volante de la categoría en la que corres**, modelado en 3D: aro redondo de kart con radios de aluminio y cuentavueltas; volante de F4 con empuñaduras cerradas; el de Fórmula GP con pantalla grande, botones de colores y mandos giratorios; el de GT con base plana; y el de Fórmula América con empuñaduras abiertas. Cambia solo al subir de categoría.
- Imágenes en `volantes/*.webp` (320 px, fondo transparente). Se generan con `herramientas/volantes/` (`wheel.html` modela con three.js y `mkwheel.js` lo renderiza con Playwright).

## Versión 145 — Volantes de frente

- Los volantes del icono de Piloto se ven ahora totalmente rectos y planos, de frente, sin inclinación (`volantes/*-f.webp`; los archivos cambian de nombre para que la copia guardada en el móvil no enseñe los antiguos).

## Versión 146 — Pestaña Mundo rediseñada

- **Cabecera por categoría** (en Clasif., Result., Pilotos y Leyendas): logo y color del equipo líder, jornada en curso, nombre del campeonato, número de pilotos, el líder (o el favorito si aún no ha empezado) y, dentro, el selector de categoría.
- **Clasificación**: logo de cada equipo en lugar del punto de color y la diferencia de puntos con el líder.
- **Resultados**: cada carrera con su número, la bandera del circuito, el podio y el ganador con el logo de su equipo; la próxima carrera va marcada y las pendientes atenuadas.
- **Pilotos**: puesto, logo del equipo y valoración en una casilla de color según el nivel.
- **Diario**: debajo del periódico, una tarjeta de Radio paddock con las dos últimas historias; al tocarla se abre la lista completa.

## Versión 147 — Parrillas inspiradas en la realidad (temporada 2026)

- **Fórmula GP** sigue la parrilla de F1: once equipos y sus dos pilotos, con nombres inventados pero reconocibles (Scuderia Rossa, Taurus Racing, Silberpfeil, Papaya Racing, Ashton Green, Écurie Alpes, Grove Racing, Taurus Junior, Hawke Racing, Vierring Werk, Detroit Crest GP), colores de cada equipo y nivel de coche según el orden real.
- **GT** se basa en el GT World Challenge Europe (Team WRB, Eifel Grello, AF Corsa, Boutin VDS, Garage 95, Comtoyo Racing, GRT Toro, Tentativo Racing, Iron Ladies, Hauptmann Racing) y **Fórmula América** en la IndyCar (Gianelli Racing, Team Penrose, Arrow Papaya, Andrada Global, Mayer Shanks Racing, Rayhall Racing, Carpentier Racing, Foyle Racing, Dale Coin Racing), con tres pilotos por equipo.
- En esas tres categorías cada piloto tiene **ficha propia** (edad, nivel, títulos y temporadas) y corre en su equipo, en lugar de repartirse al azar (`dv` en cada equipo; `genWorld`).
- **Karting y F4** usan nombres de equipos reales (Tony Kart, CRG, Birel ART, Kart Republic, Parolin, Energy Corse, Sodikart, Kosmic, Praga, Exprit; Prema, Campos, MP Motorsport, Van Amersfoort, US Racing, R-ace GP, Rodin, Jenzer, Drivex, Monlau) con pilotos inventados, porque los reales son menores.
- Escudos y decoraciones son propios (no se copian logos ni diseños oficiales). Las 50 hojas de coches se han vuelto a renderizar con los colores nuevos (`cars/*r.webp`).
- Todo sale de `herramientas/equipos/parrilla.py`, que reescribe los equipos en el juego y en la herramienta de render.
- Las partidas ya empezadas conservan sus pilotos; los nombres y colores de equipo cambian al momento. La parrilla completa se ve al empezar una trayectoria nueva.

## v148 — Fórmula 1, IndyCar, nombres más cercanos y escudos nuevos

- Las categorías pasan a llamarse **Fórmula 1** e **IndyCar** (antes «Fórmula GP» y «Fórmula América»).
- Nombres de equipos y pilotos de Fórmula 1, GT e IndyCar mucho más parecidos a los reales, a una o dos letras de distancia (Scuderia Ferrano, Red Bold Racing, McLauren, Verstapen, Hamilten, Noris, Team Penski, Chip Ganazzi Racing…). Siguen sin ser los nombres reales.
- Escudos rehechos: `logo()` lee `t.lg=[forma, composición, emblema, texto, bandera]`, con 12 formas, 7 composiciones (monograma, emblema, anillo, diagonal, franjas, rótulo y mitades), 22 emblemas y bandera del país opcional. Cada equipo tiene su combinación definida en `herramientas/equipos/parrilla.py`.
- Las hojas de coches no se han vuelto a dibujar: los colores no cambian y solo varían unas siglas minúsculas en la carrocería.

## v149 — Pilotos con inicial, palmarés inspirado en el real y coches con las siglas nuevas

- Los pilotos de Fórmula 1, GT e IndyCar llevan inicial y apellido (M. Verstapen, L. Hamilten, A. Palau, R. Marcielo…), como en las pantallas de tiempos.
- El palmarés de las tres categorías profesionales hasta 2025 ya no es aleatorio: sigue a los campeones reales año a año con nombres parecidos (`HIST`), y las leyendas tienen su etapa (`HLEG`). A partir de 2026 la historia la escribe la partida.
- Las partidas empezadas antes se convierten solas al abrirlas (`regrid()`, marca `SV.gv=2`): los pilotos de las categorías profesionales pasan a ser los nuevos y el palmarés se rehace conservando los campeones de las temporadas ya jugadas.
- Hojas de coches de Fórmula 1, GT e IndyCar redibujadas con las siglas nuevas (`cars/*s.webp`).

## v150 — Coches de Chip Ganazzi y Team VRT corregidos

- Chip Ganazzi Racing pasa a ser rojo con morro blanco y Team VRT blanco con franja azul, como el color de su equipo (antes dominaba el color secundario). Hojas nuevas `cars/indy-0t.webp` y `cars/gt-0t.webp`; sus escudos cambian de color secundario en consecuencia.

## v151 — Vuelta a equipos, pilotos e historia inventados

- Se retira la parrilla inspirada en la realidad (v147-v150): vuelven los equipos y pilotos inventados de la v146 en las cinco categorías, con sus coches, y el palmarés vuelve a ser inventado.
- Se conservan los nombres de categoría «Fórmula 1» e «IndyCar» y el sistema de escudos nuevo: cada equipo inventado tiene ahora su propio `lg` (forma, composición, emblema, texto y bandera) en `TEAMS`.
- Las partidas que se abrieron con la parrilla realista (`SV.gv===2`) se convierten al abrirlas: sus pilotos profesionales pasan a ser inventados y el palmarés se rehace conservando las temporadas jugadas.
- `herramientas/equipos/parrilla.py` se elimina; queda en el historial de git.
- La historia de cada categoría arranca el año en que nació su campeonato real (`HS`: karting 1964, Fórmula 4 2014, Fórmula 1 1950, GT 1997, IndyCar 1996), con campeones, leyendas, estadísticas y equipos de época (`OLDT`, ya desaparecidos) inventados. Las partidas existentes rehacen su palmarés al abrirse (`SV.gv=4`) conservando las temporadas jugadas.

## v152 — Nacionalidad y estadísticas completas de los pilotos

- Cada piloto del mundo tiene nacionalidad (`natOf(nombre)`: la marca el apellido cuando es claro; si no, un país hispanohablante fijo para ese nombre) y se ve con su bandera en Mundo › Pilotos, en el muro de campeones y en las fichas.
- Fichas de piloto en activo y de leyenda con las estadísticas completas (`statG`): títulos, temporadas, carreras, victorias, podios, poles y vueltas rápidas.
- Poles y vueltas rápidas nuevas: `d[15]` y `d[16]` en los pilotos del mundo, `q` y `f` en las leyendas y `cnt('fl')` para ti. Se suman en cada carrera (jugada o simulada) y, para lo anterior, se estiman a partir de las victorias (`dPF`, `lPF`).
- Tu fila del muro de campeones también abre tu ficha.

## v153 — Puntuación y casco propio de cada piloto en todas partes

- Cada piloto aparece con su puntuación (`vch(rateAny(cat,nombre))`): la actual si corre y la media de su carrera si es leyenda (`l.v`). Se ve en Mundo › Clasif., Pilotos, muro de campeones, campeones por año, fichas y en las tablas de clasificación y resultado de tus carreras.
- Cada piloto tiene su propio casco (`drvHelm(nombre)`, fijo para su nombre), que conserva cuando se retira y pasa a leyenda. Sustituye al casco genérico con los colores del equipo en listas, fichas, podio, rueda de prensa y en el duelo con tu compañero.

## v154 — Listas de pilotos y leyendas sin retardo

- Los cascos de las listas (Pilotos, muro de campeones y campeones por año) usan la versión vectorial ligera (`helmetSvg`) en lugar del casco 3D, que se generaba para todas las filas de todas las páginas y dejaba la pantalla bloqueada varios segundos. El casco 3D queda para las fichas.

## v155 — Gráficos «Baja» y carrera más ligera

- Ajustes › Gráficos: «Alta» (como hasta ahora, con nitidez adaptativa) o «Baja», que dibuja la carrera a 1,25 px por punto como máximo y sin la textura grande del césped ni el brillo y la viñeta.
- En «Alta», el brillo y la viñeta se pintan con una sola imagen pequeña en lugar de dos degradados a pantalla completa, y se quitan solos (junto con la textura grande) cuando la nitidez adaptativa baja a 1,5 o menos.
- La nitidez adaptativa reacciona antes (por debajo de ~43 fps) y, si ha tenido que bajar en una carrera, la siguiente ya no vuelve a probar más arriba.
- Medido en carrera: la versión actual rinde igual que la v146, así que los cambios recientes no han empeorado la conducción.

## v156 — Cada circuito con su paisaje

- Cada trazado tiene ahora el entorno del sitio real en el que se inspira (tabla `ENV`): usos del suelo por parcelas (cultivos, bosque, ciudad, urbanizaciones, polígonos, aparcamientos, viñas, frutales/olivos, golf), agua (mar con puerto, río, lagos) y aeródromos.
- Ejemplos: el urbano del Rocher con ciudad de tejados y puerto con yates; Pacific Shoreline y Bayfront con bahía, centro urbano y palmeras; Florida Speedway y Paulista con lago interior; Santerno con el río y la ciudad al otro lado; Parco dentro de un bosque con la ciudad alrededor; Hoosier con campo de golf dentro del óvalo; Ardennes, Eifelring, Badenring y Kempen rodeados de bosque; Toscano con viñas y olivos; Guadalteba entre olivares; Levante entre naranjos y polígonos; Highlands, Mistral y Towcester junto a una pista de aviación.
- La ciudad, el bosque, los polígonos y los aparcamientos llegan hasta el guardarraíl (las parcelas se parten en trozos pequeños junto a la pista); los cultivos siguen quedando lejos.
- Dos árboles nuevos dibujados a mano: palmera y olivo/eucalipto.
- Es una recreación del tipo de paisaje, no una copia de la foto aérea. En gráficos «Baja» el agua se pinta sin el degradado de orilla.

## v157 — Casco 3D en las tablas

- Las tablas de Pilotos, el muro de campeones y los campeones por año vuelven a mostrar el casco 3D de cada piloto (`helmT`). Se genera en miniatura y por detrás, primero la página visible y luego el resto a ratos cortos; mientras tanto se ve el dibujo plano, así que la lista se abre sin espera. Se guardan hasta 420 miniaturas.

## v158 — Garaje de clasificación

- La tabla de tiempos del garaje muestra el logo de cada equipo en lugar del punto de color.
- El número de filas se calcula con el hueco real que queda hasta los botones y las filas se reparten para llenarlo justo, sin espacio muerto ni desplazamiento.
- El minimapa se mueve en cada fotograma (antes daba un salto cada cuarto de segundo): el reloj del garaje avanza de forma continua y la tabla se repinta una vez por segundo.

## v159 — Carrera más fluida: el suelo en baldosas

- Todo lo que no cambia de un fotograma a otro (césped, parcelas, agua, pista, pianos, escapatorias, público y sombras de árboles) se pinta una sola vez en baldosas de 512 px (`GT`, `gtTile`, `drawGround`) y después solo se pegan. Antes se repintaba entero 60 veces por segundo y era más de la mitad del coste de cada fotograma.
- Las baldosas de alrededor se preparan por adelantado (dos por fotograma como mucho) y, durante el semáforo, las de la zona de salida. Se guardan hasta 64 y se reciclan. Con la cámara lejos (vista completa) se pinta directo, como antes.
- Las marcas de derrape y la calle de boxes se siguen pintando en vivo encima.
- Las sombras de nubes se quitan en gráficos «Baja» o cuando la nitidez adaptativa ha bajado a 1,5 o menos.
- Medido en el banco de pruebas (sin tarjeta gráfica, 30 coches): de 54–70 ms por fotograma a 38–40 ms.

## v160 — Asfalto, gradas y público más realistas

- Público: ya no son cuadraditos de colores. Cada espectador se dibuja con hombros, cabeza (pelo o gorra) y sombra; en las gradas van sentados fila a fila sobre el graderío de hormigón (huella, contrahuella en sombra y asientos), y en los taludes de las curvas están de pie en grupos sobre tierra pisada.
- Gradas: pasillos con escalones, vomitorios y barandilla en la tribuna de meta; en las de curva, andén de hormigón delante, vallas publicitarias y la sombra de la cubierta sobre las últimas filas.
- Pianos con la pintura gastada y sucia (`PAT.wear`), puzolana con las marcas del rastrillo y césped con las calvas secas mucho más suaves.
- Sin coste en carrera: todo esto va en las baldosas del suelo, que se pintan una sola vez.

## v161 — Personas, árboles y bosque con mucho más detalle

- Personas: cada espectador se dibuja desde arriba con piernas, torso, brazos (manga o piel) y cabeza (pelo, gorra con visera o calva), con ropa de colores corrientes y su sombra. En la grada van sentados en asientos de plástico (los vacíos se ven); en los taludes están de pie en corrillos, con sombrillas y alguna bandera. Van algo más grandes que a escala real para que se distingan.
- Árboles: ya no son imágenes planas. Cada especie se genera con volumen (ramas en cúpula y cientos de racimos de hojas ordenados por altura, iluminados según hacia dónde miran y con sombra propia): chopo, roble, fresno, abeto en pisos de ramas, pino/encina, palmera con foliolos, olivo/eucalipto y arbusto. Los ejemplares pequeños pasan a ser arbustos.
- La sombra de cada árbol es su propia silueta, difuminada y alargada hacia donde cae el sol.
- El suelo de los bosques, los frutales, los olivares y los jardines se pinta con esos mismos árboles en lugar de círculos.
- Las imágenes `img/dec/arbol-*.png` ya no se cargan.

## v162 — La bandera del público es la del país del circuito

- Las banderas que lleva el público de pie ya no son siempre la española: se dibuja la del país de cada circuito (España, Italia, Bélgica, Francia, Reino Unido, Portugal, Alemania, Mónaco, Japón, Brasil, Estados Unidos y Australia). El circuito sin país asignado lleva bandera de cuadros.

## v163 — Césped y asfalto rehechos

- Césped: la textura ya no es una mancha borrosa. Se pinta con miles de briznas cortas peinadas hacia un lado, matas con su sombra, calvas de tierra seca y alguna florecilla, con el color de cada circuito. Las manchas amarillas grandes se han suavizado.
- Junto a la pista hay franjas de siega paralelas al trazado, como en los circuitos reales. Se quita el rayado vertical fijo que tenía antes todo el césped.
- Asfalto: se ve el árido (piedras claras de varios tamaños con su sombra y poros), y a lo largo de la pista hay vetas de rodadas pulidas y franjas más claras que siguen las curvas. Los bordes quedan algo más polvorientos.
- Se quitan de la textura los rectángulos de reasfaltado que se repetían sin seguir la pista; quedan los parches y juntas que sí van alineados con ella.

## v164 — Conducción más fluida: menos tirones y menos trabajo por fotograma

Medido en una carrera de 15 s (navegador sin tarjeta gráfica, antes → después): circuito de bosque 23 → 45 fotogramas por segundo y 63 → 8 tirones de más de 50 ms; circuito mediterráneo 43 → 50 y 30 → 2.

- Los árboles que no pueden asomar sobre la pista (más del 90 %) se pintan una sola vez en el suelo en lugar de en cada fotograma. Los de bosque denso ya no llevan sombra propia y hay algo menos de ellos (el suelo del bosque ya dibuja arbolado).
- El suelo se prepara por baldosas: ahora como mucho una nueva por fotograma, y se adelantan las de la pista que tiene el coche por delante, así rara vez falta alguna al llegar. Solo si la cámara salta de golpe se hacen todas a la vez.
- La viñeta y la luz cálida de la pantalla las pone el navegador encima del lienzo; antes se repintaban a pantalla completa en cada fotograma.
- Las sombras de nubes quedan pintadas en el suelo (ya no se mueven).
- La nitidez máxima de dibujo baja de 2,5 a 2 puntos por píxel (un 36 % menos de píxeles en móviles de mucha densidad) y la bajada automática salta antes: cuando no se llega a unos 49 fotogramas por segundo.
- El paso de tiempo entre fotogramas se suaviza, para que pequeñas variaciones no se noten en el movimiento del coche y la cámara.

## v165 — Arranque mucho más rápido

Medido con el procesador frenado 4× (simulando un móvil lento): el menú queda listo en 1,1 s en vez de 4,5 s.

- Las texturas (césped, asfalto, público, árboles y sus sombras) y el decorado del circuito ya no se generan antes de mostrar el menú, donde no se usan. Se preparan a ratos con el menú ya en pantalla; si se entra a pista antes de que acaben, se terminan en ese momento.
- Al cambiar de circuito en los menús solo se calcula el trazado; el decorado se prepara después, en un rato libre, o al entrar a pista.
- La tipografía de Google ya no bloquea el primer pintado: la página sale con la letra del sistema y cambia a la suya al llegar.

## v166 — Pantalla de resultados y entrega de trofeos rediseñadas

**Resultados**
- Cabecera con tu puesto en una placa grande (oro, plata o bronce si es podio) y una línea con lo esencial: desde dónde salías, puestos ganados o perdidos y a cuánto del ganador.
- Los cuatro datos de la carrera (puntos, desarrollo, valoración y primas) van en una sola fila compacta.
- En trayectoria se quita el cajón de podio, que se repetía en la pantalla siguiente.
- La tabla lleva el logo de cada equipo en lugar de un punto de color, marca con «VR» al autor de la vuelta rápida y ocupa todo el alto libre: caben tantas filas como permita la pantalla (9 en un móvil de 412×892, antes 5).
- Los pilotos que aún rodaban al salir la pantalla ya no ponen «en pista»: se estima su diferencia con lo que les falta de vuelta.
- En modo libre el podio muestra el casco 3D de cada piloto; en pantallas pequeñas se quita si no deja sitio para cinco filas.

**Entrega de trofeos**
- El podio ocupa toda la pantalla: cascos y trofeos más grandes, bandera del país de cada piloto, logo del equipo y tiempo o diferencia en cada cajón, con un foco de luz detrás.
- Si estás en el podio, tu cajón va resaltado y debajo aparecen tus puntos, desarrollo y primas.

## v167 — Medias alineadas en las tablas y textos nuevos en inglés

- En todas las tablas con la media del piloto (parrilla de clasificación, resultado de clasificación, resultado de carrera, clasificación del campeonato, muro de campeones y palmarés) la media va ahora en su propia columna, alineada en todas las filas, y el equipo empieza siempre en el mismo punto.
- El resultado de clasificación muestra el logo del equipo en lugar del punto de color, igual que el de carrera.
- La marca de vuelta rápida pasa a la columna del tiempo (y en inglés pone «FL»).
- Traducidos al inglés los textos nuevos de resultados y entrega de trofeos («Carrera terminada», «Salías P…», «primas», «Puntos extra», etc.). La diferencia con el ganador se escribe ahora «+1,87 s respecto a …».

## v168 — Carrera más estable: sin tirones al preparar el suelo y sin perder nitidez por un tirón

- La nitidez ya no baja por tirones sueltos. Antes, un tirón hacía bajar la nitidez; bajarla obligaba a rehacer todo el suelo, eso daba más tirones y la nitidez volvía a bajar. Ahora cambiar de nitidez no rehace el suelo, los fotogramas en los que se prepara suelo no cuentan, hace falta que vaya lento de forma sostenida (3 s o más por debajo de unos 42 fotogramas por segundo) y tras una bajada hay una tregua.
- El suelo se prepara en baldosas más pequeñas (256 px en vez de 512) y cada una en tres etapas repartidas entre fotogramas, trabajando unos 3 ms por fotograma en la pista que el coche tiene por delante, hasta muy lejos si hay sitio. En la prueba, solo un 1–2 % de los fotogramas necesitó terminar una baldosa con urgencia.
- Caben guardadas las baldosas de casi toda la vuelta, así que desde la segunda vuelta apenas hay que pintar suelo.
- Fotograma más lento medido en 15 s de carrera (navegador sin tarjeta gráfica): de 112 a 52 ms en el circuito mediterráneo y de 172 a 64 ms en el de bosque.

## v169 · Crear piloto, boxes más naturales y pantalla de carrera nueva

- **Crear piloto**: la pantalla ya cabe entera en móviles de 412×892 (y en 360×640, 390×760, 393×852, 412×915 y 430×932) sin desplazamiento en ninguna de sus tres pestañas.
- **Boxes**: el coche ya no gira en ángulo recto. Empieza a abrirse hacia el carril de boxes 150 unidades antes de la entrada, el morro sigue la trayectoria real, se endereza al llegar a su caja y vuelve a pista con una curva suave. Si no hay hueco para reincorporarse, frena progresivamente al final del carril.
- **Pantalla de carrera**: paneles con degradado, borde fino y esquinas redondeadas; posición con corte en diagonal; barras más finas.
- **Más información en carrera**:
  - La torre de posiciones muestra el **neumático de cada piloto** (letra y color del compuesto) y sus paradas.
  - Las líneas ▲ (el de delante) y ▼ (el de detrás) muestran su compuesto y la **vida que le queda** a su neumático, o «BOX» si está parando.
  - La diferencia se pinta en **verde** si la tendencia te favorece (recortas al de delante o te alejas del de detrás) y en **rojo** si no.
- Los textos de la pantalla solo se reescriben cuando cambian (menos trabajo por fotograma).

## v170 · Mensaje del ingeniero sin tapar BOXES y menos trabajo durante la carrera

- **Mensaje del ingeniero**: en pantallas bajas (menos de 740 px de alto en vertical) el mensaje y el aviso de debajo se colocan a la derecha de los botones BOXES / MAPA / DRS en lugar de encima.
- **Menos lag en carrera**. Midiendo se vio que el suelo no llegaba nunca a estar «ya preparado»: se pintaban entre 20 y 30 trozos nuevos por segundo durante toda la carrera, y en cada uno se trazaba la pista entera de alrededor.
  - Los trozos de suelo vuelven a ser grandes (512 px) pero se siguen preparando por etapas: la pista se traza unas 4,5 veces menos (de ~450 a ~100 trozos en 15 s de carrera).
  - Solo se prepara por adelantado la franja que de verdad va a verse, y como mucho dos etapas por fotograma.
  - Se guardan menos trozos en memoria (los de pantalla y los de los próximos metros), porque guardar más no evitaba repintar.
  - El lienzo del juego es opaco, lo que ahorra mezcla al componer la pantalla.
  - Fotograma más lento medido en 15 s (navegador sin tarjeta gráfica): de 56 a 34 ms en el circuito mediterráneo. La nitidez no cambia.

## v171 · Estilo de vida ilustrado

- La pestaña **Estilo de vida** (Equipo) deja de ser una lista de texto: cada compra es una tarjeta con su ilustración (simulador, preparador físico, mánager, deportivo, fundación benéfica, ático en la costa y yate).
- El precio va en una etiqueta sobre la ilustración (apagada si no te llega el dinero) y lo que ya es tuyo se marca con borde verde y «✓ Tuyo».
- Los efectos se leen de un vistazo en etiquetas de color: verde lo que suma, rojo lo que resta (el yate y el equipo), azul los efectos sobre la carrera.
- Una tarjeta resumen muestra el mantenimiento por temporada y cuántas compras tienes de las siete.
- Las tarjetas se adaptan a la altura: en un móvil de 412×892 caben las ocho sin pasar página; en 360×640 van seis y dos.
- Textos nuevos traducidos al inglés.
- Limpieza: se retiran del repositorio 62 capturas de prueba (`fit_*.png`) que se habían colado en la v147.

## v172 · Estilo de vida con fotografías

- Las tarjetas de **Estilo de vida** llevan ahora fotografías reales en lugar de dibujos: volante de competición (simulador), gimnasio (preparador físico), apretón de manos (mánager), superdeportivo, corazón en las manos (fundación), apartamentos frente al mar (ático) y yate.
- Las fotos están en `img/vida/` (520×250, unos 25 KB cada una). Son del conjunto Open Images, con licencia Creative Commons Atribución 2.0; autores y enlaces en `img/vida/CREDITOS.md`.

## v173 · Créditos de las fotos en Ayuda

- La pestaña **Ayuda** de Equipo incluye los créditos de las fotografías del estilo de vida (autores y licencia CC BY 2.0). El detalle con enlaces sigue en `img/vida/CREDITOS.md`.

## v174 · Patrocinadores renovados: marcas, logos y objetivos

**Marcas y logos**
- Catálogo nuevo de 42 marcas inventadas (`BRD`), cada una con su sector, sus colores, su símbolo y su rotulación; `blogo(nombre, tamaño)` dibuja la placa con el logo.
- Tres niveles: comercios de la zona (Talleres Rueda, Pizzería Vesubio, Karting Levante…), marcas nacionales (Gripo, Tecmar, Brava…) y multinacionales (Aerolink, Solaris, Atlas Bank…).
- Los equipos ya no llevan los nombres generados de antes: cada uno tiene un patrocinador principal y tres secundarios del nivel de su categoría (comercios locales en karting, multinacionales en F1). Se reparten al arrancar; los `sp` de `herramientas/equipos/equipos.json` ya no se usan.
- Los logos salen en la pestaña Equipo, en la ficha de equipo de las ofertas y en la lista de patrocinadores del casco.

**Patrocinadores personales (Casco › Patroc.)**
- Pasan de 8 a 12 (nuevos: Brava, Lumen, Zenit Pay y Orbia). Los que ya tenías firmados se conservan.
- Cada uno tiene un **objetivo de carrera** (acabar, puntuar, ganar a tu compañero, acabar entre los cinco primeros, podio o victoria) y paga una **prima** cuando lo cumples; el resultado de la carrera avisa de los objetivos cumplidos.
- **Fidelidad**: la paga sube un 3 % por cada carrera que sigues con la marca, hasta un 30 %. Si la quitas, se pierde.

**Patrocinador principal del equipo**
- Fija un **objetivo de temporada** (acabar el campeonato de pilotos entre los N primeros, según el nivel del equipo) y paga una prima del 30 % del sueldo base de la categoría al cobrar la temporada si lo cumples.
- La pestaña Equipo muestra además lo que pagan los patrocinadores del equipo por carrera (depende de tu afición, como antes).

## v175 · Pago por carrera de los patrocinadores visible en móviles pequeños

- Lo que pagan los patrocinadores del equipo por carrera pasa a la cabecera del panel «Patrocinadores» de la pestaña Equipo, así que se ve también en 360×640 (antes iba en una línea que las pantallas bajas ocultan).

## v176 · Logos de equipo mejorados

- Cada equipo lleva ahora un emblema acorde con su nombre: brújula para Tramontana, velero para Garbí, viento para Cierzo, Mistral y Prairie Wind, ancla para Blue Harbour, llama para Vulcano, luna para Notte, copo de nieve para Polar y Nordwind, flor para Hanami, cactus para Desert Fox, palmera para Bayou, faro para Lakeshore, corona para Columbia, estrella fugaz para Orion, etc. Antes se repetían mucho el rayo, el engranaje y la estrella.
- Los emblemas nuevos son iconos de Phosphor Icons (licencia MIT), guardados en `PHI`; `TEM` dice cuál lleva cada equipo. Los equipos que no están en `TEM` conservan su emblema o monograma de antes (Halcón, Kestrel, Aneto, Sierra, Silberwerk…).
- Acabado más limpio: sin brillo superior, degradado más suave, contorno más fino y una sombra corta bajo el emblema para darle relieve.

## v177 · Lesiones raras, resultados desde casa y medidor de rendimiento

- **Lesiones**: antes, un accidente con abandono lesionaba el 35 % de las veces. Ahora el riesgo lo calcula `injRisk()` en el momento del golpe: entre el 0,3 % y el 3,8 %, según la velocidad del impacto y la zona (en rectas y curvas rápidas hay más riesgo que en una horquilla). Con preparador físico baja otro 40 %.
- **Resultados de una carrera que te pierdes**: la pantalla usa el mismo diseño que los resultados normales (podio con cascos, logo de equipo, valoración del piloto) y muestra tantas filas como caben, con toda la parrilla paginada.
- **Nitidez adaptativa más exigente**: baja la resolución de dibujo en cuanto más o menos un tercio de los fotogramas llegan tarde (antes hacían falta dos tercios).
- **Medidor de rendimiento** (Ajustes › «Medidor»): durante la carrera muestra fotogramas por segundo, el peor fotograma, el porcentaje de fotogramas lentos y los milisegundos que se van en simulación, dibujo y HUD, además de la resolución real del lienzo.

## v178 · Resolución adaptativa rápida (menos lag)

- Perfilando una carrera con el procesador frenado se ve que casi todo el coste de un fotograma es pintar píxeles (27 ms a nitidez 2, 11 ms a 1, 5,6 ms a 0,6); la simulación y el HUD apenas cuentan.
- La nitidez adaptativa mira ahora cada 50 fotogramas (también en la parrilla): si más del 30 % llegan tarde, baja la resolución un 22 % en el acto, hasta 0,6 px por punto (antes tardaba varios segundos por escalón y no bajaba de 1).
- El nivel encontrado se guarda (`slot.dpr`) y ya no se vuelve a subir al empezar cada carrera, que provocaba tirones en cada salida. Cambiar «Gráficos» en Ajustes lo reinicia (Alta arranca en 1,5; Baja en 1).
- Las baldosas del suelo se generan a la resolución real de dibujo.

## v179 · Menos lag sin perder tanta nitidez

- La v178 bajaba la resolución hasta 0,6 px por punto y la pista se veía borrosa. Midiendo capa a capa, la viñeta y la luz cálida (`#fx`, una capa a pantalla completa sobre el lienzo) costaban un tercio de cada fotograma.
- Ahora, si el móvil no llega, lo primero que se quita es esa capa; después la resolución baja por escalones 1,5 → 1,25 → 1 y ahí se queda en «Gráficos: Alta». Solo «Baja» sigue bajando hasta 0,6.
- Quien tuviera guardado un nivel por debajo de 1 en «Alta» pasa a 1 sin viñeta al abrir el juego.

## v180 · Pantalla de carrera más clara

- **Clima en la barra superior** (en carrera): temperatura de la pista con icono de sol, nube o lluvia, y al lado la probabilidad de lluvia del radar o, si la pista está mojada, el porcentaje de agua en azul. En clasificación y pruebas esas dos casillas siguen mostrando última y mejor vuelta.
- **Temperatura de pista** (nueva): se sortea con el clima (`strat.wx.t`, 18–46 °C), baja cuando llueve y cambia el desgaste de los neumáticos un 0,8 % por grado respecto a 32 °C (`trackT()`, `tempK()`). Se ve también en la previsión de la pantalla de estrategia, y la duración estimada de cada compuesto ya la tiene en cuenta.
- **Tres tarjetas con icono**: agarre, neumático (con el chip del compuesto, su nombre y la vida que le queda) y estado del coche, con cifras y barras más grandes.
- **Rivales y gasolina** en tres píldoras separadas, con flecha verde para el de delante y naranja para el de detrás.
- **Última y mejor vuelta** pasan al pie de la torre de posiciones.
- Los iconos son de Phosphor Icons (licencia MIT), guardados en `HI`.

## v181 · Entrevistas según lo ocurrido, delta de neutralización y boxes más realistas

- **Entrevistas**: al acabar la carrera se guarda lo que ha pasado (`SV.last.ev`: motivo del abandono, abandono del compañero y su causa, rival que te gana o al que ganas, rival que abandona, puesto de salida, sanciones, salidas de pista, vuelta rápida, vueltas lideradas, lluvia, safety car, primera victoria). `intPick()` pregunta primero por eso (unas 25 preguntas nuevas: rotura de motor, accidente, lesión, compañero accidentado o con avería, rival, remontada, caída de puestos, pole perdida, sanción…) y solo de vez en cuando hace una pregunta general. No repite la de la entrevista anterior.
- **Delta de safety car y virtual**: el indicador tiene barra con zona verde y marcador, tres estados (bien, levanta, puedes apretar) y va bajo el minimapa para que no lo tape la torre. Con el dedo pulsado el coche pasa como mucho un 15 % del ritmo de referencia (antes un 30 %). La sanción llega solo tras ir más de 1 s por delante del delta durante 2,5 s seguidos, con cuenta atrás visible (antes, al instante al pasar de 1,5 s). El virtual avisa 4 s antes de terminar.
- **Boxes**: limitador de carril al 36 % de la velocidad punta (antes 50 %); los coches ya no se atraviesan en la calle de boxes y hacen cola detrás del compañero si comparten box; no se suelta un coche si viene otro por el carril; la parada dura entre 2,35 y 3,05 s, con un 5 % de paradas lentas por problema en una rueda; al pasar la línea de salida el coche acelera antes de reincorporarse; al salir del box se muestra el tiempo de parada.

## v182 · Rebufo según la distancia y desgaste distinto en cada circuito

- **Rebufo**: antes daba el empuje completo (+9 % de punta) a cualquier distancia por debajo de 210 unidades. Ahora es pleno pegado al coche de delante y decrece con la distancia hasta desaparecer a 170 (`c.drK`): a media distancia queda en torno a un cuarto.
- **Desgaste por circuito**: `trackWear()` va ahora de 0,30 (óvalos y pistas de rectas largas) a 1,45 (pistas muy reviradas); antes casi todos quedaban entre 0,8 y 1,15. Los karts usan su propia escala (0,4–1,1). Con la temperatura de pista encima.
- **Por coche**: el desgaste propio de cada coche va de 0,80 a 1,25 (antes 0,90–1,12).
- **Por conducción**: exprimir el agarre gasta más y conducir fino gasta menos que antes (`0,45 + 1,4·carga²`).
- Resultado: hay carreras que se pueden hacer enteras con el duro, con el medio o incluso con el blando, y otras que piden dos paradas. La pantalla de estrategia propone un plan según lo que dura cada compuesto en ese circuito con tu coche (`autoPlan()`) e indica el nivel de desgaste; los rivales salen con el compuesto más blando que les aguanta o se reparten si ninguno llega.

## v183 · Clasificación más exigente

- Los rivales hacían su vuelta de clasificación con el mismo coche que en carrera, mientras que tú en qualy ruedas sin tráfico, sin desgaste y sin gasolina que gestionar: te resultaba más fácil clasificar bien que mantener el puesto en carrera.
- Ahora, en la clasificación, los rivales exprimen el coche a una vuelta (`QBST`): sus tiempos bajan en torno a un 0,7 % (4–5 décimas en una vuelta de un minuto; algo más en karts y algo menos en óvalos). No afecta a las pruebas de pretemporada ni al ritmo de carrera.

## v184 · Aceite realista y cambio de carril más ágil

- **Aceite**: la mancha de un motor roto ya no son tres líneas onduladas de colores. Ahora nace como un charco oscuro con salpicaduras y se estira en un reguero irregular cada vez más fino, con un borde más claro y un brillo muy leve. La forma se calcula una vez por mancha (`o.b`, `o.sh`). El coche con el motor roto deja además humo mientras se detiene (`c.smk`).
- **Cambio de carril más rápido**: la maniobra dura un tercio menos (`LT` 0,9 → 0,6), con la misma curva suave.
- **Menos hueco necesario**: para cambiar basta con que no haya un coche solapado en el carril de destino (0,92 largos por delante y 0,95 por detrás; antes 1,3 y 1,5). Un rival «un poco lejos» ya no bloquea el cambio. Vale igual para los rivales.

## v185 · Boxes, pinchazos y restos en pista

- **Cámara en boxes**: sigue girando y con el mismo zoom que en carrera (antes se quedaba fija y se acercaba al entrar).
- **Limitador**: ya no se frena en la boca de la entrada; el coche mantiene velocidad por el carril de entrada y frena hasta el límite justo al llegar a la calle de boxes.
- **Mecánicos**: 10 % de paradas perfectas (1,9–2,15 s), 12 % de paradas lentas por problema en una rueda (+1 a +4,5 s) y un 2,5 % de ruedas mal apretadas, que acaban en pinchazo unos segundos después de salir.
- **Pinchazo** (`puncture()`): por neumático muy gastado (a partir del 92 % de desgaste, cada vez más probable), por pisar restos o por rueda mal apretada. El coche queda limitado al 36 % de la punta, agarra menos, va cruzado y dejando humo y marcas hasta que para en boxes; se pide la parada sola. Vale también para los rivales.
- **Restos de accidente** (`DEB`): un accidente deja trozos en su carril durante 75 s. Quien los pisa puede pinchar (25 % tú, 12 % los rivales) o dañar el coche (35 %). El ingeniero avisa del accidente.
- **Cambio doble de carril**: si pides ir dos carriles más allá y ambos están libres, el coche lo hace en una sola maniobra, más corta que dos cambios seguidos.

## v186 · Recuperar una partida borrada

- Al borrar la trayectoria (desde Ajustes o con «Nueva partida») se guarda antes una copia en el navegador (`slot.bak`).
- Mientras exista esa copia, en la portada aparece «Recuperar partida borrada», con la categoría y la carrera en la que estaba. Al recuperarla, si ya habías empezado otra partida, esa pasa a ser la copia: no se pierde ninguna de las dos.

## v187 · Importar partida y guardado en la cuenta más fiable

- **Importar partida**: en Ajustes, cuando no hay trayectoria, aparece «Importar partida». Se pega el código de una partida (el JSON del guardado) y se carga. Si había otra, queda como copia recuperable.
- **Guardado en la cuenta**: si el visor todavía no ofrece la base de datos al arrancar, el juego lo reintenta varias veces (antes lo intentaba una sola vez y, si fallaba, la partida solo quedaba en el navegador). En la portada, junto a la versión, se lee «cuenta conectada» cuando la partida se está guardando también en la cuenta.

## v188 · Carrera con más aspecto de juego profesional (primera tanda)

- **Humo y polvo con volumen**: las nubes de humo, polvo y grava son ahora manchas difuminadas (`PUF`) en vez de círculos planos.
- **Spray en mojado**: con la pista mojada, cada coche levanta una estela de agua proporcional a su velocidad y a cuánta agua hay (`fxSpawn()`), solo en los coches cercanos al tuyo.
- **Chispas** (`sparks`): los monoplazas sueltan ráfagas de chispas del fondo plano a alta velocidad en seco; también saltan en un accidente y de la llanta cuando ruedas pinchado.
- **Sacudida de cámara** (`SHK`): al salirte de pista, abandonar o cuando se accidenta un coche pegado a ti.
- **Controles**: BOXES, mapa de motor, DRS, gas, freno, selector de carril y aviso de acelerar pasan a un acabado de cristal oscuro con degradado, borde fino y brillo de color según su estado. Los iconos de sonido y cámara son dibujos vectoriales en vez de emojis.

## v189 · Rótulos de retransmisión (segunda tanda de aspecto profesional)

Diseño propio, inspirado en las retransmisiones de carreras; no copia la gráfica ni las marcas de ningún juego o campeonato real.

- **Avisos**: los mensajes de carrera pasan a un rótulo oscuro con franja de color según el tipo (amarillo: safety car y delta; verde: bandera verde; rojo: sanciones, toques, aceite, restos, pinchazos; ámbar: boxes y neumáticos).
- **Rótulo de eventos** (`evb()`): «VUELTA RÁPIDA» en morado con piloto y tiempo, «ÚLTIMA VUELTA» y bandera a cuadros con tu posición o el ganador.
- **Cartel de salida** (`#intro`): durante el semáforo se muestra la ronda, el circuito, las vueltas y el número de coches.
- **Semáforo**: carcasa oscura con luces con volumen y resplandor.
- **Posición**: la casilla de posición parpadea en verde al ganar un puesto y en rojo oscuro al perderlo.

## Versión Godot · fase 1 (carrera jugable)

Empieza el paso a Godot en la carpeta `godot/` (instrucciones en `godot/LEEME.md`). La versión web no cambia.

- Carrera de Fórmula 1 con coches y circuito en 3D, la misma vista desde arriba que gira con el coche y el mismo control de una mano.
- Los 38 circuitos salen de los mismos puntos que la web (`godot/data/tracks.json`) y los equipos de F1, de `TEAMS` (`godot/data/teams_f1.json`).
- El monoplaza `godot/assets/f1.glb` se prepara con Blender desde `modelos/f1.glb` (`herramientas/godot-modelos/preparar_coche.py`).

## Versión Godot · fase 2: menús y todas las categorías

- Portada nueva con el coche girando en un estudio 3D, y menús con el estilo del juego (cristal oscuro, Barlow Condensed, rojo).
- Modo libre igual que en la web: Circuito (mapa, longitud, vuelta aproximada, desgaste), Coche (las 5 categorías y sus 50 equipos, con coche y pilotos) y Carrera (distancia, rivales, salida).
- Las cinco categorías corren con sus prestaciones y parrillas completas de la web; pilotos exportados de la web (`godot/data/drivers.json`).
- Ajustes guardados, importar la partida de la web en Trayectoria, pausa en carrera y resultados con Repetir / Menú.
- Modelo de Promoción (F4) añadido; arreglado el script de Blender que desplazaba las zonas de material (los coches salían blancos).

## Versión Godot · gráficos realistas

- Cielo real (HDRI CC0) para luz y reflejos, sombras suaves, oclusión ambiental, reflejos en pantalla y neblina de distancia.
- Texturas PBR procedurales propias (`herramientas/texturas/generar.py`): asfalto con árido, hierba, grava y hormigón.
- Goma en la trazada, marcas de frenada, pianos con relieve, grava rastrillada, valla de seguridad, árboles nuevos.
- Pintura metalizada con barniz y fibra de carbono tejida en los coches.
- Efectos de televisión (desenfoque de movimiento solo en el suelo, viñeteado, grano) y cámaras nuevas: televisión y helicóptero.
- Ajuste «Gráficos: Baja» para móviles.

## Versión Godot · ruedas, humo y lluvia

- Ruedas que giran y delanteras que giran el volante (ruedas separadas por el script de Blender).
- Humo de neumáticos al derrapar y en la salida; polvo al salirse por grava o hierba.
- Lluvia elegible en Modo libre (Seco, Lluvia, Al azar): asfalto mojado con charcos y reflejos, gotas, salpicaduras, nube de agua detrás de los coches y gotas en el objetivo de la cámara; menos agarre en mojado.

## Versión Godot · modelos 3D reales

- Coches con sus texturas originales para las cinco categorías (F1, GT3, Kart, Fórmula de promoción e IndyCar): la pintura blanca de cada modelo toma los colores del equipo; ruedas separadas para que giren.
- Tribuna cubierta y edificio de boxes reales en la recta de meta (se quitan solos si una horquilla pasa cerca).
- Vallas publicitarias detrás del muro, barreras de neumáticos con cinta roja y blanca en el exterior de las curvas.
- Árboles reales (roble, pino y pino piñonero) renderizados desde sus modelos de alta resolución.
- Herramientas de Blender en `herramientas/godot-modelos/`: `simplificar.py`, `separar_ruedas.py`, `arbol_imagen.py`.

## Versión Godot · safety car

- Safety car con el modelo 3D real y barra de luces ámbar que parpadea, igual que en la web: sale tras un abandono (65 % de las veces, como mucho dos por carrera y nunca en la última vuelta).
- Si quedan pocas vueltas o la neutralización es corta, es un virtual safety car: todos bajan el ritmo sin coche.
- Con safety car: se sigue el ritmo hasta alcanzar la fila, nadie adelanta, aviso de «entra esta vuelta», entrada en boxes, relanzada y bandera verde al cruzar la meta. Cartel amarillo fijo arriba mientras dura.
- Abandonos de los rivales: accidentes fuertes y motores rotos (con humo); en la torre aparecen como «ABAND.».

## Versión Godot · texturas fotográficas

- Asfalto, escapatorias, hierba, grava y hormigón pasan de texturas generadas por código a texturas fotográficas escaneadas de Poly Haven (CC0, 2K, con relieve, rugosidad y oclusión). El asfalto es el de un circuito real. Detalle en `godot/assets/tex/LICENCIA.txt`.

## Versión Godot · coches con más detalle e iluminación de cine

- Coches y safety car regenerados desde los originales con casi el triple de triángulos (unos 260.000 cada uno); de lejos Godot usa solo versiones ligeras automáticas.
- Cielo real nuevo en 4K (Poly Haven, CC0) con nubes; el sol del juego está exactamente donde aparece en la foto, así luz, sombras y reflejos coinciden.
- Sombras de más resolución, sombra de contacto bajo cada coche, etalonaje con más contraste y color, halo de brillo suave y menos neblina.

## Versión Godot · entorno: desniveles, público y boxes

- Terreno con relieve: la pista sube y baja suavemente con el terreno (los coches se inclinan con la pendiente), llano en la recta de meta y con colinas al fondo. Solo es visual: no cambia la conducción.
- Público en las tribunas (unas 400 personas por tribuna, que se mueven y a veces se levantan).
- Carril de boxes asfaltado entre el muro y los garajes, con mecánicos, carros de herramientas del color de cada equipo, pilas de neumáticos y puestos de ingenieros en el muro.
- Pórtico de salida con los cinco semáforos, sincronizados con los de la interfaz.

## Versión Godot · vista desde arriba con calidad de cine

- El juego se queda con una sola vista: desde arriba, recta hacia abajo y con teleobjetivo, como el plano cenital de un helicóptero de televisión. Se quitan el botón y el ajuste de cámara.
- Los coches ya no se calculan en directo: cada uno está renderizado de antemano con Blender Cycles (el motor de las películas de animación) desde arriba, con el sol en 32 posiciones y una más con cielo cubierto para la lluvia. La imagen lleva su sombra real y sus reflejos, y la pintura se tiñe con los colores de cada equipo. El juego solo muestra la imagen que toca según hacia dónde mira el coche.
- Con esto los coches se ven con luz de cine y el juego pesa mucho menos para la tarjeta gráfica (antes cada coche eran 260.000 triángulos).
- Árboles vistos desde arriba, también renderizados con su sombra.
- Pista más parecida a una foto aérea: parches de asfalto nuevo, juntas selladas, banda pintada de verde por fuera de los pianos, césped más verde con franjas de corte suaves y pianos de un rojo más real.
- Sin neblina ni estela exagerada: imagen nítida como la de una retransmisión, sombras de un solo mapa muy definido, y mucho menos humo al derrapar (tapaba los coches).
- Herramientas nuevas en `herramientas/godot-modelos/`: `coche_cine.py` y `arbol_cine.py`.

## Versión Godot · todo el juego de la web: trayectoria, carrera completa, decoraciones, trofeos e históricos

- Decoraciones de equipo: los 50 coches llevan el diseño, los colores y los patrocinadores de su equipo, generados con el mismo dibujo que la web.
- Trayectoria completa, con la misma lógica que la web (mismas partidas guardadas): nueva partida, pruebas y ofertas, contratos, calendario, campeonatos de pilotos y equipos, mejoras del coche, patrocinadores, estilo de vida, lesiones, probador, fin de temporada, ascensos y retirada.
- Pantalla principal con sus seis pestañas (Carrera, Coche, Piloto, Casco, Equipo y Mundo), fichas de pilotos, Diario, vitrina de trofeos, logros, leyendas y muro de campeones.
- Podio, rueda de prensa, entrevistas, periódico y resumen de temporada.
- Carrera como en la web: neumáticos y desgaste, gasolina, boxes y estrategia, lluvia y cambios de tiempo, penalizaciones, radio, clasificación previa y sonido.
- Casco, dorsal, escudos, banderas, copas, iconos y mapa del circuito dibujados igual que en la web.
- Portada y Ajustes como en la web: continuar o empezar partida, recuperar la borrada, importar y exportar partida con código.
- Textos en español e inglés.
- Pendiente: no hay guardado en la nube y el sonido no se ha podido probar en el servidor.

## Versión Godot · boxes, medidor y tiempos del circuito como en la web

- Calle de boxes con el mismo recorrido y longitud que la web en cada circuito: pasar por boxes cuesta ya lo mismo.
- El ajuste «Medidor» funciona: en carrera muestra abajo la línea de rendimiento (fps, peor fotograma, reparto del tiempo y resolución).
- Tiempos de la pestaña Circuito, vuelta aproximada y objetivos de los tests calculados con la misma física que la carrera: coinciden con la web (antes eran una estimación).

## Versión Godot · últimos detalles de boxes y tiempos

- El trazado se calcula ahora con la misma precisión que la web: vueltas de referencia, objetivos de test y claves del circuito salen idénticos.
- El carril de boxes, el edificio y los garajes van en el mismo lado que en la web en cada circuito; la tribuna, enfrente.
- Entrada y salida de boxes asfaltadas y despejadas (sin muros, vallas ni puestos en medio).
- El día de pruebas ya no deja la pantalla parada: los tiempos de los rivales se calculan en segundo plano.

## Versión Godot · coches más pequeños respecto a la pista

- Los coches y el safety car se dibujan un 22 % más pequeños (`CAR_VIS` en `godot/scripts/race.gd`), así la pista se ve más ancha. Solo cambia el dibujo: la conducción y los adelantamientos son los mismos.

## v190 · vista 3D realista en el juego HTML

El juego web tiene ahora un motor 3D propio (WebGL, Three.js) en la carpeta `m3d/`. La física, la trayectoria, los menús y los mandos son los mismos: el motor solo dibuja lo que el juego simula.

- **Coches**: los modelos detallados de cada categoría con pintura con laca, la decoración y el dorsal de cada equipo, ruedas que giran y viran, franja del compuesto en el neumático, balanceo y luz de freno. Tres niveles de detalle según la distancia. Van a escala 0,86 respecto a la pista.
- **Circuito**: se levanta con los mismos datos que la vista 2D (`scn`, `center`). Asfalto fotográfico con goma en la trazada, juntas, parrilla y meta; pianos con relieve, grava, guardarraíles, neumáticos, vallas, publicidad inventada, gradas con público, edificio o carpas de boxes, mecánicos, pórtico con semáforos, árboles, ciudad, mar y relieve.
- **Luz**: cielo HDR que ilumina la escena, sol con sombras, tono de cine (ACES) y, en ordenador con gráficos en «Alta», resplandor, desenfoque de velocidad y viñeta. Con lluvia, la pista brilla, hay nube de agua y luz trasera.
- **Cámaras** (botón de cámara o Ajustes): detrás, a bordo, tele y aérea. Ajustes → Vista cambia entre 3D y 2D.
- **Rendimiento**: si no se llega a unos 42 fps sostenidos, baja la nitidez y el posproceso por escalones y lo recuerda. Sin WebGL se sigue en 2D.

Archivos: `m3d/motor3d.js` (cámaras, efectos, posproceso), `m3d/pista.js` (circuito), `m3d/coches.js`, `m3d/util.js`, `m3d/three.js` (biblioteca empaquetada). Herramientas en `herramientas/motor3d/`: `modelos.mjs` y `lod_blender.py` (modelos), `texturas.py` (texturas y cielo), `three-entrada.js` (paquete de Three.js; necesita `npm i three esbuild @gltf-transform/core @gltf-transform/extensions @gltf-transform/functions meshoptimizer sharp`).

## v191 · la vista de siempre, desde arriba, con gráficos realistas

La v190 cambió la cámara y no era lo pedido. El juego vuelve a su vista cenital y a su manejo exactos; el motor de `m3d/` solo pone modelos, texturas y luz.

- **Cámara**: el motor copia en cada fotograma la cámara del juego (`G3.vista`: punto, giro, zum y anclaje), así que el encuadre y las opciones Girada, Fija y Completa son los de siempre. Se quitan las cámaras de persecución, a bordo, tele y aérea. Los coches miden lo mismo que en la vista clásica.
- **Árboles**: la copa real de cada especie vista desde arriba. `herramientas/motor3d/arbol_cenital.py` (Blender) saca color, relieve y altura del modelo original; `copas.py` los convierte en `m3d/entorno/*-copa*.webp` y `copas.json`.
- **Entorno**: tejados con pretil, máquinas y claraboyas; casas de teja; campos con surcos; hierba con pasadas de siega; mar con oleaje sin repetición; gradas sin cubierta para ver al público; asfalto con parches, vetas y rodada.
- **Cascos**: el de cada piloto, con el diseño del editor o el del rival, como en la vista clásica.
- **Ajustes → Aspecto**: Realista o Clásico (el dibujo 2D anterior).

## v192 · menús de estudio

Todas las pantallas rediseñadas como las de un juego de consola, con un plató 3D en vivo detrás.

- **Plató** (`m3d/estudio.js`): los mismos modelos de la pista sobre una plataforma con anillo de luz, pantalla LED curva, tubos de techo, conos de luz, suelo de resina con reflejo real, sombra de contacto y resplandor. Comparte lienzo y contexto gráfico con el motor de carrera (`lienzoGL` en `util.js`).
- **Qué enseña** (`EST` en `index.html`): `dato()` decide coche, dorsal y encuadre según la pantalla; las luces y los filos (`--eq`) toman el color del equipo; `pared()` dibuja la pantalla LED (circuito, equipo, piloto o podio). `mide()` busca el hueco libre de la página y encuadra ahí el coche. Se gira arrastrando.
- **Pantallas anchas** (`body.wide`): paneles a la izquierda, secciones arriba, coche a la derecha, rótulo del piloto y teclado (Q/E, flechas, Intro, Escape). En vertical, el coche ocupa el hueco que dejan los paneles.
- **Paneles**: cristal oscuro con esquina cortada y filo de luz, barrido al cambiar de pantalla, entradas escalonadas y sonidos nuevos. Se respeta «reducir movimiento».
- **Rendimiento**: 30 imágenes por segundo en reposo; si el dispositivo no llega baja nitidez y efectos (`slot.ne`) y, en último caso, se queda quieto. Sin WebGL queda la foto fija `img/estudio-h.webp` / `-v.webp`.

## v193 · nitidez con la parrilla llena, pausa y botones

- **Por qué se pixelaba**: al perder ritmo, el motor bajaba la resolución (hasta el 48 %) y guardaba ese nivel para siempre. La salida, con todos los coches juntos, lo disparaba.
- **Escalones de calidad** (`N3`, `g3.mide`): primero se recortan resplandor y sombras; la nitidez tiene un mínimo y vuelve a subir cuando sobra potencia. Si bajar no mejora el ritmo, se recupera la calidad (el freno está en otra parte).
- **Suavizado** (`motor3d.js`): la escena se pinta con su color final en un lienzo multimuestra de 8 bits y se pasa a la pantalla a su resolución. En pantallas normales se pinta a 1,5 puntos por píxel; por debajo de la nativa se realza el detalle.
- **Menos trabajo**: el ruido del suelo sale de una textura (`RU`), la hierba no se pinta bajo el asfalto y la sombra de los coches usa su modelo sencillo. Con el coche pequeño en pantalla los brillos se ensanchan (`PEQ`) para que no chispeen.
- **Pausa** (`pausa`, botón, P o Escape, y al salir de la aplicación): continuar, empezar de nuevo (modo libre), sonido, cámara, control y abandonar con confirmación. Antes la ✕ sacaba de la carrera sin preguntar.
- **Botones de carrera** con icono, estado y tecla; vibración al tocar en Android. En ordenador el marcador va a la izquierda sin tapar la pista.
- **Ajustes** en tres pestañas, con botones grandes y una explicación por opción.

## v194 · sin tirones y coches con más definición

- **Calentamiento** (`calienta`, `motor3d.js`): antes de salir se pinta todo una vez en un rincón (humo, chispas, lluvia, coche de seguridad, zonas lejanas). Antes se compilaban 4 o 5 programas en plena carrera.
- **Sombras guardadas**: las del circuito se calculan una vez por zona y se copian en cada fotograma; solo se vuelven a dibujar las de coches, mecánicos y coche de seguridad.
- **Nitidez sin parones** (`zona`): cambiar de escalón usa una parte del mismo lienzo en vez de rehacerlo.
- **Ritmo** (`g3.mide`): cuenta los fotogramas que llegan tarde para la frecuencia de cada pantalla; antes, entre 45 y 55 por segundo iba a saltos y no reaccionaba. El escalón que falla se recuerda.
- **Más definición**: escalón superior nuevo (hasta 2,5 puntos por píxel en móvil y 1,9 en ordenador) y pantalla a su resolución real en móviles de 3x.
- **Coches** (`coches.js`): cuatro lecturas de textura por píxel, normales más suaves de lejos y sombra de contacto más ligera. En los karts, piloto con su mono, motor en metal, chasis visible y dorsal sobre el morro.
- **Marcas de goma**: solo se envían las nuevas.

## v195 · Suelo por baldosas (más nítido y ligero) y neumáticos y gasolina a la medida de la distancia

**Imagen y fluidez**

- **Suelo por baldosas** (`m3d/baldosas.js`): asfalto, hierba, pianos y sombras fijas se pintan una vez en baldosas de 512 px y luego solo se copian. El fotograma cuesta la mitad (medido por software: de 1150 a 575 ms) y las sombras del suelo salen más definidas. Se preparan por delante del coche y se rehacen poco a poco si cambia la lluvia. `motor.directo=1` fuerza el camino anterior para comparar.
- Las sombras de coches, mecánicos y safety car van en una máscara aparte (`escS`) para no oscurecer dos veces.
- Escalón de calidad máxima a 1,34; la calidad sube antes y se vuelve a probar en cada carrera. La calidad guardada de versiones anteriores se olvida (`slot.n6`).
- El Medidor enseña nivel, nitidez real, si el suelo va por baldosas y los Hz de la pantalla.
- El agua ya no se mueve: forma parte del suelo pintado.

**Neumáticos y gasolina**

- El desgaste se mide en partes de carrera a cualquier distancia (`wearK`): con desgaste medio, el blando dura algo más de un tercio de la carrera, el medio más de la mitad y el duro cerca del 90 %. A 3 vueltas es un esprint, sin parada obligada.
- `GASTO`: exigencia real medida en los 38 circuitos y las 5 categorías, para que la duración que anuncia la estrategia sea la que sale en pista.
- También van con la duración de la carrera el gasto por derrapar, el riesgo de pinchazo, los avisos de radio y el uso del mapa de ataque.
- El duro agarra menos (0,955) y gasta un poco más (0,70): ya no es la mejor opción para todo.
- `planes()` calcula las estrategias posibles con el coste real de parar (`pitLoss`). Tu plan propuesto es la mejor; cada rival elige entre las buenas, con vueltas de parada repartidas, y espera si boxes está lleno.
- Gasolina: todos salen con un 5 % de más. Da para unas dos décimas partes de carrera en modo ataque; si abusas, toca ahorrar.
- En carreras cortas la duración del neumático y el margen de gasolina se enseñan con decimales.
- Medido con carreras simuladas: a 5 vueltas y al 25-50 %, lo normal es una o dos paradas, cambiando al 70-85 % de gasto y acabando con un 2-6 % de gasolina.

## v196 · Pistas a la medida de cada categoría, llegada con podio y logo nuevo

**Conducción**

- **Tamaño de pista por categoría** (`WS`): anchura y longitud crecen con el coche (Fórmula 1 e IndyCar ×1,41, GT ×1,37, F4 ×1,26, kart ×1) y la velocidad las acompaña. Todos los coches se ven igual de grandes sobre la pista, y las vueltas de las categorías mayores son algo más largas.
- **Cambio de carril inmediato**: un gesto corto basta, se puede encadenar otro o arrepentirse a medias. Con «1 dedo» también vale tocar ese lado con un segundo dedo. Si el hueco está ocupado, el coche espera y el rival cede.
- **Ayudas** en tres pasos (No, Marca, Todas). «Todas» viene puesta: frena solo si te pasas del punto de frenada y da algo más de margen.

**Boxes** (`m3d/parada.js`, `m3d/gente.js`)

- Mecánicos animados con gatos, pistolas y ruedas que salen y entran; semáforo rojo y verde, y cronómetro. La cámara se acerca un poco mientras el coche está parado en el cajón.
- Las personas salen de MakeHuman (cuerpo CC0), preparadas con `herramientas/personas`. Los grupos se mueven con una textura de posturas: una sola orden de dibujo para todos.

**Llegada** (`m3d/final.js`)

- Al acabar una carrera con tres coches o más: parque cerrado, podio con trofeos, confeti y champán. Se puede saltar, y se quita en Ajustes › Imagen y sonido › «Llegada y podio». El resultado se calcula y se guarda antes de empezar la escena.
- Es la única parte con cámaras de televisión: en carrera la vista sigue siendo la de siempre.

**Trofeos** (`m3d/trofeos.js`): 38 modelos, uno por circuito, con su trazado, su motivo y sus colores, en oro, plata y bronce. Salen en el podio, en la vitrina (agrupados por circuito) y en la ficha del circuito.

**Fondo** (`m3d/pista.js`): hierba segada a franjas que siguen la pista (mapa de distancias al asfalto), hierba alta, calvas de tierra, flores, matas, piedras y arbustos; losas, adoquín y acera en los urbanos; palmeras con hojas de verdad. Todo va dentro de las baldosas del suelo, así que no añade trabajo por fotograma; la carga del circuito sube en torno a un 10 %.

**Logo**: emblema MD dibujado como un trazo de pista (`app/logo.svg`), en la portada, los iconos, las pestañas, el pórtico y el podio.

## v197 · Salida de boxes a mano, accidentes con física, sala de prensa y garajes de equipo

**Parada en boxes** (`pitStop`, `pitGo`, `pitHit` en `index.html`)

- La parada sale con cronómetro y semáforo, y el coche lo arrancas tú: hay que soltar el gas al parar y pisarlo en verde. Cada décima de más cuenta.
- Antes de tiempo: hasta 0,3 s cuesta 0,7 s; hasta 1 s (1,3 con todas las ayudas), una rueda sin apretar (+1,4 s o más); y si es más, atropellas al mecánico de delante y abandonas. La primera vez es solo un susto (+2,5 s).

**Accidentes** (`golpe`, `pasoFuera`, `pasoTrozos` en `index.html`; `m3d/accidente.js`)

- El coche derrapa, gira y rebota según el muro o los neumáticos que encuentre. Se rompen alerones, saltan ruedas y piezas, la carrocería se arruga y quedan marcas. Si puede seguir, vuelve a la pista rodando; si no, salen los comisarios.
- Al quedarte fuera, la cámara se aleja un poco para que se vea el accidente.

**Sala de prensa** (`m3d/prensa.js`, objeto `SALA`)

- La rueda de prensa y la entrevista pasan en una sala 3D: mesa con micrófonos, panel de patrocinadores y periodistas en sus sillas. Cuando te preguntan, la cámara está en tu asiento. Sin 3D, o si la sala no carga en 9 s, salen las pantallas de texto.
- `m3d/gente/piloto-2.glb`: el mismo cuerpo con menos detalle, para el público de la sala.

**Boxes de F1, GT e IndyCar** (`m3d/garajes.js`)

- Un garaje por equipo, abierto por delante: herramientas, neumáticos, repuestos y pantallas; azotea con su nombre, puesto de mando en el muro, camión y zona de invitados. GT e IndyCar llevan además surtidor.
- La calle es más ancha y los cajones van más separados (`PRO()` en `pitInfo`). Los mecánicos esperan dentro y salen corriendo. Kart y F4 siguen con carpas o el edificio de siempre.

## v198 · Marcador nuevo, cambio de carril y joystick, tests por objetivos y contratos negociables

**Marcador** (`<style id="hudcss">`, `hud()`)

- Una pastilla arriba con puesto, vuelta y tiempos; torre corta con el líder y los coches que tienes cerca, con las diferencias medidas desde ti; y un panel de coche con velocidad, marcha, carril, arco de agarre y aros de neumático, combustible y estado. Los botones de sonido y cámara están en la pausa.
- El minimapa es el mismo (`#mm`) con y sin 3D.

**Cambio de carril** (`LCW`, `JSN`, `jDer`, `swipe`)

- Tarda unos 0,6 s en el 90 % del recorrido (antes 0,4 s; en la v195, cerca de 1 s o más).
- El dedo tiene que recorrer 46 px (64 en Suave, 32 en Rápida: Ajustes › Control). Volver al centro no cambia de carril y el centro sigue al dedo si se desplaza despacio. Se dibuja un joystick bajo el dedo.

**Tests** (`tRef`, `tPts`, `testGo`, `renderBrief`, `showTest`)

- Todos son de tres vueltas y puntúan ritmo (60 %), regularidad (22 %) y limpieza (18 %). Antes de salir hay un programa; en pista, un panel con los tres objetivos; al acabar, un informe con vueltas y sectores.
- 76 puntos: segundo asiento. 90: primer piloto. 58: probador (menos en karting).

**Contratos** (`ngOf`, `ngTol`, `ngGo`, `renderContract`, `firmaPad`)

- Se negocian sueldo, duración, primas y cláusula de salida en tres propuestas. El equipo acepta, contraoferta o rechaza según tu papel, tu nota del test, tu afición y tu mánager. Lo ya pactado no se pierde.
- Se firma con el dedo; la firma se guarda en `SV.sig`. La cláusula pactada va en `SV.ct.cl` (0,5 en partidas antiguas).

## v199 · Datos arriba y cambio de carril con un gesto

- **Marcador**: nada de información en la mitad de abajo, donde van los dedos. La velocidad va en la pastilla de arriba y debajo hay una línea (`#cl`) con agarre, neumático, gasolina y coche, o tus tiempos si no es carrera. El tiempo que hace está bajo el mapa (`#wxb`). La parada en boxes (`#pbx`) sale arriba, en el sitio de la torre.
- **Cambio de carril** (`swipe`, `GPX`, `GLE`): un gesto corto hacia un lado es un carril. Se mide el movimiento, no la posición: no hay centro ni palanca dibujada, lo lento no cuenta y la vuelta rápida del dedo tras un gesto tampoco. Sustituye al joystick y a su ajuste de sensibilidad.
- **Flechas** (`opt.cc`, Ajustes › Control): dos botones abajo; con pedales van entre el freno y el gas.

## v200 · Gesto cerca del borde

- Si el dedo que acelera está cerca del borde, hacia ese lado basta con mover la mitad de lo que queda de pantalla (`gMin`: de 28 px a 9 px). Si el dedo se sale por el borde, también cuenta (`gFin`). Hacia el otro lado el gesto es el de siempre.

## v201 · Desgaste real en los tests y gesto más sensible

- **Tests**: el blando se gasta como en carrera (distancia, agarre que exprimes, derrapes y asfalto del circuito; `TWT`, `tAbr`). Tras las tres vueltas queda entre un 25 y un 50 %. La regularidad descuenta lo que pierde la goma (`tRef(...).deg`), y las vueltas de referencia se simulan siempre de una en una (`SIM`).
- **Cambio de carril**: el gesto baja de 28 a 22 px (`GPX`), y se admite un poco más lento (`GLE`).

## v202 · Neutralizaciones con delta real, clasificación fluida y escenas con personas de verdad

**Coche de seguridad y virtual** (`SC`, `scTick`, `#dlt`)

- Los coches siguen un ritmo objetivo con un regulador suave en vez de acelerar y frenar a golpes.
- El delta son segundos de verdad frente a una vuelta de referencia, por minisectores. Positivo: vas por encima del tiempo mínimo. Pasar por debajo de forma repetida o terminar por debajo son 5 s.
- Relanzadas: se apagan las luces del coche de seguridad, el líder marca el ritmo con amagos y el de delante puede frenar para pillarte. No se adelanta hasta la línea (5 s). Si lideras, el ritmo lo pones tú.

**Pantalla de tiempos de la clasificación** (`garMonta`): solo cambia lo que cambia y la tabla se repinta cuando alguien marca un tiempo. El decorado 3D queda quieto mientras está abierta.

**Parque cerrado, podio y prensa**

- `m3d/cara.js` (caras con gestos, parpadeo y mirada), `m3d/mono.js` (monos con pliegues y patrocinadores inventados), `multitud` en `m3d/gente.js` (seis personas de calle), `m3d/decorado.js` (cielo, edificio, camiones, focos, banderas, pantallas), `m3d/cine.js` (revelado: sombra de contacto, desenfoque, resplandor, color).
- Si el móvil no va fluido se baja primero la resolución y luego `nivel` (1 sin desenfoque ni sombra de contacto, 2 dibujo directo). «Gráficos bajos» empieza en 2.
- Los archivos de las escenas se bajan durante la carrera (`bajaGente`).
- Cuerpos, caras, pelo y ropa: MakeHuman (CC0), con los guiones de `herramientas/personas/v202/`. Cielo: «Skidpan» de Poly Haven (CC0), con `herramientas/texturas/paddock.py`.

## v203 · Difícil más reñido

- **Causa**: ir por el interior de las curvas vale por vuelta un 5 % en karts, un 2,5 % en promoción y cerca de un 2 % en el resto, y los rivales no lo hacían.
- **Rivales** (`aiLinea`, `c.lin`): en difícil buscan el carril de dentro si está libre; los mejores pilotos se dejan menos curvas. También en su vuelta de clasificación.
- **Ritmo por circuito** (`calG`, `calQ`, `TECHO`): se simula la vuelta de un jugador muy fino (`c.yo`) con un coche medio y el mejor rival queda a su altura. En fácil y medio solo actúa como techo: en circuitos rápidos el nivel medio era más duro que lo que puede hacer un jugador.
- **Afinado** (`ajRace`, `ajDe`, `SV.aj`): solo en la trayectoria y en difícil. Tras cada carrera mira la diferencia en meta, la vuelta rápida y la clasificación, y sube hasta un 0,5 % o baja hasta un 0,2 % el ritmo de los rivales (entre −0,6 y +2 % en total). No baja si acabas o te clasificas entre los seis primeros, y respeta la mitad de la ventaja de tu coche. Al cambiar de categoría se reduce a la mitad.

## v204 · Clasificación en difícil ajustada

- La vuelta de referencia (`calG`) era la de un piloto que no pasaba del 98 % del agarre; exprimiendo hasta el 110 % se gana hasta un 1 % por vuelta, sobre todo en karts. Ahora se usa esa vuelta: en difícil, una vuelta perfecta pelea la pole y una normal queda por detrás.
- `ajQuali`: el ajuste usa los tiempos reales de la clasificación (la v203 leía los puestos) y se nota ya en la carrera del mismo fin de semana. Cada clasificación cuenta una vez. `ajRace` queda para la diferencia en meta y la vuelta rápida.
- Márgenes respecto a la vuelta de referencia (`TECHO`): fácil +2,4 %, medio +1,1 % (ambos solo como techo) y difícil −0,7 %.

## v205 · Desgaste en la clasificación y difícil más equilibrado

- **Desgaste**: el neumático blando se gasta también en la clasificación, para ti y para los rivales (entre un 15 y un 40 % en la vuelta según el circuito y lo que derrapes; en los óvalos, menos por vuelta). El marcador enseña lo que queda; antes ponía siempre 100 %.
- **Difícil** (`TECHO`): el mejor rival queda un 0,1 % por delante de la vuelta de referencia (0,4 % en F1 e IndyCar); en la v204 era un 0,7 %. Medio: +1,2 %.
- **Afinado** (`ajQuali`, `ajRace`): sube menos de golpe y baja antes, en cuanto quedas por detrás del sexto. Los ajustes guardados por versiones anteriores se descartan (`SV.aj.g`).

## v206 · Celebración, agarre de los trofeos y gala de fin de temporada

- **Piloto con mono y casco** (`m3d/ropa.js`, nuevo). El casco es el modelo real del menú con el diseño de cada uno (`dibHelm()` en `index.html` pinta el dibujo por los dos lados y se proyecta sobre `m3d/gente/casco.glb`), con visera, tornillos, pasamontañas y HANS fuera del karting. El mono ya no se rompe en axilas, muñecas ni cintura: se suavizan los pesos y se añaden cinturón, puños y yugo cosidos a la tela. Los dedos se cierran por su eje de verdad.
- **Celebración** (`CEL` en `m3d/final.js`): se agacha, salta con los puños arriba, sacude el brazo, señala al cielo y saluda, en dos planos y unos segundos más larga. En karting el kart del ganador se queda vacío (el piloto va fundido en el modelo: se quitan sus triángulos y debajo están el asiento y los pedales).
- **Manos y trofeos**: `agarraTrofeo()` y `agarraBotella()` colocan la mano por la palma sobre la superficie de la peana o de la botella. El objeto manda y las manos le siguen, así que nada atraviesa nada. Cada trofeo dice por dónde se coge en `userData.asa`. El trofeo sube rodeando la visera de la gorra y los primeros planos del podio van menos quemados.
- **Gala** (`m3d/gala.js`, nuevo): al acabar cada temporada, teatro con telón, pantalla gigante, público que aplaude y se pone en pie, y copas de campeonato en oro, plata y bronce (`copaCampeon()` en `m3d/trofeos.js`) para los tres primeros. Sale una vez por temporada (`SV.galaC`), se puede saltar y respeta los ajustes de escenas y de vista 2D. Después, la pantalla «Entrega de premios» (`renderGala`) y el resumen de siempre.
- **Vitrina**: ser segundo o tercero del campeonato también deja copa (`SV.tro` con `c2` y `c3`, que no cuentan como título).
- `herramientas/personas/v206/casco.mjs` genera el casco: quita la cáscara interior del modelo original y lo deja en 34 000 triángulos.

## v207 · Rival de la temporada, desgaste de todos y mejoras que se notan

- **Aplausos** (`aplauso()` en `m3d/ropa.js`): las palmas se miran y se tocan por la piel; los dedos quedan rectos y el pulgar abierto (`plano`). Lo usan el podio, el público, los mecánicos y la gala. Una postura con `ap:[separación, altura, delante]` se convierte en aplauso.
- **Rival de la temporada** (`SV.rv`, `rvCand()`, `rvPick()`): al empezar se marca a uno de los compañeros de equipo y, tras 3 carreras (mitad de temporada), se puede cambiar por el líder, el de justo delante, el tercero, el de justo detrás o con quien más te hayas peleado. Sale en naranja en la clasificación, los resultados, el campeonato y la torre de carrera; si no está entre los puestos visibles, aparece fijo debajo. Se lleva la cuenta del duelo y la radio informa de él.
- **Neumáticos** (`tyAro()`): en la torre, cada piloto lleva un aro del color de su compuesto que se vacía con el desgaste y dentro el porcentaje que le queda (en rojo desde el 20 %).
- **Mejoras** (`perfOf`, `DZ`): por nivel, el motor da un 0,6 % de punta y más empuje en la recta (`kp`); la aerodinámica, agarre y un 12 % menos de derrape en curvas rápidas; el chasis, lo mismo en lentas; la tracción acelera antes. Con menos derrape también se pierde menos velocidad. Los rivales usan las mismas cuentas. La ficha del coche dice lo que da cada nivel.
- **Difícil**: los rivales van un 0,8 % más fuertes en carrera (`RIT`) y un 0,2 % en clasificación (`TECHO`), y cuentan con el 55 % de la ventaja de tu coche sobre la media (`calG`). El afinado separa clasificación (`SV.aj.v`) y carrera (`SV.aj.r`, hasta +0,9 % por carrera ganada con holgura). Fácil y medio no cambian de referencia.
- **Guardado en la cuenta** (`cloud.push`): una escritura cada vez y con reintentos; si no se puede, el inicio lo dice. `SV.tl` guarda un resumen de las últimas 15 carreras.

## v208 · Ascensos con licencia, contratos directos y academias de Fórmula 1

- **Ascensos** (`LICP`, `licNeed()`, `upOK()`): antes bastaba con acabar entre los tres primeros para que llamaran siempre de arriba. Ahora el puesto final da puntos de licencia (campeón 40; en karting 28, 20, 12 y 8 del 2.º al 5.º; en promoción 30, 20, 12 y 8) y cuentan las tres últimas temporadas en la categoría. Hacen falta 40 para la promoción y la Fórmula 1, y 25 para GT e IndyCar, y ese año hay que acabar entre los tres primeros. Se ve en Piloto → Camino.
- **Mercado** (`preCands()`): devuelve quién te llama y cómo: contrato directo (`dir:1`) o invitación a un test (`dir:0`). Los equipos de tu categoría ofrecen siempre contrato directo, y solo si acabas entre los seis primeros; el test queda para la primera temporada y para algún equipo mejor de la categoría de arriba. `dirRole()` decide si llegas de n.º 1 o n.º 2. En la pretemporada se puede delegar los tests en el equipo.
- **Academias** (`ACS`, `SV.ac`): seis, de los equipos de Fórmula 1 del juego, para karting y promoción hasta los 20 años. Te valoran desde la tercera carrera y al acabar el año (`acSc()`). Dan una beca, entrenamientos a mitad de precio, la promoción con 30 puntos (y acabando entre los cinco primeros) y valoración al empezar cada año. Piden un puesto: la confianza cambia en cada carrera (`acRace()`) y al cerrar la temporada (`acEnd()`); por debajo de 30 te echan.
- **De la academia a la F1**: con licencia y 70 de confianza, asiento en su equipo; con 40, en un equipo cliente; con la mitad de los puntos y 55 de confianza, probador. `acMove()` te gradúa (`SV.acG`).
- **Día de Fórmula 1** (`acDay()`): en promoción, tras la tercera carrera y con 50 de confianza, tres vueltas con el F1 de la academia.

## v209 · Nombres propios para las dos categorías grandes

- «Fórmula 1» e «IndyCar» son marcas registradas de terceros. En el juego pasan a ser **Fórmula Mundial** y **Serie Americana** (en inglés, *Global Formula* y *American Series*), también en noticias, academias, logros, vitrina y descripción de la página.
- `migrate()` cambia los nombres antiguos en las noticias guardadas de partidas anteriores. Las claves internas (`gp`, `indy`, `f1`) y los nombres de los archivos no cambian.
- Las secciones anteriores de este documento conservan los nombres de su momento.

## v210 · Créditos

- Ajustes tiene una pestaña **Créditos**, accesible desde el menú principal (`CRED` en `index.html`). Cita los modelos 3D de los coches, creados con **Meshy** («Model created with Meshy – CC BY 4.0 License»), y los datos de **OpenStreetMap** (ODbL), que hasta ahora solo se mencionaban en el código. También recoge las fotos (CC BY 2.0), three.js, Phosphor Icons, Poly Haven y MakeHuman.
- La licencia CC BY y la ODbL obligan a que esos dos textos estén a la vista: no hay que quitarlos.

## v211 · Crédito de Meshy ampliado

- El casco y las copas (`img/copa.png`, `img/trofeo-*.png`) también salen de modelos creados con Meshy: el crédito pasa a «Modelos 3D · Coches, casco y copas» («Models created with Meshy – CC BY 4.0 License»).

## v212 · Imágenes de estilo de vida sin marcas

- Se cambian cinco de las siete imágenes de `img/vida/`: enseñaban un deportivo y un yate de marca, un volante con logotipo, un gimnasio con el emblema de una federación y un hotel reconocible.
- El **simulador** y el **deportivo** son ahora imágenes propias (`herramientas/render-vida`): el volante GT del juego ante tres pantallas y el coche del safety car, sin barra de luces, en una carretera junto al mar. El **gimnasio**, el **ático** y el **yate** son fotos nuevas de Open Images (CC BY 2.0). Los créditos del juego y `img/vida/CREDITOS.md` están al día.

## v213 · Guardado fuera de Claude

- La partida se guarda en `localStorage` (`slot.save`) y, además, en una **segunda copia** en IndexedDB (`SEG`). La segunda se carga sola solo si la principal está estropeada o el navegador no dejó escribirla; si la principal no está, se ofrece en la portada con «Recuperar partida» (en un ordenador compartido podría ser de otra persona).
- Pantalla **Tu partida** (Ajustes → «Copia de la partida»): guardar una copia en un archivo de texto (en móvil, con el menú de compartir), copiarla como texto y cargar una copia desde un archivo o pegándola. El formato es `MD1:` + JSON comprimido en gzip y base64; también se admite el JSON sin comprimir de antes. Al cargar se valida y se quitan los caracteres que podrían colar etiquetas (`COPIA.limpia`). La partida anterior se puede recuperar desde la portada.
- La portada avisa si el navegador no deja guardar, y recuerda hacer una copia cuando ha pasado una temporada desde la última. Dentro de Claude, con la cuenta conectada, no hay recordatorio.
- Se pide al navegador que no borre los datos por falta de espacio (`navigator.storage.persist`), salvo en Firefox, que lo pregunta con un aviso.
- Sin servidor propio ni portal, la partida no pasa sola de un aparato a otro. CrazyGames respalda `localStorage` por su cuenta (Automatic Progress Save), según su documentación; no está probado allí.

## v214 · Tutorial

- La primera vez que alguien sale a pista (normalmente, la jornada de pruebas de karts), un cartel enseña **a acelerar, a frenar antes de la curva y a cambiar de carril**, cada cosa cuando toca (`TUT`). La lección de **boxes** sale en la primera carrera con parada: avisa al empezar la vuelta, al llegar a la entrada y dentro del cajón. Sin parada prevista y con las ruedas gastadas, enseña el botón Box.
- Cada lección se da por aprendida al hacerla: 1,5 s de gas, dos frenadas a tiempo, un cambio de carril, una parada. Si te sales, si frena la ayuda o si pasa un tiempo sin hacerlo, no se queda atascada. Los textos cambian según el control (1 dedo, gas + freno, flechas de pantalla o teclado).
- Se guarda en el dispositivo (`slot.tuto`, un bit por lección). No sale en partidas ya empezadas ni al empezar otra después de haber tenido una. «Saltar» lo quita del todo y en Ajustes → Control se puede repetir.
- Mientras hay un cartel, la radio del ingeniero espera. Con safety car, una pregunta por radio o la pausa, el cartel se retira.

## v215 · Formato de la temporada

- Antes de la primera carrera de cada temporada (también en karting) sale **Formato de carrera** (`cfHTML`): distancia, con las vueltas y los minutos aproximados de la primera carrera, tipo de clasificación y dificultad. Después siguen la pretemporada y la elección de rival. Se puede cambiar a mitad de temporada en Ajustes → Juego → «Formato de la temporada»; vale desde la sesión siguiente.
- **Clasificación por tandas o a una vuelta** en las tres categorías mayores: Q1, Q2 y Q3 en Fórmula Mundial y, desde ahora, también en GT; grupos, Fast 12 y Fast 6 en la Serie Americana (cuatro vueltas en el óvalo). En karting y promoción sigue siendo a una vuelta.
- La elección viaja con la partida: `SV.cf={s, d, q}`. En una temporada empezada antes de esta versión todo sigue igual hasta que se cambie.
- **Arreglo de la v214:** la marca del tutorial usaba `SV.tu`, que son las mejoras de los equipos rivales. En partidas empezadas, el tutorial podía salir solo y, al acabarlo o saltarlo, los rivales perdían las mejoras de la temporada. Ahora usa `SV.tut` y `slot.tuto`, y `tuRepara` repone las mejoras que falten (aproximadas, según la clasificación del campeonato).

## v216 · Contrarreloj, fantasmas y ranking

- **Contrarreloj** (portada): vuelta lanzada en solitario, mismo coche para todos y gomas que no se gastan, en los 39 circuitos de los calendarios. Salirse de la pista anula la vuelta. Botón «Repetir» (tecla R) para volver a salir. Tiempos al milisegundo (`SUB` da el instante exacto de meta dentro del fotograma).
- **Fantasmas**: cada vuelta se graba diez veces por segundo (`VUE`, unos 1–3 KB) y se corre contra ella, con la diferencia en directo. Hay tres medallas con su propio fantasma (`CR.refs`, piloto simulado), tu mejor vuelta, las del ranking y las de tus amigos. En 3D lo pinta `Coches.fantasma`; en la vista clásica, `drawFan`.
- **Retos por mensaje**: «Copiar mi reto» mete la vuelta entera en un texto (`MDR1:`). No necesita servidor.
- **Reto de la semana**: un circuito y una categoría iguales para todos; cambia los lunes.
- **Ranking** (`RED`): usa el servidor propio si la web lo trae (`/api/v1/`) o la base de datos de Claude dentro de Claude. Solo se envía algo si el jugador elige un apodo. Se guardan apodo, tiempo y grabación; se puede borrar todo desde el juego.

### Servidor (`servidor/`, `wrangler.jsonc`, `.assetsignore`)

Un Worker de Cloudflare con un Durable Object (SQLite). Sirve también la web del juego: `.assetsignore` deja fuera todo lo que el juego no usa.

- Probar en local: `npx wrangler dev` y abrir `http://localhost:8787`.
- Subirlo: el proyecto `slot-racing` de Cloudflare (Workers Builds) está conectado a este repositorio. Cada `push` a la rama de producción (`claude/continuar-juego-yk1rvb`) ejecuta `npx wrangler deploy`. El `name` de `wrangler.jsonc` tiene que coincidir con el del proyecto. A mano: `npx wrangler deploy` con la cuenta.
- Opcional: `npx wrangler secret put CLAVE_ADMIN` permite retirar a un jugador (`POST /api/v1/modera` con `{"clave":"…","u":número}`; el número sale en `/api/v1/tabla?k=8_kart`).
- `servidor/vuelta.js` comprueba cada vuelta: duración, recorrido completo, velocidad posible en cada tramo y tiempo mínimo de `servidor/pistas.json`. Descarta los tiempos inventados y las grabaciones muy aceleradas; **no** detiene a quien fabrique con cuidado una grabación creíble.
- Si cambian la física, un circuito o los calendarios, hay que volver a generar `pistas.json` (`herramientas/ranking/genera.js`) y conviene empezar el ranking de cero.

## v217 · Avisos en contrarreloj

- En contrarreloj ya no sale el aviso del botón PUSH ni el de la regla del DRS: ahí no hay PUSH y el DRS es libre.

## v218 · La pista tarda en secarse

- El clima guarda tres cosas por separado (`WX`): `r` lo que llueve, `n` lo tapado que está el cielo y `w` lo mojada que está la pista. Al parar, la lluvia cesa en unos 12 s y el cielo se abre en 30 s, pero el asfalto sigue mojado.
- `WX.seca()`: el secado se mide en vueltas (35 % de la carrera, entre 1,5 y 4,5) y la pista fría tarda más. El último tramo va más lento. Antes eran 14 s fijos. Mojarse sigue siendo rápido (unos 18 s).
- El neumático de lluvia se castiga poco a poco según queda menos agua. Cada rival pasa a liso con una cantidad de agua distinta (`c.wd`) y nadie monta lluvia si la pista ya se está secando (`WX.agua()`).
- El marcador muestra 0 % de lluvia cuando ya ha pasado.

## v219 · Intermedios, lluvia gradual, doble parada, DRS y minimapa

- **Lluvia**: `WX.fz` es lo fuerte que llueve hoy (1, o entre 0,42 y 0,58 cuando es débil; se sortea en `strat.wx.f`). Primero chispea y luego arrecia; `WX.moja()` mide lo que tarda en mojarse (13 % de la carrera, entre 0,8 y 1,7 vueltas).
- **Neumático intermedio** (`TY[4]`, letra I, verde): `agarra(i,w)` da el agarre de cada compuesto según el agua. Liso hasta un 20 %, intermedio hasta un 65 %, lluvia desde ahí. En seco se gasta mucho. `TYO` es el orden en pantalla.
- **Quién decide**: `planAgua(c)` calcula vuelta a vuelta qué neumático conviene para lo que queda, contando lo que cuesta parar. Lo usan los rivales, el ingeniero y los pinchazos.
- **Calle de boxes**: entre cajón y cajón cabe un coche (`pitInfo().s`, `.esp`). Con el compañero parado, el segundo (`c.ew`) espera detrás, pegado a los garajes y fuera del carril. En los circuitos sin edificio de boxes la calle es más larga y elige el lado despejado. Los rivales no hacen doble parada si pueden esperar una vuelta.
- **DRS**: zonas pintadas en 3D y en la vista clásica (línea verde, letras, bordes verdes, línea blanca al final) y paneles a los lados; también en verde en el minimapa. Libre en clasificación, libres, tests y contrarreloj (`drsLibre()`). En carrera, desde la vuelta 2 y a menos de 1 s al llegar a la línea (`c.drsZ`); desactivado con la pista mojada (`WX.drs`) y con safety car. Igual para los rivales.
- **Minimapa**: gira con el mismo ángulo que la cámara, así que la marcha siempre va hacia arriba. Tu coche es una flecha.
- El trofeo de lluvia y las preguntas de prensa cuentan como carrera mojada desde un 30 % de agua, para que valga la lluvia débil.

## v220 · Los coches ya no se tocan al entrar en boxes

- Antes, dos o tres carriles se juntaban en la entrada sin mirarse. Ahora el que va a parar lo decide antes de llegar (`c.vaB`), se pasa al carril de boxes y deja hueco con el de delante (`aBoxes`, `filaB`).
- Si entras desde un carril de dentro, no cruzas por encima de quien va a tu lado: esperas en tu carril hasta que haya hueco (`ladoB`), y el rival que viene detrás levanta.
- Los que siguen en pista ven a los que entran y a los que salen (`entra`). En la calle se sigue al de delante contando su velocidad, así que la cola avanza más fluida.
- Al salir, se espera el hueco antes de pisar la pista y no en medio del carril.
- Un equipo no manda un tercer coche a boxes si ya hay dos dentro o llegando.

## v221 · Ningún circuito se cruza consigo mismo

- **Karting Lincoln** y **Circuito de Mie** tenían forma de ocho: dos tramos se cruzaban al mismo nivel. Ahora el bucle se recorre al revés y las dos curvas quedan separadas; la meta no se mueve.
- **Circuit du Rocher** (horquilla), **Pacific Shoreline** (junto a la meta) y **Karting Riva Sud** (detrás de los boxes) tenían tramos demasiado pegados: se han separado.
- `herramientas/circuitos/descruza.py` hace los dos arreglos: deshace cruces y aparta los tramos que quedan a menos de N anchos de pista.
- Ningún puesto de comisarios, barrera de neumáticos ni valla puede caer sobre otro tramo (`solo` y `gb` en `buildScenery`, `mg` en `m3d/pista.js`). Pasaba en Rocher, Alabama Hills, Paulista, Buckeye Park, Mie y Lincoln.
- `vr` en `TRACKS` es la versión del trazado y va en la clave del ranking (`21b_f1`): los tiempos y fantasmas de los cinco circuitos empiezan de cero, los de los demás siguen igual. `servidor/pistas.json` regenerado.

## v222 · Entrada a boxes en karts, DRS discreto, menús más limpios y difícil más duro

- **Entrada a boxes** (`ladoB`, `pairs`, `laneFree`): el que entra mira dónde estarán los demás en el próximo medio segundo y puede quedarse a mitad de cruce; los que siguen en pista le dejan sitio y no se cambian al lado por el que va a pasar. Recupera velocidad en cuanto puede, así estorba menos. Si tiene un coche parado justo delante, se detiene en vez de seguir arrimándose (`filaB`). En karts, el que espera a su compañero gira más tarde hacia su hueco y no recorta la esquina del box de al lado.
- **DRS**: fuera las letras gigantes y la franja ancha. Queda una línea verde fina donde se abre, trazos verdes en los bordes, línea blanca donde se cierra y un cartel pequeño a cada lado. Las reglas no cambian.
- **Menús** (`m3d/estudio.js`, `.scr`, `body.tapa`): sin el rótulo gigante en la pared, con tubos, focos y pantalla casi apagados, paneles opacos y el coche más quieto. Si los paneles ocupan toda la pantalla, el plató se queda parado y casi negro. La gala y el podio conservan las luces.
- **Difícil**: ritmo de carrera +1,3 % (`RIT`, antes 0,8 %), clasificación una décima de punto más rápida (`TECHO`), pelotón más junto, defensa del interior (`cubre`) y un afinado que reacciona antes y llega más lejos (`ajRace`, `ajQuali`). Medido en 10 carreras, los cinco mejores rivales ruedan de media un 0,8 % más rápido. Fácil y medio no se tocan.

## v223 · Boxes con lluvia: dobles paradas sin tocarse

- **Causa**: con lluvia paran todos los equipos a la vez. El que esperaba a su compañero rozaba al coche del box de al lado al girar hacia su hueco, o ese coche le rozaba al salir.
- **Hueco de espera** (`P.esp`, `P.eT`, `P.gar` en `pitInfo`): más pegado al compañero y, en GT, Fórmula Mundial y Serie Americana, algo hacia la calle; giros más cortos. Queda al menos 3 unidades libres en todas las categorías y circuitos.
- **Entrada** (`pairs`, `entra`, `ladoB`): el que viene detrás ve al que va a boxes desde que empieza a cruzarse y hasta que ha dejado la pista, y guarda distancia. Al ceder el paso se frena con más suavidad.
- **Salida** (`rejoinOK`): se espera antes, con el morro aún dentro, y se cuenta la trazada real del que pasa.
- **Sin saltos**: al entrar o salir de boxes el coche se movía de lado hasta 7 unidades en un fotograma; ahora es continuo (`vo`, `vk`).
- **Mecánicos** (`m3d/parada.js`): el del gato trasero se aparta si hay un coche esperando detrás.

## v224 · DRS con física real y adelantar junto a quien entra en boxes

- **DRS** (`special`): se abre dentro de la zona con el gas pisado y sigue abierto mientras no sueltes, también pasada la zona. Al levantar (o frenar, con el control de dos pedales) se cierra solo y hay que volver a pulsar. Se cierra también con safety car, pista mojada, en boxes o al salirse.
- **Se va de atrás** (`DRSG`, `c.dA`): con el alerón abierto en curva hay entre un 20 % (lentas) y un 32 % (rápidas) menos de agarre; el coche colea, pierde velocidad y puede salirse si se insiste. El botón se pone rojo («Suelta») y se explica las dos primeras veces. Los rivales lo cierran siempre al final de la zona.
- **Freno fantasma en recta** (`look`): la ayuda de frenada tomaba la punta normal del coche por una curva y frenaba al superarla con DRS o rebufo. Ahora el DRS bien usado gana entre 0,3 y 1,1 s por vuelta.
- **Adelantar a quien entra en boxes** (`pairs`): se cuenta el sitio real de los dos coches, tu coche guarda distancia hasta que el otro se ha apartado del todo y, si vais emparejados, se abre un poco.

## v225 · Menús sin el coche detrás, salida con semáforo y Difícil más duro

- **Fondo de los menús**: `#fondo` (grafito, franja diagonal con el color del equipo `--eq` y emblema tenue). El coche 3D ya no va detrás de ningún menú: `EST.conCoche(q)` solo lo deja en pantallas anchas, al lado de los paneles, en las pestañas que tratan del coche. El resto lleva la clase `limpio` en `body` y el plató no se dibuja (menos batería). `EST.rd` se sigue creando: podio, gala y sala de prensa lo usan, y por eso `est` se pone en cuanto existe.
- **Salida con semáforo** (`LAR`): cinco luces rojas y verde. El coche no se mueve hasta que se pisa (`me.go=0`). Se mide la reacción, el puesto en la parrilla y el récord (`slot.rea`, `SV.rea`, `SV.rea1`). Pisar con las cinco encendidas es salida anticipada: la primera vez avisa (`slot.sal1`), después 5 s. Quien llega con el gas pisado tiene que soltar y pisar. A los 3,2 s arranca solo.
- **Seis logros** de reacción: 0,40 / 0,30 / 0,25 / 0,20 s, el mejor de la parrilla y diez veces el mejor.
- **Toques en la primera vuelta**: `enSalida` + `guarda` levantan o frenan antes de dar al de delante (siempre con ayuda completa; en la salida con cualquiera). Daño de contacto ×0,3 y sin sanción en la primera vuelta.
- **DRS**: se abre solo con el botón y en cada zona de nuevo (`c.zA`); se cierra al soltar el gas.
- **Difícil**: `TECHO[2]` −0,009, `RIT` 0,022, márgenes de `ajRace`/`ajQuali`, reacciones de los rivales por nivel y `salidaIA` (buscan el hueco libre en la primera vuelta).

## v226 · Mejoras que dependen del circuito, desgaste según conduces y primera vuelta fluida

- **Selector de casco**: las miniaturas del diseño no se pintaban por unas comillas dobles de más en `helmet` (desde la v157).
- **Primera vuelta**: `guarda` ya no actúa en la vuelta 1, y después solo levanta (no frena) con la ayuda completa. En la vuelta 1 un toque por detrás es un empujón (`ini` en `pairs`: ×0,94 de velocidad, daño ×0,22, sin sanción). Los rivales se acompasan al de delante con tiempo en vez de clavar el freno (`drive`). Un contacto justo en la meta ya no puede contar una vuelta de más.
- **Mejoras** (`MEJ`, `perfOf(u,id)`): coeficientes por categoría `[punta, estirada, agarre rápidas, agarre lentas, tracción, agarre a la salida]`, ajustados con simulaciones y carreras de equipos especializados. `fastU` reparte las curvas entre aerodinámica y chasis. El motor manda en circuitos de rectas largas; en el resto, aerodinámica, chasis o tracción.
- **Quinta parte, Suspensión** (`n`): −9 % de desgaste por nivel (`gomaDe`, `c.ku`). El motor y la tracción gastan algo más; agarrar mejor, algo menos. Los rivales también la desarrollan. Las partidas guardadas empiezan con nivel 0.
- **Desgaste** (`GOM`, `gasta`): depende de la carga en curva, de ir a fondo en ella y del derrape. Cada piloto rival tiene su mano (`mano`, `c.es`, de 0,84 a 1,18). `GASTO` recalculado: la vida anunciada coincide con la mediana real. El ingeniero avisa si castigas o cuidas el neumático frente a lo previsto (`engLap`).
- **Mapas** (`MAPP`, `MAPA`, `MAPF`, `MAPG`): ataque +2,8 % de punta y 1,4 vueltas de gasolina por vuelta; ahorro −3,2 % y 0,66. `FUEL0` 1,08. El marcador enseña si ganas o pierdes margen y al cambiar de mapa sale la cifra. Los rivales alternan mapas con histéresis.

## v227 · Parada obligatoria, distancia en el botón del DRS, celebraciones y gala nuevas

- **Parada obligatoria** (`obl`, `falta`, `otraG`, `tocaOb`): a más de cinco vueltas, al menos una parada y dos neumáticos de seco distintos (libre de lo segundo quien monte intermedio o lluvia). Vale para el jugador y los rivales. Sin cumplirlo, 30 s al cruzar la meta (`OBS`). La estrategia no deja elegir «Sin parada», avisa si se repite compuesto y el ingeniero lo recuerda con tiempo y en la última oportunidad. Con sanciones, `order()` coloca a quien aún rueda por su llegada prevista.
- **Cinco vueltas o menos**: el duro llega al final en casi todos los circuitos (`wearK` 1,6) y los rivales también salen a no parar.
- **DRS**: el botón enseña en carrera la distancia al coche de delante (`c.drsG`, la misma medida que usa la regla), en verde por debajo de un segundo. La tabla usa el mismo dato para el de delante.
- **Personas** (`m3d/gente.js`): brazos con longitud real y giro repartido (`brazos`), codos que eligen la postura natural (`calcula`), puños y agarres nuevos, animación por curvas (`pista`), respiración (`vivo`) y andares (`anda`).
- **Llegada, celebración y podio** (`m3d/final.js`): gestos rehechos; las ruedas giran lo que avanza el coche. `centra` (`m3d/coches.js`) endereza y centra cada rueda sobre su eje: las delanteras iban descentradas un 7 % y por eso daban saltos.
- **Gala** (`m3d/gala.js`): los tres premiados salen andando de traje (`arteTraje`), reciben la copa en mano, la levantan ante el público y acaban juntos en las peanas. Los rótulos siguen los tiempos de la escena (`S`, `ENT`, `GRUPO`).

## v228 · Animaciones con más física y mejor imagen

- **Champán** (`m3d/champan.js`): cada gota sale de la boca de la botella con su velocidad y sigue su parábola con freno del aire; al nacer se calcula contra qué choca (suelo, escalones o personas) y ahí salpica. Tres clases: centro del chorro, gotas finas y bruma. Espuma en el cuello, corcho, charcos en el podio y monos que se mojan (`uMo`). Las gotas se dibujan después del desenfoque (`encima` en `cine.js`) para que no se deshagan.
- **El ganador baja del coche** (`SUBE`, `ENCIMA`, `CEL` en `m3d/final.js`): se quita del modelo el piloto fundido (triángulos dentro de una zona por categoría), se pone de pie, celebra, salta desde el pontón (o el capó, o el kart) con caída real, amortigua y enlaza con la celebración. La suspensión del coche acusa el peso.
- **Reloj del guion** (`hist`, `TB`, `LEN`): el parque cerrado va en segundos reales y la rociada al ganador, a cámara lenta.
- **Cuerpo** (`vivo`): el peso pasa de una pierna a otra, la cadera se ladea (`rol`) y los hombros compensan. Los de los lados rocían al ganador, que se gira y responde; a quien le da el chorro se aparta y cierra los ojos.
- **Tela** (`tela` en `m3d/gente.js`): muelles por zona (`uTl`) que retrasan y abomban el mono, y pliegues que salen al doblar codos y rodillas (`uFx`). Hay que pasar el tiempo a `postura(p,t)`.
- **Carrera** (`corre`, `FASES`, `zancada`): mecánicos y comisarios corren con ocho fases según los metros recorridos, sin patinar.
- **Confeti** (`confeti`): cañones y techo, revoloteo, brillo y piezas que se quedan en el suelo; también en la gala.
- Gorra con visera larga y curva, dientes y gestos de la cara más vivos, público que salta.

## v229 · Accidentes con el coche en tres dimensiones

- **Cuerpo del coche fuera de pista** (`paso3`, `cu3`, `q3`): cuatro ruedas con muelle y puntos rígidos (suelo, techo o arco, alerones). El morro se hunde, la carrocería se inclina, bota en hierba y grava (`bota`) y puede volcar en golpes fuertes. Solo en carrera; los karts no vuelcan. El movimiento en planta sigue en `pasoFuera`; en el aire o volcado cambia el rozamiento.
- **Ruedas**: giran o se bloquean según el deslizamiento, la dirección contravolantea y un golpe medio deja la rueda doblada (`c.rt`) en vez de arrancarla. Las sueltas ruedan lo que avanzan y caen tambaleándose.
- **Partículas**: chispas con altura, rebote y enfriamiento (`chispas`); piedras, tierra y césped (`tierra`, `TIE`); surcos; humo con semilla propia y seis tipos (`TH` en `m3d/motor3d.js`).
- **Auxilio** (`m3d/accidente.js`): comisarios que saltan la barrera, extintores con polvo, bandera amarilla que ondea y un cuarto que acompaña al piloto. El piloto sale del coche (`SALE`, `SUBE`), salta, se repone y se va andando; si ha volcado, sale gateando.
- **Coches parados en la pista** (`obstaculos`, `esquiva`, `contraParado`): los rivales frenan y los rodean en vez de atravesarlos; si les das tú, los empujas y te haces daño.
- **Presentación**: el cartel de abandono va abajo (en horizontal, a la derecha), se ocultan los botones, calla la radio, la cámara vibra sin saltos y la cámara lenta sale poco a poco.

## v230 · El botón del DRS cuando vas primero

- El botón medía siempre hasta el siguiente coche en la pista. Yendo líder, ese coche es el último de la fila, casi una vuelta por delante, y salía «+10 s». Ahora pone «Líder», y solo enseña segundos si hay un doblado a menos de dos.
- Si no vas primero y el siguiente en la pista va por detrás en la carrera, se enseña la distancia al que te precede en la clasificación. La regla del segundo no cambia.

## v231 · Los rivales pasan junto a un coche parado sin tocarlo

- `esquiva` busca el hueco libre entre **todos** los coches parados cercanos y lo revisa en cada paso. Antes elegía lado una sola vez, a menudo el de fuera, donde no cabía, y solo contaba el último coche.
- Por el hueco pasan de uno en uno: el de detrás cede y nadie se echa encima del que lleva al lado. Quien queda encerrado frena antes de llegar.
- La frenada ante un obstáculo (`c.evV`) manda sobre el piloto automático y sobre la velocidad mínima (`FLOOR`), que la anulaban.
- `rejoinOK`: un coche parado se reincorpora con menos hueco si los que llegan van muy despacio.
- Ocho pruebas de 12 accidentes (Serie Americana y las otras cuatro categorías), v230 → v231: instantes de roce con parados 1084 → 61; rivales montados unos sobre otros 13 413 → 6 212.

## v232 · Al bajar el modo de motor baja la velocidad

- `acc()` (en `drive`) no dejaba que la velocidad bajase con el gas pisado: al volver de Ataque a Normal o Ahorro, el coche conservaba la punta de Ataque. Ahora, por encima de la punta que da el motor en ese momento, el aire frena poco a poco hasta ella (unos 2 s de Ataque a Normal).
- Vale igual para lo que se gana con el rebufo, el DRS o el Push cuando se acaban. A los rivales ya les pasaba.

## v233 · Relanzadas desde atrás

- **Soltar el gas frena de verdad en la relanzada** (`drive`): lo que haga falta para no llegar al de delante y hasta pararse. Antes el coche no bajaba de su velocidad mínima (`FLOOR`, o más con todas las ayudas) aunque la fila fuese más lenta. Con dos mandos, el freno también llega a esa fuerza.
- **La fila ya no hace acordeón** (`scTick`): hacia atrás cada rival deja más hueco y mira el ritmo de toda la fila (`SC.vq`), no solo al de delante. Antes el frenazo del líder crecía de coche en coche y la cola se paraba.
- Los rivales frenan como mucho a 1,35 veces la punta por segundo (antes 1,9), menos de lo que puede frenar el jugador.
- «Te ha pillado el frenazo» solo sale si ibas con el gas pisado.
- Con dos mandos el aviso de luces apagadas no cambia; con uno recuerda que soltar el gas frena.
