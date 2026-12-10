class_name CowExemplos
## Monta o projeto de exemplo (projetos/exemplo) com caixinhas de verdade, sem nenhum código
## específico de fome, sede ou política no motor. É também o que os testes usam.


static func _pr(nome: String, tipo: String, inicial: Variant, mn: Variant = null, mx: Variant = null) -> Dictionary:
	var d := {"nome": nome, "tipo": tipo, "inicial": inicial}
	if mn != null:
		d["min"] = mn
	if mx != null:
		d["max"] = mx
	return d


static func projeto() -> CowProjeto:
	var p := CowProjeto.new()
	p.nome = "Exemplo"
	p.calendario["segundos_por_hora"] = 25.0
	_fome_e_sede(p)
	_crise(p)
	p.mundos["inicio"] = {"id": "inicio", "nome": "Início", "entidades": [
		{"modelo": "pessoa", "nome": "Ana", "props": {}},
		{"modelo": "pessoa", "nome": "Beto", "props": {}},
		{"modelo": "pessoa", "nome": "Caio", "props": {}},
		{"modelo": "vila", "nome": "Vale Seco", "props": {"chance_chuva": 0.0}},
		{"modelo": "vila", "nome": "Vale Verde", "props": {"chance_chuva": 100.0}},
	]}
	p.mundo_inicial = "inicio"
	# afasta as caixinhas para ficarem folgadas no quadro
	for g: CowGrafo in p.regras.values() + p.caixinhas.values():
		for no: Dictionary in g.nos.values():
			no["pos"] = [no["pos"][0] * 1.5, no["pos"][1] * 1.25]
	return p


static func _fome_e_sede(p: CowProjeto) -> void:
	var m := CowProjeto.novo_modelo_vazio("pessoa", "Pessoa")
	m["propriedades"] = [_pr("fome", "num", 0.0, 0.0, 100.0), _pr("sede", "num", 0.0, 0.0, 100.0), _pr("vida", "num", 100.0, 0.0, 100.0)]
	m["regras"] = ["fome_e_sede"]
	p.modelos["pessoa"] = m

	var g := CowGrafo.new()
	g.id = "fome_e_sede"
	g.nome = "Fome e sede"
	g.descricao = "A cada segundo a fome e a sede sobem. Cheias, tiram vida. Sem vida, a pessoa morre. Comer e beber baixam."
	var t := g.novo_no("ev.cada", {"segundos": 1.0}, Vector2(0, 0))
	var s1 := g.novo_no("dado.somar", {"propriedade": "fome", "quanto": 1.0}, Vector2(240, 0))
	var s2 := g.novo_no("dado.somar", {"propriedade": "sede", "quanto": 2.0}, Vector2(500, 0))
	var lf := g.novo_no("dado.ler", {"propriedade": "fome"}, Vector2(500, 220))
	var cf := g.novo_no("log.comparar", {"comparação": "≥", "b": 100.0}, Vector2(760, 220))
	var ls := g.novo_no("dado.ler", {"propriedade": "sede"}, Vector2(500, 380))
	var cs := g.novo_no("log.comparar", {"comparação": "≥", "b": 100.0}, Vector2(760, 380))
	var ou := g.novo_no("log.ou", {}, Vector2(1010, 300))
	var se1 := g.novo_no("ctl.se", {}, Vector2(1010, 0))
	var dano := g.novo_no("dado.somar", {"propriedade": "vida", "quanto": -5.0}, Vector2(1240, 0))
	var cv := g.novo_no("log.comparar", {"comparação": "≤", "b": 0.0}, Vector2(1500, 200))
	var se2 := g.novo_no("ctl.se", {}, Vector2(1500, 0))
	var reg := g.novo_no("com.registrar", {"texto": "morreu de fome ou de sede"}, Vector2(1740, 0))
	var des := g.novo_no("ent.destruir", {}, Vector2(1990, 0))
	g.ligar(t, "então", s1, ">")
	g.ligar(s1, "então", s2, ">")
	g.ligar(s2, "então", se1, ">")
	g.ligar(lf, "valor", cf, "a")
	g.ligar(ls, "valor", cs, "a")
	g.ligar(cf, "sim", ou, "a")
	g.ligar(cs, "sim", ou, "b")
	g.ligar(ou, "sim", se1, "condição")
	g.ligar(se1, "sim", dano, ">")
	g.ligar(dano, "então", se2, ">")
	g.ligar(dano, "novo", cv, "a")
	g.ligar(cv, "sim", se2, "condição")
	g.ligar(se2, "sim", reg, ">")
	g.ligar(reg, "então", des, ">")
	var com := g.novo_no("ev.receber", {"evento": "comer"}, Vector2(0, 560))
	var menos_fome := g.novo_no("dado.somar", {"propriedade": "fome", "quanto": -30.0}, Vector2(260, 560))
	g.ligar(com, "então", menos_fome, ">")
	var beb := g.novo_no("ev.receber", {"evento": "beber"}, Vector2(0, 760))
	var neg := g.novo_no("mat.multiplicar", {"b": -1.0}, Vector2(260, 860))
	var menos_sede := g.novo_no("dado.somar", {"propriedade": "sede"}, Vector2(500, 760))
	g.ligar(beb, "então", menos_sede, ">")
	g.ligar(beb, "valor", neg, "a")
	g.ligar(neg, "resultado", menos_sede, "quanto")
	p.regras[g.id] = g


