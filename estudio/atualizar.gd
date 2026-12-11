class_name CowAtualizar
extends Node
## Atualizar o Cow Studio pela internet (só quando você aperta "Atualizar"; o resto continua offline).
## Procura a versão nova no GitHub, mostra o que mudou, baixa, troca os arquivos do Studio (os seus
## projetos ficam em Documentos/Cow Studio e não são tocados), guarda a versão anterior para voltar, e
## refaz o cache do Godot. Numa pasta com git, usa "git pull".

const REPO := "Generadevde/cow_engine"
const URL_PROJETO := "https://raw.githubusercontent.com/" + REPO + "/main/project.godot"
const URL_PLANO := "https://raw.githubusercontent.com/" + REPO + "/main/docs/PLANO.md"
const URL_ZIP := "https://codeload.github.com/" + REPO + "/zip/refs/heads/main"
## As pastas do Studio que a atualização troca inteiras (o que sumiu da versão nova sai daqui também).
const PASTAS := ["motor", "estudio", "scripts", "shaders", "manual", "arte", "docs", "testes", "ferramentas", "modelos", "projetos/exemplo"]

var progresso := 0.0  ## 0 a 1 enquanto baixa


## A versão deste Studio.
static func versao_local() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


## -1 se a < b, 0 se iguais, 1 se a > b ("1.0.2" > "1.0.10" não: compara número por número).
static func comparar(a: String, b: String) -> int:
	var pa := a.split(".")
	var pb := b.split(".")
	for i in maxi(pa.size(), pb.size()):
		var x := int(pa[i]) if i < pa.size() else 0
		var y := int(pb[i]) if i < pb.size() else 0
		if x != y:
			return -1 if x < y else 1
	return 0


## A versão escrita num project.godot.
static func versao_do_texto(texto: String) -> String:
	var m := RegEx.create_from_string("config/version=\"([0-9.]+)\"").search(texto)
	return m.get_string(1) if m else ""


## Os títulos das partes do PLANO de versões mais novas que "desde" (o que mudou).
static func novidades(plano: String, desde: String) -> Array:
	var r: Array = []
	var re := RegEx.create_from_string("\\(([0-9]+\\.[0-9]+\\.[0-9]+)\\)|Versão ([0-9]+\\.[0-9]+\\.[0-9]+)")
	for linha in plano.split("\n"):
		if not linha.begins_with("### "):
			continue
		var m := re.search(linha)
		if m == null:
			continue
		var v := m.get_string(1) if m.get_string(1) != "" else m.get_string(2)
		if comparar(v, desde) > 0:
			r.append(linha.substr(4).strip_edges())
	return r


## Baixa um endereço. Devolve [bytes, erro] (erro "" se deu certo). Usa o proxy de https_proxy e o
## certificado de SSL_CERT_FILE se estiverem definidos (redes de empresa).
func baixar(url: String) -> Array:
	var h := HTTPRequest.new()
	h.timeout = 60.0
	h.use_threads = true
	var px := OS.get_environment("https_proxy")
	if px == "":
		px = OS.get_environment("HTTPS_PROXY")
	if px != "":
		var mp := RegEx.create_from_string("^(?:https?://)?(?:[^@/]*@)?([^:/]+):([0-9]+)").search(px)
		if mp:
			h.set_https_proxy(mp.get_string(1), int(mp.get_string(2)))
	var ca := OS.get_environment("SSL_CERT_FILE")
	if ca != "" and FileAccess.file_exists(ca):
		var cert := X509Certificate.new()
		if cert.load(ca) == OK:
			h.set_tls_options(TLSOptions.client(cert))
	add_child(h)
	var err := h.request(url)
	if err != OK:
		h.queue_free()
		return [PackedByteArray(), "não consegui começar o download (%s)" % error_string(err)]
	var vigia := func() -> void:
		while is_instance_valid(h) and h.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
			var total := h.get_body_size()
			progresso = float(h.get_downloaded_bytes()) / total if total > 0 else 0.0
			await get_tree().process_frame
	vigia.call()
	var res: Array = await h.request_completed
	h.queue_free()
	if int(res[0]) != HTTPRequest.RESULT_SUCCESS:
		return [PackedByteArray(), "sem internet ou o GitHub não respondeu (código %d)" % int(res[0])]
	if int(res[1]) != 200:
		return [PackedByteArray(), "o GitHub respondeu %d" % int(res[1])]
	return [res[3], ""]


## Procura a versão nova. Devolve {"versao", "nova": sim/não, "novidades": [títulos], "erro"}.
func procurar() -> Dictionary:
	var r := await baixar(URL_PROJETO)
	if r[1] != "":
		return {"erro": r[1]}
	var v := versao_do_texto((r[0] as PackedByteArray).get_string_from_utf8())
	if v == "":
		return {"erro": "não achei a versão no GitHub"}
	var nova := comparar(v, versao_local()) > 0
	var nov: Array = []
	if nova:
		var p := await baixar(URL_PLANO)
		if p[1] == "":
			nov = novidades((p[0] as PackedByteArray).get_string_from_utf8(), versao_local())
	return {"versao": v, "nova": nova, "novidades": nov, "erro": ""}


## Baixa e troca os arquivos do Studio na pasta "app". Devolve "" ou o erro.
func baixar_e_aplicar(app: String, copia: String) -> String:
	if DirAccess.dir_exists_absolute(app.path_join(".git")):
		var saida: Array = []
		if OS.execute("git", ["-C", app, "pull", "--ff-only"], saida, true) == 0:
			return ""
		# sem git ou com mudanças locais: segue pelo zip
	var r := await baixar(URL_ZIP)
	if r[1] != "":
		return r[1]
	var a := aplicar_zip(r[0], app, copia)
	return str(a.get("erro", ""))


