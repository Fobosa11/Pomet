class_name PedigreeTree
extends Control
## Дерево предков: узлы-карточки + линии связи. Рисуется кодом,
## потому что 9-slice-панели тут не помогают, а линии должны идти под узлами.

signal dog_selected(dog_id: StringName)

const NODE_HEIGHT := 112.0
const GAP_X := 20.0
const GAP_Y := 8.0
const COLUMN_WIDTH := [220.0, 240.0, 240.0, 240.0]

var dog: DogData
var generations: int = 4
var _by_id: Dictionary = {}
var _tree: Array = []
var _rects: Array = []
var _built := false


func setup(p_dog: DogData, p_by_id: Dictionary, p_generations: int = 4) -> void:
	dog = p_dog
	_by_id = p_by_id
	generations = clampi(p_generations, 2, 4)
	_tree = PedigreeService.build_tree(dog, _by_id, generations)
	_built = false


func _ready() -> void:
	resized.connect(_on_resized)
	if not _built:
		_build_nodes()
		_layout()


func _on_resized() -> void:
	if _built:
		_layout()
	else:
		_build_nodes()
		_layout()


func _build_nodes() -> void:
	for child in get_children():
		child.queue_free()
	_rects.clear()
	if _tree.is_empty():
		_built = false
		return

	for g in range(_tree.size()):
		var row: Array = []
		var gen_nodes: Array = _tree[g]
		for node in gen_nodes:
			var control := _make_node(node, g)
			add_child(control)
			row.append(control)
		_rects.append(row)
	_built = true


func _make_node(node: DogData, generation: int) -> Control:
	if node == null:
		var missing := PanelContainer.new()
		missing.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.95, 0.9, 0.81, 0.35)
		sb.set_corner_radius_all(14)
		sb.set_border_width_all(2)
		sb.border_color = Color(0.72, 0.62, 0.47, 0.55)
		missing.add_theme_stylebox_override("panel", sb)
		var label := UIKit.label(UIStrings.t("PED_MISSING", "нет данных"), 22, Color(PometTheme.INK_SOFT, 0.8))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		missing.add_child(label)
		return missing

	var btn := Button.new()
	btn.text = ""
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#fbf1de") if generation > 0 else Color("#f6e4c2")
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(3 if generation == 0 else 2)
	sb.border_color = PometTheme.TERRACOTTA if generation == 0 else Color("#cdab7d")
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	btn.add_theme_stylebox_override("normal", sb)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#fff8e9")
	btn.add_theme_stylebox_override("hover", hover)
	var pressed := sb.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#f0dfbe")
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.pressed.connect(func() -> void: dog_selected.emit(node.id))

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.offset_right = -8
	row.offset_top = 6
	row.offset_bottom = -6
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(row)

	var portrait_index := _portrait_index(node)
	var tex := UIKit.art("ui/portrait_round_%d.png" % portrait_index)
	if tex != null:
		var portrait := TextureRect.new()
		portrait.texture = tex
		portrait.custom_minimum_size = Vector2(64, 64)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(portrait)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 0)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(info)

	var name_label := UIKit.label(node.display_name, 25, PometTheme.INK)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(name_label)

	var sub := UIKit.label(_node_subtitle(node), 19, PometTheme.INK_SOFT)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(sub)
	return btn


func _portrait_index(node: DogData) -> int:
	var coat := String(GeneticsService.coat_id(node.genome))
	if coat.begins_with("black_tan"):
		return 2
	if coat.begins_with("black"):
		return 3
	return 1


func _node_subtitle(node: DogData) -> String:
	var parts: Array[String] = []
	parts.append(UIStrings.t("SEX_F_FULL", "сука") if node.is_female() else UIStrings.t("SEX_M_FULL", "кобель"))
	var grade := GeneticsService.hd_grade(node.genome)
	parts.append("HD " + String(grade).replace("hd_", "").to_upper())
	return " · ".join(parts)


func _layout() -> void:
	if _rects.is_empty():
		return
	var width := size.x
	var height := maxf(size.y, generations * NODE_HEIGHT)
	var column_widths: Array = []
	var total_width := 0.0
	for g in range(_tree.size()):
		var w: float = COLUMN_WIDTH[mini(g, COLUMN_WIDTH.size() - 1)]
		column_widths.append(w)
		total_width += w + (GAP_X if g > 0 else 0.0)
	var scale := clampf(width / maxf(total_width, 1.0), 0.72, 1.0)

	var x := 0.0
	for g in range(_rects.size()):
		var gen_nodes: Array = _rects[g]
		var count: int = maxi(1, gen_nodes.size())
		var slot_height := height / float(count)
		var node_height: float = minf(NODE_HEIGHT, slot_height - GAP_Y)
		var row_width: float = float(column_widths[g]) * scale
		for i in range(gen_nodes.size()):
			var control: Control = gen_nodes[i]
			if control == null:
				continue
			var center_y := (float(i) + 0.5) * slot_height
			control.position = Vector2(x, center_y - node_height * 0.5)
			control.size = Vector2(row_width, node_height)
		x += row_width + GAP_X * scale
	queue_redraw()


func _draw() -> void:
	if _rects.is_empty():
		return
	var line_color := Color(0.62, 0.47, 0.3, 0.55)
	var weak_color := Color(0.62, 0.47, 0.3, 0.22)
	for g in range(1, _rects.size()):
		var gen_nodes: Array = _rects[g]
		var parents: Array = _rects[g - 1]
		for i in range(gen_nodes.size()):
			var child: Control = gen_nodes[i]
			if child == null:
				continue
			var parent_index := int(i / 2)
			if parent_index >= parents.size():
				continue
			var parent: Control = parents[parent_index]
			if parent == null:
				continue
			var start := Vector2(parent.position.x + parent.size.x, parent.position.y + parent.size.y * 0.5)
			var finish := Vector2(child.position.x, child.position.y + child.size.y * 0.5)
			var mid_x := (start.x + finish.x) * 0.5
			var color := line_color if child is Button else weak_color
			var width := 3.0 if child is Button else 1.5
			draw_line(Vector2(start.x, start.y), Vector2(mid_x, start.y), color, width)
			draw_line(Vector2(mid_x, start.y), Vector2(mid_x, finish.y), color, width)
			draw_line(Vector2(mid_x, finish.y), Vector2(finish.x, finish.y), color, width)
