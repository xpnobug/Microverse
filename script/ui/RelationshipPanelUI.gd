# RelationshipPanelUI.gd
# 关系面板UI控制器
# 显示角色之间的关系信息和网络图
extends CanvasLayer

## UI节点引用
@onready var panel_container: Control = $PanelContainer
@onready var character_list: ItemList = $PanelContainer/MainContainer/ContentContainer/LeftPanel/CharacterList
@onready var relationship_list: VBoxContainer = $PanelContainer/MainContainer/ContentContainer/RightPanel/ScrollContainer/RelationshipList
@onready var character_name_label: Label = $PanelContainer/MainContainer/ContentContainer/RightPanel/CharacterInfo/NameLabel
@onready var social_score_label: Label = $PanelContainer/MainContainer/ContentContainer/RightPanel/CharacterInfo/SocialScoreLabel
@onready var stats_label: Label = $PanelContainer/MainContainer/ContentContainer/RightPanel/CharacterInfo/StatsLabel
@onready var close_button: Button = $PanelContainer/MainContainer/TitleBar/CloseButton

## 当前选中的角色
var selected_character: String = ""

## 是否可见
var is_visible: bool = false

## 关系项场景
var relationship_item_scene: PackedScene

func _ready():
	# 初始化
	panel_container.visible = false

	# 连接信号
	close_button.pressed.connect(_on_close_pressed)
	character_list.item_selected.connect(_on_character_selected)

	# 加载角色列表
	_populate_character_list()

	print("[RelationshipPanelUI] 关系面板初始化完成")

func _input(event):
	# 按R键打开/关闭关系面板
	if event.is_action_pressed("toggle_relationship_panel"):
		toggle_panel()
	# ESC键关闭面板
	elif event.is_action_pressed("ui_cancel") and is_visible:
		hide_panel()

## 切换面板显示
func toggle_panel():
	if is_visible:
		hide_panel()
	else:
		show_panel()

## 显示面板
func show_panel():
	is_visible = true
	panel_container.visible = true
	_refresh_data()
	get_tree().paused = false  # 不暂停游戏，保持实时更新

## 隐藏面板
func hide_panel():
	is_visible = false
	panel_container.visible = false

## 填充角色列表
func _populate_character_list():
	character_list.clear()

	var characters = CharacterPersonality.PERSONALITY_CONFIG.keys()
	for char_name in characters:
		var personality = CharacterPersonality.PERSONALITY_CONFIG[char_name]
		var display_text = "%s (%s)" % [char_name, personality.get("position", "").split("公司")[-1]]
		character_list.add_item(display_text)
		character_list.set_item_metadata(character_list.item_count - 1, char_name)

## 角色选择回调
func _on_character_selected(index: int):
	selected_character = character_list.get_item_metadata(index)
	_update_character_info()
	_update_relationship_list()

## 关闭按钮回调
func _on_close_pressed():
	hide_panel()

## 刷新数据
func _refresh_data():
	if selected_character.is_empty() and character_list.item_count > 0:
		character_list.select(0)
		selected_character = character_list.get_item_metadata(0)

	_update_character_info()
	_update_relationship_list()

## 更新角色信息
func _update_character_info():
	if selected_character.is_empty():
		return

	var relationship_system = get_node_or_null("/root/RelationshipSystem")
	if not relationship_system:
		character_name_label.text = selected_character
		social_score_label.text = "关系系统不可用"
		stats_label.text = ""
		return

	var analysis = relationship_system.analyze_social_circle(selected_character)

	character_name_label.text = selected_character
	social_score_label.text = "社交评分: %d" % analysis.social_score

	var breakdown = analysis.relationship_breakdown
	stats_label.text = "恋人:%d 密友:%d 朋友:%d 熟人:%d\n竞争对手:%d 敌人:%d" % [
		breakdown.romantic, breakdown.close_friends, breakdown.friends,
		breakdown.acquaintances, breakdown.rivals, breakdown.enemies
	]

## 更新关系列表
func _update_relationship_list():
	# 清除现有项
	for child in relationship_list.get_children():
		child.queue_free()

	if selected_character.is_empty():
		return

	var relationship_system = get_node_or_null("/root/RelationshipSystem")
	if not relationship_system:
		return

	var relations = relationship_system.get_character_relationships(selected_character)

	# 按好感度排序
	relations.sort_custom(func(a, b): return a.affection > b.affection)

	for rel in relations:
		var other = rel.char1_name if rel.char2_name == selected_character else rel.char2_name
		_create_relationship_item(rel, other)

## 创建关系项
func _create_relationship_item(rel, other_name: String):
	var item = HBoxContainer.new()
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	# 关系图标
	var icon_label = Label.new()
	icon_label.text = rel.get_relation_icon()
	icon_label.custom_minimum_size = Vector2(30, 0)
	item.add_child(icon_label)

	# 角色名称
	var name_label = Label.new()
	name_label.text = other_name
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.custom_minimum_size = Vector2(80, 0)
	item.add_child(name_label)

	# 关系类型
	var type_label = Label.new()
	type_label.text = rel.get_relation_name()
	type_label.custom_minimum_size = Vector2(60, 0)
	type_label.add_theme_color_override("font_color", rel.get_relation_color())
	item.add_child(type_label)

	# 好感度进度条
	var affection_bar = ProgressBar.new()
	affection_bar.min_value = 0
	affection_bar.max_value = 100
	affection_bar.value = rel.affection
	affection_bar.show_percentage = false
	affection_bar.custom_minimum_size = Vector2(80, 16)
	affection_bar.tooltip_text = "好感度: %d" % rel.affection
	item.add_child(affection_bar)

	# 信任度进度条
	var trust_bar = ProgressBar.new()
	trust_bar.min_value = 0
	trust_bar.max_value = 100
	trust_bar.value = rel.trust
	trust_bar.show_percentage = false
	trust_bar.custom_minimum_size = Vector2(80, 16)
	trust_bar.tooltip_text = "信任度: %d" % rel.trust
	# 给信任度条设置不同颜色
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.2, 0.6, 0.8, 1.0)
	trust_bar.add_theme_stylebox_override("fill", style)
	item.add_child(trust_bar)

	# 兼容度标签
	var compat_label = Label.new()
	compat_label.text = "兼容:%d%%" % rel.compatibility
	compat_label.custom_minimum_size = Vector2(70, 0)
	compat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	item.add_child(compat_label)

	# 特殊状态图标
	var status_label = Label.new()
	status_label.custom_minimum_size = Vector2(30, 0)
	if rel.is_in_cold_war:
		status_label.text = "❄️"
		status_label.tooltip_text = "冷战中 (%d天)" % rel.get_cold_war_days()
	elif rel.conflict_count > 0:
		status_label.text = "⚠️"
		status_label.tooltip_text = "%d次冲突" % rel.conflict_count
	item.add_child(status_label)

	relationship_list.add_child(item)

	# 添加分隔线
	var separator = HSeparator.new()
	separator.modulate = Color(1, 1, 1, 0.3)
	relationship_list.add_child(separator)

## 获取人气排行数据 (用于网络图)
func get_ranking_data() -> Array:
	var relationship_system = get_node_or_null("/root/RelationshipSystem")
	if not relationship_system:
		return []
	return relationship_system.get_popularity_ranking()
