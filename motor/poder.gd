class_name CowPoder
## Poderes rápidos: um formulário (nome, tipo, recarga, custo, dano, alcance, efeitos, sons, animação,
## empurrão, efeito por um tempo, tecla) vira caixinhas comuns, que dá para abrir e mudar à mão depois:
##  - a caixinha "Poder: <nome>" (entrada "quem"; saídas "usou" e "não deu"): recarga, custo, animação,
##    som, efeito e a ação (área em volta, cone, linha, projétil, em si mesmo ou investida);
##  - num projétil, um modelo "Projétil: <nome>" com a regra do acerto;
##  - com tecla e modelo, a regra "<nome>: tecla" nesse modelo (aperta a tecla, usa o poder).
## O que foi preenchido fica em projeto.poderes (id -> conf), para abrir e atualizar de novo.
## Nada é fixo: o dano é só "somar menos X" numa propriedade que você escolhe.

const TIPOS := {"circulo": "Área em volta", "cone": "Golpe na frente (cone)", "linha": "Raio em linha reta",
	"projetil": "Projétil (voa e acerta)", "em_si": "Em si mesmo (melhora ou cura)", "investida": "Investida (avança e acerta)"}


static func novo(nome: String) -> Dictionary:
	return {"nome": nome, "tipo": "circulo", "recarga": 1.0, "custo_prop": "", "custo": 0.0, "dano_prop": "vida", "dano": 10.0,
		"alcance": 3.0, "angulo": 90.0, "largura": 1.0, "velocidade": 14.0, "alvos": "",
		"efeito_lancar": "", "efeito_acertar": "", "som_lancar": "", "som_acertar": "", "animacao": "",
		"empurrar": 0.0, "tremer": 0.0, "temp_prop": "", "temp_quanto": 0.0, "temp_segundos": 3.0,
		"tecla": "", "dono": "", "ids": {}}


## Faz (ou refaz) as caixinhas, o modelo do projétil e as regras do poder. Devolve o id do poder.
static func criar(projeto: CowProjeto, conf: Dictionary, id := "") -> String:
	if id == "":
		id = CowProjeto.id_de(str(conf.get("nome", "Poder")), projeto.poderes)
	var ids: Dictionary = conf.get("ids", {})
	conf["ids"] = ids
	var nome := str(conf.get("nome", "Poder"))
	# a caixinha
	var cid := str(ids.get("caixinha", ""))
	if cid == "" or not projeto.caixinhas.has(cid):
		cid = CowProjeto.id_de("Poder " + nome, projeto.caixinhas)
	ids["caixinha"] = cid
	var tipo := str(conf.get("tipo", "circulo"))
	var proj_nome := ""
	if tipo == "projetil":
		var mid := str(ids.get("modelo_projetil", ""))
		if mid == "" or not projeto.modelos.has(mid):
			mid = CowProjeto.id_de("Projétil " + nome, projeto.modelos)
		ids["modelo_projetil"] = mid
		var m := CowProjeto.novo_modelo_vazio(mid, "Projétil: " + nome)
		m["descricao"] = "Feito pelo poder \"%s\" (Lógica › Poder). O acerto está na regra dele." % nome
		m["camada"] = "Poderes"
		if str(conf.get("efeito_lancar", "")) != "":
			m["propriedades"].append({"nome": "efeito", "tipo": "texto", "inicial": str(conf["efeito_lancar"])})
		var rid := str(ids.get("regra_acerto", ""))
		if rid == "" or not projeto.regras.has(rid):
			rid = CowProjeto.id_de(nome + " acerto", projeto.regras)
		ids["regra_acerto"] = rid
		projeto.regras[rid] = _regra_acerto(conf, rid)
		m["regras"] = [rid]
		projeto.modelos[mid] = m
		proj_nome = str(m["nome"])
	else:
		_tirar_modelo_e_regra(projeto, ids, "modelo_projetil", "regra_acerto")
	projeto.caixinhas[cid] = _caixinha(conf, cid, proj_nome)
	# a tecla no modelo que usa
	var tecla := str(conf.get("tecla", "")).strip_edges()
	var dono := projeto.resolver_modelo(str(conf.get("dono", "")))
	var rt := str(ids.get("regra_tecla", ""))
	for m2: Dictionary in projeto.modelos.values():
		(m2["regras"] as Array).erase(rt)
	if tecla != "" and dono != "":
		if rt == "" or not projeto.regras.has(rt):
			rt = CowProjeto.id_de(nome + " tecla", projeto.regras)
		ids["regra_tecla"] = rt
		var g := CowGrafo.new()
		g.id = rt
		g.nome = "%s: tecla %s" % [nome, tecla.to_upper()]
		g.descricao = "Feita pelo poder \"%s\" (Lógica › Poder)." % nome
		# "J, J, K" é um combo: a regra escuta a última e confere a sequência
		var seq: Array = Array(tecla.split(",", false)).map(func(x: String) -> String: return x.strip_edges().to_upper()).filter(func(x: String) -> bool: return x != "")
		var ev := g.novo_no("ev.tecla", {"tecla": seq[-1] if not seq.is_empty() else tecla.to_upper()}, Vector2(0, 0))
		var cx := g.novo_no("cx:" + cid, {}, Vector2(520 if seq.size() > 1 else 260, 0))
		if seq.size() > 1:
			var se := g.novo_no("ctl.se", {}, Vector2(260, 0))
			var cb := g.novo_no("jog.combo", {"sequência": ", ".join(seq), "segundos": float(conf.get("combo_s", 0.5))}, Vector2(260, 120))
			g.ligar(ev, "então", se, ">")
			g.ligar(cb, "sim", se, "condição")
			g.ligar(se, "sim", cx, ">")
		else:
			g.ligar(ev, "então", cx, ">")
		projeto.regras[rt] = g
		(projeto.modelos[dono]["regras"] as Array).append(rt)
	elif rt != "":
		projeto.regras.erase(rt)
		ids.erase("regra_tecla")
	projeto.poderes[id] = conf
	return id


