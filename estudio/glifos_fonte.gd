class_name CowGlifosFonte
## Faz a folha das letras do mundo com outra fonte (do projeto): as mesmas 128 letras de Catalogo.GLIFOS,
## numa grade de 16 x 8 com 64 x 128 pixels cada, em campo de distância (0,5 é a borda, mais claro dentro,
## até 8 pixels). A placa de vídeo desenha as letras grandes (2048) e calcula a distância; a folha fica na
## pasta "fontes" do projeto. As letras que a fonte não tem vêm da fonte do Studio.

const SDF := """
shader_type canvas_item;
uniform sampler2D mascara : filter_nearest;
void fragment() {
	ivec2 p = ivec2(floor(UV * 1024.0));
	ivec2 m = p * 2;
	ivec2 c0 = (p / ivec2(64, 128)) * ivec2(128, 256);
	bool d = texelFetch(mascara, m, 0).r > 0.5;
	float melhor = 16.0;
	for (int y = -16; y <= 16; y++) {
		for (int x = -16; x <= 16; x++) {
			ivec2 q = m + ivec2(x, y);
			if (q.x < c0.x || q.y < c0.y || q.x >= c0.x + 128 || q.y >= c0.y + 256) continue;
			if ((texelFetch(mascara, q, 0).r > 0.5) != d) {
				melhor = min(melhor, length(vec2(float(x), float(y))) - 0.5);
			}
		}
	}
	float sd = (d ? melhor : -melhor) * 0.5;
	COLOR = vec4(vec3(clamp(0.5 + sd / 16.0, 0.0, 1.0)), 1.0);
}
"""


## Desenha as letras e devolve a folha (Image L8 de 1024 x 1024). "dono" é um nó na árvore (a placa
## de vídeo desenha por ele).
static func gerar(dono: Node, fonte: Font, reserva: Font) -> Image:
	if fonte is FontFile and reserva:
		var fb: Array[Font] = [reserva]
		(fonte as FontFile).fallbacks = fb
	# 1. as letras, brancas no preto, em 2048 x 2048
	var vp := SubViewport.new()
	vp.size = Vector2i(2048, 2048)
	vp.transparent_bg = false
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var tela := Desenho.new()
	tela.fonte = fonte
	tela.size = Vector2(2048, 2048)
	vp.add_child(tela)
	dono.add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var mascara := vp.get_texture().get_image()
	vp.queue_free()
	# 2. a distância até a borda, na metade do tamanho
	var vp2 := SubViewport.new()
	vp2.size = Vector2i(1024, 1024)
	vp2.disable_3d = true
	vp2.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cr := ColorRect.new()
	cr.size = Vector2(1024, 1024)
	var sh := Shader.new()
	sh.code = SDF
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("mascara", ImageTexture.create_from_image(mascara))
	cr.material = mat
	vp2.add_child(cr)
	dono.add_child(vp2)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp2.get_texture().get_image()
	vp2.queue_free()
	img.convert(Image.FORMAT_L8)
	return img


## Gera com a fonte "arquivo" do projeto, guarda em fontes/letras_<nome>.png e passa a usar. "" volta para
## as letras do Studio. Devolve o recado para mostrar.
static func usar_no_projeto(dono: Node, projeto: CowProjeto, arquivo: String, reserva: Font) -> String:
	if arquivo == "":
		projeto.letras["fonte_letras"] = ""
		projeto.letras["fonte_letras_folha"] = ""
		Catalogo.usar_folha(null)
		return "As letras do mundo voltaram a ser as do Studio."
	var f := CowFontes.fonte(projeto, arquivo)
	if f == null:
		return "Não deu para abrir a fonte \"%s\"." % arquivo
	var img: Image = await gerar(dono, f, reserva)
	var nome := "letras_%s.png" % arquivo.get_basename().validate_filename()
	DirAccess.make_dir_recursive_absolute(projeto.pasta.path_join("fontes"))
	img.save_png(projeto.pasta.path_join("fontes").path_join(nome))
	projeto.letras["fonte_letras"] = arquivo
	projeto.letras["fonte_letras_folha"] = nome
	Catalogo.usar_folha(img)
	return "As letras do mundo agora são da fonte \"%s\"." % arquivo


class Desenho:
	extends Control
	var fonte: Font

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
		var tam := 205
		var asc := fonte.get_ascent(tam)
		var desc := fonte.get_descent(tam)
		for i in Catalogo.GLIFOS.length():
			var c := Catalogo.GLIFOS[i]
			if c == " ":
				continue
			var o := Vector2((i % 16) * 128, (i / 16) * 256)
			var w := fonte.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
			var base := o + Vector2(64.0 - w * 0.5, 256.0 * 0.46 + (asc - desc) * 0.5)
			draw_string(fonte, base, c, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color.WHITE)
