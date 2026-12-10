"""Gera arte/glifos.png: a folha das letras (64 numa fileira, 12x24 cada).
A ordem aqui tem de ser a mesma de GLIFOS em scripts/catalogo.gd.
Uso: python3 ferramentas/glifos.py  (precisa da fonte DejaVu Sans Mono Bold)"""
from PIL import Image, ImageDraw, ImageFont
G = " .,'\";:-~=+*^ox%#&@|/\\_Wv0HTi!M$" + "()[]<>{}?zsnuwmcVAXYKZNEB8░▒▓█◆●"
assert len(G) == 64, len(G)
f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf", 21)
im = Image.new("L", (64 * 12, 24), 0)
d = ImageDraw.Draw(im)
for i, c in enumerate(G):
    d.text((i * 12 + 6, 11), c, font=f, fill=255, anchor="mm")
im.save("arte/glifos.png")
