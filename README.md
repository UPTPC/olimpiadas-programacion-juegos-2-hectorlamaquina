# Don't Leave the Table

**Don't Leave the Table** es un videojuego de **terror psicológico 3D/2D roguelite** en primera persona desarrollado en **Godot 4.7.2** para las **Olimpiadas de Programación de Juegos 2027 (UPTPC)**.

---

## Concepto y Jugabilidad

Estás atrapado en una habitación oscura frente a **La Entidad**. Para sobrevivir cada Sello debes alcanzar la cuota de puntos combinando **Dados de Hueso modificables**, **Cartas de Pacto** y **Reliquias** que desencadenan sinergias en cascada.

Sin embargo, la partida no se queda en la mesa:
- **En la mesa:** Tira tus 3 dados de hueso, usa tu cordura para re-tirar caras estratégicas, juega cartas malditas que multiplican o alteran los resultados y acumula puntos antes de quedarte sin turnos.
- **En la habitación (3D Primera Persona):** La Entidad sabotea el entorno. Se corta la electricidad, algo golpea la puerta detrás de ti o aparecen anomalías. Debes levantarte de la mesa con tu linterna (`F`) para reparar la caja de fusibles, vigilar la puerta o buscar cartas prohibidas en el cajón antes de que el peligro te alcance.
- **Meta-progresión:** Cada partida otorga **Fragmentos** para desbloquear mejoras permanentes y sobrevivir a Sellos más profundos.

---

## Controles

| Acción | Control |
| :--- | :--- |
| Sentarse / Levantarse de la mesa | `Espacio` |
| Moverse (de pie) | `W`, `A`, `S`, `D` |
| Mirar alrededor (de pie) | `Mouse` |
| Interactuar (fusibles, puerta, cajón, mesa) | `E` |
| Encender / Apagar linterna | `F` |

---

## Arquitectura del Proyecto

```text
Don't Leave the Table/
├── project.godot              # Configuración Godot 4.7.2 (GL Compatibility: Desktop + Web)
├── LICENSE                    # Licencia GNU GPL v3.0
├── README.md                  # Documentación principal
├── icon.svg                   # Icono vectorial original
├── shaders/
│   └── horror_vhs.gdshader    # Post-procesado VHS/CRT y aberración cromática dinámica
├── scenes/
│   ├── main/main.tscn         # Habitación 3D de terror, iluminación, Entidad y objetos interactivos
│   └── ui/table_hud.tscn      # Interfaz de mesa (cartas, dados, sinergias, menú de fin de partida)
└── scripts/
    ├── autoload/
    │   ├── game_events.gd     # Event Bus centralizado (desacoplamiento por señales)
    │   ├── game_state.gd      # Máquina de estados, progresión de Sellos, cordura y eventos
    │   └── audio_manager.gd   # Síntesis procedural de audio de terror (100% libre de IP externa)
    ├── resources/
    │   ├── card_data.gd       # Recurso CardData (cartas de pacto)
    │   ├── dice_face_data.gd  # Recurso DiceFaceData (caras modificables de dado)
    │   └── relic_data.gd      # Recurso RelicData (reliquias pasivas)
    ├── core/
    │   ├── card_library.gd    # Catálogo de cartas, reliquias y caras iniciales
    │   └── table_resolver.gd  # Motor puro de resolución de combos y sinergias
    ├── main/
    │   └── main.gd            # Controlador de la habitación 3D, jugador FPS y eventos físicos
    └── ui/
        └── table_hud.gd       # Controlador de la mesa interactiva y HUD
```

---

## Propiedad Intelectual y Licencia

- **100% Recursos Propios:** Toda la geometría 3D, interfaz 2D, *shaders* y audio procedural (generado en tiempo real mediante `AudioStreamGenerator`) han sido creados específicamente para este proyecto sin material protegido de terceros.
- **Licencia:** Publicado bajo **GNU General Public License v3.0 (GPL-3.0)**. Consulta el archivo [LICENSE](LICENSE) para más detalles.
