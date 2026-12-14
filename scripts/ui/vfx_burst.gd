class_name VfxBurst
extends TextureRect
## Проигрывает кадры эффекта (assets/art/vfx/vfx_<имя>_01..06) и удаляется.
## Кадры нарисованы на чёрном, альфа уже вырезана — годятся и для обычного
## наложения, и для режима сложения.

var _frames: Array[Texture2D] = []
var _index: int = 0
var _elapsed: float = 0.0
var _frame_time: float = 0.06


## Создать и добавить эффект в parent. Если кадров нет — вернёт null.
static func spawn(parent: Node, effect: StringName, center: Vector2,
		size: int = 220, fps: float = 16.0) -> VfxBurst:
	if parent == null:
		return null
	var frames := UIKit.vfx_frames(effect)
	if frames.is_empty():
		return null
	var burst := VfxBurst.new()
	burst._frames = frames
	burst._frame_time = 1.0 / maxf(1.0, fps)
	burst.texture = frames[0]
	burst.size = Vector2(size, size)
	burst.position = center - burst.size * 0.5
	burst.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	burst.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(burst)
	return burst


func _process(delta: float) -> void:
	if _frames.is_empty():
		queue_free()
		return
	_elapsed += delta
	while _elapsed >= _frame_time:
		_elapsed -= _frame_time
		_index += 1
		if _index >= _frames.size():
			queue_free()
			return
		texture = _frames[_index]
