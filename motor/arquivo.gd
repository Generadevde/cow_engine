class_name CowArquivo
## Gravar arquivos sem risco de deixar pela metade.


## Escreve ao lado (.tmp), confere o tamanho e só então troca pelo de antes. Se o computador desligar
## no meio, fica o arquivo de antes, inteiro.
static func gravar(caminho: String, texto: String) -> bool:
	var tmp := caminho + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(texto)
	var ok := f.get_error() == OK
	f.close()
	if not ok or FileAccess.get_file_as_string(tmp).length() != texto.length():
		DirAccess.remove_absolute(tmp)
		return false
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(caminho)
	return DirAccess.rename_absolute(tmp, caminho) == OK


## O mesmo para bytes (arquivos baixados, imagens, sons).
static func gravar_bytes(caminho: String, dados: PackedByteArray) -> bool:
	var tmp := caminho + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(dados)
	var ok := f.get_error() == OK
	f.close()
	if not ok or FileAccess.get_file_as_bytes(tmp).size() != dados.size():
		DirAccess.remove_absolute(tmp)
		return false
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(caminho)
	return DirAccess.rename_absolute(tmp, caminho) == OK
