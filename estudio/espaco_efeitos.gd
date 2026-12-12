class_name CowEfeitos
extends HBoxContainer
## O espaço Efeitos: efeitos visuais feitos de camadas de letras (fogo, fumaça, magia, chuva,
## explosões, ou qualquer coisa). Cada camada diz onde as letras nascem, quantas, quanto vivem,
## que letras e cores passam ao longo da vida e como se movem. Prévia ao vivo.

signal mudou
signal recado(texto: String)

var area: CowArea  ## as regiões (explorador, trabalho, inspetor, painel de baixo)
var projeto: CowProjeto
var vista: CowVistaMundo
var escolhido := ""
var _lista: VBoxContainer
var _dir: VBoxContainer
var _tempo: Label
var _barra: Control
var _novo: OptionButton


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var esq := PanelContainer.new()
	esq.custom_minimum_size.x = 240
	add_child(esq)
	var ev := VBoxContainer.new()
	esq.add_child(ev)
	ev.add_child(CowTema.titulo("Efeitos"))
	ev.add_child(CowTema.explica("Um efeito é feito de camadas de letras que nascem, mudam e somem."))
	_lista = VBoxContainer.new()
	ev.add_child(_lista)
	ev.add_child(CowTema.rotulo("Começar de:", 13, CowTema.APAGADO))
	_novo = OptionButton.new()
	for nome: String in CowEfeito.PRONTOS:
		_novo.add_item(nome)
	_novo.tooltip_text = "Um ponto de partida. Depois você muda tudo."
	ev.add_child(_novo)
	var bn := CowTema.botao("+ Efeito novo", "Cria um efeito começando do modelo escolhido acima")
	bn.pressed.connect(func() -> void: novo_efeito(CowEfeito.PRONTOS[_novo.selected]))
	ev.add_child(bn)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ev.add_child(sp)
	ev.add_child(CowTema.explica("No jogo: caixinhas \"Mostrar efeito\" (uma vez) e \"Prender efeito\" (o tempo todo), ou a propriedade \"efeito\" de um modelo."))

	var meio := VBoxContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(meio)
	vista = CowVistaMundo.new()
	vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vista.orbita_livre = true
	vista.tooltip_text = "Botão direito: gira em volta (para os lados e por cima ou por baixo) · Botão do meio ou Shift + direito: arrasta · Roda: aproxima"
	vista.gui_input.connect(_mouse)
	meio.add_child(vista)
	_barra = Control.new()
	_barra.custom_minimum_size.y = 64
	_barra.draw.connect(_desenhar_tempo)
	meio.add_child(_barra)
	var hb := HBoxContainer.new()
	meio.add_child(hb)
	var br := CowTema.botao("↻ De novo", "Começa o efeito outra vez")
	br.pressed.connect(func() -> void: vista.recomecar_efeitos())
	hb.add_child(br)
	_tempo = CowTema.rotulo("", 13, CowTema.APAGADO)
	_tempo.custom_minimum_size.x = 90
	hb.add_child(_tempo)
	hb.add_child(CowTema.rotulo("Hora", 13, CowTema.APAGADO))
	var sh := HSlider.new()
	sh.min_value = 0
	sh.max_value = 24
	sh.step = 0.25
	sh.value = 21
	sh.custom_minimum_size.x = 200
	sh.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sh.value_changed.connect(func(x: float) -> void: vista.hora = x)
	hb.add_child(sh)

	var sd := ScrollContainer.new()
	sd.custom_minimum_size.x = 360
	sd.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pd := PanelContainer.new()
	pd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pd.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sd.add_child(pd)
	_dir = VBoxContainer.new()
	_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pd.add_child(_dir)
	add_child(sd)
	area = CowArea.montar(self, "Efeitos", esq, meio, sd)


func usar_projeto(p: CowProjeto) -> void:
	projeto = p
	vista.projeto = p
	vista.config = p.letras
	vista.usar_terreno(CowTerreno.novo(16, 1.0))
	vista.alvo = Vector3(0, 0.8, 0)
	vista.pular_zoom(7.0)
	vista.hora = 21.0
	escolhido = ""
	for k: String in p.efeitos:
		escolhido = k
		break
	_montar()


func _mouse(ev: InputEvent) -> void:
	vista.mouse_orbita(ev)


