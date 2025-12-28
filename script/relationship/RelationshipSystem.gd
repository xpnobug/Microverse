# RelationshipSystem.gd
# 关系系统核心管理器 (Autoload单例)
# 管理所有角色之间的关系，提供关系查询、更新、事件触发等功能
extends Node

#region 信号定义
## 关系类型发生变化时触发
signal relationship_changed(char1: String, char2: String, old_type: int, new_type: int)
## 好感度发生变化时触发
signal affection_changed(char1: String, char2: String, delta: int, new_value: int)
## 信任度发生变化时触发
signal trust_changed(char1: String, char2: String, delta: int, new_value: int)
## 特殊关系事件触发 (如成为恋人、变成敌人等)
signal special_event_triggered(event_type: String, participants: Array)
## 关系达到里程碑
signal relationship_milestone(char1: String, char2: String, milestone: String)
#endregion

#region 常量定义
## 每日好感度自然衰减值
const DAILY_AFFECTION_DECAY: int = 1
## 每日信任度自然衰减值 (信任衰减更慢)
const DAILY_TRUST_DECAY: int = 0
## 最大共享记忆数
const MAX_SHARED_MEMORIES: int = 50
## 决策检查间隔 (秒)
const CHECK_INTERVAL: float = 60.0
#endregion

#region 核心数据
## 所有关系的字典 {key: Relationship}
## key格式: "角色A_角色B" (按字母顺序排列确保唯一性)
var relationships: Dictionary = {}

## 角色关系缓存 {角色名: [相关的relationship keys]}
var _character_relations_cache: Dictionary = {}
#endregion

#region 初始化
func _ready():
	add_to_group("relationship_system")

	# 初始化所有角色之间的关系
	_initialize_relationships()

	# 设置每日衰减定时器
	_setup_decay_timer()

	print("[RelationshipSystem] 关系系统初始化完成")

## 初始化所有角色之间的关系
func _initialize_relationships():
	# 获取所有角色名称
	var characters = CharacterPersonality.PERSONALITY_CONFIG.keys()

	# 为每对角色创建关系
	for i in range(characters.size()):
		for j in range(i + 1, characters.size()):
			var char1 = characters[i]
			var char2 = characters[j]

			var rel = Relationship.new(char1, char2)

			# 计算性格兼容度
			rel.compatibility = _calculate_compatibility(char1, char2)

			# 根据职位关系设置初始好感度
			rel.affection = _get_initial_affection(char1, char2)

			# 初始化信任度
			rel.trust = _get_initial_trust(char1, char2)

			# 更新关系类型
			rel.relation_type = rel.determine_relation_type()

			# 存储关系
			var key = _get_key(char1, char2)
			relationships[key] = rel

			# 更新缓存
			_update_cache(char1, key)
			_update_cache(char2, key)

	print("[RelationshipSystem] 初始化了 %d 对关系" % relationships.size())

## 设置衰减定时器
func _setup_decay_timer():
	var decay_timer = Timer.new()
	decay_timer.name = "DecayTimer"
	decay_timer.wait_time = CHECK_INTERVAL
	decay_timer.timeout.connect(_check_and_apply_decay)
	decay_timer.autostart = true
	add_child(decay_timer)
#endregion

#region 公共接口 - 查询

## 获取两个角色之间的关系
func get_relationship(char1: String, char2: String) -> Relationship:
	var key = _get_key(char1, char2)
	return relationships.get(key)

## 获取角色的所有关系
func get_character_relationships(char_name: String) -> Array[Relationship]:
	var result: Array[Relationship] = []

	if _character_relations_cache.has(char_name):
		for key in _character_relations_cache[char_name]:
			if relationships.has(key):
				result.append(relationships[key])

	return result

## 获取角色的朋友列表
func get_friends(char_name: String) -> Array[String]:
	var friends: Array[String] = []
	var relations = get_character_relationships(char_name)

	for rel in relations:
		if rel.relation_type == Relationship.RelationType.FRIEND or \
		   rel.relation_type == Relationship.RelationType.CLOSE_FRIEND or \
		   rel.relation_type == Relationship.RelationType.ROMANTIC:
			# 获取另一个角色的名字
			var other = rel.char1_name if rel.char2_name == char_name else rel.char2_name
			friends.append(other)

	return friends

## 获取角色的敌人列表
func get_enemies(char_name: String) -> Array[String]:
	var enemies: Array[String] = []
	var relations = get_character_relationships(char_name)

	for rel in relations:
		if rel.relation_type == Relationship.RelationType.ENEMY or \
		   rel.relation_type == Relationship.RelationType.RIVAL:
			var other = rel.char1_name if rel.char2_name == char_name else rel.char2_name
			enemies.append(other)

	return enemies

