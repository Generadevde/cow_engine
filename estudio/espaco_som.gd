class_name CowEspacoSom
extends HBoxContainer
## O espaço Som. Duas partes:
##  - Sons: síntese por camadas (ondas e ruídos, envelope, varredura de frequência, vibrato, filtro,
##    distorção), misturadas, com eco, reverberação, tom e velocidade separados, e variação a cada vez.
##  - Músicas: um sequenciador com pistas; cada pista toca um som como instrumento e pode ter o volume
##    ligado a uma propriedade (a música muda conforme o perigo sobe).
## Nada precisa de arquivo de fora; mas dá para trazer sons e músicas gravados (WAV, OGG, MP3).

signal mudou
signal recado(texto: String)

const LINHAS_NOTA := 25  ## de -12 a +12 semitons na grade da música

var area: CowArea  ## as regiões (explorador, trabalho, inspetor, painel de baixo)
var projeto: CowProjeto
var modo := "sons"  ## "sons" ou "musicas"
var som_id := ""
var musica_id := ""
var camada := 0
var pista := 0
var tam_nota := 1  ## passos de uma nota nova

var _amostras := PackedFloat32Array()
var _refazer_em := -1.0
var _tocador: AudioStreamPlayer
var _tocadores: Array[AudioStreamPlayer] = []
var _tocando_desde := -1.0
var _rng := RandomNumberGenerator.new()

var _b_modos := {}
var _lista: VBoxContainer
var _novo: OptionButton
var _baixo_esq: VBoxContainer
var _onda: Control
var _grade: Control
var _info: Label
var _dir: VBoxContainer
var _b_ouvir: Button
var _b_variar: Button


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_rng.randomize()
	_tocador = AudioStreamPlayer.new()
	add_child(_tocador)
	var esq := PanelContainer.new()
	esq.custom_minimum_size.x = 230
	add_child(esq)
	var ev := VBoxContainer.new()
	esq.add_child(ev)
	ev.add_child(CowTema.titulo("Som"))
	var hm := HBoxContainer.new()
	ev.add_child(hm)
	for m: String in ["sons", "musicas"]:
		var b := Button.new()
		b.text = "Sons" if m == "sons" else "Músicas"
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: mudar_modo(m))
		hm.add_child(b)
		_b_modos[m] = b
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ev.add_child(sc)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_lista)
	_baixo_esq = VBoxContainer.new()
	ev.add_child(_baixo_esq)

	var meio := VBoxContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(meio)
	_onda = Control.new()
	_onda.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_onda.draw.connect(_desenhar_onda)
	meio.add_child(_onda)
	_grade = Control.new()
	_grade.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grade.clip_contents = true
	_grade.draw.connect(_desenhar_grade)
	_grade.gui_input.connect(_mouse_grade)
	meio.add_child(_grade)
	var tr := HBoxContainer.new()
	meio.add_child(tr)
	_b_ouvir = CowTema.botao("▶ Ouvir", "Toca (Espaço)", CowTema.VERDE)
	_b_ouvir.custom_minimum_size.x = 110
	_b_ouvir.pressed.connect(ouvir)
	tr.add_child(_b_ouvir)
	_b_variar = CowTema.botao("▶ Com variação", "Toca como no jogo: cada vez um pouco diferente (a variação de tom e volume)")
	_b_variar.pressed.connect(func() -> void: ouvir(true))
	tr.add_child(_b_variar)
	var bp := CowTema.botao("■ Parar", "")
	bp.pressed.connect(parar)
	tr.add_child(bp)
	_info = CowTema.rotulo("", 13, CowTema.APAGADO)
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.add_child(_info)

	var sd := ScrollContainer.new()
	sd.custom_minimum_size.x = 380
	sd.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pd := PanelContainer.new()
	pd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pd.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sd.add_child(pd)
	_dir = VBoxContainer.new()
	_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pd.add_child(_dir)
	add_child(sd)
	area = CowArea.montar(self, "Som", esq, meio, sd)


func usar_projeto(p: CowProjeto) -> void:
	projeto = p
	som_id = ""
	for k: String in p.sons:
		som_id = k
		break
	musica_id = ""
	for k: String in p.musicas:
		musica_id = k
		break
	camada = 0
	pista = 0
	mudar_modo(modo)


func _som() -> Dictionary:
	return projeto.sons.get(som_id, {}) if projeto else {}


func _mus() -> Dictionary:
	return projeto.musicas.get(musica_id, {}) if projeto else {}


func mudar_modo(m: String) -> void:
	modo = m
	parar()
	for k: String in _b_modos:
		var b: Button = _b_modos[k]
		b.button_pressed = k == m
		b.add_theme_color_override("font_color", Color("1a1405") if k == m else CowTema.TEXTO)
		b.add_theme_stylebox_override("normal", CowTema.caixa(CowTema.AMBAR if k == m else CowTema.PAINEL_2, Color.TRANSPARENT, 8, 6))
	_onda.visible = m == "sons"
	_grade.visible = m == "musicas"
	_b_variar.visible = m == "sons"
	_montar_lista()
	_montar_direita()
	_refazer()


# --- lista --------------------------------------------------------------------------------------