func _process(_d: float) -> void:
	if not is_visible_in_tree():
		return
	var fx: CowParticulas = vista._fx_presos.get("prev")
	if fx:
		var dur := float(fx.ef.get("duracao", 0.0))
		_tempo.text = "%.1f s" % fx.t + ("" if dur <= 0.0 else " de %.1f" % dur)
		# efeito com duração: depois de acabar, começa de novo sozinho
		if dur > 0.0 and fx.acabou():
			vista.recomecar_efeitos()
		_barra.queue_redraw()


func _ef() -> Dictionary:
	return projeto.efeitos.get(escolhido, {})


# --- lista e efeitos -----------------------------------------------------------------

func elemento_atual() -> String:
	return str(_ef().get("nome", escolhido)) if projeto and not _ef().is_empty() else ""


func novo_efeito(pronto: String) -> void:
	var base := pronto if pronto != "Vazio" else "Efeito"
	var nome := base
	var n := 2
	while projeto.efeitos.values().any(func(e: Dictionary) -> bool: return e.get("nome") == nome):
		nome = "%s %d" % [base, n]
		n += 1
	var id := CowProjeto.id_de(nome, projeto.efeitos)
	projeto.efeitos[id] = CowEfeito.novo(id, nome, pronto)
	escolhido = id
	_mudou()
	_montar()


