class_name CowCriacao
## As peças das telas de criação de personagem (e de qualquer tela que escolhe coisas): o seletor (setas,
## lista ou cores), o contador de pontos (atributos) e o campo de texto (nome). Cada um muda a entidade de
## "De quem" do elemento (sem ligar: o jogador): uma propriedade, a aparência (corpo, raça), uma cor,
## um equipamento (cabelo, roupa, arma num encaixe), um material, um poder (numa lista) ou avisa um evento.
## Nada é fixo: os nomes, as opções e o que muda são do projeto.

const APLICA := [["propriedade", "Uma propriedade (classe, origem, raça...)"], ["aparencia", "A aparência (corpo, raça: a peça)"],
	["cor", "Uma cor (cabelo, pele, roupa)"], ["equipar", "Um equipamento num encaixe (cabelo, roupa, arma)"], ["material", "Um material"],
	["poder", "Um poder (entra numa lista)"], ["evento", "Avisa um evento com o valor"]]
const MODOS := [["setas", "Setas ◀ ▶"], ["lista", "Lista (botões)"], ["cores", "Cores (quadradinhos)"]]


## As opções escritas no elemento, uma por linha: "Nome = valor" (sem valor, o nome é o valor).
static func opcoes(el: Dictionary) -> Array:
	var r := []
	for linha: String in str(el.get("opcoes", "")).split("\n"):
		var t := linha.strip_edges()
		if t == "":
			continue
		if t.contains("="):
			r.append([t.get_slice("=", 0).strip_edges(), t.get_slice("=", 1).strip_edges()])
		else:
			r.append([t, t])
	return r


static func _valor(v: String) -> Variant:
	if v.is_valid_float():
		return v.to_float()
	return v


## Qual opção está escolhida agora (guardada na entidade, em "_escolha_<id do elemento>").
static func atual(e: CowEntidade, el: Dictionary) -> int:
	if e == null:
		return 0
	return int(e.props.get("_escolha_" + str(el.get("id", "")), 0))


## Escolhe a opção "i" e muda a entidade.
static func escolher(sim: CowSim, e: CowEntidade, el: Dictionary, i: int) -> void:
	var ops := opcoes(el)
	if e == null or ops.is_empty():
		return
	i = posmod(i, ops.size())
	var antes := atual(e, el)
	sim.mudar(e, "_escolha_" + str(el.get("id", "")), float(i))
	var v: Variant = _valor(str(ops[i][1]))
	var alvo := str(el.get("alvo", ""))
	match str(el.get("aplica", "propriedade")):
		"propriedade":
			sim.mudar(e, alvo if alvo != "" else "classe", v)
		"aparencia":
			sim.mudar(e, "aparencia", str(v))
		"cor":
			var t: Dictionary = (e.props.get("troca_tinta", {}) as Dictionary).duplicate() if e.props.get("troca_tinta") is Dictionary else {}
			var de := int(alvo.to_float()) if alvo.is_valid_float() else 0
			if int(float(str(v))) == de:
				t.erase(str(de))
			else:
				t[str(de)] = int(float(str(v)))
			sim.mudar(e, "troca_tinta", t)
		"equipar":
			var eq: Dictionary = (e.props.get("equipar", {}) as Dictionary).duplicate() if e.props.get("equipar") is Dictionary else {}
			if str(v) == "" or str(v).to_lower() == "nada":
				eq.erase(alvo)
			else:
				eq[alvo] = str(v)
			sim.mudar(e, "equipar", eq)
		"material":
			var tm: Dictionary = (e.props.get("troca_material", {}) as Dictionary).duplicate() if e.props.get("troca_material") is Dictionary else {}
			var de_m := Catalogo.id_de(alvo)
			var para_m := Catalogo.id_de(str(v))
			if de_m > 0 and para_m > 0:
				if de_m == para_m:
					tm.erase(str(de_m))
				else:
					tm[str(de_m)] = para_m
				sim.mudar(e, "troca_material", tm)
		"poder":
			var prop := alvo if alvo != "" else "poderes"
			var l: Array = (sim.ler(e, prop) as Array).duplicate() if sim.ler(e, prop) is Array else []
			# a opção de antes sai (este seletor escolhe um poder)
			if antes != i and antes < ops.size():
				l.erase(_valor(str(ops[antes][1])))
			if not l.has(v):
				l.append(v)
			sim.mudar(e, prop, l)
		"evento":
			sim.emitir(alvo if alvo != "" else "escolheu", v, {"elemento": str(el.get("id", "")), "nome": str(ops[i][0])})


