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
	p.mundo_inicial = "clareira"
	p.calendario["hora_inicial"] = 8.0
	_aventura(p)
	# afasta as caixinhas para ficarem folgadas no quadro
	for g: CowGrafo in p.regras.values() + p.caixinhas.values():
		for no: Dictionary in g.nos.values():
			no["pos"] = [no["pos"][0] * 1.5, no["pos"][1] * 1.25]
	return p


# --- a clareira: um mundo pequeno para andar e cortar árvores ------------------------

static func _no_dado(g: CowGrafo, op: String, v: Dictionary, x: float, y: float) -> String:
	return g.novo_no(op, v, Vector2(x, y))


static func _aventura(p: CowProjeto) -> void:
	var heroi := CowProjeto.novo_modelo_vazio("heroi", "Herói")
	heroi["descricao"] = "Quem o jogador controla."
	heroi["aparencia"] = "guerreiro"
	heroi["propriedades"] = [_pr("velocidade", "num", 4.0, 0.0), _pr("madeira", "num", 0.0, 0.0)]
	heroi["regras"] = ["andar", "cortar"]
	p.modelos["heroi"] = heroi
	var arv := CowProjeto.novo_modelo_vazio("arvore", "Árvore")
	arv["aparencia"] = "carvalho"
	arv["propriedades"] = [_pr("vida", "num", 3.0, 0.0, 3.0)]
	arv["regras"] = ["ser_cortada"]
	p.modelos["arvore"] = arv
	var pin := CowProjeto.novo_modelo_vazio("pinheiro", "Pinheiro")
	pin["herda"] = "arvore"
	pin["aparencia"] = "pinheiro"
	p.modelos["pinheiro"] = pin
	for d in [["pedra", "Pedra", "pedra", []], ["fogueira", "Fogueira", "fogueira", [_pr("luz", "num", 3.0, 0.0), _pr("efeito", "texto", "fogo")]], ["casa", "Casa", "casa", []]]:
		var m := CowProjeto.novo_modelo_vazio(d[0], d[1])
		m["aparencia"] = d[2]
		m["propriedades"] = d[3]
		p.modelos[d[0]] = m

	# um efeito de fogo de exemplo (espaço Efeitos), preso na fogueira pela propriedade "efeito"
	p.efeitos["fogo"] = CowEfeito.novo("fogo", "Fogo", "Fogo")

	# andar com o teclado e a câmera seguir
	var g := CowGrafo.new()
	g.id = "andar"
	g.nome = "Andar com o teclado"
	g.descricao = "W A S D (ou as setas) andam na velocidade do herói. A câmera segue o herói."
	var nasce := g.novo_no("ev.nascer", {}, Vector2(0, 0))
	var cam := g.novo_no("jog.camera", {"zoom": 16.0}, Vector2(260, 0))
	g.ligar(nasce, "então", cam, ">")
	var quadro := g.novo_no("ev.quadro", {}, Vector2(0, 200))
	var dir := g.novo_no("jog.direcao", {}, Vector2(0, 380))
	var se := g.novo_no("ctl.se", {}, Vector2(300, 200))
	var vel := g.novo_no("dado.ler", {"propriedade": "velocidade"}, Vector2(300, 400))
	var mul := g.novo_no("mat.multiplicar", {}, Vector2(560, 400))
	var mover := g.novo_no("esp.mover", {}, Vector2(560, 200))
	g.ligar(quadro, "então", se, ">")
	g.ligar(dir, "andando", se, "condição")
	g.ligar(se, "sim", mover, ">")
	g.ligar(dir, "direção", mover, "direção")
	g.ligar(vel, "valor", mul, "a")
	g.ligar(quadro, "dt", mul, "b")
	g.ligar(mul, "resultado", mover, "distância")
	p.regras[g.id] = g

	# cortar: E perto de uma árvore
	var c := CowGrafo.new()
	c.id = "cortar"
	c.nome = "Cortar árvore"
	c.descricao = "Apertando E perto de uma árvore (até 2,5 m), o herói interage com ela."
	var tecla := c.novo_no("ev.tecla", {"tecla": "E"}, Vector2(0, 0))
	var perto := c.novo_no("esp.mais_perto", {"raio": 2.5, "modelo": "arvore"}, Vector2(0, 160))
	var tem := c.novo_no("ent.existe", {}, Vector2(300, 220))
	var se2 := c.novo_no("ctl.se", {}, Vector2(300, 0))
	var inter := c.novo_no("ent.interagir", {}, Vector2(560, 0))
	c.ligar(tecla, "então", se2, ">")
	c.ligar(perto, "entidade", tem, "entidade")
	c.ligar(tem, "sim", se2, "condição")
	c.ligar(se2, "sim", inter, ">")
	c.ligar(perto, "entidade", inter, "alvo")
	p.regras[c.id] = c

	# a árvore: três golpes, vira toco, cresce de novo
	var a := CowGrafo.new()
	a.id = "ser_cortada"
	a.nome = "Ser cortada e crescer"
	a.descricao = "Cada golpe tira 1 de vida. Sem vida, vira toco e dá 3 de madeira para quem cortou. Depois de 30 segundos cresce de novo."
	var ev := a.novo_no("ev.interagir", {}, Vector2(0, 0))
	var le := a.novo_no("dado.ler", {"propriedade": "estado"}, Vector2(0, 200))
	var e_toco := a.novo_no("log.comparar", {"comparação": "=", "b": "toco"}, Vector2(260, 200))
	var se3 := a.novo_no("ctl.se", {}, Vector2(260, 0))
	var golpe := a.novo_no("dado.somar", {"propriedade": "vida", "quanto": -1.0}, Vector2(520, 0))
	var toc := a.novo_no("com.registrar", {"texto": "Toc!"}, Vector2(780, 0))
	var acabou := a.novo_no("log.comparar", {"comparação": "≤", "b": 0.0}, Vector2(780, 200))
	var se4 := a.novo_no("ctl.se", {}, Vector2(1040, 0))
	var vira := a.novo_no("jog.aparencia", {"peça": "toco"}, Vector2(1300, 0))
	var estado := a.novo_no("ctl.mudar_estado", {"estado": "toco"}, Vector2(1560, 0))
	var ganha := a.novo_no("dado.somar", {"propriedade": "madeira", "quanto": 3.0}, Vector2(1820, 0))
	var diz := a.novo_no("com.registrar", {"texto": "Você pegou 3 de madeira."}, Vector2(2080, 0))
	var espera := a.novo_no("ctl.esperar", {"segundos": 30.0}, Vector2(2340, 0))
	var cura := a.novo_no("dado.mudar", {"propriedade": "vida", "valor": 3.0}, Vector2(2600, 0))
	var volta := a.novo_no("jog.aparencia", {"peça": ""}, Vector2(2860, 0))
	var estado2 := a.novo_no("ctl.mudar_estado", {"estado": ""}, Vector2(3120, 0))
	var diz2 := a.novo_no("com.registrar", {"texto": "Uma árvore cresceu de novo."}, Vector2(3380, 0))
	a.ligar(ev, "então", se3, ">")
	a.ligar(le, "valor", e_toco, "a")
	a.ligar(e_toco, "sim", se3, "condição")
	a.ligar(se3, "não", golpe, ">")
	a.ligar(golpe, "então", toc, ">")
	a.ligar(toc, "então", se4, ">")
	a.ligar(golpe, "novo", acabou, "a")
	a.ligar(acabou, "sim", se4, "condição")
	a.ligar(se4, "sim", vira, ">")
	a.ligar(vira, "então", estado, ">")
	a.ligar(estado, "então", ganha, ">")
	a.ligar(ev, "quem", ganha, "entidade")
	a.ligar(ganha, "então", diz, ">")
	a.ligar(diz, "então", espera, ">")
	a.ligar(espera, "depois", cura, ">")
	a.ligar(cura, "então", volta, ">")
	a.ligar(volta, "então", estado2, ">")
	a.ligar(estado2, "então", diz2, ">")
	p.regras[a.id] = a

	# o mundo
	var t := CowTerreno.novo(48, 1.0)
	var ru := FastNoiseLite.new()
	ru.seed = 5
	ru.frequency = 0.05
	for j in t.n + 1:
		for i in t.n + 1:
			var x := i - 24.0
			var z := j - 24.0
			var d := Vector2(x, z).length()
			t.alturas[j * (t.n + 1) + i] = ru.get_noise_2d(x, z) * 1.2 * smoothstep(6.0, 20.0, d) + smoothstep(17.0, 25.0, d) * 2.5
	t.elevar(Vector3(10, 0, 10), 5.0, -1.6)
	t.pintar(Vector3(10, 0, 10), 3.6, CowTerreno.AGUA)
	t.pintar(Vector3(10, 0, 10), 4.6, 2)
	t.pintar(Vector3(10, 0, 10), 3.6, CowTerreno.AGUA)
	for k in 40:
		var f := k / 39.0
		t.pintar(Vector3(lerpf(-12.0, 3.0, f), 0, lerpf(-9.0, 2.0, f) + sin(f * 5.0)), 1.0, 1)
	for k in 30:
		var f := k / 29.0
		t.pintar(Vector3(lerpf(3.0, 20.0, f), 0, lerpf(2.0, -14.0, f)), 0.9, 1)
	t.pintar(Vector3(3, 0, 2), 2.2, 1)
	var ents := [
		{"modelo": "heroi", "nome": "Herói", "props": {"posicao": Vector3(1.2, 0, 3.6), "giro": 200.0}},
		{"modelo": "fogueira", "nome": "", "props": {"posicao": Vector3(3, 0, 2)}},
		{"modelo": "casa", "nome": "", "props": {"posicao": Vector3(-6, 0, -6), "giro": 15.0}},
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var postos := []
	var tent := 0
	while postos.size() < 34 and tent < 2000:
		tent += 1
		var pos := Vector3(rng.randf_range(-21, 21), 0, rng.randf_range(-21, 21))
		if Vector2(pos.x - 2, pos.z - 2).length() < 6.0 or Vector2(pos.x - 10, pos.z - 10).length() < 5.5 or Vector2(pos.x + 6, pos.z + 6).length() < 5.0:
			continue
		if t.tipo_em(pos.x, pos.z) != 0:
			continue
		var longe := true
		for q: Vector3 in postos:
			if q.distance_to(pos) < 3.2:
				longe = false
				break
		if longe:
			postos.append(pos)
	for i in postos.size():
		var mod := "pinheiro" if Vector2(postos[i].x, postos[i].z).length() > 13.0 and rng.randf() < 0.7 else "arvore"
		ents.append({"modelo": mod, "nome": "", "props": {"posicao": postos[i], "giro": rng.randf() * 360.0, "tamanho": rng.randf_range(0.85, 1.2)}})
	for i in 8:
		var pos := Vector3(rng.randf_range(-18, 18), 0, rng.randf_range(-18, 18))
		if Vector2(pos.x - 2, pos.z - 2).length() > 4.0:
			ents.append({"modelo": "pedra", "nome": "", "props": {"posicao": pos, "giro": rng.randf() * 360.0, "tamanho": rng.randf_range(0.6, 1.4)}})
	p.mundos["clareira"] = {"id": "clareira", "nome": "Clareira", "terreno": t.para_json(), "entidades": ents}


## Grava as peças de cubinhos do exemplo (feitas por código, para servir de ponto de partida).
static func gravar_pecas(pasta: String) -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	var g := Modelo.abrir(ProjectSettings.globalize_path("res://modelos/exemplo_guerreiro.cow.json"))
	if g:
		g.nome = "guerreiro"
		g.salvar(pasta.path_join("guerreiro.cow.json"))
	var rng := RandomNumberGenerator.new()
	var ru := FastNoiseLite.new()
	ru.seed = 11
	ru.frequency = 0.03
	ru.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	rng.seed = 3
	_salvar_peca(pasta, "carvalho", _carvalho(rng, ru), 0.13)
	_salvar_peca(pasta, "pinheiro", _pinheiro(rng, ru), 0.12)
	_salvar_peca(pasta, "toco", _toco(rng), 0.13)
	_salvar_peca(pasta, "pedra", _pedra(rng, ru), 0.1)
	_salvar_peca(pasta, "fogueira", _fogueira(rng), 0.06)
	_salvar_peca(pasta, "casa", _casa(rng), 0.125)


static func _salvar_peca(pasta: String, nome: String, cubos: Dictionary, vox: float) -> void:
	var m := Modelo.new()
	m.nome = nome
	m.vox = vox
	var menor_y := 1 << 20
	for c: Vector3i in cubos:
		menor_y = mini(menor_y, c.y)
	for c: Vector3i in cubos:
		var d := c - Vector3i(0, menor_y, 0)
		if m.cabe(d):
			m.cubos[d] = cubos[c]
	m.salvar(pasta.path_join(nome + ".cow.json"))


static func _V(mt: int, tn: int) -> int:
	return mt * 64 + tn


static func _bola(c: Dictionary, centro: Vector3, r: float, achata: float, rng: RandomNumberGenerator, ru: FastNoiseLite) -> void:
	var ri := int(ceil(r)) + 1
	for x in range(-ri, ri + 1):
		for y in range(-ri, ri + 1):
			for z in range(-ri, ri + 1):
				var p := Vector3(x, y / achata, z)
				var d := p.length() / r + ru.get_noise_3d((centro.x + x) * 9.0, (centro.y + y) * 9.0, (centro.z + z) * 9.0) * 0.28
				if d > 1.0 or (d > 0.80 and rng.randf() < 0.30):
					continue
				var t := 22
				if y < -r * 0.25 or rng.randf() < 0.28:
					t = 23
				elif rng.randf() < 0.10:
					t = 21
				c[Vector3i(int(round(centro.x)) + x, int(round(centro.y)) + y, int(round(centro.z)) + z)] = _V(11, t)


static func _tronco(c: Dictionary, alt: int, rng: RandomNumberGenerator) -> void:
	for y in alt:
		var r := 2.0 - y * 0.04 + (1.3 if y < 2 else 0.0)
		for x in range(-4, 5):
			for z in range(-4, 5):
				if Vector2(x, z).length() <= r:
					c[Vector3i(x, y, z)] = _V(5, 20 if rng.randf() < 0.7 else 19)


static func _carvalho(rng: RandomNumberGenerator, ru: FastNoiseLite) -> Dictionary:
	var c := {}
	var alt := 17
	_bola(c, Vector3(0, alt + 6, 0), 8.5, 0.85, rng, ru)
	for i in 5:
		var a := TAU * i / 5.0 + rng.randf_range(-0.4, 0.4)
		_bola(c, Vector3(cos(a) * rng.randf_range(4.5, 7.5), alt + rng.randf_range(1.0, 9.0), sin(a) * rng.randf_range(4.5, 7.5)), rng.randf_range(5.0, 7.5), 0.8, rng, ru)
	_tronco(c, alt + 5, rng)
	return c


static func _toco(rng: RandomNumberGenerator) -> Dictionary:
	var c := {}
	_tronco(c, 4, rng)
	for x in range(-2, 3):
		for z in range(-2, 3):
			if Vector2(x, z).length() <= 1.6:
				c[Vector3i(x, 4, z)] = _V(5, 18)
	for i in 3:
		var a := TAU * i / 3.0
		c[Vector3i(int(cos(a) * 4), 0, int(sin(a) * 4))] = _V(5, 19)
	return c


static func _pinheiro(rng: RandomNumberGenerator, ru: FastNoiseLite) -> Dictionary:
	var c := {}
	var alt := 50
	for y in alt - 5:
		for x in range(-2, 3):
			for z in range(-2, 3):
				if Vector2(x, z).length() <= 1.5:
					c[Vector3i(x, y, z)] = _V(5, 20)
	for y in range(10, alt):
		var k := float(alt - y)
		var saia := fposmod(float(y - 10), 7.0) / 7.0
		var r := minf(k * 0.17 + (1.0 - saia) * 2.8 + 0.5, 10.0)
		var ri := int(ceil(r))
		for x in range(-ri, ri + 1):
			for z in range(-ri, ri + 1):
				var d := Vector2(x, z).length() + ru.get_noise_3d(x * 11.0, y * 11.0, z * 11.0) * 1.6
				if d > r or (d < r - 3.0 and saia > 0.25) or rng.randf() < 0.12:
					continue
				var t := 23
				if d > r - 1.3 and saia < 0.45:
					t = 22 if rng.randf() < 0.85 else 21
				c[Vector3i(x, y, z)] = _V(11, t)
	return c


static func _pedra(rng: RandomNumberGenerator, ru: FastNoiseLite) -> Dictionary:
	var c := {}
	var rx := 6.0
	var ry := 4.5
	var rz := 5.0
	for x in range(-7, 8):
		for y in range(0, 7):
			for z in range(-6, 7):
				var d := Vector3(x / rx, y / ry, z / rz).length() + ru.get_noise_3d(x * 8.0, y * 8.0, z * 8.0) * 0.35
				if d <= 1.0:
					c[Vector3i(x, y, z)] = _V(10, 3 if rng.randf() < 0.5 else (2 if rng.randf() < 0.85 else 1))
	return c


static func _fogueira(rng: RandomNumberGenerator) -> Dictionary:
	var c := {}
	for i in 9:
		var a := TAU * i / 9.0
		for x in range(-2, 3):
			for y in range(0, 4):
				for z in range(-2, 3):
					if Vector3(x, y * 1.2, z).length() < 2.6:
						c[Vector3i(int(cos(a) * 9.0) + x, y, int(sin(a) * 9.0) + z)] = _V(10, 3 if rng.randf() < 0.5 else 2)
	for i in 3:
		var a2 := i * PI / 3.0 + 0.3
		for k in range(-8, 9):
			for dx in range(-1, 2):
				for dy in range(0, 3):
					c[Vector3i(int(cos(a2) * k) + dx * int(absf(sin(a2)) + 0.5), 1 + dy + (2 if k > 0 else 0), int(sin(a2) * k) + dx * int(absf(cos(a2)) + 0.5))] = _V(5, 20)
	for y in range(3, 24):
		var r := 5.2 * pow(1.0 - (y - 3) / 21.0, 0.75)
		for x in range(-6, 7):
			for z in range(-6, 7):
				var d := Vector2(x, z).length()
				if d <= r * (0.55 + 0.55 * rng.randf()):
					c[Vector3i(x, y, z)] = _V(13, 7 if d < r * 0.4 else (17 if y < 15 else 14))
	return c


static func _casa(rng: RandomNumberGenerator) -> Dictionary:
	var c := {}
	var lx := 40
	var lz := 30
	var hh := 20
	for x in lx:
		for z in lz:
			if not (x == 0 or x == lx - 1 or z == 0 or z == lz - 1):
				continue
			var topo := hh
			if x == 0 or x == lx - 1:
				topo = hh + int(15.0 - absf(z - 14.5))
			for y in topo:
				var v := 0
				if y < 4:
					v = _V(10, 3 if rng.randf() < 0.6 else 2)
				else:
					var canto := (x == 0 or x == lx - 1) and (z == 0 or z == lz - 1)
					var viga := canto or y == 4 or y == hh - 1 or ((z == 0 or z == lz - 1) and x % 8 == 0) or ((x == 0 or x == lx - 1) and (z % 7 == 0 or z == 14 or z == 15))
					v = _V(5, 20 if viga else (19 if y % 3 != 0 else 18))
				c[Vector3i(x, y, z)] = v
	for x in range(8, 16):
		for y in range(0, 14):
			c[Vector3i(x, y, lz - 1)] = _V(5, 18 if (x == 8 or x == 15 or y == 13) else 20)
	for x in range(22, 31):
		for y in range(8, 16):
			c[Vector3i(x, y, lz - 1)] = _V(5, 20) if (x == 22 or x == 30 or y == 8 or y == 15 or x == 26 or y == 12) else _V(17, 6)
	for z in range(-3, lz + 3):
		var ry := hh + int(15.0 - absf(z - 14.5)) + 1
		for x in range(-2, lx + 2):
			for dy in 2:
				c[Vector3i(x, ry - dy, z)] = _V(15, 20 if ((x + ry) % 5 == 0 or dy == 1) else 3)
	for x in range(29, 34):
		for z in range(5, 10):
			for y in range(hh + 2, hh + 24):
				c[Vector3i(x, y, z)] = _V(10, 3 if rng.randf() < 0.6 else 2)
	return c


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
