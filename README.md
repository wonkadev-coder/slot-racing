# slot-racing

Juego de Scalextric para navegador (HTML + JavaScript, sin dependencias). Abre `index.html` para jugar.

- `index.html` — versión actual: dos circuitos (Circuit del Vallès y pista de prueba), dos controles (1 dedo, gas + freno), cámara que sigue al coche con minimapa y gráficos realistas.
- `cars/` — imágenes de los monoplazas (64 giros por decoración), generadas a partir de `modelos/f1.glb`.
- `modelos/` — modelos 3D de origen.
- `herramientas/render-coches/` — genera las imágenes de `cars/` a partir del modelo.
- `versiones/scalextric-realista.html` — versión anterior: gatillo analógico (ruleta, barra, deslizar, escalones, pulsar) e imanes.
- `3d.html` — prototipo en 3D (Three.js): misma física y controles, con coches en volumen, luz, sombras, desnivel y cámara trasera.
