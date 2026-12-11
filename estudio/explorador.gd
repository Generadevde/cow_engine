class_name CowExplorador
extends VBoxContainer
## O explorador do projeto: tudo o que o projeto tem, por categoria, com pastas, favoritos e pesquisa.
## Em cada estúdio, o que é dele aparece primeiro (aberto); o resto fica em "Outros recursos do projeto".
## Clique abre; clique duplo renomeia; o botão direito (ou "⋯") tem duplicar, favoritar, mover para uma
## pasta e apagar; arrastar um item para uma pasta também move.

const ICONES := {"entidades": "entidade", "regras": "regra", "caixinhas": "caixinha", "poderes": "poder", "materiais": "materiais",
	"animacoes": "animacao", "interfaces": "telas", "pecas": "pecas", "efeitos": "efeitos", "sons": "som", "mentes": "ia",
	"mundos": "mundo", "dados": "dados"}
const B_NOVO := 1

var recursos: CowRecursos
var espaco := ""
var _titulo: Label
var _busca: LineEdit
var _arvore: Tree
var _menu: PopupMenu
var _mover: PopupMenu
var _b_novo: MenuButton
var _b_filtro: Button
var so_deste := false  ## esconde "Outros recursos do projeto"
var _alvo := {}  ## o item do menu de contexto
var _marcando := false
var _abertos := {}  ## chave -> aberto (lembra o que você abriu e fechou)
var _sujo := false
var _t := 0.0
var _cores_icones := {}


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	var topo := HBoxContainer.new()
	add_child(topo)
	var ic := TextureRect.new()
	ic.texture = CowTema.icone("pasta")
	ic.modulate = CowTema.APAGADO
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(18, 18)
	topo.add_child(ic)
	_titulo = CowTema.rotulo("Projeto", 14)
	_titulo.add_theme_font_override("font", CowTema.fonte_forte())
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titulo.clip_text = true
	topo.add_child(_titulo)
	var hb := HBoxContainer.new()
	add_child(hb)
	_busca = LineEdit.new()
	_busca.placeholder_text = "Pesquisar no projeto…"
	_busca.right_icon = CowTema.icone("busca")
	_busca.clear_button_enabled = true
	_busca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_busca.text_changed.connect(func(_t2: String) -> void: atualizar())
	hb.add_child(_busca)
	_b_filtro = CowTema.botao_icone("organizar", "Mostrar só o que é deste estúdio", true)
	_b_filtro.toggled.connect(func(on: bool) -> void:
		so_deste = on
		atualizar())
	hb.add_child(_b_filtro)
	_arvore = Tree.new()
	_arvore.hide_root = true
	_arvore.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_arvore.allow_rmb_select = true
	_arvore.add_theme_constant_override("icon_max_width", 16)
	_arvore.add_theme_constant_override("button_margin", 2)
	_arvore.item_selected.connect(_escolheu)
	_arvore.item_activated.connect(_renomear_escolhido)
	_arvore.item_edited.connect(_editou)
	_arvore.item_collapsed.connect(func(it: TreeItem) -> void:
		var k := _chave(it)
		if k != "" and not _marcando:
			_abertos[espaco + "|" + k] = not it.collapsed)
	_arvore.item_mouse_selected.connect(func(pos: Vector2, botao: int) -> void:
		if botao == MOUSE_BUTTON_RIGHT:
			_abrir_menu(_arvore.get_item_at_position(pos), _arvore.get_global_transform() * pos))
	_arvore.button_clicked.connect(func(it: TreeItem, _c: int, id: int, _b: int) -> void:
		if id == B_NOVO:
			var md: Dictionary = it.get_metadata(0)
			_menu_novo_de(md, _arvore.get_global_mouse_position()))
	_arvore.set_drag_forwarding(_arrastar, _pode_soltar, _soltar)
	add_child(_arvore)
	_b_novo = MenuButton.new()
	_b_novo.icon = CowTema.icone("mais")
	_b_novo.text = "Novo recurso"
	_b_novo.flat = false
	_b_novo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_b_novo.tooltip_text = "Criar alguma coisa no projeto (o que é deste estúdio vem primeiro)"
	_b_novo.add_theme_stylebox_override("normal", CowTema.caixa(Color.TRANSPARENT, CowTema.BORDA_FORTE, 7, 7))
	_b_novo.add_theme_stylebox_override("hover", CowTema.caixa(CowTema.PAINEL_3, CowTema.BORDA_FORTE, 7, 7))
	_b_novo.about_to_popup.connect(_montar_novo)
	_b_novo.get_popup().id_pressed.connect(_escolheu_novo)
	add_child(_b_novo)
	_menu = PopupMenu.new()
	_menu.id_pressed.connect(_fazer)
	add_child(_menu)
	_mover = PopupMenu.new()
	_mover.name = "mover"
	_mover.id_pressed.connect(_mover_para)
	_menu.add_child(_mover)


