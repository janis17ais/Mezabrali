extends StaticBody3D
# Bišu strops (0.99.16). Lode, kas trāpa stropam, sakaitina tā bites (insects.gd disturb()).
var insects: Node
var index := -1

func shot_by_player(_damage: int) -> void:
	if insects!=null: insects.disturb(index)
