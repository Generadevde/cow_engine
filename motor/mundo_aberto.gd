class_name CowMundoAberto
extends RefCounted
## Mundo aberto: um mundo maior que a memória, dividido em regiões quadradas. Só a "janela" de regiões
## em volta do jogador fica carregada (o chão e as coisas dela); as outras dormem no disco com o que
## mudou, e regiões que ninguém visitou são geradas pelas regras "Ao gerar o mundo" quando o jogador chega.
##
## No mundo (projeto.mundos[id]): "aberto": {"ligado", "regiao" (casas de lado, múltiplo de 32), "raio"
## (regiões carregadas para cada lado do meio), "centro" ([i, j]: a região do meio no editor), "comeco"
## ([i, j]: onde o jogo começa), "semente"}. O chão do mundo ("terreno") e "entidades" são a janela que o
## editor está mostrando; as regiões feitas à mão fora dela ficam em "guardadas" ("i,j" -> {"terreno",
## "entidades"}), salvas como mundos/<id>/r_i_j.json.
##
## A região (0, 0) tem o meio no ponto (0, 0). Quem dorme: as entidades com lugar dentro da região que
## saiu da janela, menos quem a câmera segue e os modelos marcados "Nunca dorme". Coisas sem lugar
## (itens num baú, o Mundo) ficam sempre. Jogando, as regiões que dormiram ficam em
## user://mundo_vivo/<projeto>/<mundo>/; um save do jogo leva uma cópia delas.
##
## De onde vem uma região que entra na janela: 1) a que dormiu neste jogo; 2) a janela do editor;
## 3) as guardadas; 4) gerada (ou chão plano, sem regras de gerar).

const PADRAO := {"ligado": false, "regiao": 64, "raio": 2, "centro": [0, 0], "comeco": [0, 0], "semente": 1}
const TAMANHOS := [32, 64, 128]
const MARGEM := 2  ## casas a mais em volta de uma região sendo gerada

var _ref_sim: WeakRef  ## o sim guarda o mundo aberto; aqui só uma referência fraca (sem ciclo)
var sim: CowSim:
	get:
		return _ref_sim.get_ref() as CowSim if _ref_sim else null
	set(v):
		_ref_sim = weakref(v)
var mundo_id := ""
var conf := {}
var R := 64  ## casas de lado de uma região
var raio := 2
var cel := 1.0
var centro := Vector2i.ZERO  ## a região do meio da janela
var carregadas := {}  ## Vector2i -> true
var pasta_viva := ""
## Para o painel de teste e as medidas: quantas vezes cada coisa aconteceu e quanto custou a última troca.
var n_carregadas := 0
var n_dormiram := 0
var n_geradas := 0
var ms_troca := 0.0
var _t_olhar := 0.0
var _janela_editor: CowTerreno = null  ## o chão da janela do editor (lido uma vez)
var _iniciando := false  ## no começo do jogo o sim faz "Ao nascer" em todas de uma vez
var _no_disco := {}  ## Vector2i -> true: as regiões que dormiram (estão em pasta_viva)
var _a_criar: Array = []  ## [região, "vivas" ou "novas", lista, segundos dormindo]: coisas que entram aos poucos
## Gerar demora (as regras são interpretadas): as regiões em volta da janela são geradas antes, noutras
## linhas (threads), enquanto o jogador anda. Cada linha gera com um sim só dela; o projeto só é lido.
var _projeto: CowProjeto
var _of := Oficina.new()
var _linhas: Array = []


## O que as linhas que geram dividem com o jogo (as linhas seguram só isto, não o mundo aberto).
class Oficina:
	extends RefCounted
	var projeto: CowProjeto
	var mundo_id := ""
	var trava := Mutex.new()
	var sinal := Semaphore.new()
	var fila: Array = []  ## Vector2i, a mais perto primeiro
	var fazendo := {}
	var prontas := {}  ## Vector2i -> o que gerar_regiao devolveu
	var parar := false
var _foco_antes: Variant = null
var _direcao := Vector2.ZERO  ## para onde o jogador anda (para gerar primeiro o que vem pela frente)
var ms_esperando := 0.0
var partes_troca: Array = [0.0, 0.0, 0.0]  ## dormir, andar o chão, carregar (ms)  ## na última troca, quanto o jogo esperou uma região que ainda não estava pronta


# --- contas -------------------------------------------------------------------------------------

