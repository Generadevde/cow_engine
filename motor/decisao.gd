class_name CowDecisao
extends RefCounted
## Os jeitos de uma mente decidir além da pontuação (veja CowMente e CowIA), sozinhos ou juntos:
##  - árvore de comportamento: prioridades, em ordem, ao mesmo tempo, ao acaso, por nota, condições,
##    ações, esperas e enfeites (ao contrário, repetir, recarga, tempo máximo, às vezes), e pedaços de
##    árvore de outra mente (sub-comportamentos que se reaproveitam);
##  - máquina de estados: estados com transições (condições, prioridade, tempo mínimo, sinais), de
##    qualquer estado (interrupções), e cada estado pode ter dentro uma ação, uma árvore, a pontuação
##    ou o plano;
##  - plano (GOAP): fatos (verdadeiro ou falso, medidos pelo mundo), ações com o que precisam, o que
##    fazem, custo e risco, e objetivos escolhidos por nota; ela planeja o caminho mais barato e planeja
##    de novo quando algo dá errado.
## Uma ação é sempre um estado da entidade (as regras dizem o que fazer em "Ao entrar no estado"); ela
## termina por tempo, por uma condição, ao chegar (se anda sozinha) ou pela caixinha "Terminar ação".
## Nada aqui sabe o que é fome, guarda ou lobo: tudo tem nome livre.
##
## Na mente: "decisao": "pontuacao" | "arvore" | "estados" | "plano"; "arvore": nó raiz;
##   "estados": {"inicial", "lista": [estado], "qualquer": [transição]}; "plano": {"fatos", "acoes",
##   "objetivos", "limite", "profundidade", "peso_risco", "risco_prop"}.
## nó = {"id", "tipo", "nome", "filhos": [nó], ...campos do tipo}
## teste (condição) = uma consideração (CowMente.consideracao) + {"comparar", "valor"}
## ação = {"estado", "jeito": "até terminar" | "na hora", "dura", "ate": teste, "limite", "mover"}
## mover = {"para": "nada" | "modelo" | "longe" | "lembranca" | "percebido" | "ordem", "modelo", "assunto",
##   "chegar", "velocidade"}
## estado da máquina = {"nome", "dentro": "acao" | "arvore" | "pontuacao" | "plano", ...ação, "arvore",
##   "objetivo", "pos": [x, y], "transicoes": [{"para", "se": [teste], "depois", "prioridade"}]}

const CERTO := "certo"
const FALHOU := "falhou"
const RODANDO := "rodando"

const JEITOS := [["pontuacao", "Pontuação (o comportamento de nota maior)"], ["arvore", "Árvore de comportamento"],
	["estados", "Máquina de estados"], ["plano", "Plano (objetivos e ações)"]]

## tipo -> [nome, explicação, quantos filhos (-1 = vários)]
const TIPOS := {
	"seletor": ["Prioridades", "Tenta os filhos de cima para baixo e fica no primeiro que não falha. Se um de cima volta a dar certo, ele interrompe os de baixo.", -1],
	"sequencia": ["Em ordem", "Faz os filhos um depois do outro. Se um falha, para e falha.", -1],
	"paralelo": ["Ao mesmo tempo", "Roda todos juntos (vigiar uma condição enquanto faz algo). Falha se um falhar; dá certo quando todos derem.", -1],
	"aleatorio": ["Ao acaso", "Sorteia um filho e faz ele até acabar.", -1],
	"pontuacao": ["Por nota", "Dá nota a cada filho pelas considerações dele (como a pontuação) e faz o de nota maior.", -1],
	"condicao": ["Condição", "Dá certo se o teste passa (fome ≥ 60, vê um lobo, é de noite...).", 0],
	"acao": ["Ação", "Põe a entidade num estado (as regras fazem o resto) até terminar: por tempo, por uma condição, ao chegar ou pela caixinha \"Terminar ação\".", 0],
	"esperar": ["Esperar", "Espera alguns segundos e dá certo.", 0],
	"mudar": ["Mudar propriedade", "Muda (ou soma) uma propriedade dela e dá certo.", 0],
	"sinal": ["Avisar evento", "Emite um evento (para ela mesma ou para todos) e dá certo: as regras com \"Ao receber evento\" respondem.", 0],
	"inverter": ["Ao contrário", "Dá certo quando o filho falha e falha quando ele dá certo.", 1],
	"repetir": ["Repetir", "Faz o filho de novo, tantas vezes (0 = sempre).", 1],
	"sempre_certo": ["Sempre dá certo", "Faz o filho; falhando ou não, dá certo.", 1],
	"recarga": ["Recarga", "Depois que o filho dá certo, falha por tantos segundos (não repete um ataque toda hora).", 1],
	"limite_tempo": ["Tempo máximo", "Se o filho demora mais que tantos segundos, ele é interrompido e falha.", 1],
	"chance": ["Às vezes", "Só faz o filho de vez em quando (chance de 0 a 1); senão falha.", 1],
	"sub": ["Sub-comportamento", "Usa a árvore de outra mente aqui dentro (um pedaço que se reaproveita em várias mentes).", 0],
	"plano": ["Seguir o plano", "Escolhe um objetivo e faz as ações do plano (aba Plano). Dá certo quando o objetivo é cumprido.", 0],
}
const COMPARAR := ["≥", "≤", ">", "<", "=", "≠"]
const MOVER := [["nada", "Não anda sozinha (as regras andam)"], ["modelo", "Até o mais perto de um modelo"], ["longe", "Para longe do mais perto de um modelo (fugir)"],
	["lembranca", "Até o lugar de uma lembrança"], ["percebido", "Até quem ela percebe (de um modelo)"], ["ordem", "Até o alvo da ordem do grupo"]]
const HIST_MAX := 30


# --- feitio ------------------------------------------------------------------------------------

