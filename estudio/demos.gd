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
		"turnos":
			_turnos(p)
		"criacao":
			_criacao(p)
		"ia":
			_mentes_exemplo(p)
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


# --- combate por turnos ---------------------------------------------------------------------------

## Combate por turnos feito só com as caixinhas de Turnos, Dados, Coleções e Telas: dois heróis (você escolhe
## a ação nos botões) contra dois monstros (atacam sozinhos), em ordem de iniciativa; acaba quando sobra
## um lado. Tudo é editável: vida, ataque, iniciativa, quem joga, as ações e a tela.
static func _turnos(p: CowProjeto) -> void:
	var b := _base(p)
	_abrir_espaco(p, [b + Vector3(0, 0, 3)], 6.0)
	var ents := _ents(p)
	_modelo(p, "lutador", "Lutador", "", [_pr("vida", "num", 20.0), _pr("ataque", "num", 5.0), _pr("iniciativa", "num", 5.0), _pr("grupo", "texto", "")])
	var tipos := [["cavaleiro", "Cavaleiro", {15: 18, 16: 19, 25: 20}, 32.0, 7.0, 6.0, "heróis", Vector3(-2, 0, 0)],
		["arqueira", "Arqueira", {15: 13, 16: 14, 25: 12}, 22.0, 9.0, 8.0, "heróis", Vector3(-2, 0, 2.5)],
		["goblin", "Goblin", {15: 9, 16: 10, 25: 8}, 18.0, 5.0, 7.0, "monstros", Vector3(3, 0, 0)],
		["ogro", "Ogro", {15: 3, 16: 4, 25: 2}, 40.0, 9.0, 3.0, "monstros", Vector3(3, 0, 2.5)]]
	for t: Array in tipos:
		var m := _modelo(p, str(t[0]), str(t[1]), _recolorir(p, "guerreiro", str(t[0]), t[2]), [_pr("vida", "num", t[3]), _pr("ataque", "num", t[4]), _pr("iniciativa", "num", t[5]), _pr("grupo", "texto", t[6])])
		m["herda"] = "lutador"
		ents.append({"modelo": str(t[0]), "nome": str(t[1]), "props": {"posicao": b + Vector3(0, 0, 3) + (t[7] as Vector3), "giro": 90.0 if str(t[6]) == "heróis" else 270.0}})
	# a regra do Mundo
	var g := CowGrafo.new()
	g.id = "turnos"
	g.nome = "Combate por turnos"
	# 1. começa: a fila com todos os lutadores, por iniciativa, acaba quando sobrar um lado
	var nasce := g.novo_no("ev.nascer", {}, Vector2(40, 40))
	var esp := g.novo_no("ctl.esperar", {"segundos": 1.0}, Vector2(260, 40))
	var todos := g.novo_no("ent.todas", {"modelo": "Lutador"}, Vector2(260, 150))
	var cria := g.novo_no("tur.criar", {"fila": "Combate", "ordenar por": "iniciativa", "modo": "um por vez", "propriedade do grupo": "grupo", "acabar quando sobrar um grupo": true}, Vector2(500, 40))
	g.ligar(nasce, "então", esp, ">")
	g.ligar(esp, "depois", cria, ">")
	g.ligar(todos, "lista", cria, "participantes")
	# 2. a vez de alguém: herói abre os botões; monstro ataca sozinho um herói qualquer e passa
	var vez := g.novo_no("ev.vez", {}, Vector2(40, 300))
	var gr := g.novo_no("dado.ler", {"propriedade": "grupo"}, Vector2(260, 400))
	var eh := g.novo_no("log.comparar", {"comparação": "=", "b": "heróis"}, Vector2(480, 400))
	var se := g.novo_no("ctl.se", {}, Vector2(700, 300))
	var guarda := g.novo_no("dado.mudar", {"propriedade": "vez_de"}, Vector2(920, 260))
	var mundo1 := g.novo_no("ent.mundo", {}, Vector2(700, 200))
	var abre := g.novo_no("ui.abrir", {"tela": "Ações do herói"}, Vector2(1140, 260))
	g.ligar(vez, "então", se, ">")
	g.ligar(vez, "quem", gr, "entidade")
	g.ligar(gr, "valor", eh, "a")
	g.ligar(eh, "sim", se, "condição")
	g.ligar(se, "sim", guarda, ">")
	g.ligar(mundo1, "mundo", guarda, "entidade")
	g.ligar(vez, "quem", guarda, "valor")
	g.ligar(guarda, "então", abre, ">")
	var esp2 := g.novo_no("ctl.esperar", {"segundos": 0.8}, Vector2(920, 420))
	var herois := g.novo_no("tur.participantes", {"fila": "Combate", "grupo": "heróis"}, Vector2(920, 540))
	var alvo := g.novo_no("col.sortear", {}, Vector2(1140, 540))
	var atk := g.novo_no("dado.ler", {"propriedade": "ataque"}, Vector2(1140, 640))
	var neg := g.novo_no("mat.multiplicar", {"b": -1.0}, Vector2(1360, 640))
	var dano := g.novo_no("dado.somar", {"propriedade": "vida"}, Vector2(1360, 420))
	var num := g.novo_no("ui.numero", {"cor": "#ff5544"}, Vector2(1580, 420))
	# o sorteio vai para "alvo" no Mundo (cada caixinha que lê o sorteio sortearia de novo)
	var mundo_a := g.novo_no("ent.mundo", {}, Vector2(1140, 740))
	var guarda_a := g.novo_no("dado.mudar", {"propriedade": "alvo"}, Vector2(1140, 420))
	var le_a := g.novo_no("dado.ler", {"propriedade": "alvo"}, Vector2(1360, 740))
	g.ligar(se, "não", esp2, ">")
	g.ligar(herois, "lista", alvo, "lista")
	g.ligar(esp2, "depois", guarda_a, ">")
	g.ligar(mundo_a, "mundo", guarda_a, "entidade")
	g.ligar(alvo, "item", guarda_a, "valor")
	g.ligar(mundo_a, "mundo", le_a, "entidade")
	g.ligar(vez, "quem", atk, "entidade")
	g.ligar(atk, "valor", neg, "a")
	g.ligar(guarda_a, "então", dano, ">")
	g.ligar(le_a, "valor", dano, "entidade")
	g.ligar(neg, "resultado", dano, "quanto")
	g.ligar(dano, "então", num, ">")
	g.ligar(le_a, "valor", num, "entidade")
	g.ligar(neg, "resultado", num, "texto")
	var morre := _cair_se_acabou(g, dano, le_a, Vector2(1800, 420))
	var passa := g.novo_no("tur.passar", {"fila": "Combate"}, Vector2(2240, 420))
	g.ligar(morre, "depois", passa, ">")
	# 3. os botões do herói: atacar (um monstro qualquer), defender (+3 de vida) ou passar
	var ev_at := g.novo_no("ev.receber", {"evento": "atacar"}, Vector2(40, 820))
	var fecha := g.novo_no("ui.fechar", {"tela": "Ações do herói"}, Vector2(260, 820))
	var mundo2 := g.novo_no("ent.mundo", {}, Vector2(40, 940))
	var quem := g.novo_no("dado.ler", {"propriedade": "vez_de"}, Vector2(260, 940))
	var monstros := g.novo_no("tur.participantes", {"fila": "Combate", "grupo": "monstros"}, Vector2(480, 1040))
	var alvo2 := g.novo_no("col.sortear", {}, Vector2(700, 1040))
	var atk2 := g.novo_no("dado.ler", {"propriedade": "ataque"}, Vector2(480, 940))
	var neg2 := g.novo_no("mat.multiplicar", {"b": -1.0}, Vector2(700, 940))
	var dano2 := g.novo_no("dado.somar", {"propriedade": "vida"}, Vector2(920, 820))
	var num2 := g.novo_no("ui.numero", {"cor": "#ffcc44"}, Vector2(1140, 820))
	var guarda_b := g.novo_no("dado.mudar", {"propriedade": "alvo"}, Vector2(480, 820))
	var le_b := g.novo_no("dado.ler", {"propriedade": "alvo"}, Vector2(920, 1040))
	g.ligar(ev_at, "então", fecha, ">")
	g.ligar(fecha, "então", guarda_b, ">")
	g.ligar(mundo2, "mundo", guarda_b, "entidade")
	g.ligar(monstros, "lista", alvo2, "lista")
	g.ligar(alvo2, "item", guarda_b, "valor")
	g.ligar(mundo2, "mundo", le_b, "entidade")
	g.ligar(guarda_b, "então", dano2, ">")
	g.ligar(mundo2, "mundo", quem, "entidade")
	g.ligar(quem, "valor", atk2, "entidade")
	g.ligar(atk2, "valor", neg2, "a")
	g.ligar(le_b, "valor", dano2, "entidade")
	g.ligar(neg2, "resultado", dano2, "quanto")
	g.ligar(dano2, "então", num2, ">")
	g.ligar(le_b, "valor", num2, "entidade")
	g.ligar(neg2, "resultado", num2, "texto")
	var morre2 := _cair_se_acabou(g, dano2, le_b, Vector2(1360, 820))
	var passa2 := g.novo_no("tur.passar", {"fila": "Combate"}, Vector2(1800, 820))
	g.ligar(morre2, "depois", passa2, ">")
	var ev_def := g.novo_no("ev.receber", {"evento": "defender"}, Vector2(40, 1200))
	var fecha3 := g.novo_no("ui.fechar", {"tela": "Ações do herói"}, Vector2(260, 1200))
	var cura := g.novo_no("dado.somar", {"propriedade": "vida", "quanto": 3.0}, Vector2(480, 1200))
	var passa3 := g.novo_no("tur.passar", {"fila": "Combate"}, Vector2(700, 1200))
	g.ligar(ev_def, "então", fecha3, ">")
	g.ligar(fecha3, "então", cura, ">")
	g.ligar(quem, "valor", cura, "entidade")
	g.ligar(cura, "então", passa3, ">")
	# 4. o fim
	var fim := g.novo_no("ev.fim_turnos", {}, Vector2(40, 1360))
	var msg := g.novo_no("ui.abrir", {"tela": "Fim do combate"}, Vector2(260, 1360))
	g.ligar(fim, "então", msg, ">")
	p.regras["turnos"] = g
	(p.modelos[CowProjeto.MUNDO]["regras"] as Array).append("turnos")
	# as telas: a ordem dos turnos sempre; os botões quando é a vez de um herói
	var hud := CowTela.nova("turnos_hud", "Ordem dos turnos")
	var ordem := CowTela.elemento("turnos", "ordem")
	ordem["ancora"] = "topo"
	ordem["pos"] = [0.0, 16.0]
	ordem["tam"] = [620.0, 70.0]
	hud["elementos"] = [ordem]
	p.telas["turnos_hud"] = hud
	var acoes := CowTela.nova("acoes_heroi", "Ações do herói")
	acoes["comeca_aberta"] = false
	var els := []
	var i := 0
	for bt: Array in [["Atacar", "atacar"], ["Defender (+3 de vida)", "defender"]]:
		var e := CowTela.elemento("botao", "b_" + str(bt[1]))
		e["ancora"] = "baixo"
		e["pos"] = [-180.0 + 360.0 * i, 40.0]
		e["tam"] = [320.0, 64.0]
		e["texto"] = bt[0]
		e["clique"] = {"acao": "evento", "alvo": bt[1]}
		els.append(e)
		i += 1
	acoes["elementos"] = els
	p.telas["acoes_heroi"] = acoes
	var tf := CowTela.nova("fim_combate", "Fim do combate")
	tf["comeca_aberta"] = false
	var tt := CowTela.elemento("texto", "fim")
	tt["ancora"] = "meio"
	tt["pos"] = [0.0, 0.0]
	tt["tam"] = [700.0, 80.0]
	tt["alinhar"] = "meio"
	tt["fonte"] = 48.0
	tt["texto"] = "Fim do combate!"
	tf["elementos"] = [tt]
	p.telas["fim_combate"] = tf