static func config(w: Dictionary) -> Dictionary:
	var c: Dictionary = PADRAO.duplicate(true)
	var a: Variant = w.get("aberto")
	if a is Dictionary:
		for k: String in a:
			c[k] = a[k]
	c["regiao"] = int(c["regiao"]) if TAMANHOS.has(int(c["regiao"])) else 64
	c["raio"] = clampi(int(c["raio"]), 1, 4)
	return c


static func ligado(w: Dictionary) -> bool:
	return w.get("aberto") is Dictionary and bool(w["aberto"].get("ligado", false))


static func v2i(a: Variant) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1])) if a is Array and (a as Array).size() >= 2 else Vector2i.ZERO


static func chave(k: Vector2i) -> String:
	return "%d,%d" % [k.x, k.y]


static func de_chave(s: String) -> Vector2i:
	var p := s.split(",")
	return Vector2i(int(p[0]), int(p[1])) if p.size() == 2 else Vector2i.ZERO


## A região de um ponto do mundo.
static func regiao_de(x: float, z: float, tam: int, c: float) -> Vector2i:
	var m := tam * c
	return Vector2i(floori(x / m + 0.5), floori(z / m + 0.5))


## O canto (menor x e z) de uma região.
static func canto_regiao(k: Vector2i, tam: int, c: float) -> Vector2:
	return Vector2((k.x - 0.5) * tam * c, (k.y - 0.5) * tam * c)


static func ret_regiao(k: Vector2i, tam: int, c: float) -> Rect2:
	return Rect2(canto_regiao(k, tam, c), Vector2(tam * c, tam * c))


## O canto da janela de regiões com o meio em "c".
static func canto_janela(c: Vector2i, r: int, tam: int, ce: float) -> Vector2:
	return canto_regiao(c - Vector2i(r, r), tam, ce)


static func janela(c: Vector2i, r: int) -> Array:
	var l: Array = []
	for j in range(c.y - r, c.y + r + 1):
		for i in range(c.x - r, c.x + r + 1):
			l.append(Vector2i(i, j))
	return l


static func pasta_viva_de(projeto: CowProjeto, mid: String) -> String:
	return "user://mundo_vivo".path_join(CowProjeto.id_de(projeto.nome if projeto.nome != "" else "jogo", {})).path_join(mid)


static func arquivo(pasta: String, k: Vector2i) -> String:
	return pasta.path_join("r_%d_%d.json" % [k.x, k.y])


static func limpar_pasta(pasta: String) -> void:
	var d := DirAccess.open(pasta)
	if d == null:
		return
	for f in d.get_files():
		if f.begins_with("r_") and f.ends_with(".json"):
			d.remove(f)


static func copiar_pasta(de: String, para: String) -> int:
	DirAccess.make_dir_recursive_absolute(para)
	limpar_pasta(para)
	var d := DirAccess.open(de)
	if d == null:
		return 0
	var n := 0
	for f in d.get_files():
		if f.begins_with("r_") and f.ends_with(".json"):
			d.copy(de.path_join(f), para.path_join(f))
			n += 1
	return n


static func _ler(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {}
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return d if d is Dictionary else {}


static func _gravar(caminho: String, d: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(caminho.get_base_dir())
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d))
	f.close()
	return true


# --- jogando ------------------------------------------------------------------------------------

func _init(s: CowSim, mid: String) -> void:
	sim = s
	mundo_id = mid
	var w: Dictionary = sim.projeto.mundos.get(mid, {})
	conf = config(w)
	R = int(conf["regiao"])
	raio = int(conf["raio"])
	cel = float(w.get("terreno", {}).get("cel", 1.0)) if w.get("terreno") is Dictionary else 1.0
	pasta_viva = pasta_viva_de(sim.projeto, mid)
	_projeto = sim.projeto
	_of.projeto = _projeto
	_of.mundo_id = mid
	if w.get("terreno") is Dictionary:
		_janela_editor = CowTerreno.de_json(w["terreno"])


func _notification(what: int) -> void:
	# (aqui não dá para chamar funções: o objeto já está indo embora; só mexer nas variáveis)
	if what == NOTIFICATION_PREDELETE:
		_of.trava.lock()
		_of.parar = true
		_of.fila.clear()
		_of.trava.unlock()
		for t: Thread in _linhas:
			_of.sinal.post()
		for t: Thread in _linhas:
			t.wait_to_finish()
		_linhas.clear()