## Um nó novo, com id único dentro da mente.
static func no(m: Dictionary, tipo: String) -> Dictionary:
	var id := int(m.get("_prox_no", 1))
	m["_prox_no"] = id + 1
	var n := {"id": id, "tipo": tipo, "nome": "", "filhos": []}
	match tipo:
		"condicao":
			n["teste"] = teste_novo()
		"acao":
			n.merge(acao_nova(""), true)
		"esperar":
			n["segundos"] = 2.0
		"mudar":
			n["prop"] = ""
			n["valor"] = "0"
			n["somar"] = false
		"sinal":
			n["evento"] = ""
			n["todos"] = false
		"repetir":
			n["vezes"] = 0.0
		"recarga":
			n["segundos"] = 5.0
		"limite_tempo":
			n["segundos"] = 10.0
		"chance":
			n["chance"] = 0.5
		"sub":
			n["mente"] = ""
		"plano":
			n["objetivo"] = ""
		"pontuacao":
			pass
	if tipo in ["seletor", "sequencia", "paralelo", "aleatorio", "pontuacao", "condicao", "acao"]:
		n["peso"] = 1.0
		n["consideracoes"] = []
	return n


static func teste_novo(entrada := "propriedade") -> Dictionary:
	var t := CowMente.consideracao(entrada)
	t["comparar"] = "≥"
	t["valor"] = 50.0 if entrada == "propriedade" else 1.0
	return t


static func acao_nova(estado: String) -> Dictionary:
	return {"estado": estado, "jeito": "até terminar", "dura": 0.0, "ate": {}, "limite": 0.0,
		"mover": {"para": "nada", "modelo": "", "assunto": "", "chegar": 1.5, "velocidade": 0.0}}


static func estado_novo(nome: String) -> Dictionary:
	var e := acao_nova(nome)
	e["nome"] = nome
	e["dentro"] = "acao"
	e["arvore"] = {}
	e["objetivo"] = ""
	e["pos"] = [0.0, 0.0]
	e["transicoes"] = []
	return e


static func transicao_nova(para: String) -> Dictionary:
	return {"para": para, "se": [], "depois": 0.0, "prioridade": 0.0}


static func plano_novo() -> Dictionary:
	return {"fatos": [], "acoes": [], "objetivos": [], "limite": 300.0, "profundidade": 8.0, "peso_risco": 1.0, "risco_prop": ""}


static func acao_plano(nome: String) -> Dictionary:
	var a := acao_nova(nome)
	a["nome"] = nome
	a["custo"] = 1.0
	a["risco"] = 0.0
	a["precisa"] = ""
	a["faz"] = ""
	return a


## Acha um nó pelo id (e o pai dele): [nó, pai] ou [].
static func achar_no(raiz: Dictionary, id: int, pai: Dictionary = {}) -> Array:
	if raiz.is_empty():
		return []
	if int(raiz.get("id", -1)) == id:
		return [raiz, pai]
	for f: Dictionary in raiz.get("filhos", []):
		var r := achar_no(f, id, raiz)
		if not r.is_empty():
			return r
	return []


static func nome_no(n: Dictionary) -> String:
	if str(n.get("nome", "")) != "":
		return str(n["nome"])
	var tipo := str(n.get("tipo", ""))
	var base: String = (TIPOS.get(tipo, ["?"]) as Array)[0]
	match tipo:
		"condicao":
			return texto_teste(n.get("teste", {}))
		"acao":
			return "Fazer: " + str(n.get("estado", "")) if str(n.get("estado", "")) != "" else base
		"esperar":
			return "Esperar %s s" % _num_txt(float(n.get("segundos", 0.0)))
		"mudar":
			return "%s %s %s" % [str(n.get("prop", "")), "+=" if bool(n.get("somar", false)) else "=", str(n.get("valor", ""))]
		"sinal":
			return "Avisar \"%s\"" % str(n.get("evento", ""))
		"repetir":
			return "Repetir %s" % ("sempre" if float(n.get("vezes", 0.0)) <= 0.0 else "%d vezes" % int(n["vezes"]))
		"recarga", "limite_tempo":
			return "%s %s s" % [base, _num_txt(float(n.get("segundos", 0.0)))]
		"chance":
			return "Às vezes (%d%%)" % int(float(n.get("chance", 0.5)) * 100.0)
		"sub":
			return "Sub: " + str(n.get("mente", ""))
		"plano":
			return "Plano" + ((": " + str(n["objetivo"])) if str(n.get("objetivo", "")) != "" else "")
	return base


static func _num_txt(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, round(v)) else str(snappedf(v, 0.1))


## O teste em palavras ("fome ≥ 60", "percebe Lobo ≥ 1").
static func texto_teste(t: Dictionary) -> String:
	if t.is_empty():
		return "(sem teste)"
	var o := ""
	match str(t.get("entrada", "")):
		"propriedade":
			o = str(t.get("prop", "?"))
		"distancia":
			o = "distância até %s" % str(t.get("modelo", "?"))
		"quantos":
			o = "quantos %s perto" % str(t.get("modelo", "?"))
		"percebidos":
			o = "percebe %s" % str(t.get("modelo", "?"))
		"hora":
			o = "hora"
		"relacao":
			o = "%s com %s" % [str(t.get("tipo", "")), str(t.get("modelo", "?"))]
		"lembranca":
			o = "lembrança %s (%s)" % [str(t.get("assunto", "?")), str(t.get("medida", ""))]
		"tempo_nele":
			o = "tempo fazendo"
		"caixinha":
			o = str(t.get("caixinha", "?"))
		"acaso":
			o = "sorte"
		"sinal":
			o = "sinal \"%s\" há (s)" % str(t.get("assunto", ""))
		"ordem":
			o = "ordem do grupo é \"%s\"" % str(t.get("assunto", ""))
		"fim":
			o = "a ação terminou" + ((" (%s)" % str(t["assunto"])) if str(t.get("assunto", "")) != "" else "")
		_:
			o = str(t.get("entrada", "?"))
	return "%s %s %s" % [o, str(t.get("comparar", "≥")), _num_txt(float(t.get("valor", 0.0)))]


static func comparar(x: float, op: String, v: float) -> bool:
	match op:
		"≥":
			return x >= v
		"≤":
			return x <= v
		">":
			return x > v
		"<":
			return x < v
		"=":
			return is_equal_approx(x, v)
		"≠":
			return not is_equal_approx(x, v)
	return false