func _montar_lista() -> void:
	for c in _lista.get_children():
		c.queue_free()
	for c in _baixo_esq.get_children():
		c.queue_free()
	var onde: Dictionary = projeto.sons if modo == "sons" else projeto.musicas
	var atual := som_id if modo == "sons" else musica_id
	var ids: Array = onde.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return str(onde[a]["nome"]).naturalnocasecmp_to(str(onde[b]["nome"])) < 0)
	if ids.is_empty():
		_lista.add_child(CowTema.explica("Nenhum som ainda." if modo == "sons" else "Nenhuma música ainda. Uma música usa sons do projeto como instrumentos."))
	for k: String in ids:
		var b := Button.new()
		b.text = str(onde[k]["nome"])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		if k == atual:
			b.add_theme_stylebox_override("normal", CowTema.caixa(CowTema.PAINEL_2, CowTema.AMBAR, 8, 6))
		b.pressed.connect(func() -> void:
			if modo == "sons":
				som_id = k
				camada = 0
			else:
				musica_id = k
				pista = 0
			parar()
			_montar_lista()
			_montar_direita()
			_refazer())
		_lista.add_child(b)
	if modo == "sons":
		_baixo_esq.add_child(CowTema.rotulo("Começar de:", 13, CowTema.APAGADO))
		_novo = OptionButton.new()
		for nome: String in CowSom.PRONTOS:
			_novo.add_item(nome)
		_novo.tooltip_text = "Um ponto de partida. Depois você muda tudo."
		_baixo_esq.add_child(_novo)
		var bn := CowTema.botao("+ Som novo", "Cria um som começando do escolhido acima")
		bn.pressed.connect(func() -> void: novo_som(CowSom.PRONTOS[_novo.selected]))
		_baixo_esq.add_child(bn)
	else:
		var bm := CowTema.botao("+ Música nova", "Uma música vazia, com uma pista")
		bm.pressed.connect(nova_musica)
		_baixo_esq.add_child(bm)
	var bt := CowTema.botao("Trazer arquivo (WAV, OGG, MP3)…", "Um som ou uma música gravados: o arquivo é copiado para a pasta do projeto (sons/)")
	bt.pressed.connect(_escolher_arquivo)
	_baixo_esq.add_child(bt)
	var hb := HBoxContainer.new()
	_baixo_esq.add_child(hb)
	var bd := CowTema.botao("Duplicar", "")
	bd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bd.pressed.connect(_duplicar)
	hb.add_child(bd)
	var ba := CowTema.botao("Apagar", "")
	ba.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ba.pressed.connect(_apagar)
	hb.add_child(ba)
	_baixo_esq.add_child(CowTema.explica("No jogo: caixinhas \"Tocar som\", \"Tocar nota\", \"Prender som\", \"Tocar música\", \"Volume da pista\"; a propriedade \"som\" de um modelo; marcas de animação e botões de tela com som."))


## Trazer um arquivo de som: escolher, copiar para a pasta do projeto e criar o som (ou a música).
func _escolher_arquivo() -> void:
	if projeto.pasta == "":
		recado.emit("Salve o projeto antes: o arquivo vai para a pasta dele (sons/).")
		return
	var fd := FileDialog.new()
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.filters = PackedStringArray(["*.wav, *.ogg, *.mp3 ; Sons (WAV, OGG, MP3)"])
	fd.title = "Trazer um som" if modo == "sons" else "Trazer uma música"
	fd.use_native_dialog = true
	add_child(fd)
	fd.file_selected.connect(func(c: String) -> void:
		trazer_arquivo(c)
		fd.queue_free())
	fd.canceled.connect(fd.queue_free)
	fd.popup_centered_ratio(0.6)


func trazer_arquivo(caminho: String) -> void:
	var som := CowSom.trazer(projeto, caminho)
	if som.has("erro"):
		recado.emit(str(som["erro"]))
		return
	if modo == "sons":
		projeto.sons[som["id"]] = som
		som_id = som["id"]
	else:
		var id := CowProjeto.id_de(str(som["nome"]), projeto.musicas)
		projeto.musicas[id] = {"id": id, "nome": som["nome"], "arquivo": som["arquivo"], "volume": 0.8, "repetir": true, "duracao": som.get("duracao", 0.0)}
		musica_id = id
	mudar_modo(modo)
	mudou.emit()
	recado.emit("\"%s\" trazido (%.1f s)." % [som["nome"], float(som.get("duracao", 0.0))])


func escolher(cat: String, id: String) -> void:
	if cat == "sons":
		som_id = id
		camada = 0
		if modo != "sons":
			mudar_modo("sons")
			return
	else:
		musica_id = id
		pista = 0
		if modo != "musicas":
			mudar_modo("musicas")
			return
	parar()
	_montar_lista()
	_montar_direita()
	_refazer()


func elemento_atual() -> String:
	if projeto == null:
		return ""
	var d: Dictionary = projeto.sons if modo == "sons" else projeto.musicas
	var k := som_id if modo == "sons" else musica_id
	return str(d[k].get("nome", k)) if d.has(k) else ""


func novo_som(pronto: String) -> void:
	var base := pronto if pronto != "Vazio" else "Som"
	var nome := base
	var n := 2
	while projeto.sons.values().any(func(s: Dictionary) -> bool: return s.get("nome") == nome):
		nome = "%s %d" % [base, n]
		n += 1
	var id := CowProjeto.id_de(nome, projeto.sons)
	projeto.sons[id] = CowSom.novo(id, nome, pronto)
	som_id = id
	camada = 0
	mudar_modo("sons")
	mudou.emit()


func nova_musica() -> void:
	var nome := "Música"
	var n := 2
	while projeto.musicas.values().any(func(s: Dictionary) -> bool: return s.get("nome") == nome):
		nome = "Música %d" % n
		n += 1
	var id := CowProjeto.id_de(nome, projeto.musicas)
	var m := CowMusica.nova(id, nome)
	# projeto sem nenhum som: a música já nasce com os instrumentos prontos (senão a pista fica muda)
	if projeto.sons.is_empty():
		CowSom.por_instrumentos(projeto)
	var primeiro := ""
	if not CowSom.achar(projeto.sons, "Piano").is_empty():
		primeiro = "Piano"
	for k: String in projeto.sons:
		if primeiro != "":
			break
		primeiro = str(projeto.sons[k]["nome"])
	(m["pistas"] as Array).append(CowMusica.pista("Pista 1", primeiro))
	projeto.musicas[id] = m
	musica_id = id
	pista = 0
	mudar_modo("musicas")
	mudou.emit()


func _duplicar() -> void:
	var onde: Dictionary = projeto.sons if modo == "sons" else projeto.musicas
	var atual := som_id if modo == "sons" else musica_id
	if not onde.has(atual):
		return
	var c: Dictionary = (onde[atual] as Dictionary).duplicate(true)
	c["nome"] = "%s (cópia)" % c["nome"]
	c["id"] = CowProjeto.id_de(str(c["nome"]), onde)
	onde[c["id"]] = c
	if modo == "sons":
		som_id = c["id"]
	else:
		musica_id = c["id"]
	mudar_modo(modo)
	mudou.emit()


func _apagar() -> void:
	var onde: Dictionary = projeto.sons if modo == "sons" else projeto.musicas
	var atual := som_id if modo == "sons" else musica_id
	onde.erase(atual)
	var prox := ""
	for k: String in onde:
		prox = k
		break
	if modo == "sons":
		som_id = prox
	else:
		musica_id = prox
	mudar_modo(modo)
	mudou.emit()


