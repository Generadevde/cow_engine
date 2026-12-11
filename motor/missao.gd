class_name CowMissao
extends RefCounted
## Missões: objetivos que o jogo confere sozinho, sem montar caixinhas para cada um. Nada aqui sabe o
## que é um lobo ou uma ponte: os objetivos medem coisas genéricas do jogo.
##
## missão = {"id", "nome", "descricao", "em_ordem" (um objetivo de cada vez), "avisar" (mostra
##   "Nova missão" e "Missão concluída"), "tempo_limite" (segundos; 0 = sem), "proxima" (começa sozinha
##   quando esta acaba), "objetivos": [objetivo], "falha": [objetivo] (se algum acontecer, falhou)}
## objetivo = {"texto", "tipo", "nome", "de", "propriedade", "comparacao", "valor", "quantos", "raio", "opcional"}
## Tipos:
##   contagem   - a contagem "nome" (caixinha Contar) subiu "quantos" desde que a missão começou
##   evento     - o evento "nome" aconteceu "quantos" vezes
##   propriedade- a propriedade de "de" (jogador, mundo ou o nome de uma entidade) compara com "valor"
##   regiao     - o jogador está dentro da região "nome"
##   perto      - o jogador está a até "raio" m da entidade com o nome (ou de alguma do modelo) "nome"
##   conversa   - a conversa "nome" terminou
##   caixinha   - a caixinha de cálculo "nome" (recebe o jogador) diz sim
##   manual     - só quando uma regra usa "Cumprir objetivo"

const TIPOS := ["contagem", "evento", "propriedade", "regiao", "perto", "conversa", "caixinha", "manual"]
const NOME_TIPO := {"contagem": "Uma contagem chega a", "evento": "Um evento acontece", "propriedade": "Uma propriedade",
	"regiao": "O jogador chega numa região", "perto": "O jogador chega perto de", "conversa": "Uma conversa termina",
	"caixinha": "Uma caixinha sua diz sim", "manual": "Uma regra diz que cumpriu"}
const ESTADOS := ["nenhum", "ativa", "concluída", "falhou"]


static func nova(id: String, nome: String) -> Dictionary:
	return {"id": id, "nome": nome, "descricao": "", "em_ordem": true, "avisar": true, "tempo_limite": 0.0, "proxima": "",
		"objetivos": [], "falha": []}


static func objetivo(tipo := "contagem") -> Dictionary:
	return {"texto": "", "tipo": tipo, "nome": "", "de": "jogador", "propriedade": "", "comparacao": "≥", "valor": 1.0,
		"quantos": 1.0, "raio": 3.0, "opcional": false}


static func achar(missoes: Dictionary, texto: String) -> Dictionary:
	if missoes.has(texto):
		return missoes[texto]
	var s := Catalogo.simples(texto)
	for m: Dictionary in missoes.values():
		if Catalogo.simples(str(m.get("nome", ""))) == s:
			return m
	return {}


# --- no jogo -------------------------------------------------------------------------------------

static func estado(sim: CowSim, m: Dictionary) -> String:
	return str(sim.missoes.get(str(m.get("id", "")), {}).get("estado", "nenhum"))


static func comecar(sim: CowSim, m: Dictionary) -> bool:
	if m.is_empty() or estado(sim, m) == "ativa":
		return false
	var st := {"estado": "ativa", "inicio": sim.tempo, "base": {}, "feitos": {}, "eventos": {}, "ordem": sim._ordem_missao}
	sim._ordem_missao += 1
	var objs: Array = m.get("objetivos", [])
	for i in objs.size():
		var o: Dictionary = objs[i]
		if str(o.get("tipo", "")) == "contagem":
			st["base"][str(i)] = float(sim.contagens.get(str(o.get("nome", "")), 0.0))
	sim.missoes[str(m["id"])] = st
	if bool(m.get("avisar", true)):
		sim.avisos_tela.append({"texto": "Nova missão: " + str(m.get("nome", "")), "ate": sim.tempo + 4.0})
	_evento(sim, "comeca", m, "")
	return true


