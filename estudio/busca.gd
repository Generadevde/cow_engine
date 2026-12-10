class_name CowBusca
extends PopupPanel
## A janelinha para pôr uma caixinha no quadro: procurar pelo nome, ver o que ela faz, escolher.

signal escolheu(op: String)

const MAIS_USADAS := ["ev.nascer", "ev.cada", "ev.receber", "ev.novo_dia", "ctl.se", "ctl.esperar", "dado.ler", "dado.mudar",
	"dado.somar", "com.emitir", "com.registrar", "log.comparar", "mat.somar", "mat.aleatorio", "ent.criar", "ent.destruir", "ctl.chance"]

## Palavras do dia a dia -> caixinhas. Assim "quando uma coisa acontecer" acha os eventos.
const INTENCOES := {
	"quando": ["ev.receber", "ev.nascer", "ev.cada", "ev.mudou", "ev.interagir", "ev.tecla", "ctl.se"],
	"acontec": ["ev.receber", "ev.mudou", "ev.nascer", "com.emitir", "ctl.se"],
	"toda vez": ["ev.cada", "ev.receber", "ev.quadro"], "sempre": ["ev.cada", "ev.quadro"], "repet": ["ev.cada", "ctl.repetir", "ctl.enquanto", "ctl.para_cada"],
	"tempo": ["ev.cada", "ctl.esperar", "tmp.agora", "tmp.calendario"], "segundo": ["ev.cada", "ctl.esperar"], "esper": ["ctl.esperar"], "demor": ["ctl.esperar"],
	"se ": ["ctl.se", "log.comparar"], "condi": ["ctl.se", "log.comparar", "log.e", "log.ou"], "caso": ["ctl.se", "ctl.escolher"], "decid": ["ctl.se", "ctl.escolher", "ctl.chance"],
	"maior": ["log.comparar", "mat.max", "ent.maior"], "menor": ["log.comparar", "mat.min", "ent.menor"], "igual": ["log.comparar"],
	"sorte": ["ctl.chance", "mat.sorte", "mat.aleatorio", "col.sortear"], "aleat": ["mat.aleatorio", "ctl.chance", "col.sortear", "col.embaralhar"], "acaso": ["ctl.chance", "mat.aleatorio"], "chance": ["ctl.chance", "mat.sorte"],
	"guard": ["dado.mudar", "ctl.guardar", "dado.ler"], "atribut": ["dado.ler", "dado.mudar", "dado.somar"], "vida": ["dado.somar", "dado.ler", "dado.mudar"], "propried": ["dado.ler", "dado.mudar", "dado.somar", "ev.mudou"],
	"aument": ["dado.somar", "mat.somar"], "diminu": ["dado.somar", "mat.subtrair"], "subir": ["dado.somar"], "baixar": ["dado.somar"], "tirar": ["dado.somar", "mat.subtrair", "col.menos"], "ganhar": ["dado.somar"], "perder": ["dado.somar"],
	"avis": ["com.emitir", "ev.receber", "com.registrar"], "mand": ["com.emitir"], "mensag": ["com.emitir", "com.registrar"], "comunic": ["com.emitir", "ev.receber"], "chamar": ["com.emitir"], "ouvir": ["ev.receber"], "receb": ["ev.receber"],
	"nasc": ["ev.nascer", "ent.criar"], "comec": ["ev.nascer"], "inicio": ["ev.nascer"], "morr": ["ev.morrer", "ent.destruir"], "matar": ["ent.destruir"], "sumir": ["ent.destruir"], "destru": ["ent.destruir"],
	"criar": ["ent.criar", "ent.copiar"], "aparec": ["ent.criar"], "spawn": ["ent.criar"], "copi": ["ent.copiar"],
	"perto": ["esp.perto", "esp.mais_perto", "esp.distancia"], "longe": ["esp.distancia"], "distan": ["esp.distancia", "esp.perto"], "procur": ["esp.mais_perto", "esp.perto", "ent.todas", "ent.filtrar"], "achar": ["esp.mais_perto", "ent.todas", "ent.filtrar"],
	"andar": ["esp.mover", "esp.ir_para"], "mover": ["esp.mover", "esp.ir_para", "esp.colocar"], "ir ": ["esp.ir_para"], "seguir": ["esp.ir_para"], "fugir": ["esp.mover", "esp.direcao"], "lugar": ["esp.ponto", "esp.posicao", "esp.colocar"], "onde": ["esp.posicao"],
	"dia": ["ev.novo_dia", "tmp.calendario"], "noite": ["ev.nova_hora", "tmp.calendario"], "hora": ["ev.nova_hora", "tmp.calendario"], "estac": ["ev.nova_estacao", "tmp.calendario"],
	"todos": ["ent.todas", "ctl.para_cada", "com.emitir"], "cada um": ["ctl.para_cada"], "lista": ["col.lista", "ctl.para_cada", "col.tamanho"], "quant": ["ent.contar", "col.tamanho"], "contar": ["ent.contar", "col.tamanho"],
	"escrev": ["com.registrar", "txt.juntar", "txt.texto"], "frase": ["txt.juntar"], "texto": ["txt.texto", "txt.juntar"], "registr": ["com.registrar"],
	"conta": ["mat.formula", "mat.somar", "mat.multiplicar"], "calcul": ["mat.formula"], "formula": ["mat.formula"], "porcent": ["mat.porcentagem", "ctl.chance"], "metade": ["mat.dividir", "mat.porcentagem"],
	"estado": ["ctl.mudar_estado", "ev.entrar_estado", "ev.sair_estado"], "modo": ["ctl.mudar_estado"], "dorm": ["ctl.mudar_estado", "ev.entrar_estado"],
	"tecla": ["ev.tecla"], "apert": ["ev.tecla"], "botao": ["ev.tecla"], "jogador": ["ev.tecla", "ev.interagir"],
	"interag": ["ev.interagir", "ent.interagir"], "tocar": ["ev.interagir"], "usar": ["ev.interagir", "ent.interagir"], "convers": ["ev.interagir"],
}