# --- painel da direita ------------------------------------------------------------------------

func _montar_direita() -> void:
	for c in _dir.get_children():
		c.queue_free()
	if modo == "sons":
		_dir_som()
	else:
		_dir_musica()
	# o que vale para todos os sons do jogo
	_dir.add_child(CowTema.secao("Som no jogo (todos os sons)", false))
	var ca := CheckBox.new()
	ca.text = "Som abafado atrás de paredes"
	ca.tooltip_text = "No jogo, com uma parede (ou outra coisa sólida) entre quem a câmera segue e o som, ele sai abafado e mais baixo"
	ca.button_pressed = bool(projeto.som_opcoes.get("abafar", true))
	ca.toggled.connect(func(on: bool) -> void:
		projeto.som_opcoes["abafar"] = on
		mudou.emit())
	_dir.add_child(ca)
	var cal := CheckBox.new()
	cal.text = "Som sente a altura e os andares"
	cal.tooltip_text = "No jogo, um som bem mais alto ou mais baixo que quem a câmera segue sai mais baixo (cai pela metade a cada %d m de diferença), e cada piso no meio (andar de cima, ponte, teto de caverna) abafa mais" % int(CowSomJogo.METADE_ALTURA)
	cal.button_pressed = bool(projeto.som_opcoes.get("altura", true))
	cal.toggled.connect(func(on: bool) -> void:
		projeto.som_opcoes["altura"] = on
		mudou.emit())
	_dir.add_child(cal)