## Apaga o poder e o que ele fez.
static func apagar(projeto: CowProjeto, id: String) -> void:
	var conf: Dictionary = projeto.poderes.get(id, {})
	var ids: Dictionary = conf.get("ids", {})
	_tirar_modelo_e_regra(projeto, ids, "modelo_projetil", "regra_acerto")
	var rt := str(ids.get("regra_tecla", ""))
	if rt != "":
		for m: Dictionary in projeto.modelos.values():
			(m["regras"] as Array).erase(rt)
		projeto.regras.erase(rt)
	projeto.caixinhas.erase(str(ids.get("caixinha", "")))
	projeto.poderes.erase(id)


static func _tirar_modelo_e_regra(projeto: CowProjeto, ids: Dictionary, k_modelo: String, k_regra: String) -> void:
	var mid := str(ids.get(k_modelo, ""))
	if mid != "":
		projeto.modelos.erase(mid)
		ids.erase(k_modelo)
	var rid := str(ids.get(k_regra, ""))
	if rid != "":
		for m: Dictionary in projeto.modelos.values():
			(m["regras"] as Array).erase(rid)
		projeto.regras.erase(rid)
		ids.erase(k_regra)


# --- montar as caixinhas ---------------------------------------------------------------------------

## Põe caixinhas em fila, da esquerda para a direita, e liga o fluxo de uma na outra.
class Fila:
	var g: CowGrafo
	var x := 260.0
	var y := 0.0
	var ult: Array = []  ## [nó, porta] de onde sai o fluxo agora

	func por(op: String, v := {}, entrada := ">") -> String:
		var k := g.novo_no(op, v, Vector2(x, y))
		x += 240.0
		if not ult.is_empty():
			g.ligar(ult[0], ult[1], k, entrada)
		ult = [k, "então"]
		return k

	func calculo(op: String, v := {}) -> String:
		return g.novo_no(op, v, Vector2(x - 120.0, y + 170.0))


