class_name CowConstrucao
## Construção: paredes, pisos, telhados, escadas, portas e janelas feitos de propriedades (não de
## peças desenhadas). Cada parte é uma entidade comum (dá para pôr regras, destruir, copiar, virar
## carimbo); a forma vem da aparência especial "@parede", "@piso" etc. e a malha é gerada aqui.
##
## Convenções: a posição da entidade é o chão daquela parte; "giro" vira em volta do eixo de cima;
## parede corre ao longo do x local (comprimento), com altura e espessura; piso e telhado cobrem
## "largura" (x) por "fundo" (z). O material e a tinta são os do catálogo (Estúdio de Materiais).

const FORMAS := ["@parede", "@piso", "@telhado", "@escada", "@porta", "@janela"]
## Os modelos que a construção cria no projeto na primeira vez (todos na camada Construções).
const MODELOS := {
	"parede": {"nome": "Parede", "aparencia": "@parede", "props": [["comprimento", "num", 4.0], ["altura", "num", 3.0], ["espessura", "num", 0.2], ["material", "num", 5.0], ["tinta", "num", 19.0], ["solido", "sim_nao", true], ["aberturas", "lista", []]]},
	"piso": {"nome": "Piso", "aparencia": "@piso", "props": [["largura", "num", 4.0], ["fundo", "num", 4.0], ["espessura", "num", 0.15], ["material", "num", 5.0], ["tinta", "num", 18.0]]},
	"telhado": {"nome": "Telhado", "aparencia": "@telhado", "props": [["largura", "num", 4.0], ["fundo", "num", 4.0], ["inclinacao", "num", 0.7], ["beiral", "num", 0.4], ["material", "num", 15.0], ["tinta", "num", 16.0]]},
	"escada": {"nome": "Escada", "aparencia": "@escada", "props": [["largura", "num", 1.2], ["comprimento", "num", 4.0], ["altura", "num", 3.0], ["material", "num", 5.0], ["tinta", "num", 19.0]]},
	"porta": {"nome": "Porta", "aparencia": "@porta", "props": [["largura", "num", 1.0], ["altura", "num", 2.1], ["material", "num", 5.0], ["tinta", "num", 20.0], ["aberta", "sim_nao", false], ["solido", "sim_nao", true]]},
	"janela": {"nome": "Janela", "aparencia": "@janela", "props": [["largura", "num", 1.2], ["altura", "num", 1.0], ["material", "num", 5.0], ["tinta", "num", 20.0]]},
}

static var _cache := {}


## Cria no projeto os modelos de construção que faltam (e a regra que abre e fecha a porta).
static func preparar(p: CowProjeto) -> void:
	for id: String in MODELOS:
		if p.modelos.has(id):
			continue
		var d: Dictionary = MODELOS[id]
		var m := CowProjeto.novo_modelo_vazio(id, d["nome"])
		m["aparencia"] = d["aparencia"]
		m["camada"] = "Construções"
		m["descricao"] = "Parte de construção (espaço Mundo › Construir). Mude os valores para mudar a forma."
		for pr: Array in d["props"]:
			m["propriedades"].append({"nome": pr[0], "tipo": pr[1], "inicial": pr[2]})
		p.modelos[id] = m
	if not p.regras.has("porta_abre"):
		var g := CowGrafo.new()
		g.id = "porta_abre"
		g.nome = "Porta abre e fecha"
		g.descricao = "Apertar E perto da porta abre ou fecha. Mude à vontade (porta trancada, que precisa de chave...)."
		var ev := g.novo_no("ev.interagir", {}, Vector2(0, 0))
		var le := g.novo_no("dado.ler", {"propriedade": "aberta"}, Vector2(0, 160))
		var nao := g.novo_no("log.nao", {}, Vector2(260, 160))
		var mu := g.novo_no("dado.mudar", {"propriedade": "aberta"}, Vector2(520, 0))
		g.ligar(ev, "então", mu, ">")
		g.ligar(le, "valor", nao, "valor")
		g.ligar(nao, "resultado", mu, "valor")
		p.regras["porta_abre"] = g
		if not (p.modelos["porta"]["regras"] as Array).has("porta_abre"):
			p.modelos["porta"]["regras"].append("porta_abre")