func _dir_som() -> void:
	var s := _som()
	if s.is_empty():
		_dir.add_child(CowTema.titulo("Sons"))
		_dir.add_child(CowTema.explica("Um som é feito de camadas: ondas (seno, quadrada, serra...) e ruídos, cada uma com o seu envelope (como ela nasce e some), filtro e varredura de frequência. Crie um à esquerda, começando de um dos prontos ou do zero, ou traga um arquivo gravado."))
		return
	if CowSom.e_arquivo(s):
		_dir_gravado(s, true)
		return
	if not s.has("eco"):
		s["eco"] = {"atraso": 0.25, "retorno": 0.0, "mistura": 0.0}
	if not s.has("reverb"):
		s["reverb"] = {"tamanho": 0.5, "mistura": 0.0}
	_dir.add_child(CowTema.titulo("Som"))
	var hn := HBoxContainer.new()
	_dir.add_child(hn)
	hn.add_child(CowTema.rotulo("Nome", 13))
	var ln := LineEdit.new()
	ln.text = str(s["nome"])
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ln.text_changed.connect(func(x: String) -> void:
		if x.strip_edges() != "":
			s["nome"] = x.strip_edges()
			mudou.emit())
	ln.focus_exited.connect(_montar_lista)
	hn.add_child(ln)
	_num(_dir, s, "duracao", "Duração (s)", "Quanto tempo o som dura (sem contar o eco)", 0.02, 8.0, 0.01)
	_num(_dir, s, "volume", "Volume", "", 0.0, 1.0, 0.01)
	_num(_dir, s, "tom", "Tom (semitons)", "Muda a altura sem mudar a duração: +12 = uma oitava acima", -36.0, 36.0, 0.5)
	_num(_dir, s, "velocidade", "Velocidade", "Muda a duração sem mudar a altura: 2 = duas vezes mais rápido", 0.25, 4.0, 0.05)
	var cr := CheckBox.new()
	cr.text = "Repetir (ambiente, motor, música de fundo)"
	cr.button_pressed = bool(s.get("repetir", false))
	cr.tooltip_text = "O som dá a volta sem emenda e fica tocando. Bom para sons presos em coisas e ambientes."
	cr.toggled.connect(func(on: bool) -> void:
		s["repetir"] = on
		_mexeu())
	_dir.add_child(cr)
	var av: Array = CowTema.dobravel("Variação, eco e reverberação")
	_dir.add_child(av[0])
	var d: VBoxContainer = av[1]
	if not s.has("variacao"):
		s["variacao"] = {"tom": 0.0, "volume": 0.0}
	_num(d, s["variacao"], "tom", "Variar tom", "Cada vez que toca, sorteia um tom até tantos semitons para cima ou para baixo (passos e golpes não ficam repetitivos)", 0.0, 12.0, 0.25, false)
	_num(d, s["variacao"], "volume", "Variar volume", "Cada vez, sorteia o volume até esta fração para mais ou para menos", 0.0, 1.0, 0.05, false)
	_num(d, s["eco"], "mistura", "Eco", "Quanto do eco se ouve (0 = sem eco)", 0.0, 1.0, 0.05)
	_num(d, s["eco"], "atraso", "Atraso do eco (s)", "", 0.02, 1.0, 0.01)
	_num(d, s["eco"], "retorno", "Repetições do eco", "Quanto cada eco volta (perto de 1 = repete muito)", 0.0, 0.95, 0.05)
	_num(d, s["reverb"], "mistura", "Reverberação", "O som numa sala, caverna ou salão (0 = sem)", 0.0, 1.0, 0.05)
	_num(d, s["reverb"], "tamanho", "Tamanho do lugar", "", 0.0, 1.0, 0.05)
	_dir.add_child(HSeparator.new())
	_dir.add_child(CowTema.titulo("Camadas"))
	var cs: Array = s["camadas"]
	for i in cs.size():
		var c: Dictionary = cs[i]
		var b := Button.new()
		b.text = "%d. %s %s" % [i + 1, c.get("onda", "seno"), (CowSom.nota(float(c.get("freq", 0.0))) if not str(c.get("onda", "")).begins_with("ruído") or str(c.get("onda", "")) == "ruído com tom" else "")]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		if i == camada:
			b.add_theme_stylebox_override("normal", CowTema.caixa(CowTema.PAINEL_2, CowTema.AMBAR, 8, 4))
		b.pressed.connect(func() -> void:
			camada = i
			_montar_direita()
			_onda.queue_redraw())
		_dir.add_child(b)
	var hc := HBoxContainer.new()
	_dir.add_child(hc)
	var bc := CowTema.botao("+ Camada", "Mais uma onda ou ruído misturado")
	bc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bc.pressed.connect(func() -> void:
		var nc := CowSom.camada("seno", 440.0)
		nc["duracao"] = float(s["duracao"])
		cs.append(nc)
		camada = cs.size() - 1
		_montar_direita()
		_mexeu())
	hc.add_child(bc)
	if not cs.is_empty():
		var bx := CowTema.botao("Tirar camada", "")
		bx.pressed.connect(func() -> void:
			cs.remove_at(clampi(camada, 0, cs.size() - 1))
			camada = maxi(camada - 1, 0)
			_montar_direita()
			_mexeu())
		hc.add_child(bx)
	if cs.is_empty():
		return
	camada = clampi(camada, 0, cs.size() - 1)
	var c2: Dictionary = cs[camada]
	_dir.add_child(HSeparator.new())
	_dir.add_child(CowTema.titulo("Camada %d" % (camada + 1)))
	var ho := HBoxContainer.new()
	_dir.add_child(ho)
	ho.add_child(CowTema.rotulo("Onda", 13))
	var oo := OptionButton.new()
	oo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for o: String in CowSom.ONDAS:
		oo.add_item(o)
		if o == str(c2.get("onda", "seno")):
			oo.select(oo.item_count - 1)
	oo.tooltip_text = "Seno: puro, suave. Quadrada e pulso: de videogame. Serra: áspera, metálica. Triângulo: macia. Ruído: chiado (vento, explosão, passos). Ruído grave: estrondo. Ruído com tom: ronco, motor."
	oo.item_selected.connect(func(i: int) -> void:
		c2["onda"] = CowSom.ONDAS[i]
		_mexeu()
		_montar_direita())
	ho.add_child(oo)
	var e_ruido := str(c2.get("onda", "")) == "ruído" or str(c2.get("onda", "")) == "ruído grave"
	if not e_ruido:
		_num(_dir, c2, "freq", "Frequência (Hz)", "Mais alto = mais agudo. 440 = Lá. Abaixo de 100: grave, rugido.", 20.0, 4000.0, 1.0)
		_num(_dir, c2, "freq_fim", "Frequência no fim", "Diferente da do começo: o som sobe ou desce (laser, queda, magia subindo)", 20.0, 4000.0, 1.0)
		var vb: Dictionary = c2.get("vibrato", {"freq": 5.0, "quanto": 0.0})
		c2["vibrato"] = vb
		_num(_dir, vb, "quanto", "Vibrato (semitons)", "O tom tremendo (voz de criatura, magia)", 0.0, 6.0, 0.1)
		_num(_dir, vb, "freq", "Rapidez do vibrato", "Vezes por segundo", 0.1, 40.0, 0.1)
		if str(c2.get("onda", "")) == "pulso":
			_num(_dir, c2, "largura", "Largura do pulso", "", 0.02, 0.98, 0.01)
	_num(_dir, c2, "volume", "Volume", "", 0.0, 1.5, 0.01)
	_num(_dir, c2, "inicio", "Começa em (s)", "", 0.0, 8.0, 0.01)
	_num(_dir, c2, "duracao", "Dura (s)", "", 0.01, 8.0, 0.01)
	var ae: Array = CowTema.dobravel("Envelope (como nasce e some)", true)
	_dir.add_child(ae[0])
	var de: VBoxContainer = ae[1]
	var env: Dictionary = c2["envelope"]
	_num(de, env, "ataque", "Ataque (s)", "Quanto leva para chegar no máximo (0 = de uma vez, como uma batida)", 0.0, 3.0, 0.001)
	_num(de, env, "decaimento", "Queda (s)", "Quanto leva do máximo até o nível de sustentação", 0.0, 3.0, 0.001)
	_num(de, env, "sustentacao", "Sustentação", "O nível em que o som fica (0 a 1)", 0.0, 1.0, 0.01)
	_num(de, env, "soltura", "Soltura (s)", "Quanto leva para sumir no fim", 0.0, 3.0, 0.001)
	var af: Array = CowTema.dobravel("Filtro e distorção")
	_dir.add_child(af[0])
	var df: VBoxContainer = af[1]
	var fil: Dictionary = c2["filtro"]
	var hf := HBoxContainer.new()
	df.add_child(hf)
	hf.add_child(CowTema.rotulo("Filtro", 13))
	var of := OptionButton.new()
	of.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for f: String in CowSom.FILTROS:
		of.add_item(f)
		if f == str(fil.get("tipo", "nenhum")):
			of.select(of.item_count - 1)
	of.tooltip_text = "Passa-baixa: abafa (longe, atrás da parede). Passa-alta: fino (rádio, chiado). Passa-faixa: só um pedaço (vento, sino)."
	of.item_selected.connect(func(i: int) -> void:
		fil["tipo"] = CowSom.FILTROS[i]
		_mexeu()
		_montar_direita())
	hf.add_child(of)
	if str(fil.get("tipo", "nenhum")) != "nenhum":
		_num(df, fil, "corte", "Corte (Hz)", "", 20.0, 8000.0, 1.0)
		_num(df, fil, "corte_fim", "Corte no fim", "O filtro abre ou fecha durante o som (explosão que vai abafando)", 20.0, 8000.0, 1.0)
		_num(df, fil, "ressonancia", "Ressonância", "Realça o som perto do corte (assobio)", 0.0, 1.0, 0.01)
	_num(df, c2, "distorcao", "Distorção", "Deixa o som sujo e forte (rugido, motor, guitarra)", 0.0, 1.0, 0.01)


