# Ficha de CurseForge: ReagentBagFilter

Todo lo que hay que rellenar en CurseForge, listo para copiar.

## 1. Datos del proyecto

| Campo | Valor |
|---|---|
| Nombre | `ReagentBagFilter – Auto Sort Profession Materials` |
| Juego / tipo | World of Warcraft → Addons |
| Categorías | «Bags & Inventory» y «Professions», o las más cercanas que ofrezca el formulario |
| Versión de juego | WoW Forever (Interface 16001) |
| Logo | `docs/img/logo.png` (400×400) |
| Licencia | «Other» → WNCL-1.0 (`https://github.com/warcrafted-server/reagentbagfilter/blob/master/LICENSE`) |
| Wiki | `https://campfire.techmarc.es/reagentbagfilter` (cuando la página esté en la web) |
| Source | `https://github.com/warcrafted-server/reagentbagfilter` |
| Issues | las del propio CurseForge |
| Website (Social links) | `https://campfire.techmarc.es` |
| Donaciones | `https://buymeacoffee.com/campfireaddons` |
| Project ID | 1920324 |

## 2. Resumen (Summary)

```
Choose which profession materials your reagent bag keeps: mining, skinning, cloth, herbs and more, right from the bag menu.
```

## 3. Descripción

En [CURSEFORGE_DESCRIPCION.md](CURSEFORGE_DESCRIPCION.md): se copia y se pega entera.

## 4. Imágenes

Capturas que tiene que hacer el usuario en el juego:

| Archivo | Qué se ve |
|---|---|
| `docs/img/reagentbagfilter-0.1.0-menu.png` | La bolsa de componentes con el menú y la lista de materiales abierta (principal) |
| `docs/img/reagentbagfilter-0.1.0-excepciones.png` | La ventana de excepciones con algún objeto en cada columna |
| `docs/img/reagentbagfilter-0.1.0-opciones.png` | Opciones → General |

Con ellas se hacen las láminas de 1280×720 (`herramientas/laminas.py` de `addons-web`).

Galería, en este orden, desde `addons-web/curseforge/reagentbagfilter/`:

| Archivo | Título |
|---|---|
| `reagentbagfilter-1.jpg` | `Pick the materials your reagent bag keeps` |
| `reagentbagfilter-2.jpg` | `Always keep and never keep lists` |

## 5. Primera subida paso a paso (solo una vez)

1. **Crear el proyecto**: en el Author Portal de CurseForge (*Create a project*), juego **World of Warcraft**, tipo **Addons**. Rellena nombre, resumen (§2), descripción (§3), categorías, licencia y logo (§1). Deja el proyecto sin publicar hasta subir el primer archivo.
2. **Project ID**: aparece en la ficha del proyecto («Project ID»). Se lo das a Claude: lo pone en `## X-Curse-Project-ID` del `.toc` en el commit de esa versión.
3. **Clave de la API (`CF_API_KEY`)**:
   1. Entra en <https://www.curseforge.com/account/api-tokens> con la cuenta dueña del proyecto.
   2. Crea un token con un nombre reconocible (p. ej. `ReagentBagFilter-github`) y cópialo: solo se muestra una vez.
   3. En GitHub: repositorio → **Settings** → **Secrets and variables** → **Actions** → **New repository secret**. Nombre exacto `CF_API_KEY`, pega el valor y guarda.
   4. Nunca va en el repositorio, en un archivo ni en el chat. Si se filtra, revócalo en la misma página y crea otro.
4. **Subir a GitHub** (con la aprobación del usuario para el push). Comprueba que el CI de `tests.yml` queda en verde.
5. **Primera versión**: cuando se pida, tag `vX.Y.Z` sobre el commit; `release.yml` empaqueta con BigWigs Packager y sube a CurseForge y GitHub (el tag debe coincidir con `VERSION`).
6. **Comprobar** en CurseForge: el archivo aparece, la versión de juego es la correcta, el registro de cambios sale en los dos idiomas y el proyecto pasa la revisión de CurseForge (la primera vez puede tardar).

## 6. Cada publicación

- Registro de cambios: sale de `docs/RELEASE_NOTES.md` (generado desde `docs/notas/`).
- Revisa si la versión cambia algo de lo que cuenta la descripción (§3), el resumen (§2) o las capturas (§4). Si es así, actualiza este documento **en el mismo commit** y después pega el texto nuevo en CurseForge (la descripción no se sincroniza sola).
- Tras publicar, anota la fecha en `docs/PUBLICACIONES.md`.

## 7. Estado de la ficha

| Elemento | Estado |
|---|---|
| Nombre, resumen, descripción, categorías, licencia | redactados; el nombre no se ha comprobado en CurseForge |
| Logo | hecho y aprobado |
| Capturas y láminas | hechas (la de opciones, solo en español y sin lámina) |
| Página en la web | preparada (web 0.49.0), sin desplegar |
| Project ID | 1920324 (proyecto creado) |
| `CF_API_KEY` | creado como secreto de GitHub |
| Remoto de GitHub y primer push | hechos |