## Depois do dano: se a vida acabou, a coisa sai (e a fila pula ela). Devolve a última caixinha (um
## "Esperar": siga pela porta "depois").
static func _cair_se_acabou(g: CowGrafo, depois: String, alvo: String, pos: Vector2) -> String:
	var vida := g.novo_no("dado.ler", {"propriedade": "vida"}, pos + Vector2(0, 120))
	var acabou := g.novo_no("log.comparar", {"comparação": "≤", "b": 0.0}, pos + Vector2(220, 120))
	var se := g.novo_no("ctl.se", {}, pos)
	var some := g.novo_no("ent.destruir", {}, pos + Vector2(220, -80))
	var junta := g.novo_no("ctl.esperar", {"segundos": 0.3}, pos + Vector2(220, 0))
	g.ligar(alvo, "valor", vida, "entidade")
	g.ligar(vida, "valor", acabou, "a")
	g.ligar(acabou, "sim", se, "condição")
	g.ligar(depois, "então", se, ">")
	g.ligar(se, "sim", some, ">")
	g.ligar(alvo, "valor", some, "entidade")
	g.ligar(some, "então", junta, ">")
	g.ligar(se, "não", junta, ">")
	return junta


# --- criação de personagem ----------------------------------------------------------------------

## A tela de criação (a "Tela pronta" do espaço Telas) com três corpos feitos a partir do guerreiro
## (humano, anão de barba, gigante), três coisas para a cabeça, cores de cabelo, pele e roupa, e uma
## regra no herói que o deixa parado até apertar "Começar".
static func _criacao(p: CowProjeto) -> void:
	var base := Modelo.abrir(str(p.pecas.get("guerreiro", "")))
	if base == null:
		return
	_peca(p, "anao", _esticar(base, 6, 18, 0.5, true))
	_peca(p, "gigante", _esticar(base, 6, 18, 1.6, false))
	for pc: String in ["guerreiro", "anao", "gigante"]:
		var m := Modelo.abrir(str(p.pecas[pc]))
		var topo := -999
		for c: Vector3i in m.cubos:
			topo = maxi(topo, c.y)
		var esq: Dictionary = p.esqueletos.get(pc, CowEsqueleto.novo(m.cubos))
		if CowEsqueleto.encaixe(esq, "cabeça").is_empty():
			CowEsqueleto.adicionar_encaixe(esq, "cabeça", CowEsqueleto.RAIZ, Vector3(0.0, float(topo), -0.5))
		p.esqueletos[pc] = esq
	_peca(p, "chapeu_palha", _chapeu("palha"))
	_peca(p, "chapeu_mago", _chapeu("mago"))
	_peca(p, "coroa", _chapeu("coroa"))
	# o herói ganha o que a tela mexe (tudo pode ser apagado ou mudado)
	var heroi: Dictionary = p.modelos.get("heroi", {})
	var props: Array = heroi.get("propriedades", [])
	for pr: Dictionary in [_pr("pontos_livres", "num", 6.0), _pr("forca", "num", 3.0), _pr("agilidade", "num", 3.0), _pr("inteligencia", "num", 3.0), _pr("vigor", "num", 3.0),
			_pr("classe", "texto", "Guerreiro"), _pr("origem", "texto", "Vila"), _pr("poderes", "lista", ["Bola de fogo"])]:
		props.append(pr)
	# a regra: parado até começar
	var g := CowGrafo.new()
	g.id = "criacao_heroi"
	g.nome = "Esperar a criação"
	var nasce := g.novo_no("ev.nascer", {}, Vector2(40, 40))
	var para := g.novo_no("tur.pausar", {"pausar": true}, Vector2(280, 40))
	var eu := g.novo_no("ent.eu", {}, Vector2(40, 160))
	g.ligar(nasce, "então", para, ">")
	g.ligar(eu, "eu", para, "entidade ou lista")
	var ouve := g.novo_no("ev.receber", {"evento": "comecar_aventura"}, Vector2(40, 280))
	var solta := g.novo_no("tur.pausar", {"pausar": false}, Vector2(280, 280))
	var eu2 := g.novo_no("ent.eu", {}, Vector2(40, 400))
	var fecha := g.novo_no("ui.fechar", {"tela": "Criação de personagem"}, Vector2(520, 280))
	g.ligar(ouve, "então", solta, ">")
	g.ligar(eu2, "eu", solta, "entidade ou lista")
	g.ligar(solta, "então", fecha, ">")
	p.regras["criacao_heroi"] = g
	(heroi.get("regras", []) as Array).append("criacao_heroi")
	var t := CowCriacao.tela_pronta("criacao", [["Humano", "guerreiro"], ["Anão", "anao"], ["Gigante", "gigante"]],
		[["Cabelo", 16, [16, 4, 20, 7, 0, 14]], ["Pele", 11, [11, 10, 12, 22, 24]], ["Roupa", 15, [15, 26, 22, 27, 7, 2]]],
		[["Nada", "nada"], ["Chapéu de palha", "chapeu_palha"], ["Chapéu de mago", "chapeu_mago"], ["Coroa", "coroa"]], "cabeça", str(heroi.get("nome", "Herói")))
	for el: Dictionary in t["elementos"]:
		if str(el["id"]) == "comecar":
			el["clique"] = {"acao": "evento", "alvo": "comecar_aventura"}
	p.telas["criacao"] = t