static func _caixinha(conf: Dictionary, cid: String, proj_nome: String) -> CowGrafo:
	var nome := str(conf.get("nome", "Poder"))
	var tipo := str(conf.get("tipo", "circulo"))
	var g := CowGrafo.new()
	g.id = cid
	g.tipo = "caixinha"
	g.nome = "Poder: " + nome
	g.categoria = "Poderes"
	g.descricao = "%s. Feito em Lógica › Poder (dá para mudar lá ou aqui dentro). Segue por \"não deu\" se a recarga não acabou ou se falta %s." % [TIPOS.get(tipo, tipo), str(conf.get("custo_prop", "")) if str(conf.get("custo_prop", "")) != "" else "algo"]
	g.cor = Color(0.85, 0.55, 0.3)
	g.icone = "⚡"
	g.entradas = [{"nome": "quem", "tipo": "entidade", "padrao": null}]
	g.saidas = []
	g.fluxo = true
	g.fluxo_saidas = ["usou", "não deu"]
	var en := g.novo_no("cx.entrada", {}, Vector2(0, 0))
	var f := Fila.new()
	f.g = g
	f.ult = [en, "começo"]
	var nao := g.novo_no("cx.saida", {"porta": "não deu"}, Vector2(500, 420))
	var pr := f.por("cmb.pronto", {"habilidade": nome, "recarga": float(conf.get("recarga", 1.0))})
	g.ligar(en, "quem", pr, "entidade")
	g.ligar(pr, "ainda não", nao, ">")
	f.ult = [pr, "pode"]
	var custo := float(conf.get("custo", 0.0))
	var cprop := str(conf.get("custo_prop", ""))
	if cprop != "" and custo > 0.0:
		var le := f.calculo("dado.ler", {"propriedade": cprop})
		g.ligar(en, "quem", le, "entidade")
		var cmp := f.calculo("log.comparar", {"comparação": "≥", "b": custo})
		g.nos[cmp]["pos"] = [f.x + 60.0, f.y + 170.0]
		g.ligar(le, "valor", cmp, "a")
		var se := f.por("ctl.se")
		g.ligar(cmp, "sim", se, "condição")
		g.ligar(se, "não", nao, ">")
		f.ult = [se, "sim"]
		var so := f.por("dado.somar", {"propriedade": cprop, "quanto": -custo})
		g.ligar(en, "quem", so, "entidade")
	if str(conf.get("animacao", "")) != "":
		g.ligar(en, "quem", f.por("anim.tocar", {"animação": str(conf["animacao"])}), "entidade")
	if str(conf.get("som_lancar", "")) != "":
		g.ligar(en, "quem", f.por("som.tocar", {"som": str(conf["som_lancar"])}), "entidade")
	if str(conf.get("efeito_lancar", "")) != "" and tipo != "projetil":
		g.ligar(en, "quem", f.por("fx.mostrar", {"efeito": str(conf["efeito_lancar"])}), "entidade")
	if float(conf.get("tremer", 0.0)) > 0.0:
		f.por("jog.tremer", {"força": float(conf["tremer"]), "segundos": 0.3})
	match tipo:
		"projetil":
			var la := f.por("cmb.lancar", {"modelo": proj_nome, "velocidade": float(conf.get("velocidade", 14.0)), "alcance": float(conf.get("alcance", 20.0)), "raio": clampf(float(conf.get("largura", 1.0)) * 0.5, 0.1, 3.0)})
			g.ligar(en, "quem", la, "de")
		"em_si":
			if str(conf.get("dano_prop", "")) != "" and float(conf.get("dano", 0.0)) != 0.0:
				g.ligar(en, "quem", f.por("dado.somar", {"propriedade": str(conf["dano_prop"]), "quanto": -float(conf["dano"])}), "entidade")
			if str(conf.get("temp_prop", "")) != "":
				g.ligar(en, "quem", f.por("cmb.mudar_por", {"propriedade": str(conf["temp_prop"]), "quanto": float(conf.get("temp_quanto", 0.0)), "segundos": float(conf.get("temp_segundos", 3.0))}), "entidade")
			if str(conf.get("efeito_acertar", "")) != "":
				g.ligar(en, "quem", f.por("fx.mostrar", {"efeito": str(conf["efeito_acertar"]), "seguir": true}), "entidade")
		_:
			if tipo == "investida":
				var olha := f.calculo("cmb.olhando")
				g.ligar(en, "quem", olha, "entidade")
				var emp := f.por("cmb.empurrar", {"força": maxf(float(conf.get("empurrar", 10.0)), 4.0)})
				g.ligar(en, "quem", emp, "entidade")
				g.ligar(olha, "direção", emp, "direção")
				f.por("ctl.esperar", {"segundos": 0.25})
			var forma: String = {"circulo": "círculo", "cone": "cone", "linha": "linha", "investida": "cone"}.get(tipo, "círculo")
			var area := f.calculo("cmb.area", {"forma": forma, "alcance": float(conf.get("alcance", 3.0)) if tipo != "investida" else 2.0, "ângulo": float(conf.get("angulo", 90.0)), "largura": float(conf.get("largura", 1.0)), "modelo": str(conf.get("alvos", ""))})
			g.ligar(en, "quem", area, "centro")
			var cada := f.por("ctl.para_cada")
			g.ligar(area, "entidades", cada, "lista")
			var fim_y := f.y
			f.ult = [cada, "cada item"]
			f.y += 420.0
			var x_volta := f.x
			_acerto(f, conf, [cada, "item"], [en, "quem"])
			f.x = x_volta
			f.y = fim_y
			f.ult = [cada, "fim"]
	var usou := g.novo_no("cx.saida", {"porta": "usou"}, Vector2(f.x, f.y))
	g.ligar(f.ult[0], f.ult[1], usou, ">")
	return g