## Troca os arquivos do Studio pelos do zip (a pasta de cima do zip é ignorada). Antes guarda o que
## existia em "copia" (para voltar). As pastas de PASTAS ficam iguais às do zip; os arquivos de fora delas
## (project.godot, cenas, README...) são escritos; .godot e .git não são tocados.
static func aplicar_zip(bytes: PackedByteArray, app: String, copia: String) -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("atualizacao.zip")
	if not CowArquivo.gravar_bytes(tmp, bytes):
		return {"erro": "não consegui guardar o download"}
	var z := ZIPReader.new()
	if z.open(tmp) != OK:
		return {"erro": "o arquivo baixado veio estragado"}
	var arquivos := z.get_files()
	var raiz := ""
	if not arquivos.is_empty() and str(arquivos[0]).contains("/"):
		raiz = str(arquivos[0]).get_slice("/", 0) + "/"
	var novos := {}
	for f: String in arquivos:
		if f.ends_with("/") or not f.begins_with(raiz):
			continue
		var rel := f.substr(raiz.length())
		if rel == "" or rel.begins_with(".godot/") or rel.begins_with(".git/"):
			continue
		novos[rel] = f
	if not novos.has("project.godot") or not novos.has("estudio/studio.gd"):
		z.close()
		return {"erro": "o arquivo baixado não é o Cow Studio"}
	if not _pode_escrever(app):
		z.close()
		return {"erro": "a pasta do Studio (%s) não aceita gravar" % app}
	guardar_copia(app, copia)
	var escritos := 0
	for rel: String in novos:
		var destino := app.path_join(rel)
		DirAccess.make_dir_recursive_absolute(destino.get_base_dir())
		if CowArquivo.gravar_bytes(destino, z.read_file(novos[rel])):
			escritos += 1
	z.close()
	DirAccess.remove_absolute(tmp)
	var tirados := 0
	for pasta: String in PASTAS:
		for rel2: String in _arquivos(app, pasta):
			if not novos.has(rel2):
				DirAccess.remove_absolute(app.path_join(rel2))
				tirados += 1
	return {"erro": "", "escritos": escritos, "tirados": tirados}


## Guarda os arquivos do Studio como estão agora (só a última versão fica guardada).
static func guardar_copia(app: String, copia: String) -> void:
	_apagar(copia)
	DirAccess.make_dir_recursive_absolute(copia)
	for rel: String in _arquivos_do_studio(app):
		var d := copia.path_join(rel)
		DirAccess.make_dir_recursive_absolute(d.get_base_dir())
		DirAccess.copy_absolute(app.path_join(rel), d)
	var f := FileAccess.open(copia.path_join(".versao"), FileAccess.WRITE)
	if f:
		f.store_string(versao_local())
		f.close()


## A versão guardada para voltar ("" se não há).
static func versao_guardada(copia: String) -> String:
	return FileAccess.get_file_as_string(copia.path_join(".versao")).strip_edges() if FileAccess.file_exists(copia.path_join(".versao")) else ""


## Volta os arquivos do Studio para a cópia guardada. Devolve "" ou o erro.
static func voltar(app: String, copia: String) -> String:
	if versao_guardada(copia) == "":
		return "não há versão anterior guardada"
	if not _pode_escrever(app):
		return "a pasta do Studio não aceita gravar"
	var guardados := _arquivos_do_studio(copia)
	for pasta: String in PASTAS:
		for rel: String in _arquivos(app, pasta):
			if not rel in guardados:
				DirAccess.remove_absolute(app.path_join(rel))
	for rel2: String in guardados:
		var d := app.path_join(rel2)
		DirAccess.make_dir_recursive_absolute(d.get_base_dir())
		DirAccess.copy_absolute(copia.path_join(rel2), d)
	return ""


## Os arquivos do Studio na pasta (as PASTAS e os arquivos soltos da raiz), relativos a ela.
static func _arquivos_do_studio(app: String) -> Array:
	var r: Array = []
	for f in DirAccess.get_files_at(app):
		if not f.begins_with(".") and not f.ends_with(".tmp"):
			r.append(f)
	for pasta: String in PASTAS:
		r.append_array(_arquivos(app, pasta))
	return r


static func _arquivos(app: String, pasta: String) -> Array:
	var r: Array = []
	var abs := app.path_join(pasta)
	if not DirAccess.dir_exists_absolute(abs):
		return r
	for f in DirAccess.get_files_at(abs):
		r.append(pasta.path_join(f))
	for d in DirAccess.get_directories_at(abs):
		if not d.begins_with("."):
			r.append_array(_arquivos(app, pasta.path_join(d)))
	return r


static func _pode_escrever(app: String) -> bool:
	var teste := app.path_join(".teste_de_escrita")
	var f := FileAccess.open(teste, FileAccess.WRITE)
	if f == null:
		return false
	f.close()
	DirAccess.remove_absolute(teste)
	return true


static func _apagar(caminho: String) -> void:
	if not DirAccess.dir_exists_absolute(caminho):
		return
	for f in DirAccess.get_files_at(caminho):
		DirAccess.remove_absolute(caminho.path_join(f))
	for d in DirAccess.get_directories_at(caminho):
		_apagar(caminho.path_join(d))
	DirAccess.remove_absolute(caminho)