## Um exemplo de uso para as caixinhas mais comuns.
const EXEMPLOS := {
	"ev.nascer": "Quando uma galinha nasce, pôr fome 0.",
	"ev.cada": "A cada 1 segundo, a fome sobe 1.",
	"ev.receber": "Ao receber \"comer\", a fome baixa 30.",
	"ev.mudou": "Ao mudar \"vida\", se ficou 0, morrer.",
	"ev.novo_dia": "A cada novo dia, a plantação cresce uma fase.",
	"ev.interagir": "Quando o jogador interage com o baú, ele abre.",
	"ctl.se": "Se a fome passar de 80, mostrar \"estou com fome\".",
	"ctl.esperar": "Plantou → esperar 60 segundos → a planta cresce.",
	"ctl.chance": "Com chance de 10%, a galinha bota um ovo.",
	"ctl.repetir": "Repetir 3 vezes: criar uma árvore.",
	"ctl.para_cada": "Para cada lobo perto: emitir \"susto\" para ele.",
	"ctl.mudar_estado": "Mudar estado para \"dormindo\" quando anoitece.",
	"dado.ler": "Ler a \"fome\" para comparar com 80.",
	"dado.mudar": "Mudar \"aceso\" para sim quando acende a tocha.",
	"dado.somar": "Somar -10 à \"vida\" quando leva um golpe.",
	"ent.criar": "Criar \"Ovo\" na posição da galinha.",
	"ent.destruir": "Destruir a árvore quando a vida dela chega a 0.",
	"ent.todas": "Todas do modelo \"Vila\" para contar quantas há.",
	"com.emitir": "Emitir \"revolta\" para todos quando o povo se irrita.",
	"com.registrar": "Mostrar \"a galinha comeu\" no registro, para conferir.",
	"log.comparar": "fome > 80 dá sim ou não.",
	"mat.aleatorio": "Sortear de 1 a 6, como um dado.",
	"mat.formula": "a * 2 + b para calcular o dano.",
	"esp.mais_perto": "A comida mais perto da galinha, até 10 metros.",
	"esp.ir_para": "A cada quadro, ir em direção à comida.",
	"tmp.calendario": "Que estação é agora, para mudar o clima.",
}