func _abrir_linhas() -> void:
	if not _linhas.is_empty() or not tem_gerador(_projeto):
		return
	# as descrições das caixinhas são guardadas nos grafos na primeira vez: preenche todas aqui, para as
	# linhas só lerem
	var s := sim
	for g: CowGrafo in _projeto.regras.values() + _projeto.caixinhas.values():
		for id: String in g.nos:
			s.meta(g, id)
	for i in clampi(OS.get_processor_count() / 2, 1, 4):
		var t := Thread.new()
		t.start(_trabalhar.bind(_of))
		_linhas.append(t)


## Uma linha que gera: espera pedidos e gera uma região de cada vez (estática: não segura o mundo aberto,
## que pode ir embora e fechar as linhas).
static func _trabalhar(o: Oficina) -> void:
	while true:
		o.sinal.wait()
		while true:  # faz tudo o que está na fila (que pode mudar de ordem enquanto isso)
			o.trava.lock()
			if o.parar:
				o.trava.unlock()
				return
			if o.fila.is_empty():
				o.trava.unlock()
				break
			var k: Vector2i = o.fila.pop_front()
			o.fazendo[k] = true
			o.trava.unlock()
			var d := gerar_regiao(o.projeto, o.mundo_id, k)
			o.trava.lock()
			o.fazendo.erase(k)
			o.prontas[k] = d
			o.trava.unlock()


## Pede para gerar (noutra linha) as regiões que ainda não estão prontas, na ordem dada.
func _pedir(lista: Array) -> void:
	if _linhas.is_empty():
		return
	_of.trava.lock()
	var novas := 0
	for k: Vector2i in lista:
		if not _of.prontas.has(k) and not _of.fazendo.has(k) and not _of.fila.has(k):
			_of.fila.append(k)
			novas += 1
	_of.trava.unlock()
	for i in mini(novas, _linhas.size()):
		_of.sinal.post()


## A região gerada: pronta, ou espera a linha que está fazendo, ou faz agora.
func _pegar_gerada(k: Vector2i) -> Dictionary:
	if _linhas.is_empty():
		return gerar_regiao(_projeto, mundo_id, k)
	var t0 := Time.get_ticks_usec()
	_of.trava.lock()
	if not _of.prontas.has(k) and not _of.fazendo.has(k):
		_of.fila.erase(k)
		_of.fila.push_front(k)
		_of.sinal.post()
	_of.trava.unlock()
	while true:
		_of.trava.lock()
		if _of.prontas.has(k):
			var d: Dictionary = _of.prontas[k]
			_of.prontas.erase(k)
			_of.trava.unlock()
			ms_esperando += (Time.get_ticks_usec() - t0) / 1000.0
			return d
		_of.trava.unlock()
		OS.delay_msec(1)
	return {}


func _precisa_gerar(k: Vector2i) -> bool:
	return not _no_disco.has(k) and not tem_feita(_projeto, mundo_id, k)


## As regiões em volta da janela que vão precisar ser geradas: pede as mais perto do jogador primeiro, e
## esquece as que ficaram longe.
func _preparar_em_volta(foco: Vector2) -> void:
	if _linhas.is_empty():
		return
	var anel: Array = []
	var no_anel := {}
	for k: Vector2i in janela(centro, raio + 1):
		if not carregadas.has(k) and _precisa_gerar(k):
			anel.append(k)
			no_anel[k] = true
	var m := R * cel
	if _foco_antes is Vector2 and (foco - _foco_antes).length() > 0.01:
		_direcao = _direcao.lerp((foco - _foco_antes).normalized(), 0.5)
	_foco_antes = foco
	# primeiro o que vem pela frente de quem anda
	var alvo := foco + _direcao * (raio + 1) * m
	anel.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return alvo.distance_squared_to(Vector2(a) * m) < alvo.distance_squared_to(Vector2(b) * m))
	_of.trava.lock()
	# a fila fica na ordem nova (o que vem pela frente primeiro); o que ficou para trás sai
	_of.fila = anel.filter(func(k: Vector2i) -> bool: return not _of.prontas.has(k) and not _of.fazendo.has(k))
	for k2: Vector2i in _of.prontas.keys():
		if absi(k2.x - centro.x) > raio + 2 or absi(k2.y - centro.y) > raio + 2:
			_of.prontas.erase(k2)
	var tem := not _of.fila.is_empty()
	_of.trava.unlock()
	if tem:
		for t: Thread in _linhas:
			_of.sinal.post()


