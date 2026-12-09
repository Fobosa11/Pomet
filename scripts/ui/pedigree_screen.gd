extends ScreenBase
## Родословная: дерево 4 поколений, COI и риски; вторая вкладка — геном-паспорт.

const LOCUS_ORDER := ["A", "B", "E", "S", "L", "D"]
const LOCUS_TITLE := {
	"A": ["Тип пигмента", "Pigment pattern"],
	"B": ["Пигмент", "Pigment colour"],
	"E": ["Маска", "Mask"],
	"S": ["Пятна", "White markings"],
	"L": ["Шерсть", "Coat length"],
	"D": ["Осветление", "Dilution"],
}
const PHENOTYPE := {
	"A": {"As": "зонарный", "At": "чепрачный", "a": "чёрный"},
	"B": {"B": "чёрный", "b": "коричневый"},
	"E": {"E": "с маской", "e": "без маски"},
	"S": {"S": "сплошной", "s": "с белыми пятнами"},
	"L": {"L": "короткая", "l": "длинная"},
	"D": {"D": "норма", "d": "осветление"},
}
const HD_GRADE_TEXT := {
	"hd_a": "A — отлично",
	"hd_b": "B — норма",
	"hd_c": "C — допустимо с оговоркой",
	"hd_d": "D — риск дисплазии",
}

var dog: DogData
var _tab: int = 0
var _content: Control
var _tree_btn: Button
var _genome_btn: Button


func setup(p: Dictionary) -> void:
	payload = p
	_tab = int(p.get("tab", 0))
	dog = GameState.get_dog(StringName(p.get("dog_id", "")))
	if dog == null:
		var dogs := GameState.alive_dogs()
		if not dogs.is_empty():
			dog = dogs[0]


func _build() -> void:
	add_paper_background()
	if dog == null:
		toast(UIStrings.t("ERROR_NO_DOG", "Собака не найдена"))
		return

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)

	var col := UIKit.vbox(12)
	margin.add_child(col)
	col.add_child(_header())
	col.add_child(_tabs())
	_content = Control.new()
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_content)
	col.add_child(_coi_card())
	_rebuild()


func _header() -> HBoxContainer:
	var bar := UIKit.hbox(14)
	var back := UIKit.icon_button(&"back", UIStrings.t("COMMON_BACK", "Назад"), 88)
	back.pressed.connect(func() -> void: SceneRouter.back())
	bar.add_child(back)

	var titles := UIKit.vbox(0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	titles.add_child(UIKit.heading(UIStrings.t("PED_TITLE", "Родословная"), 44))
	titles.add_child(UIKit.label(dog.display_name + " · " + dog.coat_text(), 24, PometTheme.INK_SOFT))
	bar.add_child(titles)

	bar.add_child(UIKit.chip(&"female" if dog.is_female() else &"male",
		UIStrings.t("SEX_FEMALE", "Сука") if dog.is_female() else UIStrings.t("SEX_MALE", "Кобель")))
	return bar


func _tabs() -> HBoxContainer:
	var row := UIKit.hbox(10)
	_tree_btn = UIKit.button(UIStrings.t("PED_TAB_TREE", "Дерево"), &"pedigree", 28)
	_tree_btn.custom_minimum_size = Vector2(0, 92)
	_tree_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tree_btn.pressed.connect(func() -> void: _switch_tab(0))
	row.add_child(_tree_btn)

	_genome_btn = UIKit.button(UIStrings.t("PED_TAB_GENOME", "Геном-паспорт"), &"dna", 28)
	_genome_btn.custom_minimum_size = Vector2(0, 92)
	_genome_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_genome_btn.pressed.connect(func() -> void: _switch_tab(1))
	row.add_child(_genome_btn)
	return row


func _switch_tab(tab: int) -> void:
	if _tab == tab:
		return
	_tab = tab
	_rebuild()


func _rebuild() -> void:
	for child in _content.get_children():
		child.queue_free()
	UIKit.set_enabled_state(_tree_btn, _tab != 0)
	UIKit.set_enabled_state(_genome_btn, _tab != 1)
	if _tab == 0:
		_content.add_child(_build_tree_view())
	else:
		_content.add_child(_build_genome_view())


# ---------------------------------------------------------------- дерево
func _build_tree_view() -> Control:
	var holder := Control.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var tree := PedigreeTree.new()
	tree.setup(dog, GameState.dog_index(), 4)
	tree.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tree.dog_selected.connect(func(dog_id: StringName) -> void:
		if dog_id != dog.id:
			SceneRouter.goto(&"pedigree", {"dog_id": dog_id}))
	holder.add_child(tree)

	var completeness := PedigreeService.completeness(dog, GameState.dog_index(), 4)
	if int(completeness["known"]) == 0:
		var hint := UIKit.label(UIStrings.t("PED_NO_ANCESTORS",
			"Предки появятся, когда у собаки будет свой помёт."), 26, PometTheme.INK_SOFT, true)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		hint.offset_left = -400
		hint.offset_right = 400
		hint.offset_top = -120
		hint.offset_bottom = -60
		holder.add_child(hint)
	return holder


# ---------------------------------------------------------------- геном
func _build_genome_view() -> Control:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# _content — обычный Control, а не контейнер: без якорей ScrollContainer
	# получает нулевой размер и вкладка выглядит пустой.
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := UIKit.vbox(12)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)

	col.add_child(_coat_card())
	col.add_child(_health_card())
	col.add_child(_temperament_card())
	return scroll


