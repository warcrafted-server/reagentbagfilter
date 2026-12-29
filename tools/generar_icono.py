#!/usr/bin/env python3
"""Recorta el fondo magenta de tools/arte/icono.jpeg y genera los iconos del juego (128x128).

Crea Media/Icon.tga y Media/MinimapIcon.tga, y docs/img/logo.png (400x400, para CurseForge) con el
fondo oscuro y el filete dorado. No toca el original. Herramienta de desarrollo: necesita Pillow y NumPy.
"""
import struct
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
LADO, MARGEN = 128, 3


def recortar(ruta):
    rgb = np.asarray(Image.open(ruta).convert("RGB"), dtype=np.float32)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    magenta = np.minimum(r, b) - g
    alfa = np.clip((110 - magenta) / 80, 0, 1)
    # En los bordes queda tinte del fondo: se limita rojo y azul al nivel del verde más un margen.
    borde = magenta > 30
    r2 = np.where(borde, np.minimum(r, g + 30), r)
    b2 = np.where(borde, np.minimum(b, g + 30), b)
    return np.dstack([r2, g, b2, alfa * 255])


def reducir(datos, lado_final=LADO, margen=MARGEN):
    alfa = datos[..., 3:] / 255
    caja = np.argwhere(datos[..., 3] > 40)
    (y0, x0), (y1, x1) = caja.min(0), caja.max(0) + 1
    # Con el color premultiplicado, los píxeles transparentes no tiñen el contorno al reducir.
    pre = np.dstack([datos[..., :3] * alfa, datos[..., 3]])[y0:y1, x0:x1]
    lado = max(pre.shape[:2])
    lienzo = np.zeros((lado, lado, 4), np.float32)
    y, x = (lado - pre.shape[0]) // 2, (lado - pre.shape[1]) // 2
    lienzo[y:y + pre.shape[0], x:x + pre.shape[1]] = pre
    util = lado_final - 2 * margen
    canales = [np.asarray(Image.fromarray(lienzo[..., i]).resize((util, util), Image.BOX)) for i in range(4)]
    out = np.zeros((lado_final, lado_final, 4), np.float32)
    out[margen:-margen, margen:-margen] = np.dstack(canales)
    a = out[..., 3:]
    color = np.where(a > 0, out[..., :3] / np.maximum(a / 255, 1e-6), 0)
    opaco = a[..., 0] > 8
    # Se extiende el color del contorno a lo transparente para que el filtrado no deje halo.
    for _ in range(4):
        suma = np.zeros_like(color)
        n = np.zeros(opaco.shape, np.float32)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            vecino = np.roll(opaco, (dy, dx), (0, 1))
            suma += np.roll(color, (dy, dx), (0, 1)) * vecino[..., None]
            n += vecino
        nuevos = ~opaco & (n > 0)
        color[nuevos] = suma[nuevos] / n[nuevos][..., None]
        opaco = opaco | nuevos
    return Image.fromarray(np.clip(np.dstack([color, a]), 0, 255).astype(np.uint8), "RGBA")


def guardar_tga(imagen, destino):
    cabecera = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, LADO, LADO, 32, 0x08)
    r, g, b, a = imagen.split()
    destino.parent.mkdir(parents=True, exist_ok=True)
    destino.write_bytes(cabecera + Image.merge("RGBA", (b, g, r, a)).transpose(Image.FLIP_TOP_BOTTOM).tobytes())


def logo(datos, lado=400, filete=6):
    y, x = np.mgrid[0:lado, 0:lado].astype(np.float32)
    # Fondo: pardo más claro en el centro y casi negro en los bordes.
    d = np.clip(np.hypot(x - lado / 2, y - lado / 2) / (lado * 0.52), 0, 1)[..., None]
    fondo = (1 - d) * (94, 68, 30) + d * (42, 33, 19)
    # Filete: degradado dorado en diagonal.
    t = (x + y) / (2 * lado - 2)
    paradas = (0, 0.125, 0.25, 0.31, 0.375, 0.5, 0.625, 0.75, 0.87, 1)
    colores = ((242, 206, 121), (200, 159, 84), (155, 109, 45), (143, 95, 34), (166, 118, 47),
               (210, 162, 72), (173, 126, 52), (124, 79, 26), (181, 138, 68), (233, 192, 106))
    oro = np.dstack([np.interp(t, paradas, [c[i] for c in colores]) for i in range(3)])
    borde = (np.minimum(np.minimum(x, y), lado - 1 - np.maximum(x, y)) < filete)[..., None]
    lienzo = Image.fromarray(np.where(borde, oro, fondo).astype(np.uint8), "RGB").convert("RGBA")

    objeto = reducir(datos, lado, 24)
    sombra = Image.new("RGBA", lienzo.size, (0, 0, 0, 0))
    sombra.paste((0, 0, 0, 170), (0, 8), objeto.getchannel("A"))
    lienzo.alpha_composite(sombra.filter(ImageFilter.GaussianBlur(9)))
    lienzo.alpha_composite(objeto)
    return lienzo


def main():
    datos = recortar(ROOT / "tools" / "arte" / "icono.jpeg")
    icono = reducir(datos)
    for nombre in ("Icon.tga", "MinimapIcon.tga"):
        destino = ROOT / "Media" / nombre
        guardar_tga(icono, destino)
        print(destino.relative_to(ROOT))
    logo(datos).convert("RGB").save(ROOT / "docs" / "img" / "logo.png", optimize=True)
    print("docs/img/logo.png")


if __name__ == "__main__":
    main()
