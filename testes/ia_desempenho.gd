extends SceneTree
## Mede quanto as mentes pesam com centenas e milhares de entidades (sem desenhar: só a simulação), nos
## quatro jeitos de decidir (testes/medir_ia.gd, mais antigo, mede só a pontuação).
## Rodar: godot --headless --path . -s testes/ia_desempenho.gd
## Para cada jeito de decidir e cada quantidade: 10 s de jogo a 60 quadros por segundo; mostra a média
## e o pior quadro (ms). A densidade fica igual (uma entidade a cada 25 m²), então mais entidades =
## mundo maior.

const QUANTOS := [100, 500, 1000, 2000, 5000]


func _initialize() -> void:
	print("jeito, entidades, média ms/quadro, pior ms, decisões por segundo")
	for jeito: String in ["pontuacao", "arvore", "estados", "plano", "misto"]:
		for n: int in QUANTOS:
			_medir(jeito, n, 0)
	print("com orçamento (no máximo 150 mentes decidem por quadro):")
	for jeito2: String in ["arvore", "misto"]:
		_medir(jeito2, 5000, 150)
	quit()


func _teste(entrada: String, campo: String, valor_campo: Variant, comparar: String, valor: float) -> Dictionary:
	var t := CowDecisao.teste_novo(entrada)
	if campo != "":
		t[campo] = valor_campo
	t["comparar"] = comparar
	t["valor"] = valor
	return t


func _acao(m: Dictionary, estado: String, dura: float, mover := "nada", alvo := "") -> Dictionary:
	var a := CowDecisao.no(m, "acao")
	a["estado"] = estado
	a["dura"] = dura
	a["mover"] = {"para": mover, "modelo": alvo, "assunto": "", "chegar": 1.0, "velocidade": 2.0}
	return a


func _mente(jeito: String) -> Dictionary:
	var m := CowMente.nova(jeito, jeito)
	m["pensar"] = 0.5
	m["necessidades"] = [{"nome": "fome", "inicio": 20.0, "por_hora": 30.0, "min": 0.0, "max": 100.0}]
	m["percepcao"].merge({"ver": 12.0, "angulo": 140.0, "ouvir": 4.0, "percebe": ["bicho"]}, true)
	m["decisao"] = jeito
	match jeito:
		"pontuacao":
			var comer := CowMente.comportamento("comer")
			var cf := CowMente.consideracao("propriedade")
			cf.merge({"prop": "fome", "de": 20.0, "ate": 80.0}, true)
			var cd := CowMente.consideracao("distancia")
			cd.merge({"modelo": "Comida", "de": 0.0, "ate": 15.0, "curva": "desce"}, true)
			comer["consideracoes"] = [cf, cd]
			var fugir := CowMente.comportamento("juntar")
			var cp := CowMente.consideracao("percebidos")
			cp.merge({"modelo": "Bicho", "ate": 5.0}, true)
			fugir["consideracoes"] = [cp]
			var vagar := CowMente.comportamento("vagar")
			vagar["peso"] = 0.2
			m["comportamentos"] = [comer, fugir, vagar]
		"arvore":
			var seq := CowDecisao.no(m, "sequencia")
			var c1 := CowDecisao.no(m, "condicao")
			c1["teste"] = _teste("propriedade", "prop", "fome", "≥", 60.0)
			var zera := CowDecisao.no(m, "mudar")
			zera.merge({"prop": "fome", "valor": "0"}, true)
			seq["filhos"] = [c1, _acao(m, "ir_comer", 0.0, "modelo", "Comida"), _acao(m, "comer", 1.0), zera]
			var seq2 := CowDecisao.no(m, "sequencia")
			var c2 := CowDecisao.no(m, "condicao")
			c2["teste"] = _teste("percebidos", "modelo", "Bicho", "≥", 3.0)
			seq2["filhos"] = [c2, _acao(m, "conversar", 2.0)]
			var raiz := CowDecisao.no(m, "seletor")
			raiz["filhos"] = [seq, seq2, _acao(m, "vagar", 3.0)]
			m["arvore"] = raiz
		"estados":
			var vag := CowDecisao.estado_novo("Vagar")
			vag["dura"] = 3.0
			var ir := CowDecisao.estado_novo("Ir comer")
			ir["mover"] = {"para": "modelo", "modelo": "Comida", "chegar": 1.0, "velocidade": 2.0}
			var com := CowDecisao.estado_novo("Comer")
			com["dura"] = 1.0
			var t1 := CowDecisao.transicao_nova("Ir comer")
			t1["se"] = [_teste("propriedade", "prop", "fome", "≥", 60.0)]
			vag["transicoes"] = [t1]
			var t2 := CowDecisao.transicao_nova("Comer")
			t2["se"] = [_teste("fim", "assunto", "qualquer", "≥", 1.0)]
			ir["transicoes"] = [t2]
			var t3 := CowDecisao.transicao_nova("Vagar")
			t3["se"] = [_teste("fim", "assunto", "qualquer", "≥", 1.0)]
			com["transicoes"] = [t3]
			var tq := CowDecisao.transicao_nova("Vagar")
			tq["se"] = [_teste("percebidos", "modelo", "Bicho", "≥", 6.0)]
			m["estados"] = {"inicial": "Vagar", "lista": [vag, ir, com], "qualquer": [tq]}
		"plano":
			var p: Dictionary = m["plano"]
			p["fatos"] = [{"nome": "perto", "teste": _teste("distancia", "modelo", "Comida", "≤", 1.5)}, {"nome": "com_fome", "teste": _teste("propriedade", "prop", "fome", "≥", 40.0)}]
			var a1 := CowDecisao.acao_plano("ir_comer")
			a1["faz"] = "perto"
			a1["mover"] = {"para": "modelo", "modelo": "Comida", "chegar": 1.0, "velocidade": 2.0}
			var a2 := CowDecisao.acao_plano("comer")
			a2["precisa"] = "perto"
			a2["faz"] = "não com_fome"
			a2["dura"] = 1.0
			p["acoes"] = [a1, a2]
			p["objetivos"] = [{"nome": "Matar a fome", "quer": "não com_fome", "peso": 1.0, "consideracoes": []}]
	return m


