class_name CowDemos
## As demonstrações do Manual: projetos à parte, feitos a partir do exemplo, para abrir, jogar e mexer à
## vontade (ficam em Documentos/Cow Studio/projetos/demonstracoes/<id>). Não entram no seu projeto.
## Abrir de novo abre a mesma (com o que você mudou); "do zero" apaga e faz de novo.


## Faz a demonstração (se ainda não existe) e devolve a pasta dela ("" se não deu).
static func instalar(id: String, pasta_projetos: String, do_zero := false) -> String:
	if not CowManualPaginas.DEMOS.has(id):
		return ""
	var destino := pasta_projetos.path_join("demonstracoes").path_join(id)
	if FileAccess.file_exists(destino.path_join("projeto.cow.json")) and not do_zero:
		return destino
	if DirAccess.dir_exists_absolute(destino):
		_apagar(destino)
	_copiar(ProjectSettings.globalize_path("res://projetos/exemplo"), destino)
	var p := CowProjeto.abrir(destino)
	if p == null:
		return ""
	p.nome = "Demonstração: " + str(CowManualPaginas.DEMOS[id])
	CowConstrucao.preparar(p)
	match id:
		"caverna":
			_caverna(p)
		"combate":
			_combate(p)
		"conversa":
			_conversa(p)
	p.salvar()
	return destino


## Onde o herói começa no mundo inicial (a altura não conta).
static func _base(p: CowProjeto) -> Vector3:
	for e: Dictionary in _ents(p):
		if str(e.get("modelo", "")) == "heroi":
			var b: Vector3 = e.get("props", {}).get("posicao", Vector3.ZERO)
			return Vector3(b.x, 0, b.z)
	return Vector3.ZERO


static func _ents(p: CowProjeto) -> Array:
	return (p.mundos.get(p.mundo_inicial, {}) as Dictionary).get("entidades", [])


## Tira as coisas (menos o herói) que estão perto destes lugares, para a demonstração ter espaço.
static func _abrir_espaco(p: CowProjeto, lugares: Array, raio: float) -> void:
	var ents := _ents(p)
	for e: Dictionary in ents.duplicate():
		var pe: Variant = e.get("props", {}).get("posicao")
		if not (pe is Vector3) or str(e.get("modelo", "")) == "heroi":
			continue
		for l: Vector3 in lugares:
			if Vector2(pe.x - l.x, pe.z - l.z).length() < raio:
				ents.erase(e)
				break


static func _peca(p: CowProjeto, id: String, m: Modelo) -> void:
	var pasta := p.pasta.path_join("pecas")
	DirAccess.make_dir_recursive_absolute(pasta)
	var cam := pasta.path_join("%s.cow.json" % id)
	m.salvar(cam)
	p.pecas[id] = cam


## Uma cópia de uma peça com as cores trocadas (tinta -> tinta), para um personagem não ficar igual ao herói.
static func _recolorir(p: CowProjeto, de: String, nova: String, cores: Dictionary) -> String:
	var m := Modelo.abrir(str(p.pecas.get(de, "")))
	if m == null:
		return de
	for c: Vector3i in m.cubos:
		var v: int = m.cubos[c]
		@warning_ignore("integer_division")
		var mat := v / 64
		var tinta := v % 64
		if cores.has(tinta):
			m.cubos[c] = Modelo.valor(mat, int(cores[tinta]))
	_peca(p, nova, m)
	return nova


static func _modelo(p: CowProjeto, id: String, nome: String, aparencia: String, props: Array, regras: Array = []) -> Dictionary:
	var m := CowProjeto.novo_modelo_vazio(id, nome)
	m["aparencia"] = aparencia
	m["propriedades"] = props
	m["regras"] = regras
	p.modelos[id] = m
	return m


static func _pr(nome: String, tipo: String, inicial: Variant) -> Dictionary:
	return {"nome": nome, "tipo": tipo, "inicial": inicial}


# --- caverna, ponte e andares -------------------------------------------------------------------