## Uma cópia da peça com a faixa de alturas [de, ate) encolhida ou esticada (fator), e barba opcional
## (da cor do cabelo, a tinta 16).
static func _esticar(m: Modelo, de: int, ate: int, fator: float, barba: bool) -> Modelo:
	var cubos := m.cubos.duplicate()
	if barba:
		var frente := {}
		for c: Vector3i in cubos:
			if c.y >= 32:
				var k := Vector2i(c.x, c.y)
				frente[k] = maxi(int(frente.get(k, -999)), c.z)
		for y in range(31, 40):
			var meia := 1 + (y - 31) / 2
			for x in range(-meia - 1, meia + 1):
				var fz: int = frente.get(Vector2i(x, y), frente.get(Vector2i(x, 39), 2))
				for dz in 2:
					cubos[Vector3i(x, y, fz + 1 + dz)] = Modelo.valor(2, 16)
	var n := Modelo.new()
	n.nome = m.nome
	n.vox = m.vox
	var extra := int(round((ate - de) * fator)) - (ate - de)
	for c: Vector3i in cubos:
		var v: int = cubos[c]
		if c.y < de:
			n.cubos[c] = v
		elif c.y >= ate:
			n.cubos[Vector3i(c.x, c.y + extra, c.z)] = v
		else:
			var y0 := de + int(floor((c.y - de) * fator))
			var y1 := maxi(de + int(floor((c.y - de + 1) * fator)), y0 + 1)
			for y in range(y0, y1):
				n.cubos[Vector3i(c.x, y, c.z)] = v
	return n


## Coisas para a cabeça, de cubinhos (o pé da peça fica no encaixe).
static func _chapeu(qual: String) -> Modelo:
	var m := Modelo.new()
	match qual:
		"palha":
			for x in range(-9, 9):
				for z in range(-9, 9):
					if Vector2(x + 0.5, z + 0.5).length() < 9.2:
						m.cubos[Vector3i(x, 0, z)] = Modelo.valor(5, 7 if (x + z) % 3 != 0 else 8)
			for y in range(1, 6):
				for x in range(-5, 5):
					for z in range(-5, 5):
						if Vector2(x + 0.5, z + 0.5).length() < 5.4 - y * 0.25:
							m.cubos[Vector3i(x, y, z)] = Modelo.valor(5, 19 if y == 1 else 7)
		"mago":
			for x in range(-8, 8):
				for z in range(-8, 8):
					if Vector2(x + 0.5, z + 0.5).length() < 8.0:
						m.cubos[Vector3i(x, 0, z)] = Modelo.valor(2, 27)
			for y in range(1, 20):
				var r := 5.6 * (1.0 - y / 21.0) + 0.6
				var dx := int(round(pow(y / 19.0, 2.0) * -4.0))
				for x in range(-6, 6):
					for z in range(-6, 6):
						if Vector2(x + 0.5 - dx, z + 0.5).length() < r:
							m.cubos[Vector3i(x, y, z)] = Modelo.valor(2, 7 if y == 2 else 27)
		"coroa":
			for x in range(-5, 5):
				for z in range(-5, 5):
					var borda := x == -5 or x == 4 or z == -5 or z == 4
					if not borda:
						continue
					for y in 3:
						m.cubos[Vector3i(x, y, z)] = Modelo.valor(1, 6)
					if (x + z) % 2 == 0:
						m.cubos[Vector3i(x, 3, z)] = Modelo.valor(1, 6)
						m.cubos[Vector3i(x, 4, z)] = Modelo.valor(1, 6)
					if y_joia(x, z):
						m.cubos[Vector3i(x, 1, z)] = Modelo.valor(1, 14)
	return m


