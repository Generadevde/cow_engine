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


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true  # telas no mundo perto da borda não desenham por cima do resto do Studio


func _process(_d: float) -> void:
	if is_visible_in_tree():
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
		_g.draw_string(fonte, _mouse + Vector2(-22, 10), ic, HORIZONTAL_ALIGNMENT_CENTER, 44, 26, CowTema.AMBAR)
	if previa:
		return
	if sim.depurar and not sim._mentes.is_empty():
		_depurar_mentes(fonte)
	_baloes(fonte)
	_avisos(fonte, k)
	_cena(fonte, k)
	_conversa(fonte, k)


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
	for el0: Dictionary in t.get("elementos", []):
		var c0 := Rect2(origem + CowTela.posicao(el0, base) * k, Vector2(float(el0["tam"][0]), float(el0["tam"][1])) * k)
		if sim and not previa and not sim.ui_desloc.is_empty():
			c0.position += sim.desloc_ui(str(t.get("id", "")), str(el0.get("id", ""))) * k
		caixas[str(el0.get("id", ""))] = c0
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
		_alfa *= alfa_cam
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
		CowTela.contexto = e
		_desenhar_tela(t, caixa, ponto - Vector2(caixa.x * 0.5, caixa.y) * k, k, fonte, _memoria_ent[e.id], agora, relogio)
		CowTela.contexto = null


func _desenhar(el: Dictionary, r: Rect2, k: float, fonte: Font, tela: Dictionary) -> void:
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
	var clicavel := str(clique.get("acao", "")) != ""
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
					var antes_slot := [_ctx_slot, _ctx_item]
					_ctx_slot = i
					_ctx_item = itens[i] if i < itens.size() else null
					_componente({"id": "%s#%d" % [str(el.get("id", "")), i + 1], "componente": casa, "liga": el.get("liga", {})}, sr, k, fonte, tela, ext)
					_ctx_slot = antes_slot[0]
					_ctx_item = antes_slot[1]
				elif i < itens.size() and not sendo:
					var it: Dictionary = itens[i]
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
		for k: String in ordem.slice(0, 3):
			linhas.append("%s %.2f" % [k, float(pts[k])])
		var w := 150.0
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
		if not _arraste.is_empty():
			if not bool(_arraste.get("ativo", false)) and ev.position.distance_to(_arraste["de"]) > 6.0:
				_arraste["ativo"] = true
			accept_event()
	if previa or sim == null:
		return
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


func _acao(clique: Dictionary, el: Dictionary, tela: Dictionary, slot: int, item: Variant, inst := "") -> void:
	var alvo := str(clique.get("alvo", ""))
	if str(clique.get("som", "")) != "":
		sim.pedir_som(str(clique["som"]))
	match str(clique.get("acao", "")):
		"_conversa":
			CowConversa.escolher(sim, int(clique["alvo"]))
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


func _item_de(x: Variant) -> Variant:
	if x is CowEntidade:
		return {"texto": (x as CowEntidade).nome if (x as CowEntidade).nome != "" else (x as CowEntidade).modelo, "icone": str((x as CowEntidade).props.get("icone", ""))}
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
