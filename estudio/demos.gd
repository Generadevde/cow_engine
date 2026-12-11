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
		"cameras":
			_cameras(p)
		"mecanismos":
			_mecanismos(p)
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


# --- câmeras e interiores -------------------------------------------------------------------------

## Oito exemplos de câmera feitos só com as caixinhas e as ferramentas do Studio (para abrir e mexer):
## 1 a 8 trocam a câmera (isométrica, terceira pessoa, primeira pessoa, de cima, lateral, estratégica,
## cinematográfica, livre); a casa tira o telhado e muda a câmera quando você entra (região com altura);
## a arena afasta a câmera; o mirante mostra a casa por 3 segundos; o guarda fecha a câmera para conversar;
## a câmera da porta aparece no canto da tela; o fantasma é transparente.
static func _cameras(p: CowProjeto) -> void:
	var b := _base(p)
	# lugares secos e com espaço em volta do herói, um longe do outro
	var ter := CowTerreno.de_json((p.mundos[p.mundo_inicial] as Dictionary).get("terreno"))
	var usados: Array = [b]
	var casa := _lugar_seco(ter, b, usados, 7.0, 3.5)
	var arena := _lugar_seco(ter, b, usados, 9.0, 5.5)
	var mirante := _lugar_seco(ter, b, usados, 6.0, 2.0)
	var guarda := _lugar_seco(ter, b, usados, 5.0, 2.0)
	var fantasma := _lugar_seco(ter, b, usados, 5.0, 1.0)
	_abrir_espaco(p, [casa, arena], 5.8)
	_abrir_espaco(p, [mirante, guarda, fantasma], 2.5)
	var ents := _ents(p)
	# a casa: quatro paredes (uma com porta), piso e telhado — as peças de construção de sempre
	var paredes := []
	for lado: Array in [[Vector3(-2.5, 0, -2), Vector3(2.5, 0, -2)], [Vector3(2.5, 0, -2), Vector3(2.5, 0, 2)], [Vector3(2.5, 0, 2), Vector3(-2.5, 0, 2)], [Vector3(-2.5, 0, 2), Vector3(-2.5, 0, -2)]]:
		var a: Vector3 = casa + lado[0]
		var c: Vector3 = casa + lado[1]
		var d := Vector2(c.x - a.x, c.z - a.z)
		var w := {"modelo": "parede", "nome": "", "props": {"posicao": (a + c) * 0.5, "giro": rad_to_deg(atan2(-d.y, d.x)), "comprimento": d.length(), "altura": 2.8, "espessura": 0.2, "material": float(Catalogo.id_de("Madeira")), "tinta": 19.0}}
		ents.append(w)
		paredes.append(w)
	var porta := CowConstrucao.abrir(p, paredes[2]["props"], casa + Vector3(0, 0, 2), "porta")
	if not porta.is_empty():
		paredes[2]["props"]["aberturas"] = porta["aberturas"]
		ents.append({"modelo": porta["modelo"], "nome": "", "props": porta["props"]})
	ents.append({"modelo": "piso", "nome": "", "props": {"posicao": casa, "largura": 5.0, "fundo": 4.0, "material": float(Catalogo.id_de("Madeira")), "tinta": 18.0}})
	ents.append({"modelo": "telhado", "nome": "", "props": {"posicao": casa + Vector3(0, 2.8, 0), "largura": 5.4, "fundo": 4.4, "inclinacao": 0.7, "material": float(maxi(Catalogo.id_de("Telha"), 1)), "tinta": 16.0}})
	# as câmeras guardadas (Mundo › Câmeras)
	var cams := {
		"cam_arena": ["Arena (de longe)", "Estratégica", {"zoom": 34.0, "inclinacao": 60.0, "suavidade": 0.7}],
		"cam_casa": ["Casa por dentro", "Vista superior", {"zoom": 9.0, "inclinacao": 70.0, "giro": 20.0}],
		"cam_conversa": ["Conversa", "Cinematográfica", {"distancia": 4.5, "altura": 1.4, "fov": 35.0, "giro": 200.0}],
		"cam_porta": ["Câmera da porta", "Fixa", {"projecao": "perspectiva", "ponto": [casa.x, 1.0, casa.z + 3.0], "inclinacao": 30.0, "giro": 30.0, "zoom": 7.0, "fov": 55.0}],
	}
	for id: String in cams:
		var cc := CowCamera.nova(str(cams[id][0]), str(cams[id][1]))
		cc.merge(cams[id][2], true)
		p.cameras[id] = cc
	# as regiões (Mundo › Regiões): a de dentro da casa tem altura, para valer só no térreo
	var w0: Dictionary = p.mundos[p.mundo_inicial]
	var regs: Array = w0.get("regioes", []) if w0.get("regioes") is Array else []
	var r_casa := CowRegiao.nova("r_casa", "Dentro da casa", "retangulo", [[casa.x - 2.4, casa.z - 1.9], [casa.x + 2.4, casa.z + 1.9]])
	r_casa["alto"] = 2.5
	regs.append(r_casa)
	regs.append(CowRegiao.nova("r_arena", "Arena", "circulo", [[arena.x, arena.z], [arena.x + 5.0, arena.z]]))
	regs.append(CowRegiao.nova("r_mirante", "Mirante", "circulo", [[mirante.x, mirante.z], [mirante.x + 1.6, mirante.z]]))
	regs.append(CowRegiao.nova("r_guarda", "Perto do guarda", "circulo", [[guarda.x, guarda.z], [guarda.x + 2.2, guarda.z]]))
	w0["regioes"] = regs
	# a arena: um círculo de pedras para se ver de longe
	for i in 10:
		var ang := TAU * i / 10.0
		ents.append({"modelo": "pedra", "nome": "", "props": {"posicao": arena + Vector3(cos(ang), 0, sin(ang)) * 5.0, "giro": randf() * 360.0}})
	ents.append({"modelo": "fogueira", "nome": "", "props": {"posicao": mirante + Vector3(0, 0, -1.2)}})
	# o guarda e o fantasma (cópias do guerreiro com outras cores)
	_modelo(p, "guarda", "Guarda", _recolorir(p, "guerreiro", "guarda", {15: 18, 16: 19, 25: 20}), [_pr("solido", "sim_nao", true)])
	ents.append({"modelo": "guarda", "nome": "Guarda", "props": {"posicao": guarda, "giro": 160.0}})
	var gf := CowGrafo.new()
	gf.id = "fantasma"
	gf.nome = "Fantasma transparente"
	var nasce := gf.novo_no("ev.nascer", {}, Vector2(40, 60))
	var vis := gf.novo_no("fx.visao", {"como": "transparente", "força": 0.6, "segundos": 0.0}, Vector2(280, 60))
	gf.ligar(nasce, "então", vis, ">")
	p.regras["fantasma"] = gf
	_modelo(p, "fantasma", "Fantasma", _recolorir(p, "guerreiro", "fantasma", {15: 1, 16: 1, 25: 2}), [], ["fantasma"])
	ents.append({"modelo": "fantasma", "nome": "Fantasma", "props": {"posicao": fantasma, "giro": 90.0}})
	# as regras do Mundo: 1 a 8 trocam a câmera; as regiões mudam a câmera e voltam
	var g := CowGrafo.new()
	g.id = "cameras"
	g.nome = "Câmeras: teclas e regiões"
	var y := 40.0
	var teclas := ["Isométrica", "Terceira pessoa", "Primeira pessoa", "Vista superior", "Lateral", "Estratégica", "Cinematográfica", "Livre"]
	for i in teclas.size():
		var t := g.novo_no("ev.tecla", {"tecla": str(i + 1)}, Vector2(40, y))
		var u := g.novo_no("jog.usar_camera", {"câmera": teclas[i], "segundos": 0.8, "curva": "suave", "guardar a anterior": false}, Vector2(280, y))
		g.ligar(t, "então", u, ">")
		y += 110.0
	var x2 := 700.0
	y = 40.0
	for par: Array in [["Dentro da casa", "Casa por dentro"], ["Arena", "Arena (de longe)"], ["Perto do guarda", "Conversa"]]:
		var en := g.novo_no("ev.entrar_regiao", {"região": par[0]}, Vector2(x2, y))
		var us := g.novo_no("jog.usar_camera", {"câmera": par[1], "segundos": 1.0, "curva": "suave"}, Vector2(x2 + 240, y))
		g.ligar(en, "então", us, ">")
		var sa := g.novo_no("ev.sair_regiao", {"região": par[0]}, Vector2(x2, y + 110))
		var vo := g.novo_no("jog.voltar_camera", {"segundos": 1.0, "curva": "suave"}, Vector2(x2 + 240, y + 110))
		g.ligar(sa, "então", vo, ">")
		y += 240.0
	var em := g.novo_no("ev.entrar_regiao", {"região": "Mirante"}, Vector2(x2, y))
	var ol := g.novo_no("jog.olhar_para", {"ponto": casa, "por quanto tempo": 3.0, "ida": 1.0}, Vector2(x2 + 240, y))
	g.ligar(em, "então", ol, ">")
	p.regras["cameras"] = g
	(p.modelos[CowProjeto.MUNDO]["regras"] as Array).append("cameras")
	# a tela: a câmera da porta no canto e a dica das teclas
	var td := CowTela.nova("cameras_hud", "Câmeras (dica e câmera da porta)")
	var tx := CowTela.elemento("texto", "dica")
	tx["ancora"] = "topo"
	tx["pos"] = [0.0, 16.0]
	tx["tam"] = [1100.0, 34.0]
	tx["alinhar"] = "meio"
	tx["fonte"] = 20.0
	tx["tam"] = [1300.0, 34.0]
	tx["texto"] = "1 a 8 trocam a câmera · entre na casa, na arena, no mirante, perto do guarda · botão direito gira"
	var vc := CowTela.elemento("camera", "porta")
	vc["ancora"] = "topo_dir"
	vc["pos"] = [20.0, 70.0]
	vc["tam"] = [320.0, 200.0]
	vc["camera"] = "Câmera da porta"
	vc["quadros"] = 6.0
	vc["raio"] = 14.0
	var rot := CowTela.elemento("texto", "porta_nome")
	rot["ancora"] = "topo_dir"
	rot["pos"] = [20.0, 272.0]
	rot["tam"] = [320.0, 26.0]
	rot["fonte"] = 16.0
	rot["texto"] = "câmera da porta"
	td["elementos"] = [tx, vc, rot]
	p.telas["cameras_hud"] = td