## Começo de um jogo novo: as regiões que dormiram num jogo anterior são esquecidas.
func iniciar() -> void:
	limpar_pasta(pasta_viva)
	var w: Dictionary = sim.projeto.mundos.get(mundo_id, {})
	_janela_editor = CowTerreno.de_json(w["terreno"]) if w.get("terreno") is Dictionary else null
	centro = v2i(conf.get("comeco", [0, 0]))
	sim.terreno = CowTerreno.novo((2 * raio + 1) * R, cel)
	sim.terreno.canto = canto_janela(centro, raio, R, cel)
	carregadas.clear()
	_no_disco.clear()
	_abrir_linhas()
	var faltam: Array = janela(centro, raio).filter(func(k: Vector2i) -> bool: return _precisa_gerar(k))
	_pedir(faltam)
	_iniciando = true
	for k: Vector2i in janela(centro, raio):
		_carregar(k)
	_iniciando = false
	sim.terreno_versao += 1


## Depois de carregar um save: a janela e o chão vêm do save; as regiões que dormiam já foram copiadas.
func continuar(dados: Dictionary) -> void:
	centro = v2i(dados.get("centro", [0, 0]))
	carregadas.clear()
	for k: Vector2i in janela(centro, raio):
		carregadas[k] = true
	_no_disco.clear()
	var d := DirAccess.open(pasta_viva)
	if d != null:
		for f in d.get_files():
			if f.begins_with("r_") and f.ends_with(".json"):
				var p := f.trim_prefix("r_").trim_suffix(".json").split("_")
				if p.size() == 2:
					_no_disco[Vector2i(int(p[0]), int(p[1]))] = true
	_of.trava.lock()
	_of.prontas.clear()
	_of.fila.clear()
	_of.trava.unlock()
	_abrir_linhas()


func para_save() -> Dictionary:
	return {"centro": [centro.x, centro.y]}


## Olha onde o jogador está (no máximo 4 vezes por segundo) e anda a janela se ele passou para outra região.
func passo(dt: float) -> void:
	_criar_pendentes(4.0)
	_t_olhar -= dt
	if _t_olhar > 0.0:
		return
	_t_olhar = 0.25
	var foco: Variant = _foco()
	if foco == null:
		return
	var m := R * cel
	var meio := canto_regiao(centro, R, cel) + Vector2(m, m) * 0.5
	var d: Vector2 = (foco as Vector2) - meio
	# só troca depois de passar um pouco da borda (andar em cima da borda não fica trocando)
	if absf(d.x) >= m * 0.6 or absf(d.y) >= m * 0.6:
		mover_para(regiao_de(foco.x, foco.y, R, cel))
	_preparar_em_volta(foco)


func _foco() -> Variant:
	var s: Variant = sim.camera.get("seguir")
	if s is CowEntidade and (s as CowEntidade).viva and s.props.get("posicao") is Vector3:
		return Vector2(s.props["posicao"].x, s.props["posicao"].z)
	var a: Variant = sim.camera.get("alvo")
	if a is Vector3:
		return Vector2(a.x, a.z)
	return null


## Anda a janela para ter "c" no meio: as regiões que saem dormem, as que entram acordam (ou nascem).
func mover_para(c: Vector2i) -> void:
	if c == centro:
		return
	var t0 := Time.get_ticks_usec()
	ms_esperando = 0.0
	var nova := {}
	for k: Vector2i in janela(c, raio):
		nova[k] = true
	_pedir(nova.keys().filter(func(k: Vector2i) -> bool: return not carregadas.has(k) and _precisa_gerar(k)))
	var saindo := {}
	for k: Vector2i in carregadas.keys():
		if not nova.has(k):
			saindo[k] = []
	# uma passada só pelas entidades: cada uma vai para a lista da região dela
	if not saindo.is_empty():
		var seg: Variant = sim.camera.get("seguir")
		var nunca := {}
		for mid: String in sim.projeto.modelos:
			if bool(sim.projeto.modelos[mid].get("nunca_dorme", false)):
				nunca[mid] = true
		var m := R * cel
		for e: CowEntidade in sim.entidades.values():
			var p: Variant = e.props.get("posicao")
			if not (p is Vector3) or e == seg or nunca.has(e.modelo):
				continue
			var kr := Vector2i(floori(p.x / m + 0.5), floori(p.z / m + 0.5))
			if saindo.has(kr):
				saindo[kr].append(e)
	for k: Vector2i in saindo:
		_dormir(k, saindo[k])
	var t1 := Time.get_ticks_usec()
	sim.terreno.deslocar(canto_janela(c, raio, R, cel))
	centro = c
	var t2 := Time.get_ticks_usec()
	for k: Vector2i in nova:
		if not carregadas.has(k):
			_carregar(k)
	sim.terreno_versao += 1
	var t3 := Time.get_ticks_usec()
	ms_troca = (t3 - t0) / 1000.0
	partes_troca = [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0]