func usar(r: CowRecursos, nome_espaco: String) -> void:
	recursos = r
	espaco = nome_espaco
	_titulo.text = "Projeto"
	_titulo.tooltip_text = "Tudo o que o projeto tem. O que é do estúdio %s vem primeiro." % nome_espaco
	atualizar()


## Pede para montar de novo daqui a pouco (várias mudanças seguidas viram uma só).
func atualizar_depois() -> void:
	_sujo = true


func _process(delta: float) -> void:
	_t -= delta
	if _sujo and _t <= 0.0:
		_sujo = false
		_t = 0.15
		atualizar()


func _chave(it: TreeItem) -> String:
	var md: Variant = it.get_metadata(0)
	if not (md is Dictionary):
		return ""
	match str(md.get("t", "")):
		"secao":
			return "s:" + str(md["id"])
		"cat":
			return "c:" + str(md["cat"])
		"pasta":
			return "p:%s/%s" % [md["cat"], md["pasta"]]
		"outros":
			return "outros"
		"fav":
			return "fav"
	return ""


func _aberto(chave: String, padrao: bool) -> bool:
	return bool(_abertos.get(espaco + "|" + chave, padrao))


func atualizar() -> void:
	if recursos == null or recursos.studio.projeto == null or _arvore == null:
		return
	_marcando = true
	var rolagem := _arvore.get_scroll()
	_arvore.clear()
	var raiz := _arvore.create_item()
	var q := CowBusca.sem_acento(_busca.text.strip_edges())
	if q != "":
		_montar_busca(raiz, q)
	else:
		var favs := recursos.favoritos()
		if not favs.is_empty():
			var fv := _cabecalho(raiz, "★  Favoritos", {"t": "fav"}, "")
			fv.collapsed = not _aberto("fav", true)
			for par: Array in favs:
				_item(fv, par[0], par[1], recursos.nome_de(par[0], par[1]), true)
		var rel: Array = CowRecursos.RELEVANTES.get(espaco, [])
		for r_id: String in rel:
			for s: Array in CowRecursos.SECOES:
				if s[0] == r_id:
					_secao(raiz, s, true)
		if not so_deste or rel.is_empty():
			var outros := _cabecalho(raiz, "Outros recursos do projeto", {"t": "outros"}, "")
			outros.set_tooltip_text(0, "O que é dos outros estúdios: clique para abrir lá")
			outros.collapsed = not _aberto("outros", rel.is_empty())
			for s2: Array in CowRecursos.SECOES:
				if not rel.has(s2[0]):
					_secao(outros, s2, false)
	_marcar()
	if rolagem != Vector2.ZERO:
		_arvore.set_deferred("scroll_vertical", rolagem.y)
	_marcando = false


func _cabecalho(pai: TreeItem, texto: String, md: Dictionary, ic: String) -> TreeItem:
	var it := _arvore.create_item(pai)
	it.set_text(0, texto)
	it.set_metadata(0, md)
	it.set_selectable(0, false)
	it.set_custom_font(0, CowTema.fonte_forte())
	it.set_custom_color(0, CowTema.APAGADO if md.get("t") != "secao" else CowTema.TEXTO)
	if ic != "":
		it.set_icon(0, CowTema.icone(ic))
		it.set_icon_modulate(0, CowTema.APAGADO)
	return it


