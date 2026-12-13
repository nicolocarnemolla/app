class_name UiDraw
extends RefCounted
## Utilità di disegno condivise dall'interfaccia.


## Settore circolare che parte da ore 12 e copre `fraction` (0–1) in senso orario.
static func pie(canvas: CanvasItem, center: Vector2, radius: float, fraction: float, color: Color) -> void:
	if fraction <= 0.0:
		return
	var segments: int = maxi(3, int(32.0 * fraction))
	var points: PackedVector2Array = PackedVector2Array([center])
	for i: int in segments + 1:
		var a: float = -PI * 0.5 + TAU * fraction * float(i) / float(segments)
		points.append(center + Vector2(cos(a), sin(a)) * radius)
	canvas.draw_colored_polygon(points, color)