static func e_forma(peca: String) -> bool:
	return peca.begins_with("@")


static func _n(props: Dictionary, k: String, padrao: float) -> float:
	var v: Variant = props.get(k, padrao)
	return float(v) if (v is float or v is int) else padrao


static func _mat(props: Dictionary, k: String, padrao: int) -> int:
	var v: Variant = props.get(k, padrao)
	if v is String:
		var id := Catalogo.id_de(v)
		return id if id > 0 else padrao
	return int(v) if (v is float or v is int) else padrao


## A malha de uma forma de construção com estas propriedades (guardada para reaproveitar).
static func malha(forma: String, props: Dictionary) -> Array:
	var chave := forma
	for k in ["comprimento", "altura", "espessura", "largura", "fundo", "inclinacao", "beiral", "material", "tinta", "aberturas"]:
		if props.has(k):
			chave += "|%s=%s" % [k, str(props[k])]
	if _cache.has(chave):
		return _cache[chave]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := _mat(props, "material", 5)
	var tinta := int(_n(props, "tinta", 19.0))
	match forma:
		"@parede":
			_parede(st, props, mat, tinta)
		"@piso":
			var w := _n(props, "largura", 4.0)
			var d := _n(props, "fundo", 4.0)
			var e := _n(props, "espessura", 0.15)
			_caixa(st, Vector3(0, -e * 0.5, 0), Vector3(w, e, d), mat, tinta)
		"@telhado":
			_telhado(st, props, mat, tinta)
		"@escada":
			var w2 := _n(props, "largura", 1.2)
			var c := _n(props, "comprimento", 4.0)
			var a := _n(props, "altura", 3.0)
			var n := maxi(int(round(a / 0.2)), 1)
			for i in n:
				var h := a * (i + 1) / n
				_caixa(st, Vector3(0, h * 0.5, -c * 0.5 + c * (i + 0.5) / n), Vector3(w2, h, c / n), mat, tinta)
		"@porta":
			var w3 := _n(props, "largura", 1.0)
			var a3 := _n(props, "altura", 2.1)
			_caixa(st, Vector3(w3 * 0.5, a3 * 0.5, 0), Vector3(w3 - 0.04, a3 - 0.02, 0.06), mat, tinta)
			_caixa(st, Vector3(w3 * 0.85, a3 * 0.48, 0.05), Vector3(0.08, 0.08, 0.06), 1, 6)
		"@janela":
			var w4 := _n(props, "largura", 1.2)
			var a4 := _n(props, "altura", 1.0)
			var f := 0.08
			_caixa(st, Vector3(0, f * 0.5, 0), Vector3(w4, f, 0.12), mat, tinta)
			_caixa(st, Vector3(0, a4 - f * 0.5, 0), Vector3(w4, f, 0.12), mat, tinta)
			_caixa(st, Vector3(-w4 * 0.5 + f * 0.5, a4 * 0.5, 0), Vector3(f, a4, 0.12), mat, tinta)
			_caixa(st, Vector3(w4 * 0.5 - f * 0.5, a4 * 0.5, 0), Vector3(f, a4, 0.12), mat, tinta)
			_caixa(st, Vector3(0, a4 * 0.5, 0), Vector3(0.05, a4, 0.06), mat, tinta)
	var m := st.commit()
	var r := [m, m.get_aabb()]
	_cache[chave] = r
	return r


