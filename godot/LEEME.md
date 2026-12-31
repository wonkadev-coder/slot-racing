# Motorsport Driver · versión Godot

Paso del juego web a Godot, con el mismo juego (vista desde arriba que gira con tu coche, mantener pulsado para acelerar, cambiar de carril en las rectas, salirte si entras pasado) y mejores gráficos, interfaz y menús.

La versión web (`index.html`, en la raíz del repositorio) sigue siendo el juego completo mientras esta se pone a su altura.

## Qué está hecho

**Fase 1** — carrera jugable en 3D: circuito con asfalto, pianos, grava, muros, árboles y tribuna; coches con la decoración de su equipo; física de carril de la web, rebufo, tráfico, salidas de pista; HUD con posición, torre, semáforo y resultados.

**Fase 2** — menús y todas las categorías:
- **Portada** con tu coche girando en un estudio 3D: Trayectoria, Modo libre y Ajustes.
- **Modo libre** con las tres pestañas de la web: *Circuito* (mapa, longitud, vuelta aproximada, desgaste), *Coche* (Kart, Promoción, Fórmula 1, IndyCar y GT; sus 50 equipos con estadísticas del coche y pilotos con su nota) y *Carrera* (distancia 3 v. / 5 v. / 25 / 50 / 100 %, rivales Ninguno / Fácil / Normal / Difícil, salida Qualy o 1.º … 20.º).
- Las cinco categorías corren con sus prestaciones de la web (punta, agarre, frenos, aceleración, tolerancia al derrape, largo del coche) y sus parrillas completas (30, 30, 22, 27 y 20 coches) con los mismos pilotos.
- **Ajustes** con las mismas opciones que la web (se guardan).
- **Trayectoria**: importar la partida de la web (el mismo texto de «Exportar partida») y ver su resumen.
- **Pausa** en carrera (Seguir, Reiniciar, Salir al menú) y resultados con Repetir / Menú.

**Fase 2b — gráficos realistas**:
- Cielo real (HDRI CC0 de Poly Haven, `assets/cielo/`) para la luz ambiente y los reflejos; sol con sombras de borde suave en 4 cortes; oclusión ambiental (SSAO + SSIL), reflejos en pantalla (SSR), brillo, neblina de distancia que se ilumina hacia el sol y tonos AgX.
- Texturas PBR propias (color, relieve y rugosidad) generadas con `herramientas/texturas/generar.py`: asfalto con árido, hierba, grava y hormigón, mezcladas a dos escalas para que no se note la repetición.
- Asfalto con goma oscura en la trazada, marcas de frenada antes de las curvas, pintura blanca gastada y preparado para pista mojada (`wet`); pianos de hormigón pintado con relieve y estrías; grava rastrillada; muro de hormigón con publicidad y valla de seguridad de malla con postes; árboles hechos de varias copas con tronco.
- Coches con pintura metalizada con barniz, fibra de carbono tejida y neumáticos de goma.
- Efectos de cámara de televisión: desenfoque de movimiento solo en el suelo (lee la profundidad: coches, muros y árboles quedan nítidos), aberración en las esquinas, viñeteado y grano.
- Cámaras: desde arriba (la del juego), detrás, **televisión** (cámaras fijas en la pista, por encima de la valla, con zoom y desenfoque del fondo) y **helicóptero**. Se cambian con «CÁMARA» o en Ajustes.
- Gráficos «Baja» en Ajustes: sin oclusión, sin reflejos, sin efectos de cámara y con menos árboles (para móviles).

**Fase 2c — ruedas, humo y lluvia**:
- Las ruedas giran con la velocidad y las delanteras giran el volante en las curvas y al cambiar de carril (el script de Blender separa las cuatro ruedas con su eje en el buje).
- Humo de neumáticos al derrapar y en la salida, polvo al salirse por grava o hierba (`scripts/fx.gd`).
- Lluvia («Clima» en Modo libre: Seco, Lluvia o Al azar): cielo cubierto y luz suave, asfalto oscuro y brillante con charcos de espejo y anillos de gotas, hierba mojada, gotas cayendo, salpicaduras en el suelo, nube de agua detrás de cada coche y gotas en el objetivo en las cámaras de TV y helicóptero. Con lluvia hay menos agarre (80 %) y algo menos de punta.

