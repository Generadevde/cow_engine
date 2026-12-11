class_name CowMente
extends RefCounted
## Uma mente (Estúdio de IA): o que uma entidade precisa, como ela é, o que sente, o que percebe e
## como decide. Fica ligada a um modelo (campo "mente" do modelo; os filhos herdam).
##
## Decisão por pontuação: cada comportamento tem considerações (uma medida do mundo, levada para
## 0..1 por uma curva); a nota do comportamento é o produto delas vezes o peso. O de nota maior vira o
## estado da entidade, e as regras fazem o resto ("Ao entrar no estado comer" → ir até a comida...).
## Nada aqui sabe o que é fome ou medo: necessidades, traços e emoções são propriedades com nome livre.
##
## mente = {"id", "nome", "pensar": segundos entre decisões, "inercia": vantagem de quem já está
##   fazendo, "acaso": 0..1 de sorte na decisão, "necessidades": [{"nome", "inicio", "por_hora", "min",
##   "max"}], "tracos": [{"nome", "de", "ate"}], "emocoes": [{"nome", "repouso", "volta_por_hora"}],
##   "percepcao": {"ver", "angulo", "ouvir", "paredes", "percebe": [modelos]},
##   "comportamentos": [{"nome", "peso", "ligado", "consideracoes": [consideração]}],
##   "decisao", "arvore", "estados", "plano" (os outros jeitos de decidir: veja CowDecisao),
##   "memoria": {"limite": quantas lembranças cabem (0 = sem limite), "esquece_por_hora"}}
## consideração = {"entrada", "prop", "modelo", "raio", "tipo", "assunto", "medida", "caixinha",
##   "de", "ate", "curva"}

const ENTRADAS := ["propriedade", "distancia", "quantos", "percebidos", "hora", "relacao", "lembranca", "tempo_nele", "caixinha", "acaso", "sinal", "ordem", "fim"]
const NOME_ENTRADA := {
	"propriedade": "Uma propriedade dela",
	"distancia": "Distância até o mais perto de um modelo",
	"quantos": "Quantos de um modelo há por perto",
	"percebidos": "Quantos de um modelo ela percebe",
	"hora": "A hora do dia",
	"relacao": "Relação com o mais perto de um modelo",
	"lembranca": "Uma lembrança",
	"tempo_nele": "Há quanto tempo está neste comportamento",
	"caixinha": "Uma caixinha de cálculo sua",
	"acaso": "Sorte (um número ao acaso)",
	"sinal": "Há quanto tempo recebeu um sinal (s)",
	"ordem": "A ordem do grupo é esta (1 = sim)",
	"fim": "A ação acabou de terminar (1 = sim)",
}
const CURVAS := ["sobe", "desce", "sobe devagar", "sobe rápido", "desce devagar", "desce rápido", "meio", "pontas", "degrau", "dentro", "fora"]
const NOME_CURVA := {
	"sobe": "sobe reto", "desce": "desce reto", "sobe devagar": "sobe devagar e depois rápido",
	"sobe rápido": "sobe rápido e depois devagar", "desce devagar": "desce devagar e depois rápido",
	"desce rápido": "desce rápido e depois devagar", "meio": "alto no meio", "pontas": "alto nas pontas",
	"degrau": "0 até o meio, 1 depois", "dentro": "1 entre os dois valores, 0 fora", "fora": "0 entre os dois valores, 1 fora",
}


static func nova(id: String, nome: String) -> Dictionary:
	return {"id": id, "nome": nome, "pensar": 0.5, "inercia": 0.15, "acaso": 0.0,
		"necessidades": [], "tracos": [], "emocoes": [],
		"percepcao": {"ver": 12.0, "angulo": 140.0, "ouvir": 4.0, "paredes": true, "percebe": [], "reagir": true, "lembrar": false},
		"memoria": {"limite": 0.0, "esquece_por_hora": 0.0},
		"decisao": "pontuacao", "arvore": {}, "estados": {"inicial": "", "lista": [], "qualquer": []}, "plano": CowDecisao.plano_novo(),
		"comportamentos": []}


static func necessidade(nome: String) -> Dictionary:
	return {"nome": nome, "inicio": 0.0, "por_hora": 5.0, "min": 0.0, "max": 100.0}


static func traco(nome: String) -> Dictionary:
	return {"nome": nome, "de": 0.0, "ate": 100.0}


static func emocao(nome: String) -> Dictionary:
	return {"nome": nome, "repouso": 0.0, "volta_por_hora": 20.0}


static func comportamento(nome: String) -> Dictionary:
	return {"nome": nome, "peso": 1.0, "ligado": true, "consideracoes": []}


static func consideracao(entrada := "propriedade") -> Dictionary:
	var c := {"entrada": entrada, "prop": "", "modelo": "", "raio": 10.0, "tipo": "amizade", "assunto": "",
		"medida": "há quanto tempo", "caixinha": "", "de": 0.0, "ate": 100.0, "curva": "sobe"}
	match entrada:
		"distancia":
			c["ate"] = 15.0
			c["curva"] = "desce"
		"quantos", "percebidos":
			c["ate"] = 5.0
		"hora":
			c["de"] = 8.0
			c["ate"] = 18.0
			c["curva"] = "dentro"
		"relacao":
			c["de"] = -100.0
		"lembranca":
			c["ate"] = 60.0
			c["curva"] = "desce"
		"tempo_nele":
			c["ate"] = 30.0
			c["curva"] = "desce"
		"acaso":
			c["ate"] = 1.0
		"sinal":
			c["ate"] = 10.0
			c["curva"] = "desce"
		"ordem", "fim":
			c["ate"] = 1.0
	return c