## Uma linha com barra e número presa a d[chave]; mexer refaz o som.
## Um som ou uma música gravados: nome, o arquivo, volume, tom, repetir, variação.
func _dir_gravado(s: Dictionary, e_som: bool) -> void:
	_dir.add_child(CowTema.titulo("Som gravado" if e_som else "Música gravada"))
	var hn := HBoxContainer.new()
	_dir.add_child(hn)
	hn.add_child(CowTema.rotulo("Nome", 13))
	var ln := LineEdit.new()
	ln.text = str(s["nome"])
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ln.text_changed.connect(func(x: String) -> void:
		if x.strip_edges() != "":
			s["nome"] = x.strip_edges()
			mudou.emit())
	ln.focus_exited.connect(_montar_lista)
	hn.add_child(ln)
	var st := CowSom.arquivo_stream(s)
	var ok := st != null
	_dir.add_child(CowTema.explica("Arquivo: %s%s" % [str(s["arquivo"]).get_file(), " · %.1f s" % st.get_length() if ok else " · não abriu (o arquivo sumiu da pasta sons/?)"]))
	_num(_dir, s, "volume", "Volume", "", 0.0, 1.0, 0.01)
	if e_som:
		_num(_dir, s, "tom", "Tom (semitons)", "Num som gravado o tom muda a rapidez junto (como uma fita): +12 = uma oitava acima e duas vezes mais rápido", -24.0, 24.0, 0.5)
		if not s.has("variacao"):
			s["variacao"] = {"tom": 0.0, "volume": 0.0}
		_num(_dir, s["variacao"], "tom", "Variação de tom", "A cada vez que toca, o tom muda até tantos semitons para cima ou para baixo (passos que não soam iguais)", 0.0, 6.0, 0.1)
		_num(_dir, s["variacao"], "volume", "Variação de volume", "", 0.0, 0.8, 0.01)
	var cr := CheckBox.new()
	cr.text = "Repete (em laço)"
	cr.button_pressed = bool(s.get("repetir", not e_som))
	cr.toggled.connect(func(on: bool) -> void:
		s["repetir"] = on
		_mexeu())
	_dir.add_child(cr)
	if e_som:
		var ext := str(s["arquivo"]).get_extension().to_lower()
		_dir.add_child(CowTema.explica("Serve em tudo o que toca som. Como instrumento numa música, só WAV (as notas precisam das amostras)." + ("" if ext == "wav" else " Este é %s: num instrumento ele fica mudo." % ext.to_upper())))
	else:
		_dir.add_child(CowTema.explica("Uma música gravada toca o arquivo inteiro. \"Volume da pista\" com a pista \"Arquivo\" muda o volume dela no jogo."))


func _num(pai: Control, d: Dictionary, chave: String, nome: String, dica: String, de: float, ate: float, passo: float, refaz := true) -> void:
	var h := HBoxContainer.new()
	h.tooltip_text = dica
	pai.add_child(h)
	var r := CowTema.rotulo(nome, 13)
	r.custom_minimum_size.x = 132
	r.tooltip_text = dica
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(r)
	var sl := HSlider.new()
	sl.min_value = de
	sl.max_value = ate
	sl.step = passo
	sl.allow_greater = true
	sl.allow_lesser = true
	sl.value = float(d.get(chave, de))
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(sl)
	var sp := SpinBox.new()
	sp.min_value = de
	sp.max_value = ate
	sp.step = passo
	sp.allow_greater = true
	sp.allow_lesser = true
	sp.value = sl.value
	sp.custom_minimum_size.x = 80
	h.add_child(sp)
	var trava := [false]
	var muda := func(x: float) -> void:
		d[chave] = x
		if refaz:
			_mexeu()
		else:
			mudou.emit()
	sl.value_changed.connect(func(x: float) -> void:
		if trava[0]:
			return
		trava[0] = true
		sp.value = x
		trava[0] = false
		muda.call(x))
	sp.value_changed.connect(func(x: float) -> void:
		if trava[0]:
			return
		trava[0] = true
		sl.value = x
		trava[0] = false
		muda.call(x))