## As peças de andar em cima e dentro: ponte com rampas, caverna oca com boca, ilha no alto. Põe os
## modelos ponte, caverna e ilha (com "forma sólida") no projeto. Também usado pelo cenário de tela.
static func pecas_volumes(p: CowProjeto) -> void:
	var ponte := Modelo.new()
	ponte.vox = 0.25
	for x in 44:
		var topo := mini(mini(x + 1, 44 - x), 10)
		for z in 8:
			for y in range(maxi(topo - 2, 0), topo):
				ponte.cubos[Vector3i(x, y, z)] = Modelo.valor(10, 3)  # pedra, cinza escuro
			if (z == 0 or z == 7) and topo >= 4:
				ponte.cubos[Vector3i(x, topo, z)] = Modelo.valor(5, 19)  # madeira, marrom
				if x % 3 == 0:
					ponte.cubos[Vector3i(x, topo + 1, z)] = Modelo.valor(5, 19)
	var cav := Modelo.new()
	cav.vox = 0.25
	cav.forma("bola", Vector3i(0, 0, 0), Vector3i(28, 16, 28), Modelo.valor(10, 2), true)
	for c: Vector3i in cav.cubos.keys():
		if c.z <= -9 and absi(c.x) <= 3 and c.y >= 1 and c.y <= 9:
			cav.cubos.erase(c)  # a boca
	for x2 in range(-12, 12):
		for z2 in range(-12, 12):
			if Vector2(x2 + 0.5, z2 + 0.5).length() < 12.5:
				cav.cubos[Vector3i(x2, 0, z2)] = Modelo.valor(10, 3)
	var ilha := Modelo.new()
	ilha.vox = 0.25
	ilha.forma("ilha", Vector3i(0, 0, 0), Vector3i(32, 18, 32), Modelo.valor(10, 2))
	var topo_i := {}
	for c2: Vector3i in ilha.cubos:
		var k := Vector2i(c2.x, c2.z)
		topo_i[k] = maxi(int(topo_i.get(k, c2.y)), c2.y)
	for k2: Vector2i in topo_i:
		ilha.cubos[Vector3i(k2.x, topo_i[k2], k2.y)] = Modelo.valor(11, 22)  # folha, verde
	for par: Array in [["ponte", "Ponte de pedra", ponte], ["caverna", "Caverna", cav], ["ilha", "Ilha no alto", ilha]]:
		_peca(p, par[0], par[2])
		var m := _modelo(p, par[0], par[1], par[0], [_pr("forma_solida", "sim_nao", true)])
		m["camada"] = "Construções"


static func _caverna(p: CowProjeto) -> void:
	pecas_volumes(p)
	var b := _base(p)
	_abrir_espaco(p, [b + Vector3(6, 0, 0), b + Vector3(-6, 0, 7), b + Vector3(-7, 0, -7), b + Vector3(4, 0, -4)], 6.5)
	var ents := _ents(p)
	ents.append({"modelo": "ponte", "nome": "", "props": {"posicao": b + Vector3(6, 0, 0), "giro": 0.0}})
	ents.append({"modelo": "caverna", "nome": "", "props": {"posicao": b + Vector3(-6, 0, 7), "giro": 0.0}})
	ents.append({"modelo": "ilha", "nome": "", "props": {"posicao": b + Vector3(-7, 6.0, -7), "giro": 0.0}})
	ents.append({"modelo": "escada", "nome": "", "props": {"posicao": b + Vector3(4, 0, -6), "giro": 0.0, "largura": 1.2, "comprimento": 4.0, "altura": 3.0}})
	ents.append({"modelo": "piso", "nome": "", "props": {"posicao": b + Vector3(4, 3, -2.5), "giro": 0.0, "largura": 3.0, "fundo": 3.0}})
	# um explorador que sobe a escada até a plataforma e volta, achando o caminho sozinho
	var g := CowGrafo.new()
	g.id = "explorar"
	g.nome = "Explorar a plataforma"
	var cada := g.novo_no("ev.cada", {"segundos": 0.05}, Vector2(40, 60))
	var vai := g.novo_no("esp.caminhar", {"destino": b + Vector3(4, 3, -2.5), "passo": 0.12}, Vector2(260, 60))
	g.ligar(cada, "então", vai, ">")
	p.regras["explorar"] = g
	_modelo(p, "explorador", "Explorador", _recolorir(p, "guerreiro", "explorador", {15: 17, 16: 20, 25: 18}), [], ["explorar"])
	ents.append({"modelo": "explorador", "nome": "Explorador", "props": {"posicao": b + Vector3(8, 0, -9)}})


# --- combate --------------------------------------------------------------------------------------