static func terminar(sim: CowSim, m: Dictionary, deu_certo: bool) -> void:
	var st: Dictionary = sim.missoes.get(str(m.get("id", "")), {})
	if st.is_empty() or st["estado"] != "ativa":
		return
	st["estado"] = "concluída" if deu_certo else "falhou"
	st["fim"] = sim.tempo
	if bool(m.get("avisar", true)):
		sim.avisos_tela.append({"texto": ("Missão concluída: " if deu_certo else "Missão falhou: ") + str(m.get("nome", "")), "ate": sim.tempo + 4.0})
	_evento(sim, "conclui" if deu_certo else "falha", m, "")
	if deu_certo and str(m.get("proxima", "")) != "":
		comecar(sim, achar(sim.projeto.missoes, str(m["proxima"])))


## Marca um objetivo como cumprido (o número, de 0, ou o texto dele).
static func cumprir(sim: CowSim, m: Dictionary, qual: Variant) -> bool:
	var st: Dictionary = sim.missoes.get(str(m.get("id", "")), {})
	if st.is_empty() or st["estado"] != "ativa":
		return false
	var objs: Array = m.get("objetivos", [])
	var i := -1
	if qual is float or qual is int:
		i = int(qual)
	else:
		for k in objs.size():
			if Catalogo.simples(str(objs[k].get("texto", ""))) == Catalogo.simples(str(qual)):
				i = k
	if i < 0 or i >= objs.size() or st["feitos"].has(str(i)):
		return false
	_feito(sim, m, st, i)
	return true


static func _feito(sim: CowSim, m: Dictionary, st: Dictionary, i: int) -> void:
	st["feitos"][str(i)] = true
	_evento(sim, "objetivo", m, str(m["objetivos"][i].get("texto", "")))
	_talvez_concluir(sim, m, st)


static func _talvez_concluir(sim: CowSim, m: Dictionary, st: Dictionary) -> void:
	var objs: Array = m.get("objetivos", [])
	for i in objs.size():
		if not bool(objs[i].get("opcional", false)) and not st["feitos"].has(str(i)):
			return
	if not objs.is_empty():
		terminar(sim, m, true)


static func _evento(sim: CowSim, quando: String, m: Dictionary, objetivo_texto: String) -> void:
	var dados := {"missão": str(m.get("nome", "")), "objetivo": objetivo_texto}
	for k: String in ["missao:%s:" % quando, "missao:%s:%s" % [quando, Catalogo.simples(str(m.get("nome", "")))]]:
		if sim._globais.has(k):
			sim._fila.append([k, dados, null, sim._geracao + 1])


## Um evento do jogo aconteceu: soma nos objetivos que esperam por ele.
static func ouviu(sim: CowSim, nome: String) -> void:
	for id: String in sim.missoes:
		var st: Dictionary = sim.missoes[id]
		if st["estado"] != "ativa":
			continue
		var m: Dictionary = sim.projeto.missoes.get(id, {})
		var objs: Array = m.get("objetivos", [])
		for i in objs.size():
			var o: Dictionary = objs[i]
			if str(o.get("tipo", "")) == "evento" and str(o.get("nome", "")) == nome:
				st["eventos"][str(i)] = int(st["eventos"].get(str(i), 0)) + 1


## Confere as missões ativas (o jogo chama umas 4 vezes por segundo).
static func passo(sim: CowSim) -> void:
	for id: String in sim.missoes.keys():
		var st: Dictionary = sim.missoes[id]
		if st["estado"] != "ativa":
			continue
		var m: Dictionary = sim.projeto.missoes.get(id, {})
		if m.is_empty():
			continue
		var lim := float(m.get("tempo_limite", 0.0))
		if lim > 0.0 and sim.tempo - float(st["inicio"]) > lim:
			terminar(sim, m, false)
			continue
		var falhou := false
		for o: Dictionary in m.get("falha", []):
			if _cumpriu(sim, m, st, o, -1):
				falhou = true
				break
		if falhou:
			terminar(sim, m, false)
			continue
		var objs: Array = m.get("objetivos", [])
		for i in objs.size():
			if st["feitos"].has(str(i)):
				continue
			if _cumpriu(sim, m, st, objs[i], i):
				_feito(sim, m, st, i)
				if st["estado"] != "ativa":
					break
			if bool(m.get("em_ordem", true)) and not bool(objs[i].get("opcional", false)):
				break  # em ordem: só o primeiro que falta (os opcionais não seguram)


static func _jogador(sim: CowSim) -> CowEntidade:
	var s: Variant = sim.camera.get("seguir")
	return s if s is CowEntidade and (s as CowEntidade).viva else null