## O contador (atributo com pontos): +1 ou -1 na propriedade, dentro de mínimo e máximo, gastando e
## devolvendo pontos de "pontos" (vazio = sem limite de pontos).
static func contar(sim: CowSim, e: CowEntidade, el: Dictionary, d: int) -> void:
	if e == null:
		return
	var prop := str(el.get("alvo", "forca"))
	var v := float(sim.ler(e, prop)) if sim.ler(e, prop) is float else float(el.get("minimo", 0.0))
	var mn := float(el.get("minimo", 0.0))
	var mx := float(el.get("maximo", 10.0))
	var pool := str(el.get("pontos", ""))
	# sem a propriedade dos pontos na entidade, não há limite
	var tem_pool := pool != "" and sim.ler(e, pool) is float
	var livres := float(sim.ler(e, pool)) if tem_pool else INF
	if d > 0 and (v >= mx or livres < 1.0):
		return
	if d < 0 and v <= mn:
		return
	sim.mudar(e, prop, v + d)
	if tem_pool:
		sim.mudar(e, pool, livres - d)


## O texto do campo (nome): letras entram, Backspace apaga, até "maximo" letras.
static func escrever(sim: CowSim, e: CowEntidade, el: Dictionary, ev: InputEventKey) -> void:
	if e == null:
		return
	var prop := str(el.get("alvo", "nome"))
	var t := str(sim.ler(e, prop)) if sim.ler(e, prop) != null else ""
	if prop == "nome":
		t = e.nome
	if ev.keycode == KEY_BACKSPACE:
		t = t.left(maxi(t.length() - 1, 0))
	elif ev.unicode >= 32 and t.length() < int(el.get("maximo", 20.0)):
		t += char(ev.unicode)
	else:
		return
	if prop == "nome":
		e.nome = t
		sim.mudados[e.id] = true
	else:
		sim.mudar(e, prop, t)