## "tem_semente, não cansado" -> {"tem_semente": true, "cansado": false}
static func fatos_de(texto: String) -> Dictionary:
	var r := {}
	for parte: String in texto.split(","):
		var t := parte.strip_edges()
		if t == "":
			continue
		var nao := false
		for pre: String in ["não ", "nao ", "!", "sem "]:
			if t.to_lower().begins_with(pre):
				nao = true
				t = t.substr(pre.length()).strip_edges()
				break
		if t != "":
			r[t] = not nao
	return r


static func texto_fatos(f: Dictionary) -> String:
	var r: Array = []
	for k: String in f:
		r.append(k if bool(f[k]) else "não " + k)
	return ", ".join(r)


# --- contexto ----------------------------------------------------------------------------------

## O contexto de uma decisão: no jogo (sim e entidade) ou no laboratório (sim nulo e "medir" com os
## valores das barras). "medir": Callable(consideração) -> número.
static func contexto(sim: CowSim, e: CowEntidade, m: Dictionary, medir: Callable) -> Dictionary:
	var d: Dictionary = CowIA.dados(e) if e else {"bt": {}, "vis": {}, "sinais": {}, "hist": []}
	for k: String in ["bt", "vis", "sinais"]:
		if not d.has(k):
			d[k] = {}
	if not d.has("hist"):
		d["hist"] = []
	return {"sim": sim, "e": e, "m": m, "d": d, "medir": medir, "caminho": [], "prof": 0, "lab": sim == null, "pts": {}}


static func passa(c: Dictionary, t: Dictionary) -> bool:
	if t.is_empty():
		return true
	return comparar(float((c["medir"] as Callable).call(t)), str(t.get("comparar", "≥")), float(t.get("valor", 0.0)))


static func _hist(c: Dictionary, texto: String) -> void:
	var h: Array = c["d"]["hist"]
	var t := float(c["sim"].tempo) if c["sim"] else 0.0
	if not h.is_empty() and str(h[-1][1]) == texto:
		return
	h.append([t, texto])
	while h.size() > HIST_MAX:
		h.pop_front()


## Uma decisão de mente com árvore, estados ou plano. Devolve o estado em que ela ficou.
static func decidir(sim: CowSim, e: CowEntidade, m: Dictionary, medidas: Dictionary) -> String:
	var c := contexto(sim, e, m, func(t: Dictionary) -> float: return CowIA._medida(sim, e, t, "", medidas))
	(c["d"] as Dictionary)["vis"] = {}
	match str(m.get("decisao", "pontuacao")):
		"arvore":
			c["caminho"] = []
			tick(c, m.get("arvore", {}), "")
		"estados":
			estados(c)
		"plano":
			plano(c, "")
	if not (c["pts"] as Dictionary).is_empty():
		(c["d"] as Dictionary)["pts"] = c["pts"]
	return str(e.props.get("estado", ""))


# --- árvore ------------------------------------------------------------------------------------

static func tick(c: Dictionary, n: Dictionary, pre: String) -> String:
	if n.is_empty():
		return FALHOU
	var k := pre + str(n.get("id", 0))
	(c["caminho"] as Array).append(n)  # o nome só é escrito se uma ação começar (mais leve)
	var r := _tick_no(c, n, pre, k)
	(c["caminho"] as Array).pop_back()
	(c["d"]["vis"] as Dictionary)[k] = r
	return r


static func _run(c: Dictionary, k: String) -> Dictionary:
	var bt: Dictionary = c["d"]["bt"]
	if not bt.has(k):
		bt[k] = {}
	return bt[k]


## Esquece o que um galho estava fazendo (ele foi interrompido ou acabou).
static func parar(c: Dictionary, n: Dictionary, pre: String) -> void:
	var bt: Dictionary = c["d"]["bt"]
	bt.erase(pre + str(n.get("id", 0)))
	for f: Dictionary in n.get("filhos", []):
		parar(c, f, pre)


static func _agora(c: Dictionary) -> float:
	return float(c["sim"].tempo) if c["sim"] else 0.0


static func _sorte(c: Dictionary) -> float:
	return (c["sim"] as CowSim).rng.randf() if c["sim"] else 0.5