## Em que casa da janela começa uma região.
func _casa(k: Vector2i) -> Vector2i:
	return Vector2i((k.x - centro.x + raio) * R, (k.y - centro.y + raio) * R)


## A região sai da janela: o chão e as coisas dela vão para o disco, e as coisas saem da memória.
func _dormir(k: Vector2i, ents: Array) -> void:
	var c := _casa(k)
	var d := {"i": k.x, "j": k.y, "dormiu": sim.tempo, "terreno": sim.terreno.fatia(c.x, c.y, R), "vivas": ents.map(func(e: CowEntidade) -> Dictionary: return CowSalvar._ent_json(e))}
	# o que ainda nem tinha entrado vai junto do jeito que estava
	var novas: Array = []
	for item: Array in _a_criar.filter(func(it: Array) -> bool: return it[0] == k):
		if item[1] == "vivas":
			d["vivas"].append_array(item[2])
		else:
			novas.append_array(item[2])
	_a_criar = _a_criar.filter(func(it: Array) -> bool: return it[0] != k)
	if not novas.is_empty():
		d["novas"] = CowTipos.para_json(novas)
	if not _gravar(arquivo(pasta_viva, k), d):
		sim.avisar("Não consegui guardar a região %d, %d no disco: ela vai voltar como era." % [k.x, k.y])
	sim.adormecer_lista(ents)
	carregadas.erase(k)
	_no_disco[k] = true
	n_dormiram += 1


## A região entra na janela: acorda do disco, ou vem do editor, ou é gerada.
## O chão entra na hora; as coisas da região entram aos poucos (alguns milissegundos por quadro), porque
## a região nova fica na beira da janela, longe do jogador.
func _carregar(k: Vector2i) -> void:
	var c := _casa(k)
	var d := _ler(arquivo(pasta_viva, k)) if _no_disco.has(k) else {}
	if not d.is_empty():
		sim.terreno.por_fatia(d.get("terreno", {}), c.x, c.y, R)
		var dormiu := sim.tempo - float(d.get("dormiu", sim.tempo))
		if not (d.get("vivas", []) as Array).is_empty():
			_a_criar.append([k, "vivas", (d["vivas"] as Array).duplicate(), dormiu])
		if not (d.get("novas", []) as Array).is_empty():
			_a_criar.append([k, "novas", CowTipos.de_json(d["novas"]), 0.0])
	else:
		var feita := regiao_feita(sim.projeto, mundo_id, k, _janela_editor)
		if feita.is_empty():
			feita = _pegar_gerada(k)
			n_geradas += 1
		sim.terreno.por_fatia(feita.get("terreno", {}), c.x, c.y, R)
		if not (feita.get("entidades", []) as Array).is_empty():
			_a_criar.append([k, "novas", (feita["entidades"] as Array).duplicate(), 0.0])
	carregadas[k] = true
	n_carregadas += 1
	if _iniciando:
		terminar_pendentes()


## Faz as coisas das regiões que acabaram de entrar, até "ms" milissegundos.
func _criar_pendentes(ms: float) -> void:
	if _a_criar.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	var acordaram: Array = []
	while not _a_criar.is_empty() and (Time.get_ticks_usec() - t0) / 1000.0 < ms:
		var item: Array = _a_criar[0]
		var lista: Array = item[2]
		var lote: Array = lista.slice(0, 24)
		item[2] = lista.slice(24)
		if item[1] == "vivas":
			acordaram.append_array(_acordar(lote, float(item[3])))
		else:
			for ed: Dictionary in lote:
				var mid := sim.projeto.resolver_modelo(str(ed.get("modelo", "")))
				if mid == "" or mid == CowProjeto.MUNDO:
					continue
				for i in int(ed.get("quantidade", 1)):
					var e := sim._nova_entidade(mid, (ed.get("props", {}) as Dictionary).duplicate(true), str(ed.get("nome", "")))
					if not _iniciando:
						sim._fila.append(["_nascer", {}, e, 0])
		if (item[2] as Array).is_empty():
			_a_criar.pop_front()
	# só quem acordou pode ter alguém apontando para ela (as que nasceram agora têm números novos)
	if not acordaram.is_empty():
		_trocar_referencias(acordaram)