func _secao(pai: TreeItem, s: Array, relevante: bool) -> void:
	var cats: Array = s[2]
	var total := 0
	for c: String in cats:
		total += recursos.itens(c).size()
	var it := _cabecalho(pai, "%s  (%d)" % [s[1], total], {"t": "secao", "id": s[0], "cat": cats[0]}, ICONES.get(s[0], ""))
	it.collapsed = not _aberto("s:" + str(s[0]), relevante)
	if cats.size() == 1:
		if not recursos.novos(cats[0]).is_empty():
			it.add_button(0, CowTema.icone("mais"), B_NOVO, false, "Criar: " + str(CowRecursos.NOMES_CATS.get(cats[0], cats[0])).to_lower())
		_conteudo(it, cats[0])
		return
	for c2: String in cats:
		var n := recursos.itens(c2).size()
		var ic := _arvore.create_item(it)
		ic.set_text(0, "%s  (%d)" % [CowRecursos.NOMES_CATS.get(c2, c2), n])
		ic.set_metadata(0, {"t": "cat", "cat": c2})
		ic.set_selectable(0, false)
		ic.set_custom_color(0, CowTema.APAGADO)
		if not recursos.novos(c2).is_empty():
			ic.add_button(0, CowTema.icone("mais"), B_NOVO, false, "Criar: " + str(CowRecursos.NOMES_CATS.get(c2, c2)).to_lower())
		ic.collapsed = not _aberto("c:" + c2, relevante and n > 0 and n <= 30)
		_conteudo(ic, c2)


## As pastas e os itens de uma categoria.
func _conteudo(pai: TreeItem, cat: String) -> void:
	var lista := recursos.itens(cat)
	var nos_pasta := {}
	for ps: String in recursos.pastas(cat):
		var ip := _arvore.create_item(pai)
		ip.set_text(0, ps)
		ip.set_icon(0, CowTema.icone("pasta"))
		ip.set_icon_modulate(0, CowTema.APAGADO)
		ip.set_metadata(0, {"t": "pasta", "cat": cat, "pasta": ps})
		ip.set_selectable(0, false)
		ip.collapsed = not _aberto("p:%s/%s" % [cat, ps], true)
		nos_pasta[ps] = ip
	if lista.is_empty() and nos_pasta.is_empty():
		var v := _arvore.create_item(pai)
		v.set_text(0, "(nada ainda)")
		v.set_custom_color(0, CowTema.SUAVE)
		v.set_selectable(0, false)
		return
	for it: Dictionary in lista:
		var ps2 := recursos.pasta_de(cat, it["id"])
		_item(nos_pasta.get(ps2, pai), cat, it["id"], it["nome"], false, it)


func _item(pai: TreeItem, cat: String, id: String, nome: String, com_cat: bool, info := {}) -> TreeItem:
	var it := _arvore.create_item(pai)
	var txt := nome
	if com_cat:
		txt += "   · " + str(CowRecursos.NOMES_CATS.get(cat, cat)).to_lower()
	if recursos.favorito(cat, id) and not com_cat:
		txt = "★ " + txt
	it.set_text(0, txt)
	it.set_metadata(0, {"t": "item", "cat": cat, "id": id})
	var dica := str(info.get("dica", ""))
	it.set_tooltip_text(0, nome + ("\n" + dica if dica != "" else "") + "\nClique para abrir · clique duplo renomeia · botão direito: mais")
	if info.has("cor"):
		it.set_icon(0, _amostra(info["cor"]))
	else:
		it.set_icon(0, CowTema.icone(ICONES.get(CowRecursos.secao_da_categoria(cat), "")))
		it.set_icon_modulate(0, CowTema.SUAVE)
	if info.has("extra"):
		it.set_suffix(0, "   " + str(info["extra"]))
	if cat == "modelos" and id == CowProjeto.MUNDO:
		it.set_custom_color(0, CowTema.AZUL)
	return it


func _amostra(c: Color) -> Texture2D:
	var k := c.to_html()
	if not _cores_icones.has(k):
		var img := Image.create(14, 14, false, Image.FORMAT_RGBA8)
		img.fill(c)
		_cores_icones[k] = ImageTexture.create_from_image(img)
	return _cores_icones[k]