static func _parede(st: SurfaceTool, props: Dictionary, mat: int, tinta: int) -> void:
	var L := _n(props, "comprimento", 4.0)
	var H := _n(props, "altura", 3.0)
	var T := _n(props, "espessura", 0.2)
	var abs_: Array = []
	var ab: Variant = props.get("aberturas", [])
	if ab is Array:
		for a: Variant in ab:
			if a is Dictionary:
				abs_.append(a)
	abs_.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("centro", 0.0)) < float(b.get("centro", 0.0)))
	var x := -L * 0.5
	for a: Dictionary in abs_:
		var w := float(a.get("largura", 1.0))
		var c := float(a.get("centro", 0.0))
		var base := float(a.get("base", 0.0))
		var alt := float(a.get("altura", 2.1))
		var x0 := clampf(c - w * 0.5, -L * 0.5, L * 0.5)
		var x1 := clampf(c + w * 0.5, -L * 0.5, L * 0.5)
		if x0 > x + 0.001:
			_caixa(st, Vector3((x + x0) * 0.5, H * 0.5, 0), Vector3(x0 - x, H, T), mat, tinta)
		if base > 0.001:
			_caixa(st, Vector3((x0 + x1) * 0.5, base * 0.5, 0), Vector3(x1 - x0, base, T), mat, tinta)
		if base + alt < H - 0.001:
			_caixa(st, Vector3((x0 + x1) * 0.5, (base + alt + H) * 0.5, 0), Vector3(x1 - x0, H - base - alt, T), mat, tinta)
		x = maxf(x, x1)
	if x < L * 0.5 - 0.001:
		_caixa(st, Vector3((x + L * 0.5) * 0.5, H * 0.5, 0), Vector3(L * 0.5 - x, H, T), mat, tinta)


static func _telhado(st: SurfaceTool, props: Dictionary, mat: int, tinta: int) -> void:
	var w := _n(props, "largura", 4.0) + _n(props, "beiral", 0.4) * 2.0
	var d := _n(props, "fundo", 4.0) + _n(props, "beiral", 0.4) * 2.0
	var h := _n(props, "inclinacao", 0.7) * d * 0.5
	var e := 0.12
	var uv := Vector2(mat, tinta)
	# duas águas: de cada beira (z = ±d/2, y = 0) até a cumeeira (z = 0, y = h)
	for lado: float in [-1.0, 1.0]:
		var a := Vector3(-w * 0.5, 0, lado * d * 0.5)
		var b := Vector3(w * 0.5, 0, lado * d * 0.5)
		var c := Vector3(w * 0.5, h, 0)
		var dd := Vector3(-w * 0.5, h, 0)
		var n := (c - b).cross(a - b).normalized()
		if n.y < 0:
			n = -n
		var up := Vector3(0, e, 0)
		_quad(st, a + up, b + up, c + up, dd + up, n, uv)
		_quad(st, a, dd, c, b, -n, uv)
		_quad(st, a, b, b + up, a + up, Vector3(0, 0, lado), uv)
	# as pontas em triângulo
	var meio_uv := Vector2(_mat(props, "material", 15), tinta)
	for ponta: float in [-1.0, 1.0]:
		var x := ponta * (w * 0.5 - _n(props, "beiral", 0.4))
		var n2 := Vector3(ponta, 0, 0)
		var p1 := Vector3(x, 0, -d * 0.5 + _n(props, "beiral", 0.4))
		var p2 := Vector3(x, 0, d * 0.5 - _n(props, "beiral", 0.4))
		var p3 := Vector3(x, h * (1.0 - _n(props, "beiral", 0.4) * 2.0 / d), 0)
		for v: Vector3 in ([p1, p3, p2] if ponta > 0 else [p1, p2, p3]):
			st.set_normal(n2)
			st.set_uv(meio_uv)
			st.add_vertex(v)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, uv: Vector2) -> void:
	for v: Vector3 in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.set_uv(uv)
		st.add_vertex(v)


## Uma caixa (centro e tamanho) com o material e a tinta no UV, como as peças de cubinhos.
static func _caixa(st: SurfaceTool, c: Vector3, t: Vector3, mat: int, tinta: int) -> void:
	var h := t * 0.5
	var uv := Vector2(mat, tinta)
	var faces := [
		[Vector3(1, 0, 0), [Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(1, -1, 1)]],
		[Vector3(-1, 0, 0), [Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(-1, 1, -1), Vector3(-1, -1, -1)]],
		[Vector3(0, 1, 0), [Vector3(-1, 1, -1), Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, -1)]],
		[Vector3(0, -1, 0), [Vector3(-1, -1, 1), Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1)]],
		[Vector3(0, 0, 1), [Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1), Vector3(-1, -1, 1)]],
		[Vector3(0, 0, -1), [Vector3(-1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, -1, -1)]],
	]
	for f: Array in faces:
		var n: Vector3 = f[0]
		var vs: Array = f[1]
		var p := []
		for v: Vector3 in vs:
			p.append(c + v * h)
		_quad(st, p[0], p[1], p[2], p[3], n, uv)