## Um lugar seco (sem água num raio "folga") a uns "dist" metros de "perto", longe dos "usados" (o lugar
## achado entra em "usados").
static func _lugar_seco(ter: CowTerreno, perto: Vector3, usados: Array, dist: float, folga: float) -> Vector3:
	var melhor := perto + Vector3(dist, 0, 0)
	var nota := -INF
	for r: float in [dist, dist + 3.0, dist + 6.0]:
		for k in 24:
			var c := perto + Vector3(cos(k * TAU / 24.0), 0, sin(k * TAU / 24.0)) * r
			if ter and not ter.dentro(c.x, c.z, folga + 1.0):
				continue
			var seco := true
			if ter:
				for dx: float in [-folga, 0.0, folga]:
					for dz: float in [-folga, 0.0, folga]:
						if ter.tipo_em(c.x + dx, c.z + dz) == CowTerreno.AGUA or ter.liquido_em(c.x + dx, c.z + dz) != "":
							seco = false
			if not seco:
				continue
			var longe := INF
			for u: Vector3 in usados:
				longe = minf(longe, Vector2(u.x - c.x, u.z - c.z).length())
			var n := minf(longe, dist + folga * 2.0) - (r - dist) * 0.5
			if n > nota:
				nota = n
				melhor = c
	usados.append(melhor)
	return Vector3(snappedf(melhor.x, 0.5), 0.0, snappedf(melhor.z, 0.5))