## 获取角色的恋人 (如果有)
func get_romantic_partner(char_name: String) -> String:
	var relations = get_character_relationships(char_name)

	for rel in relations:
		if rel.relation_type == Relationship.RelationType.ROMANTIC:
			return rel.char1_name if rel.char2_name == char_name else rel.char2_name

	return ""

## 检查两个角色是否是朋友
func are_friends(char1: String, char2: String) -> bool:
	var rel = get_relationship(char1, char2)
	if not rel:
		return false

	return rel.relation_type in [
		Relationship.RelationType.FRIEND,
		Relationship.RelationType.CLOSE_FRIEND,
		Relationship.RelationType.ROMANTIC
	]

## 检查两个角色是否是敌人
func are_enemies(char1: String, char2: String) -> bool:
	var rel = get_relationship(char1, char2)
	if not rel:
		return false

	return rel.relation_type in [
		Relationship.RelationType.ENEMY,
		Relationship.RelationType.RIVAL
	]

## 获取所有关系信息 (用于调试)
func get_all_relationships_info() -> Array[Dictionary]:
	var result: Array[Dictionary] = []

	for rel in relationships.values():
		result.append({
			"char1": rel.char1_name,
			"char2": rel.char2_name,
			"type": rel.get_relation_name(),
			"affection": rel.affection,
			"trust": rel.trust,
			"icon": rel.get_relation_icon()
		})

	return result
#endregion

#region 公共接口 - 更新

## 更新好感度
func update_affection(char1: String, char2: String, delta: int, reason: String = "") -> bool:
	var rel = get_relationship(char1, char2)
	if not rel:
		push_warning("[RelationshipSystem] 未找到关系: %s - %s" % [char1, char2])
		return false

	var old_affection = rel.affection
	var old_type = rel.relation_type

	# 应用变化
	rel.affection = clamp(rel.affection + delta, 0, 100)

	# 记录历史
	rel.record_history("affection_change", delta, reason)

	# 更新关系类型
	var new_type = rel.determine_relation_type()
	if new_type != old_type:
		rel.relation_type = new_type
		_handle_relationship_type_change(rel, old_type, new_type)

	# 发送信号
	affection_changed.emit(char1, char2, delta, rel.affection)

	# 检查里程碑
	_check_milestones(rel, old_affection, rel.affection)

	print("[RelationshipSystem] %s → %s 好感度 %+d (%s): %d → %d" % [
		char1, char2, delta, reason if reason else "未知原因",
		old_affection, rel.affection
	])

	return true

## 更新信任度
func update_trust(char1: String, char2: String, delta: int, reason: String = "") -> bool:
	var rel = get_relationship(char1, char2)
	if not rel:
		push_warning("[RelationshipSystem] 未找到关系: %s - %s" % [char1, char2])
		return false

	var old_trust = rel.trust
	var old_type = rel.relation_type

	# 信任度变化比好感度更敏感 (负面变化更大)
	var actual_delta = delta
	if delta < 0:
		actual_delta = int(delta * 1.5)  # 负面影响放大1.5倍

	rel.trust = clamp(rel.trust + actual_delta, 0, 100)

	# 记录历史
	rel.record_history("trust_change", actual_delta, reason)

	# 更新关系类型
	var new_type = rel.determine_relation_type()
	if new_type != old_type:
		rel.relation_type = new_type
		_handle_relationship_type_change(rel, old_type, new_type)

	# 发送信号
	trust_changed.emit(char1, char2, actual_delta, rel.trust)

	print("[RelationshipSystem] %s → %s 信任度 %+d (%s): %d → %d" % [
		char1, char2, actual_delta, reason if reason else "未知原因",
		old_trust, rel.trust
	])

	return true

## 记录互动
func record_interaction(char1: String, char2: String, interaction_type: String) -> void:
	var rel = get_relationship(char1, char2)
	if not rel:
		return

	# 更新互动统计
	rel.interaction_count += 1
	rel.last_interaction_time = Time.get_unix_time_from_system()

	# 如果在冷战中，互动有助于结束冷战
	if rel.is_in_cold_war:
		var cold_war_days = rel.get_cold_war_days()
		if cold_war_days >= 3:  # 冷战3天后互动可结束
			rel.end_cold_war()
			print("[RelationshipSystem] %s 和 %s 结束了冷战" % [char1, char2])

	# 根据互动类型调整关系
	match interaction_type:
		"conversation":
			update_affection(char1, char2, 3, "愉快对话")
		"greeting":
			update_affection(char1, char2, 1, "打招呼")
		"cooperation":
			update_affection(char1, char2, 10, "协作完成任务")
			update_trust(char1, char2, 5, "可靠的队友")
		"conflict":
			update_affection(char1, char2, -10, "发生冲突")
			update_trust(char1, char2, -5, "发生冲突")
			rel.conflict_count += 1
		"help":
			update_affection(char1, char2, 15, "提供帮助")
			update_trust(char1, char2, 8, "关键时刻帮助")
		"gift":
			update_affection(char1, char2, 20, "送礼物")
		"betrayal":
			update_affection(char1, char2, -30, "背叛")
			update_trust(char1, char2, -50, "严重背叛")
			rel.start_cold_war()
		"praise":
			update_affection(char1, char2, 8, "赞美")
		"insult":
			update_affection(char1, char2, -15, "侮辱")
			update_trust(char1, char2, -10, "侮辱")
		"secret_shared":
			update_trust(char1, char2, 15, "分享秘密")
			update_affection(char1, char2, 10, "信任交流")
		"secret_betrayed":
			update_trust(char1, char2, -40, "泄露秘密")
			update_affection(char1, char2, -25, "泄露秘密")
			rel.start_cold_war()