func _montar_busca(raiz: TreeItem, q: String) -> void:
	var achou := false
	for s: Array in CowRecursos.SECOES:
		for c: String in s[2]:
			var bate: Array = []
			for it: Dictionary in recursos.itens(c):
				if CowBusca.sem_acento(str(it["nome"])).contains(q) or CowBusca.sem_acento(str(it.get("dica", ""))).contains(q):
					bate.append(it)
			if bate.is_empty():
				continue
			achou = true
			var h := _cabecalho(raiz, str(CowRecursos.NOMES_CATS.get(c, c)), {"t": "cat", "cat": c}, ICONES.get(s[0], ""))
			for it2: Dictionary in bate:
				_item(h, c, it2["id"], it2["nome"], false, it2)
	if not achou:
		var v := _arvore.create_item(raiz)
		v.set_text(0, "Nada com esse nome no projeto.")
		v.set_custom_color(0, CowTema.SUAVE)
		v.set_selectable(0, false)


## Marca o que está aberto no estúdio (sem abrir de novo).
func _marcar() -> void:
	var achado: TreeItem = null
	var it := _arvore.get_root()
	while it:
		var md: Variant = it.get_metadata(0)
		if md is Dictionary and md.get("t") == "item" and achado == null:
			if str(md["id"]) != "" and recursos.atual(str(md["cat"])) == str(md["id"]) and (CowRecursos.ESTUDIO.get(md["cat"], "") == espaco or (md["cat"] == "pecas" and espaco == "Animação")):
				achado = it
		it = it.get_next_in_tree()
	_marcando = true
	if achado:
		var p := achado.get_parent()
		while p and p != _arvore.get_root():
			p.collapsed = false
			p = p.get_parent()
		achado.select(0)
	else:
		_arvore.deselect_all()
	_marcando = false


var _assinatura := ""


## Quantas coisas há em cada categoria: se mudou por fora (um estúdio criou ou apagou), monta de novo.
func _assinatura_agora() -> String:
	var p := recursos.studio.projeto
	if p == null:
		return ""
	return "%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d" % [p.modelos.size(), p.regras.size(), p.caixinhas.size(), p.poderes.size(),
		p.materiais.size(), p.cores.size(), p.animacoes.size(), p.telas.size(), p.componentes.size(), p.conversas.size(), p.cenas.size(),
		p.missoes.size(), p.pecas.size(), p.efeitos.size(), p.sons.size(), p.musicas.size(), p.mentes.size(), p.mundos.size(),
		p.biomas.size(), p.pinceis.size(), p.carimbos.size(), p.bancos.size()]


## Confere de vez em quando se o que está aberto mudou (para a marca acompanhar).
func conferir_marca() -> void:
	if recursos == null or _arvore == null:
		return
	var a := _assinatura_agora()
	if a != _assinatura:
		_assinatura = a
		atualizar()
		return
	var sel := _arvore.get_selected()
	if sel:
		var md: Dictionary = sel.get_metadata(0)
		if recursos.atual(str(md["cat"])) == str(md["id"]):
			return
	_marcar()


func _escolheu() -> void:
	if _marcando:
		return
	var it := _arvore.get_selected()
	if it == null:
		return
	var md: Variant = it.get_metadata(0)
	if md is Dictionary and md.get("t") == "item":
		recursos.abrir(str(md["cat"]), str(md["id"]))


func _renomear_escolhido() -> void:
	var it := _arvore.get_selected()
	if it == null:
		return
	var md: Variant = it.get_metadata(0)
	if not (md is Dictionary) or md.get("t") != "item" or not recursos.pode_renomear(str(md["cat"])):
		return
	if md["cat"] == "modelos" and md["id"] == CowProjeto.MUNDO:
		return
	it.set_text(0, recursos.nome_de(str(md["cat"]), str(md["id"])))
	it.set_editable(0, true)
	_arvore.edit_selected(true)


func _editou() -> void:
	var it := _arvore.get_edited()
	if it == null:
		return
	it.set_editable(0, false)
	var md: Dictionary = it.get_metadata(0)
	if md.get("t") == "item":
		recursos.renomear(str(md["cat"]), str(md["id"]), it.get_text(0))
	elif md.get("t") == "pasta":
		recursos.renomear_pasta(str(md["cat"]), str(md["pasta"]), it.get_text(0))


# --- o menu de contexto ---------------------------------------------------------------------

enum { ABRIR, RENOMEAR, DUPLICAR, FAVORITO, APAGAR, NOVA_PASTA, RENOMEAR_PASTA, TIRAR_PASTA, NOVO_BASE = 100, EXTRA_BASE = 200 }