static func _crise(p: CowProjeto) -> void:
	var m := CowProjeto.novo_modelo_vazio("vila", "Vila")
	m["propriedades"] = [
		_pr("chance_chuva", "num", 30.0, 0.0, 100.0), _pr("dias_sem_chuva", "num", 0.0, 0.0),
		_pr("producao", "num", 100.0, 0.0, 100.0), _pr("preco_comida", "num", 10.0, 0.0),
		_pr("insatisfacao", "num", 0.0, 0.0, 100.0), _pr("manifestando", "sim_nao", false),
		_pr("governo", "texto", "Conselho"), _pr("revoltas", "num", 0.0, 0.0)]
	m["regras"] = ["vida_da_vila"]
	p.modelos["vila"] = m
	p.modelos[CowProjeto.MUNDO]["propriedades"] = [_pr("revoltas_no_reino", "num", 0.0)]
	p.modelos[CowProjeto.MUNDO]["regras"] = ["reino"]

	# Caixinha de cálculo usada dentro da outra
	var pc := CowGrafo.new()
	pc.id = "preco_da_comida"
	pc.nome = "Preço da comida"
	pc.tipo = "caixinha"
	pc.descricao = "Quanto menos se produz, mais cara a comida. Com produção 100 o preço é 10."
	pc.categoria = "Economia"
	pc.fluxo = false
	pc.fluxo_saidas = []
	pc.entradas = [{"nome": "produção", "tipo": "num", "padrao": 100.0}]
	pc.saidas = [{"nome": "preço", "tipo": "num"}]
	var pe := pc.novo_no("cx.entrada", {}, Vector2(0, 0))
	var pf := pc.novo_no("mat.formula", {"fórmula": "10 * 100 / max(a, 10)"}, Vector2(260, 0))
	var ps := pc.novo_no("cx.saida", {}, Vector2(520, 0))
	pc.ligar(pe, "produção", pf, "a")
	pc.ligar(pf, "resultado", ps, "preço")
	p.caixinhas[pc.id] = pc

	# A caixinha "Crise climática"
	var g := CowGrafo.new()
	g.id = "crise_climatica"
	g.nome = "Crise climática"
	g.tipo = "caixinha"
	g.descricao = "Uma vez por dia: sem chuva por muito tempo, a produção cai, a comida encarece, o povo se irrita, protesta e pode derrubar o governo."
	g.categoria = "Política"
	g.cor = Color(0.85, 0.55, 0.30)
	g.entradas = [{"nome": "vila", "tipo": "entidade", "padrao": null}, {"nome": "dias para a seca", "tipo": "num", "padrao": 15.0}]
	g.saidas = []
	g.fluxo = true
	g.fluxo_saidas = ["depois", "revolta"]
	var en := g.novo_no("cx.entrada", {}, Vector2(0, 200))
	var lc := g.novo_no("dado.ler", {"propriedade": "chance_chuva"}, Vector2(240, 320))
	var sorte := g.novo_no("mat.sorte", {}, Vector2(480, 320))
	var se_chuva := g.novo_no("ctl.se", {}, Vector2(480, 120))
	var zera := g.novo_no("dado.mudar", {"propriedade": "dias_sem_chuva", "valor": 0.0}, Vector2(720, 0))
	var conta := g.novo_no("dado.somar", {"propriedade": "dias_sem_chuva", "quanto": 1.0}, Vector2(720, 200))
	var ld := g.novo_no("dado.ler", {"propriedade": "dias_sem_chuva"}, Vector2(960, 320))
	var cd := g.novo_no("log.comparar", {"comparação": ">"}, Vector2(1200, 320))
	var se_seca := g.novo_no("ctl.se", {}, Vector2(1200, 100))
	var cai := g.novo_no("dado.somar", {"propriedade": "producao", "quanto": -10.0}, Vector2(1440, 0))
	var sobe := g.novo_no("dado.somar", {"propriedade": "producao", "quanto": 5.0}, Vector2(1440, 200))
	var lp := g.novo_no("dado.ler", {"propriedade": "producao"}, Vector2(1680, 320))
	var cpreco := g.novo_no("cx:preco_da_comida", {}, Vector2(1920, 320))
	var preco := g.novo_no("dado.mudar", {"propriedade": "preco_comida"}, Vector2(1920, 100))
	var caro := g.novo_no("log.comparar", {"comparação": ">", "b": 20.0}, Vector2(2160, 320))
	var se_caro := g.novo_no("ctl.se", {}, Vector2(2160, 100))
	var irrita := g.novo_no("dado.somar", {"propriedade": "insatisfacao", "quanto": 5.0}, Vector2(2400, 0))
	var acalma := g.novo_no("dado.somar", {"propriedade": "insatisfacao", "quanto": -2.0}, Vector2(2400, 200))
	var li := g.novo_no("dado.ler", {"propriedade": "insatisfacao"}, Vector2(2640, 320))
	var cm := g.novo_no("log.comparar", {"comparação": "≥", "b": 60.0}, Vector2(2880, 320))
	var manif := g.novo_no("dado.mudar", {"propriedade": "manifestando"}, Vector2(2880, 100))
	var cr := g.novo_no("log.comparar", {"comparação": "≥", "b": 90.0}, Vector2(3120, 320))
	var se_rev := g.novo_no("ctl.se", {}, Vector2(3120, 100))
	var rev := g.novo_no("dado.somar", {"propriedade": "revoltas", "quanto": 1.0}, Vector2(3360, 0))
	var gov := g.novo_no("dado.mudar", {"propriedade": "governo", "valor": "Junta Revolucionária"}, Vector2(3600, 0))
	var calma := g.novo_no("dado.mudar", {"propriedade": "insatisfacao", "valor": 40.0}, Vector2(3840, 0))
	var s_rev := g.novo_no("cx.saida", {"porta": "revolta"}, Vector2(4080, 0))
	var s_ok := g.novo_no("cx.saida", {"porta": "depois"}, Vector2(3360, 220))
	for n in [lc, zera, conta, ld, cai, sobe, lp, preco, irrita, acalma, li, manif, rev, gov, calma]:
		g.ligar(en, "vila", n, "entidade")
	g.ligar(lc, "valor", sorte, "porcento")
	g.ligar(sorte, "sim", se_chuva, "condição")
	g.ligar(en, "começo", se_chuva, ">")
	g.ligar(se_chuva, "sim", zera, ">")
	g.ligar(se_chuva, "não", conta, ">")
	g.ligar(ld, "valor", cd, "a")
	g.ligar(en, "dias para a seca", cd, "b")
	g.ligar(cd, "sim", se_seca, "condição")
	g.ligar(zera, "então", se_seca, ">")
	g.ligar(conta, "então", se_seca, ">")
	g.ligar(se_seca, "sim", cai, ">")
	g.ligar(se_seca, "não", sobe, ">")
	g.ligar(lp, "valor", cpreco, "produção")
	g.ligar(cpreco, "preço", preco, "valor")
	g.ligar(cai, "então", preco, ">")
	g.ligar(sobe, "então", preco, ">")
	g.ligar(cpreco, "preço", caro, "a")
	g.ligar(caro, "sim", se_caro, "condição")
	g.ligar(preco, "então", se_caro, ">")
	g.ligar(se_caro, "sim", irrita, ">")
	g.ligar(se_caro, "não", acalma, ">")
	g.ligar(li, "valor", cm, "a")
	g.ligar(cm, "sim", manif, "valor")
	g.ligar(irrita, "então", manif, ">")
	g.ligar(acalma, "então", manif, ">")
	g.ligar(li, "valor", cr, "a")
	g.ligar(cr, "sim", se_rev, "condição")
	g.ligar(manif, "então", se_rev, ">")
	g.ligar(se_rev, "sim", rev, ">")
	g.ligar(rev, "então", gov, ">")
	g.ligar(gov, "então", calma, ">")
	g.ligar(calma, "então", s_rev, ">")
	g.ligar(se_rev, "não", s_ok, ">")
	p.caixinhas[g.id] = g

	# A regra da vila usa a caixinha uma vez por dia
	var r := CowGrafo.new()
	r.id = "vida_da_vila"
	r.nome = "Vida da vila"
	r.descricao = "Todo dia a vila passa pela Crise climática. Se houver revolta, o reino fica sabendo."
	var dia := r.novo_no("ev.novo_dia", {}, Vector2(0, 0))
	var eu := r.novo_no("ent.eu", {}, Vector2(0, 180))
	var crise := r.novo_no("cx:crise_climatica", {"dias para a seca": 15.0}, Vector2(240, 0))
	var avisa := r.novo_no("com.emitir", {"evento": "revolta"}, Vector2(560, 60))
	var nome := r.novo_no("ent.nome", {}, Vector2(560, 300))
	var frase := r.novo_no("txt.juntar", {"a": "Revolta em "}, Vector2(800, 300))
	var reg := r.novo_no("com.registrar", {}, Vector2(1040, 60))
	r.ligar(dia, "então", crise, ">")
	r.ligar(eu, "eu", crise, "vila")
	r.ligar(crise, "revolta", avisa, ">")
	r.ligar(eu, "eu", avisa, "valor")
	r.ligar(nome, "nome", frase, "b")
	r.ligar(avisa, "então", reg, ">")
	r.ligar(frase, "texto", reg, "texto")
	p.regras[r.id] = r

	# O reino conta as revoltas
	var k := CowGrafo.new()
	k.id = "reino"
	k.nome = "Reino"
	k.descricao = "O mundo conta quantas revoltas houve no reino todo."
	var ouve := k.novo_no("ev.receber", {"evento": "revolta"}, Vector2(0, 0))
	var soma := k.novo_no("dado.somar", {"propriedade": "revoltas_no_reino", "quanto": 1.0}, Vector2(260, 0))
	k.ligar(ouve, "então", soma, ">")
	p.regras[k.id] = k