## 添加共享记忆
func add_shared_memory(char1: String, char2: String, memory: String) -> void:
	var rel = get_relationship(char1, char2)
	if not rel:
		return

	rel.add_shared_memory(memory)

	# 共享记忆达到一定数量增加好感
	if rel.shared_memories.size() % 10 == 0:
		update_affection(char1, char2, 5, "共同经历增多")

## 尝试告白 (发展恋爱关系)
func attempt_confession(confessor: String, target: String) -> Dictionary:
	var rel = get_relationship(confessor, target)
	if not rel:
		return {"success": false, "reason": "关系不存在"}

	# 检查是否可以发展为恋人
	if not rel.can_become_romantic():
		var reason = ""
		if rel.affection < 80:
			reason = "好感度不足"
		elif rel.trust < 75:
			reason = "信任度不足"
		elif rel.compatibility < 65:
			reason = "性格不合"
		elif rel.is_romantic_rejected:
			reason = "曾被拒绝"
		elif rel.is_in_cold_war:
			reason = "正在冷战中"

		return {"success": false, "reason": reason}

	# 计算成功率 (基于好感度、信任度、兼容度)
	var success_rate = (rel.affection + rel.trust + rel.compatibility) / 3.0 / 100.0

	# 随机判定
	if randf() < success_rate:
		# 成功！
		rel.relation_type = Relationship.RelationType.ROMANTIC
		rel.record_history("confession", 1, "告白成功")
		update_affection(confessor, target, 30, "告白成功")
		update_trust(confessor, target, 20, "开始恋爱")

		_trigger_romance_event(confessor, target)

		return {"success": true, "reason": "对方接受了告白"}
	else:
		# 失败
		rel.is_romantic_rejected = true
		rel.record_history("confession", 0, "告白被拒")
		update_affection(confessor, target, -15, "告白被拒")

		return {"success": false, "reason": "对方拒绝了"}
#endregion

#region 内部方法 - 初始化计算

## 性格特质标签定义
## 用于更精确的兼容度计算
const PERSONALITY_TRAITS = {
	# 角色名: [正面特质], [负面特质], [中性特质]
	"Stephen": {
		"positive": ["领导力", "愿景驱动"],
		"negative": ["虚伪", "剥削", "PUA", "不真诚"],
		"neutral": ["权力导向", "表演型"]
	},
	"Tom": {
		"positive": ["细心", "服务意识"],
		"negative": ["阿谀奉承", "绿茶", "见风使舵", "两面派"],
		"neutral": ["八卦", "观察力强"]
	},
	"Lea": {
		"positive": ["社交天赋", "亲和力", "情商高", "细致"],
		"negative": [],
		"neutral": ["八卦", "人精", "信息收集"]
	},
	"Alice": {
		"positive": ["有原则", "专业", "正义感"],
		"negative": ["高冷", "毒舌", "怼人"],
		"neutral": ["敏感", "直接"]
	},
	"Grace": {
		"positive": ["温柔", "专业", "细节控", "公平"],
		"negative": [],
		"neutral": ["神秘", "观察力强"]
	},
	"Jack": {
		"positive": ["技术专精", "可靠", "暗中关心"],
		"negative": ["社交障碍", "冷漠"],
		"neutral": ["极客", "专注", "内向"]
	},
	"Joe": {
		"positive": ["细致", "责任心强"],
		"negative": ["话痨", "毒舌", "挑刺", "强迫症"],
		"neutral": ["直接"]
	},
	"Monica": {
		"positive": ["雷厉风行", "专业", "野心"],
		"negative": ["情绪化", "强势", "打断他人"],
		"neutral": ["完美主义", "工作狂"]
	}
}