var _busca: LineEdit
var _arvore: Tree
var _desc: Label
var _itens: Array = []  ## [{"op", "nome", "cat", "desc"}]
var _filtro: Callable
var _favoritas: Array = []
var _recentes: Array = []
var _b_fav: Button


func _ready() -> void:
	min_size = Vector2i(460, 520)
	var vb := VBoxContainer.new()
	add_child(vb)
	vb.add_child(CowTema.rotulo("Pôr uma caixinha", 16))
	_busca = LineEdit.new()
	_busca.placeholder_text = "Procure: somar, a cada, se, criar, evento…"
	_busca.clear_button_enabled = true
	_busca.text_changed.connect(func(_t: String) -> void: _preencher())
	_busca.text_submitted.connect(func(_t: String) -> void: _escolher_primeiro())
	_busca.gui_input.connect(_teclas_da_busca)
	vb.add_child(_busca)
	_arvore = Tree.new()
	_arvore.hide_root = true
	_arvore.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_arvore.item_selected.connect(_mostrar_desc)
	_arvore.item_activated.connect(func() -> void: _escolher(_arvore.get_selected()))
	vb.add_child(_arvore)
	_desc = CowTema.explica("Passe pelas caixinhas para ver o que cada uma faz. Clique duas vezes (ou Enter) para pôr no quadro.")
	_desc.custom_minimum_size = Vector2(0, 80)
	vb.add_child(_desc)
	_b_fav = CowTema.botao("☆ Favoritar", "Guarda esta caixinha no topo da lista, em ★ Favoritas")
	_b_fav.pressed.connect(_alternar_favorita)
	vb.add_child(_b_fav)
	var d: Variant = _ler_json("user://busca.json")
	if d is Dictionary:
		_favoritas = d.get("favoritas", [])
		_recentes = d.get("recentes", [])


## itens_extra: caixinhas personalizadas e, dentro de uma caixinha, Entrada e Saída.
## filtro: recebe a descrição das portas e diz se a caixinha serve (para ligar num fio puxado).
func abrir(onde: Vector2, itens_extra: Array, filtro: Callable = Callable()) -> void:
	_itens.clear()
	var lista := CowOps.lista()
	for op: String in lista:
		var d: Dictionary = lista[op]
		_itens.append({"op": op, "nome": d["nome"], "cat": d["cat"], "desc": d["desc"]})
	_itens.append_array(itens_extra)
	_filtro = filtro
	_busca.text = ""
	_preencher()
	popup(Rect2i(Vector2i(onde), min_size))
	_busca.grab_focus()


static func sem_acento(t: String) -> String:
	var r := t.to_lower()
	for par in [["á", "a"], ["à", "a"], ["â", "a"], ["ã", "a"], ["é", "e"], ["ê", "e"], ["í", "i"], ["ó", "o"], ["ô", "o"], ["õ", "o"], ["ú", "u"], ["ç", "c"]]:
		r = r.replace(par[0], par[1])
	return r


