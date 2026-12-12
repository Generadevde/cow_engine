class_name CowTelasJogo
extends Control
## Desenha as telas do projeto por cima do jogo (HUD, menus, inventários), os avisos, os balões
## de fala e a caixa de conversa, e trata os cliques nelas. As telas são desenhadas para 1920×1080 e
## escalam para qualquer tamanho de janela, mantendo os cantos (âncoras).

const BASE := Vector2(1920, 1080)

var sim: CowSim
var vista: CowVistaMundo
var previa := false  ## no editor: mostra todas as telas, sem jogo rodando
var telas_previa: Array = []  ## ids das telas para mostrar na prévia
var _memoria := {}
var _alvos: Array = []  ## [Rect2, acao] montado ao desenhar, para os cliques
var _mouse := Vector2(-1, -1)
var _abriu := {}  ## id da tela -> quando abriu (para o movimento de entrada)
var _memoria_ent := {}  ## id da entidade -> memória dos elementos (telas no mundo)
var _slots: Array = []  ## [Rect2, elemento, tela, posição, entidade, propriedade, quantos itens] (grades que arrastam)
var _arraste := {}  ## o item sendo arrastado
var _alfa := 1.0  ## transparência do elemento sendo desenhado (movimentos)
var _alfa_mundo := 1.0  ## tela no mundo: some aos poucos perto da distância máxima
var _relogio := 0.0
var _conv_tid := ""  ## a tela que está servindo de caixa da conversa agora
var _fala_vista := ""
var _fala_desde := 0.0
var _letras_tocadas := 0
var componente_previa := ""  ## no editor de componentes: o componente que aparece (no meio)
## Desenhando dentro de um componente: o elemento que o usa, a casa da grade e o item dela.
var _ctx_inst := ""
var _ctx_slot := -1
var _ctx_item: Variant = null
var _prof := 0
var _g := CowPincelTelas.new()  ## por onde se desenha (direto, ou gravado em folhas quando há recortes)
var _folhas: Array = []
var _fx := {}  ## elemento efeito -> CowParticulasTela
## Interações: o que está sob o mouse (e desde quando), o foco do teclado/controle, segurar e rolar.
const INTERACOES := ["clique", "clique_duplo", "clique_direito", "segurar", "passar"]
var _sob := ""
var _sob_desde := 0.0
var _foco := ""
var _foco_visivel := false
var _segurar := {}
var _rolaveis: Array = []  ## [caixa do recorte (px), tela, [ids de dentro], k, conteúdo sem deslocar (px)]
var _cabecalhos: Array = []  ## [caixa, chave da tabela, campo]: clicar ordena
var _tabelas: Array = []  ## [caixa, chave da tabela, linhas, cabem]: a roda rola
var _tab := {}  ## chave da tabela -> {"ordem": campo, "desc": sim/não, "inicio": linha}
var _mapas := {}  ## chave do mapa -> {"chave", "tex", "quando"}
var _campo_foco := ""  ## o campo de texto que recebe as letras (chave do elemento)
var _vistas_cam := {}  ## chave do elemento "Visão de câmera" -> {"no": CowVistaMundo, "visto", "sync", "ter"}
var _icones: CowIcones = null  ## faz as fotos das peças para as casinhas (uma vez cada, fora da tela)
var _ctx_foto: Texture2D = null  ## a foto do item da casinha sendo desenhada (para "[icone]" num componente)
const MAX_VISOES := 4


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true  # telas no mundo perto da borda não desenham por cima do resto do Studio


func _process(_d: float) -> void:
	if is_visible_in_tree():
		_passo_interacoes()
		queue_redraw()


func escala() -> float:
	var k := minf(size.x / BASE.x, size.y / BASE.y)
	if componente_previa != "" and sim and sim.projeto.componentes.has(componente_previa):
		# no editor de componentes, a caixa dele aparece grande (até 8 vezes) para dar para mexer
		var caixa := CowTela.caixa_mundo(sim.projeto.componentes[componente_previa])
		k *= clampf(minf(size.x * 0.7 / maxf(caixa.x * k, 1.0), size.y * 0.7 / maxf(caixa.y * k, 1.0)), 1.0, 8.0)
	return k


func _cor(t: Variant, padrao := Color.WHITE) -> Color:
	var s := str(t)
	return Color.from_string(s, padrao) if s != "" else padrao


func _draw() -> void:
	_g.alvo = self
	_g.comecar(sim != null and _usa_cortes(sim.projeto))
	_desenhar_tudo()
	_g.espalhar(self, _folhas)
	# visões de câmera que não aparecem mais: saem (e não gastam mais nada)
	for ch_v: String in _vistas_cam.keys():
		if sim == null or Time.get_ticks_msec() / 1000.0 - float(_vistas_cam[ch_v]["visto"]) > 0.3:
			(_vistas_cam[ch_v]["no"] as Node).queue_free()
			_vistas_cam.erase(ch_v)
	# efeitos que não aparecem mais: param
	for ch: String in _fx.keys():
		if _relogio - float((_fx[ch] as CowParticulasTela).visto) > 0.5:
			_fx.erase(ch)


## Tem algum elemento "Recortado pela caixa de" outro? (só então as telas são gravadas em folhas)
func _usa_cortes(projeto: CowProjeto) -> bool:
	for grupo: Dictionary in [projeto.telas, projeto.componentes]:
		for t: Dictionary in grupo.values():
			for el: Dictionary in t.get("elementos", []):
				if str(el.get("dentro", "")) != "":
					return true
	return false


## A caixa de recorte de um elemento (a caixa do painel que o recorta), ou null.
static func _corte_de(el: Dictionary, caixas: Dictionary) -> Variant:
	var d := str(el.get("dentro", ""))
	if d == "" or d == str(el.get("id", "")):
		return null
	return caixas.get(d)


func _desenhar_tudo() -> void:
	_alvos.clear()
	_rolaveis.clear()
	_cabecalhos.clear()
	_tabelas.clear()
	if sim == null and not previa:
		return
	var k := escala()
	var tam_base := size / k
	var fonte := get_theme_default_font()
	var projeto: CowProjeto = sim.projeto if sim else null
	if projeto == null:
		return
	if componente_previa != "":
		_previa_componente(tam_base, k, fonte, agora_de(), Time.get_ticks_msec() / 1000.0)
		return
	var ids := telas_previa if previa else sim.telas_abertas.keys()
	var telas := []
	var de_conversa := CowConversa.ids_telas(projeto) if not previa else {}
	for id: String in ids:
		if projeto.telas.has(id) and not de_conversa.has(id):
			telas.append(projeto.telas[id])
	telas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return CowTela.ordem(projeto, a) < CowTela.ordem(projeto, b))
	var agora := sim.tempo if sim else Time.get_ticks_msec() / 1000.0
	var relogio := Time.get_ticks_msec() / 1000.0  # os movimentos andam mesmo com o jogo pausado
	_slots.clear()
	_relogio = relogio
	for id: String in _abriu.keys():
		if not ids.has(id) and id != _conv_tid:
			_abriu.erase(id)
	# primeiro as telas no mundo (vida em cima da cabeça), embaixo das outras
	var no_mundo := telas.filter(func(t: Dictionary) -> bool: return CowTela.caixa_mundo(t) != Vector2.ZERO)
	for t: Dictionary in no_mundo:
		var caixa := CowTela.caixa_mundo(t)
		if previa:
			var o := (tam_base - caixa) * 0.5 * k
			_g.draw_rect(Rect2(o, caixa * k), Color(1, 1, 1, 0.18), false, 1.0)
			var pe := o + Vector2(caixa.x * 0.5, caixa.y) * k
			_g.draw_line(pe, pe + Vector2(0, 40), Color(CowTema.AZUL, 0.6), 2.0)
			_g.draw_string(fonte, pe + Vector2(6, 36), "a entidade fica aqui", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(CowTema.AZUL, 0.8))
			_desenhar_tela(t, caixa, o, k, fonte, _memoria, agora, relogio)
			continue
		_telas_no_mundo(t, caixa, k, fonte, agora, relogio)
	for t: Dictionary in telas:
		if CowTela.caixa_mundo(t) != Vector2.ZERO:
			continue
		_desenhar_tela(t, tam_base, Vector2.ZERO, k, fonte, _memoria, agora, relogio)
	_alfa = 1.0
	if not _arraste.is_empty() and bool(_arraste.get("ativo", false)):
		var it: Variant = _arraste["item"]
		var ic := str(it.get("icone", "")) if it is Dictionary else ""
		if ic == "":
			ic = str(it.get("texto", "?")).left(1).to_upper() if it is Dictionary else "?"
		_g.draw_rect(Rect2(_mouse - Vector2(22, 22), Vector2(44, 44)), Color(0.1, 0.1, 0.1, 0.7))
		var foto_a := _foto_item(it)
		if foto_a:
			_g.draw_texture_rect(foto_a, Rect2(_mouse - Vector2(20, 20), Vector2(40, 40)), false)
		else:
			_g.draw_string(fonte, _mouse + Vector2(-22, 10), ic, HORIZONTAL_ALIGNMENT_CENTER, 44, 26, CowTema.AMBAR)
	if previa:
		return
	if sim.depurar and not sim._mentes.is_empty():
		_depurar_mentes(fonte)
	# os balões e números no mundo com a letra de "Textos no mundo"; a conversa com a de "Diálogos"
	var em := CowFontes.do_uso(sim.projeto, "mundo", fonte)
	_g.estilo = em
	_baloes(em.get("fonte", fonte))
	_numeros(em.get("fonte", fonte), k)
	_g.estilo = {}
	_avisos(fonte, k)
	_cena(fonte, k)
	var ed := CowFontes.do_uso(sim.projeto, "dialogos", fonte)
	_g.estilo = ed
	_conversa(ed.get("fonte", fonte), k)
	_g.estilo = {}
	_foco_e_dica(fonte, k)


## Uma tela inteira: "base" é o tamanho em que os elementos se arrumam (a tela de 1920 ou a caixa de
## uma tela no mundo) e "origem" onde ela começa, em pixels.
func _desenhar_tela(t: Dictionary, base: Vector2, origem: Vector2, k: float, fonte: Font, memoria: Dictionary, agora: float, relogio: float) -> void:
	var tid := str(t.get("id", ""))
	if not _abriu.has(tid):
		_abriu[tid] = relogio
	# entrada da tela ao abrir
	var u := clampf((relogio - float(_abriu[tid])) / maxf(float(t.get("entrada_s", 0.25)), 0.01), 0.0, 1.0)
	u = 1.0 - (1.0 - u) * (1.0 - u)
	var entrada := str(t.get("entrada", "nenhuma"))
	# a camada da tela (escondida pelas regras = não aparece nem recebe clique)
	var alfa_cam := CowTela.alfa_camada(sim.projeto, null if previa else sim, t) if sim else 1.0
	if alfa_cam <= 0.001:
		return
	var caixas := {}
	var dentro_de := {}  ## recorte -> [ids], [conteúdo sem deslocar]
	for el0: Dictionary in t.get("elementos", []):
		var c0 := Rect2(origem + CowTela.posicao(el0, base) * k, Vector2(float(el0["tam"][0]), float(el0["tam"][1])) * k)
		var d0 := str(el0.get("dentro", ""))
		if d0 != "":
			if not dentro_de.has(d0):
				dentro_de[d0] = [[], c0]
			dentro_de[d0][0].append(str(el0.get("id", "")))
			dentro_de[d0][1] = (dentro_de[d0][1] as Rect2).merge(c0)
		if sim and not previa and not sim.ui_desloc.is_empty():
			c0.position += sim.desloc_ui(str(t.get("id", "")), str(el0.get("id", ""))) * k
		caixas[str(el0.get("id", ""))] = c0
	for d1: String in dentro_de:
		if caixas.has(d1):
			var base_d: Rect2 = caixas[d1]
			if sim and not previa:
				base_d.position -= sim.desloc_ui(str(t.get("id", "")), d1) * k
			_rolaveis.append([caixas[d1], str(t.get("id", "")), dentro_de[d1][0], k, dentro_de[d1][1], base_d])
	var corte_aberto: Variant = null
	for el: Dictionary in t.get("elementos", []):
		var quer: Variant = _corte_de(el, caixas)
		if quer != corte_aberto:
			if corte_aberto != null:
				_g.fim_corte()
			if quer != null:
				_g.cortar(quer)
			corte_aberto = quer
		if not previa and not CowTela.visivel(el, sim, memoria):
			continue
		if previa and str(el.get("quando", {}).get("modo", "")) == "tem_texto" and not CowTela.visivel(el, sim, memoria):
			continue
		var r := Rect2(origem + CowTela.posicao(el, base) * k, Vector2(float(el["tam"][0]), float(el["tam"][1])) * k)
		if sim and not previa and not sim.ui_desloc.is_empty():
			r.position += sim.desloc_ui(str(t.get("id", "")), str(el.get("id", ""))) * k
		var mv := CowTela.movimento(el, sim, memoria, relogio if previa else agora)
		var esc: float = mv["esc"]
		var desl: Vector2 = mv["desl"]
		_alfa = mv["alfa"]
		match entrada:
			"surgir":
				_alfa *= u
			"deslizar":
				_alfa *= u
				desl.y += (1.0 - u) * 60.0
			"crescer":
				_alfa *= u
				esc *= lerpf(0.8, 1.0, u)
		_alfa *= alfa_cam * _alfa_mundo
		var mexe := esc != 1.0 or desl != Vector2.ZERO or float(mv["giro"]) != 0.0
		if mexe:
			var c := r.get_center()
			_g.draw_set_transform_matrix(Transform2D(float(mv["giro"]), Vector2(esc, esc), 0.0, c + desl * k) * Transform2D(0.0, -c))
		_desenhar(el, r, k, fonte, t)
		if mexe:
			_g.draw_set_transform_matrix(Transform2D.IDENTITY)
	if corte_aberto != null:
		_g.fim_corte()