func _montar() -> void:
	for c in _lista.get_children():
		c.queue_free()
	for k: String in projeto.efeitos:
		var b := CowTema.botao(str(projeto.efeitos[k].get("nome", k)), "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_pressed = k == escolhido
		b.pressed.connect(func() -> void:
			escolhido = k
			_montar())
		_lista.add_child(b)
	if projeto.efeitos.is_empty():
		_lista.add_child(CowTema.dica_vazia("Nenhum efeito ainda.", "Escolha um modelo e aperte \"+ Efeito novo\"."))
	_prevista()
	_painel()


func _prevista() -> void:
	vista.recomecar_efeitos()
	var lista := []
	if not _ef().is_empty():
		lista.append({"chave": "prev", "modelo": "", "props": {"posicao": Vector3.ZERO, "efeito": escolhido}})
	vista.sincronizar(lista)


func _mudou() -> void:
	mudou.emit()


## Algo do efeito mudou: a prévia recomeça com o efeito novo.
func _mexeu() -> void:
	_prevista()
	_barra.queue_redraw()
	mudou.emit()


# --- painel da direita --------------------------------------------------------------------

func _painel() -> void:
	for c in _dir.get_children():
		c.queue_free()
	var ef := _ef()
	if ef.is_empty():
		return
	_dir.add_child(CowTema.titulo("Efeito"))
	var nome := LineEdit.new()
	nome.text = str(ef.get("nome", ""))
	nome.text_changed.connect(func(t: String) -> void:
		ef["nome"] = t.strip_edges()
		mudou.emit())
	nome.text_submitted.connect(func(_t: String) -> void: _montar())
	_dir.add_child(nome)
	_num(_dir, ef, "duracao", "Dura (s)", 0.0, 20.0, 0.1, "0 = não acaba (fogo de tocha). Com tempo: explosões, golpes.")
	_num(_dir, ef, "luz", "Luz em volta", 0.0, 8.0, 0.1, "Ilumina o que está perto, como uma fogueira.")
	if not (ef.get("distorcao") is Dictionary):
		ef["distorcao"] = {"tipo": "", "raio": 2.0, "forca": 1.0}
	var dz: Dictionary = ef["distorcao"]
	var hd := HBoxContainer.new()
	var rd := CowTema.rotulo("Distorce a tela", 13)
	rd.custom_minimum_size.x = 104
	hd.add_child(rd)
	var od := OptionButton.new()
	od.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	od.tooltip_text = "As letras em volta do efeito vêm de outro lugar: calor em cima do fogo, redemoinho no portal, onda de choque na explosão."
	var tipos: Array = [""] + CowVistaMundo.TIPOS_DISTORCAO
	od.add_item("(não distorce)")
	for t: String in CowVistaMundo.TIPOS_DISTORCAO:
		od.add_item(t)
	od.select(maxi(tipos.find(str(dz.get("tipo", ""))), 0))
	od.item_selected.connect(func(x: int) -> void:
		dz["tipo"] = tipos[x]
		_mexeu()
		_painel.call_deferred())
	hd.add_child(od)
	_dir.add_child(hd)
	if str(dz.get("tipo", "")) != "":
		_num(_dir, dz, "raio", "Raio (m)", 0.2, 12.0, 0.1, "Até onde a distorção chega.")
		_num(_dir, dz, "forca", "Força", 0.0, 3.0, 0.05, "Quanto as letras se mexem.")
	var linha := HBoxContainer.new()
	_dir.add_child(linha)
	var bd := CowTema.botao("Duplicar", "Faz uma cópia para variar")
	bd.pressed.connect(func() -> void:
		var id := CowProjeto.id_de(str(ef.get("nome", "efeito")) + " cópia", projeto.efeitos)
		var c: Dictionary = ef.duplicate(true)
		c["id"] = id
		c["nome"] = str(ef.get("nome", "")) + " (cópia)"
		projeto.efeitos[id] = c
		escolhido = id
		_mudou()
		_montar())
	linha.add_child(bd)
	var ba := CowTema.botao("Apagar", "Apaga este efeito")
	ba.pressed.connect(func() -> void:
		projeto.efeitos.erase(escolhido)
		escolhido = ""
		for k: String in projeto.efeitos:
			escolhido = k
			break
		_mudou()
		_montar())
	linha.add_child(ba)
	_dir.add_child(CowTema.titulo("Camadas"))
	var camadas: Array = ef.get("camadas", [])
	for i in camadas.size():
		_camada(camadas, i)
	var bc := CowTema.botao("+ Camada", "Mais uma camada de letras (faíscas, fumaça, brilho...)")
	bc.pressed.connect(func() -> void:
		camadas.append(CowEfeito.camada({"nome": "Camada %d" % (camadas.size() + 1)}))
		ef["camadas"] = camadas
		_mexeu()
		_painel())
	_dir.add_child(bc)
	var peso := CowEfeito.peso(ef)
	if peso > 1500.0:
		var av := CowTema.rotulo("Este efeito pode ter %d letras ao mesmo tempo. Muitos dele juntos pesam." % int(peso), 12, CowTema.AMBAR)
		av.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_dir.add_child(av)


func _camada(camadas: Array, i: int) -> void:
	var c: Dictionary = camadas[i]
	var dob := CowTema.dobravel("%s" % c.get("nome", "Camada"), i == 0)
	_dir.add_child(dob[0])
	var v: VBoxContainer = dob[1]
	var nome := LineEdit.new()
	nome.text = str(c.get("nome", ""))
	nome.text_changed.connect(func(t: String) -> void:
		c["nome"] = t
		mudou.emit())
	v.add_child(nome)
	v.add_child(CowTema.secao("Onde nascem"))
	var forma := OptionButton.new()
	for f: String in CowEfeito.FORMAS:
		forma.add_item(CowEfeito.NOMES_FORMAS[f])
	forma.select(maxi(CowEfeito.FORMAS.find(str(c.get("forma", "ponto"))), 0))
	forma.item_selected.connect(func(k: int) -> void:
		c["forma"] = CowEfeito.FORMAS[k]
		_mexeu()
		_painel.call_deferred())
	v.add_child(forma)
	if str(c.get("forma", "")) == "caminho":
		# a linha vem de um caminho desenhado no Mundo (a forma dele, começando aqui)
		var nomes_c: Array = ["(escolha um caminho)"]
		var lista_c: Array = [{}]
		for mid: String in projeto.mundos:
			for cm: Dictionary in projeto.mundos[mid].get("caminhos", []):
				nomes_c.append("%s › %s" % [projeto.mundos[mid].get("nome", mid), cm.get("nome", "")])
				lista_c.append(cm)
		var oc := OptionButton.new()
		for nc: String in nomes_c:
			oc.add_item(nc)
		oc.item_selected.connect(func(k2: int) -> void:
			if k2 <= 0:
				return
			var am := CowCaminho.amostras(lista_c[k2], 0.4)
			var l: Array = []
			for pt: Vector3 in am:
				var rel := pt - am[0]
				l.append([snappedf(rel.x, 0.01), snappedf(rel.y, 0.01), snappedf(rel.z, 0.01)])
			c["linha"] = l
			_mexeu())
		v.add_child(oc)
		v.add_child(CowTema.explica("A forma do caminho, começando no efeito (%d pontos). Desenhe caminhos em Mundo › Caminhos." % (c.get("linha", []) as Array).size()))
		var ca := CheckBox.new()
		ca.text = "Andam pelo caminho (do começo ao fim, na vida delas)"
		ca.button_pressed = bool(c.get("andar_na_linha", false))
		ca.toggled.connect(func(on: bool) -> void:
			c["andar_na_linha"] = on
			_mexeu())
		v.add_child(ca)
	_num(v, c, "raio", "Tamanho", 0.0, 10.0, 0.05, "O raio do disco, anel, bola ou área.")
	_vec(v, c, "origem", 1, "Altura", -1.0, 8.0, 0.05, "Quanto acima do chão nascem.")
	v.add_child(CowTema.secao("Quantas e quanto vivem"))
	_num(v, c, "quantidade", "Por segundo", 0.0, 2000.0, 1.0, "Quantas letras nascem a cada segundo.")
	_num(v, c, "vida", "Vivem (s)", 0.05, 10.0, 0.05, "Quanto tempo cada letra dura.")
	v.add_child(CowTema.secao("Aparência ao longo da vida"))
	var od2 := OptionButton.new()
	od2.add_item("Desenho: letras")
	od2.add_item("Desenho: traços (riscos)")
	od2.tooltip_text = "Traços: cada partícula vira um risco fino na direção em que anda (chuva, faísca riscando, estrela cadente), em vez de letra"
	od2.select(1 if str(c.get("desenho", "letras")) == "traços" else 0)
	od2.item_selected.connect(func(k: int) -> void:
		c["desenho"] = "traços" if k == 1 else "letras"
		_mexeu()
		_painel.call_deferred())
	v.add_child(od2)
	if str(c.get("desenho", "letras")) == "traços":
		_num(v, c, "rastro", "Comprimento", 0.01, 0.3, 0.01, "O tamanho do risco: quantos segundos do caminho ele mostra (mais rápido = mais comprido).")
		_num(v, c, "grossura", "Grossura", 0.75, 6.0, 0.25, "A grossura do risco, em pixels da tela.")
	var hl := HBoxContainer.new()
	v.add_child(hl)
	var rl := CowTema.rotulo("Letras", 13)
	rl.custom_minimum_size.x = 104
	hl.add_child(rl)
	var letras := LineEdit.new()
	letras.text = str(c.get("letras", "*"))
	letras.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	letras.tooltip_text = "Da primeira (quando nasce) à última (quando some). Ex.: @#*^'."
	letras.text_changed.connect(func(t: String) -> void:
		c["letras"] = t
		_mexeu())
	hl.add_child(letras)
	_cores(v, c)
	_num(v, c, "tamanho", "Tamanho começo", 0.05, 2.0, 0.01, "Tamanho de cada letra quando nasce (em metros).")
	_num(v, c, "tamanho_fim", "Tamanho fim", 0.05, 2.0, 0.01, "Tamanho quando some.")
	_num(v, c, "brilho", "Brilho começo", 0.0, 1.0, 0.05, "")
	_num(v, c, "brilho_fim", "Brilho fim", 0.0, 1.0, 0.05, "")
	v.add_child(CowTema.secao("Movimento"))
	_vec(v, c, "velocidade", 1, "Sobe", -15.0, 15.0, 0.1, "Velocidade para cima (negativo cai).")
	_vec(v, c, "velocidade", 0, "Vento", -10.0, 10.0, 0.1, "Empurra para o lado.")
	_num(v, c, "espalhar", "Espalha", 0.0, 12.0, 0.05, "Quanto cada letra sai numa direção diferente.")
	_num(v, c, "gravidade", "Peso", -10.0, 20.0, 0.1, "Puxa para baixo com o tempo (negativo puxa para cima).")
	var hbc := HBoxContainer.new()
	var rb := CowTema.rotulo("No chão", 13)
	rb.custom_minimum_size.x = 104
	hbc.add_child(rb)
	var ob := OptionButton.new()
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.tooltip_text = "O que a letra faz quando bate no chão ou no alto de uma peça (ponte, telhado): chuva que some e respinga, faísca que quica, sangue que fica."
	for b: String in CowEfeito.BATER:
		ob.add_item(CowEfeito.NOMES_BATER[b])
	ob.select(maxi(CowEfeito.BATER.find(str(c.get("bate", "nao"))), 0))
	ob.item_selected.connect(func(x: int) -> void:
		c["bate"] = CowEfeito.BATER[x]
		_mexeu()
		_painel.call_deferred())
	hbc.add_child(ob)
	v.add_child(hbc)
	if str(c.get("bate", "nao")) != "nao":
		if str(c.get("bate", "")) == "quica":
			_num(v, c, "quique", "Quique", 0.0, 1.0, 0.05, "0 não sobe; 1 sobe tudo de novo.")
		var hr := HBoxContainer.new()
		var rr := CowTema.rotulo("Ao bater, solta", 13)
		rr.custom_minimum_size.x = 104
		hr.add_child(rr)
		var orr := OptionButton.new()
		orr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		orr.tooltip_text = "Letras de outra camada deste efeito nascem onde esta bateu (o respingo da chuva). Ponha \"Por segundo\" 0 nela."
		var nomes: Array = [""]
		orr.add_item("(nada)")
		for c2: Dictionary in _ef().get("camadas", []):
			if c2 != c:
				nomes.append(str(c2.get("nome", "")))
				orr.add_item(str(c2.get("nome", "")))
		orr.select(maxi(nomes.find(str(c.get("respingo", ""))), 0))
		orr.item_selected.connect(func(x: int) -> void:
			c["respingo"] = nomes[x]
			_mexeu()
			_painel.call_deferred())
		hr.add_child(orr)
		v.add_child(hr)
		if str(c.get("respingo", "")) != "":
			_num(v, c, "respingo_n", "Quantas", 1.0, 20.0, 1.0, "Quantas letras do respingo nascem a cada batida.")
	var mais := CowTema.dobravel("Mais")
	v.add_child(mais[0])
	var m: VBoxContainer = mais[1]
	_num(m, c, "giro", "Gira", -12.0, 12.0, 0.1, "Gira em volta do centro (voltas em radianos por segundo).")
	_num(m, c, "puxar", "Puxa ao meio", -5.0, 5.0, 0.05, "Puxa as letras para o centro (chama fina) ou empurra para fora.")
	_vec(m, c, "velocidade", 2, "Vento (fundo)", -10.0, 10.0, 0.1, "Empurra para frente ou para trás.")
	_num(m, c, "vida_var", "Vida varia", 0.0, 1.0, 0.05, "Quanto a vida de cada letra muda de uma para outra.")
	_num(m, c, "max", "No máximo", 1.0, 2500.0, 1.0, "Quantas letras desta camada podem existir juntas.")
	m.add_child(CowTema.secao("Quando"))
	_num(m, c, "inicio", "Começa (s)", 0.0, 20.0, 0.05, "Quando esta camada começa a soltar letras.")
	_num(m, c, "fim", "Para (s)", 0.0, 20.0, 0.05, "Quando para de soltar. 0 = não para.")
	_num(m, c, "subida", "Cresce em (s)", 0.0, 10.0, 0.05, "Começa fraca e chega na quantidade toda depois deste tempo.")
	var hb := HBoxContainer.new()
	v.add_child(hb)
	var bd := CowTema.botao("Duplicar camada", "")
	bd.pressed.connect(func() -> void:
		camadas.insert(i + 1, c.duplicate(true))
		_mexeu()
		_painel())
	hb.add_child(bd)
	var ba := CowTema.botao("Apagar camada", "")
	ba.pressed.connect(func() -> void:
		camadas.remove_at(i)
		_mexeu()
		_painel())
	hb.add_child(ba)


## Uma fileira de cores (da primeira à última da vida da letra): clique tira, "+" põe.
func _cores(pai: Control, c: Dictionary) -> void:
	var h := HBoxContainer.new()
	pai.add_child(h)
	var r := CowTema.rotulo("Cores", 13)
	r.custom_minimum_size.x = 104
	h.add_child(r)
	var fila := HFlowContainer.new()
	fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(fila)
	var cores: Array = c.get("cores", [7])
	for k in cores.size():
		var cor: Color = Catalogo.tinta(int(cores[k])).get("cor", Color.BLACK)
		var b := Button.new()
		b.custom_minimum_size = Vector2(24, 24)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "%s (clique tira)" % Catalogo.tinta(int(cores[k])).get("nome", "")
		var st := CowTema.caixa(cor, cor.darkened(0.4), 3, 2)
		for nm in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(nm, st)
		b.pressed.connect(func() -> void:
			if cores.size() > 1:
				cores.remove_at(k)
				_mexeu()
				_painel())
		fila.add_child(b)
	var mais := MenuButton.new()
	mais.text = "+"
	mais.tooltip_text = "Pôr mais uma cor no fim"
	for i: int in Catalogo.indices_tintas():
		mais.get_popup().add_item(Catalogo.tinta(i)["nome"], i)
	mais.get_popup().id_pressed.connect(func(i: int) -> void:
		cores.append(i)
		c["cores"] = cores
		_mexeu()
		_painel())
	fila.add_child(mais)


func _num(pai: Control, d: Dictionary, chave: String, nome: String, de: float, ate: float, passo: float, dica: String) -> void:
	_linha(pai, nome, dica, float(d.get(chave, 0.0)), de, ate, passo, func(x: float) -> void:
		d[chave] = x
		_mexeu())


func _vec(pai: Control, d: Dictionary, chave: String, eixo: int, nome: String, de: float, ate: float, passo: float, dica: String) -> void:
	var arr: Array = d.get(chave, [0.0, 0.0, 0.0])
	_linha(pai, nome, dica, float(arr[eixo]), de, ate, passo, func(x: float) -> void:
		var a2: Array = d.get(chave, [0.0, 0.0, 0.0]).duplicate()
		a2[eixo] = x
		d[chave] = a2
		_mexeu())


func _linha(pai: Control, nome: String, dica: String, valor: float, de: float, ate: float, passo: float, quando: Callable) -> void:
	var h := HBoxContainer.new()
	h.tooltip_text = dica
	pai.add_child(h)
	var r := CowTema.rotulo(nome, 13)
	r.custom_minimum_size.x = 104
	r.tooltip_text = dica
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(r)
	var s := HSlider.new()
	s.min_value = de
	s.max_value = ate
	s.step = passo
	s.allow_greater = true
	s.allow_lesser = true
	s.value = valor
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.tooltip_text = dica
	h.add_child(s)
	var e := SpinBox.new()
	e.min_value = de
	e.max_value = ate
	e.step = passo
	e.allow_greater = true
	e.allow_lesser = true
	e.value = valor
	e.custom_minimum_size.x = 74
	h.add_child(e)
	var travado := [false]
	s.value_changed.connect(func(x: float) -> void:
		if travado[0]:
			return
		travado[0] = true
		e.value = x
		travado[0] = false
		quando.call(x))
	e.value_changed.connect(func(x: float) -> void:
		if travado[0]:
			return
		travado[0] = true
		s.value = x
		travado[0] = false
		quando.call(x))


## A linha do tempo: cada camada é uma barra de quando começa a quando para.
func _desenhar_tempo() -> void:
	var ef := _ef()
	var w := _barra.size.x
	_barra.draw_rect(Rect2(Vector2.ZERO, _barra.size), CowTema.PAINEL)
	if ef.is_empty():
		return
	var camadas: Array = ef.get("camadas", [])
	var total := float(ef.get("duracao", 0.0))
	for c: Dictionary in camadas:
		total = maxf(total, float(c.get("fim", 0.0)) + float(c.get("vida", 1.0)))
		total = maxf(total, float(c.get("inicio", 0.0)) + 2.0)
	total = maxf(total, 3.0)
	var hh := minf(14.0, (_barra.size.y - 8.0) / maxf(camadas.size(), 1))
	var fonte := get_theme_default_font()
	for i in camadas.size():
		var c: Dictionary = camadas[i]
		var a := float(c.get("inicio", 0.0)) / total * w
		var fim := float(c.get("fim", 0.0))
		var b := (fim / total * w) if fim > 0.0 else w
		var y := 4.0 + i * hh
		var cor: Color = Catalogo.tinta(int((c.get("cores", [7]) as Array)[0])).get("cor", Color.WHITE)
		_barra.draw_rect(Rect2(a, y, maxf(b - a, 2.0), hh - 2.0), cor.darkened(0.3))
		_barra.draw_string(fonte, Vector2(a + 4, y + hh - 4), str(c.get("nome", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.BLACK)
	var fx: CowParticulas = vista._fx_presos.get("prev")
	if fx:
		var x := fmod(fx.t, total) / total * w
		_barra.draw_line(Vector2(x, 0), Vector2(x, _barra.size.y), CowTema.AMBAR, 2.0)
