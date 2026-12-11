class_name CowLiquido
## Líquidos: tipos de água que você inventa (rio com correnteza, pântano, lava, mar agitado, ácido).
## Cada um tem uma cor (uma tinta do projeto: cada líquido com uma cor sua), ondas (força e rapidez),
## correnteza (para onde a água corre, em metros por segundo), reflexo (0 a 1), brilho próprio (lava),
## espuma na beira e propriedades suas (as regras leem com "Valor do líquido": dano, frio, cura...).
## No chão, a casa de "Água" ganha o líquido pintado (sem líquido, é a água comum).
##
## Líquido: {"id", "nome", "tinta", "ondas", "rapidez", "correnteza": [x, z], "reflexo", "brilho", "espuma",
## "fundo" (0 a 1: quanto o meio escurece e a beira clareia), "propriedades"}

const TINTA_AGUA := 25  ## a cor da água comum (Azul)


static func novo(id: String, nome: String) -> Dictionary:
	return {"id": id, "nome": nome, "tinta": 24, "ondas": 1.0, "rapidez": 1.0, "correnteza": [0.0, 0.0], "reflexo": 1.0,
		"brilho": 0.0, "espuma": true, "fundo": 0.6, "propriedades": {}}


static func exemplos() -> Array:
	var r := novo("rio", "Rio")
	r.merge({"tinta": 24, "ondas": 1.2, "rapidez": 1.3, "correnteza": [1.2, 0.0]}, true)
	var p := novo("pantano", "Pântano")
	p.merge({"tinta": 23, "ondas": 0.3, "rapidez": 0.4, "reflexo": 0.35, "espuma": false, "fundo": 0.2}, true)
	var l := novo("lava", "Lava")
	l.merge({"tinta": 17, "ondas": 0.5, "rapidez": 0.3, "reflexo": 0.0, "brilho": 0.9, "espuma": false, "fundo": 0.3, "propriedades": {"dano": 20.0}}, true)
	var m := novo("mar", "Mar agitado")
	m.merge({"tinta": 26, "ondas": 1.8, "rapidez": 1.6, "reflexo": 0.7, "fundo": 0.9}, true)
	return [r, p, l, m]


static func achar(projeto: CowProjeto, texto: String) -> String:
	if texto == "":
		return ""
	if projeto.liquidos.has(texto):
		return texto
	var s := Catalogo.simples(texto)
	for k: String in projeto.liquidos:
		if Catalogo.simples(str(projeto.liquidos[k].get("nome", ""))) == s:
			return k
	return ""


## A cor (tinta) de cada líquido, para o chão desenhar (id -> tinta). Chame quando os líquidos mudarem.
static func publicar(projeto: CowProjeto) -> void:
	var t := {}
	for k: String in projeto.liquidos:
		t[k] = clampi(int(projeto.liquidos[k].get("tinta", TINTA_AGUA)), 0, 63)
	CowTerreno.tintas_liquidos = t


## Os parâmetros por tinta, para os shaders (64 de cada). A água comum fica com os de sempre.
static func parametros(projeto: CowProjeto) -> Dictionary:
	var ondas := PackedFloat32Array()
	var rapidez := PackedFloat32Array()
	var reflexo := PackedFloat32Array()
	var brilho := PackedFloat32Array()
	var espuma := PackedFloat32Array()
	var corr := PackedVector2Array()
	var fundo := PackedFloat32Array()
	for i in 64:
		fundo.append(0.6)
		ondas.append(1.0)
		rapidez.append(1.0)
		reflexo.append(1.0)
		brilho.append(0.0)
		espuma.append(1.0)
		corr.append(Vector2.ZERO)
	for l: Dictionary in projeto.liquidos.values():
		var i2 := clampi(int(l.get("tinta", TINTA_AGUA)), 0, 63)
		ondas[i2] = float(l.get("ondas", 1.0))
		rapidez[i2] = float(l.get("rapidez", 1.0))
		reflexo[i2] = clampf(float(l.get("reflexo", 1.0)), 0.0, 1.0)
		brilho[i2] = clampf(float(l.get("brilho", 0.0)), 0.0, 1.0)
		espuma[i2] = 1.0 if bool(l.get("espuma", true)) else 0.0
		fundo[i2] = clampf(float(l.get("fundo", 0.6)), 0.0, 1.0)
		var c: Array = l.get("correnteza", [0.0, 0.0])
		corr[i2] = Vector2(float(c[0]), float(c[1])) if c.size() == 2 else Vector2.ZERO
	return {"ondas": ondas, "rapidez": rapidez, "reflexo": reflexo, "brilho": brilho, "espuma": espuma, "correnteza": corr, "fundo": fundo}