static func _combate(p: CowProjeto) -> void:
	# boneco de treino: poste, braço e cabeça de palha
	var bon := Modelo.new()
	bon.vox = 0.1
	for y in 15:
		for x in 2:
			for z in 2:
				bon.cubos[Vector3i(x, y, z)] = Modelo.valor(5, 19)
	for x2 in range(-4, 6):
		for z2 in 2:
			bon.cubos[Vector3i(x2, 10, z2)] = Modelo.valor(16, 7)  # palha, amarelo
			bon.cubos[Vector3i(x2, 11, z2)] = Modelo.valor(16, 7)
	for x3 in range(-2, 4):
		for y3 in range(14, 19):
			for z3 in range(-2, 4):
				if Vector3(x3 - 0.5, y3 - 16.0, z3 - 0.5).length() <= 2.6:
					bon.cubos[Vector3i(x3, y3, z3)] = Modelo.valor(16, 8)
	_peca(p, "boneco", bon)
	# cai quando a vida chega a 0 e se levanta de novo
	var g := CowGrafo.new()
	g.id = "boneco_cai"
	g.nome = "Boneco cai e levanta"
	var mud := g.novo_no("ev.mudou", {"propriedade": "vida"}, Vector2(40, 60))
	var cmp := g.novo_no("log.comparar", {"comparação": "≤", "b": 0.0}, Vector2(260, 180))
	var se := g.novo_no("ctl.se", {}, Vector2(480, 60))
	var av := g.novo_no("ui.aviso", {"texto": "Derrubou o boneco! Ele se levanta de novo.", "segundos": 2.0}, Vector2(700, 40))
	var es := g.novo_no("ctl.esperar", {"segundos": 1.5}, Vector2(920, 40))
	var volta := g.novo_no("dado.mudar", {"propriedade": "vida", "valor": 100.0}, Vector2(1140, 40))
	g.ligar(mud, "então", se, ">")
	g.ligar(mud, "depois", cmp, "a")
	g.ligar(cmp, "sim", se, "condição")
	g.ligar(se, "sim", av, ">")
	g.ligar(av, "então", es, ">")
	g.ligar(es, "depois", volta, ">")
	p.regras["boneco_cai"] = g
	_modelo(p, "boneco", "Boneco de treino", "boneco", [_pr("vida", "num", 100.0), _pr("vida_max", "num", 100.0), _pr("solido", "sim_nao", true)], ["boneco_cai"])
	# o golpe: um Poder rápido (Lógica › ⚡ Poder), na tecla F do herói
	var conf := CowPoder.novo("Golpe")
	conf["tipo"] = "cone"
	conf["recarga"] = 0.5
	conf["dano_prop"] = "vida"
	conf["dano"] = 25.0
	conf["alcance"] = 2.6
	conf["angulo"] = 110.0
	conf["alvos"] = "Boneco de treino"
	conf["efeito_acertar"] = "fogo"
	conf["tremer"] = 0.15
	conf["tecla"] = "F"
	conf["dono"] = "heroi"
	CowPoder.criar(p, conf)
	# a vida em cima de cada boneco (tela no mundo) e a dica da tecla (tela comum)
	var tm := CowTela.nova("vida_boneco", "Vida em cima do boneco")
	tm["no_mundo"] = {"ligado": true, "modelo": "Boneco de treino", "altura": 2.3, "distancia": 18.0, "tam": [120.0, 18.0]}
	var bar := CowTela.elemento("barra", "vida")
	bar["ancora"] = "meio"
	bar["pos"] = [0.0, 0.0]
	bar["tam"] = [120.0, 14.0]
	bar["cor"] = "#d84a3a"
	bar["liga"] = {"quem": "ela", "nome": "", "propriedade": "vida", "maximo": "vida_max"}
	tm["elementos"] = [bar]
	p.telas["vida_boneco"] = tm
	var td := CowTela.nova("dica_golpe", "Dica do golpe")
	var tx := CowTela.elemento("texto", "dica")
	tx["ancora"] = "topo"
	tx["pos"] = [0.0, 20.0]
	tx["tam"] = [700.0, 40.0]
	tx["alinhar"] = "meio"
	tx["texto"] = "W A S D anda · F golpeia os bonecos na frente"
	td["elementos"] = [tx]
	p.telas["dica_golpe"] = td
	var b := _base(p)
	var lugares: Array = [b + Vector3(3, 0, 0), b + Vector3(3, 0, 2.5), b + Vector3(0, 0, 3.5), b + Vector3(-2.5, 0, 2.5)]
	_abrir_espaco(p, lugares, 2.5)
	for l: Vector3 in lugares:
		_ents(p).append({"modelo": "boneco", "nome": "", "props": {"posicao": l, "giro": randf() * 360.0}})


