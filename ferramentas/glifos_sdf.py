"""Gera arte/glifos_sdf.png: a folha nova das letras, em "campo de distância" (SDF).
128 letras numa grade de 16 x 8, cada uma com 64 x 128 pixels. Em cada pixel, 0.5 é a borda da letra,
mais claro é dentro e mais escuro é fora (até ESPALHA pixels). Assim a letra fica nítida em qualquer
tamanho, e dá para engrossar, afinar e pôr uma sombra em volta dela no shader.

As 64 primeiras são as mesmas e na mesma ordem de GLIFOS em scripts/catalogo.gd (os projetos guardam
as letras pelo caractere, então nada muda para eles). As 64 novas: traços (grama, contornos), curvas
(folhagem), pontos e texturas, e blocos.
Uso: python3 ferramentas/glifos_sdf.py  (precisa de numpy, scipy, Pillow, fontTools e das fontes DejaVu)"""
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from fontTools.ttLib import TTFont
from scipy.ndimage import distance_transform_edt

ANTIGAS = " .,'\";:-~=+*^ox%#&@|/\\_Wv0HTi!M$()[]<>{}?zsnuwmcVAXYKZNEB8░▒▓█◆●"
NOVAS = ("│─╱╲╳┃━¦ıǀǁʹ¸ʻ˜ˆ"  # traços
	"╭╮╯╰⌒‿∩∪⊂⊃≈∼≋ʃζξ"  # curvas
	"•∙◦○°˚¨˙…∴∵✶✦✧♣♠"  # pontos e texturas
	"♦§¶ƒψφθΩλ∫≡▀▄▌▐▲")  # formas e blocos
G = ANTIGAS + NOVAS
assert len(ANTIGAS) == 64 and len(NOVAS) == 64 and len(set(G)) == 128, (len(ANTIGAS), len(NOVAS), len(set(G)))

L, A = 64, 128  # cada letra
K = 4  # desenha 4x maior e reduz (bordas certas)
ESPALHA = 8.0  # pixels (na folha final) de distância até o preto e o branco
MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"
SANS = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
tem_mono = TTFont(MONO).getBestCmap()
f_mono = ImageFont.truetype(MONO, int(A * K * 0.875))
f_sans = ImageFont.truetype(SANS, int(A * K * 0.80))

folha = np.zeros((A * 8, L * 16), dtype=np.uint8)
for i, c in enumerate(G):
	big = Image.new("L", (L * K, A * K), 0)
	d = ImageDraw.Draw(big)
	if c != " ":
		fonte = f_mono if ord(c) in tem_mono else f_sans
		d.text((L * K / 2, A * K * 0.46), c, font=fonte, fill=255, anchor="mm")
	m = np.asarray(big) > 127
	if m.any():
		dentro = distance_transform_edt(m)
		fora = distance_transform_edt(~m)
		sd = (dentro - fora) / K  # em pixels da folha final
	else:
		sd = np.full(m.shape, -ESPALHA * 2.0)
	# reduz 4x (média) e guarda 0..255
	sd = sd.reshape(A, K, L, K).mean(axis=(1, 3))
	v = np.clip(0.5 + sd / (2.0 * ESPALHA), 0.0, 1.0)
	x, y = (i % 16) * L, (i // 16) * A
	folha[y:y + A, x:x + L] = (v * 255.0 + 0.5).astype(np.uint8)
Image.fromarray(folha, "L").save("arte/glifos_sdf.png")
print("128 letras:", G)
