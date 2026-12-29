class_name Flow
extends Container
## Rows under each other, or in two columns where a screen is wide but low. A row with the meta "wide" takes the whole width, and so does one that would stand alone.

var cols := 1
var gap := 7.0
var _high := 0.0

func _notification(what: int) -> void: if what == NOTIFICATION_SORT_CHILDREN: _place()
func _get_minimum_size() -> Vector2: return Vector2(0, _high)

func _place() -> void:
	var list := get_children().filter(func(c: Node) -> bool: return c is Control and c.visible); var y := 0.0; var i := 0; var half := (size.x - gap) * 0.5
	while i < list.size():
		var a: Control = list[i]; var b: Control = list[i + 1] if i + 1 < list.size() else null; var two: bool = cols > 1 and b != null and not a.has_meta("wide") and not b.has_meta("wide"); var w := half if two else size.x
		var h := _tall(a, w)
		if two: h = maxf(h, _tall(b, w)); fit_child_in_rect(b, Rect2(half + gap, y, w, h))
		fit_child_in_rect(a, Rect2(0, y, w, h)); y += h + gap; i += 2 if two else 1
	if absf(y - gap - _high) > 0.5: _high = maxf(y - gap, 0.0); update_minimum_size()

## Words need more height in a narrower place, so they get their width first.
func _tall(c: Control, w: float) -> float: c.size.x = w; return c.get_combined_minimum_size().y