## 兼容性规则矩阵
## 定义特定角色对之间的特殊兼容度调整
const COMPATIBILITY_RULES = {
	# 职位关系带来的先天兼容度调整
	"boss_secretary": {"chars": ["Stephen", "Tom"], "modifier": 15},  # 老板和秘书互相需要
	"tech_team": {"chars": ["Jack", "Joe", "Alice"], "modifier": 10},  # 技术团队默契
	"product_design": {"chars": ["Monica", "Alice"], "modifier": 5},   # 产品和设计合作
	"hr_receptionist": {"chars": ["Grace", "Lea"], "modifier": 10},   # HR和前台社交

	# 性格冲突导致的兼容度下降
	"perfectionist_sloppy": {"modifier": -15},  # 完美主义 vs 随意
	"introvert_extrovert": {"modifier": -5},    # 内向 vs 外向
	"direct_sensitive": {"modifier": -10},       # 直接 vs 敏感
}

## 计算两个角色的性格兼容度 (增强版)
func _calculate_compatibility(char1: String, char2: String) -> int:
	var p1 = CharacterPersonality.PERSONALITY_CONFIG.get(char1, {})
	var p2 = CharacterPersonality.PERSONALITY_CONFIG.get(char2, {})

	if p1.is_empty() or p2.is_empty():
		return 50

	var score = 50  # 基础分

	# 获取性格描述和特质
	var personality1 = p1.get("personality", "")
	var personality2 = p2.get("personality", "")
	var traits1 = PERSONALITY_TRAITS.get(char1, {})
	var traits2 = PERSONALITY_TRAITS.get(char2, {})

	# === 1. 基于预定义特质的兼容度计算 ===
	score += _calculate_trait_compatibility(traits1, traits2)

	# === 2. 检查是否有特殊角色对规则 ===
	for rule_name in COMPATIBILITY_RULES:
		var rule = COMPATIBILITY_RULES[rule_name]
		if rule.has("chars"):
			var chars = rule["chars"]
			if char1 in chars and char2 in chars:
				score += rule["modifier"]

	# === 3. 基于性格描述的文本分析 ===
	score += _analyze_personality_text(personality1, personality2)

	# === 4. 职位关系分析 ===
	var pos1 = p1.get("position", "")
	var pos2 = p2.get("position", "")
	score += _calculate_position_compatibility(char1, char2, pos1, pos2)

	# === 5. 特殊组合处理 ===
	score += _get_special_pair_modifier(char1, char2)

	return clamp(score, 10, 100)

## 基于预定义特质计算兼容度
func _calculate_trait_compatibility(traits1: Dictionary, traits2: Dictionary) -> int:
	var modifier = 0

	var positive1 = traits1.get("positive", [])
	var positive2 = traits2.get("positive", [])
	var negative1 = traits1.get("negative", [])
	var negative2 = traits2.get("negative", [])

	# 正面特质相似度 (如果都有类似的正面特质，加分)
	var shared_positive = 0
	for t in positive1:
		if t in positive2:
			shared_positive += 1
	modifier += shared_positive * 5

	# 负面特质冲突检测
	# 如果一方的负面特质可能激怒另一方，减分
	var conflict_pairs_check = [
		[["毒舌", "怼人", "挑刺"], ["敏感", "虚伪"]],  # 毒舌遇到敏感/虚伪
		[["话痨"], ["冷漠", "内向"]],                   # 话痨遇到内向
		[["强势", "情绪化"], ["高冷"]],                 # 强势遇到高冷
		[["PUA", "剥削"], ["有原则", "正义感"]],       # PUA遇到有原则的人
	]

	for pair in conflict_pairs_check:
		var set1 = pair[0]
		var set2 = pair[1]
		var has_conflict = false

		# 检查是否一方有set1特质，另一方有set2特质
		for t1 in set1:
			if t1 in negative1 or t1 in positive1:
				for t2 in set2:
					if t2 in negative2 or t2 in positive2:
						has_conflict = true
						break
			if t1 in negative2 or t1 in positive2:
				for t2 in set2:
					if t2 in negative1 or t2 in positive1:
						has_conflict = true
						break
			if has_conflict:
				break

		if has_conflict:
			modifier -= 10

	return modifier

