class_name UIKit
extends RefCounted
## Мелкие фабрики контролов, чтобы экраны не тонули в настройке стилей.
## Все цвета/шрифты приходят из темы, здесь — только компоновка.

const ICON_DIR := "res://assets/art/icons/"
const ART_DIR := "res://assets/art/"


## 12450 -> "12 450" (разделители разрядов, ТЗ §9).
static func format_int(value: int) -> String:
	var negative := value < 0
	var digits := str(absi(value))
	var out := ""
	var count := 0
	for i in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = " " + out
	return ("-" if negative else "") + out


static func icon(name: StringName) -> Texture2D:
	if name == &"":
		return null
	var path := ICON_DIR + "ui_ic_%s.png" % name
	if ResourceLoader.exists(path):
		return load(path)
	return null


static func art(relative: String) -> Texture2D:
	var path := ART_DIR + relative
	if ResourceLoader.exists(path):
		return load(path)
	return null


## Полнотельная собака по стадии жизни (вырезана из листа заказчика).
## Порядок поиска: точный вариант → стадия → взрослая → стойка.
static func item_art(item: ItemDef) -> Texture2D:
	if item == null or item.art.is_empty():
		return null
	var path := ART_DIR + "props/" + String(item.art) + ".png"
	if ResourceLoader.exists(path):
		return load(path)
	return null


## Фигура человека из assets/art/people (char_*, staff_*). Спрайты мелкие
## (~96 px), поэтому показываем их без сильного растяжения.
static func person_art(person: StringName) -> Texture2D:
	if person == &"":
		return null
	var path := ART_DIR + "people/" + String(person) + ".png"
	if ResourceLoader.exists(path):
		return load(path)
	return null


## Фон двора по сезону и времени суток. Вечер включается в хабе, когда день
## в основном потрачен; если файла нет — откат на старый дом и общий двор.
static func yard_background(season: String, evening: bool = false) -> Texture2D:
	var parts: Array[String] = []
	parts.append("env/bg_yard_" + season + ("_evening" if evening else "_day") + ".png")
	parts.append("env/bg_yard_" + season + "_day.png")
	parts.append("env/house_" + season + ".png")
	parts.append("env/bg_farm.png")
	for relative in parts:
		var tex := art(relative)
		if tex != null:
			return tex
	return null


## «Открыточный» фон двора: полоса под пропорции панели хаба, выбранная по
## детализации (дом и вольеры, а не небо). Откат — обычный фон.
static func yard_card(season: String, evening: bool = false) -> Texture2D:
	var suffix := "_evening" if evening else "_day"
	var parts: Array[String] = [
		"env/bg_yard_" + season + suffix + "_card.png",
		"env/bg_yard_" + season + suffix + ".png",
	]
	for relative in parts:
		var tex := art(relative)
		if tex != null:
			return tex
	return yard_background(season, evening)


## Кадры эффекта из assets/art/vfx (vfx_<name>_01..06).
static func vfx_frames(effect: StringName) -> Array[Texture2D]:
	var frames: Array[Texture2D] = []
	if effect == &"":
		return frames
	for index in range(1, 7):
		var path := ART_DIR + "vfx/vfx_" + String(effect) + "_%02d.png" % index
		if ResourceLoader.exists(path):
			frames.append(load(path))
	return frames


## Пропс из assets/art/props (снаряды, кубки, аптечка). Спрайты мелкие
## (30–120 px), поэтому показываем их без растяжения.
static func prop_art(prop: StringName) -> Texture2D:
	if prop == &"":
		return null
	var path := ART_DIR + "props/" + String(prop) + ".png"
	if ResourceLoader.exists(path):
		return load(path)
	return null


## Ряд пропсов: снаряды площадки, кубки выставки, приборы кабинета.
static func prop_strip(props: Array, size: int = 72) -> HBoxContainer:
	var row := hbox(14)
	for prop in props:
		var tex := prop_art(StringName(prop))
		if tex == null:
			continue
		var pic := texture_rect(tex, Vector2(size, size))
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pic)
	return row


static func dog_sprite(stage: StringName, variant: StringName = &"") -> Texture2D:
	var stage_name := String(stage)
	var tries: Array[String] = []
	if not variant.is_empty():
		tries.append(stage_name + "_" + String(variant))
		tries.append("adult_" + String(variant))
	for candidate in [stage_name, "adult", "stand"]:
		tries.append(candidate)
	for candidate in tries:
		var path: String = ART_DIR + "dogs/dog_" + candidate + ".png"
		if ResourceLoader.exists(path):
			return load(path)
	return null


## Вариант спрайта из данных собаки: окрас, длина шерсти и состояние.
## Именно это делает собак разными на экранах, а не одинаковый силуэт.
static func dog_variant(dog: DogData) -> StringName:
	if dog == null:
		return &""
	return StringName("_".join(dog_variant_parts(dog)))


static func dog_variant_parts(dog: DogData) -> Array[String]:
	var coat := String(dog.coat_id())
	var parts: Array[String] = [coat_variant(coat)]
	if coat.contains("_long"):
		parts.append("long")
	# «calm» — это базовый спрайт без суффикса состояния.
	var emotion := String(dog.emotion())
	if emotion != "calm":
		parts.append(emotion)
	return parts