static func _tick_no(c: Dictionary, n: Dictionary, pre: String, k: String) -> String:
	var fs: Array = n.get("filhos", [])
	match str(n.get("tipo", "")):
		"seletor":
			var run := _run(c, k)
			for i in fs.size():
				var r := tick(c, fs[i], pre)
				if r != FALHOU:
					var ult := int(run.get("ult", -1))
					if ult >= 0 and ult != i and ult < fs.size():
						parar(c, fs[ult], pre)
					run["ult"] = i if r == RODANDO else -1
					return r
			run["ult"] = -1
			return FALHOU
		"sequencia":
			var run2 := _run(c, k)
			var i0 := int(run2.get("i", 0))
			for i in range(i0, fs.size()):
				var r2 := tick(c, fs[i], pre)
				if r2 == RODANDO:
					run2["i"] = i
					return RODANDO
				if r2 == FALHOU:
					run2["i"] = 0
					return FALHOU
			run2["i"] = 0
			return CERTO
		"paralelo":
			var todos := true
			for f: Dictionary in fs:
				var r3 := tick(c, f, pre)
				if r3 == FALHOU:
					for g: Dictionary in fs:
						parar(c, g, pre)
					return FALHOU
				if r3 != CERTO:
					todos = false
			return CERTO if todos else RODANDO
		"aleatorio":
			if fs.is_empty():
				return FALHOU
			var run4 := _run(c, k)
			var i4 := int(run4.get("i", -1))
			if i4 < 0 or i4 >= fs.size():
				i4 = mini(int(_sorte(c) * fs.size()), fs.size() - 1)
			var r4 := tick(c, fs[i4], pre)
			run4["i"] = i4 if r4 == RODANDO else -1
			return r4
		"pontuacao":
			if fs.is_empty():
				return FALHOU
			var run5 := _run(c, k)
			var ult5 := int(run5.get("ult", -1))
			var mm := {"inercia": float(c["m"].get("inercia", 0.15)), "acaso": 0.0, "comportamentos": []}
			for i in fs.size():
				(mm["comportamentos"] as Array).append({"nome": str(i), "peso": float(fs[i].get("peso", 1.0)), "consideracoes": fs[i].get("consideracoes", [])})
			var pts := CowMente.pontuar(mm, func(t: Dictionary, _nome: String) -> float: return float((c["medir"] as Callable).call(t)), {}, str(ult5))
			var esc := CowMente.escolher(pts)
			for kp: String in pts:
				(c["pts"] as Dictionary)[nome_no(fs[int(kp)])] = pts[kp]
			if esc == "":
				run5["ult"] = -1
				return FALHOU
			var i5 := int(esc)
			if ult5 >= 0 and ult5 != i5 and ult5 < fs.size():
				parar(c, fs[ult5], pre)
			var r5 := tick(c, fs[i5], pre)
			run5["ult"] = i5 if r5 == RODANDO else -1
			return r5
		"condicao":
			return CERTO if passa(c, n.get("teste", {})) else FALHOU
		"acao":
			return acao(c, n, k)
		"esperar":
			if c["lab"]:
				return RODANDO
			var run6 := _run(c, k)
			if not run6.has("ate"):
				run6["ate"] = _agora(c) + float(n.get("segundos", 1.0))
			if _agora(c) >= float(run6["ate"]):
				run6.erase("ate")
				return CERTO
			return RODANDO
		"mudar":
			if not c["lab"] and c["e"]:
				var s: CowSim = c["sim"]
				var txt := str(n.get("valor", ""))
				var v: Variant = txt.to_float() if txt.is_valid_float() else (txt == "sim" if txt in ["sim", "não"] else txt)
				if bool(n.get("somar", false)):
					s.mudar(c["e"], str(n.get("prop", "")), CowIA._num(s.ler(c["e"], str(n.get("prop", "")))) + float(txt.to_float()))
				else:
					s.mudar(c["e"], str(n.get("prop", "")), v)
			return CERTO
		"sinal":
			if not c["lab"] and str(n.get("evento", "")) != "":
				(c["sim"] as CowSim).emitir(str(n["evento"]), null, {}, null if bool(n.get("todos", false)) else c["e"], 0.0, c["e"])
			return CERTO
		"inverter":
			if fs.is_empty():
				return FALHOU
			var r7 := tick(c, fs[0], pre)
			return RODANDO if r7 == RODANDO else (FALHOU if r7 == CERTO else CERTO)
		"repetir":
			if fs.is_empty():
				return FALHOU
			var run8 := _run(c, k)
			var r8 := tick(c, fs[0], pre)
			if r8 == RODANDO:
				return RODANDO
			run8["n"] = int(run8.get("n", 0)) + 1
			var vezes := int(float(n.get("vezes", 0.0)))
			if vezes > 0 and int(run8["n"]) >= vezes:
				run8["n"] = 0
				return r8
			return RODANDO
		"sempre_certo":
			if fs.is_empty():
				return CERTO
			var r9 := tick(c, fs[0], pre)
			return RODANDO if r9 == RODANDO else CERTO
		"recarga":
			if fs.is_empty():
				return FALHOU
			var run10 := _run(c, k)
			if _agora(c) < float(run10.get("ate", -INF)):
				return FALHOU
			var r10 := tick(c, fs[0], pre)
			if r10 == CERTO:
				run10["ate"] = _agora(c) + float(n.get("segundos", 5.0))
			return r10
		"limite_tempo":
			if fs.is_empty():
				return FALHOU
			var run11 := _run(c, k)
			if not run11.has("desde"):
				run11["desde"] = _agora(c)
			if _agora(c) - float(run11["desde"]) > float(n.get("segundos", 10.0)):
				run11.erase("desde")
				parar(c, fs[0], pre)
				return FALHOU
			var r11 := tick(c, fs[0], pre)
			if r11 != RODANDO:
				run11.erase("desde")
			return r11
		"chance":
			if fs.is_empty():
				return FALHOU
			var run12 := _run(c, k)
			if not bool(run12.get("vai", false)):
				if _sorte(c) > float(n.get("chance", 0.5)):
					return FALHOU
				run12["vai"] = true
			var r12 := tick(c, fs[0], pre)
			if r12 != RODANDO:
				run12["vai"] = false
			return r12
		"sub":
			var s2: CowSim = c["sim"]
			var mentes: Dictionary = s2.projeto.mentes if s2 else c.get("mentes", {})
			var outra := CowMente.achar(mentes, str(n.get("mente", "")))
			if outra.is_empty() or int(c["prof"]) > 8 or (outra.get("arvore", {}) as Dictionary).is_empty():
				return FALHOU
			c["prof"] = int(c["prof"]) + 1
			var m0: Dictionary = c["m"]
			c["m"] = outra
			var r13 := tick(c, outra["arvore"], pre + str(outra.get("id", "")) + "/")
			c["m"] = m0
			c["prof"] = int(c["prof"]) - 1
			return r13
		"plano":
			return plano(c, str(n.get("objetivo", "")))
	return FALHOU


# --- ações -------------------------------------------------------------------------------------

## Faz uma ação (o nó "k" é o dono). Começa se ainda não está nela; devolve se acabou.
static func acao(c: Dictionary, a: Dictionary, k: String) -> String:
	var estado := str(a.get("estado", ""))
	if estado == "":
		estado = str(a.get("nome", ""))
	if c["lab"]:
		(c["d"] as Dictionary)["lab_acao"] = estado
		return RODANDO
	var sim: CowSim = c["sim"]
	var e: CowEntidade = c["e"]
	var d: Dictionary = c["d"]
	var ac: Dictionary = d.get("acao", {})
	if str(ac.get("no", "")) != k:
		_comecar(c, a, k, estado)
		if str(a.get("jeito", "")) == "na hora":
			d["acao"] = {}
			d["ult_fim"] = [k, CERTO, sim.tempo]
			return CERTO
		return RODANDO
	var t := sim.tempo - float(ac["inicio"])
	var mov: Dictionary = ac.get("mov", {})
	var r := RODANDO
	var fim := str(ac.get("fim", ""))
	if fim != "":
		r = CERTO if fim == CERTO else FALHOU
	elif str(mov.get("res", "")) == "sem caminho":
		r = FALHOU
	elif float(a.get("limite", 0.0)) > 0.0 and t >= float(a["limite"]):
		r = FALHOU
	elif float(a.get("dura", 0.0)) > 0.0 and t >= float(a["dura"]):
		r = CERTO
	elif not (a.get("ate", {}) as Dictionary).is_empty() and passa(c, a["ate"]):
		r = CERTO
	elif str(mov.get("res", "")) == "chegou" and float(a.get("dura", 0.0)) <= 0.0 and (a.get("ate", {}) as Dictionary).is_empty():
		r = CERTO
	elif not mov.is_empty() and str(mov.get("res", "")) == "":
		_mirar(c, a, mov)  # o alvo anda: mira de novo a cada vez que ela pensa
	if r != RODANDO:
		d["acao"] = {}
		d["ult_fim"] = [k, r, sim.tempo]
		sim._ia_mov.erase(e.id)
	return r