static func y_joia(x: int, z: int) -> bool:
	return (x == -1 or x == 0) and (z == -5 or z == 4) or (z == -1 or z == 0) and (x == -5 or x == 4)


# --- mentes de exemplo ---------------------------------------------------------------------------

static func _t(entrada: String, campo: String, valor_campo: Variant, comparar: String, valor: float) -> Dictionary:
	var t := CowDecisao.teste_novo(entrada)
	if campo != "":
		t[campo] = valor_campo
	t["comparar"] = comparar
	t["valor"] = valor
	if entrada == "lembranca":
		t["medida"] = "tem"
	return t


static func _ac(m: Dictionary, estado: String, dura := 0.0, mover := "nada", alvo := "", chegar := 1.5, vel := 0.0) -> Dictionary:
	var n := CowDecisao.no(m, "acao")
	n["estado"] = estado
	n["dura"] = dura
	n["mover"] = {"para": mover, "modelo": alvo if mover in ["modelo", "longe", "percebido"] else "", "assunto": alvo if mover == "lembranca" else "", "chegar": chegar, "velocidade": vel}
	return n


static func _nf(m: Dictionary, tipo: String, nome: String, filhos: Array, campos := {}) -> Dictionary:
	var n := CowDecisao.no(m, tipo)
	n["nome"] = nome
	n["filhos"] = filhos
	n.merge(campos, true)
	return n


static func _cond(m: Dictionary, t: Dictionary) -> Dictionary:
	var n := CowDecisao.no(m, "condicao")
	n["teste"] = t
	return n


## Uma regra para cada ação do plano: ao entrar no estado, espera, muda as propriedades e termina a
## ação ("Terminar ação"); "depois": mais mudanças depois de tantos segundos (o mundo volta ao começo).
static func _regra_acoes(g: CowGrafo, acoes: Array) -> void:
	var y := 40.0
	for a: Array in acoes:
		var ev := g.novo_no("ev.entrar_estado", {"estado": str(a[0])}, Vector2(40, y))
		var es := g.novo_no("ctl.esperar", {"segundos": float(a[1])}, Vector2(280, y))
		g.ligar(ev, "então", es, ">")
		var ult := es
		var porta := "depois"
		var x := 500.0
		for mu: Array in a[2]:
			var no := g.novo_no("dado.somar" if bool(mu[2]) else "dado.mudar", {"propriedade": str(mu[0]), "quanto" if bool(mu[2]) else "valor": mu[1]}, Vector2(x, y))
			g.ligar(ult, porta, no, ">")
			ult = no
			porta = "então"
			x += 220.0
		if a.size() > 4:
			var em := g.novo_no("com.emitir", {"evento": str(a[4])}, Vector2(x, y))
			g.ligar(ult, porta, em, ">")
			ult = em
			porta = "então"
			x += 220.0
		var fim := g.novo_no("ia.terminar", {"deu certo": true}, Vector2(x, y))
		g.ligar(ult, porta, fim, ">")
		if a.size() > 3 and not (a[3] as Array).is_empty():
			var es2 := g.novo_no("ctl.esperar", {"segundos": float(a[3][0])}, Vector2(x + 220.0, y))
			g.ligar(fim, "então", es2, ">")
			var ult2 := es2
			var porta2 := "depois"
			var x2 := x + 440.0
			for mu2: Array in a[3][1]:
				var no2 := g.novo_no("dado.mudar", {"propriedade": str(mu2[0]), "valor": mu2[1]}, Vector2(x2, y))
				g.ligar(ult2, porta2, no2, ">")
				ult2 = no2
				porta2 = "então"
				x2 += 220.0
		y += 140.0


static func _bicho(qual: String) -> Modelo:
	var m := Modelo.new()
	var bola := func(c: Vector3, r: Vector3, mat: int, tinta: int) -> void:
		for x in range(int(floor(c.x - r.x)), int(ceil(c.x + r.x)) + 1):
			for y in range(int(floor(c.y - r.y)), int(ceil(c.y + r.y)) + 1):
				for z in range(int(floor(c.z - r.z)), int(ceil(c.z + r.z)) + 1):
					var d := Vector3((x + 0.5 - c.x) / r.x, (y + 0.5 - c.y) / r.y, (z + 0.5 - c.z) / r.z)
					if d.length_squared() <= 1.0:
						m.cubos[Vector3i(x, y, z)] = Modelo.valor(mat, tinta)
	var caixa := func(a: Vector3i, b: Vector3i, mat: int, tinta: int) -> void:
		for x in range(a.x, b.x):
			for y in range(a.y, b.y):
				for z in range(a.z, b.z):
					m.cubos[Vector3i(x, y, z)] = Modelo.valor(mat, tinta)
	match qual:
		"coelho":
			bola.call(Vector3(0, 5, 0), Vector3(4, 4, 6), 6, 18)
			bola.call(Vector3(0, 9.5, 5.5), Vector3(3.2, 3.2, 3.5), 6, 18)
			for sx: int in [-2, 1]:
				caixa.call(Vector3i(sx, 11, 4), Vector3i(sx + 1, 18, 6), 6, 18)
				caixa.call(Vector3i(sx, 12, 5), Vector3i(sx + 1, 17, 6), 6, 13)
			for sx2: int in [-2, 1]:
				caixa.call(Vector3i(sx2, 10, 8), Vector3i(sx2 + 1, 11, 9), 6, 4)
			bola.call(Vector3(0, 6, -6), Vector3(1.8, 1.8, 1.8), 6, 0)
			caixa.call(Vector3i(-1, 8, 8), Vector3i(1, 9, 9), 6, 13)
		"lobo":
			caixa.call(Vector3i(-4, 8, -12), Vector3i(4, 16, 10), 6, 2)
			caixa.call(Vector3i(-3, 7, -10), Vector3i(3, 8, 8), 6, 1)
			for p: Vector2i in [Vector2i(-3, -9), Vector2i(1, -9), Vector2i(-3, 6), Vector2i(1, 6)]:
				caixa.call(Vector3i(p.x, 0, p.y), Vector3i(p.x + 2, 8, p.y + 2), 6, 3)
			caixa.call(Vector3i(-3, 12, 9), Vector3i(3, 19, 15), 6, 2)
			caixa.call(Vector3i(-2, 12, 15), Vector3i(2, 15, 19), 6, 1)
			caixa.call(Vector3i(-1, 14, 19), Vector3i(1, 15, 20), 6, 4)
			for ex: int in [-3, 2]:
				caixa.call(Vector3i(ex, 19, 10), Vector3i(ex + 1, 22, 12), 6, 3)
			for ox: int in [-3, 2]:
				caixa.call(Vector3i(ox, 17, 15), Vector3i(ox + 1, 18, 16), 6, 7)
			for k in 8:
				caixa.call(Vector3i(-1, 14 - k / 2, -12 - k), Vector3i(1, 16 - k / 2, -11 - k), 6, 2 if k < 6 else 1)
		"capim":
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			for i in 14:
				var x := rng.randi_range(-4, 4)
				var z := rng.randi_range(-4, 4)
				var alto := rng.randi_range(3, 8)
				for y in alto:
					m.cubos[Vector3i(x + (y / 3) * (1 if x >= 0 else -1), y, z)] = Modelo.valor(6, 22 if y < alto - 2 else 21)
		"marco":
			caixa.call(Vector3i(0, 0, 0), Vector3i(2, 34, 2), 5, 19)
			caixa.call(Vector3i(2, 26, 0), Vector3i(10, 33, 1), 2, 15)
		"banca":
			for c: Vector2i in [Vector2i(-13, -7), Vector2i(11, -7), Vector2i(-13, 5), Vector2i(11, 5)]:
				caixa.call(Vector3i(c.x, 0, c.y), Vector3i(c.x + 2, 32, c.y + 2), 5, 19)
			caixa.call(Vector3i(-13, 14, -7), Vector3i(13, 16, 7), 5, 18)
			for x in range(-15, 15):
				caixa.call(Vector3i(x, 32, -9), Vector3i(x + 1, 34, 9), 2, 15 if (x + 15) / 3 % 2 == 0 else 0)
			for i in 6:
				caixa.call(Vector3i(-10 + i * 4, 16, -3), Vector3i(-8 + i * 4, 18, -1), 6, [7, 14, 22, 17, 14, 7][i])
		"horta":
			caixa.call(Vector3i(-16, 0, -12), Vector3i(16, 1, 12), 4, 20)
			for z in range(-10, 11, 4):
				for x in range(-14, 15, 3):
					caixa.call(Vector3i(x, 1, z), Vector3i(x + 1, 3 + (x + z + 40) % 3, z + 1), 6, 22)
		"bau":
			caixa.call(Vector3i(-6, 0, -4), Vector3i(6, 8, 4), 5, 19)
			for x2: int in [-6, 5]:
				caixa.call(Vector3i(x2, 0, -4), Vector3i(x2 + 1, 8, 4), 1, 6)
			caixa.call(Vector3i(-1, 4, 4), Vector3i(1, 6, 5), 1, 6)
	return m