func _preencher() -> void:
	_arvore.clear()
	var raiz := _arvore.create_item()
	var q := sem_acento(_busca.text.strip_edges())
	var cats := {}
	var ordem := ["Pelo que você escreveu", "★ Favoritas", "Usadas há pouco", "Mais usadas"] + Array(CowOps.CATEGORIAS)
	var por_intencao := {}
	if q != "":
		var frase := " " + q + " "
		for chave: String in INTENCOES:
			if frase.contains(" " + chave) or frase.contains(chave):
				for op in INTENCOES[chave]:
					por_intencao[op] = true
	var usados := []
	for it: Dictionary in _itens:
		if not ordem.has(it["cat"]):
			ordem.append(it["cat"])
	for c in ordem:
		cats[c] = []
	for it: Dictionary in _itens:
		if _filtro.is_valid() and not _filtro.call(it["op"]):
			continue
		if por_intencao.has(it["op"]):
			cats["Pelo que você escreveu"].append(it)
		if q != "" and not (sem_acento(it["nome"]).contains(q) or sem_acento(it["desc"]).contains(q) or sem_acento(it["cat"]).contains(q)):
			if por_intencao.has(it["op"]):
				usados.append(it)
			continue
		cats[it["cat"]].append(it)
		if q == "":
			if _favoritas.has(it["op"]):
				cats["★ Favoritas"].append(it)
			if _recentes.has(it["op"]):
				cats["Usadas há pouco"].append(it)
			if MAIS_USADAS.has(it["op"]) and not _filtro.is_valid():
				cats["Mais usadas"].append(it)
		usados.append(it)
	cats["Usadas há pouco"].sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _recentes.find(a["op"]) < _recentes.find(b["op"]))
	var primeiro: TreeItem = null
	for c in ordem:
		if cats[c].is_empty():
			continue
		var pai := _arvore.create_item(raiz)
		pai.set_text(0, "%s  (%d)" % [c, cats[c].size()])
		pai.set_selectable(0, false)
		pai.set_custom_color(0, CowTema.CORES_CATEGORIA.get(c, CowTema.APAGADO))
		pai.collapsed = not (q != "" or _filtro.is_valid() or c in ["Mais usadas", "★ Favoritas", "Usadas há pouco", "Pelo que você escreveu", "Caixinha"] or c.begins_with("Minhas"))
		for it: Dictionary in cats[c]:
			var x := _arvore.create_item(pai)
			x.set_text(0, it["nome"])
			x.set_tooltip_text(0, it["desc"])
			x.set_metadata(0, it)
			if primeiro == null and not pai.collapsed:
				primeiro = x
	if primeiro:
		primeiro.select(0)
		_mostrar_desc()
	elif usados.is_empty():
		_desc.text = "Nenhuma caixinha com esse nome. Tente outra palavra (ex.: \"somar\", \"se\", \"a cada\")."


func _mostrar_desc() -> void:
	var it := _arvore.get_selected()
	if it and it.get_metadata(0) is Dictionary:
		var d: Dictionary = it.get_metadata(0)
		_desc.text = "%s — %s" % [d["nome"], d["desc"] if d["desc"] != "" else "(sem descrição)"]
		if EXEMPLOS.has(d["op"]):
			_desc.text += "\nExemplo: " + EXEMPLOS[d["op"]]
		_b_fav.text = "★ Tirar das favoritas" if _favoritas.has(d["op"]) else "☆ Favoritar"


func _escolher_primeiro() -> void:
	var it := _arvore.get_selected()
	if it:
		_escolher(it)


func _escolher(it: TreeItem) -> void:
	if it and it.get_metadata(0) is Dictionary:
		var op: String = it.get_metadata(0)["op"]
		_recentes.erase(op)
		_recentes.push_front(op)
		_recentes = _recentes.slice(0, 8)
		_gravar()
		escolheu.emit(op)
		hide()


func _alternar_favorita() -> void:
	var it := _arvore.get_selected()
	if it == null or not (it.get_metadata(0) is Dictionary):
		return
	var op: String = it.get_metadata(0)["op"]
	if _favoritas.has(op):
		_favoritas.erase(op)
	else:
		_favoritas.append(op)
	_gravar()
	_preencher()


func _gravar() -> void:
	var f := FileAccess.open("user://busca.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"favoritas": _favoritas, "recentes": _recentes}))
		f.close()


static func _ler_json(caminho: String) -> Variant:
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		return null
	var v: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return v


func _teclas_da_busca(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed):
		return
	var it := _arvore.get_selected()
	if ev.keycode == KEY_DOWN or ev.keycode == KEY_UP:
		var prox: TreeItem = null
		if it:
			prox = it.get_next_visible() if ev.keycode == KEY_DOWN else it.get_prev_visible()
		while prox and not (prox.get_metadata(0) is Dictionary):
			prox = prox.get_next_visible() if ev.keycode == KEY_DOWN else prox.get_prev_visible()
		if prox:
			prox.select(0)
			_arvore.scroll_to_item(prox)
		_busca.accept_event()
