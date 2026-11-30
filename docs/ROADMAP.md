# Roadmap y Visión de Diseño — Don't Leave the Table

> Documento de continuidad para el desarrollo en **Godot 4.7.2** rumbo a las **Olimpiadas de Programación de Juegos 2027 (UPTPC)** y futura expansión comercial en **Steam**.

---

## 1. Visión del Juego
- **Título:** *Don't Leave the Table*
- **Género:** Terror Psicológico en Primera Persona (3D) + Roguelite Táctico de Mesa (Dados de Hueso modificables + Cartas de Pacto + Reliquias).
- **Factor WOW:** Atmósfera cinematográfica oscura en 3D con post-procesado VHS/CRT dinámico, combinada con un bucle adictivo de sinergias en cascada sobre la mesa y eventos de supervivencia en la habitación donde el jugador debe levantarse (`Espacio`) con su linterna (`F`) antes de que la amenaza lo alcance.
- **Regla de Oro (Competencia):** **100% recursos propios** (geometría, shaders, UI y audio procedural con `AudioStreamGenerator`). Cero assets con derechos de terceros. Licencia **GNU GPL v3.0**.

---

## 2. Estado Actual (Fase 1 — Completada)
- Estructura base en `C:\Users\hecto\Downloads\GODOT\Dont_leave_the_table` verificada con Godot 4.7.2 (`GL Compatibility` para soportar Escritorio y Web).
- **Autoloads:** `GameEvents` (Event Bus), `GameState` (5 Sellos, Alma, Cordura, Fragmentos, eventos de apagón/puerta), `AudioManager` (síntesis procedural).
- **Datos y Lógica:** `CardData`, `DiceFaceData`, `RelicData`, `CardLibrary`, `TableResolver`.
- **Escena 3D (`scenes/main/main.tscn`):** Habitación oscura, lámpara oscilante, vela, La Entidad, Caja de Fusibles, Puerta con golpes, Cajón con botín y jugador FPS.
- **UI y Shader (`scenes/ui/table_hud.tscn`):** Bandeja de 3 dados re-tirables, mano de cartas, log de combos, alertas y shader `horror_vhs.gdshader`.
- **Git conectado:**
  - `origin`: `https://github.com/UPTPC/olimpiadas-programacion-juegos-2-hectorlamaquina.git` (`main` y `avance`).
  - `personal`: `https://github.com/hero4crack/Dont_leave_the_table.git` (`main`).

---

## 3. Próximas Fases (Plan de Ataque)

### Fase 2 — Sensación Táctil y "Juice" en la Mesa (Completada)
- [x] **Dados 3D físicos sobre la mesa:** Lanzar dados reales con `RigidBody3D` / animación de caída y lectura visual de caras, además de la bandeja rápida en UI.
- [x] **Cartas visuales 2D animadas:** Tarjetas con ilustraciones vectoriales/pixel-art propias, efecto de quemado/sangrado al jugarlas y *tween* de entrada/salida.
- [x] **Reacciones de La Entidad:** Que sus ojos sigan al jugador, su silueta se acerque al perder Alma y aparezcan susurros visuales cuando la cordura baja de 40%.
- [x] **Más sinergias adictivas:** Ampliar el catálogo a 15+ Cartas de Pacto, 8+ Reliquias y más modificaciones permanentes para las caras de los dados (`ECHO`, `BLOOD`, `CURSED`, `GOLD`).

### Fase 3 — Adicción y Rejugabilidad (Completada)
- [x] **Tienda / Altar de Fragmentos:** Usar los `Fragmentos` ganados entre partidas para desbloquear mejoras permanentes, nuevas cartas iniciales y reliquias (guardado local en `user://save_data.json`).
- [x] **Nuevos eventos de habitación:**
  - Sombra pasajera en la esquina (`CornerShadow` disipable con linterna).
  - Grabadora de cinta / radio (`TapeRecorder` con modificadores de riesgo-recompensa).
  - Batería limitada de la linterna recargable.
- [x] **Reglas especiales por Sello:** Cada Sello añade una maldición de mesa distinta para obligar a cambiar de estrategia.

### Fase 4 — Pulido, Despliegue Web y Entrega Final (En curso — Documentación y Pruebas Listas)
- [ ] **Exportación Web (HTML5)** desde Godot 4.7.2 y despliegue en la rama `produccion` (`export_presets.cfg` preconfigurado; pendiente instalar Export Templates `4.7.2.stable` y exportar `builds/web/index.html`).
- [x] **Pruebas y Documentación Técnica:** Suite automatizada en `scenes/tests/test_runner.tscn`, diagrama de arquitectura en `docs/ARCHITECTURE.md`, guía de juego en `docs/HOW_TO_PLAY.md` y `README.md` actualizado.