## O que acontece com quem foi acertado: dano, efeito, som, empurrão e mudar por um tempo.
static func _acerto(f: Fila, conf: Dictionary, alvo: Array, dono: Array) -> void:
	var g := f.g
	if str(conf.get("dano_prop", "")) != "" and float(conf.get("dano", 0.0)) != 0.0:
		g.ligar(alvo[0], alvo[1], f.por("dado.somar", {"propriedade": str(conf["dano_prop"]), "quanto": -float(conf["dano"])}), "entidade")
	if str(conf.get("efeito_acertar", "")) != "":
		g.ligar(alvo[0], alvo[1], f.por("fx.mostrar", {"efeito": str(conf["efeito_acertar"])}), "entidade")
	if str(conf.get("som_acertar", "")) != "":
		g.ligar(alvo[0], alvo[1], f.por("som.tocar", {"som": str(conf["som_acertar"])}), "entidade")
	if float(conf.get("empurrar", 0.0)) > 0.0 and str(conf.get("tipo", "")) != "investida":
		var dir := f.calculo("esp.direcao")
		g.ligar(dono[0], dono[1], dir, "de")
		g.ligar(alvo[0], alvo[1], dir, "para")
		var emp := f.por("cmb.empurrar", {"força": float(conf["empurrar"])})
		g.ligar(alvo[0], alvo[1], emp, "entidade")
		g.ligar(dir, "direção", emp, "direção")
	if str(conf.get("temp_prop", "")) != "":
		g.ligar(alvo[0], alvo[1], f.por("cmb.mudar_por", {"propriedade": str(conf["temp_prop"]), "quanto": float(conf.get("temp_quanto", 0.0)), "segundos": float(conf.get("temp_segundos", 3.0))}), "entidade")


## A regra do projétil: ao acertar alguém, o acerto (o dono é quem lançou).
static func _regra_acerto(conf: Dictionary, rid: String) -> CowGrafo:
	var g := CowGrafo.new()
	g.id = rid
	g.nome = "%s: acertou" % str(conf.get("nome", "Poder"))
	g.descricao = "Feita pelo poder \"%s\" (Lógica › Poder)." % str(conf.get("nome", ""))
	var ev := g.novo_no("ev.acertar", {}, Vector2(0, 0))
	var dono := g.novo_no("dado.ler", {"propriedade": "dono"}, Vector2(0, 200))
	var f := Fila.new()
	f.g = g
	f.ult = [ev, "então"]
	_acerto(f, conf, [ev, "alvo"], [dono, "valor"])
	return g
