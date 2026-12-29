# Desarrollo y pruebas en el juego

El juego carga el addon desde la carpeta del repositorio mediante un enlace. `tools/enlazar.py` lo gestiona (carpeta `AddOns` de WoW Forever: se detecta sola o se indica con `--addons RUTA` o la variable `WOW_ADDONS`).

```
python tools/enlazar.py dev        # AddOns/ReagentBagFilterDev -> este repo (unión de directorios en Windows, sin administrador)
python tools/enlazar.py publico    # AddOns/ReagentBagFilter = copia real de lo que se publica
python tools/enlazar.py estado
python tools/enlazar.py quitar dev|publico
```

- **Desarrollo** (`ReagentBagFilterDev`, «ReagentBagFilter (dev)», usa `ReagentBagFilterDev.toc`): los cambios se ven con `/reload`. Es lo que se usa mientras se programa.
- **Público** (`ReagentBagFilter`, usa `ReagentBagFilter.toc`): la copia exacta del paquete, para comprobar que lo que se subirá funciona antes de publicar. Se vuelve a ejecutar el comando tras cada cambio.
- Comparten globales y datos guardados (`ReagentBagFilterDB`): en la pantalla de addons del juego, activa solo uno.
- `ReagentBagFilterDev.toc` se genera con `python tools/toc_dev.py`.