## A mente pelo id ou pelo nome. Vazio se não existe.
static func achar(mentes: Dictionary, texto: String) -> Dictionary:
	if mentes.has(texto):
		return mentes[texto]
	var s := Catalogo.simples(texto)
	for m: Dictionary in mentes.values():
		if Catalogo.simples(str(m.get("nome", ""))) == s:
			return m
	return {}


## Uma medida levada para 0..1 pela curva.
static func nota(c: Dictionary, x: float) -> float:
	var de := float(c.get("de", 0.0))
	var ate := float(c.get("ate", 1.0))
	var cv := str(c.get("curva", "sobe"))
	if cv == "dentro" or cv == "fora":
		var dentro := (x >= de and x <= ate) if de <= ate else (x >= de or x <= ate)  # 22 até 6 passa da meia-noite
		return 1.0 if dentro == (cv == "dentro") else 0.0
	var u := 0.0 if is_equal_approx(de, ate) else clampf((x - de) / (ate - de), 0.0, 1.0)
	return curva(cv, u)


static func curva(nome: String, u: float) -> float:
	match nome:
		"sobe":
			return u
		"desce":
			return 1.0 - u
		"sobe devagar":
			return u * u
		"sobe rápido":
			return 1.0 - (1.0 - u) * (1.0 - u)
		"desce devagar":
			return 1.0 - u * u
		"desce rápido":
			return (1.0 - u) * (1.0 - u)
		"meio":
			return 4.0 * u * (1.0 - u)
		"pontas":
			return 1.0 - 4.0 * u * (1.0 - u)
		"degrau":
			return 1.0 if u >= 0.5 else 0.0
	return u


## Uma chave que diz o que a consideração mede (duas com a mesma chave medem a mesma coisa).
static func chave(c: Dictionary) -> String:
	match str(c.get("entrada", "")):
		"propriedade":
			return "propriedade:" + str(c.get("prop", ""))
		"distancia", "percebidos":
			return "%s:%s" % [c["entrada"], c.get("modelo", "")]
		"quantos":
			return "quantos:%s:%s" % [c.get("modelo", ""), snappedf(float(c.get("raio", 10.0)), 0.1)]
		"relacao":
			return "relacao:%s:%s" % [c.get("tipo", ""), c.get("modelo", "")]
		"lembranca":
			return "lembranca:%s:%s" % [c.get("assunto", ""), c.get("medida", "")]
		"caixinha":
			return "caixinha:" + str(c.get("caixinha", ""))
		"sinal", "ordem", "fim":
			return "%s:%s" % [c["entrada"], c.get("assunto", "")]
	return str(c.get("entrada", ""))


## As notas de todos os comportamentos ligados: nome -> nota. "medir" recebe uma consideração e o nome
## do comportamento e devolve o número medido. "aprendido": nome -> quanto a entidade aprendeu a gostar (+) ou não (−) dele.
## Sem "rng", a sorte da mente não entra (para o laboratório mostrar o mesmo número sempre).
static func pontuar(m: Dictionary, medir: Callable, aprendido := {}, atual := "", rng: RandomNumberGenerator = null) -> Dictionary:
	var r := {}
	var inercia := float(m.get("inercia", 0.0))
	var acaso := float(m.get("acaso", 0.0))
	for b: Dictionary in m.get("comportamentos", []):
		if not bool(b.get("ligado", true)):
			continue
		var nome := str(b.get("nome", ""))
		if nome == "":
			continue
		var cs: Array = b.get("consideracoes", [])
		var s := 1.0
		if not cs.is_empty():
			# o produto, com a compensação de quem tem muitas considerações (senão quem tem mais perde sempre)
			var compensa := 1.0 - 1.0 / cs.size()
			for c: Dictionary in cs:
				var v := nota(c, float(medir.call(c, nome)))
				v += (1.0 - v) * compensa * v
				s *= v
				if s <= 0.0:
					break
		s *= maxf(float(b.get("peso", 1.0)), 0.0) * maxf(1.0 + float(aprendido.get(nome, 0.0)), 0.0)
		if nome == atual:
			s *= 1.0 + inercia
		if rng and acaso > 0.0:
			s *= 1.0 - acaso * rng.randf()
		r[nome] = s
	return r


## O comportamento escolhido: o de nota maior (acima de zero). Vazio se nenhum vale nada.
static func escolher(pontos: Dictionary) -> String:
	var melhor := ""
	var mv := 0.0
	for k: String in pontos:
		if float(pontos[k]) > mv:
			mv = pontos[k]
			melhor = k
	return melhor


## Os nomes das propriedades que a mente cria (necessidades, traços e emoções).
static func propriedades(m: Dictionary) -> Array:
	var r: Array = []
	for campo: String in ["necessidades", "tracos", "emocoes"]:
		for x: Dictionary in m.get(campo, []):
			if str(x.get("nome", "")) != "":
				r.append(str(x["nome"]))
	return r


static func nomes_comportamentos(m: Dictionary) -> Array:
	return m.get("comportamentos", []).map(func(b: Dictionary) -> String: return str(b.get("nome", "")))