func agora_de() -> float:
	return sim.tempo if (sim and not previa) else Time.get_ticks_msec() / 1000.0


## O editor de componentes: a caixa do componente no meio, com os elementos dele.
func _previa_componente(tam_base: Vector2, k: float, fonte: Font, agora: float, relogio: float) -> void:
	var comp: Dictionary = sim.projeto.componentes.get(componente_previa, {})
	if comp.is_empty():
		return
	_slots.clear()
	var caixa := CowTela.caixa_mundo(comp)
	var o := (tam_base - caixa) * 0.5 * k
	_g.draw_rect(Rect2(o, caixa * k), Color(1, 1, 1, 0.18), false, 1.0)
	var zoom := k / minf(size.x / BASE.x, size.y / BASE.y)
	_g.draw_string(fonte, o + Vector2(0, -6), "caixa do componente (%d × %d)%s" % [int(caixa.x), int(caixa.y), "  ·  aumentado %.1f×" % zoom if zoom > 1.05 else ""], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(CowTema.AZUL, 0.8))
	CowTela.dono = CowTela.quem({"liga": {"quem": "jogador"}}, sim)
	var vals := CowTela.valores({}, comp)
	var exemplo := {"item": "Espada", "icone": "†", "qtd": "5", "posição": "1", "vazio": ""}
	for n: String in exemplo:
		if not vals.has(n):
			vals[n] = exemplo[n]
	var feito := {"id": comp.get("id", ""), "elementos": (comp.get("elementos", []) as Array).map(func(e: Dictionary) -> Dictionary: return CowTela.com_parametros(e, vals))}
	_desenhar_tela(feito, caixa, o, k, fonte, _memoria, agora, relogio)
	CowTela.dono = null
	_alfa = 1.0


## Um elemento componente (ou uma casa de grade feita de componente) desenhado na caixa r.
func _componente(inst: Dictionary, r: Rect2, k: float, fonte: Font, tela: Dictionary, extra := {}) -> void:
	var projeto: CowProjeto = sim.projeto
	var cid := CowTela.achar_componente(projeto, str(inst.get("componente", "")))
	if cid == "" or _prof > 4:
		if previa:
			_g.draw_rect(r, Color(1, 1, 1, 0.06))
			_g.draw_rect(r, Color(CowTema.VERMELHO, 0.6), false, 1.0)
			_g.draw_string(fonte, r.position + Vector2(6, 16), "componente?" if _prof <= 4 else "componente dentro dele mesmo", HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8, 12, Color(CowTema.VERMELHO, 0.9))
		return
	var comp: Dictionary = projeto.componentes[cid]
	var ct := CowTela.caixa_mundo(comp)
	var s := minf(r.size.x / maxf(ct.x * k, 0.001), r.size.y / maxf(ct.y * k, 0.001))
	var kk := k * s
	var dentro := r.size / maxf(kk, 0.001)
	var sobre: Dictionary = {}
	if sim and str(inst.get("id", "")) != "":
		sobre = sim.ui_valores.get(str(tela.get("id", "")) + "/" + str(inst["id"]), {})
	var vals := CowTela.valores(inst, comp, sobre, extra)
	var antes_dono := CowTela.dono
	var antes := [_ctx_inst, _ctx_slot, _ctx_item]
	CowTela.dono = CowTela.quem(inst, sim)
	_ctx_inst = str(inst.get("id", ""))
	_prof += 1
	var alfa_fora := _alfa
	var caixas := {}
	for e0: Dictionary in comp.get("elementos", []):
		caixas[str(e0.get("id", ""))] = Rect2(r.position + CowTela.posicao(e0, dentro) * kk, Vector2(float(e0["tam"][0]), float(e0["tam"][1])) * kk)
	var corte_aberto: Variant = null
	for e: Dictionary in comp.get("elementos", []):
		var quer: Variant = _corte_de(e, caixas)
		if quer != corte_aberto:
			if corte_aberto != null:
				_g.fim_corte()
			if quer != null:
				_g.cortar(quer)
			corte_aberto = quer
		var e2 := CowTela.com_parametros(e, vals)
		e2["id"] = _ctx_inst + "/" + str(e.get("id", ""))
		if previa:
			if str(e2.get("quando", {}).get("modo", "")) == "tem_texto" and not CowTela.visivel(e2, sim, _memoria):
				continue
		elif not CowTela.visivel(e2, sim, _memoria):
			continue
		var r2 := Rect2(r.position + CowTela.posicao(e2, dentro) * kk, Vector2(float(e2["tam"][0]), float(e2["tam"][1])) * kk)
		_alfa = alfa_fora
		if _ctx_foto and str(e.get("texto", "")).strip_edges() == "[icone]" and str(e.get("tipo", "texto")) in ["texto", "letras"]:
			# "[icone]" sozinho num texto: na casinha de um item com peça, aparece a foto dela
			var lado2 := minf(r2.size.x, r2.size.y)
			_g.draw_texture_rect(_ctx_foto, Rect2(r2.get_center() - Vector2(lado2, lado2) * 0.5, Vector2(lado2, lado2)), false, Color(1, 1, 1, _alfa))
			continue
		_desenhar(e2, r2, kk, fonte, tela)
	if corte_aberto != null:
		_g.fim_corte()
	_alfa = alfa_fora
	_prof -= 1
	CowTela.dono = antes_dono
	_ctx_inst = antes[0]
	_ctx_slot = antes[1]
	_ctx_item = antes[2]


## Uma tela no mundo: desenhada em cima de cada entidade do modelo perto da câmera.
func _telas_no_mundo(t: Dictionary, caixa: Vector2, k: float, fonte: Font, agora: float, relogio: float) -> void:
	if vista == null:
		return
	var nm: Dictionary = t.get("no_mundo", {})
	var mid := sim.projeto.resolver_modelo(str(nm.get("modelo", "")))
	if mid == "":
		return
	var alt := float(nm.get("altura", 2.6))
	var dist := float(nm.get("distancia", 30.0))
	var centro := vista.alvo
	for e: CowEntidade in sim.todas(mid):
		var p: Variant = e.props.get("posicao")
		if not (p is Vector3):
			continue
		if Vector2(p.x - centro.x, p.z - centro.z).length() > dist:
			continue
		var y := vista.terreno.altura_em(p.x, p.z) if vista.terreno else 0.0
		var ponto := vista.posicao_na_tela(Vector3(p.x, y + p.y + alt, p.z))
		if ponto.x < -caixa.x * k or ponto.y < -caixa.y * k or ponto.x > size.x + caixa.x * k or ponto.y > size.y + caixa.y * k:
			continue
		if not _memoria_ent.has(e.id):
			_memoria_ent[e.id] = {}
		# segue a câmera: menor quando ela se afasta, e some aos poucos perto do limite de distância
		var kk := k
		if bool(nm.get("escala_zoom", false)):
			kk = k * clampf(16.0 / maxf(vista.zoom, 0.1), 0.35, 2.5)
		_alfa_mundo = 1.0
		if bool(nm.get("sumir", true)):
			var d := Vector2(p.x - centro.x, p.z - centro.z).length()
			_alfa_mundo = 1.0 - smoothstep(dist * 0.75, dist, d)
		CowTela.contexto = e
		_desenhar_tela(t, caixa, ponto - Vector2(caixa.x * 0.5, caixa.y) * kk, kk, fonte, _memoria_ent[e.id], agora, relogio)
		CowTela.contexto = null
		_alfa_mundo = 1.0


func _desenhar(el: Dictionary, r: Rect2, k: float, fonte: Font, tela: Dictionary) -> void:
	# a letra do elemento: a que ele escolheu, ou a do uso da tela (Telas › Letras)
	var est := _estilo_letra(el, tela, fonte)
	var antes := _g.estilo
	_g.estilo = est
	_desenhar_el(el, r, k, est.get("fonte", fonte), tela)
	_g.estilo = antes


func _estilo_letra(el: Dictionary, tela: Dictionary, padrao: Font) -> Dictionary:
	if sim == null:
		return {}
	var id := str(el.get("letra", ""))
	if id == "titulo":
		return CowFontes.do_uso(sim.projeto, "titulos", padrao)
	if id != "":
		return CowFontes.estilo(sim.projeto, id, padrao)
	if str(tela.get("id", "")) != "" and str(tela.get("id", "")) == _conv_tid:
		return CowFontes.do_uso(sim.projeto, "dialogos", padrao)
	return CowFontes.do_uso(sim.projeto, CowFontes.uso_de(el, tela), padrao)