## 分析性格描述文本
func _analyze_personality_text(personality1: String, personality2: String) -> int:
	var modifier = 0

	# 冲突性格关键词对
	var conflict_keywords = [
		[["完美主义", "细节控", "强迫症"], ["随意", "粗心"]],
		[["外向", "话痨", "社交"], ["社恐", "内向", "冷漠"]],
		[["直接", "毒舌", "怼人"], ["敏感", "玻璃心"]],
		[["雷厉风行", "急躁"], ["慢热", "拖延"]],
	]

	for pair in conflict_keywords:
		var has_first = false
		var has_second = false

		for keyword in pair[0]:
			if keyword in personality1 or keyword in personality2:
				has_first = true
				break

		for keyword in pair[1]:
			if keyword in personality1 or keyword in personality2:
				has_second = true
				break

		if has_first and has_second:
			modifier -= 8

	# 互补性格关键词对
	var complement_keywords = [
		[["技术", "后端", "开发"], ["设计", "前端", "UI"]],
		[["细心", "细致", "细节"], ["大胆", "创意", "野心"]],
		[["理性", "数据", "逻辑"], ["感性", "情感", "直觉"]],
		[["内向", "安静"], ["外向", "活泼"]],  # 有时互补也是优势
	]

	for pair in complement_keywords:
		var has_first = false
		var has_second = false

		for keyword in pair[0]:
			if keyword in personality1:
				has_first = true
				break

		for keyword in pair[1]:
			if keyword in personality2:
				has_second = true
				break

		# 反向也检查
		if not has_first or not has_second:
			for keyword in pair[0]:
				if keyword in personality2:
					has_second = true
					break
			for keyword in pair[1]:
				if keyword in personality1:
					has_first = true
					break

		if has_first and has_second:
			modifier += 5

	return modifier

## 计算职位兼容度
func _calculate_position_compatibility(char1: String, char2: String, pos1: String, pos2: String) -> int:
	var modifier = 0

	# 同部门加成
	if _is_same_department(pos1, pos2):
		modifier += 8

	# 上下级关系处理
	if char1 == "Stephen" or char2 == "Stephen":
		# 老板与员工的关系比较复杂
		modifier -= 5  # 默认有点距离感

	# 需要密切协作的职位
	var collaboration_pairs = [
		["前端工程师", "后端开发工程师"],
		["测试工程师", "后端开发工程师"],
		["测试工程师", "前端工程师"],
		["产品经理", "前端工程师"],
		["产品经理", "测试工程师"],
	]

	for pair in collaboration_pairs:
		if (pair[0] in pos1 and pair[1] in pos2) or (pair[1] in pos1 and pair[0] in pos2):
			modifier += 5
			break

	return modifier

## 获取特殊角色对的兼容度修正
func _get_special_pair_modifier(char1: String, char2: String) -> int:
	# 根据剧情和角色设定，定义一些特殊的关系
	var special_pairs = {
		# Alice和Joe: 都喜欢怼人，可能会惺惺相惜
		"Alice_Joe": 8,
		# Jack和Alice: 技术人员之间的理解
		"Alice_Jack": 10,
		# Grace和Lea: 都善于观察和社交
		"Grace_Lea": 12,
		# Monica和Alice: 产品和设计经常吵架
		"Alice_Monica": -5,
		# Joe和Jack: 测试和开发的爱恨情仇
		"Jack_Joe": -3,
		# Tom和Alice: 阿谀奉承vs有原则
		"Alice_Tom": -15,
		# Stephen和Alice: PUA vs 有原则
		"Alice_Stephen": -20,
		# Lea和其他人: 前台的亲和力
		"Jack_Lea": 5,
		"Joe_Lea": 5,
		"Monica_Lea": 5,
	}

	# 构建key (按字母顺序)
	var key = char1 + "_" + char2 if char1 < char2 else char2 + "_" + char1

	return special_pairs.get(key, 0)

## 获取初始好感度
func _get_initial_affection(char1: String, char2: String) -> int:
	var p1 = CharacterPersonality.PERSONALITY_CONFIG.get(char1, {})
	var p2 = CharacterPersonality.PERSONALITY_CONFIG.get(char2, {})

	var pos1 = p1.get("position", "")
	var pos2 = p2.get("position", "")

	# 老板和秘书有较高初始好感
	if (char1 == "Stephen" and char2 == "Tom") or (char1 == "Tom" and char2 == "Stephen"):
		return 55

	# 同部门有较高初始好感
	if _is_same_department(pos1, pos2):
		return 35

	# 前台和所有人都比较熟悉
	if char1 == "Lea" or char2 == "Lea":
		return 30

	# 默认
	return 20

## 获取初始信任度
func _get_initial_trust(char1: String, char2: String) -> int:
	# 老板和秘书
	if (char1 == "Stephen" and char2 == "Tom") or (char1 == "Tom" and char2 == "Stephen"):
		return 60

	# 默认中等信任
	return 50

## 判断是否是同部门
func _is_same_department(pos1: String, pos2: String) -> bool:
	var tech_keywords = ["工程师", "开发", "测试"]
	var design_keywords = ["设计", "前端"]
	var management_keywords = ["老板", "经理", "HR"]

	var is_tech1 = false
	var is_tech2 = false
	var is_design1 = false
	var is_design2 = false

	for keyword in tech_keywords:
		if keyword in pos1:
			is_tech1 = true
		if keyword in pos2:
			is_tech2 = true

	for keyword in design_keywords:
		if keyword in pos1:
			is_design1 = true
		if keyword in pos2:
			is_design2 = true

	return (is_tech1 and is_tech2) or (is_design1 and is_design2)
