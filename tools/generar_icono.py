#!/usr/bin/env python3
"""Icono de ReagentBagFilter: una bolsa de materiales con un embudo de filtro, en madera oscura y filete dorado.

Crea docs/img/logo.png (400x400, para CurseForge) y Media/Icon.tga y Media/MinimapIcon.tga (64x64, para el juego).
Herramienta de desarrollo: necesita Pillow.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
S = 4  # supermuestreo sobre un lienzo lógico de 400
ORO, ORO_OSCURO = (222, 176, 72, 255), (120, 88, 36, 255)
CUERO, CUERO_LUZ, BORDE = (139, 94, 52, 255), (176, 124, 70, 255), (48, 30, 14, 255)


def e(*valores):
    return [v * S for v in valores]


def puntos(*pares):
    return [(x * S, y * S) for x, y in pares]


def dibujar():
    lado = 400 * S
    imagen = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
    p = ImageDraw.Draw(imagen)
    p.rounded_rectangle((0, 0, lado - 1, lado - 1), radius=70 * S, fill=(26, 19, 13, 255))

    brillo = Image.new("RGBA", imagen.size, (0, 0, 0, 0))
    ImageDraw.Draw(brillo).ellipse(e(70, 90, 330, 350), fill=(255, 190, 60, 110))
    imagen.alpha_composite(brillo.filter(ImageFilter.GaussianBlur(34 * S)))

    p.rounded_rectangle(e(14, 14, 386, 386), radius=58 * S, outline=ORO, width=8 * S)
    p.rounded_rectangle(e(32, 32, 368, 368), radius=42 * S, outline=ORO_OSCURO, width=3 * S)

    # Materiales asomando: un cristal, una hoja y un lingote.
    p.polygon(puntos((146, 62), (176, 92), (162, 150), (128, 150), (118, 96)), fill=(92, 170, 235, 255), outline=BORDE, width=5 * S)
    p.polygon(puntos((146, 62), (148, 150), (128, 150), (118, 96)), fill=(160, 214, 255, 255), outline=BORDE, width=5 * S)
    p.ellipse(e(188, 56, 246, 160), fill=(98, 170, 68, 255), outline=BORDE, width=5 * S)
    p.line(puntos((216, 72), (216, 156)), fill=(196, 232, 150, 255), width=5 * S)
    p.polygon(puntos((240, 112), (288, 96), (300, 152), (246, 158)), fill=(212, 120, 64, 255), outline=BORDE, width=5 * S)

    # La bolsa: cuerpo, cuello fruncido y cordón.
    p.ellipse(e(76, 150, 324, 358), fill=CUERO, outline=BORDE, width=8 * S)
    p.ellipse(e(100, 168, 190, 280), fill=CUERO_LUZ)
    p.polygon(puntos((112, 128), (288, 128), (262, 188), (138, 188)), fill=CUERO, outline=BORDE, width=8 * S)
    p.rounded_rectangle(e(122, 168, 278, 196), radius=14 * S, fill=ORO, outline=BORDE, width=5 * S)

    # El embudo del filtro.
    p.polygon(puntos((136, 222), (264, 222), (217, 276), (217, 322), (183, 306), (183, 276)), fill=(255, 214, 92, 255),
              outline=BORDE, width=8 * S)
    return imagen.resize((400, 400), Image.LANCZOS)


def main():
    logo = dibujar()
    (ROOT / "docs" / "img").mkdir(parents=True, exist_ok=True)
    (ROOT / "Media").mkdir(exist_ok=True)
    logo.save(ROOT / "docs" / "img" / "logo.png")
    pequeno = logo.resize((64, 64), Image.LANCZOS)
    pequeno.save(ROOT / "Media" / "Icon.tga")
    pequeno.save(ROOT / "Media" / "MinimapIcon.tga")
    print("Iconos de ReagentBagFilter generados")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