## Faz tudo o que falta de uma vez (antes de salvar o jogo, no começo).
func terminar_pendentes() -> void:
	_criar_pendentes(INF)


## Volta as entidades que dormiam (com os números delas) e avisa "Ao acordar".
func _acordar(vivas: Array, dormiu: float) -> Array:
	var feitas: Array = []
	for ed: Dictionary in vivas:
		var mid := sim.projeto.resolver_modelo(str(ed.get("modelo", "")))
		if mid == "" or mid == CowProjeto.MUNDO:
			continue
		if sim.entidades.has(int(ed["id"])):
			continue  # já está acordada (veio junto com outra coisa)
		feitas.append([sim._nova_entidade(mid, {}, str(ed.get("nome", "")), int(ed["id"])), ed])
	var achar := func(id: int) -> CowEntidade: return sim.achar_ou_dormindo(id)
	var r: Array = []
	for par: Array in feitas:
		var e: CowEntidade = par[0]
		var ed: Dictionary = par[1]
		var props: Dictionary = CowTipos.de_json(ed.get("props", {}), achar)
		for k: String in props:
			e.props[k] = props[k]
		e.feitos = (ed.get("feitos", {}) as Dictionary).duplicate()
		sim._depois_de_carregar(e)
		var ia: Variant = ed.get("ia")
		if ia is Dictionary and not e.ia.is_empty():
			var di := CowIA.dados(e)
			for k2: String in ia.get("mem", {}):
				var l: Dictionary = ia["mem"][k2]
				di["mem"][k2] = {"valor": CowTipos.de_json(l["valor"], achar), "quando": float(l["quando"]), "ate": INF if float(l["ate"]) == CowSalvar.SEMPRE else float(l["ate"])}
			for k3: String in ia.get("rel", {}):
				di["rel"][int(k3)] = (ia["rel"][k3] as Dictionary).duplicate()
			di["apr"] = (ia.get("apr", {}) as Dictionary).duplicate()
			di["ligada"] = bool(ia.get("ligada", true))
			di["desde"] = float(ia.get("desde", sim.tempo))
			for g: Variant in ia.get("grupos", []):
				CowIA.entrar_grupo(sim, e, str(g))
		if not _iniciando:
			sim._fila.append(["_acordar", {"dormiu": dormiu}, e, 0])
		r.append(e)
	return r


## Quem estava apontando para uma entidade que dormia (o dono de um cachorro, o baú de uma casa) passa
## a apontar para ela de novo, agora que acordou.
func _trocar_referencias(novas: Array) -> void:
	var por_id := {}
	for e: CowEntidade in novas:
		por_id[e.id] = e
	var troca := func(v: Variant, f: Callable) -> Variant:
		if v is CowEntidade:
			var x: CowEntidade = v
			if por_id.has(x.id) and por_id[x.id] != x:
				return por_id[x.id]
			return x
		if v is Array:
			var a: Array = v
			for i in a.size():
				a[i] = f.call(a[i], f)
			return a
		if v is Dictionary:
			var d: Dictionary = v
			for k: Variant in d.keys():
				d[k] = f.call(d[k], f)
			return d
		return v
	var todos: Array = sim.entidades.values()
	todos.append(sim.mundo)
	for e: CowEntidade in todos:
		for k: String in e.props:
			var v: Variant = e.props[k]
			if v is CowEntidade or v is Array or v is Dictionary:
				e.props[k] = troca.call(v, troca)
		if not e.ia.is_empty():
			for l: Dictionary in (e.ia["mem"] as Dictionary).values():
				l["valor"] = troca.call(l["valor"], troca)


# --- de onde vem uma região --------------------------------------------------------------------