func _dir_musica() -> void:
	var m := _mus()
	if m.is_empty():
		_dir.add_child(CowTema.titulo("Músicas"))
		_dir.add_child(CowTema.explica("Uma música tem pistas. Cada pista toca um som do projeto como instrumento, nas notas que você marca na grade. Uma pista pode ter o volume ligado a uma propriedade: a música muda sozinha conforme o jogo (perigo, vida, noite). Também dá para trazer uma música gravada."))
		return
	if CowSom.e_arquivo(m):
		_dir_gravado(m, false)
		return
	_dir.add_child(CowTema.titulo("Música"))
	var hn := HBoxContainer.new()
	_dir.add_child(hn)
	hn.add_child(CowTema.rotulo("Nome", 13))
	var ln := LineEdit.new()
	ln.text = str(m["nome"])
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ln.text_changed.connect(func(x: String) -> void:
		if x.strip_edges() != "":
			m["nome"] = x.strip_edges()
			mudou.emit())
	ln.focus_exited.connect(_montar_lista)
	hn.add_child(ln)
	_num(_dir, m, "tempo", "Batidas por minuto", "", 30.0, 240.0, 1.0)
	_num(_dir, m, "compassos", "Compassos", "Quantos compassos a música tem (depois repete)", 1.0, 16.0, 1.0)
	_num(_dir, m, "batidas", "Batidas por compasso", "", 2.0, 8.0, 1.0)
	_num(_dir, m, "passos", "Passos por batida", "4 = semicolcheias", 1.0, 8.0, 1.0)
	_dir.add_child(HSeparator.new())
	_dir.add_child(CowTema.titulo("Pistas"))
	var ps: Array = m["pistas"]
	for i in ps.size():
		var p: Dictionary = ps[i]
		var b := Button.new()
		b.text = "%s  (%s)" % [p.get("nome", ""), p.get("som", "")]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		if i == pista:
			b.add_theme_stylebox_override("normal", CowTema.caixa(CowTema.PAINEL_2, CowTema.AMBAR, 8, 4))
		b.pressed.connect(func() -> void:
			pista = i
			_montar_direita()
			_grade.queue_redraw())
		_dir.add_child(b)
	var hp := HBoxContainer.new()
	_dir.add_child(hp)
	var bp := CowTema.botao("+ Pista", "Outro instrumento tocando junto")
	bp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bp.pressed.connect(func() -> void:
		var som0 := ""
		for k: String in projeto.sons:
			som0 = str(projeto.sons[k]["nome"])
			break
		ps.append(CowMusica.pista("Pista %d" % (ps.size() + 1), som0))
		pista = ps.size() - 1
		_montar_direita()
		_mexeu())
	hp.add_child(bp)
	if not ps.is_empty():
		var bx := CowTema.botao("Tirar pista", "")
		bx.pressed.connect(func() -> void:
			ps.remove_at(clampi(pista, 0, ps.size() - 1))
			pista = maxi(pista - 1, 0)
			_montar_direita()
			_mexeu())
		hp.add_child(bx)
	if ps.is_empty():
		return
	pista = clampi(pista, 0, ps.size() - 1)
	var p2: Dictionary = ps[pista]
	_dir.add_child(HSeparator.new())
	var hpn := HBoxContainer.new()
	_dir.add_child(hpn)
	hpn.add_child(CowTema.rotulo("Pista", 13))
	var lp := LineEdit.new()
	lp.text = str(p2.get("nome", ""))
	lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lp.text_changed.connect(func(x: String) -> void:
		p2["nome"] = x
		mudou.emit())
	hpn.add_child(lp)
	if projeto.sons.is_empty():
		_dir.add_child(CowTema.explica("O instrumento de uma pista é um som do projeto, e ainda não há nenhum. Ponha os prontos (piano, baixo, flauta, corda, sino, bumbo, caixa e chimbal) ou faça um em Sons."))
	var bi := CowTema.botao("Pôr instrumentos prontos", "Cria os sons Piano, Baixo, Flauta, Corda, Sino, Bumbo, Caixa e Chimbal (os que faltam). Você muda cada um em Sons.")
	bi.pressed.connect(func() -> void:
		var nn := CowSom.por_instrumentos(projeto)
		if str(p2.get("som", "")) == "" or CowSom.achar(projeto.sons, str(p2.get("som", ""))).is_empty():
			p2["som"] = "Piano"
		_montar_lista()
		_montar_direita()
		_mexeu()
		mudou.emit()
		recado.emit("%d instrumentos novos: escolha em Instrumento." % nn if nn > 0 else "Os instrumentos prontos já estão no projeto."))
	_dir.add_child(bi)
	var hs := HBoxContainer.new()
	_dir.add_child(hs)
	hs.add_child(CowTema.rotulo("Instrumento", 13))
	var os := OptionButton.new()
	os.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	os.tooltip_text = "Um som do projeto. A nota muda o tom dele (o meio da grade é o tom do próprio som)."
	for k: String in projeto.sons:
		os.add_item(str(projeto.sons[k]["nome"]))
		if str(projeto.sons[k]["nome"]) == str(p2.get("som", "")):
			os.select(os.item_count - 1)
	os.item_selected.connect(func(i: int) -> void:
		p2["som"] = os.get_item_text(i)
		_mexeu()
		_montar_direita())
	hs.add_child(os)
	_num(_dir, p2, "volume", "Volume da pista", "", 0.0, 1.5, 0.01)
	var al: Array = CowTema.dobravel("Volume ligado a uma propriedade (trilha dinâmica)", not str(p2.get("liga", {}).get("propriedade", "")).is_empty())
	_dir.add_child(al[0])
	var dl: VBoxContainer = al[1]
	dl.add_child(CowTema.explica("Ex.: uma pista de tambores ligada a \"perigo\" de 20 a 80: calada sem perigo, cheia no perigo alto. Com várias pistas assim, a música muda conforme o jogo."))
	var liga: Dictionary = p2.get("liga", {"quem": "jogador", "propriedade": "", "de": 0.0, "ate": 100.0})
	p2["liga"] = liga
	var hq := HBoxContainer.new()
	dl.add_child(hq)
	hq.add_child(CowTema.rotulo("De quem", 13))
	var oq := OptionButton.new()
	oq.add_item("o jogador")
	oq.add_item("o mundo")
	oq.select(1 if str(liga.get("quem", "jogador")) == "mundo" else 0)
	oq.item_selected.connect(func(i: int) -> void:
		liga["quem"] = "mundo" if i == 1 else "jogador"
		mudou.emit())
	hq.add_child(oq)
	var hpr := HBoxContainer.new()
	dl.add_child(hpr)
	hpr.add_child(CowTema.rotulo("Propriedade", 13))
	var lpr := LineEdit.new()
	lpr.text = str(liga.get("propriedade", ""))
	lpr.placeholder_text = "(nenhuma: sempre cheia)"
	lpr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lpr.text_changed.connect(func(x: String) -> void:
		liga["propriedade"] = x.strip_edges()
		mudou.emit())
	hpr.add_child(lpr)
	_num(dl, liga, "de", "Calada em", "Com a propriedade aqui (ou menos), a pista não toca", -1000.0, 1000.0, 1.0, false)
	_num(dl, liga, "ate", "Cheia em", "Com a propriedade aqui (ou mais), a pista toca no volume todo", -1000.0, 1000.0, 1.0, false)
	_dir.add_child(HSeparator.new())
	_dir.add_child(CowTema.explica("Na grade: clique para pôr ou tirar uma nota; botão direito tira. O meio é o tom do próprio som; cada linha é um semitom."))
	var ht := HBoxContainer.new()
	_dir.add_child(ht)
	ht.add_child(CowTema.rotulo("Notas novas duram", 13))
	var st := SpinBox.new()
	st.min_value = 1
	st.max_value = 32
	st.value = tam_nota
	st.suffix = "passos"
	st.custom_minimum_size.x = 120
	st.value_changed.connect(func(x: float) -> void: tam_nota = int(x))
	ht.add_child(st)


func _mexeu() -> void:
	_refazer_em = Time.get_ticks_msec() / 1000.0 + 0.15
	_grade.queue_redraw()
	mudou.emit()


func _refazer() -> void:
	_refazer_em = Time.get_ticks_msec() / 1000.0


func _process(_d: float) -> void:
	if not is_visible_in_tree() or projeto == null:
		return
	if _refazer_em > 0.0 and Time.get_ticks_msec() / 1000.0 >= _refazer_em:
		_refazer_em = -1.0
		if modo == "sons" and CowSom.e_arquivo(_som()):
			_amostras = CowSom.amostras(_som())
			var sa := CowSom.arquivo_stream(_som())
			_info.text = ("gravado · %.2f s" % sa.get_length() if sa else "gravado · o arquivo não abriu") + ("  · repete" if bool(_som().get("repetir", false)) else "")
		elif modo == "sons" and not _som().is_empty():
			var t0 := Time.get_ticks_msec()
			_amostras = CowSom.amostras(_som())
			var s := _som()
			_info.text = "%.2f s · pico %.0f%% · feito em %d ms" % [_amostras.size() / float(CowSom.TAXA), _pico() * 100.0, Time.get_ticks_msec() - t0] + ("  · repete" if bool(s.get("repetir", false)) else "")
		elif modo == "sons":
			_amostras = PackedFloat32Array()
			_info.text = ""
		else:
			var m := _mus()
			if CowSom.e_arquivo(m):
				var stm := CowSom.arquivo_stream(m)
				_info.text = "gravada · %.1f s" % stm.get_length() if stm else "gravada · o arquivo não abriu"
			else:
				_info.text = "%.1f s · %d pistas" % [CowMusica.duracao(m), (m.get("pistas", []) as Array).size()] if not m.is_empty() else ""
		_onda.queue_redraw()
	if _tocando_desde >= 0.0:
		_onda.queue_redraw()
		_grade.queue_redraw()
		if not _tocador.playing and _tocadores.all(func(p: AudioStreamPlayer) -> bool: return not p.playing):
			_tocando_desde = -1.0