static func _mentes_exemplo(p: CowProjeto) -> void:
	var b := _base(p)
	var c0 := b + Vector3(0, 0, 8)
	_abrir_espaco(p, [c0, c0 + Vector3(12, 0, 0), c0 + Vector3(-12, 0, 0), c0 + Vector3(0, 0, 12), c0 + Vector3(12, 0, 12), c0 + Vector3(-12, 0, 12)], 9.0)
	var ents := _ents(p)
	for pc: String in ["coelho", "lobo", "capim", "marco", "banca", "horta", "bau"]:
		_peca(p, pc, _bicho(pc))
	var base := Modelo.abrir(str(p.pecas.get("guerreiro", "")))
	if base:
		_peca(p, "goblin", _esticar(base, 6, 18, 0.5, false))
		_recolorir(p, "goblin", "goblin", {11: 22, 15: 20, 16: 4, 25: 19})
	_recolorir(p, "guerreiro", "comerciante", {15: 27, 25: 20, 16: 4})
	_recolorir(p, "guerreiro", "fazendeiro", {15: 22, 25: 19, 16: 7})
	_recolorir(p, "guerreiro", "guarda", {15: 26, 16: 20})
	var lugar := func(dx: float, dz: float) -> Vector3: return c0 + Vector3(dx, 0, dz)
	# os modelos (as coisas do cenário não pensam)
	for x: Array in [["capim", "Capim", "capim"], ["marco_a", "Marco A", "marco"], ["marco_b", "Marco B", "marco"], ["banca", "Banca", "banca"], ["horta", "Horta", "horta"], ["bau", "Baú", "bau"]]:
		_modelo(p, str(x[0]), str(x[1]), str(x[2]), [])
	# 1. coelho: árvore com "Por nota" (pontuação dentro da árvore): fugir, comer, descansar
	var mc := CowMente.nova("coelho", "Coelho")
	mc["decisao"] = "arvore"
	mc["pensar"] = 0.3
	mc["necessidades"] = [{"nome": "fome", "inicio": 20.0, "por_hora": 25.0, "min": 0.0, "max": 100.0}]
	mc["percepcao"].merge({"ver": 10.0, "angulo": 300.0, "ouvir": 4.0, "percebe": ["lobo"]}, true)
	var fugir := _ac(mc, "fugir", 0.0, "longe", "Lobo", 2.0, 5.0)
	fugir["nome"] = "Fugir do lobo"
	fugir["peso"] = 3.0
	var cd := CowMente.consideracao("distancia")
	cd.merge({"modelo": "Lobo", "de": 0.0, "ate": 8.0, "curva": "desce"}, true)
	fugir["consideracoes"] = [cd]
	var mudar_fome := CowDecisao.no(mc, "mudar")
	mudar_fome.merge({"prop": "fome", "valor": "0"}, true)
	var comer := _nf(mc, "sequencia", "Comer", [_ac(mc, "ir_ao_capim", 0.0, "modelo", "Capim", 0.8, 2.0), _ac(mc, "comer", 3.0), mudar_fome])
	var cf := CowMente.consideracao("propriedade")
	cf.merge({"prop": "fome", "de": 30.0, "ate": 90.0}, true)
	comer["consideracoes"] = [cf]
	var desc := _ac(mc, "descansar", 4.0)
	desc["peso"] = 0.15
	mc["arvore"] = _nf(mc, "pontuacao", "O que importa mais", [fugir, comer, desc])
	p.mentes["coelho"] = mc
	_modelo(p, "coelho", "Coelho", "coelho", [])["mente"] = "coelho"
	# 2. lobo: árvore com prioridades, recarga, tempo máximo, aviso e memória (lembra onde viu)
	var ml := CowMente.nova("lobo", "Lobo")
	ml["decisao"] = "arvore"
	ml["pensar"] = 0.3
	ml["percepcao"].merge({"ver": 14.0, "angulo": 200.0, "ouvir": 5.0, "percebe": ["coelho"], "lembrar": true, "lembrar_por": 25.0}, true)
	var avisar := CowDecisao.no(ml, "sinal")
	avisar.merge({"evento": "barulho", "todos": true, "nome": "Uivar"}, true)
	var cacar := _nf(ml, "sequencia", "Caçar", [_cond(ml, _t("percebidos", "modelo", "Coelho", "≥", 1.0)), avisar,
		_nf(ml, "limite_tempo", "", [_ac(ml, "cacar", 0.0, "percebido", "Coelho", 1.0, 4.5)], {"segundos": 8.0}), _ac(ml, "comer", 2.0)])
	var procurar := _nf(ml, "sequencia", "Procurar", [_cond(ml, _t("lembranca", "assunto", "viu Coelho", "≥", 1.0)), _ac(ml, "procurar", 0.0, "lembranca", "viu Coelho", 1.5, 2.5), _ac(ml, "farejar", 2.0)])
	var foge := _nf(ml, "sequencia", "Fugir do guarda", [_cond(ml, _t("distancia", "modelo", "Guarda", "≤", 4.0)), _ac(ml, "fugir", 0.0, "longe", "Guarda", 2.0, 4.5)])
	var ronda := _nf(ml, "sequencia", "Rondar o capim", [_ac(ml, "rondar", 0.0, "modelo", "Capim", 4.0, 1.8), _ac(ml, "descansar", 4.0)])
	ml["arvore"] = _nf(ml, "seletor", "Lobo", [foge, _nf(ml, "recarga", "", [cacar], {"segundos": 6.0}), procurar, ronda])
	p.mentes["lobo"] = ml
	_modelo(p, "lobo", "Lobo", "lobo", [])["mente"] = "lobo"
	# 3. comerciante: máquina de estados pela hora, com fuga de qualquer estado
	var mm := CowMente.nova("comerciante", "Comerciante")
	mm["decisao"] = "estados"
	mm["percepcao"].merge({"ver": 10.0, "percebe": ["lobo"]}, true)
	var dormir := CowDecisao.estado_novo("Dormir")
	dormir["mover"] = {"para": "modelo", "modelo": "Casa", "chegar": 2.5, "velocidade": 2.0}
	var abrir := CowDecisao.estado_novo("Abrir a banca")
	abrir["estado"] = "abrir_banca"
	abrir["mover"] = {"para": "modelo", "modelo": "Banca", "chegar": 1.6, "velocidade": 2.0}
	var vender := CowDecisao.estado_novo("Vender")
	var fechar := CowDecisao.estado_novo("Fechar")
	fechar["dura"] = 3.0
	var fugir_c := CowDecisao.estado_novo("Fugir")
	fugir_c["mover"] = {"para": "longe", "modelo": "Lobo", "chegar": 3.0, "velocidade": 4.0}
	var t_ab := CowDecisao.transicao_nova("Abrir a banca")
	t_ab["se"] = [_t("hora", "", null, "≥", 7.0), _t("hora", "", null, "<", 19.0)]
	dormir["transicoes"] = [t_ab]
	var t_v := CowDecisao.transicao_nova("Vender")
	t_v["se"] = [_t("fim", "assunto", "sucesso", "≥", 1.0)]
	abrir["transicoes"] = [t_v]
	var t_f := CowDecisao.transicao_nova("Fechar")
	t_f["se"] = [_t("hora", "", null, "≥", 19.0)]
	vender["transicoes"] = [t_f]
	var t_d := CowDecisao.transicao_nova("Dormir")
	t_d["se"] = [_t("fim", "assunto", "qualquer", "≥", 1.0)]
	fechar["transicoes"] = [t_d]
	var t_volta := CowDecisao.transicao_nova("Abrir a banca")
	t_volta["se"] = [_t("percebidos", "modelo", "Lobo", "<", 1.0)]
	t_volta["depois"] = 3.0
	fugir_c["transicoes"] = [t_volta]
	var t_lobo := CowDecisao.transicao_nova("Fugir")
	t_lobo["se"] = [_t("percebidos", "modelo", "Lobo", "≥", 1.0)]
	t_lobo["prioridade"] = 10.0
	var i := 0
	for st: Dictionary in [dormir, abrir, vender, fechar, fugir_c]:
		st["pos"] = [[40.0, 90.0], [300.0, 90.0], [560.0, 90.0], [560.0, 260.0], [300.0, 260.0]][i]
		i += 1
	mm["estados"] = {"inicial": "Abrir a banca", "lista": [dormir, abrir, vender, fechar, fugir_c], "qualquer": [t_lobo]}
	p.mentes["comerciante"] = mm
	_modelo(p, "comerciante", "Comerciante", "comerciante", [])["mente"] = "comerciante"
	# 4. fazendeiro: plano (GOAP) com 8 ações e regras que fazem cada uma
	var mf := CowMente.nova("fazendeiro", "Fazendeiro")
	mf["decisao"] = "plano"
	var pf: Dictionary = mf["plano"]
	pf["profundidade"] = 10.0
	pf["fatos"] = [{"nome": "perto_de_casa", "teste": _t("distancia", "modelo", "Casa", "≤", 3.0)}, {"nome": "perto_da_horta", "teste": _t("distancia", "modelo", "Horta", "≤", 2.5)},
		{"nome": "perto_da_banca", "teste": _t("distancia", "modelo", "Banca", "≤", 2.5)}, {"nome": "tem_semente", "teste": _t("propriedade", "prop", "sementes", "≥", 1.0)},
		{"nome": "plantado", "teste": _t("propriedade", "prop", "plantado", "≥", 1.0)}, {"nome": "regado", "teste": _t("propriedade", "prop", "regado", "≥", 1.0)},
		{"nome": "colhido", "teste": _t("propriedade", "prop", "colheita", "≥", 1.0)}, {"nome": "vendido", "teste": _t("propriedade", "prop", "vendeu", "≥", 1.0)}]
	for ft: Dictionary in pf["fatos"]:
		if str(ft["teste"].get("entrada", "")) == "distancia":
			ft["teste"]["ate"] = 30.0
	var acf := []
	for a: Array in [["ir_para_casa", "", "perto_de_casa", "Casa", 2.0], ["ir_para_horta", "", "perto_da_horta", "Horta", 1.5], ["ir_para_banca", "", "perto_da_banca", "Banca", 1.5],
			["pegar_semente", "perto_de_casa", "tem_semente", "", 0.0], ["plantar", "perto_da_horta, tem_semente", "plantado, não tem_semente", "", 0.0],
			["regar", "perto_da_horta, plantado", "regado", "", 0.0], ["colher", "perto_da_horta, regado", "colhido", "", 0.0], ["vender", "perto_da_banca, colhido", "vendido, não colhido", "", 0.0]]:
		var ac := CowDecisao.acao_plano(str(a[0]))
		ac["precisa"] = a[1]
		ac["faz"] = a[2]
		ac["custo"] = 2.0 if str(a[3]) != "" else 1.0
		if str(a[3]) != "":
			ac["mover"] = {"para": "modelo", "modelo": a[3], "chegar": a[4], "velocidade": 2.2}
		acf.append(ac)
	pf["acoes"] = acf
	pf["objetivos"] = [{"nome": "Ganhar a vida", "quer": "vendido", "peso": 1.0, "consideracoes": []}]
	p.mentes["fazendeiro"] = mf
	var gfz := CowGrafo.new()
	gfz.id = "fazendeiro_faz"
	gfz.nome = "O que o fazendeiro faz"
	_regra_acoes(gfz, [["pegar_semente", 1.5, [["sementes", 1.0, false]]], ["plantar", 2.0, [["plantado", 1.0, false], ["sementes", 0.0, false]]],
		["regar", 2.0, [["regado", 1.0, false]]], ["colher", 2.0, [["colheita", 1.0, false], ["plantado", 0.0, false], ["regado", 0.0, false]]],
		["vender", 2.0, [["dinheiro", 10.0, true], ["colheita", 0.0, false], ["vendeu", 1.0, false]], [20.0, [["vendeu", 0.0]]]]])
	p.regras["fazendeiro_faz"] = gfz
	var mdf := _modelo(p, "fazendeiro", "Fazendeiro", "fazendeiro", [_pr("sementes", "num", 0.0), _pr("plantado", "num", 0.0), _pr("regado", "num", 0.0), _pr("colheita", "num", 0.0), _pr("vendeu", "num", 0.0), _pr("dinheiro", "num", 0.0)], ["fazendeiro_faz"])
	mdf["mente"] = "fazendeiro"
	# 5. guarda: estados com uma árvore dentro (patrulha), sinal de barulho e lembrança
	var mg := CowMente.nova("guarda", "Guarda")
	mg["decisao"] = "estados"
	mg["percepcao"].merge({"ver": 12.0, "angulo": 160.0, "percebe": ["lobo", "goblin"]}, true)
	var pat := CowDecisao.estado_novo("Patrulhar")
	pat["dentro"] = "arvore"
	pat["arvore"] = _nf(mg, "repetir", "Ronda", [_nf(mg, "sequencia", "Ida e volta", [_ac(mg, "ir_marco_a", 0.0, "modelo", "Marco A", 1.2, 1.8), _nf(mg, "esperar", "", [], {"segundos": 2.0}),
		_ac(mg, "ir_marco_b", 0.0, "modelo", "Marco B", 1.2, 1.8), _nf(mg, "esperar", "", [], {"segundos": 2.0})])], {"vezes": 0.0})
	var per := CowDecisao.estado_novo("Perseguir")
	per["mover"] = {"para": "percebido", "modelo": "Lobo", "chegar": 1.5, "velocidade": 3.5}
	var pre := CowDecisao.estado_novo("Prender")
	pre["mover"] = {"para": "percebido", "modelo": "Goblin", "chegar": 1.2, "velocidade": 3.5}
	var inv := CowDecisao.estado_novo("Investigar")
	inv["mover"] = {"para": "lembranca", "assunto": "barulho", "chegar": 2.0, "velocidade": 2.8}
	inv["limite"] = 12.0
	var olhar := CowDecisao.estado_novo("Olhar em volta")
	olhar["dura"] = 3.0
	var t1 := CowDecisao.transicao_nova("Perseguir")
	t1["se"] = [_t("percebidos", "modelo", "Lobo", "≥", 1.0)]
	t1["prioridade"] = 2.0
	var t2 := CowDecisao.transicao_nova("Prender")
	t2["se"] = [_t("percebidos", "modelo", "Goblin", "≥", 1.0)]
	t2["prioridade"] = 1.0
	t2["depois"] = 5.0  # voltou a patrulhar: dá um tempo antes de correr atrás do goblin de novo
	var t3 := CowDecisao.transicao_nova("Investigar")
	t3["se"] = [_t("sinal", "assunto", "barulho", "≤", 3.0)]
	pat["transicoes"] = [t1, t2, t3]
	var t4 := CowDecisao.transicao_nova("Olhar em volta")
	t4["se"] = [_t("percebidos", "modelo", "Lobo", "<", 1.0)]
	t4["depois"] = 2.0
	var chegou := CowDecisao.transicao_nova("Olhar em volta")
	chegou["se"] = [_t("fim", "assunto", "qualquer", "≥", 1.0)]
	var desiste := CowDecisao.transicao_nova("Olhar em volta")
	desiste["depois"] = 8.0
	per["transicoes"] = [t4, chegou, desiste]
	var t5 := CowDecisao.transicao_nova("Olhar em volta")
	t5["se"] = [_t("percebidos", "modelo", "Goblin", "<", 1.0)]
	t5["depois"] = 2.0
	var desiste2 := CowDecisao.transicao_nova("Patrulhar")
	desiste2["depois"] = 6.0
	pre["transicoes"] = [t5, chegou.duplicate(true), desiste2]
	var t6 := CowDecisao.transicao_nova("Olhar em volta")
	t6["se"] = [_t("fim", "assunto", "qualquer", "≥", 1.0)]
	var t6b := t1.duplicate(true)
	inv["transicoes"] = [t6, t6b]
	var t7 := CowDecisao.transicao_nova("Patrulhar")
	t7["se"] = [_t("fim", "assunto", "qualquer", "≥", 1.0)]
	var t1b := t1.duplicate(true)
	t1b["depois"] = 1.5
	var t2b := t2.duplicate(true)
	t2b["depois"] = 1.5
	olhar["transicoes"] = [t7, t1b, t2b]
	i = 0
	for st2: Dictionary in [pat, per, pre, inv, olhar]:
		st2["pos"] = [[300.0, 70.0], [30.0, 220.0], [150.0, 390.0], [580.0, 220.0], [470.0, 390.0]][i]
		i += 1
	mg["estados"] = {"inicial": "Patrulhar", "lista": [pat, per, pre, inv, olhar], "qualquer": []}
	p.mentes["guarda"] = mg
	var ggu := CowGrafo.new()
	ggu.id = "guarda_ouve"
	ggu.nome = "O guarda ouve barulho"
	var ouve := ggu.novo_no("ev.receber", {"evento": "barulho"}, Vector2(40, 40))
	var lem := ggu.novo_no("ia.lembrar", {"assunto": "barulho", "por": 20.0}, Vector2(300, 40))
	var sin := ggu.novo_no("ia.sinal", {"sinal": "barulho"}, Vector2(560, 40))
	var onde := ggu.novo_no("esp.posicao", {}, Vector2(300, 180))
	ggu.ligar(ouve, "então", lem, ">")
	ggu.ligar(ouve, "origem", onde, "entidade")
	ggu.ligar(onde, "ponto", lem, "valor")  # lembra o lugar do barulho (não quem fez: ele pode ter ido embora)
	ggu.ligar(lem, "então", sin, ">")
	p.regras["guarda_ouve"] = ggu
	_modelo(p, "guarda", "Guarda", "guarda", [], ["guarda_ouve"])["mente"] = "guarda"
	# 6. guerreiro: árvore de combate (recuar com vida baixa, atacar com recarga, vigiar)
	var mw := CowMente.nova("guerreiro_mente", "Guerreiro")
	mw["decisao"] = "arvore"
	mw["pensar"] = 0.2
	mw["percepcao"].merge({"ver": 12.0, "angulo": 220.0, "percebe": ["lobo"]}, true)
	var cura := CowDecisao.no(mw, "mudar")
	cura.merge({"prop": "vida", "valor": "100"}, true)
	var recuar := _nf(mw, "sequencia", "Recuar e curar", [_cond(mw, _t("propriedade", "prop", "vida", "≤", 30.0)), _ac(mw, "recuar", 0.0, "longe", "Lobo", 3.0, 4.0), _ac(mw, "curar", 4.0), cura])
	var golpe := _ac(mw, "golpe", 0.6)
	var lutar := _nf(mw, "sequencia", "Lutar", [_cond(mw, _t("percebidos", "modelo", "Lobo", "≥", 1.0)), _ac(mw, "avancar", 0.0, "percebido", "Lobo", 1.4, 3.0),
		_nf(mw, "recarga", "", [golpe], {"segundos": 1.5})])
	(lutar["filhos"][1] as Dictionary)["limite"] = 6.0
	mw["arvore"] = _nf(mw, "seletor", "Guerreiro", [recuar, lutar, _ac(mw, "vigiar")])
	p.mentes["guerreiro_mente"] = mw
	_modelo(p, "guerreiro_ex", "Guerreiro", "guerreiro", [_pr("vida", "num", 100.0)])["mente"] = "guerreiro_mente"
	# 7. goblin: plano com risco (o medo dele decide se distrai o guarda ou rouba correndo) e memória
	var mgb := CowMente.nova("goblin", "Goblin")
	mgb["decisao"] = "plano"
	mgb["tracos"] = [{"nome": "medo", "de": 0.0, "ate": 100.0}]
	mgb["percepcao"].merge({"ver": 12.0, "percebe": ["guarda"], "lembrar": true, "lembrar_por": 20.0}, true)
	var pg: Dictionary = mgb["plano"]
	pg["risco_prop"] = "medo"
	pg["fatos"] = [{"nome": "tem_pedra", "teste": _t("propriedade", "prop", "pedras", "≥", 1.0)}, {"nome": "guarda_longe", "teste": _t("distancia", "modelo", "Guarda", "≥", 8.0)},
		{"nome": "perto_do_bau", "teste": _t("distancia", "modelo", "Baú", "≤", 2.0)}, {"nome": "roubou", "teste": _t("propriedade", "prop", "ouro", "≥", 1.0)}]
	for ft2: Dictionary in pg["fatos"]:
		if str(ft2["teste"].get("entrada", "")) == "distancia":
			ft2["teste"]["ate"] = 30.0
	var acg := []
	for a2: Array in [["pegar_pedra", "", "tem_pedra", 2.0, 0.0, "Pedra"], ["jogar_pedra", "tem_pedra", "guarda_longe, não tem_pedra", 1.0, 0.0, ""], ["ir_ao_bau", "", "perto_do_bau", 2.0, 0.0, "Baú"],
			["roubar", "perto_do_bau, guarda_longe", "roubou", 1.0, 0.0, ""], ["roubar_correndo", "perto_do_bau", "roubou", 1.0, 2.0, ""], ["correr", "", "guarda_longe", 0.5, 0.0, "-Guarda"]]:
		var ac2 := CowDecisao.acao_plano(str(a2[0]))
		ac2["precisa"] = a2[1]
		ac2["faz"] = a2[2]
		ac2["custo"] = a2[3]
		ac2["risco"] = a2[4]
		if str(a2[5]).begins_with("-"):
			ac2["mover"] = {"para": "longe", "modelo": str(a2[5]).substr(1), "chegar": 1.5, "velocidade": 4.0}
		elif str(a2[5]) != "":
			ac2["mover"] = {"para": "modelo", "modelo": a2[5], "chegar": 1.5, "velocidade": 2.6}
		acg.append(ac2)
	pg["acoes"] = acg
	var perto_g := CowMente.consideracao("distancia")
	perto_g.merge({"modelo": "Guarda", "de": 2.0, "ate": 7.0, "curva": "desce"}, true)
	pg["objetivos"] = [{"nome": "Roubar o baú", "quer": "roubou", "peso": 1.0, "consideracoes": []}, {"nome": "Não ser pego", "quer": "guarda_longe", "peso": 3.0, "consideracoes": [perto_g]}]
	p.mentes["goblin"] = mgb
	var ggb := CowGrafo.new()
	ggb.id = "goblin_faz"
	ggb.nome = "O que o goblin faz"
	_regra_acoes(ggb, [["pegar_pedra", 1.0, [["pedras", 1.0, false]]], ["jogar_pedra", 0.6, [["pedras", 0.0, false]], [], "barulho"],
		["roubar", 1.5, [["ouro", 1.0, false]], [25.0, [["ouro", 0.0]]]], ["roubar_correndo", 0.8, [["ouro", 1.0, false]], [25.0, [["ouro", 0.0]]]]])
	p.regras["goblin_faz"] = ggb
	_modelo(p, "goblin", "Goblin", "goblin", [_pr("pedras", "num", 0.0), _pr("ouro", "num", 0.0)], ["goblin_faz"])["mente"] = "goblin"
	# onde fica cada um
	var por := func(modelo: String, nome: String, pos: Vector3, giro := 0.0) -> void:
		ents.append({"modelo": modelo, "nome": nome, "props": {"posicao": pos, "giro": giro}})
	for k in 6:
		por.call("capim", "", lugar.call(10.0 + (k % 3) * 3.0, -4.0 + (k / 3) * 5.0))
	for k2 in 4:
		por.call("coelho", "", lugar.call(13.0 + (k2 % 2) * 2.0, -1.0 + (k2 / 2) * 2.5), 90.0 * k2)
	por.call("lobo", "Lobo", lugar.call(-2.0, 18.0), 90.0)
	por.call("banca", "", lugar.call(-6.0, -6.0))
	por.call("casa", "", lugar.call(-16.0, -10.0))
	por.call("comerciante", "Marta (comerciante)", lugar.call(-6.0, -3.5))
	por.call("horta", "", lugar.call(-14.0, 6.0))
	por.call("fazendeiro", "Jonas (fazendeiro)", lugar.call(-10.0, 2.0))
	por.call("marco_a", "", lugar.call(-1.0, -9.0))
	por.call("marco_b", "", lugar.call(2.0, 14.0))
	por.call("guarda", "Guarda", lugar.call(2.0, 6.0))
	por.call("guerreiro_ex", "Guerreiro", lugar.call(6.0, 12.0), 180.0)
	por.call("bau", "", lugar.call(-4.0, -12.0))
	por.call("pedra", "", lugar.call(-14.0, -18.0))
	por.call("goblin", "Goblin", lugar.call(-18.0, -16.0), 45.0)