func _medir(jeito: String, n: int, orcamento: int) -> void:
	var p := CowProjeto.new()
	var jeitos: Array = ["pontuacao", "arvore", "estados", "plano"] if jeito == "misto" else [jeito]
	for j: String in jeitos:
		p.mentes[j] = _mente(j)
		var md := CowProjeto.novo_modelo_vazio("bicho_" + j, "Bicho " + j)
		md["mente"] = j
		md["herda"] = "bicho"
		p.modelos["bicho_" + j] = md
	p.modelos["bicho"] = CowProjeto.novo_modelo_vazio("bicho", "Bicho")
	p.modelos["comida"] = CowProjeto.novo_modelo_vazio("comida", "Comida")
	p.mundos["m"] = {"id": "m", "nome": "M", "entidades": []}
	p.mundo_inicial = "m"
	var s := CowSim.new(p, 1)
	s.iniciar("m")
	s.ia_por_quadro = orcamento
	var lado := sqrt(n * 25.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in n:
		var j2: String = jeitos[i % jeitos.size()]
		s.criar("bicho_" + j2, {"posicao": Vector3(rng.randf_range(0, lado), 0, rng.randf_range(0, lado)), "giro": rng.randf_range(0, 360), "fome": rng.randf_range(0, 100)})
	for i2 in maxi(n / 20, 5):
		s.criar("comida", {"posicao": Vector3(rng.randf_range(0, lado), 0, rng.randf_range(0, lado))})
	# aquece 1 s (todo mundo pensa a primeira vez) e mede 10 s
	for i3 in 60:
		s.avancar(1.0 / 60.0)
	var decisoes0 := _decisoes(s)
	var soma := 0.0
	var pior := 0.0
	var quadros := 600
	for i4 in quadros:
		var t0 := Time.get_ticks_usec()
		s.avancar(1.0 / 60.0)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		soma += ms
		pior = maxf(pior, ms)
	var dec := (_decisoes(s) - decisoes0) / 10.0
	print("%s, %d, %.2f, %.2f, %d%s" % [jeito, n, soma / quadros, pior, int(dec), " (orçamento %d)" % orcamento if orcamento > 0 else ""])


## Quantas vezes as mentes já pensaram (pela hora da última decisão de cada uma, contada por "ult").
func _decisoes(s: CowSim) -> float:
	var r := 0.0
	for e: CowEntidade in s._mentes.values():
		r += float(e.ia.get("_n", 0.0))
	return r