Modelos: Fórmula 1 (`assets/f1.glb`) y Promoción (`assets/f4.glb`). Hasta tener los suyos, IndyCar usa el de F1 y Kart y GT el de Promoción. Para poner los tuyos (los de Google Drive), pásalos por `herramientas/godot-modelos/preparar_coche.py` y guárdalos como `assets/kart.glb`, `assets/gt.glb` o `assets/indy.glb`: el juego los usa solos si existen (con el morro hacia −X). Si el modelo trae sus propias texturas, se respetan.

### Entorno

- `Track.height(x, z)` da la altura del terreno en cualquier punto (ruido suave, llano cerca de la meta, colinas lejos); pista, muros, árboles y coches se apoyan en ella. `Track.relief = 0` lo deja todo llano.
- Público (`_crowd`), objetos de boxes (`_pit_props`) y pórtico de salida (`_gantry`) se generan por código con MultiMesh.

### Texturas fotográficas

- `assets/tex/`: asfalto de circuito, asfalto de escapatoria, hierba, grava y hormigón escaneados (Poly Haven, CC0, 2K): `*_color.jpg`, `*_normal.jpg` y `*_arm.jpg` (oclusión, rugosidad, metal). Sustituyen a las texturas generadas por `herramientas/texturas/generar.py`.

### Modelos 3D reales

- `assets/f1.glb`, `f4.glb`, `gt.glb`, `indy.glb`, `kart.glb`: los modelos del Drive simplificados a unos 260.000 triángulos con `herramientas/godot-modelos/simplificar.py` y con las ruedas separadas con `separar_ruedas.py` (nodos `rueda_di`, `rueda_dd`, `rueda_ti`, `rueda_td`; material `carroceria` y `rueda`). En el juego, las zonas blancas de la textura se pintan con los colores del equipo (`Race._textured`).
- `assets/entorno/safety_car.glb`: el safety car (con sus ruedas separadas).
- `assets/entorno/tribuna.glb`, `boxes.glb`, `valla.glb`: tribuna, edificio de boxes y valla publicitaria.
- `assets/entorno/arbol.png`, `pino.png`, `pinonero.png`: imagen de cada árbol (de `arbol_imagen.py`), puesta en tres planos cruzados.

### Vista desde arriba con calidad de cine

- Una sola vista: desde arriba, recta hacia abajo y con teleobjetivo (campo de 14°, a unos 160 m de altura).
- `assets/cine/f1`, `f4`, `gt`, `indy`, `kart`, `sc` (`_a.png`, `_b.png`, `.json`): cada coche renderizado de antemano con Blender Cycles desde arriba (`herramientas/godot-modelos/coche_cine.py`), con el mismo cielo y el mismo sol del juego. Son 32 imágenes (una por cada rumbo del sol respecto al coche) y una más con cielo cubierto. `_a` lleva lo que no cambia y la sombra; `_b` la luz que recibe la pintura (rojo: color 1 del equipo, verde: color 2). `Race.build_sprite` monta la imagen y `_sprite_light` elige el rumbo en cada momento, mezclando las dos imágenes vecinas.
- `assets/cine/arboles.png`, `arboles_sombra.png`, `arboles.json`: los tres árboles vistos desde arriba en 4 giros cada uno, con su sombra aparte (`arbol_cine.py`). `Track._trees_top`.
- Los `.png.import` de `assets/cine` llevan `fix_alpha_border=false` (las imágenes de los coches van con el color ya multiplicado por la transparencia) y mipmaps activados: no hay que cambiarlo.
- Con `--3d` en la línea de órdenes se vuelve a los coches en 3D y a las otras cámaras (`--cam=1..3`), para comparar.

### Trayectoria y carrera completas (igual que la web)