func _abrir_menu(it: TreeItem, onde: Vector2) -> void:
	if it == null:
		return
	var md: Variant = it.get_metadata(0)
	if not (md is Dictionary):
		return
	_alvo = md
	_menu.clear()
	match str(md.get("t", "")):
		"item":
			var cat := str(md["cat"])
			var id := str(md["id"])
			_menu.add_item("Abrir", ABRIR)
			var ex := recursos.acoes_extras(cat, id)
			for i3 in ex.size():
				_menu.add_item(str(ex[i3][0]), EXTRA_BASE + i3)
			if recursos.pode_renomear(cat) and not (cat == "modelos" and id == CowProjeto.MUNDO):
				_menu.add_item("Renomear", RENOMEAR)
			if recursos.pode_duplicar(cat) and not (cat == "modelos" and id == CowProjeto.MUNDO):
				_menu.add_item("Duplicar", DUPLICAR)
			_menu.add_item("Tirar dos favoritos" if recursos.favorito(cat, id) else "★ Favoritar", FAVORITO)
			_mover.clear()
			_mover.add_item("(sem pasta)", 0)
			var ps := recursos.pastas(cat)
			for i in ps.size():
				_mover.add_item(ps[i], i + 1)
			_mover.add_separator()
			_mover.add_item("Pasta nova…", 999)
			_menu.add_submenu_node_item("Mover para", _mover)
			if recursos.pode_apagar(cat, id):
				_menu.add_separator()
				_menu.add_item("Apagar…", APAGAR)
		"pasta":
			_menu.add_item("Renomear a pasta", RENOMEAR_PASTA)
			_menu.add_item("Tirar a pasta (o que tem dentro fica solto)", TIRAR_PASTA)
			_menu.add_item("Pasta nova…", NOVA_PASTA)
		"cat", "secao":
			var cat2 := str(md["cat"])
			var nv := recursos.novos(cat2)
			for i2 in nv.size():
				_menu.add_item(str(nv[i2][0]), NOVO_BASE + i2)
			_menu.add_item("Pasta nova…", NOVA_PASTA)
		_:
			return
	_menu.reset_size()
	_menu.position = Vector2i(onde)
	_menu.popup()


func _fazer(id: int) -> void:
	var cat := str(_alvo.get("cat", ""))
	var rid := str(_alvo.get("id", ""))
	match id:
		ABRIR:
			recursos.abrir(cat, rid)
		RENOMEAR:
			_selecionar(cat, rid)
			_renomear_escolhido()
		DUPLICAR:
			recursos.duplicar(cat, rid)
		FAVORITO:
			recursos.alternar_favorito(cat, rid)
		APAGAR:
			recursos.apagar(cat, rid)
		NOVA_PASTA:
			_pedir_texto("Pasta nova", "Nome da pasta (ex.: Inimigos, Floresta, Chefes)", "", func(t: String) -> void: recursos.nova_pasta(cat, t))
		RENOMEAR_PASTA:
			var velha := str(_alvo.get("pasta", ""))
			_pedir_texto("Renomear a pasta", "Nome novo", velha, func(t: String) -> void: recursos.renomear_pasta(cat, velha, t))
		TIRAR_PASTA:
			recursos.desfazer_pasta(cat, str(_alvo.get("pasta", "")))
		_:
			if id >= EXTRA_BASE:
				var ex := recursos.acoes_extras(cat, rid)
				if id - EXTRA_BASE < ex.size():
					(ex[id - EXTRA_BASE][1] as Callable).call()
			elif id >= NOVO_BASE:
				var nv := recursos.novos(cat)
				if id - NOVO_BASE < nv.size():
					(nv[id - NOVO_BASE][1] as Callable).call()


func _mover_para(id: int) -> void:
	var cat := str(_alvo.get("cat", ""))
	var rid := str(_alvo.get("id", ""))
	if id == 999:
		_pedir_texto("Pasta nova", "Nome da pasta", "", func(t: String) -> void:
			recursos.nova_pasta(cat, t)
			recursos.mover(cat, rid, t.strip_edges().replace("/", "-")))
		return
	var ps := recursos.pastas(cat)
	recursos.mover(cat, rid, "" if id == 0 else str(ps[id - 1]))