static func _comecar(c: Dictionary, a: Dictionary, k: String, estado: String) -> void:
	var sim: CowSim = c["sim"]
	var e: CowEntidade = c["e"]
	var d: Dictionary = c["d"]
	var antes: Dictionary = d.get("acao", {})
	if not antes.is_empty():
		sim._ia_mov.erase(e.id)
	d["acao"] = {"no": k, "nome": estado, "inicio": sim.tempo, "fim": ""}
	if str(e.props.get("estado", "")) == estado and not antes.is_empty():
		sim.mudar_estado(e, "")  # a mesma ação de novo: "Ao entrar no estado" acontece outra vez
	d["desde"] = sim.tempo
	sim.mudar_estado(e, estado)
	var mv: Dictionary = a.get("mover", {})
	if str(mv.get("para", "nada")) != "nada" and str(mv.get("para", "")) != "":
		var mov := {"res": "", "fugir": str(mv["para"]) == "longe", "chegar": maxf(float(mv.get("chegar", 1.5)), 0.2),
			"vel": float(mv.get("velocidade", 0.0))}
		(d["acao"] as Dictionary)["mov"] = mov
		_mirar(c, a, mov)
		if str(mov.get("res", "")) == "":
			sim._ia_mov[e.id] = e
	var motivo := " › ".join((c["caminho"] as Array).map(func(x: Variant) -> String: return nome_no(x) if x is Dictionary else str(x)))
	d["mot"] = motivo
	_hist(c, estado + ((" (" + motivo + ")") if motivo != "" else ""))


## Para onde ela anda (ou de quem foge).
static func _mirar(c: Dictionary, a: Dictionary, mov: Dictionary) -> void:
	var sim: CowSim = c["sim"]
	var e: CowEntidade = c["e"]
	var mv: Dictionary = a.get("mover", {})
	var pos: Vector3 = e.props.get("posicao", Vector3.ZERO) if e.props.get("posicao") is Vector3 else Vector3.ZERO
	var alvo: Variant = null
	match str(mv.get("para", "nada")):
		"modelo", "longe":
			var mid := sim.projeto.resolver_modelo(str(mv.get("modelo", "")))
			if mid != "":
				alvo = CowIA._mais_perto(sim, e, pos, 60.0, mid)
		"lembranca":
			var l := CowIA.lembranca(sim, e, str(mv.get("assunto", "")))
			if not l.is_empty():
				var v: Variant = l.get("valor")
				alvo = v if (v is Vector3 or (v is CowEntidade and (v as CowEntidade).viva)) else null
		"percebido":
			var ps := CowIA.percebidos(sim, e, str(mv.get("modelo", "")))
			var md := INF
			for o: CowEntidade in ps:
				var dd := pos.distance_squared_to(o.props.get("posicao", pos))
				if dd < md:
					md = dd
					alvo = o
		"ordem":
			var o2 := CowIA.ordem_de(sim, e)
			var v2: Variant = o2.get("alvo")
			alvo = v2 if (v2 is Vector3 or (v2 is CowEntidade and (v2 as CowEntidade).viva)) else null
	if alvo == null:
		mov["res"] = "sem caminho"
		return
	mov["alvo"] = alvo


## A cada quadro: quem está numa ação que anda sozinha dá um passo (achando caminho em volta de
## paredes) ou foge um passo.
static func passo_mover(sim: CowSim, dt: float) -> void:
	# muitos andando: metade num quadro, metade no outro (cada um com o dobro do passo)
	var metade := sim._ia_mov.size() > 400
	if metade:
		sim._ia_vez = 1 - sim._ia_vez
		dt *= 2.0
	for id: int in sim._ia_mov.keys():
		if metade and id % 2 != sim._ia_vez:
			continue
		var e: CowEntidade = sim._ia_mov[id]
		if not e.viva or e.ia.is_empty():
			sim._ia_mov.erase(id)
			continue
		if sim.pausados.has(id):
			continue
		var mov: Dictionary = (e.ia.get("acao", {}) as Dictionary).get("mov", {})
		if mov.is_empty() or str(mov.get("res", "")) != "":
			sim._ia_mov.erase(id)
			continue
		var alvo: Variant = mov.get("alvo")
		var dest: Vector3
		if alvo is CowEntidade:
			if not (alvo as CowEntidade).viva:
				mov["res"] = "sem caminho"
				sim._ia_mov.erase(id)
				continue
			dest = (alvo as CowEntidade).props.get("posicao", Vector3.ZERO)
		elif alvo is Vector3:
			dest = alvo
		else:
			continue
		var pos: Vector3 = e.props.get("posicao", Vector3.ZERO)
		var vel := float(mov.get("vel", 0.0))
		if vel <= 0.0:
			var pv: Variant = e.props.get("velocidade")
			vel = float(pv) if (pv is float or pv is int) and float(pv) > 0.0 else 2.0
		var dist := Vector2(dest.x - pos.x, dest.z - pos.z).length()
		var passo := vel * dt
		if bool(mov.get("fugir", false)):
			if dist >= float(mov["chegar"]) * 6.0:
				mov["res"] = "chegou"
				sim._ia_mov.erase(id)
				continue
			var fora := Vector3(pos.x - dest.x, 0, pos.z - dest.z)
			if fora.length() < 0.01:
				fora = Vector3(1, 0, 0)
			var novo := sim.mover_sem_atravessar(e, pos, pos + fora.normalized() * passo)
			sim.mudar(e, "posicao", novo)
			sim.mudar(e, "giro", rad_to_deg(atan2(fora.x, fora.z)))
			continue
		if dist <= float(mov["chegar"]):
			mov["res"] = "chegou"
			sim._ia_mov.erase(id)
			continue
		# para a "chegar" metros do alvo (não em cima dele)
		var quer := dest
		if dist > 0.01:
			var dir := Vector3(dest.x - pos.x, 0, dest.z - pos.z).normalized()
			quer = dest - dir * (float(mov["chegar"]) * 0.8)
		# reto até lá, se nada tapa; achar caminho (mais pesado) só quando bate em algo
		if not e.has_meta("_caminho"):
			var dir2 := Vector3(quer.x - pos.x, 0, quer.z - pos.z)
			var anda := minf(passo, dir2.length())
			if anda > 0.0001:
				var quer_pos := pos + dir2.normalized() * anda
				var novo2 := sim.mover_sem_atravessar(e, pos, quer_pos)
				if novo2.distance_to(quer_pos) < anda * 0.1:
					sim.mudar(e, "posicao", novo2)
					sim.mudar(e, "giro", rad_to_deg(atan2(dir2.x, dir2.z)))
					if anda < passo and alvo is Vector3:
						mov["res"] = "chegou"
						sim._ia_mov.erase(id)
					continue
		var r := CowOps.passo_ate(sim, e, quer, passo)
		if r == "sem caminho":
			mov["res"] = r
			sim._ia_mov.erase(id)
		elif r == "chegou" and alvo is Vector3:
			mov["res"] = "chegou"
			sim._ia_mov.erase(id)