# --- colisão --------------------------------------------------------------------------

## Se um círculo (x, z) de raio "r" bate em alguma parte sólida desta entidade.
static func bate(e_props: Dictionary, forma: String, ponto: Vector2, r: float, y: float) -> bool:
	if not bool(e_props.get("solido", false)) or forma == "@piso" or forma == "@escada" or forma == "@telhado":
		return false  # pisos e escadas são para andar em cima (CowVolume); o telhado fica no alto
	var pos: Vector3 = e_props.get("posicao", Vector3.ZERO)
	if y < pos.y - 0.5 or y > pos.y + _n(e_props, "altura", 3.0) - 0.2:
		return false
	var g := deg_to_rad(_n(e_props, "giro", 0.0))
	var u := Vector2(cos(g), -sin(g))
	var rel := ponto - Vector2(pos.x, pos.z)
	var ao_longo := rel.dot(u)
	var de_lado := absf(rel.dot(Vector2(-u.y, u.x)))
	match forma:
		"@parede":
			var L := _n(e_props, "comprimento", 4.0)
			if absf(ao_longo) > L * 0.5 + r or de_lado > _n(e_props, "espessura", 0.2) * 0.5 + r:
				return false
			var ab: Variant = e_props.get("aberturas", [])
			if ab is Array:
				for a: Variant in ab:
					if a is Dictionary and str(a.get("tipo", "")) == "porta" and float(a.get("base", 0.0)) < 0.3:
						var c := float(a.get("centro", 0.0))
						var w := float(a.get("largura", 1.0)) * 0.5
						if ao_longo > c - w + r * 0.5 and ao_longo < c + w - r * 0.5:
							return false
			return true
		"@porta":
			if bool(e_props.get("aberta", false)):
				return false
			var w2 := _n(e_props, "largura", 1.0)
			return ao_longo > -r and ao_longo < w2 + r and de_lado < 0.05 + r
	return rel.length() < _n(e_props, "raio_solido", 0.5) + r


## Abre uma porta ou janela numa parede, perto do ponto. Devolve {"aberturas" (a lista nova da
## parede), "modelo" e "props" da porta ou janela que vai no buraco}, ou {} se não cabe.
static func abrir(p: CowProjeto, parede: Dictionary, ponto: Vector3, tipo := "porta") -> Dictionary:
	var todas := {}
	if p.modelos.has("parede"):
		for pr: Dictionary in p.propriedades_de("parede"):
			todas[pr["nome"]] = pr.get("inicial")
	todas.merge(parede, true)
	var pos: Vector3 = todas.get("posicao", Vector3.ZERO)
	var g := deg_to_rad(_n(todas, "giro", 0.0))
	var u := Vector2(cos(g), -sin(g))
	var L := _n(todas, "comprimento", 4.0)
	var H := _n(todas, "altura", 3.0)
	var largura := 1.0 if tipo == "porta" else 1.2
	var alt := minf(2.1, H - 0.2) if tipo == "porta" else 1.0
	var base := 0.0 if tipo == "porta" else 1.0
	var c := clampf(Vector2(ponto.x - pos.x, ponto.z - pos.z).dot(u), -L * 0.5 + largura * 0.5 + 0.1, L * 0.5 - largura * 0.5 - 0.1)
	if L < largura + 0.2:
		return {}
	var lista: Array = []
	var ab: Variant = todas.get("aberturas", [])
	if ab is Array:
		for a: Variant in ab:
			if a is Dictionary:
				if absf(float(a.get("centro", 0.0)) - c) < (float(a.get("largura", 1.0)) + largura) * 0.5:
					return {}
				lista.append(a)
	lista.append({"tipo": tipo, "centro": c, "largura": largura, "altura": alt, "base": base})
	var meio := Vector2(pos.x, pos.z) + u * c
	var props := {"giro": _n(todas, "giro", 0.0), "material": todas.get("material", 5.0), "tinta": todas.get("tinta", 20.0)}
	if tipo == "porta":
		var dobradica := meio - u * largura * 0.5
		props["posicao"] = Vector3(dobradica.x, pos.y, dobradica.y)
		props["largura"] = largura
		props["altura"] = alt
		return {"aberturas": lista, "modelo": "porta", "props": props}
	props["posicao"] = Vector3(meio.x, pos.y + base, meio.y)
	props["largura"] = largura
	props["altura"] = alt
	return {"aberturas": lista, "modelo": "janela", "props": props}