- `scripts/career.gd`, `career_base.gd`, `career_world.gd`, `career_flow.gd` — autoload `Career`: toda la lógica de la trayectoria con los mismos nombres de función que `index.html`. `Game.sv` tiene exactamente la estructura de la partida de la web, así que los códigos de partida valen en los dos sentidos.
- `scripts/svg.gd`, `helmet.gd` — casco, dorsal, escudos, banderas, copas, iconos y mapas, generados como SVG igual que la web. Datos y tablas en `assets/ui/`.
- `scripts/ui.gd`, `ui_style.gd` — componentes de interfaz con el estilo de la web (360 px de la web = 540 aquí). `scenes/ui_demo.tscn` los enseña todos.
- `scenes/career.tscn`, `scripts/career_ui.gd` — anfitrión de las pantallas (`go`, `repaint`, `back`, `start_race`). `career_ui_hub*.gd`: pantalla principal, pestañas, fichas y Ajustes. `career_ui_flow*.gd`: nueva partida, pruebas, contrato, resultados, podio, prensa, entrevistas, periódico, fin de temporada y retirada.
- La carrera recibe `Game.race_cfg = Career.careerRace()` y deja el resultado en `Game.race_cfg.result`; al terminar vuelve a `career.tscn` en la pantalla «Results».
- `scripts/quali.gd`, `strat.gd`, `audio.gd` — clasificación, estrategia y sonido. `race.gd` lleva neumáticos, gasolina, boxes, clima, penalizaciones y radio con las cifras de la web.
- `assets/decoraciones/<categoría>-<equipo>.png` — decoración de cada coche, generada con el `liveryCanvas` de `herramientas/render-coches/mrender-textura.html` a partir de `data/teams.json`.
- `Track.pit_web()` da la calle de boxes de la web para cada circuito. `Race.refLap()` da la vuelta de referencia con la física de la carrera sin abrir escena; `Career.simLap` la usa. `data/perfiles.json` guarda las claves de cada circuito ya calculadas (si cambia la física, bórralo y se recalcula).
- Con `Game.opt.pf = 1` (Ajustes → Medidor) la carrera enseña la línea de rendimiento (`Hud.pfAdd`).
- `data/en.json` — textos en inglés (`Game.T()`).
- Pruebas: `career.tscn` admite `--save= --screen= --tab= --sub= --shot= --simrace --quit --nosave`.

## Cómo abrirlo

1. Instala **Godot 4.8** (versión estándar): <https://godotengine.org/download>.
2. En el gestor de proyectos, **Importar** → `godot/project.godot`.
3. Pulsa **F5** para jugar.

## Controles

| Acción | Ordenador | Móvil |
|---|---|---|
| Acelerar | mantener pulsado el ratón en la pista | mantener el dedo en la pista |
| Cambiar de carril | ← / → (o A / D), o los botones «CARRIL» | botones «CARRIL» (con otro dedo mientras aceleras) |
| Pausa | Esc / P o botón «PAUSA» | botón «PAUSA» |
| Repetir | R | botón «REPETIR» en los resultados |

## Archivos

- `scripts/game.gd` — autoload `Game`: datos (circuitos, categorías, equipos, pilotos), ajustes y Modo libre guardados en `user://ajustes.json`, partida importada en `user://partida.json`, vueltas de carrera como en la web y fundido entre pantallas.
- `scripts/menu.gd` — portada, Modo libre, Ajustes y Trayectoria, con el estudio 3D.
- `scripts/track.gd` — trazado y geometría del circuito.
- `scripts/race.gd` — carrera y física, con las prestaciones de cada categoría.
- `scripts/hud.gd` — interfaz de carrera, pausa y resultados.
- `scripts/main.gd` — escena de carrera: luz, cielo, cámara.
- `data/` — sacado de `index.html`: `tracks.json`, `classes.json`, `teams.json` y `drivers.json` (los pilotos de `genWorld(20260)`).

## Pruebas sin abrir el editor

```
godot --headless --path godot res://scenes/main.tscn -- --cls=0 --track=12 --auto --sim=120 --quit
```
simula una carrera (`--cls` 0 F1, 1 GT, 2 Kart, 3 Promoción, 4 IndyCar; también `--team`, `--laps`, `--diff`, `--grid`, `--rain=1` para lluvia, `--sc=8` para que salga el safety car a los 8 s de carrera (`--scmode=vsc` para el virtual) y `--fxtest` para soltar humo y polvo a propósito). Con `--shot=captura.png --wait=3` (sin `--headless`) guarda una captura. El menú: `res://scenes/menu.tscn -- --page=free --tab=1 --shot=menu.png`.

## Siguientes fases

- Guardado en la nube.
- Exportar a Android.
