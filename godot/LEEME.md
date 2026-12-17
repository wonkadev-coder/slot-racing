# Motorsport Driver · versión Godot

Fase 1 del paso a Godot: **una carrera jugable de Fórmula 1** con coches y circuito en 3D, la misma vista desde arriba que gira con tu coche y el mismo estilo de juego que la versión web (mantener pulsado para acelerar, soltar para levantar, cambiar de carril en las rectas, salirte si entras pasado en una curva).

La versión web (`index.html`, en la raíz del repositorio) sigue siendo el juego completo mientras esta se pone a su altura.

## Cómo abrirlo

1. Instala **Godot 4.8** (versión estándar, no hace falta la de .NET): <https://godotengine.org/download>.
2. En el gestor de proyectos de Godot, pulsa **Importar** y elige `godot/project.godot` de este repositorio.
3. La primera vez tarda un poco en importar el coche y las fuentes. Después pulsa **F5** (o el botón ▶) para jugar.

## Controles

| Acción | Ordenador | Móvil |
|---|---|---|
| Acelerar | mantener pulsado el ratón en la pista | mantener el dedo en la pista |
| Cambiar de carril | ← / → (o A / D), o los botones «CARRIL» | botones «CARRIL» (con otro dedo mientras aceleras) |
| Cámara (desde arriba / detrás del coche) | C o botón «CÁMARA» | botón «CÁMARA» |
| Siguiente circuito | N o botón «CIRCUITO ›» | botón «CIRCUITO ›» |
| Repetir | R, o tocar en los resultados | tocar en los resultados |

## Qué hay

- `scripts/track.gd` — construye el circuito a partir de los mismos puntos que la web (`data/tracks.json`, los 38 circuitos): asfalto con grano y goma en los carriles, líneas blancas, línea de meta a cuadros y cajones de parrilla, pianos en las curvas cerradas, escapatorias de asfalto y grava, muros con paneles, césped con franjas de corte, árboles y tribuna con público.
- `scripts/race.gd` — la carrera: física de carril de la web pasada a metros (1 unidad web = 0,15 m), rebufo, tráfico, cambios de carril, derrapes y salidas, IA que mira la velocidad segura por delante, vueltas y resultado.
- `scripts/hud.gd` — interfaz: posición, vuelta, velocidad, última vuelta, torre de tiempos, semáforo, cartel de salida, botones y resultados. Fuentes Barlow (licencia OFL, en `assets/fonts`).
- `scripts/main.gd` — luz del sol con sombras, cielo, tonos de imagen (AgX), oclusión ambiental, brillo, niebla de distancia y cámara.
- `assets/f1.glb` — el monoplaza, sacado de `modelos/f1.glb` con Blender (`herramientas/godot-modelos/preparar_coche.py`): de 870.000 a 52.000 triángulos y con zonas de material (carrocería, carbono, neumático, llanta). La decoración de cada equipo se pinta por zonas con un shader.

Gráficos: en ordenador usa el renderizador **Forward+** (con oclusión ambiental); en móvil, **Mobile**.

## Pruebas sin abrir el editor

```
godot --headless --path godot -- --track=10 --auto --sim=150 --quit
```
simula 150 segundos de carrera con tu coche en automático y escribe la clasificación. Con `--shot=captura.png --wait=3` (sin `--headless`) guarda una captura y sale. `--cam=1` usa la cámara trasera.

## Siguientes pasos

1. Probarlo en tu ordenador y decidir si el salto visual compensa.
2. Neumáticos, gasolina, boxes, clima, safety car y clasificación.
3. Menús, trayectoria y guardado (el formato de partida de la web se puede reutilizar).
4. Exportar a Android (APK) y ajustar el rendimiento en el móvil.