## Se a região foi feita no editor (está na janela dele ou nas guardadas).
static func tem_feita(projeto: CowProjeto, mid: String, k: Vector2i) -> bool:
	var w: Dictionary = projeto.mundos.get(mid, {})
	var c := config(w)
	var r := int(c["raio"])
	var ce := v2i(c.get("centro", [0, 0]))
	if absi(k.x - ce.x) <= r and absi(k.y - ce.y) <= r and w.get("terreno") is Dictionary:
		return true
	return (w.get("guardadas", {}) as Dictionary).has(chave(k))


## A região feita no editor (a janela dele ou as guardadas): {"terreno", "entidades"}, ou vazio.
static func regiao_feita(projeto: CowProjeto, mid: String, k: Vector2i, cache: CowTerreno = null) -> Dictionary:
	var w: Dictionary = projeto.mundos.get(mid, {})
	var c := config(w)
	var tam := int(c["regiao"])
	var r := int(c["raio"])
	var ce := v2i(c.get("centro", [0, 0]))
	if absi(k.x - ce.x) <= r and absi(k.y - ce.y) <= r and w.get("terreno") is Dictionary:
		var t := cache if cache != null else CowTerreno.de_json(w["terreno"])
		var ret := ret_regiao(k, tam, t.cel)
		var casa := t.casa_de(ret.position.x + t.cel * 0.5, ret.position.y + t.cel * 0.5)
		var ents: Array = []
		for e: Dictionary in w.get("entidades", []):
			var p: Variant = e.get("props", {}).get("posicao")
			if p is Vector3 and p.x >= ret.position.x and p.z >= ret.position.y and p.x < ret.end.x and p.z < ret.end.y:
				ents.append(e)
		return {"terreno": t.fatia(casa.x, casa.y, tam), "entidades": ents}
	var g: Dictionary = w.get("guardadas", {})
	return g.get(chave(k), {})


## Gera uma região que ninguém fez: roda as regras "Ao gerar o mundo" só nela (o ruído usa o lugar no
## mundo, então as regiões vizinhas se encaixam). Sem regras de gerar, é chão plano de grama.
static func gerar_regiao(projeto: CowProjeto, mid: String, k: Vector2i) -> Dictionary:
	var w: Dictionary = projeto.mundos.get(mid, {})
	var c := config(w)
	var tam := int(c["regiao"])
	var ce := float(w.get("terreno", {}).get("cel", 1.0)) if w.get("terreno") is Dictionary else 1.0
	if not tem_gerador(projeto):
		var plano := CowTerreno.novo(tam, ce)
		return {"terreno": plano.fatia(0, 0, tam), "entidades": []}
	var semente := int(c.get("semente", 1))
	var s := CowSim.new(projeto, hash([semente, k.x, k.y]) & 0x7fffffff)
	s.gerando = true
	s.limite_passos = 5000000
	# gera com uma beira de MARGEM casas a mais: os cantos da borda ficam iguais aos da região vizinha
	s.terreno = CowTerreno.novo(tam + 2 * MARGEM, ce)
	s.terreno.canto = canto_regiao(k, tam, ce) - Vector2(MARGEM, MARGEM) * ce
	s.regioes = w.get("regioes", [])
	var ret := ret_regiao(k, tam, ce)
	s.gerar(semente, ret.grow(MARGEM * ce))
	var ents: Array = []
	for e: CowEntidade in s.entidades.values():
		var p: Variant = e.props.get("posicao")
		if p is Vector3 and (p.x < ret.position.x or p.z < ret.position.y or p.x >= ret.end.x or p.z >= ret.end.y):
			continue
		var padroes := {}
		for pr: Dictionary in projeto.propriedades_de(e.modelo):
			padroes[pr["nome"]] = pr.get("inicial")
		var props := {}
		for kk: String in e.props:
			if not padroes.has(kk) or str(padroes[kk]) != str(e.props[kk]):
				props[kk] = e.props[kk]
		ents.append({"modelo": e.modelo, "nome": e.nome, "props": props})
	return {"terreno": s.terreno.fatia(MARGEM, MARGEM, tam), "entidades": ents}


static func tem_gerador(projeto: CowProjeto) -> bool:
	for id: String in projeto.modelos.get(CowProjeto.MUNDO, {}).get("regras", []):
		var g: CowGrafo = projeto.regras.get(id)
		if g == null:
			continue
		for no: Dictionary in g.nos.values():
			if str(no.get("op", "")) == "ev.gerar":
				return true
	return false


# --- no editor ----------------------------------------------------------------------------------