## Портрет-лицо собаки: рисованные головы 4 окраса × 4 эмоции.
## Щенки берут отдельный лист (у них круглая морда), остальные — взрослый.
## Откат по одному признаку, чтобы новая комбинация не дала пустоту.
static func dog_face(dog: DogData, stage: StringName = &"") -> Texture2D:
	if dog == null:
		return null
	var stage_id: StringName = stage
	if stage_id.is_empty():
		stage_id = dog.stage_id(GameState.day)
	var prefix := "face_puppy" if stage_id == &"puppy" else "face"
	var coat := coat_variant(String(dog.coat_id()))
	var emotion := String(dog.emotion())
	var candidates: Array[String] = [
		"%s_%s_%s" % [prefix, coat, emotion],
		"%s_%s_calm" % [prefix, coat],
		"face_%s_%s" % [coat, emotion],
		"face_%s_calm" % coat,
	]
	for candidate in candidates:
		var path := ART_DIR + "dogs/faces/" + candidate + ".png"
		if ResourceLoader.exists(path):
			return load(path)
	return null


## Окрас фенотипа → имя спрайта. Имена файлов короче генетических id
## («black_tan» рисуется как «tan»), поэтому нужен явный перевод.
static func coat_variant(coat: String) -> String:
	var base := coat.replace("_long", "").replace("_white", "")
	match base:
		"black_tan":
			return "tan"
		"black":
			return "black"
		"cream":
			return "cream"
		_:
			return "sable"


## Текстура конкретной собаки с учётом окраса, шерсти и настроения.
## Откат по одному признаку: больная чёрная длинношёрстная → чёрная длинная →
## чёрная → базовая стадия. Так новый окрас никогда не оставит пустую картинку.
static func dog_portrait(dog: DogData, stage: StringName = &"") -> Texture2D:
	if dog == null:
		return null
	var stage_id: StringName = stage
	if stage_id.is_empty():
		stage_id = dog.stage_id(GameState.day)
	var parts := dog_variant_parts(dog)
	while not parts.is_empty():
		var texture := dog_sprite(stage_id, StringName("_".join(parts)))
		if texture != null:
			return texture
		parts.remove_at(parts.size() - 1)
	return dog_sprite(stage_id)


static func label(text: String, size: int = 32, color: Color = PometTheme.INK, wrap: bool = false, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", PometTheme.body_bold_font())
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Панель-карточка: светлая бумага с тонкой рамкой. Основной контейнер экранов.
static func card_panel(padding: int = 18) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#faf0dc")
	sb.set_corner_radius_all(18)
	sb.set_border_width_all(3)
	sb.border_color = Color("#cdab7d")
	sb.content_margin_left = padding + 10
	sb.content_margin_right = padding + 10
	sb.content_margin_top = padding
	sb.content_margin_bottom = padding
	sb.shadow_color = Color(0.28, 0.18, 0.09, 0.22)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 4)
	p.add_theme_stylebox_override("panel", sb)
	return p


static func heading(text: String, size: int = 64, color: Color = PometTheme.INK) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", PometTheme.display_font())
	return l


static func button(text: String, icon_name: StringName = &"", size: int = 38) -> Button:
	var b := Button.new()
	b.text = ""
	b.custom_minimum_size = Vector2(0, 116)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func() -> void: AudioService.play_ui())

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 16
	row.offset_right = -16
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)

	var tex := icon(icon_name)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(size + 16, size + 16)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tr)

	var lbl := label(text, size)
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)

	# Button — не контейнер: подпись-потомок не входит в минимальный размер.
	# Без этого в HBox/HFlow кнопка сжимается до нуля и текст пропадает.
	# Считаем ширину по метрикам шрифта, которым подпись реально рисуется.
	var font := PometTheme.body_font()
	var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, float(size)).x
	var needed := text_width + 34.0
	if tex != null:
		needed += float(size + 16) + 14.0
	b.custom_minimum_size.x = maxf(needed, 120.0)
	return b


## Включает/выключает кнопку и приглушает её содержимое (текст/иконку).
static func set_enabled_state(b: Button, enabled: bool) -> void:
	b.disabled = not enabled
	for child in b.get_children():
		if child is Control:
			(child as Control).modulate = Color(1.0, 1.0, 1.0, 1.0 if enabled else 0.45)


static func icon_button(icon_name: StringName, tooltip: String = "", size: int = 96) -> Button:
	var b := Button.new()
	b.text = ""
	b.custom_minimum_size = Vector2(size, size)
	b.tooltip_text = tooltip
	b.pressed.connect(func() -> void: AudioService.play_ui())
	var tex := icon(icon_name)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.offset_left = 16
		tr.offset_top = 16
		tr.offset_right = -16
		tr.offset_bottom = -16
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tr)
	return b


static func icon_text(icon_name: StringName, text: String, size: int = 30, color: Color = PometTheme.INK) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var tex := icon(icon_name)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(size + 8, size + 8)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(tr)
	row.add_child(label(text, size, color))
	return row


static func vbox(separation: int = 18) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", separation)
	return v


static func hbox(separation: int = 18) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separation)
	return h


static func spacer(height: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	return c


static func flexible_spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


static func paper_panel() -> PanelContainer:
	var p := PanelContainer.new()
	return p


static func texture_rect(tex: Texture2D, min_size: Vector2, keep_aspect: bool = true) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = min_size
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if keep_aspect else TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


## Полоска стата: иконка + подпись + прогресс.
static func stat_row(icon_name: StringName, title: String, value: float, color: Color, title_size: int = 28) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var head := icon_text(icon_name, title, title_size)
	box.add_child(head)
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = clampf(value, 0.0, 100.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 26)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(10)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#d9c197")
	bg.set_corner_radius_all(10)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	box.add_child(bar)
	return box


## Маленький чип с иконкой (черты, теги).
static func chip(icon_name: StringName, text: String, tint: Color = PometTheme.PAPER_DARK) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = tint
	sb.set_corner_radius_all(26)
	sb.border_color = Color("#c2a374")
	sb.set_border_width_all(2)
	sb.content_margin_left = 16
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(icon_text(icon_name, text, 26))
	return p


## Затемняющая подложка под модалку.
static func dimmer(alpha: float = 0.55) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.08, 0.05, 0.03, alpha)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	return c