## A caixinha "Terminar ação": a ação de agora acaba (certo ou falhou).
static func terminar(sim: CowSim, e: CowEntidade, certo: bool) -> void:
	if e == null or e.ia.is_empty():
		return
	var ac: Dictionary = e.ia.get("acao", {})
	if not ac.is_empty():
		ac["fim"] = CERTO if certo else FALHOU
		sim._ia_mov.erase(e.id)
		if float(e.ia.get("prox", 0.0)) > sim.tempo:
			e.ia["prox"] = sim.tempo  # pensa já no próximo quadro (o próximo passo não espera)


# --- máquina de estados ------------------------------------------------------------------------

static func estado_por_nome(fsm: Dictionary, nome: String) -> Dictionary:
	for s: Dictionary in fsm.get("lista", []):
		if str(s.get("nome", "")) == nome:
			return s
	return {}


static func estados(c: Dictionary, fsm_dado: Dictionary = {}) -> String:
	var fsm: Dictionary = fsm_dado if not fsm_dado.is_empty() else c["m"].get("estados", {})
	var lista: Array = fsm.get("lista", [])
	if lista.is_empty():
		return FALHOU
	var d: Dictionary = c["d"]
	if not d.has("fsm"):
		d["fsm"] = {}
	var st: Dictionary = d["fsm"]
	var atual := str(st.get("atual", ""))
	var est := estado_por_nome(fsm, atual)
	if est.is_empty():
		var ini := str(fsm.get("inicial", ""))
		if estado_por_nome(fsm, ini).is_empty():
			ini = str(lista[0].get("nome", ""))
		_entrar(c, ini, "começo")
		atual = ini
		est = estado_por_nome(fsm, ini)
	# as transições (as de qualquer estado também), de maior prioridade primeiro
	var trs: Array = []
	for t: Dictionary in fsm.get("qualquer", []):
		if str(t.get("para", "")) != atual:
			trs.append(t)
	trs.append_array(est.get("transicoes", []))
	if trs.size() > 1:
		trs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("prioridade", 0.0)) > float(b.get("prioridade", 0.0)))
	var no_estado := _agora(c) - float(st.get("desde", 0.0))
	for t: Dictionary in trs:
		if no_estado < float(t.get("depois", 0.0)):
			continue
		var se: Array = t.get("se", [])
		var ok := true
		for tt: Dictionary in se:
			if not passa(c, tt):
				ok = false
				break
		if not ok or estado_por_nome(fsm, str(t.get("para", ""))).is_empty():
			continue
		# os sinais que fizeram a transição são gastos
		for tt: Dictionary in se:
			if str(tt.get("entrada", "")) == "sinal":
				(d["sinais"] as Dictionary).erase(str(tt.get("assunto", "")))
		var porque := " e ".join(se.map(func(x: Dictionary) -> String: return texto_teste(x))) if not se.is_empty() else ("depois de %s s" % _num_txt(float(t.get("depois", 0.0))))
		_entrar(c, str(t["para"]), porque)
		atual = str(t["para"])
		est = estado_por_nome(fsm, atual)
		break
	(c["caminho"] as Array).append(atual)
	var k := "fsm:" + atual
	(d["vis"] as Dictionary)[k] = RODANDO
	var r := RODANDO
	match str(est.get("dentro", "acao")):
		"arvore":
			r = tick(c, est.get("arvore", {}), k + ":")
		"pontuacao":
			if not c["lab"]:
				var e: CowEntidade = c["e"]
				var sim: CowSim = c["sim"]
				var pts := CowMente.pontuar(c["m"], func(t: Dictionary, nome: String) -> float: return CowIA._medida(sim, e, t, nome, {}), d.get("apr", {}), str(e.props.get("estado", "")), sim.rng)
				c["pts"] = pts
				var esc := CowMente.escolher(pts)
				if esc != "" and esc != str(e.props.get("estado", "")):
					d["desde"] = sim.tempo
					sim.mudar_estado(e, esc)
		"plano":
			r = plano(c, str(est.get("objetivo", "")))
		_:
			r = acao(c, est, k)
	(c["caminho"] as Array).pop_back()
	return r


static func _entrar(c: Dictionary, nome: String, porque: String) -> void:
	var d: Dictionary = c["d"]
	var st: Dictionary = d["fsm"]
	var antes := str(st.get("atual", ""))
	st["atual"] = nome
	st["desde"] = _agora(c)
	# o que o estado de antes estava fazendo para
	var bt: Dictionary = d["bt"]
	for k: String in bt.keys():
		if k.begins_with("fsm:" + antes + ":"):
			bt.erase(k)
	if not c["lab"]:
		_hist(c, "%s → %s (%s)" % [antes if antes != "" else "·", nome, porque])
		var e: CowEntidade = c["e"]
		if e.ouvintes.has("_estado_mente"):
			(c["sim"] as CowSim)._fila.append(["_estado_mente", {"antes": antes, "depois": nome}, e, (c["sim"] as CowSim)._geracao + 1])