## Uma tela pronta de criação de personagem, para mexer à vontade (nada nela é obrigatório): o retrato
## que gira (só com o personagem), o nome, seletores (corpo, cores, cabeça, classe, origem, poder), atributos com pontos e o
## botão de começar. "corpos" e "cabecas": [[nome, peça]]; "cores": [[rótulo, tinta de, [tintas]]].
static func tela_pronta(id: String, corpos: Array, cores: Array, cabecas: Array, encaixe := "cabeça", so_modelo := "") -> Dictionary:
	var t := CowTela.nova(id, "Criação de personagem")
	t["bloqueia"] = true
	t["camada"] = 10.0
	var els: Array = t["elementos"]
	var fundo := CowTela.elemento("painel", "fundo")
	fundo["ancora"] = "centro"
	fundo["pos"] = [-590.0, -330.0]
	fundo["tam"] = [1180.0, 660.0]
	fundo["fundo"] = "#11131acc"
	fundo["borda"] = "#f2b84b66"
	els.append(fundo)
	var titulo := CowTela.elemento("texto", "titulo")
	titulo["ancora"] = "centro"
	titulo["pos"] = [-560.0, -315.0]
	titulo["tam"] = [700.0, 44.0]
	titulo["texto"] = "Crie seu personagem"
	titulo["fonte"] = 30.0
	titulo["cor"] = "#f2b84b"
	els.append(titulo)
	var retrato := CowTela.elemento("camera", "retrato")
	retrato["ancora"] = "centro"
	retrato["pos"] = [-560.0, -260.0]
	retrato["tam"] = [380.0, 470.0]
	retrato["camera"] = "Retrato"
	retrato["girar"] = 30.0
	retrato["quadros"] = 30.0
	retrato["luz"] = "simples"
	retrato["raio"] = 8.0
	retrato["so_modelos"] = so_modelo  # só o personagem no retrato (sem as árvores e casas de trás)
	els.append(retrato)
	var nome := CowTela.elemento("campo", "nome")
	nome["ancora"] = "centro"
	nome["pos"] = [-560.0, 222.0]
	nome["tam"] = [380.0, 64.0]
	els.append(nome)
	# a coluna do meio: corpo, cores, cabeça
	var y := -260.0
	var meio: Array = []
	if not corpos.is_empty():
		var s := CowTela.elemento("seletor", "corpo")
		s["texto"] = "Corpo"
		s["aplica"] = "aparencia"
		s["alvo"] = ""
		s["opcoes"] = "\n".join(corpos.map(func(c: Array) -> String: return "%s = %s" % [c[0], c[1]]))
		meio.append(s)
	for c: Array in cores:
		var sc := CowTela.elemento("seletor", "cor_" + str(c[1]))
		sc["texto"] = str(c[0])
		sc["aplica"] = "cor"
		sc["alvo"] = str(c[1])
		sc["modo"] = "cores"
		sc["opcoes"] = "\n".join((c[2] as Array).map(func(i: int) -> String: return "%s = %d" % [str(Catalogo.tinta(i).get("nome", i)), i]))
		meio.append(sc)
	if not cabecas.is_empty():
		var se := CowTela.elemento("seletor", "na_cabeca")
		se["texto"] = "Na cabeça"
		se["aplica"] = "equipar"
		se["alvo"] = encaixe
		se["opcoes"] = "\n".join(cabecas.map(func(c: Array) -> String: return "%s = %s" % [c[0], c[1]]))
		meio.append(se)
	for s2: Dictionary in meio:
		s2["ancora"] = "centro"
		s2["pos"] = [-160.0, y]
		s2["tam"] = [360.0, 70.0]
		els.append(s2)
		y += 80.0
	# a coluna da direita: classe, origem, poder, atributos
	var classe := CowTela.elemento("seletor", "classe")
	classe["texto"] = "Classe"
	classe["opcoes"] = "Guerreiro\nMago\nLadino\nCaçador"
	var origem := CowTela.elemento("seletor", "origem")
	origem["texto"] = "Origem"
	origem["alvo"] = "origem"
	origem["modo"] = "lista"
	origem["opcoes"] = "Vila\nMontanha\nFloresta"
	var poder := CowTela.elemento("seletor", "poder")
	poder["texto"] = "Poder inicial"
	poder["aplica"] = "poder"
	poder["alvo"] = "poderes"
	poder["opcoes"] = "Bola de fogo\nCura\nInvisibilidade\nSalto duplo"
	var y2 := -260.0
	for s3: Dictionary in [classe, origem, poder]:
		s3["ancora"] = "centro"
		s3["pos"] = [230.0, y2]
		s3["tam"] = [360.0, 70.0]
		els.append(s3)
		y2 += 80.0
	var pontos := CowTela.elemento("texto", "pontos")
	pontos["ancora"] = "centro"
	pontos["pos"] = [240.0, y2 + 4.0]
	pontos["tam"] = [340.0, 30.0]
	pontos["texto"] = "Pontos para distribuir: {pontos_livres}"
	pontos["fonte"] = 18.0
	pontos["cor"] = "#f2b84b"
	els.append(pontos)
	y2 += 40.0
	for a: Array in [["Força", "forca"], ["Agilidade", "agilidade"], ["Inteligência", "inteligencia"], ["Vigor", "vigor"]]:
		var ct := CowTela.elemento("contador", "attr_" + str(a[1]))
		ct["texto"] = str(a[0])
		ct["alvo"] = str(a[1])
		ct["ancora"] = "centro"
		ct["pos"] = [230.0, y2]
		ct["tam"] = [360.0, 44.0]
		els.append(ct)
		y2 += 50.0
	var resumo := CowTela.elemento("texto", "resumo")
	resumo["ancora"] = "centro"
	resumo["pos"] = [-160.0, 236.0]
	resumo["tam"] = [380.0, 40.0]
	resumo["texto"] = "{nome}: {classe} de {origem}"
	resumo["fonte"] = 18.0
	resumo["cor"] = "#d9d9cc"
	els.append(resumo)
	var ir := CowTela.elemento("botao", "comecar")
	ir["ancora"] = "centro"
	ir["pos"] = [330.0, 230.0]
	ir["tam"] = [260.0, 56.0]
	ir["texto"] = "Começar"
	ir["clique"] = {"acao": "fechar", "alvo": ""}
	els.append(ir)
	# as posições acima são do canto de cima à esquerda, contadas do meio da tela
	for el: Dictionary in els:
		if el["ancora"] == "centro":
			el["ancora"] = "meio"
			el["pos"] = [float(el["pos"][0]) + float(el["tam"][0]) * 0.5, float(el["pos"][1]) + float(el["tam"][1]) * 0.5]
	return t