func _desenhar_el(el: Dictionary, r: Rect2, k: float, fonte: Font, tela: Dictionary) -> void:
	var fundo := _cor(el.get("fundo"), Color(0, 0, 0, 0))
	var borda := _cor(el.get("borda"), Color(0, 0, 0, 0))
	var cor := _cor(el.get("cor"), Color.WHITE)
	var branco := Color(1, 1, 1, _alfa)
	fundo.a *= _alfa
	borda.a *= _alfa
	cor.a *= _alfa
	var fs := maxi(int(float(el.get("fonte", 22.0)) * k), 6)
	var bruto := str(el.get("texto", ""))
	if previa:
		bruto = bruto.replace("{falante}", CowTela.EXEMPLO_CONVERSA["falante"]).replace("{fala}", CowTela.EXEMPLO_CONVERSA["fala"])
	elif bruto.contains("{fala}") and sim and not sim.conversa.is_empty():
		bruto = bruto.replace("{fala}", _digitar(el))
	var texto := CowTela.preencher(bruto, CowTela.quem(el, sim), sim)
	var clique: Dictionary = el.get("clique", {})
	var clicavel := str(clique.get("acao", "")) != "" or _interativo(el)
	var em_cima := r.has_point(_mouse)
	match str(el.get("tipo", "texto")):
		"barra":
			_g.draw_rect(r, fundo)
			var f := CowTela.fracao(el, sim)
			_g.draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), cor)
			if borda.a > 0.0:
				_g.draw_rect(r, borda, false, maxf(1.0, 2.0 * k))
			if texto != "":
				_g.draw_string(fonte, Vector2(r.position.x, r.get_center().y + fs * 0.35), texto, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, branco)
		"grade":
			_g.draw_rect(r, fundo)
			if borda.a > 0.0:
				_g.draw_rect(r, borda, false, maxf(1.0, k))
			var col := maxi(int(el.get("colunas", 6.0)), 1)
			var lado := float(el.get("slot", 48.0)) * k
			var itens := CowTela.itens(el, sim)
			var casa := str(el.get("celula", ""))
			if casa != "" and previa and itens.is_empty():
				itens = [{"texto": "Espada", "qtd": 1.0, "icone": "†"}, {"texto": "Maçã", "qtd": 5.0, "icone": "ó"}]
			var linhas := maxi(int(r.size.y / (lado + 4 * k)), 1)
			for i in col * linhas:
				var sr := Rect2(r.position + Vector2(4 * k + (i % col) * (lado + 4 * k), 4 * k + (i / col) * (lado + 4 * k)), Vector2(lado, lado))
				if sr.end.x > r.end.x + 1 or sr.end.y > r.end.y + 1:
					continue
				if casa == "":
					_g.draw_rect(sr, Color(1, 1, 1, (0.12 if not sr.has_point(_mouse) else 0.28) * _alfa))
					_g.draw_rect(sr, borda, false, maxf(1.0, k))
				if bool(el.get("arrastar", false)) and not previa:
					_slots.append([_g.no_corte(sr), el, tela, i, CowTela.quem(el, sim), str(el.get("liga", {}).get("propriedade", "")), itens.size()])
				var sendo: bool = not _arraste.is_empty() and bool(_arraste.get("ativo", false)) and _arraste["slot"][1] == el and int(_arraste["slot"][3]) == i and _arraste["slot"][4] == CowTela.quem(el, sim)
				if casa != "":
					var tem := i < itens.size() and not sendo
					var it0: Dictionary = itens[i] if tem else {}
					var q0: Variant = it0.get("qtd", 1.0)
					var ext := {"item": str(it0.get("texto", "")), "icone": (str(it0.get("icone", "")) if str(it0.get("icone", "")) != "" else str(it0.get("texto", "")).left(1).to_upper()) if tem else "",
						"qtd": str(int(q0)) if (tem and q0 is float and q0 > 1.0) else "", "posição": str(i + 1), "vazio": "" if tem else "sim"}
					var antes_slot := [_ctx_slot, _ctx_item, _ctx_foto]
					_ctx_slot = i
					_ctx_item = itens[i] if i < itens.size() else null
					_ctx_foto = _foto_item(it0) if tem else null
					_componente({"id": "%s#%d" % [str(el.get("id", "")), i + 1], "componente": casa, "liga": el.get("liga", {})}, sr, k, fonte, tela, ext)
					_ctx_slot = antes_slot[0]
					_ctx_item = antes_slot[1]
					_ctx_foto = antes_slot[2]
				elif i < itens.size() and not sendo:
					var it: Dictionary = itens[i]
					var foto := _foto_item(it)
					if foto:
						_g.draw_texture_rect(foto, sr.grow(-lado * 0.06), false, Color(1, 1, 1, _alfa))
					else:
						var ic := str(it["icone"]) if str(it["icone"]) != "" else str(it["texto"]).left(1).to_upper()
						_g.draw_string(fonte, Vector2(sr.position.x, sr.get_center().y + lado * 0.18), ic, HORIZONTAL_ALIGNMENT_CENTER, lado, int(lado * 0.55), cor)
					var q: Variant = it["qtd"]
					if q is float and q > 1.0:
						_g.draw_string(fonte, sr.end - Vector2(lado, 4 * k), str(int(q)), HORIZONTAL_ALIGNMENT_RIGHT, lado - 3 * k, int(lado * 0.28), branco)
				if clicavel:
					_alvos.append([_g.no_corte(sr), clique, el, tela, i, itens[i] if i < itens.size() else null, _ctx_inst])
		"respostas":
			_respostas(el, r, k, fonte, fs, fundo, borda, cor, tela)
		"componente":
			_componente(el, r, k, fonte, tela)
			if clicavel:
				_alvos.append([_g.no_corte(r), clique, el, tela, _ctx_slot, _ctx_item, _ctx_inst])
		"efeito":
			_efeito_na_tela(el, r, k, fonte, tela)
		"tabela":
			_tabela(el, r, k, fonte, fs, fundo, borda, cor, tela, clique, clicavel)
		"mapa":
			_mapa(el, r, k, fonte, fundo, borda)
		"camera":
			_visao_camera(el, r, k, fonte, borda, tela)
		"turnos":
			_ordem_turnos(el, r, k, fonte, fs, fundo, borda, cor)
		"seletor", "contador", "campo":
			_criacao(el, r, k, fonte, fs, fundo, borda, cor, tela)
		"letras":
			var y := r.position.y + fs
			var al_l: HorizontalAlignment = {"esquerda": HORIZONTAL_ALIGNMENT_LEFT, "meio": HORIZONTAL_ALIGNMENT_CENTER, "direita": HORIZONTAL_ALIGNMENT_RIGHT}.get(str(el.get("alinhar", "esquerda")), HORIZONTAL_ALIGNMENT_LEFT)
			for linha in texto.split("\n"):
				_g.draw_string(fonte, Vector2(r.position.x, y), linha, al_l, r.size.x if al_l != HORIZONTAL_ALIGNMENT_LEFT else -1.0, fs, cor)
				y += fs * 1.05
		_:
			_g.draw_rect(r, fundo.lightened(0.15) if (clicavel and em_cima) else fundo)
			if borda.a > 0.0:
				_g.draw_rect(r, borda, false, maxf(1.0, 2.0 * k))
			if texto != "":
				var al: HorizontalAlignment = {"esquerda": HORIZONTAL_ALIGNMENT_LEFT, "meio": HORIZONTAL_ALIGNMENT_CENTER, "direita": HORIZONTAL_ALIGNMENT_RIGHT}.get(str(el.get("alinhar", "esquerda")), HORIZONTAL_ALIGNMENT_LEFT)
				var y2 := r.position.y + fs
				if str(el.get("tipo")) == "botao":
					y2 = r.get_center().y + fs * 0.35
				for linha2 in texto.split("\n"):
					_g.draw_string(fonte, Vector2(r.position.x + 8 * k, y2), linha2, al, r.size.x - 16 * k, fs, cor)
					y2 += fs * 1.2
			if clicavel:
				_alvos.append([_g.no_corte(r), clique, el, tela, _ctx_slot, _ctx_item, _ctx_inst])


## Uma tabela: cabeçalho (clicar ordena), linhas que se alternam, a do mouse acesa, clicar na linha faz a
## interação (o item e a posição vão no evento), a roda rola quando não cabe.
func _tabela(el: Dictionary, r: Rect2, k: float, fonte: Font, fs: int, fundo: Color, borda: Color, cor: Color, tela: Dictionary, clique: Dictionary, clicavel: bool) -> void:
	var chave := "%s/%s/%s" % [str(tela.get("id", "")), _ctx_inst, str(el.get("id", ""))]
	var st: Dictionary = _tab.get(chave, {"ordem": "", "desc": false, "inicio": 0})
	_tab[chave] = st
	var cols := CowTela.colunas_tabela(el)
	var linhas := CowTela.linhas_tabela(el, sim) if not previa else []
	if previa and linhas.is_empty():
		for i in 4:
			var ex := {"item": null}
			for c: Dictionary in cols:
				ex[c["campo"]] = ["Ana", "Bento", "Cida", "Davi"][i] if c["campo"] == "nome" else (str(c["titulo"]) if c["campo"] in ["modelo", "texto", "tipo"] else float((i + 1) * 7))
			linhas.append(ex)
	if str(st["ordem"]) != "":
		var campo := str(st["ordem"])
		var desc := bool(st["desc"])
		linhas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var va: Variant = a.get(campo)
			var vb: Variant = b.get(campo)
			if va == null or vb == null:
				return vb == null and va != null
			if (va is float or va is int) and (vb is float or vb is int):
				return float(va) > float(vb) if desc else float(va) < float(vb)
			return CowTela.texto_celula(va) > CowTela.texto_celula(vb) if desc else CowTela.texto_celula(va) < CowTela.texto_celula(vb))
	_g.draw_rect(r, fundo if fundo.a > 0.0 else Color(0, 0, 0, 0.55 * _alfa))
	var alt := fs * 1.6
	var larg := r.size.x / maxf(cols.size(), 1)
	var destaque := _cor(el.get("destaque"), Color(0.95, 0.72, 0.3))
	destaque.a *= _alfa
	# cabeçalho
	var y := r.position.y
	for i in cols.size():
		var c: Dictionary = cols[i]
		var cr := Rect2(r.position.x + i * larg, y, larg, alt)
		var seta := ("  ▼" if bool(st["desc"]) else "  ▲") if str(st["ordem"]) == c["campo"] else ""
		_g.draw_string(fonte, Vector2(cr.position.x + 8 * k, cr.position.y + alt * 0.68), str(c["titulo"]) + seta, _alinhar(str(c["alinhar"])), larg - 16 * k, fs, destaque)
		_cabecalhos.append([_g.no_corte(cr), chave, str(c["campo"])])
	_g.draw_line(Vector2(r.position.x, y + alt), Vector2(r.end.x, y + alt), Color(destaque, 0.6 * _alfa), maxf(1.0, k))
	y += alt
	var cabem := maxi(int((r.end.y - y) / alt), 0)
	st["inicio"] = clampi(int(st["inicio"]), 0, maxi(linhas.size() - cabem, 0))
	_tabelas.append([_g.no_corte(r), chave, linhas.size(), cabem])
	for j in range(int(st["inicio"]), mini(linhas.size(), int(st["inicio"]) + cabem)):
		var lr := Rect2(r.position.x, y, r.size.x, alt)
		if (j % 2) == 1:
			_g.draw_rect(lr, Color(1, 1, 1, 0.05 * _alfa))
		if lr.has_point(_mouse) and clicavel:
			_g.draw_rect(lr, Color(destaque, 0.18 * _alfa))
		var linha: Dictionary = linhas[j]
		for i in cols.size():
			var c2: Dictionary = cols[i]
			_g.draw_string(fonte, Vector2(r.position.x + i * larg + 8 * k, y + alt * 0.68), CowTela.texto_celula(linha.get(c2["campo"])), _alinhar(str(c2["alinhar"])), larg - 16 * k, fs, cor)
		if clicavel:
			_alvos.append([_g.no_corte(lr), clique, el, tela, j, linha["item"], _ctx_inst])
		y += alt
	if linhas.size() > cabem and cabem > 0:
		# a barrinha de rolar
		var fr := float(cabem) / linhas.size()
		var ini := float(st["inicio"]) / linhas.size()
		var area := r.size.y - alt
		_g.draw_rect(Rect2(r.end.x - 4 * k, r.position.y + alt + area * ini, 3 * k, area * fr), Color(destaque, 0.5 * _alfa))
	if borda.a > 0.0:
		_g.draw_rect(r, borda, false, maxf(1.0, k))


func _alinhar(a: String) -> HorizontalAlignment:
	return {"direita": HORIZONTAL_ALIGNMENT_RIGHT, "meio": HORIZONTAL_ALIGNMENT_CENTER}.get(a, HORIZONTAL_ALIGNMENT_LEFT)