# --- conversa que dá missão ---------------------------------------------------------------------

static func _conversa(p: CowProjeto) -> void:
	var miss := CowMissao.nova("lenha", "Lenha para a Ana")
	miss["descricao"] = "A Ana precisa de 3 de madeira para a fogueira. Corte árvores com E."
	var obj := CowMissao.objetivo("propriedade")
	obj["texto"] = "Juntar 3 de madeira"
	obj["de"] = "jogador"
	obj["propriedade"] = "madeira"
	obj["comparacao"] = "≥"
	obj["valor"] = 3.0
	miss["objetivos"] = [obj]
	p.missoes["lenha"] = miss
	var c := CowConversa.nova("ana", "Conversa com a Ana")
	var f1: Dictionary = c["falas"]["f1"]
	f1["texto"] = "Olá! A fogueira está apagando. Pode me trazer 3 de madeira?|Oi! Vai esfriar à noite. Me ajuda com madeira?"
	var r1 := CowConversa.resposta("Posso sim.", "f2")
	r1["se_missao"] = {"nome": "lenha", "estado": "nenhum"}
	r1["missao"] = {"acao": "comecar", "nome": "lenha"}
	var r2 := CowConversa.resposta("Já estou juntando.", "f2")
	r2["se_missao"] = {"nome": "lenha", "estado": "ativa"}
	var r3 := CowConversa.resposta("Aqui está a madeira.", "f3")
	r3["se_missao"] = {"nome": "lenha", "estado": "concluída"}
	r3["muda"] = {"de": "jogador", "propriedade": "madeira", "soma": -3.0}
	f1["respostas"] = [r1, r2, r3, CowConversa.resposta("Agora não.", "")]
	c["falas"]["f2"] = CowConversa.fala("f2", "npc", "Obrigada! Corte as árvores com E: cada uma dá madeira.")
	c["falas"]["f3"] = CowConversa.fala("f3", "npc", "Que maravilha! A fogueira vai durar a noite toda.")
	p.conversas["ana"] = c
	var g := CowGrafo.new()
	g.id = "falar_com_ana"
	g.nome = "Falar com a Ana"
	var ev := g.novo_no("ev.interagir", {}, Vector2(40, 60))
	var cv := g.novo_no("conv.iniciar", {"conversa": "ana"}, Vector2(280, 60))
	g.ligar(ev, "então", cv, ">")
	g.ligar(ev, "quem", cv, "jogador")
	p.regras["falar_com_ana"] = g
	_modelo(p, "ana", "Ana", _recolorir(p, "guerreiro", "ana", {15: 21, 16: 22, 25: 8}), [], ["falar_com_ana"])
	var b := _base(p)
	_abrir_espaco(p, [b + Vector3(2.5, 0, 1.5)], 2.0)
	_ents(p).append({"modelo": "ana", "nome": "Ana", "props": {"posicao": b + Vector3(2.5, 0, 1.5), "giro": 200.0}})
	# a missão na tela: o nome e o objetivo, no canto
	var t := CowTela.nova("missao", "Missão no canto")
	var tx := CowTela.elemento("texto", "missao")
	tx["ancora"] = "topo_esq"
	tx["pos"] = [24.0, 20.0]
	tx["tam"] = [520.0, 60.0]
	tx["texto"] = "{missão}\n{objetivo}"
	t["elementos"] = [tx]
	p.telas["missao"] = t


# --- pastas -----------------------------------------------------------------------------------------

static func _copiar(de: String, para: String) -> void:
	DirAccess.make_dir_recursive_absolute(para)
	var dir := DirAccess.open(de)
	if dir == null:
		return
	for f in dir.get_files():
		if not f.ends_with(".import"):
			dir.copy(de.path_join(f), para.path_join(f))
	for d in dir.get_directories():
		if not d.begins_with("."):
			_copiar(de.path_join(d), para.path_join(d))


static func _apagar(caminho: String) -> void:
	var dir := DirAccess.open(caminho)
	if dir == null:
		return
	for f in dir.get_files():
		dir.remove(f)
	for d in dir.get_directories():
		_apagar(caminho.path_join(d))
	DirAccess.remove_absolute(caminho)