# --- plano (GOAP) ------------------------------------------------------------------------------

## Os fatos de agora, medidos pelos testes.
static func sentir(c: Dictionary, p: Dictionary) -> Dictionary:
	var r := {}
	for f: Dictionary in p.get("fatos", []):
		var nome := str(f.get("nome", ""))
		if nome != "":
			r[nome] = passa(c, f.get("teste", {}))
	return r


static func cumpre(fatos: Dictionary, quer: Dictionary) -> bool:
	for k: String in quer:
		if bool(fatos.get(k, false)) != bool(quer[k]):
			return false
	return true


## O objetivo de nota maior que ainda não está cumprido (com "filtro", só ele).
static func melhor_objetivo(c: Dictionary, p: Dictionary, fatos: Dictionary, filtro: String, atual: String) -> Dictionary:
	var melhor := {}
	var mv := 0.0
	for o: Dictionary in p.get("objetivos", []):
		var nome := str(o.get("nome", ""))
		if filtro != "" and nome != filtro:
			continue
		if cumpre(fatos, fatos_de(str(o.get("quer", "")))):
			continue
		var s := maxf(float(o.get("peso", 1.0)), 0.0)
		for t: Dictionary in o.get("consideracoes", []):
			s *= CowMente.nota(t, float((c["medir"] as Callable).call(t)))
		if nome == atual:
			s *= 1.15
		if s > mv:
			mv = s
			melhor = o
	return melhor


## O plano mais barato (A*): os índices das ações, do começo ao objetivo. {"passos", "custo", "nos"}
## ("passos" vazio e "ok" falso se não achou dentro do limite).
static func planejar(fatos: Dictionary, acoes: Array, quer: Dictionary, limite := 300, prof := 8, peso_risco := 1.0) -> Dictionary:
	if cumpre(fatos, quer):
		return {"ok": true, "passos": [], "custo": 0.0, "nos": 0}
	var prec: Array = []
	var efe: Array = []
	for a: Dictionary in acoes:
		prec.append(fatos_de(str(a.get("precisa", ""))))
		efe.append(fatos_de(str(a.get("faz", ""))))
	var aberto: Array = [{"f": fatos, "g": 0.0, "h": _falta(fatos, quer), "passos": []}]
	var visto := {}
	var nos := 0
	while not aberto.is_empty() and nos < limite:
		var bi := 0
		for i in range(1, aberto.size()):
			var a1: Dictionary = aberto[i]
			var b1: Dictionary = aberto[bi]
			if float(a1["g"]) + float(a1["h"]) < float(b1["g"]) + float(b1["h"]):
				bi = i
		var at: Dictionary = aberto[bi]
		aberto.remove_at(bi)
		var ch := _chave(at["f"])
		if visto.has(ch) and float(visto[ch]) <= float(at["g"]):
			continue
		visto[ch] = at["g"]
		nos += 1
		if cumpre(at["f"], quer):
			return {"ok": true, "passos": at["passos"], "custo": at["g"], "nos": nos}
		if (at["passos"] as Array).size() >= prof:
			continue
		for i in acoes.size():
			if not cumpre(at["f"], prec[i]):
				continue
			var nf: Dictionary = (at["f"] as Dictionary).duplicate()
			var mudou := false
			for k: String in efe[i]:
				if bool(nf.get(k, false)) != bool(efe[i][k]):
					mudou = true
				nf[k] = efe[i][k]
			if not mudou:
				continue
			var custo := maxf(float(acoes[i].get("custo", 1.0)), 0.01) + maxf(float(acoes[i].get("risco", 0.0)), 0.0) * peso_risco
			var ps: Array = (at["passos"] as Array).duplicate()
			ps.append(i)
			aberto.append({"f": nf, "g": float(at["g"]) + custo, "h": _falta(nf, quer), "passos": ps})
	return {"ok": false, "passos": [], "custo": 0.0, "nos": nos}


static func _falta(f: Dictionary, quer: Dictionary) -> float:
	var n := 0.0
	for k: String in quer:
		if bool(f.get(k, false)) != bool(quer[k]):
			n += 1.0
	return n


static func _chave(f: Dictionary) -> String:
	var ks := f.keys()
	ks.sort()
	var s := ""
	for k: String in ks:
		s += ("1" if bool(f[k]) else "0") + k + "|"
	return s


static func _peso_risco(c: Dictionary, p: Dictionary) -> float:
	var w := float(p.get("peso_risco", 1.0))
	var prop := str(p.get("risco_prop", ""))
	if prop != "" and c["e"] and c["sim"]:
		w *= 1.0 + CowIA._num((c["sim"] as CowSim).ler(c["e"], prop)) / 100.0
	return w