#endregion

#region 内部方法 - 事件处理

## 处理关系类型变化
func _handle_relationship_type_change(rel: Relationship, old_type: int, new_type: int):
	var char1 = rel.char1_name
	var char2 = rel.char2_name

	# 发送信号
	relationship_changed.emit(char1, char2, old_type, new_type)

	# 根据新关系类型触发相应事件
	match new_type:
		Relationship.RelationType.FRIEND:
			if old_type == Relationship.RelationType.ACQUAINTANCE:
				print("[RelationshipSystem] 🎉 %s 和 %s 成为了朋友!" % [char1, char2])
				special_event_triggered.emit("new_friendship", [char1, char2])
				_add_memory_to_characters(char1, char2, "我们成为了朋友")

		Relationship.RelationType.CLOSE_FRIEND:
			print("[RelationshipSystem] 💙 %s 和 %s 成为了密友!" % [char1, char2])
			special_event_triggered.emit("close_friendship", [char1, char2])
			_add_memory_to_characters(char1, char2, "我们成为了密友")

		Relationship.RelationType.ROMANTIC:
			print("[RelationshipSystem] 💖 %s 和 %s 开始恋爱了!" % [char1, char2])
			# 恋爱事件在attempt_confession中处理

		Relationship.RelationType.RIVAL:
			print("[RelationshipSystem] ⚔️ %s 和 %s 成为了竞争对手!" % [char1, char2])
			special_event_triggered.emit("rivalry_started", [char1, char2])

		Relationship.RelationType.ENEMY:
			print("[RelationshipSystem] 💢 %s 和 %s 成为了敌人!" % [char1, char2])
			special_event_triggered.emit("hostility", [char1, char2])
			_trigger_enemy_event(char1, char2)

		Relationship.RelationType.STRANGER:
			if old_type != Relationship.RelationType.STRANGER:
				print("[RelationshipSystem] 😔 %s 和 %s 变回了陌生人..." % [char1, char2])
				special_event_triggered.emit("relationship_ended", [char1, char2])

## 触发恋爱事件
func _trigger_romance_event(char1: String, char2: String):
	special_event_triggered.emit("romance_started", [char1, char2])
	_add_memory_to_characters(char1, char2, "我们开始恋爱了")

	# 这个事件可以传播到八卦系统 (如果存在)
	if has_node("/root/GossipSystem"):
		var gossip_system = get_node("/root/GossipSystem")
		gossip_system.create_gossip(
			"%s和%s在一起了!" % [char1, char2],
			"目击者",
			1,  # ROMANCE type
			[char1, char2]
		)

## 触发敌对事件
func _trigger_enemy_event(char1: String, char2: String):
	_add_memory_to_characters(char1, char2, "我们彻底闹翻了")

	# 通知其他系统 (例如降低团队士气)
	# 这里可以连接到其他系统

## 检查里程碑
func _check_milestones(rel: Relationship, old_value: int, new_value: int):
	var char1 = rel.char1_name
	var char2 = rel.char2_name

	# 好感度里程碑
	var milestones = [25, 50, 75, 100]
	for milestone in milestones:
		if old_value < milestone and new_value >= milestone:
			relationship_milestone.emit(char1, char2, "好感度达到%d" % milestone)
			print("[RelationshipSystem] 🎯 %s 和 %s 好感度达到 %d!" % [char1, char2, milestone])

## 添加记忆到角色
func _add_memory_to_characters(char1: String, char2: String, content: String):
	# 添加共享记忆
	add_shared_memory(char1, char2, content)

	# 如果MemoryManager存在，也添加到个人记忆
	if has_node("/root/MemoryManager"):
		var memory_manager = get_node("/root/MemoryManager")
		var char1_node = _get_character_node(char1)
		var char2_node = _get_character_node(char2)

		if char1_node:
			memory_manager.add_memory(
				char1_node,
				"我和%s: %s" % [char2, content],
				memory_manager.MemoryType.INTERACTION,
				memory_manager.MemoryImportance.HIGH
			)
		if char2_node:
			memory_manager.add_memory(
				char2_node,
				"我和%s: %s" % [char1, content],
				memory_manager.MemoryType.INTERACTION,
				memory_manager.MemoryImportance.HIGH
			)

## 检查并应用关系衰减
func _check_and_apply_decay():
	var current_time = Time.get_unix_time_from_system()

	for rel in relationships.values():
		if rel.needs_decay(current_time):
			var days = rel.get_days_since_interaction()
			var decay = mini(days, 5) * DAILY_AFFECTION_DECAY  # 最多-5

			if decay > 0 and rel.affection > 10:  # 不降到10以下
				update_affection(
					rel.char1_name,
					rel.char2_name,
					-decay,
					"长时间未互动 (%d天)" % days
				)
