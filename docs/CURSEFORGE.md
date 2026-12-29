# Ficha de CurseForge: ReagentBagFilter

Todo lo que hay que rellenar en CurseForge, listo para copiar. Se actualiza en cada versión que cambie algo visible (ver «Cada publicación»). Sustituye los textos entre `<…>` antes de publicar.

## 1. Datos del proyecto

| Campo | Valor |
|---|---|
| Nombre | `ReagentBagFilter` |
| Juego / tipo | World of Warcraft → Addons |
| Categorías | <las más cercanas que ofrezca el formulario; los nombres exactos pueden variar> |
| Versión de juego | WoW Forever (Interface 16001); en CurseForge, la versión de Classic que ofrezca |
| Logo | `docs/img/logo.png` (400×400). Debe tener un motivo relacionado con el nombre, no solo iniciales |
| Licencia | «Other» → WNCL-1.0 (texto en `LICENSE`; si pide enlace: `https://github.com/warcrafted-server/reagentbagfilter/blob/master/LICENSE`) |
| Enlace al código | `https://github.com/warcrafted-server/reagentbagfilter` |
| Enlace de incidencias | `https://github.com/warcrafted-server/reagentbagfilter/issues` |
| Project ID | pendiente: se ve en la ficha tras crear el proyecto; va en `## X-Curse-Project-ID` del `.toc` |

## 2. Resumen (Summary, máx. 250 caracteres)

Inglés (la ficha de CurseForge es en inglés; no tiene campo por idioma):

```
Choose which profession materials your reagent bag keeps: mining, skinning, cloth, herbs and more, right from the bag menu.
```

Español (README y GitHub):

```
Elige qué materiales guarda tu bolsa de componentes: minería, peletería, tela, hierbas y más, desde el menú de la bolsa.
```

Si el texto pasa de 250 caracteres, escribe aquí una versión más corta para CurseForge.

## 3. Descripción general (pegar en CurseForge, formato Markdown/HTML)

Inglés primero y español debajo. Actualízala cada vez que cambie la funcionalidad.

```markdown
# ReagentBagFilter

<one-line pitch in English>

Exclusive to **WoW Forever**. Type `/rbf` to open it.

## Features

- <feature 1>
- <feature 2>

## Commands

`/rbf` <what it does>

## Notes

- <limits, where data is saved, known issues>

## Links

- Source code and issues: https://github.com/warcrafted-server/reagentbagfilter
- License: WNCL-1.0 (WarCrafted Non-Commercial License)

---

# ReagentBagFilter (español)

<frase de presentación en español>

Exclusivo para **WoW Forever**. Escribe `/rbf` para abrirlo.

## Características

- <característica 1>
- <característica 2>

## Comandos

`/rbf` <qué hace>

## Notas

- <límites, dónde se guardan los datos, problemas conocidos>

## Enlaces

- Código e incidencias: https://github.com/warcrafted-server/reagentbagfilter
- Licencia: WNCL-1.0 (WarCrafted Non-Commercial License)
```

## 4. Imágenes (galería del proyecto)

CurseForge acepta capturas en la pestaña **Images**. Las hace el usuario en el juego y se nombran `docs/img/<nombre>-X.Y.Z-<tema>.png` (no se inventan). Al menos 3-4: la ventana principal, la función estrella, los ajustes y, si hay, el botón del minimapa. La primera sube como imagen principal. Al cambiar de versión, sustituye solo las que ya no se parezcan a la interfaz. Pie de cada imagen en inglés.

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
| Nombre, resumen, descripción, categorías, licencia | por redactar (§1-§3) |
| Logo | provisional (iniciales): sustituir por uno con motivo |
| Capturas | pendientes (las hace el usuario) |
| Project ID | pendiente (hay que crear el proyecto) |
| `CF_API_KEY` | pendiente (secreto de GitHub, lo crea el usuario) |
| Remoto de GitHub y primer push | pendiente (necesita aprobación) |