func _pico() -> float:
	var p := 0.0
	for x in _amostras:
		p = maxf(p, absf(x))
	return p


func ouvir(com_variacao := false) -> void:
	parar()
	if modo == "sons":
		var s := _som()
		if s.is_empty():
			return
		var gravado := CowSom.e_arquivo(s)
		_tocador.stream = CowSom.arquivo_stream(s) if gravado else CowSom.para_stream(_amostras if not _amostras.is_empty() else CowSom.amostras(s), bool(s.get("repetir", false)))
		var v: Dictionary = s.get("variacao", {})
		_tocador.pitch_scale = pow(2.0, ((_rng.randf_range(-1.0, 1.0) * float(v.get("tom", 0.0))) if com_variacao else 0.0) / 12.0 + (float(s.get("tom", 0.0)) / 12.0 if gravado else 0.0))
		_tocador.volume_db = linear_to_db(maxf(1.0 + _rng.randf_range(-1.0, 1.0) * float(v.get("volume", 0.0)), 0.01)) if com_variacao else 0.0
		_tocador.play()
	else:
		var m := _mus()
		if m.is_empty():
			return
		for st: AudioStream in CowMusica.streams(projeto.sons, m):
			var pl := AudioStreamPlayer.new()
			pl.stream = st
			if CowSom.e_arquivo(m):
				pl.volume_db = linear_to_db(maxf(float(m.get("volume", 0.8)), 0.0001))
			add_child(pl)
			_tocadores.append(pl)
		for pl in _tocadores:
			pl.play()
	_tocando_desde = Time.get_ticks_msec() / 1000.0


func parar() -> void:
	if _tocador:
		_tocador.stop()
	for pl in _tocadores:
		pl.stop()
		pl.queue_free()
	_tocadores.clear()
	_tocando_desde = -1.0


func _unhandled_key_input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not (e is InputEventKey) or not e.pressed:
		return
	var foco := get_viewport().gui_get_focus_owner()
	if foco is LineEdit or foco is SpinBox:
		return
	if (e as InputEventKey).keycode == KEY_SPACE:
		if _tocando_desde >= 0.0:
			parar()
		else:
			ouvir()
		get_viewport().set_input_as_handled()


# --- desenho ------------------------------------------------------------------------------------

