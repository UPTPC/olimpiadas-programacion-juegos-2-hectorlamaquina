# Arquitectura Técnica — Don't Leave the Table

> Motor: **Godot 4.7.2** (`GL Compatibility` para Escritorio y Web HTML5).  
> Licencia: **GNU GPL v3.0** — **100% recursos propios** (geometría CSG/Mesh, shaders GLSL, UI procedural y audio sintetizado en tiempo real con `AudioStreamGenerator`).

---

## Diagrama de Arquitectura

```mermaid
flowchart TD
    subgraph Autoloads["Autoloads (Singletons)"]
        SM["SaveManager (user://save_data.json)"]
        GE["GameEvents (Event Bus)"]
        GS["GameState (Estado, Sellos, Eventos)"]
        AM["AudioManager (AudioStreamGenerator)"]
    end

    subgraph Core["Lógica Pura y Recursos"]
        CL["CardLibrary (16 Cartas, 10 Reliquias)"]
        TR["TableResolver (Sinergias y Maldiciones)"]
        RES["CardData / DiceFaceData / RelicData"]
    end

    subgraph Room3D["Escena 3D (main.tscn)"]
        MAIN["main.gd (Jugador FPS, Entidad, Luces)"]
        TDM["TableDiceManager (3 Dados RigidBody3D)"]
        OBJ["FuseBox / LockedDoor / StorageDrawer / TapeRecorder / CornerShadow"]
    end

    subgraph UI2D["Interfaz 2D (table_hud.tscn)"]
        HUD["table_hud.gd (TopBar, Altar, Susurros)"]
        PC["PactCard (Emblemas _draw + card_burn.gdshader)"]
        VHS["VHSOverlay (horror_vhs.gdshader)"]
    end

    SM --> GS
    GS --> CL
    GS --> TR
    CL --> RES
    TR --> RES
    GS -->|Emite señales| GE
    GS -->|Dispara SFX| AM
    GE --> MAIN
    GE --> TDM
    GE --> HUD
    HUD --> PC
    HUD --> VHS
    MAIN --> OBJ
```

---

## Flujo de Datos y Desacoplamiento

1. **Event Bus (`GameEvents`):** Ningún nodo de UI ni objeto 3D modifica el estado directamente; invocan métodos en `GameState` y reaccionan a señales (`mode_changed`, `dice_rolled`, `card_played`, `room_event_triggered`, `flashlight_changed`, `seal_curse_changed`, etc.).
2. **Motor puro de mesa (`TableResolver`):** Calcula la suma base, etiquetas de dados (`BONE`, `ECHO`, `BLOOD`, `CURSED`, `GOLD`), pares/tríos, reliquias activas, bonificación de grabadora y maldiciones del Sello actual sin acoplarse a nodos visuales.
3. **Persistencia (`SaveManager`):** Guarda y carga en `user://save_data.json` los `Fragmentos` acumulados, récords y niveles de las 6 mejoras permanentes del **Altar de Fragmentos**.
4. **Audio Procedural (`AudioManager`):** Genera un *drone* ambiental continuo y ráfagas de efectos (`play_dice_roll`, `play_card_snap`, `play_door_knock`, `play_tape_static`, `play_shadow_banish`, etc.) sin archivos externos.

---

## Pruebas Automatizadas

Ejecutar la suite de pruebas de lógica en modo *headless*:

```powershell
Godot_v4.7.2-stable_win64_console.exe --headless --path . scenes/tests/test_runner.tscn
```

---

## Exportación Web (HTML5) y Despliegue en `produccion`

El archivo local `export_presets.cfg` está preconfigurado con el preset `"Web"` (`GL Compatibility`, salida en `builds/web/index.html`).

1. En Godot 4.7.2: **Editor → Manage Export Templates → Download and Install** para instalar las plantillas `4.7.2.stable`.
2. Exportar desde CLI o desde el editor:
   ```powershell
   Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Web" builds/web/index.html
   ```
3. Publicar el contenido de `builds/web/` en la rama `produccion` (con GitHub Pages activado si se desea jugar directo en navegador).