func _coat_card() -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(8)
	panel.add_child(col)

	var head := UIKit.hbox(10)
	head.add_child(UIKit.icon_text(&"dna", UIStrings.t("GENOME_COAT", "Окрас и экстерьер"), 32))
	head.add_child(UIKit.flexible_spacer())
	head.add_child(UIKit.chip(&"pedigree", dog.coat_text()))
	col.add_child(head)

	for locus in LOCUS_ORDER:
		col.add_child(_locus_row(locus))
	return panel


func _locus_row(locus: String) -> HBoxContainer:
	var row := UIKit.hbox(12)

	var badge := PanelContainer.new()
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = PometTheme.PAPER_DARK
	badge_style.set_corner_radius_all(10)
	badge_style.content_margin_left = 12
	badge_style.content_margin_right = 12
	badge_style.content_margin_top = 2
	badge_style.content_margin_bottom = 2
	badge.add_theme_stylebox_override("panel", badge_style)
	badge.custom_minimum_size = Vector2(74, 0)
	var badge_label := UIKit.heading(locus, 28)
	badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_child(badge_label)
	row.add_child(badge)

	var pair: Array = dog.genome.get(locus, [])
	var alleles := UIKit.hbox(4)
	alleles.custom_minimum_size = Vector2(140, 0)
	for i in range(pair.size()):
		var dominant := i == 0
		var label := UIKit.label(String(pair[i]), 28, PometTheme.INK if dominant else PometTheme.INK_SOFT)
		alleles.add_child(label)
		if i == 0 and pair.size() > 1:
			alleles.add_child(UIKit.label("/", 26, Color(PometTheme.INK_SOFT, 0.6)))
	row.add_child(alleles)

	var title_pair: Array = LOCUS_TITLE.get(locus, [locus, locus])
	var titles := UIKit.vbox(0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(UIKit.label(String(title_pair[0]), 24, PometTheme.INK_SOFT))
	titles.add_child(UIKit.label(_phenotype_text(locus), 26, PometTheme.INK))
	row.add_child(titles)
	return row


func _phenotype_text(locus: String) -> String:
	var expressed := GeneticsService.express(dog.genome, locus)
	var map: Dictionary = PHENOTYPE.get(locus, {})
	return String(map.get(expressed, expressed))


func _health_card() -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(10)
	panel.add_child(col)
	col.add_child(UIKit.icon_text(&"stethoscope", UIStrings.t("GENOME_HEALTH", "Здоровье"), 32))

	var hd_score := GeneticsService.hd_score(dog.genome)
	var grade := GeneticsService.hd_grade(dog.genome)
	var hd_box := UIKit.vbox(4)
	var hd_head := UIKit.hbox(10)
	hd_head.add_child(UIKit.icon_text(&"shield", UIStrings.t("GENOME_HD", "Дисплазия (HD)"), 26))
	hd_head.add_child(UIKit.flexible_spacer())
	hd_head.add_child(UIKit.label(String(HD_GRADE_TEXT.get(String(grade), String(grade))), 26,
		PometTheme.GREEN if (grade == &"hd_a" or grade == &"hd_b") else PometTheme.TERRACOTTA))
	hd_box.add_child(hd_head)

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 2.0
	bar.value = clampf(hd_score, 0.0, 2.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 18)
	var fill := StyleBoxFlat.new()
	fill.bg_color = PometTheme.GREEN if hd_score <= 0.95 else PometTheme.TERRACOTTA
	fill.set_corner_radius_all(8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#dcc49b")
	bg.set_corner_radius_all(8)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	hd_box.add_child(bar)
	col.add_child(hd_box)

	var sod1: Array = dog.genome.get("SOD1", [])
	var dm_risk: bool = sod1.count("DM") == 2
	col.add_child(UIKit.icon_text(&"health",
		UIStrings.t("GENOME_DM_RISK", "DM: повышенный риск") if dm_risk
		else UIStrings.t("GENOME_DM_CLEAR", "DM: чисто"), 26,
		PometTheme.TERRACOTTA if dm_risk else PometTheme.INK))

	var mdr_pair: Array = dog.genome.get("MDR1", [])
	var mdr_risk := mdr_pair.has("m")
	col.add_child(UIKit.icon_text(&"stethoscope",
		UIStrings.t("GENOME_MDR1_RISK", "MDR1: чувствительность к препаратам") if mdr_risk
		else UIStrings.t("GENOME_MDR1_CLEAR", "MDR1: норма"), 26,
		PometTheme.GOLD if mdr_risk else PometTheme.INK))
	return panel


func _temperament_card() -> PanelContainer:
	var panel := UIKit.card_panel(14)
	var col := UIKit.vbox(10)
	panel.add_child(col)
	col.add_child(UIKit.icon_text(&"mood", UIStrings.t("GENOME_TEMPERAMENT", "Темперамент"), 32))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	for scale in DogService.SCALES:
		grid.add_child(UIKit.stat_row(_trait_icon(scale), _trait_title(scale),
			float(dog.traits.get(scale, 0.5)) * 100.0, _trait_color(scale)))
	return panel


func _coi_card() -> PanelContainer:
	var panel := UIKit.card_panel(12)
	var report := PedigreeService.coi_report(dog, GameState.dog_index())
	var completeness := PedigreeService.completeness(dog, GameState.dog_index())

	var col := UIKit.vbox(8)
	panel.add_child(col)

	var head := UIKit.hbox(12)
	head.add_child(UIKit.icon_text(&"pedigree", UIStrings.t("PED_COI_TITLE", "Инбридинг (COI)"), 30))
	head.add_child(UIKit.flexible_spacer())
	var percent_label := UIKit.heading("%d%%" % report["percent"], 34, report["color"])
	head.add_child(percent_label)
	col.add_child(head)

	var level_text: String = String({
		&"ok": UIStrings.t("PED_COI_OK", "норма"),
		&"warn": UIStrings.t("PED_COI_WARN", "предупреждение: помёт мельче"),
		&"severe": UIStrings.t("PED_COI_SEVERE", "сильное предупреждение: риск осложнений"),
		&"blocked": UIStrings.t("PED_COI_BLOCKED", "вязка с таким родством заблокирована"),
	}.get(report["level"], ""))
	col.add_child(UIKit.label(String(level_text), 25, report["color"], true))

	var thresholds := UIKit.hbox(0)
	thresholds.add_child(UIKit.label(UIStrings.t("PED_COI_COMPLETENESS",
		"Известно предков: %d из %d") % [completeness["known"], completeness["total"]],
		22, PometTheme.INK_SOFT))
	thresholds.add_child(UIKit.flexible_spacer())
	thresholds.add_child(UIKit.label(UIStrings.t("PED_COI_SCALE", "шкала: 0 · 10 · 25 · 40%"), 22,
		Color(PometTheme.INK_SOFT, 0.8)))
	col.add_child(thresholds)
	return panel


func _trait_icon(scale: String) -> StringName:
	var map := {"energy": &"energy", "confidence": &"shield", "trainability": &"cup",
		"affection": &"bond", "anxiety": &"mood"}
	return map.get(scale, &"mood")


func _trait_title(scale: String) -> String:
	var map := {
		"energy": UIStrings.t("TRAIT_ENERGY", "Энергия"),
		"confidence": UIStrings.t("TRAIT_CONFIDENCE", "Уверенность"),
		"trainability": UIStrings.t("TRAIT_TRAINABILITY", "Обучаемость"),
		"affection": UIStrings.t("TRAIT_AFFECTION", "Привязанность"),
		"anxiety": UIStrings.t("TRAIT_ANXIETY", "Тревожность"),
	}
	return String(map.get(scale, scale))


func _trait_color(scale: String) -> Color:
	if scale == "anxiety":
		return PometTheme.TERRACOTTA
	return PometTheme.GREEN


