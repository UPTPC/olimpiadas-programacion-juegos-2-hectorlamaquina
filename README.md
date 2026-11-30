# Don't Leave the Table

**Don't Leave the Table** es un videojuego de **terror psicológico 3D/2D roguelite** en primera persona desarrollado en **Godot 4.7.2** para las **Olimpiadas de Programación de Juegos 2027 (UPTPC)**.

---

## Concepto y Jugabilidad

Estás atrapado en una habitación oscura frente a **La Entidad**. Para sobrevivir cada Sello debes alcanzar la cuota de puntos combinando **Dados de Hueso modificables en 3D**, **16 Cartas de Pacto animadas**, **10 Reliquias** y **Maldiciones por Sello** que desencadenan sinergias en cascada.

Sin embargo, la partida no se queda en la mesa:
- **En la mesa:** Lanza tus 3 dados físicos sobre la mesa, usa tu cordura para re-tirar caras estratégicas (`BONE`, `ECHO`, `BLOOD`, `CURSED`, `GOLD`), juega cartas malditas con disolución por quemado y acumula puntos antes de quedarte sin turnos.
- **En la habitación (3D Primera Persona):** La Entidad sabotea el entorno. Se corta la electricidad, algo golpea la puerta detrás de ti o aparece una sombra en la esquina. Levántate con tu linterna (`F`, con batería limitada) para reparar la caja de fusibles, asegurar la puerta, disipar la sombra, buscar en el cajón o usar la grabadora de cinta.
- **Meta-progresión:** Cada partida otorga **Fragmentos** persistentes (`user://save_data.json`) para invertir en el **Altar de Fragmentos** y desbloquear mejoras permanentes.

---

## Documentación

- [Guía de Juego](docs/HOW_TO_PLAY.md)
- [Arquitectura Técnica y Despliegue Web](docs/ARCHITECTURE.md)
- [Roadmap de Desarrollo](docs/ROADMAP.md)

---

## Controles

| Acción | Control |
| :--- | :--- |
| Sentarse / Levantarse de la mesa | `Espacio` |
| Moverse (de pie) | `W`, `A`, `S`, `D` |
| Mirar alrededor (de pie) | `Mouse` |
| Interactuar (fusibles, puerta, cajón, grabadora, sombra, mesa) | `E` |
| Encender / Apagar linterna | `F` |

---

## Arquitectura del Proyecto

```text
Dont_leave_the_table/
├── project.godot              # Configuración Godot 4.7.2 (GL Compatibility: Desktop + Web)
├── export_presets.cfg         # Preset local de exportación Web (HTML5)
├── LICENSE                    # Licencia GNU GPL v3.0
├── README.md                  # Documentación principal
├── docs/
│   ├── ARCHITECTURE.md        # Diagrama de arquitectura, flujo de señales y guía de export
│   ├── HOW_TO_PLAY.md         # Guía completa de mecánicas y controles
│   └── ROADMAP.md             # Estado de las Fases 1-4
├── shaders/
│   ├── horror_vhs.gdshader    # Post-procesado VHS/CRT y aberración dinámica
│   └── card_burn.gdshader     # Disolución por quemado/sangrado de Cartas de Pacto
├── scenes/
│   ├── main/main.tscn         # Habitación 3D, Entidad, dados físicos y eventos
│   ├── ui/table_hud.tscn      # HUD de mesa, Altar de Fragmentos y susurros
│   └── tests/test_runner.tscn # Escena de pruebas automatizadas
└── scripts/
    ├── autoload/
    │   ├── save_manager.gd    # Persistencia local en user://save_data.json
    │   ├── game_events.gd     # Event Bus centralizado
    │   ├── game_state.gd      # Sellos, maldiciones, cordura, batería y eventos
    │   └── audio_manager.gd   # Síntesis procedural (100% libre de IP externa)
    ├── resources/             # CardData, DiceFaceData, RelicData
    ├── core/                  # CardLibrary (16 cartas, 10 reliquias) y TableResolver
    ├── main/                  # main.gd y table_dice_manager.gd (dados RigidBody3D)
    ├── ui/                    # table_hud.gd y pact_card.gd (arte vectorial + tweens)
    └── tests/run_tests.gd     # Suite automatizada de pruebas
```

---

## Pruebas Automatizadas

```powershell
Godot_v4.7.2-stable_win64_console.exe --headless --path . scenes/tests/test_runner.tscn
```

---

## Propiedad Intelectual y Licencia

- **100% Recursos Propios:** Toda la geometría 3D, interfaz 2D, emblemas vectoriales, *shaders* y audio procedural (`AudioStreamGenerator`) han sido creados específicamente para este proyecto sin material protegido de terceros.
- **Licencia:** Publicado bajo **GNU General Public License v3.0 (GPL-3.0)**. Consulta el archivo [LICENSE](LICENSE) para más detalles.
