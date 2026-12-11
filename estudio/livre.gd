class_name CowLivre
extends Container
## Uma caixa que deixa o conteúdo encolher além do mínimo dele (o que não couber é cortado), para a
## área de trabalho nunca empurrar o inspetor para fora da janela.


func _init() -> void:
	clip_contents = true


func _get_minimum_size() -> Vector2:
	var h := 0.0
	for c in get_children():
		if c is Control and (c as Control).visible:
			h = maxf(h, (c as Control).get_combined_minimum_size().y)
	return Vector2(0.0, h)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		for c in get_children():
			if c is Control:
				var ct := c as Control
				ct.position = Vector2.ZERO
				ct.size = Vector2(maxf(size.x, 0.0), size.y)
