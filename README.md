# slot-racing

Juego de Scalextric para navegador (HTML + JavaScript, sin dependencias). Abre `index.html` para jugar.

- `index.html` — versión actual: carrera de 20 coches en cuatro carriles con zonas de cambio de carril, tráfico y rebufo; dos circuitos, dos controles (1 dedo, gas + freno), cámara que sigue al coche, minimapa y torre de posiciones.
- `cars/` — imágenes de los monoplazas (48 giros por decoración, diez equipos), generadas a partir de `modelos/f1.glb`.
- `modelos/` — modelos 3D de origen.
- `herramientas/render-coches/` — genera las imágenes de `cars/` a partir del modelo.
- `versiones/scalextric-realista.html` — versión anterior: gatillo analógico (ruleta, barra, deslizar, escalones, pulsar) e imanes.
- `3d.html` — prototipo en 3D (Three.js): misma física y controles, con coches en volumen, luz, sombras, desnivel y cámara trasera.