## O mapa: o chão de cima (cor de cada tipo de chão, mais claro no alto), as coisas marcadas e quem ele
## segue no meio ("@"). Com "explorar", só aparece o que o jogador já viu (fica guardado no save).
func _mapa(el: Dictionary, r: Rect2, k: float, fonte: Font, fundo: Color, borda: Color) -> void:
	_g.draw_rect(r, fundo if fundo.a > 0.0 else Color(0, 0, 0, 0.7 * _alfa))
	var t: CowTerreno = vista.terreno if vista and vista.terreno else (sim.terreno if sim else null)
	if t == null or previa:
		# no editor: um mapa de mentira, só para ver o lugar e o tamanho
		for i in 7:
			for j in 7:
				var cel := Rect2(r.position + Vector2(i, j) * r.size / 7.0, r.size / 7.0)
				_g.draw_rect(cel.grow(-1), Color(0.25 + 0.1 * ((i * 3 + j) % 3), 0.45, 0.28, 0.6 * _alfa))
		_g.draw_string(fonte, r.get_center() + Vector2(-r.size.x * 0.5, 6), "@", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(18 * k), Color(1.0, 0.75, 0.3, _alfa))
		if borda.a > 0.0:
			_g.draw_rect(r, borda, false, maxf(1.0, k))
		return
	var e := CowTela.quem(el, sim)
	var lado_t := t.n * t.cel
	var metros := float(el.get("metros", 60.0))
	if metros <= 0.0:
		metros = lado_t
	var centro := Vector2(t.canto.x + lado_t * 0.5, t.canto.y + lado_t * 0.5)
	if e and e.props.get("posicao") is Vector3 and metros < lado_t:
		centro = Vector2(e.props["posicao"].x, e.props["posicao"].z)
	var giro := deg_to_rad(float(sim.camera.get("giro", 45.0))) if bool(el.get("gira", false)) else 0.0
	var res := clampi(int(r.size.x / (3.0 * k)), 24, 160)
	var res_y := clampi(int(res * r.size.y / maxf(r.size.x, 1.0)), 8, 160)
	var m_px := metros / res
	var explorar := bool(el.get("explorar", false))
	var vistos := _explorado(t, e, float(el.get("visao", 15.0))) if explorar else PackedByteArray()
	var ck := "%s|%d|%d|%d|%d|%.2f|%d|%d" % [str(el.get("id", "")), floori(centro.x / m_px), floori(centro.y / m_px), res, res_y, giro, sim.terreno_versao, vistos.size() if not explorar else hash(vistos)]
	var m: Dictionary = _mapas.get(str(el.get("id", "")), {})
	if m.get("chave", "") != ck and (_relogio - float(m.get("quando", -9.0)) > 0.25 or not m.has("tex")):
		var img := Image.create(res, res_y, false, Image.FORMAT_RGBA8)
		var c := cos(giro)
		var s := sin(giro)
		for py in res_y:
			for px in res:
				var off := Vector2((px - res * 0.5 + 0.5) * m_px, (py - res_y * 0.5 + 0.5) * m_px)
				var w := centro + Vector2(off.x * c - off.y * s, off.x * s + off.y * c)
				if not t.dentro(w.x, w.y):
					img.set_pixel(px, py, Color(0, 0, 0, 0))
					continue
				if explorar:
					var ix := clampi(floori((w.x - t.canto.x) / t.cel), 0, t.n - 1)
					var iz := clampi(floori((w.y - t.canto.y) / t.cel), 0, t.n - 1)
					if vistos[iz * t.n + ix] == 0:
						img.set_pixel(px, py, Color(0.05, 0.05, 0.06, 0.9))
						continue
				var tp: Dictionary = CowTerreno.TIPOS[mini(t.tipo_em(w.x, w.y), CowTerreno.TIPOS.size() - 1)]
				var cor: Color = tp["cor"]
				var h := t.altura_em(w.x, w.y)
				cor = cor.lightened(clampf(h / 30.0, 0.0, 0.4)) if h > 0.0 else cor.darkened(clampf(-h / 15.0, 0.0, 0.5))
				img.set_pixel(px, py, cor)
		m = {"chave": ck, "tex": ImageTexture.create_from_image(img), "quando": _relogio}
		_mapas[str(el.get("id", ""))] = m
	if m.has("tex"):
		_g.draw_texture_rect(m["tex"], r, false, Color(1, 1, 1, _alfa))
	# as marcas: "Lobo=L:#ff4040, Vila=V"
	var para_tela := func(w: Vector2) -> Vector2:
		var d := w - centro
		var dr := Vector2(d.x * cos(-giro) - d.y * sin(-giro), d.x * sin(-giro) + d.y * cos(-giro))
		return r.get_center() + dr / m_px * (r.size.x / res)
	var fsm := maxi(int(float(el.get("fonte", 16.0)) * k), 6)
	for parte in str(el.get("marcas", "")).split(",", false):
		var p := parte.strip_edges()
		if p == "" or not p.contains("="):
			continue
		var mid := sim.projeto.resolver_modelo(p.get_slice("=", 0).strip_edges())
		var resto := p.get_slice("=", 1).strip_edges()
		var letra := resto.get_slice(":", 0).strip_edges().left(1)
		var cm := _cor(resto.get_slice(":", 1).strip_edges() if resto.contains(":") else "", Color.WHITE)
		cm.a *= _alfa
		for x: CowEntidade in sim.todas(mid):
			var xp: Variant = x.props.get("posicao")
			if not (xp is Vector3):
				continue
			if explorar:
				var ix2 := clampi(floori((xp.x - t.canto.x) / t.cel), 0, t.n - 1)
				var iz2 := clampi(floori((xp.z - t.canto.y) / t.cel), 0, t.n - 1)
				if vistos.size() > iz2 * t.n + ix2 and vistos[iz2 * t.n + ix2] == 0:
					continue
			var q: Vector2 = para_tela.call(Vector2(xp.x, xp.z))
			if r.grow(-2).has_point(q):
				_g.draw_string(fonte, q + Vector2(-fsm, fsm * 0.35), letra, HORIZONTAL_ALIGNMENT_CENTER, fsm * 2, fsm, cm)
	if e and e.props.get("posicao") is Vector3:
		var q2: Vector2 = para_tela.call(Vector2(e.props["posicao"].x, e.props["posicao"].z))
		if r.has_point(q2):
			_g.draw_string(fonte, q2 + Vector2(-fsm, fsm * 0.35), "@", HORIZONTAL_ALIGNMENT_CENTER, fsm * 2, int(fsm * 1.2), Color(1.0, 0.75, 0.3, _alfa))
	if borda.a > 0.0:
		_g.draw_rect(r, borda, false, maxf(1.0, k))


## O que o jogador já viu neste mundo (uma casa do chão por byte). Fica no Mundo ("_explorado"), então
## vai no save; marca em volta de quem o mapa segue, até "visao" metros.
func _explorado(t: CowTerreno, e: CowEntidade, visao: float) -> PackedByteArray:
	var guard: Dictionary = sim.mundo.props.get("_explorado", {}) if sim.mundo.props.get("_explorado") is Dictionary else {}
	var cache: Variant = get_meta("_explorado_" + sim.mundo_id) if has_meta("_explorado_" + sim.mundo_id) else null
	var b: PackedByteArray
	if cache is PackedByteArray and (cache as PackedByteArray).size() == t.n * t.n:
		b = cache
	else:
		b = Marshalls.base64_to_raw(str(guard.get(sim.mundo_id, ""))) if guard.has(sim.mundo_id) else PackedByteArray()
		if b.size() != t.n * t.n:
			b = PackedByteArray()
			b.resize(t.n * t.n)
	if e and e.props.get("posicao") is Vector3:
		var p: Vector3 = e.props["posicao"]
		var rc := int(ceil(visao / t.cel))
		var cx := floori((p.x - t.canto.x) / t.cel)
		var cz := floori((p.z - t.canto.y) / t.cel)
		var novo := false
		for dz in range(-rc, rc + 1):
			for dx in range(-rc, rc + 1):
				var ix := cx + dx
				var iz := cz + dz
				if ix < 0 or iz < 0 or ix >= t.n or iz >= t.n or dx * dx + dz * dz > rc * rc:
					continue
				if b[iz * t.n + ix] == 0:
					b[iz * t.n + ix] = 1
					novo = true
		if novo and _relogio - float(get_meta("_explorado_gravado", -9.0)) > 2.0:
			guard[sim.mundo_id] = Marshalls.raw_to_base64(b)
			sim.mundo.props["_explorado"] = guard
			set_meta("_explorado_gravado", _relogio)
	set_meta("_explorado_" + sim.mundo_id, b)
	return b


## Um efeito do espaço Efeitos dentro da tela: a origem dele fica embaixo, no meio da caixa.
## Some quando o elemento some; volta do começo quando aparece de novo (ou quando acaba, se "repetir").
func _efeito_na_tela(el: Dictionary, r: Rect2, k: float, fonte: Font, tela: Dictionary) -> void:
	var ef := sim.projeto.resolver_efeito(str(el.get("efeito", ""))) if sim else {}
	if ef.is_empty():
		if previa:
			_g.draw_rect(r, Color(1, 1, 1, 0.05))
			_g.draw_rect(r, Color(1, 1, 1, 0.25), false, 1.0)
			_g.draw_string(fonte, r.position + Vector2(6, 16), "efeito?", HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8, 12, Color(1, 1, 1, 0.5))
		return
	var ctx := CowTela.contexto
	var ch := "%s|%s|%s|%s|%d" % [tela.get("id", ""), el.get("id", ""), ctx.id if ctx != null else "", _ctx_inst, _ctx_slot]
	var fx: CowParticulasTela = _fx.get(ch)
	if fx == null or fx.ef != ef or (fx.acabou() and bool(el.get("repetir", true))):
		fx = CowParticulasTela.new(ef)
		_fx[ch] = fx
		fx.visto = _relogio
	var dt := clampf(_relogio - fx.visto, 0.0, 0.1)
	fx.visto = _relogio
	fx.passo(dt)
	_g.draw_rect(r, Color(_cor(el.get("fundo"), Color(0, 0, 0, 0)), _cor(el.get("fundo"), Color(0, 0, 0, 0)).a * _alfa))
	fx.desenhar(_g, fonte, Vector2(r.get_center().x, r.end.y), float(el.get("px_por_metro", 60.0)) * k, _alfa)