#endregion

#region 内部方法 - 工具函数

## 生成关系key (确保一致性)
func _get_key(char1: String, char2: String) -> String:
	if char1 < char2:
		return char1 + "_" + char2
	else:
		return char2 + "_" + char1

## 更新角色关系缓存
func _update_cache(char_name: String, key: String):
	if not _character_relations_cache.has(char_name):
		_character_relations_cache[char_name] = []
	if key not in _character_relations_cache[char_name]:
		_character_relations_cache[char_name].append(key)

## 获取角色节点
func _get_character_node(char_name: String) -> Node:
	var chars = get_tree().get_nodes_in_group("controllable_characters")
	for char in chars:
		if char.name == char_name:
			return char
	return null
#endregion

#region 存档/读档

## 保存所有关系数据
func save_relationships() -> Dictionary:
	var data = {}
	for key in relationships.keys():
		data[key] = relationships[key].to_dict()
	return data

## 加载关系数据
func load_relationships(data: Dictionary):
	for key in data.keys():
		if relationships.has(key):
			relationships[key].from_dict(data[key])
		else:
			var rel = Relationship.new()
			rel.from_dict(data[key])
			relationships[key] = rel
	print("[RelationshipSystem] 加载了 %d 对关系" % data.size())
#endregion

#region 调试接口

## 打印所有关系状态
func debug_print_all():
	print("\n==================================================")
	print("当前所有关系状态")
	print("==================================================")

	for rel in relationships.values():
		print(rel.get_short_description())

	print("==================================================\n")

## 获取关系统计
func get_statistics() -> Dictionary:
	var stats = {
		"total_relationships": relationships.size(),
		"friends": 0,
		"close_friends": 0,
		"romantic": 0,
		"rivals": 0,
		"enemies": 0,
		"strangers": 0,
		"acquaintances": 0,
		"average_affection": 0,
		"average_trust": 0,
		"average_compatibility": 0
	}

	var total_affection = 0
	var total_trust = 0
	var total_compatibility = 0

	for rel in relationships.values():
		total_affection += rel.affection
		total_trust += rel.trust
		total_compatibility += rel.compatibility

		match rel.relation_type:
			Relationship.RelationType.FRIEND:
				stats.friends += 1
			Relationship.RelationType.CLOSE_FRIEND:
				stats.close_friends += 1
			Relationship.RelationType.ROMANTIC:
				stats.romantic += 1
			Relationship.RelationType.RIVAL:
				stats.rivals += 1
			Relationship.RelationType.ENEMY:
				stats.enemies += 1
			Relationship.RelationType.STRANGER:
				stats.strangers += 1
			Relationship.RelationType.ACQUAINTANCE:
				stats.acquaintances += 1

	if relationships.size() > 0:
		stats.average_affection = total_affection / relationships.size()
		stats.average_trust = total_trust / relationships.size()
		stats.average_compatibility = total_compatibility / relationships.size()

	return stats

## 分析关系趋势
## 返回关系变化的趋势分析
func analyze_relationship_trend(char1: String, char2: String) -> Dictionary:
	var rel = get_relationship(char1, char2)
	if not rel:
		return {"error": "关系不存在"}

	var trend = {
		"current_type": rel.get_relation_name(),
		"affection": rel.affection,
		"trust": rel.trust,
		"compatibility": rel.compatibility,
		"trend_direction": "stable",  # rising, falling, stable
		"next_possible_type": "",
		"upgrade_requirements": [],
		"risk_factors": []
	}

	# 分析历史记录确定趋势
	if rel.relationship_history.size() >= 3:
		var recent = rel.relationship_history.slice(-5)
		var total_delta = 0
		for event in recent:
			total_delta += event.get("delta", 0)

		if total_delta > 10:
			trend.trend_direction = "rising"
		elif total_delta < -10:
			trend.trend_direction = "falling"

	# 分析下一个可能的关系类型
	match rel.relation_type:
		Relationship.RelationType.STRANGER:
			trend.next_possible_type = "熟人"
			trend.upgrade_requirements = ["好感度达到21"]
		Relationship.RelationType.ACQUAINTANCE:
			trend.next_possible_type = "朋友"
			trend.upgrade_requirements = ["好感度达到41"]
		Relationship.RelationType.FRIEND:
			trend.next_possible_type = "密友"
			if rel.affection < 61:
				trend.upgrade_requirements.append("好感度达到61 (当前: %d)" % rel.affection)
			if rel.trust < 60:
				trend.upgrade_requirements.append("信任度达到60 (当前: %d)" % rel.trust)
			if rel.interaction_count < 5:
				trend.upgrade_requirements.append("互动次数达到5 (当前: %d)" % rel.interaction_count)
		Relationship.RelationType.CLOSE_FRIEND:
			trend.next_possible_type = "恋人"
			trend.upgrade_requirements = rel.get_romantic_blockers()

	# 风险因素分析
	if rel.is_in_cold_war:
		trend.risk_factors.append("正在冷战中，关系可能恶化")
	if rel.trust < 30:
		trend.risk_factors.append("信任度过低，可能变成竞争对手")
	if rel.conflict_count >= 2:
		trend.risk_factors.append("冲突次数较多 (%d次)，关系不稳定" % rel.conflict_count)
	if rel.get_days_since_interaction() > 7:
		trend.risk_factors.append("长时间未互动 (%d天)，好感度可能下降" % rel.get_days_since_interaction())

	return trend