func _desenhar_onda() -> void:
	var w := _onda.size.x
	var h := _onda.size.y
	_onda.draw_rect(Rect2(Vector2.ZERO, _onda.size), CowTema.PAINEL)
	var fonte := get_theme_default_font()
	if _amostras.is_empty():
		var sg := _som()
		_onda.draw_string(fonte, Vector2(20, 40), "Som gravado (%s): o desenho da onda só aparece em WAV. Espaço ouve." % str(sg["arquivo"]).get_file() if CowSom.e_arquivo(sg) else "Crie um som à esquerda.", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, CowTema.APAGADO)
		return
	var meio := h * 0.5
	_onda.draw_line(Vector2(0, meio), Vector2(w, meio), CowTema.BORDA, 1.0)
	var n := _amostras.size()
	var dur := n / float(CowSom.TAXA)
	# régua de tempo
	var passo := 0.1 if dur <= 1.5 else (0.25 if dur <= 4.0 else 0.5)
	var t := 0.0
	while t <= dur + 0.0001:
		var x := t / dur * w
		_onda.draw_line(Vector2(x, h - 14), Vector2(x, h), CowTema.BORDA_FORTE, 1.0)
		_onda.draw_string(fonte, Vector2(x + 3, h - 3), str(snappedf(t, 0.01)) + " s", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, CowTema.APAGADO)
		t += passo
	# a onda: o máximo e o mínimo de cada coluna de pixels
	var col := maxi(int(w), 1)
	var pts_cima := PackedVector2Array()
	var pts_baixo := PackedVector2Array()
	for i in col:
		var a := int(float(i) / col * n)
		var b := mini(int(float(i + 1) / col * n), n)
		var mx := 0.0
		var mn := 0.0
		for k in range(a, maxi(b, a + 1)):
			if k < n:
				mx = maxf(mx, _amostras[k])
				mn = minf(mn, _amostras[k])
		pts_cima.append(Vector2(i, meio - mx * (meio - 20)))
		pts_baixo.append(Vector2(i, meio - mn * (meio - 20)))
	for i in col:
		_onda.draw_line(pts_cima[i], pts_baixo[i], Color(CowTema.VERDE, 0.75), 1.0)
	# envelope da camada escolhida, por cima
	var s := _som()
	var cs: Array = s.get("camadas", [])
	if camada < cs.size():
		var c: Dictionary = cs[camada]
		var vel := maxf(float(s.get("velocidade", 1.0)), 0.05)
		var ini := float(c.get("inicio", 0.0)) / vel
		var du := float(c.get("duracao", 1.0)) / vel
		var env: Dictionary = c.get("envelope", {})
		var at := float(env.get("ataque", 0.01)) / vel
		var de := float(env.get("decaimento", 0.1)) / vel
		var su := float(env.get("sustentacao", 0.7))
		var so := float(env.get("soltura", 0.2)) / vel
		var alto := meio - 20.0
		var k := w / dur
		var pts := PackedVector2Array([Vector2(ini * k, meio), Vector2((ini + at) * k, meio - alto), Vector2((ini + at + de) * k, meio - alto * su), Vector2((ini + du - so) * k, meio - alto * su), Vector2((ini + du) * k, meio)])
		_onda.draw_polyline(pts, CowTema.AMBAR, 2.0)
		_onda.draw_string(fonte, Vector2(ini * k + 4, 18), "envelope da camada %d" % (camada + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, CowTema.AMBAR)
	if _tocando_desde >= 0.0:
		var tp := (Time.get_ticks_msec() / 1000.0 - _tocando_desde) * _tocador.pitch_scale
		if bool(s.get("repetir", false)):
			tp = fmod(tp, dur)
		_onda.draw_line(Vector2(tp / dur * w, 0), Vector2(tp / dur * w, h), CowTema.AMBAR, 2.0)


## A grade de notas da pista escolhida (passos na horizontal, semitons na vertical).
func _geo_grade() -> Dictionary:
	var m := _mus()
	var n := CowMusica.total_passos(m) if not m.is_empty() else 16
	var esq := 64.0
	var cw := (_grade.size.x - esq - 8.0) / float(n)
	var ch := (_grade.size.y - 24.0) / float(LINHAS_NOTA)
	return {"n": n, "esq": esq, "cw": cw, "ch": ch, "topo": 20.0}


func _desenhar_grade() -> void:
	_grade.draw_rect(Rect2(Vector2.ZERO, _grade.size), CowTema.PAINEL)
	var m := _mus()
	var fonte := get_theme_default_font()
	if m.is_empty():
		_grade.draw_string(fonte, Vector2(20, 40), "Crie uma música à esquerda.", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, CowTema.APAGADO)
		return
	if CowSom.e_arquivo(m):
		_grade.draw_string(fonte, Vector2(20, 40), "Música gravada (%s): toca o arquivo inteiro. Espaço ouve." % str(m["arquivo"]).get_file(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, CowTema.APAGADO)
		return
	var g := _geo_grade()
	var n: int = g["n"]
	var esq: float = g["esq"]
	var cw: float = g["cw"]
	var ch: float = g["ch"]
	var topo: float = g["topo"]
	var por_batida := int(m.get("passos", 4))
	var por_compasso := por_batida * int(m.get("batidas", 4))
	var ps: Array = m.get("pistas", [])
	var som := CowSom.achar(projeto.sons, str(ps[pista].get("som", ""))) if pista < ps.size() else {}
	var base_f := 0.0
	for c: Dictionary in som.get("camadas", []):
		if not str(c.get("onda", "")).begins_with("ruído"):
			base_f = float(c.get("freq", 0.0)) * pow(2.0, float(som.get("tom", 0.0)) / 12.0)
			break
	for li in LINHAS_NOTA:
		var nota := 12 - li
		var y := topo + li * ch
		var preta := [1, 3, 6, 8, 10].has(posmod(nota, 12))
		_grade.draw_rect(Rect2(esq, y, n * cw, ch), Color(1, 1, 1, 0.02 if preta else 0.045))
		var rot := ("%+d" % nota) if nota != 0 else "0"
		if base_f > 0.0:
			rot = CowSom.nota(base_f * pow(2.0, nota / 12.0))
		_grade.draw_string(fonte, Vector2(6, y + ch * 0.75), rot, HORIZONTAL_ALIGNMENT_LEFT, esq - 8, 10, CowTema.AMBAR if nota == 0 else CowTema.APAGADO)
	for i in n + 1:
		var x := esq + i * cw
		var forte := i % por_compasso == 0
		var cor := CowTema.BORDA_FORTE if forte else (CowTema.BORDA if i % por_batida == 0 else Color(CowTema.BORDA, 0.35))
		_grade.draw_line(Vector2(x, topo), Vector2(x, topo + LINHAS_NOTA * ch), cor, 2.0 if forte else 1.0)
		if forte and i < n:
			_grade.draw_string(fonte, Vector2(x + 3, 14), str(int(float(i) / por_compasso) + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, CowTema.APAGADO)
	# notas das outras pistas (apagadas) e da escolhida
	for pi in ps.size():
		var escolhida := pi == pista
		for x: Dictionary in ps[pi].get("notas", []):
			var li := 12 - int(x["n"])
			if li < 0 or li >= LINHAS_NOTA:
				continue
			var r := Rect2(esq + int(x["p"]) * cw + 1, topo + li * ch + 1, maxf(int(x.get("d", 1)) * cw - 2, 2), ch - 2)
			_grade.draw_rect(r, CowTema.AMBAR if escolhida else Color(CowTema.AZUL, 0.25))
	if _tocando_desde >= 0.0:
		var dur := CowMusica.duracao(m)
		var tp := fmod(Time.get_ticks_msec() / 1000.0 - _tocando_desde, dur)
		var xp := esq + tp / dur * n * cw
		_grade.draw_line(Vector2(xp, 0), Vector2(xp, _grade.size.y), CowTema.VERDE, 2.0)


func _mouse_grade(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton) or not ev.pressed:
		return
	var m := _mus()
	var ps: Array = m.get("pistas", [])
	if m.is_empty() or ps.is_empty():
		return
	var g := _geo_grade()
	var mb: InputEventMouseButton = ev
	var col := int((mb.position.x - float(g["esq"])) / float(g["cw"]))
	var li := int((mb.position.y - float(g["topo"])) / float(g["ch"]))
	if col < 0 or col >= int(g["n"]) or li < 0 or li >= LINHAS_NOTA:
		return
	var p: Dictionary = ps[clampi(pista, 0, ps.size() - 1)]
	var nota := 12 - li
	if mb.button_index == MOUSE_BUTTON_RIGHT:
		for x: Dictionary in p["notas"]:
			if int(x["n"]) == nota and col >= int(x["p"]) and col < int(x["p"]) + int(x.get("d", 1)):
				(p["notas"] as Array).erase(x)
				break
	elif mb.button_index == MOUSE_BUTTON_LEFT:
		# clicar dentro de uma nota longa tira ela; no vazio, põe
		for x: Dictionary in p["notas"]:
			if int(x["n"]) == nota and col > int(x["p"]) and col < int(x["p"]) + int(x.get("d", 1)):
				(p["notas"] as Array).erase(x)
				_mexeu()
				return
		CowMusica.alternar_nota(p, col, nota, tam_nota)
		# ouvir a nota posta
		var som := CowSom.achar(projeto.sons, str(p.get("som", "")))
		if not som.is_empty():
			_tocador.stream = CowSom.stream(som, float(nota))
			_tocador.pitch_scale = 1.0
			_tocador.volume_db = -6.0
			_tocador.play()
	_mexeu()