## Segue o plano: escolhe o objetivo, planeja se precisa e faz a ação da vez. Planeja de novo quando
## a ação falha, quando o que ela precisa deixou de valer ou quando outro objetivo ficou mais importante.
static func plano(c: Dictionary, filtro: String) -> String:
	var m: Dictionary = c["m"]
	var p: Dictionary = m.get("plano", {})
	var acoes: Array = p.get("acoes", [])
	var d: Dictionary = c["d"]
	var gp: Dictionary = d.get("gp", {})
	var fatos := sentir(c, p)
	var obj := melhor_objetivo(c, p, fatos, filtro, str(gp.get("objetivo", "")))
	if obj.is_empty():
		if not gp.is_empty() and not c["lab"]:
			_hist(c, "objetivo \"%s\" cumprido" % str(gp.get("objetivo", "")))
		d["gp"] = {}
		return CERTO
	var nome_obj := str(obj.get("nome", ""))
	var quer := fatos_de(str(obj.get("quer", "")))
	var passos: Array = gp.get("passos", [])
	var i := int(gp.get("i", 0))
	var refazer := str(gp.get("objetivo", "")) != nome_obj or passos.is_empty() or i >= passos.size()
	if not refazer:
		var ai: int = passos[i]
		if ai >= acoes.size() or not cumpre(fatos, fatos_de(str(acoes[ai].get("precisa", "")))):
			refazer = true
	if refazer:
		if not c["lab"] and float(gp.get("tentou", -INF)) > _agora(c) - 0.5 and str(gp.get("objetivo", "")) == nome_obj and passos.is_empty():
			return FALHOU  # acabou de tentar e não achou: não planeja de novo a cada quadro
		var pl := planejar(fatos, acoes, quer, int(float(p.get("limite", 300.0))), int(float(p.get("profundidade", 8.0))), _peso_risco(c, p))
		var vezes := int(gp.get("vezes", 0)) + 1
		gp = {"objetivo": nome_obj, "passos": pl["passos"], "i": 0, "custo": pl["custo"], "nos": pl["nos"], "vezes": vezes, "tentou": _agora(c), "fatos": fatos}
		d["gp"] = gp
		if not bool(pl["ok"]) or (pl["passos"] as Array).is_empty():
			if not c["lab"]:
				_hist(c, "sem plano para \"%s\" (%d tentativas)" % [nome_obj, int(pl["nos"])])
			return FALHOU
		if not c["lab"]:
			_hist(c, "plano para \"%s\": %s (custo %s)" % [nome_obj, " → ".join((pl["passos"] as Array).map(func(x: int) -> String: return str(acoes[x].get("nome", "")))), _num_txt(float(pl["custo"]))])
			var e: CowEntidade = c["e"]
			if e.ouvintes.has("_planejou"):
				(c["sim"] as CowSim)._fila.append(["_planejou", {"objetivo": nome_obj, "passos": (pl["passos"] as Array).map(func(x: int) -> String: return str(acoes[x].get("nome", "")))}, e, (c["sim"] as CowSim)._geracao + 1])
		passos = gp["passos"]
		i = 0
	var a: Dictionary = acoes[passos[i]]
	(c["caminho"] as Array).append(nome_obj + ": " + str(a.get("nome", "")))
	var r := acao(c, a, "gp:%d:%s" % [i, str(a.get("nome", ""))])
	(c["caminho"] as Array).pop_back()
	if r == CERTO:
		gp["i"] = i + 1
		if i + 1 >= passos.size():
			return CERTO if cumpre(sentir(c, p), quer) else RODANDO
	elif r == FALHOU:
		if not c["lab"]:
			_hist(c, "a ação \"%s\" falhou: planejar de novo" % str(a.get("nome", "")))
		gp["passos"] = []
		gp["tentou"] = -INF
	return RODANDO


# --- laboratório -------------------------------------------------------------------------------

## Uma decisão de mentira, com os valores das barras ("medir"), para ver o que ela faria: o caminho
## na árvore, o estado escolhido e o plano. {"vis", "acao", "fsm", "gp", "pts"}
static func previa(m: Dictionary, mentes: Dictionary, medir: Callable, estado_atual := "") -> Dictionary:
	var c := contexto(null, null, m, medir)
	c["mentes"] = mentes
	var d: Dictionary = c["d"]
	if estado_atual != "":
		d["fsm"] = {"atual": estado_atual, "desde": -1e9}
	match str(m.get("decisao", "pontuacao")):
		"arvore":
			tick(c, m.get("arvore", {}), "")
		"estados":
			estados(c)
		"plano":
			plano(c, "")
	return {"vis": d["vis"], "acao": str(d.get("lab_acao", "")), "fsm": str((d.get("fsm", {}) as Dictionary).get("atual", "")), "gp": d.get("gp", {}), "pts": c["pts"]}


## Todas as considerações e testes usados (para o laboratório ter uma barra para cada medida).
static func testes_da_mente(m: Dictionary) -> Array:
	var r: Array = []
	var no_f := func(n: Dictionary, f: Callable) -> void:
		if n.is_empty():
			return
		if n.has("teste"):
			r.append(n["teste"])
		if (n.get("ate", {}) as Dictionary).size() > 0:
			r.append(n["ate"])
		r.append_array(n.get("consideracoes", []))
		for x: Dictionary in n.get("filhos", []):
			f.call(x, f)
	match str(m.get("decisao", "pontuacao")):
		"arvore":
			no_f.call(m.get("arvore", {}), no_f)
		"estados":
			var fsm: Dictionary = m.get("estados", {})
			for s: Dictionary in fsm.get("lista", []):
				if (s.get("ate", {}) as Dictionary).size() > 0:
					r.append(s["ate"])
				for t: Dictionary in s.get("transicoes", []):
					r.append_array(t.get("se", []))
				no_f.call(s.get("arvore", {}), no_f)
			for t2: Dictionary in fsm.get("qualquer", []):
				r.append_array(t2.get("se", []))
	var p: Dictionary = m.get("plano", {})
	for f2: Dictionary in p.get("fatos", []):
		if (f2.get("teste", {}) as Dictionary).size() > 0:
			r.append(f2["teste"])
	for o: Dictionary in p.get("objetivos", []):
		r.append_array(o.get("consideracoes", []))
	for a: Dictionary in p.get("acoes", []):
		if (a.get("ate", {}) as Dictionary).size() > 0:
			r.append(a["ate"])
	return r


## Os estados que as ações desta mente usam (árvore, estados e plano), para as regras acharem.
static func acoes_usadas(m: Dictionary) -> Array:
	var r: Array = []
	var junta := func(nome: String) -> void:
		if nome != "" and not r.has(nome):
			r.append(nome)
	var no_f := func(n: Dictionary, f: Callable) -> void:
		if n.is_empty():
			return
		if str(n.get("tipo", "")) == "acao":
			junta.call(str(n.get("estado", "")))
		for x: Dictionary in n.get("filhos", []):
			f.call(x, f)
	no_f.call(m.get("arvore", {}), no_f)
	for s: Dictionary in (m.get("estados", {}) as Dictionary).get("lista", []):
		if str(s.get("dentro", "acao")) == "acao":
			junta.call(str(s.get("estado", "")) if str(s.get("estado", "")) != "" else str(s.get("nome", "")))
		no_f.call(s.get("arvore", {}), no_f)
	for a: Dictionary in (m.get("plano", {}) as Dictionary).get("acoes", []):
		junta.call(str(a.get("estado", "")) if str(a.get("estado", "")) != "" else str(a.get("nome", "")))
	return r