## 获取角色的社交圈分析
func analyze_social_circle(char_name: String) -> Dictionary:
	var analysis = {
		"character": char_name,
		"total_relationships": 0,
		"best_friend": "",
		"worst_relationship": "",
		"average_affection": 0,
		"average_trust": 0,
		"social_score": 0,  # 综合社交评分
		"relationship_breakdown": {
			"romantic": 0,
			"close_friends": 0,
			"friends": 0,
			"acquaintances": 0,
			"strangers": 0,
			"rivals": 0,
			"enemies": 0
		}
	}

	var relations = get_character_relationships(char_name)
	if relations.is_empty():
		return analysis

	analysis.total_relationships = relations.size()

	var total_affection = 0
	var total_trust = 0
	var best_affection = -1
	var worst_affection = 101

	for rel in relations:
		var other = rel.char1_name if rel.char2_name == char_name else rel.char2_name
		total_affection += rel.affection
		total_trust += rel.trust

		if rel.affection > best_affection:
			best_affection = rel.affection
			analysis.best_friend = other

		if rel.affection < worst_affection:
			worst_affection = rel.affection
			analysis.worst_relationship = other

		match rel.relation_type:
			Relationship.RelationType.ROMANTIC:
				analysis.relationship_breakdown.romantic += 1
			Relationship.RelationType.CLOSE_FRIEND:
				analysis.relationship_breakdown.close_friends += 1
			Relationship.RelationType.FRIEND:
				analysis.relationship_breakdown.friends += 1
			Relationship.RelationType.ACQUAINTANCE:
				analysis.relationship_breakdown.acquaintances += 1
			Relationship.RelationType.STRANGER:
				analysis.relationship_breakdown.strangers += 1
			Relationship.RelationType.RIVAL:
				analysis.relationship_breakdown.rivals += 1
			Relationship.RelationType.ENEMY:
				analysis.relationship_breakdown.enemies += 1

	analysis.average_affection = total_affection / relations.size()
	analysis.average_trust = total_trust / relations.size()

	# 计算社交评分
	# 公式: 好关系加分，坏关系减分
	analysis.social_score = (
		analysis.relationship_breakdown.romantic * 30 +
		analysis.relationship_breakdown.close_friends * 20 +
		analysis.relationship_breakdown.friends * 10 +
		analysis.relationship_breakdown.acquaintances * 2 -
		analysis.relationship_breakdown.rivals * 5 -
		analysis.relationship_breakdown.enemies * 15
	)

	return analysis

## 获取全公司人气排行
func get_popularity_ranking() -> Array[Dictionary]:
	var ranking: Array[Dictionary] = []
	var characters = CharacterPersonality.PERSONALITY_CONFIG.keys()

	for char_name in characters:
		var analysis = analyze_social_circle(char_name)
		ranking.append({
			"name": char_name,
			"social_score": analysis.social_score,
			"average_affection": analysis.average_affection,
			"friends_count": analysis.relationship_breakdown.friends + analysis.relationship_breakdown.close_friends,
			"enemies_count": analysis.relationship_breakdown.enemies + analysis.relationship_breakdown.rivals
		})

	# 按社交评分排序
	ranking.sort_custom(func(a, b): return a.social_score > b.social_score)

	return ranking

## 打印兼容度矩阵
func debug_print_compatibility_matrix():
	print("\n============================================================")
	print("角色兼容度矩阵")
	print("============================================================")

	var characters = CharacterPersonality.PERSONALITY_CONFIG.keys()

	# 打印表头
	var header = "%-10s" % ""
	for char in characters:
		header += "%-8s" % char.substr(0, 6)
	print(header)

	# 打印每行
	for char1 in characters:
		var row = "%-10s" % char1.substr(0, 8)
		for char2 in characters:
			if char1 == char2:
				row += "%-8s" % "-"
			else:
				var rel = get_relationship(char1, char2)
				if rel:
					row += "%-8d" % rel.compatibility
				else:
					row += "%-8s" % "?"
		print(row)

	print("============================================================\n")
#endregion