# --- mecanismos -----------------------------------------------------------------------------------

## Ligações físicas feitas no Mundo (Escolher › Ligações físicas) e caixinhas de motor e pistão: porta
## (dobradiça), ponte levadiça (dobradiça deitada com peso), elevador (pistão), moinho (eixo com motor),
## pêndulo (esférica), corrente com elos, armadilha pendurada numa corda que rompe, mola e uma cobra de
## partes (cordas) cuja cabeça segue um caminho. Teclas 1 a 7 mexem nelas.
static func _mecanismos(p: CowProjeto) -> void:
	CowConstrucao.preparar(p)
	var b := _base(p)
	var ter := CowTerreno.de_json((p.mundos[p.mundo_inicial] as Dictionary).get("terreno"))
	var usados: Array = [b]
	var l_porta := _lugar_seco(ter, b, usados, 6.0, 2.0)
	var l_ponte := _lugar_seco(ter, b, usados, 8.0, 3.0)
	var l_elev := _lugar_seco(ter, b, usados, 7.0, 2.0)
	var l_moinho := _lugar_seco(ter, b, usados, 9.0, 3.0)
	var l_pend := _lugar_seco(ter, b, usados, 6.0, 2.5)
	var l_cobra := _lugar_seco(ter, b, usados, 10.0, 5.0)
	_abrir_espaco(p, [l_porta, l_ponte, l_elev, l_moinho, l_pend], 3.0)
	_abrir_espaco(p, [l_cobra], 6.0)
	var ents := _ents(p)
	var mad := float(Catalogo.id_de("Madeira"))
	var idx := func(e: Dictionary) -> int:
		ents.append(e)
		return ents.size() - 1
	var w: Dictionary = p.mundos[p.mundo_inicial]
	var ligs: Array = w.get("ligacoes", []) if w.get("ligacoes") is Array else []
	# 1. porta: uma parede curta presa ao mundo numa ponta (dobradiça de pé, 0 a 100 graus)
	var porta: int = idx.call({"modelo": "parede", "nome": "Porta", "props": {"posicao": l_porta + Vector3(0.6, 0, 0), "giro": 0.0, "comprimento": 1.2, "altura": 2.2, "espessura": 0.12, "material": mad, "tinta": 19.0}})
	ligs.append({"tipo": "dobradica", "a": porta, "b": -1, "ancora": [l_porta.x, 0.0, l_porta.z], "eixo": [0.0, 1.0, 0.0], "min": 0.0, "max": 100.0, "velocidade": 0.0, "forca": 0.0, "amortecimento": 4.0})
	# 2. ponte levadiça: um piso deitado preso numa ponta, que cai com o peso e o motor levanta
	var ponte: int = idx.call({"modelo": "piso", "nome": "Ponte", "props": {"posicao": l_ponte + Vector3(0, 0.2, 2.0), "largura": 2.0, "fundo": 4.0, "material": mad, "tinta": 18.0}})
	ligs.append({"tipo": "dobradica", "a": ponte, "b": -1, "ancora": [l_ponte.x, 0.2, l_ponte.z], "eixo": [1.0, 0.0, 0.0], "min": -80.0, "max": 0.0, "peso": true, "amortecimento": 6.0, "velocidade": -40.0, "forca": 400.0})
	# 3. elevador: um piso num pistão de pé (0 a 5 m)
	var elev: int = idx.call({"modelo": "piso", "nome": "Elevador", "props": {"posicao": l_elev, "largura": 2.0, "fundo": 2.0, "material": mad, "tinta": 17.0}})
	ligs.append({"tipo": "pistao", "a": elev, "b": -1, "ancora": [l_elev.x, 0.0, l_elev.z], "eixo": [0.0, 1.0, 0.0], "min": 0.0, "max": 5.0, "velocidade": 1.5, "alvo": 0.0})
	# 4. moinho: duas pás (paredes finas) num eixo deitado, com motor
	for k in 2:
		var pa: int = idx.call({"modelo": "parede", "nome": "Pá %d" % (k + 1), "props": {"posicao": l_moinho + Vector3(0, 4.0, 0), "giro": 0.0, "comprimento": 5.0, "altura": 0.4, "espessura": 0.1, "material": mad, "tinta": 16.0, "tombo": Vector3(0, 0, 90.0 * k)}})
		ligs.append({"tipo": "eixo", "a": pa, "b": -1, "ancora": [l_moinho.x, 4.0, l_moinho.z], "eixo": [0.0, 0.0, 1.0], "velocidade": 60.0, "forca": 200.0})
	# 5. pêndulo: uma pedra numa barra (esférica) e, do lado, uma corrente com elos de pedrinhas
	var bob: int = idx.call({"modelo": "pedra", "nome": "Pêndulo", "props": {"posicao": l_pend + Vector3(2.5, 4.0, 0), "gravidade": 9.8}})
	ligs.append({"tipo": "esferica", "a": bob, "b": -1, "ancora": [l_pend.x, 6.0, l_pend.z], "comprimento": 3.2})
	var peso: int = idx.call({"modelo": "pedra", "nome": "Armadilha", "props": {"posicao": l_pend + Vector3(-2.0, 3.0, 0), "gravidade": 9.8}})
	ligs.append({"tipo": "corrente", "a": peso, "b": -1, "ancora": [l_pend.x - 2.0, 6.0, l_pend.z], "comprimento": 3.0, "elos": 6, "modelo_elo": "Pedra", "resistencia": 0.0})
	var mola: int = idx.call({"modelo": "pedra", "nome": "Mola", "props": {"posicao": l_pend + Vector3(0, 3.5, 2.5), "gravidade": 9.8}})
	ligs.append({"tipo": "mola", "a": mola, "b": -1, "ancora": [l_pend.x, 6.0, l_pend.z + 2.5], "comprimento": 1.5, "rigidez": 25.0, "amortecimento": 1.0})
	# 6. cobra de partes: a cabeça segue uma órbita; cada parte presa na de antes por uma corda curta
	var cab: int = idx.call({"modelo": "pedra", "nome": "Cabeça", "props": {"posicao": l_cobra + Vector3(4, 0, 0)}})
	var antes := cab
	for k in 6:
		var parte: int = idx.call({"modelo": "pedra", "nome": "", "props": {"posicao": l_cobra + Vector3(4.0 - 0.8 * (k + 1), 0, 0)}})
		ligs.append({"tipo": "corda", "a": parte, "b": antes, "ancora": [l_cobra.x + 4.0 - 0.8 * k, 0.0, l_cobra.z], "comprimento": 0.8})
		antes = parte
	w["ligacoes"] = ligs
	var orb := CowCaminho.novo("cmh_cobra", "Volta da cobra", "orbita")
	orb["centro"] = [l_cobra.x, 0.0, l_cobra.z]
	orb["raio"] = 4.0
	w["caminhos"] = (w.get("caminhos", []) as Array) + [orb]
	var gc := CowGrafo.new()
	gc.id = "cobra"
	gc.nome = "Cabeça da cobra anda na volta"
	var nc := gc.novo_no("ev.nascer", {}, Vector2(40, 60))
	var sc := gc.novo_no("esp.seguir_caminho", {"caminho": "Volta da cobra", "velocidade": 2.0, "repetir": "repetir"}, Vector2(280, 60))
	gc.ligar(nc, "então", sc, ">")
	p.regras["cobra"] = gc
	_modelo(p, "cabeca_cobra", "Cabeça de cobra", str(p.modelos["pedra"].get("aparencia", "")), [], ["cobra"])
	ents[cab]["modelo"] = "cabeca_cobra"
	# as teclas (regra do Mundo): as ligações têm os números na ordem em que o mundo as tem
	var g := CowGrafo.new()
	g.id = "mecanismos"
	g.nome = "Mecanismos: teclas"
	var y := 40.0
	var acoes := [["1", "fis.motor", {"ligação": 1.0, "velocidade": 90.0, "força": 300.0}], ["2", "fis.motor", {"ligação": 1.0, "velocidade": -90.0, "força": 300.0}],
		["3", "fis.motor", {"ligação": 2.0, "velocidade": 0.0, "força": 0.0}], ["4", "fis.motor", {"ligação": 2.0, "velocidade": -40.0, "força": 400.0}],
		["5", "fis.pistao", {"ligação": 3.0, "até": 1.0, "velocidade": 1.5}], ["6", "fis.pistao", {"ligação": 3.0, "até": 0.0, "velocidade": 1.5}],
		["7", "fis.desligar", {"ligação": 7.0}]]
	for a: Array in acoes:
		var t := g.novo_no("ev.tecla", {"tecla": a[0]}, Vector2(40, y))
		var o := g.novo_no(str(a[1]), a[2], Vector2(280, y))
		g.ligar(t, "então", o, ">")
		y += 110.0
	p.regras["mecanismos"] = g
	(p.modelos[CowProjeto.MUNDO]["regras"] as Array).append("mecanismos")
	var td := CowTela.nova("mecanismos_hud", "Mecanismos (dica)")
	var tx := CowTela.elemento("texto", "dica")
	tx["ancora"] = "topo"
	tx["pos"] = [0.0, 16.0]
	tx["tam"] = [1500.0, 34.0]
	tx["alinhar"] = "meio"
	tx["fonte"] = 19.0
	tx["texto"] = "1/2 abre e fecha a porta · 3/4 baixa e levanta a ponte · 5/6 elevador · 7 solta a armadilha da corrente"
	td["elementos"] = [tx]
	p.telas["mecanismos_hud"] = td