## O quanto falta: [feito, alvo] (para mostrar "3/5"); alvo 0 = sim ou não.
static func progresso(sim: CowSim, st: Dictionary, o: Dictionary, i: int) -> Array:
	match str(o.get("tipo", "")):
		"contagem":
			var v := float(sim.contagens.get(str(o.get("nome", "")), 0.0)) - float(st.get("base", {}).get(str(i), 0.0))
			return [maxf(v, 0.0), float(o.get("quantos", 1.0))]
		"evento":
			return [float(st.get("eventos", {}).get(str(i), 0)), float(o.get("quantos", 1.0))]
	return [0.0, 0.0]


static func _cumpriu(sim: CowSim, m: Dictionary, st: Dictionary, o: Dictionary, i: int) -> bool:
	var nome := str(o.get("nome", ""))
	match str(o.get("tipo", "")):
		"contagem", "evento":
			if i < 0:  # numa condição de falha conta o total do jogo
				return float(sim.contagens.get(nome, 0.0)) >= float(o.get("quantos", 1.0)) if o["tipo"] == "contagem" else false
			var pr := progresso(sim, st, o, i)
			return float(pr[0]) >= float(pr[1])
		"propriedade":
			var de := str(o.get("de", "jogador"))
			var e: CowEntidade = sim.mundo if de == "mundo" else (_jogador(sim) if de == "jogador" else sim.achar_nome(de))
			if e == null:
				return de != "jogador" and de != "mundo" and i < 0  # a entidade com o nome sumiu: numa falha, isso conta (morreu)
			return CowOps.comparar(sim.ler(e, str(o.get("propriedade", ""))), str(o.get("comparacao", "≥")), o.get("valor", 0.0))
		"regiao":
			var j := _jogador(sim)
			return j != null and sim.regioes_de(j).has(Catalogo.simples(nome))
		"perto":
			var j2 := _jogador(sim)
			if j2 == null or not (j2.props.get("posicao") is Vector3):
				return false
			var alvo := sim.achar_nome(nome)
			var lista: Array = [alvo] if alvo else sim.todas(sim.projeto.resolver_modelo(nome))
			for x: CowEntidade in lista:
				if x and x.props.get("posicao") is Vector3 and (x.props["posicao"] as Vector3).distance_to(j2.props["posicao"]) <= float(o.get("raio", 3.0)):
					return true
			return false
		"conversa":
			var c := CowConversa.achar(sim.projeto, nome)
			var cid := str(c.get("id", nome))
			for r: Array in sim.conversas_feitas:
				if r[0] == cid and float(r[1]) >= float(st.get("inicio", 0.0)):
					return true
			return false
		"caixinha":
			var cx := CowIA._caixinha_em(sim.projeto, nome)
			return cx != "" and bool(CowTipos.para("sim_nao", sim._calcular_caixinha(cx, _jogador(sim))))
	return false


## Os objetivos como frases: "✓ Falar com a ferreira", "Derrotar lobos (3/5)". Em ordem, só até o atual.
static func frases(sim: CowSim, m: Dictionary, todas := false) -> Array:
	var st: Dictionary = sim.missoes.get(str(m.get("id", "")), {})
	var r: Array = []
	var objs: Array = m.get("objetivos", [])
	for i in objs.size():
		var o: Dictionary = objs[i]
		var feito: bool = st.get("feitos", {}).has(str(i))
		var t := str(o.get("texto", ""))
		var pr := progresso(sim, st, o, i)
		if float(pr[1]) > 1.0 and not feito:
			t += " (%d/%d)" % [int(minf(pr[0], pr[1])), int(pr[1])]
		if bool(o.get("opcional", false)):
			t += " (opcional)"
		r.append(("✓ " if feito else "") + t)
		if not todas and not feito and bool(m.get("em_ordem", true)) and not bool(o.get("opcional", false)):
			break
	return r


## O objetivo que falta agora (texto com progresso), ou "".
static func atual(sim: CowSim, m: Dictionary) -> String:
	for f: String in frases(sim, m):
		if not f.begins_with("✓ "):
			return f
	return ""


## A missão ativa mais recente (para {missão} e {objetivo} nas telas), ou {}.
static func principal(sim: CowSim) -> Dictionary:
	var melhor := {}
	var ordem := -1
	for id: String in sim.missoes:
		var st: Dictionary = sim.missoes[id]
		if st["estado"] == "ativa" and int(st.get("ordem", 0)) > ordem and sim.projeto.missoes.has(id):
			ordem = int(st.get("ordem", 0))
			melhor = sim.projeto.missoes[id]
	return melhor