func _baloes(fonte: Font) -> void:
	sim.baloes = sim.baloes.filter(func(b: Dictionary) -> bool: return float(b["ate"]) > sim.tempo and (b["ent"] as CowEntidade).viva)
	for b: Dictionary in sim.baloes:
		var e: CowEntidade = b["ent"]
		var p: Vector3 = e.props.get("posicao", Vector3.ZERO)
		var y := vista.terreno.altura_em(p.x, p.z) if vista and vista.terreno else 0.0
		var sp := vista.posicao_na_tela(Vector3(p.x, y + p.y + 2.8, p.z)) if vista else Vector2.ZERO
		var w := minf(fonte.get_string_size(str(b["texto"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 24, 360)
		var r := Rect2(sp - Vector2(w * 0.5, 34), Vector2(w, 30))
		_g.draw_rect(r, Color(0.95, 0.94, 0.9, 0.95))
		_g.draw_colored_polygon(PackedVector2Array([sp - Vector2(6, 4), sp + Vector2(6, -4), sp + Vector2(0, 6)]), Color(0.95, 0.94, 0.9, 0.95))
		_g.draw_string(fonte, r.position + Vector2(12, 21), str(b["texto"]), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 16, Color(0.1, 0.1, 0.1))


## "Número que sobe": sobe um pouco, cresce no começo e some no fim.
func _numeros(fonte: Font, k: float) -> void:
	if vista == null:
		return
	sim.numeros = sim.numeros.filter(func(n: Dictionary) -> bool: return float(n["ate"]) > sim.tempo)
	for n2: Dictionary in sim.numeros:
		var p: Vector3 = n2["ponto"]
		var dur := maxf(float(n2["ate"]) - float(n2["desde"]), 0.01)
		var u := clampf((sim.tempo - float(n2["desde"])) / dur, 0.0, 1.0)
		var y := vista.terreno.altura_em(p.x, p.z) if vista.terreno else 0.0
		var sp := vista.posicao_na_tela(Vector3(p.x + float(n2.get("lado", 0.0)), y + p.y + 2.2 + u * 1.4, p.z))
		var tam := int(float(n2.get("tam", 22.0)) * k * (1.0 + 0.4 * (1.0 - clampf(u * 6.0, 0.0, 1.0))))
		var cor := _cor(n2.get("cor"), Color(1, 0.33, 0.27))
		cor.a *= 1.0 - smoothstep(0.65, 1.0, u)
		var txt := str(n2["texto"])
		var w := fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		_g.draw_string(fonte, sp + Vector2(-w * 0.5 + 2, 2), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0, 0, 0, cor.a * 0.8))
		_g.draw_string(fonte, sp + Vector2(-w * 0.5, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _avisos(fonte: Font, k: float) -> void:
	sim.avisos_tela = sim.avisos_tela.filter(func(a: Dictionary) -> bool: return float(a["ate"]) > sim.tempo)
	var y := 90.0 * k
	for a: Dictionary in sim.avisos_tela:
		var falta := float(a["ate"]) - sim.tempo
		var w := fonte.get_string_size(str(a["texto"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * k)).x + 48 * k
		var r := Rect2(Vector2(size.x * 0.5 - w * 0.5, y), Vector2(w, 46 * k))
		var alfa := clampf(falta / 0.5, 0.0, 1.0)
		_g.draw_rect(r, Color(0.08, 0.09, 0.08, 0.85 * alfa))
		_g.draw_rect(r, Color(0.95, 0.72, 0.29, alfa), false, 2.0)
		_g.draw_string(fonte, r.position + Vector2(24 * k, 31 * k), str(a["texto"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * k), Color(1, 1, 1, alfa))
		y += 56 * k


## F3: em cima de cada um com mente, o que está fazendo e as três maiores notas.
func _depurar_mentes(fonte: Font) -> void:
	if vista == null:
		return
	var centro := vista.alvo
	var n := 0
	for e: CowEntidade in sim._mentes.values():
		var p: Variant = e.props.get("posicao")
		if not (p is Vector3) or Vector2(p.x - centro.x, p.z - centro.z).length() > 40.0:
			continue
		var y := vista.terreno.altura_em(p.x, p.z) if vista.terreno else 0.0
		var sp := vista.posicao_na_tela(Vector3(p.x, y + p.y + 2.4, p.z))
		if sp.x < -100 or sp.y < -60 or sp.x > size.x + 100 or sp.y > size.y + 60:
			continue
		var pts: Dictionary = e.ia.get("pts", {})
		var ordem: Array = pts.keys()
		ordem.sort_custom(func(a: String, b: String) -> bool: return float(pts[a]) > float(pts[b]))
		var linhas: Array = ["▶ " + str(e.props.get("estado", "")) + ("" if bool(e.ia.get("ligada", true)) else "  (mente desligada)")]
		var fsm: Dictionary = e.ia.get("fsm", {})
		if not fsm.is_empty():
			linhas.append("◆ " + str(fsm.get("atual", "")))
		var gp: Dictionary = e.ia.get("gp", {})
		if not gp.is_empty():
			linhas.append("◎ %s (%d/%d)" % [str(gp.get("objetivo", "")), int(gp.get("i", 0)) + 1, (gp.get("passos", []) as Array).size()])
		var mot := str(e.ia.get("mot", ""))
		if mot != "" and gp.is_empty():
			linhas.append(mot.get_slice(" › ", mot.count(" › ") - 1) if mot.count(" › ") >= 1 else mot)
		for k: String in ordem.slice(0, 3):
			linhas.append("%s %.2f" % [k, float(pts[k])])
		var w := 170.0
		var r := Rect2(sp - Vector2(w * 0.5, 16.0 * linhas.size() + 6), Vector2(w, 16.0 * linhas.size() + 4))
		_g.draw_rect(r, Color(0, 0, 0, 0.6))
		for i in linhas.size():
			_g.draw_string(fonte, r.position + Vector2(6, 14 + i * 16), str(linhas[i]), HORIZONTAL_ALIGNMENT_LEFT, w - 8, 12, Color(1, 0.82, 0.4) if i == 0 else Color(0.85, 0.88, 0.85))
		n += 1
		if n >= 40:
			break


## Numa cena: faixas pretas em cima e embaixo, a legenda e a transição (escurecer ou clarear).
func _cena(fonte: Font, k: float) -> void:
	if sim.em_cena():
		var c: Dictionary = sim.projeto.cenas.get(sim.cena.get("id", ""), {})
		if bool(c.get("barras", true)):
			var h := size.y * 0.09
			_g.draw_rect(Rect2(0, 0, size.x, h), Color(0, 0, 0, 0.92))
			_g.draw_rect(Rect2(0, size.y - h, size.x, h), Color(0, 0, 0, 0.92))
		if bool(c.get("pular", true)) and bool(c.get("bloqueia", true)):
			_g.draw_string(fonte, Vector2(size.x - 220 * k, size.y - 18 * k), "Enter pula a cena", HORIZONTAL_ALIGNMENT_RIGHT, 200 * k, int(16 * k), Color(1, 1, 1, 0.45))
	if not sim.legenda.is_empty():
		if sim.tempo > float(sim.legenda["ate"]):
			sim.legenda = {}
		else:
			var tx := str(sim.legenda["texto"])
			var fs := int(26 * k)
			var w := minf(fonte.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 40 * k, size.x * 0.8)
			var r := Rect2(Vector2(size.x * 0.5 - w * 0.5, size.y * 0.80), Vector2(w, 46 * k))
			_g.draw_rect(r, Color(0, 0, 0, 0.55))
			_g.draw_string(fonte, r.position + Vector2(20 * k, 31 * k), tx, HORIZONTAL_ALIGNMENT_CENTER, w - 40 * k, fs, Color(1, 1, 0.92))
	if not sim.transicao.is_empty():
		var u := clampf((sim.tempo - float(sim.transicao["de"])) / float(sim.transicao["dur"]), 0.0, 1.0)
		var a := u if str(sim.transicao["tipo"]) == "escurecer" else 1.0 - u
		var cor := Color.WHITE if str(sim.transicao["cor"]) == "branco" else Color.BLACK
		if a > 0.001:
			_g.draw_rect(Rect2(Vector2.ZERO, size), Color(cor, a))
		elif str(sim.transicao["tipo"]) == "clarear":
			sim.transicao = {}


## A fala aparecendo letra por letra ("digitar": letras por segundo), com o som de cada letra.
func _digitar(el: Dictionary) -> String:
	var fala := str(CowConversa.agora(sim).get("texto", ""))
	var vel := float(el.get("digitar", 0.0))
	if vel <= 0.0 or bool(sim.conversa.get("pular_digitar", false)):
		return fala
	var n := mini(int((_relogio - _fala_desde) * vel), fala.length())
	if n < fala.length():
		sim.conversa["digitando"] = true
	var som := str(el.get("som_letra", ""))
	if som != "" and n > _letras_tocadas:
		for i in range(_letras_tocadas, n):
			if i % 2 == 0 and fala[i] != " ":
				sim.pedir_som(som, null, null, 0.6, randf_range(-0.5, 0.5))
				break
		_letras_tocadas = n
	return fala.left(n)


## O elemento "Respostas da conversa": uma linha por resposta ({n} e {resposta}), ou "continuar".
func _respostas(el: Dictionary, r: Rect2, k: float, fonte: Font, fs: int, fundo: Color, borda: Color, cor: Color, tela: Dictionary) -> void:
	_g.draw_rect(r, fundo)
	if borda.a > 0.0:
		_g.draw_rect(r, borda, false, maxf(1.0, k))
	var destaque := _cor(el.get("destaque"), Color(0.95, 0.72, 0.29))
	destaque.a *= _alfa
	var som := str(el.get("clique", {}).get("som", ""))
	var esp := fs * 1.6
	var rs: Array = CowTela.EXEMPLO_CONVERSA["respostas"] if previa else (CowConversa.agora(sim).get("respostas", []) if sim and not sim.conversa.is_empty() else [])
	if not previa and bool(sim.conversa.get("digitando", false)):
		return  # as respostas aparecem quando a fala termina de aparecer
	if rs.is_empty():
		var rc := Rect2(Vector2(r.position.x, r.end.y - esp), Vector2(r.size.x, esp))
		_g.draw_string(fonte, Vector2(rc.position.x + 8 * k, rc.position.y + esp * 0.7), str(el.get("continuar", "continuar ▸")), HORIZONTAL_ALIGNMENT_RIGHT, rc.size.x - 16 * k, fs, destaque if rc.has_point(_mouse) else cor)
		if not previa:
			_alvos.append([rc, {"acao": "_conversa", "alvo": 0, "som": som}, el, tela, -1, null])
		return
	var modelo := str(el.get("texto", "{n}.  {resposta}"))
	for i in rs.size():
		var rr := Rect2(r.position + Vector2(0, i * esp), Vector2(r.size.x, esp))
		if rr.end.y > r.end.y + 1:
			break
		var em := rr.has_point(_mouse)
		if em:
			_g.draw_rect(rr, Color(destaque, 0.12 * _alfa))
		_g.draw_string(fonte, Vector2(rr.position.x + 8 * k, rr.position.y + esp * 0.7), modelo.replace("{n}", str(i + 1)).replace("{resposta}", str(rs[i])), HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 16 * k, fs, destaque if em else cor)
		if not previa:
			_alvos.append([rr, {"acao": "_conversa", "alvo": i, "som": som}, el, tela, -1, null])


func _conversa(fonte: Font, k: float) -> void:
	var ag := CowConversa.agora(sim)
	if ag.is_empty():
		_conv_tid = ""
		_fala_vista = ""
		return
	var chave := "%s:%s:%s" % [sim.conversa.get("id", ""), sim.conversa.get("fala", ""), ag["texto"]]
	if chave != _fala_vista:  # fala nova: a digitação recomeça
		_fala_vista = chave
		_fala_desde = _relogio
		_letras_tocadas = 0
		sim.conversa.erase("pular_digitar")
	sim.conversa["digitando"] = false
	var tl := CowConversa.tela(sim)
	if not tl.is_empty():
		_conv_tid = str(tl.get("id", ""))
		_desenhar_tela(tl, size / k, Vector2.ZERO, k, fonte, _memoria, sim.tempo, _relogio)
		_alfa = 1.0
		return
	_conv_tid = ""
	var r := Rect2(Vector2(size.x * 0.5 - 760 * k, size.y - 330 * k), Vector2(1520 * k, 290 * k))
	_g.draw_rect(r, Color(0.05, 0.06, 0.05, 0.92))
	_g.draw_rect(r, Color(0.95, 0.72, 0.29, 0.8), false, 2.0)
	var x := r.position.x + 32 * k
	var y := r.position.y + 46 * k
	if str(ag["quem"]) != "":
		_g.draw_string(fonte, Vector2(x, y), str(ag["quem"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * k), Color(0.95, 0.72, 0.29))
		y += 40 * k
	_g.draw_multiline_string(fonte, Vector2(x, y), str(ag["texto"]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 64 * k, int(26 * k), -1, Color(0.95, 0.94, 0.9))
	y += 70 * k
	var rs: Array = ag["respostas"]
	if rs.is_empty():
		var rc := Rect2(Vector2(r.end.x - 260 * k, r.end.y - 56 * k), Vector2(230 * k, 40 * k))
		_g.draw_string(fonte, rc.position + Vector2(0, 28 * k), "continuar ▸  (Enter)", HORIZONTAL_ALIGNMENT_RIGHT, rc.size.x, int(20 * k), Color(0.95, 0.72, 0.29) if rc.has_point(_mouse) else Color(0.7, 0.7, 0.65))
		_alvos.append([rc, {"acao": "_conversa", "alvo": 0}, {}, {}, -1, null])
		return
	for i in rs.size():
		var rr := Rect2(Vector2(x, y + i * 36 * k - 26 * k), Vector2(r.size.x - 64 * k, 34 * k))
		var em := rr.has_point(_mouse)
		_g.draw_string(fonte, Vector2(x, y + i * 36 * k), "%d.  %s" % [i + 1, rs[i]], HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * k), Color(0.95, 0.72, 0.29) if em else Color(0.85, 0.85, 0.8))
		_alvos.append([rr, {"acao": "_conversa", "alvo": i}, {}, {}, -1, null])


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_mouse = ev.position
		_foco_visivel = false
		if not _arraste.is_empty():
			if not bool(_arraste.get("ativo", false)) and ev.position.distance_to(_arraste["de"]) > 6.0:
				_arraste["ativo"] = true
			accept_event()
	if previa or sim == null:
		return
	if ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_segurar = {}
	if ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		for tb: Array in _tabelas:
			if (tb[0] as Rect2).has_point(ev.position) and int(tb[2]) > int(tb[3]):
				var st: Dictionary = _tab[tb[1]]
				st["inicio"] = clampi(int(st["inicio"]) + (-1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1), 0, int(tb[2]) - int(tb[3]))
				accept_event()
				return
		if _rolar(ev.position, 1.0 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0):
			accept_event()
			return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		for cb: Array in _cabecalhos:
			if (cb[0] as Rect2).has_point(ev.position):
				var st2: Dictionary = _tab[cb[1]]
				if str(st2["ordem"]) == str(cb[2]):
					st2["desc"] = not bool(st2["desc"])
				else:
					st2["ordem"] = cb[2]
					st2["desc"] = false
				accept_event()
				return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
		if _fazer(_alvo_em(ev.position), "clique_direito"):
			accept_event()
			return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var ap := _alvo_em(ev.position)
		_campo_foco = ""  # clicar fora do campo de texto solta ele (clicar nele prende de novo)
		if ev.double_click and _fazer(ap, "clique_duplo"):
			accept_event()
			return
		if not ap.is_empty() and str((ap[2] as Dictionary).get("segurar", {}).get("acao", "")) != "":
			_segurar = {"alvo": ap, "desde": _relogio}
	if ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not _arraste.is_empty():
		var a := _arraste
		_arraste = {}
		accept_event()
		if not bool(a.get("ativo", false)):
			var cl: Array = a.get("clique", [])
			if not cl.is_empty():
				_acao(cl[1], cl[2], cl[3], cl[4], cl[5], str(cl[6]) if cl.size() > 6 else "")
			return
		for i in range(_slots.size() - 1, -1, -1):
			var sl: Array = _slots[i]
			if (sl[0] as Rect2).has_point(ev.position):
				_mover_item(a["slot"], sl)
				return
		var s0: Array = a["slot"]
		sim.emitir("item solto fora", a["item"], {"de": s0[4], "de_tela": str(s0[2].get("nome", "")), "de_posição": float(int(s0[3]) + 1)})
		return
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	# começar a arrastar um item de uma grade que deixa
	for i in range(_slots.size() - 1, -1, -1):
		var sl2: Array = _slots[i]
		if (sl2[0] as Rect2).has_point(ev.position) and int(sl2[3]) < int(sl2[6]):
			var lista: Variant = sim.ler(sl2[4], sl2[5]) if sl2[4] else null
			if not (lista is Array) or int(sl2[3]) >= (lista as Array).size():
				break
			var clique: Array = []
			for j in range(_alvos.size() - 1, -1, -1):
				if (_alvos[j][0] as Rect2).has_point(ev.position):
					clique = _alvos[j]
					break
			_arraste = {"slot": sl2, "de": ev.position, "ativo": false, "item": _item_de(lista[int(sl2[3])]), "clique": clique}
			accept_event()
			return
	for i in range(_alvos.size() - 1, -1, -1):
		var a: Array = _alvos[i]
		if (a[0] as Rect2).has_point(ev.position):
			_acao(a[1], a[2], a[3], a[4], a[5], str(a[6]) if a.size() > 6 else "")
			accept_event()
			return
	# clique fora de qualquer coisa: se alguma tela aberta bloqueia, o clique não vai para o jogo
	for id: String in sim.telas_abertas:
		var tb: Dictionary = sim.projeto.telas.get(id, {})
		if bool(tb.get("bloqueia", false)) and CowTela.alfa_camada(sim.projeto, sim, tb) > 0.001:
			accept_event()
			return


## Tem alguma interação (clique, clique duplo, direito, segurar, passar o mouse, tecla ou dica)?
static func _interativo(el: Dictionary) -> bool:
	for q: String in INTERACOES:
		if str(el.get(q, {}).get("acao", "")) != "" or str(el.get(q, {}).get("som", "")) != "":
			return true
	return str(el.get("tecla", "")) != "" or str(el.get("dica", "")) != ""


static func _chave_alvo(a: Array) -> String:
	return "%s|%s|%d|%s" % [(a[3] as Dictionary).get("id", ""), (a[2] as Dictionary).get("id", ""), int(a[4]), str(a[6]) if a.size() > 6 else ""]


func _alvo_em(p: Vector2) -> Array:
	for i in range(_alvos.size() - 1, -1, -1):
		if (_alvos[i][0] as Rect2).has_point(p):
			return _alvos[i]
	return []


func _alvo_por_chave(ch: String) -> Array:
	if ch == "":
		return []
	for a: Array in _alvos:
		if _chave_alvo(a) == ch:
			return a
	return []


## Faz a interação "qual" de um alvo (o clique é o do alvo; as outras vêm do elemento).
func _fazer(a: Array, qual: String) -> bool:
	if a.is_empty():
		return false
	var d: Dictionary = a[1] if qual == "clique" else (a[2] as Dictionary).get(qual, {})
	if str(d.get("acao", "")) == "":
		# só um som (passar o mouse por cima de um botão faz "tic")
		if str(d.get("som", "")) != "" and sim:
			sim.pedir_som(str(d["som"]))
			return true
		return false
	_acao(d, a[2], a[3], a[4], a[5], str(a[6]) if a.size() > 6 else "")
	return true


## A cada quadro: passar o mouse (avisa ao entrar) e segurar (depois de tantos segundos).
func _passo_interacoes() -> void:
	if previa or sim == null:
		return
	var a := _alvo_em(_mouse)
	var ch := _chave_alvo(a) if not a.is_empty() else ""
	if ch != _sob:
		_sob = ch
		_sob_desde = _relogio
		if not a.is_empty():
			_fazer(a, "passar")
	if not _segurar.is_empty():
		var sa: Array = _segurar["alvo"]
		var agora_sob := _alvo_em(_mouse)
		if agora_sob.is_empty() or _chave_alvo(agora_sob) != _chave_alvo(sa):
			_segurar = {}
		elif _relogio - float(_segurar["desde"]) >= float((sa[2] as Dictionary).get("segurar", {}).get("segundos", 0.6)):
			_fazer(sa, "segurar")
			_segurar = {}


## O foco do teclado ou do controle (contorno) e a dica de quem está sob o mouse.
func _foco_e_dica(fonte: Font, k: float) -> void:
	if _foco_visivel:
		var af := _alvo_por_chave(_foco)
		if not af.is_empty():
			_g.draw_rect((af[0] as Rect2).grow(3.0 * k), CowTema.AMBAR, false, maxf(2.0, 3.0 * k))
	if _sob == "" or _relogio - _sob_desde < 0.4:
		return
	var a := _alvo_por_chave(_sob)
	if a.is_empty():
		return
	var dica := CowTela.preencher(str((a[2] as Dictionary).get("dica", "")), CowTela.quem(a[2], sim), sim)
	if dica == "":
		return
	var fs := maxi(int(18.0 * k), 10)
	var linhas := dica.split("\n")
	var larg := 0.0
	for l: String in linhas:
		larg = maxf(larg, fonte.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var caixa := Rect2(_mouse + Vector2(16, 18) * k, Vector2(larg + 20 * k, (fs * 1.25) * linhas.size() + 12 * k))
	if caixa.end.x > size.x:
		caixa.position.x = size.x - caixa.size.x - 4
	if caixa.end.y > size.y:
		caixa.position.y = _mouse.y - caixa.size.y - 8
	_g.draw_rect(caixa, Color(0.06, 0.06, 0.08, 0.92))
	_g.draw_rect(caixa, Color(1, 1, 1, 0.25), false, 1.0)
	var y := caixa.position.y + 6 * k + fs
	for l2: String in linhas:
		_g.draw_string(fonte, Vector2(caixa.position.x + 10 * k, y), l2, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.95, 0.93, 0.88))
		y += fs * 1.25


## A rodinha do mouse sobre um painel que recorta: rola o que está dentro (sem passar do conteúdo).
func _rolar(p: Vector2, passos: float) -> bool:
	for i in range(_rolaveis.size() - 1, -1, -1):
		var rv: Array = _rolaveis[i]
		var caixa: Rect2 = rv[5]
		if not (rv[0] as Rect2).has_point(p):
			continue
		var k: float = rv[3]
		var conteudo: Rect2 = rv[4]
		var maximo := maxf(0.0, (caixa.position.y - conteudo.position.y) / k)
		var minimo := minf(0.0, (caixa.end.y - conteudo.end.y) / k)
		var tid: String = rv[1]
		var ids: Array = rv[2]
		var atual := sim.desloc_ui(tid, str(ids[0]))
		var novo := clampf(atual.y + passos * 60.0, minimo, maximo)
		for id: String in ids:
			var x := sim.desloc_ui(tid, id).x
			sim.ui_desloc[tid + "/" + id] = [x, novo, x, novo, sim.tempo, 0.0]
		return true
	return false


## Teclas e botões do controle para as telas: atalhos dos elementos e, com uma tela que bloqueia aberta,
## setas ou direcional mudam o foco, Enter/Espaço/A confirmam e Backspace/B cancelam. true = usou.
func tecla(ev: InputEvent) -> bool:
	if previa or sim == null:
		return false
	# um campo de texto escolhido recebe as letras (Enter ou Esc solta)
	if _campo_foco != "" and ev is InputEventKey and (ev as InputEventKey).pressed:
		var kv := ev as InputEventKey
		if kv.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_TAB]:
			_campo_foco = ""
			return true
		var a := _alvo_por_campo(_campo_foco)
		if not a.is_empty():
			CowCriacao.escrever(sim, CowTela.quem(a[2], sim), a[2], kv)
			return true
		_campo_foco = ""
	var apertou: bool = (ev is InputEventKey and ev.pressed and not ev.echo) or (ev is InputEventJoypadButton and ev.pressed)
	if not apertou:
		return false
	if ev is InputEventKey:
		for a: Array in _alvos:
			var tc := str((a[2] as Dictionary).get("tecla", ""))
			if tc != "" and OS.find_keycode_from_string(tc) == (ev as InputEventKey).keycode:
				_fazer(a, "clique")
				return true
	var bloqueia := ""
	for id: String in sim.telas_abertas:
		var tb: Dictionary = sim.projeto.telas.get(id, {})
		if bool(tb.get("bloqueia", false)) and CowTela.alfa_camada(sim.projeto, sim, tb) > 0.001:
			bloqueia = id
	if bloqueia == "":
		return false
	var dir := Vector2.ZERO
	var confirmar := false
	var cancelar := false
	if ev is InputEventKey:
		match (ev as InputEventKey).keycode:
			KEY_UP:
				dir = Vector2.UP
			KEY_DOWN:
				dir = Vector2.DOWN
			KEY_LEFT:
				dir = Vector2.LEFT
			KEY_RIGHT:
				dir = Vector2.RIGHT
			KEY_TAB:
				dir = Vector2(1, 0.001)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				confirmar = true
			KEY_BACKSPACE:
				cancelar = true
	else:
		match (ev as InputEventJoypadButton).button_index:
			JOY_BUTTON_DPAD_UP:
				dir = Vector2.UP
			JOY_BUTTON_DPAD_DOWN:
				dir = Vector2.DOWN
			JOY_BUTTON_DPAD_LEFT:
				dir = Vector2.LEFT
			JOY_BUTTON_DPAD_RIGHT:
				dir = Vector2.RIGHT
			JOY_BUTTON_A:
				confirmar = true
			JOY_BUTTON_B:
				cancelar = true
	if dir != Vector2.ZERO:
		_mover_foco(dir)
		return true
	if confirmar:
		var af := _alvo_por_chave(_foco)
		if af.is_empty():
			_mover_foco(Vector2.ZERO)
			return true
		_fazer(af, "clique")
		return true
	if cancelar:
		var tb2: Dictionary = sim.projeto.telas.get(bloqueia, {})
		sim.emitir("cancelar", null, {"tela": str(tb2.get("nome", bloqueia))})
		if bool(tb2.get("fecha_ao_cancelar", true)):
			sim.telas_abertas.erase(bloqueia)
		_foco = ""
		return true
	return false


## Leva o foco para o alvo mais perto naquela direção (sem foco: o primeiro de cima).
func _mover_foco(dir: Vector2) -> void:
	_foco_visivel = true
	var atual := _alvo_por_chave(_foco)
	if atual.is_empty() or dir == Vector2.ZERO:
		var melhor: Array = []
		for a: Array in _alvos:
			if melhor.is_empty() or (a[0] as Rect2).position.y < (melhor[0] as Rect2).position.y - 1.0 or (absf((a[0] as Rect2).position.y - (melhor[0] as Rect2).position.y) <= 1.0 and (a[0] as Rect2).position.x < (melhor[0] as Rect2).position.x):
				melhor = a
		_foco = _chave_alvo(melhor) if not melhor.is_empty() else ""
		return
	var c0 := (atual[0] as Rect2).get_center()
	var melhor2: Array = []
	var nota := INF
	for a2: Array in _alvos:
		if _chave_alvo(a2) == _foco:
			continue
		var d := (a2[0] as Rect2).get_center() - c0
		var ao_longo := d.dot(dir.normalized())
		if ao_longo <= 1.0:
			continue
		var de_lado := absf(d.dot(Vector2(-dir.normalized().y, dir.normalized().x)))
		var n := ao_longo + de_lado * 2.0
		if n < nota:
			nota = n
			melhor2 = a2
	if not melhor2.is_empty():
		_foco = _chave_alvo(melhor2)


func _acao(clique: Dictionary, el: Dictionary, tela: Dictionary, slot: int, item: Variant, inst := "") -> void:
	var alvo := str(clique.get("alvo", ""))
	if str(clique.get("som", "")) != "":
		sim.pedir_som(str(clique["som"]))
	match str(clique.get("acao", "")):
		"_conversa":
			CowConversa.escolher(sim, int(clique["alvo"]))
		"_seletor":
			CowCriacao.escolher(sim, CowTela.quem(el, sim), el, int(clique["alvo"]))
		"_contador":
			CowCriacao.contar(sim, CowTela.quem(el, sim), el, int(clique["alvo"]))
		"_campo":
			_campo_foco = str(clique["alvo"])
		"evento":
			var info := {"tela": tela.get("nome", ""), "elemento": el.get("id", ""), "posição": float(slot + 1), "item": item}
			if inst != "":
				info["componente"] = inst.get_slice("#", 0)
				info["elemento"] = str(el.get("id", "")).get_slice("/", str(el.get("id", "")).count("/"))
			sim.emitir(alvo, float(slot + 1) if slot >= 0 else null, info, null)
		"abrir":
			sim.telas_abertas[_id(alvo)] = true
		"fechar":
			sim.telas_abertas.erase(_id(alvo) if alvo != "" else str(tela.get("id", "")))
		"alternar":
			var id := _id(alvo)
			if sim.telas_abertas.has(id):
				sim.telas_abertas.erase(id)
			else:
				sim.telas_abertas[id] = true
		"pausar":
			sim.jogo_pausado = not sim.jogo_pausado
		"sair":
			sim.pedido = "sair"
		"novo_jogo":
			sim.pedido = "recomecar"


## A foto da peça de um item para a casinha: o "icone" com o nome de uma peça, ou (sem ícone) a peça
## do item (a aparência da entidade, o campo "peca" ou a do "modelo"). Null com um ícone de letra, sem
## peça, ou enquanto a foto não fica pronta (alguns quadros: aí aparece a letra).
func _foto_item(it: Variant) -> Texture2D:
	if not (it is Dictionary) or sim == null:
		return null
	var ic := str(it.get("icone", ""))
	var p := str(it.get("peca", ""))
	if p == "":
		p = CowTela.peca_do_item(it, sim)
	if ic != "":
		if not sim.projeto.pecas.has(ic):
			return null
		p = ic
	if p == "" or not sim.projeto.pecas.has(p):
		return null
	if _icones == null:
		_icones = CowIcones.new()
		add_child(_icones)
	_icones.projeto = sim.projeto
	return _icones.foto(p)


func _item_de(x: Variant) -> Variant:
	if x is CowEntidade:
		return {"texto": (x as CowEntidade).nome if (x as CowEntidade).nome != "" else (x as CowEntidade).modelo, "icone": str((x as CowEntidade).props.get("icone", "")),
			"peca": sim.aparencia_de(x) if sim else ""}
	return x


## Soltou um item arrastado numa casa de uma grade: na mesma lista, troca de lugar; noutra lista (outra
## grade, um baú, outra entidade), passa para lá (trocando com o que estiver na casa). Depois avisa o
## evento "item arrastado", para as regras fazerem o resto (equipar, vender, pesar...).
func _mover_item(de: Array, para: Array) -> void:
	var e1: CowEntidade = de[4]
	var e2: CowEntidade = para[4]
	var p1: String = de[5]
	var p2: String = para[5]
	var i1: int = de[3]
	var i2: int = para[3]
	if e1 == null or e2 == null or p1 == "" or p2 == "":
		return
	var l1v: Variant = sim.ler(e1, p1)
	if not (l1v is Array) or i1 >= (l1v as Array).size():
		return
	var l1: Array = (l1v as Array).duplicate()
	var item: Variant = l1[i1]
	if e1 == e2 and p1 == p2:
		if i2 == i1:
			return
		if i2 < l1.size():
			l1[i1] = l1[i2]
			l1[i2] = item
		else:
			l1.remove_at(i1)
			l1.append(item)
		sim.mudar(e1, p1, l1)
	else:
		var l2v: Variant = sim.ler(e2, p2)
		var l2: Array = (l2v as Array).duplicate() if l2v is Array else []
		if i2 < l2.size():
			l1[i1] = l2[i2]
			l2[i2] = item
		else:
			l1.remove_at(i1)
			l2.append(item)
		sim.mudar(e1, p1, l1)
		sim.mudar(e2, p2, l2)
	sim.emitir("item arrastado", item, {"de": e1, "para": e2, "de_tela": str(de[2].get("nome", "")), "para_tela": str(para[2].get("nome", "")), "de_posição": float(i1 + 1), "para_posição": float(i2 + 1)})


func _id(nome: String) -> String:
	if sim.projeto.telas.has(nome):
		return nome
	for k: String in sim.projeto.telas:
		if Catalogo.simples(str(sim.projeto.telas[k].get("nome", ""))) == Catalogo.simples(nome):
			return k
	return nome


## "Visão de câmera": outra vista do mesmo mundo, por outra câmera (câmera de segurança, espelho, retrato
## do personagem, o que acontece longe). Para não pesar, ela se refaz poucas vezes por segundo ("Quadros"),
## só com as coisas perto do que ela olha ("Raio") e numa tela menor ("Resolução").
func _visao_camera(el: Dictionary, r: Rect2, k: float, fonte: Font, borda: Color, tela: Dictionary) -> void:
	_g.draw_rect(r, Color(0, 0, 0, 0.9 * _alfa))
	var nome_c := str(el.get("camera", "Vista superior"))
	if previa or sim == null or vista == null or _alfa < 0.05:
		_g.draw_string(fonte, r.get_center() + Vector2(-r.size.x * 0.5, 0), "câmera: " + nome_c, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(14 * k), Color(0.6, 0.8, 1.0, _alfa))
		if borda.a > 0.0:
			_g.draw_rect(r, borda, false, maxf(1.0, k))
		return
	var ch := "%s/%s/%s" % [str(tela.get("id", "")), _ctx_inst, str(el.get("id", ""))]
	var info: Dictionary = _vistas_cam.get(ch, {})
	var v: CowVistaMundo = info.get("no")
	if v == null and _vistas_cam.size() >= MAX_VISOES:
		# já tem visões demais na tela: esta fica só com o nome (cada uma pesa como uma vista)
		_g.draw_string(fonte, r.get_center() + Vector2(-r.size.x * 0.5, 0), "visões de câmera demais (até %d)" % MAX_VISOES, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(13 * k), Color(1.0, 0.6, 0.4, _alfa))
		return
	if v == null:
		v = CowVistaMundo.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.projeto = sim.projeto
		add_child(v)
		info = {"no": v, "visto": 0.0, "sync": -INF, "ter": -1}
		_vistas_cam[ch] = info
	var agora := Time.get_ticks_msec() / 1000.0
	info["visto"] = agora
	var res := clampf(float(el.get("resolucao", 1.0)), 0.25, 1.0)
	var dentro := r.grow(-maxf(1.0, 2.0 * k))
	v.position = dentro.position
	v.size = dentro.size * res
	v.scale = Vector2(1.0 / res, 1.0 / res)
	v.quadros = clampf(float(el.get("quadros", 6.0)), 1.0, 60.0)
	v.luz_visao = {"leve": "leve", "simples": "simples", "a do jogo": ""}.get(str(el.get("luz", "leve")), "leve")
	v.config = vista.config
	v.hora = vista.hora
	v.ar = vista.ar
	v.tempo_anim = vista.tempo_anim
	var ter: CowTerreno = sim.terreno if sim.terreno else vista.terreno
	if ter and int(info["ter"]) != sim.terreno_versao:
		v.usar_terreno(ter)
		info["ter"] = sim.terreno_versao
	# a câmera dela: uma das do projeto ou das prontas, seguindo quem "De quem" diz
	var c := CowCamera.achar(sim.projeto, nome_c)
	if c.is_empty():
		c = CowCamera.completa({})
	var e := CowTela.quem(el, sim)
	var alvo := v.alvo
	if bool(c.get("fixa", false)) and c.get("ponto") is Array and (c["ponto"] as Array).size() >= 3:
		var pv: Array = c["ponto"]
		alvo = Vector3(float(pv[0]), (ter.altura_em(float(pv[0]), float(pv[2])) if ter else 0.0) + float(pv[1]), float(pv[2]))
	elif e and e.props.get("posicao") is Vector3:
		var pe: Vector3 = e.props["posicao"]
		alvo = Vector3(pe.x, (ter.altura_em(pe.x, pe.z) if ter else 0.0) + maxf(pe.y, 0.0) + float(c.get("altura", 0.0)), pe.z)
	var persp := str(c.get("projecao", "orto")) == "perspectiva"
	var pp1 := persp and bool(c.get("primeira_pessoa", false))
	v.alvo = alvo
	v.perspectiva = persp
	v.fov = float(c.get("fov", 45.0))
	v.inclinacao = float(c.get("inclinacao", 35.264))
	v.primeira_pessoa = pp1
	v.distancia_cam = float(c.get("distancia", 0.0)) if persp and not pp1 else 0.0
	v.giro = float(c.get("giro", 45.0)) if not bool(c.get("giro_segue", false)) or e == null else float(e.props.get("giro", 0.0)) + 180.0
	if float(el.get("girar", 0.0)) != 0.0:
		v.giro += fposmod(agora * float(el["girar"]), 360.0)
	v.ocultar_chave = e.id if (pp1 and e) else null
	v.pular_zoom(float(el.get("zoom", c.get("zoom", 16.0))) if float(el.get("zoom", 0.0)) > 0.0 else float(c.get("zoom", 16.0)))
	# as coisas perto do que ela olha (só de alguns modelos, se escolheu), poucas vezes por segundo; com
	# "só quando muda", não se refaz enquanto nada se mexe na frente dela
	if agora - float(info["sync"]) >= 1.0 / v.quadros:
		info["sync"] = agora
		var lista := sim.perto(alvo, clampf(float(el.get("raio", 30.0)), 4.0, 200.0))
		var so := str(el.get("so_modelos", "")).strip_edges()
		if so != "":
			var nomes := Array(so.split(",")).map(func(x: String) -> String: return x.strip_edges()).filter(func(x: String) -> bool: return x != "")
			lista = lista.filter(func(e2: CowEntidade) -> bool: return nomes.any(func(nm: String) -> bool: return sim.do_modelo(e2, nm)))
		var marca := [snapped(alvo, Vector3.ONE * 0.05), v.giro, v.inclinacao, v.zoom_alvo, snappedf(vista.hora, 0.25)]
		for e3: CowEntidade in lista:
			marca.append([e3.id, e3.props.get("posicao"), e3.props.get("giro"), e3.props.get("anim", "")])
		var h := str(marca).hash()
		v.pausada = bool(el.get("so_quando_muda", false)) and h == int(info.get("marca", 0)) and int(info.get("parada", 0)) > 2
		info["parada"] = (int(info.get("parada", 0)) + 1) if h == int(info.get("marca", 0)) else 0
		info["marca"] = h
		if not v.pausada:
			v.sincronizar(lista)
	info["ms"] = v.custo_ms()
	if borda.a > 0.0:
		_g.draw_rect(r, borda, false, maxf(1.0, k))
	if sim.depurar:
		_g.draw_string(fonte, r.position + Vector2(4, 14 * k), "%.1f ms%s" % [float(info.get("ms", 0.0)), " · parada" if v.pausada else ""], HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 * k), Color(1.0, 0.85, 0.4, _alfa))


## O que cada visão de câmera gastou (para o painel de teste): [[nome, ms, parada], ...].
func custo_visoes() -> Array:
	var r := []
	for ch: String in _vistas_cam:
		var info: Dictionary = _vistas_cam[ch]
		r.append([ch.get_slice("/", 2), float(info.get("ms", 0.0)), bool((info["no"] as CowVistaMundo).pausada)])
	return r


## "Ordem dos turnos": quem joga (em destaque), quem vem depois, a rodada e a fase.
func _ordem_turnos(el: Dictionary, r: Rect2, k: float, fonte: Font, fs: int, fundo: Color, borda: Color, cor: Color) -> void:
	if fundo.a > 0.0:
		_g.draw_rect(r, fundo)
	if borda.a > 0.0:
		_g.draw_rect(r, borda, false, maxf(1.0, k))
	var dest := _cor(el.get("destaque"), Color(0.95, 0.72, 0.3))
	dest.a *= _alfa
	var f: Dictionary = sim.filas.get(str(el.get("fila", "")), {}) if sim and not previa else {}
	var nomes: Array = []
	var ativos: Array = []
	var topo := "Rodada 1 · mover"
	if f.is_empty():
		nomes = ["Herói", "Lobo", "Maga", "Ogro"]
		ativos = [0]
	else:
		var at := CowTurnos.ativos(sim, f)
		for e: CowEntidade in CowTurnos.vivos(f):
			nomes.append(e.nome if e.nome != "" else str(sim.projeto.modelos.get(e.modelo, {}).get("nome", e.modelo)))
			if at.has(e):
				ativos.append(nomes.size() - 1)
		topo = "Rodada %d%s%s" % [int(f["rodada"]), (" · " + sim._nome_fase(f)) if sim._nome_fase(f) != "" else "", "" if bool(f["ativa"]) else " · acabou"]
	var pequeno := maxi(int(fs * 0.7), 6)
	_g.draw_string(fonte, r.position + Vector2(8 * k, pequeno + 4 * k), topo, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16 * k, pequeno, Color(cor.r, cor.g, cor.b, cor.a * 0.8))
	var x := r.position.x + 8 * k
	var y := r.position.y + pequeno + 10 * k
	for i in nomes.size():
		var w := fonte.get_string_size(str(nomes[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 16 * k
		if x + w > r.end.x:
			break
		var caixa := Rect2(Vector2(x, y), Vector2(w, fs + 10 * k))
		if ativos.has(i):
			_g.draw_rect(caixa, Color(dest.r, dest.g, dest.b, 0.28 * _alfa))
			_g.draw_rect(caixa, dest, false, maxf(1.5, 2.0 * k))
		_g.draw_string(fonte, caixa.position + Vector2(8 * k, fs + 2 * k), str(nomes[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, dest if ativos.has(i) else cor)
		x += w + 6 * k


func _alvo_por_campo(ch: String) -> Array:
	for a: Array in _alvos:
		if (a[1] as Dictionary).get("acao", "") == "_campo" and str((a[1] as Dictionary).get("alvo", "")) == ch:
			return a
	return []


## Seletor, contador de pontos e campo de texto (CowCriacao): desenha e marca onde clicar.
func _criacao(el: Dictionary, r: Rect2, k: float, fonte: Font, fs: int, fundo: Color, borda: Color, cor: Color, tela: Dictionary) -> void:
	if fundo.a > 0.0:
		_g.draw_rect(r, fundo)
	if borda.a > 0.0:
		_g.draw_rect(r, borda, false, maxf(1.0, k))
	var dest := _cor(el.get("destaque"), Color(0.95, 0.72, 0.3))
	dest.a *= _alfa
	var e: CowEntidade = CowTela.quem(el, sim) if sim else null
	var tipo := str(el.get("tipo", ""))
	var rot := str(el.get("texto", ""))
	var pequeno := maxi(int(fs * 0.75), 6)
	var pad := 8.0 * k
	var corpo := Rect2(r.position + Vector2(pad, 0), r.size - Vector2(pad * 2, 0))
	if rot != "" and tipo != "contador":
		_g.draw_string(fonte, r.position + Vector2(pad, pequeno + 4 * k), rot, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - pad * 2, pequeno, Color(cor.r, cor.g, cor.b, cor.a * 0.75))
		corpo = Rect2(r.position + Vector2(pad, pequeno + 8 * k), Vector2(r.size.x - pad * 2, r.size.y - pequeno - 12 * k))
	match tipo:
		"seletor":
			var ops := CowCriacao.opcoes(el)
			if ops.is_empty():
				return
			var i := CowCriacao.atual(e, el) % ops.size()
			match str(el.get("modo", "setas")):
				"setas":
					var lado := corpo.size.y
					var esq := Rect2(corpo.position, Vector2(lado, lado))
					var dir := Rect2(Vector2(corpo.end.x - lado, corpo.position.y), Vector2(lado, lado))
					_g.draw_string(fonte, esq.position + Vector2(0, lado * 0.72), "◀", HORIZONTAL_ALIGNMENT_CENTER, lado, fs, dest)
					_g.draw_string(fonte, dir.position + Vector2(0, lado * 0.72), "▶", HORIZONTAL_ALIGNMENT_CENTER, lado, fs, dest)
					_g.draw_string(fonte, Vector2(esq.end.x, corpo.position.y + lado * 0.72), str(ops[i][0]), HORIZONTAL_ALIGNMENT_CENTER, corpo.size.x - lado * 2, fs, cor)
					if not previa:
						_alvos.append([_g.no_corte(esq), {"acao": "_seletor", "alvo": i - 1}, el, tela, -1, null, _ctx_inst])
						_alvos.append([_g.no_corte(dir), {"acao": "_seletor", "alvo": i + 1}, el, tela, -1, null, _ctx_inst])
				"cores":
					var lado2 := minf(corpo.size.y, 34.0 * k)
					var x := corpo.position.x
					for j in ops.size():
						var q := Rect2(Vector2(x, corpo.position.y), Vector2(lado2, lado2))
						var tinta := Catalogo.tinta(int(float(str(ops[j][1]))))
						var c: Color = tinta.get("cor", Color.MAGENTA)
						_g.draw_rect(q, Color(c.r, c.g, c.b, _alfa))
						_g.draw_rect(q, dest if j == i else Color(0, 0, 0, 0.6 * _alfa), false, maxf(2.0, 3.0 * k) if j == i else 1.0)
						if not previa:
							_alvos.append([_g.no_corte(q), {"acao": "_seletor", "alvo": j}, el, tela, -1, null, _ctx_inst])
						x += lado2 + 6 * k
						if x + lado2 > corpo.end.x:
							break
				_:
					var x2 := corpo.position.x
					for j2 in ops.size():
						var w := fonte.get_string_size(str(ops[j2][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 18 * k
						var q2 := Rect2(Vector2(x2, corpo.position.y), Vector2(w, corpo.size.y))
						if j2 == i:
							_g.draw_rect(q2, Color(dest.r, dest.g, dest.b, 0.28 * _alfa))
						_g.draw_rect(q2, dest if j2 == i else Color(cor.r, cor.g, cor.b, 0.35 * cor.a), false, maxf(1.0, 1.5 * k))
						_g.draw_string(fonte, q2.position + Vector2(9 * k, corpo.size.y * 0.5 + fs * 0.35), str(ops[j2][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, dest if j2 == i else cor)
						if not previa:
							_alvos.append([_g.no_corte(q2), {"acao": "_seletor", "alvo": j2}, el, tela, -1, null, _ctx_inst])
						x2 += w + 6 * k
						if x2 > corpo.end.x:
							break
		"contador":
			var prop := str(el.get("alvo", "forca"))
			var v: Variant = sim.ler(e, prop) if (sim and e) else null
			var val := float(v) if v is float else float(el.get("minimo", 0.0))
			var lado3 := r.size.y - 8 * k
			_g.draw_string(fonte, r.position + Vector2(pad, r.size.y * 0.5 + fs * 0.35), rot, HORIZONTAL_ALIGNMENT_LEFT, r.size.x * 0.45, fs, cor)
			var menos := Rect2(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 4 * k), Vector2(lado3, lado3))
			var mais := Rect2(Vector2(r.end.x - pad - lado3, r.position.y + 4 * k), Vector2(lado3, lado3))
			_g.draw_rect(menos, Color(dest.r, dest.g, dest.b, 0.8 * _alfa), false, maxf(1.0, 1.5 * k))
			_g.draw_rect(mais, Color(dest.r, dest.g, dest.b, 0.8 * _alfa), false, maxf(1.0, 1.5 * k))
			_g.draw_string(fonte, menos.position + Vector2(0, lado3 * 0.72), "−", HORIZONTAL_ALIGNMENT_CENTER, lado3, fs, dest)
			_g.draw_string(fonte, mais.position + Vector2(0, lado3 * 0.72), "+", HORIZONTAL_ALIGNMENT_CENTER, lado3, fs, dest)
			_g.draw_string(fonte, Vector2(menos.end.x, r.position.y + r.size.y * 0.5 + fs * 0.35), str(int(val)), HORIZONTAL_ALIGNMENT_CENTER, mais.position.x - menos.end.x, fs, cor)
			if not previa:
				_alvos.append([_g.no_corte(menos), {"acao": "_contador", "alvo": -1}, el, tela, -1, null, _ctx_inst])
				_alvos.append([_g.no_corte(mais), {"acao": "_contador", "alvo": 1}, el, tela, -1, null, _ctx_inst])
		"campo":
			var ch := "%s/%s/%s" % [str(tela.get("id", "")), _ctx_inst, str(el.get("id", ""))]
			var prop2 := str(el.get("alvo", "nome"))
			var t := ""
			if e and prop2 == "nome":
				t = e.nome
			elif e and sim.ler(e, prop2) != null:
				t = str(sim.ler(e, prop2))
			var foco := _campo_foco == ch
			var caixa := corpo.grow(-2 * k)
			_g.draw_rect(caixa, Color(1, 1, 1, 0.06 * _alfa))
			_g.draw_rect(caixa, dest if foco else Color(cor.r, cor.g, cor.b, 0.35 * cor.a), false, maxf(1.0, 1.5 * k))
			var cursor := "|" if foco and int(Time.get_ticks_msec() / 500) % 2 == 0 else ""
			_g.draw_string(fonte, caixa.position + Vector2(8 * k, caixa.size.y * 0.5 + fs * 0.35), t + cursor if t != "" or foco else "(clique e escreva)", HORIZONTAL_ALIGNMENT_LEFT, caixa.size.x - 16 * k, fs, cor if (t != "" or foco) else Color(cor.r, cor.g, cor.b, cor.a * 0.45))
			if not previa:
				_alvos.append([_g.no_corte(caixa), {"acao": "_campo", "alvo": ch}, el, tela, -1, null, _ctx_inst])
