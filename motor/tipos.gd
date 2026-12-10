class_name CowTipos
## Os tipos de valor que passam pelos fios das caixinhas e moram nas propriedades.
## Uma entidade é guardada como o próprio objeto CowEntidade; no arquivo vira {"ent": id}.

const FLUXO := "fluxo"  ## o fio branco: "o que acontece depois"

const TIPOS := {
	"num": {"nome": "Número", "cor": Color(0.38, 0.62, 0.95)},
	"texto": {"nome": "Texto", "cor": Color(0.93, 0.52, 0.70)},
	"sim_nao": {"nome": "Sim ou não", "cor": Color(0.90, 0.36, 0.33)},
	"lista": {"nome": "Lista", "cor": Color(0.95, 0.80, 0.30)},
	"tabela": {"nome": "Tabela", "cor": Color(0.95, 0.58, 0.25)},
	"entidade": {"nome": "Entidade", "cor": Color(0.45, 0.82, 0.55)},
	"ponto": {"nome": "Ponto", "cor": Color(0.70, 0.52, 0.95)},
	"opcao": {"nome": "Opção", "cor": Color(0.62, 0.66, 0.70)},
	"qualquer": {"nome": "Qualquer", "cor": Color(0.72, 0.74, 0.76)},
	"fluxo": {"nome": "Depois", "cor": Color(0.95, 0.95, 0.92)},
}

## Os tipos que uma propriedade pode ter (a lista que aparece para o usuário).
const DE_PROPRIEDADE := ["num", "texto", "sim_nao", "lista", "tabela", "entidade", "ponto", "opcao"]


static func nome(tipo: String) -> String:
	return TIPOS.get(tipo, TIPOS["qualquer"])["nome"]


static func cor(tipo: String) -> Color:
	return TIPOS.get(tipo, TIPOS["qualquer"])["cor"]


static func padrao(tipo: String, opcoes: Array = []) -> Variant:
	match tipo:
		"num":
			return 0.0
		"texto":
			return ""
		"sim_nao":
			return false
		"lista":
			return []
		"tabela":
			return {}
		"ponto":
			return Vector3.ZERO
		"opcao":
			return opcoes[0] if not opcoes.is_empty() else ""
	return null


## Um fio de "de" pode ir para uma entrada "para"?
static func compativel(de: String, para: String) -> bool:
	if de == FLUXO or para == FLUXO:
		return de == para
	if de == para or de == "qualquer" or para == "qualquer":
		return true
	if para == "texto":
		return true  # tudo vira texto
	if para == "opcao" and de == "texto" or para == "texto" and de == "opcao":
		return true
	if para == "sim_nao" and de == "num":
		return true
	return false


## Converte um valor para o tipo pedido, sem dar erro.
static func para(tipo: String, v: Variant) -> Variant:
	match tipo:
		"num":
			if v is float or v is int:
				return float(v)
			if v is bool:
				return 1.0 if v else 0.0
			if v is String and v.is_valid_float():
				return v.to_float()
			return 0.0
		"texto", "opcao":
			return texto(v) if not (v is String) else v
		"sim_nao":
			if v is bool:
				return v
			if v is float or v is int:
				return v != 0
			if v is String:
				return v != "" and v != "não" and v != "nao"
			return v != null
		"lista":
			return v if v is Array else ([] if v == null else [v])
		"tabela":
			return v if v is Dictionary else {}
		"ponto":
			if v is Vector3:
				return v
			if v is Vector2:
				return Vector3(v.x, 0, v.y)
			if v is CowEntidade:
				return v.props.get("posicao", Vector3.ZERO)
			return Vector3.ZERO
		"entidade":
			return v if v is CowEntidade else null
	return v


## Como o valor aparece para uma pessoa (no registro, no depurador).
static func texto(v: Variant) -> String:
	if v == null:
		return "nada"
	if v is bool:
		return "sim" if v else "não"
	if v is float:
		if is_equal_approx(v, roundf(v)) and absf(v) < 1e15:
			return str(int(roundf(v)))
		return str(snappedf(v, 0.01))
	if v is CowEntidade:
		return v.rotulo()
	if v is Vector3:
		return "(%s, %s, %s)" % [texto(v.x), texto(v.y), texto(v.z)]
	if v is Array:
		var partes := []
		for i in mini(v.size(), 8):
			partes.append(texto(v[i]))
		return "[" + ", ".join(partes) + (", …" if v.size() > 8 else "") + "]"
	if v is Dictionary:
		var partes := []
		for k in v:
			partes.append("%s: %s" % [texto(k), texto(v[k])])
			if partes.size() >= 6:
				break
		return "{" + ", ".join(partes) + "}"
	return str(v)


## Para guardar em arquivo: tira os objetos e os vetores.
static func para_json(v: Variant) -> Variant:
	if v is CowEntidade:
		return {"ent": v.id}
	if v is Vector3:
		return {"ponto": [v.x, v.y, v.z]}
	if v is Array:
		var r := []
		for x in v:
			r.append(para_json(x))
		return r
	if v is Dictionary:
		var r := {}
		for k in v:
			r[str(k)] = para_json(v[k])
		return r
	return v


## O contrário de para_json. "achar" troca um número de entidade pela entidade.
static func de_json(v: Variant, achar: Callable = Callable()) -> Variant:
	if v is Dictionary:
		if v.size() == 1 and v.has("ent"):
			return achar.call(int(v["ent"])) if achar.is_valid() else null
		if v.size() == 1 and v.has("ponto") and v["ponto"] is Array and v["ponto"].size() == 3:
			var p: Array = v["ponto"]
			return Vector3(p[0], p[1], p[2])
		var r := {}
		for k in v:
			r[k] = de_json(v[k], achar)
		return r
	if v is Array:
		var r := []
		for x in v:
			r.append(de_json(x, achar))
		return r
	if v is int:
		return float(v)
	return v