# --- pontos de conexão (construção modular) ------------------------------------------------------

## A peça (aparência) de um modelo, olhando a herança.
static func peca_de(projeto: CowProjeto, modelo: String) -> String:
	var r := ""
	for m: Dictionary in projeto.cadeia(modelo):
		if str(m.get("aparencia", "")) != "":
			r = str(m["aparencia"])
	return r


## Os pontos de conexão de um modelo: os encaixes do Esqueleto da peça dele com nome começando por
## "conexão", no espaço da peça (metros, com o meio de baixo da peça no zero).
static func conexoes(projeto: CowProjeto, modelo: String) -> Array:
	var peca := peca_de(projeto, modelo)
	var esq: Dictionary = projeto.esqueletos.get(peca, {})
	if esq.is_empty():
		return []
	var info := CowMalhas.partes_da_peca(projeto, peca)
	if info.is_empty():
		return []
	var vox: float = info["vox"]
	var centro: Vector3 = info["centro"]
	var r: Array = []
	for e: Dictionary in esq.get("encaixes", []):
		if Catalogo.simples(str(e.get("nome", ""))).begins_with("conex"):
			var pos: Array = e.get("pos", [0, 0, 0])
			r.append(Vector3(float(pos[0]), float(pos[1]), float(pos[2])) * vox - centro)
	return r


## Onde a peça nova fica para um ponto de conexão dela grudar no ponto mais perto de uma vizinha (até
## "raio" metros do ponto p, no plano), ou null. vizinhas: [[modelo, props]]; altura_em: o chão (x, z).
## Devolve a posição (y acima do chão, como a "posicao" das entidades).
static func por_conexao(projeto: CowProjeto, modelo: String, p: Vector3, giro: float, vizinhas: Array, altura_em: Callable, raio := 2.0) -> Variant:
	var minhas := conexoes(projeto, modelo)
	if minhas.is_empty():
		return null
	var rot := Basis(Vector3.UP, deg_to_rad(giro))
	var melhor := raio
	var achou: Variant = null
	var cache := {}
	for v: Array in vizinhas:
		var pr: Dictionary = v[1]
		var q: Variant = pr.get("posicao")
		if not (q is Vector3) or Vector2(q.x - p.x, q.z - p.z).length() > 12.0:
			continue
		var mid := str(v[0])
		if not cache.has(mid):
			cache[mid] = conexoes(projeto, mid)
		var dela: Array = cache[mid]
		if dela.is_empty():
			continue
		var esc := float(pr.get("tamanho", 1.0)) if pr.get("tamanho") is float else 1.0
		var rb := Basis(Vector3.UP, deg_to_rad(float(pr.get("giro", 0.0)) if pr.get("giro") is float else 0.0)).scaled(Vector3.ONE * esc)
		var base_q := Vector3(q.x, float(altura_em.call(q.x, q.z)) + q.y, q.z)
		for t: Vector3 in dela:
			var tw := base_q + rb * t
			for s: Vector3 in minhas:
				var nova := tw - rot * s
				var d := Vector2(nova.x - p.x, nova.z - p.z).length()
				if d < melhor:
					melhor = d
					achou = nova
	if achou == null:
		return null
	var a: Vector3 = achou
	return Vector3(snappedf(a.x, 0.001), snappedf(a.y - float(altura_em.call(a.x, a.z)), 0.001), snappedf(a.z, 0.001))