func _menu_novo_de(md: Dictionary, onde: Vector2) -> void:
	var cat := str(md.get("cat", ""))
	var nv := recursos.novos(cat)
	if nv.size() == 1:
		(nv[0][1] as Callable).call()
		return
	_alvo = md
	_menu.clear()
	for i in nv.size():
		_menu.add_item(str(nv[i][0]), NOVO_BASE + i)
	_menu.reset_size()
	_menu.position = Vector2i(onde)
	_menu.popup()


func _selecionar(cat: String, id: String) -> void:
	var it := _arvore.get_root()
	while it:
		var md: Variant = it.get_metadata(0)
		if md is Dictionary and md.get("t") == "item" and md["cat"] == cat and md["id"] == id:
			_marcando = true
			it.select(0)
			_marcando = false
			return
		it = it.get_next_in_tree()


func _pedir_texto(titulo: String, dica: String, valor: String, feito: Callable) -> void:
	var d := ConfirmationDialog.new()
	d.title = titulo
	d.ok_button_text = "OK"
	d.cancel_button_text = "Cancelar"
	var v := VBoxContainer.new()
	v.add_child(CowTema.rotulo(dica, 14))
	var le := LineEdit.new()
	le.text = valor
	le.custom_minimum_size.x = 320
	v.add_child(le)
	d.add_child(v)
	add_child(d)
	le.text_submitted.connect(func(_t2: String) -> void:
		feito.call(le.text)
		d.queue_free())
	d.confirmed.connect(func() -> void:
		feito.call(le.text)
		d.queue_free())
	d.canceled.connect(d.queue_free)
	d.popup_centered()
	le.grab_focus()
	le.select_all()


## O menu "Novo" do alto: primeiro o que é deste estúdio.
func _montar_novo() -> void:
	var pm := _b_novo.get_popup()
	pm.clear()
	var rel: Array = CowRecursos.RELEVANTES.get(espaco, [])
	var ordem: Array = []
	for s: Array in CowRecursos.SECOES:
		if rel.has(s[0]):
			ordem.append(s)
	for s2: Array in CowRecursos.SECOES:
		if not rel.has(s2[0]):
			ordem.append(s2)
	var n := 0
	var separou := false
	_novos_menu = []
	for s3: Array in ordem:
		if not rel.has(s3[0]) and not separou and n > 0:
			pm.add_separator("Outros")
			separou = true
		for c: String in s3[2]:
			for par: Array in recursos.novos(c):
				pm.add_item(str(par[0]), _novos_menu.size())
				_novos_menu.append(par[1])
				n += 1


var _novos_menu: Array = []


func _escolheu_novo(id: int) -> void:
	if id >= 0 and id < _novos_menu.size():
		(_novos_menu[id] as Callable).call()


# --- arrastar para uma pasta ----------------------------------------------------------------

func _arrastar(pos: Vector2) -> Variant:
	var it := _arvore.get_item_at_position(pos)
	if it == null:
		return null
	var md: Variant = it.get_metadata(0)
	if not (md is Dictionary) or md.get("t") != "item":
		return null
	var l := CowTema.rotulo(it.get_text(0), 14)
	set_drag_preview(l)
	return {"explorador": true, "cat": md["cat"], "id": md["id"]}


func _pode_soltar(pos: Vector2, dados: Variant) -> bool:
	if not (dados is Dictionary) or not dados.get("explorador", false):
		return false
	var it := _arvore.get_item_at_position(pos)
	if it == null:
		return false
	var md: Variant = it.get_metadata(0)
	if not (md is Dictionary):
		return false
	_arvore.drop_mode_flags = Tree.DROP_MODE_ON_ITEM
	return str(md.get("cat", "")) == str(dados["cat"]) and str(md.get("t", "")) in ["pasta", "cat", "secao"]


func _soltar(pos: Vector2, dados: Variant) -> void:
	var it := _arvore.get_item_at_position(pos)
	_arvore.drop_mode_flags = Tree.DROP_MODE_DISABLED
	if it == null:
		return
	var md: Dictionary = it.get_metadata(0)
	recursos.mover(str(dados["cat"]), str(dados["id"]), str(md.get("pasta", "")))