## Liga o mundo aberto num mundo comum: o chão vira a janela em volta da região (0, 0), com o que já
## estava desenhado no meio dela.
static func ligar(projeto: CowProjeto, mid: String, tam := 64, r := 2) -> void:
	var w: Dictionary = projeto.mundos[mid]
	var velho := CowTerreno.de_json(w.get("terreno"))
	var conf_nova: Dictionary = PADRAO.duplicate(true)
	if w.get("aberto") is Dictionary:
		for k: String in w["aberto"]:
			conf_nova[k] = w["aberto"][k]
	conf_nova["ligado"] = true
	conf_nova["regiao"] = tam
	conf_nova["raio"] = r
	conf_nova["centro"] = [0, 0]
	w["aberto"] = conf_nova
	var t := CowTerreno.novo((2 * r + 1) * tam, velho.cel)
	t.canto = canto_janela(Vector2i.ZERO, r, tam, velho.cel)
	for j in t.n + 1:
		for i in t.n + 1:
			var p := t.ponto_de(i, j)
			if velho.dentro(p.x, p.y):
				t.alturas[j * (t.n + 1) + i] = velho.altura_em(p.x, p.y)
	for j in t.n:
		for i in t.n:
			var p2 := t.ponto_de(i + 0.5, j + 0.5)
			if velho.dentro(p2.x, p2.y):
				t.chao[j * t.n + i] = velho.tipo_em(p2.x, p2.y)
	w["terreno"] = t.para_json()
	if not w.has("guardadas"):
		w["guardadas"] = {}


## Desliga: o mundo volta a ser só o chão da janela (as regiões guardadas ficam, para ligar de novo).
static func desligar(projeto: CowProjeto, mid: String) -> void:
	var w: Dictionary = projeto.mundos[mid]
	if w.get("aberto") is Dictionary:
		w["aberto"]["ligado"] = false


## No editor: anda a janela. As regiões que saem ficam guardadas; as que entram vêm das guardadas ou
## são geradas. Devolve quantas foram geradas.
static func editor_mover(projeto: CowProjeto, mid: String, novo: Vector2i) -> int:
	var w: Dictionary = projeto.mundos[mid]
	var c := config(w)
	var tam := int(c["regiao"])
	var r := int(c["raio"])
	var velho := v2i(c.get("centro", [0, 0]))
	if novo == velho:
		return 0
	var t := CowTerreno.de_json(w["terreno"])
	if not (w.get("guardadas") is Dictionary):
		w["guardadas"] = {}
	var g: Dictionary = w["guardadas"]
	var antes := {}
	for k: Vector2i in janela(velho, r):
		antes[k] = true
	var depois := {}
	for k: Vector2i in janela(novo, r):
		depois[k] = true
	var ents: Array = w.get("entidades", [])
	var ficam: Array = []
	var saindo := {}
	for k: Vector2i in antes:
		if not depois.has(k):
			var ret := ret_regiao(k, tam, t.cel)
			var casa := t.casa_de(ret.position.x + t.cel * 0.5, ret.position.y + t.cel * 0.5)
			saindo[k] = {"terreno": t.fatia(casa.x, casa.y, tam), "entidades": []}
	for e: Dictionary in ents:
		var p: Variant = e.get("props", {}).get("posicao")
		var dono := regiao_de(p.x, p.z, tam, t.cel) if p is Vector3 else Vector2i(1 << 30, 0)
		if saindo.has(dono):
			saindo[dono]["entidades"].append(e)
		else:
			ficam.append(e)
	for k: Vector2i in saindo:
		g[chave(k)] = saindo[k]
	t.deslocar(canto_janela(novo, r, tam, t.cel))
	w["aberto"]["centro"] = [novo.x, novo.y]
	var geradas := 0
	for k: Vector2i in depois:
		if antes.has(k):
			continue
		var d: Dictionary = g.get(chave(k), {})
		if d.is_empty():
			d = gerar_regiao(projeto, mid, k)
			geradas += 1
		else:
			g.erase(chave(k))
		var ret2 := ret_regiao(k, tam, t.cel)
		var casa2 := t.casa_de(ret2.position.x + t.cel * 0.5, ret2.position.y + t.cel * 0.5)
		t.por_fatia(d.get("terreno", {}), casa2.x, casa2.y, tam)
		ficam.append_array(d.get("entidades", []))
	w["entidades"] = ficam
	w["terreno"] = t.para_json()
	return geradas
