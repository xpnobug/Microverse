# Relationship.gd
# 单个关系数据类，存储两个角色之间的关系信息
class_name Relationship
extends RefCounted

## 关系类型枚举
enum RelationType {
	STRANGER,      ## 陌生人 (好感度 0-20)
	ACQUAINTANCE,  ## 熟人 (好感度 21-40)
	FRIEND,        ## 朋友 (好感度 41-60)
	CLOSE_FRIEND,  ## 密友 (好感度 61-80, 信任度 >= 60)
	ROMANTIC,      ## 恋人 (好感度 81-100, 信任度 >= 80, 兼容度 >= 70)
	RIVAL,         ## 竞争对手 (好感度 21-40, 信任度 < 30)
	ENEMY          ## 敌人 (好感度 0-20, 信任度 < 20)
}

## 关系变化原因分类
enum ChangeReason {
	CONVERSATION,     ## 对话
	COOPERATION,      ## 合作
	CONFLICT,         ## 冲突
	HELP,             ## 帮助
	BETRAYAL,         ## 背叛
	GIFT,             ## 送礼
	TIME_DECAY,       ## 时间衰减
	SPECIAL_EVENT     ## 特殊事件
}

#region 核心属性
## 角色1名称
var char1_name: String = ""
## 角色2名称
var char2_name: String = ""
## 当前关系类型
var relation_type: RelationType = RelationType.STRANGER
## 好感度 (0-100)
var affection: int = 10
## 信任度 (0-100)
var trust: int = 50
## 性格兼容度 (0-100，初始化后固定)
var compatibility: int = 50
#endregion

#region 时间相关
## 最后互动时间 (Unix时间戳)
var last_interaction_time: float = 0.0
## 互动次数
var interaction_count: int = 0
## 关系建立时间
var created_at: float = 0.0
#endregion

#region 记忆与历史
## 共享记忆列表
var shared_memories: Array[String] = []
## 关系变化历史记录
var relationship_history: Array[Dictionary] = []
#endregion

#region 特殊状态标记
## 是否曾被拒绝告白 (影响恋爱判定)
var is_romantic_rejected: bool = false
## 吃醋程度 (恋人专属, 0-100)
var jealousy_level: int = 0
## 冲突次数
var conflict_count: int = 0
## 是否正在冷战
var is_in_cold_war: bool = false
## 冷战开始时间
var cold_war_start_time: float = 0.0
#endregion

## 构造函数
func _init(char1: String = "", char2: String = ""):
	char1_name = char1
	char2_name = char2
	created_at = Time.get_unix_time_from_system()
	last_interaction_time = created_at

## 判定当前关系类型
## 根据好感度、信任度和其他条件自动计算
## 使用多层次判定逻辑，考虑关系历史和特殊状态
func determine_relation_type() -> RelationType:
	# === 优先判定特殊状态 ===

	# 冷战中的关系暂时降级
	if is_in_cold_war:
		var cold_war_days = get_cold_war_days()
		if cold_war_days >= 7:
			# 长期冷战可能导致关系恶化
			if affection < 30:
				return RelationType.RIVAL
		# 冷战期间最高只能维持朋友关系
		if affection >= 41:
			return RelationType.FRIEND
		elif affection >= 21:
			return RelationType.ACQUAINTANCE
		else:
			return RelationType.STRANGER

	# === 判定负面关系 (优先级最高) ===

	# 敌人条件：好感度极低 + 信任度极低
	if affection <= 20 and trust < 20:
		# 如果冲突次数多，更容易判定为敌人
		if conflict_count >= 3:
			return RelationType.ENEMY
		# 或者好感度和信任度都很低
		if affection <= 10 and trust <= 10:
			return RelationType.ENEMY
		# 否则判定为竞争对手
		return RelationType.RIVAL

	# 竞争对手条件：好感度中低 + 信任度低
	if affection >= 21 and affection <= 40 and trust < 30:
		return RelationType.RIVAL

	# === 判定正面关系 ===

	# 恋人条件：高好感度 + 高信任度 + 高兼容度 + 未被拒绝
	if _can_be_romantic():
		return RelationType.ROMANTIC

	# 密友条件：好感度高 + 信任度高
	if affection >= 61 and trust >= 60:
		# 额外条件：需要有一定的互动次数
		if interaction_count >= 5:
			return RelationType.CLOSE_FRIEND
		# 互动次数不够，暂时是普通朋友
		elif affection >= 61:
			return RelationType.FRIEND

	# 朋友条件
	if affection >= 41:
		# 如果信任度太低，可能只是表面朋友
		if trust < 40:
			# 表面朋友：好感度高但信任度低
			# 仍然算朋友，但不太稳定
			return RelationType.FRIEND
		return RelationType.FRIEND

	# 熟人条件
	if affection >= 21:
		return RelationType.ACQUAINTANCE

	# 默认陌生人
	return RelationType.STRANGER

## 内部方法：检查是否可以成为恋人
func _can_be_romantic() -> bool:
	# 基础条件
	if affection < 81 or trust < 80 or compatibility < 70:
		return false

	# 禁止条件
	if is_romantic_rejected:
		return false
	if is_in_cold_war:
		return false

	# 需要足够的互动历史
	if interaction_count < 10:
		return false

	# 需要有共享记忆
	if shared_memories.size() < 3:
		return false

	return true

## 获取关系类型的中文名称
func get_relation_name() -> String:
	match relation_type:
		RelationType.STRANGER:
			return "陌生人"
		RelationType.ACQUAINTANCE:
			return "熟人"
		RelationType.FRIEND:
			return "朋友"
		RelationType.CLOSE_FRIEND:
			return "密友"
		RelationType.ROMANTIC:
			return "恋人"
		RelationType.RIVAL:
			return "竞争对手"
		RelationType.ENEMY:
			return "敌人"
		_:
			return "未知"

## 获取关系类型对应的图标
func get_relation_icon() -> String:
	match relation_type:
		RelationType.STRANGER:
			return "👤"
		RelationType.ACQUAINTANCE:
			return "🤝"
		RelationType.FRIEND:
			return "😊"
		RelationType.CLOSE_FRIEND:
			return "💙"
		RelationType.ROMANTIC:
			return "💖"
		RelationType.RIVAL:
			return "⚔️"
		RelationType.ENEMY:
			return "💢"
		_:
			return "❓"

## 获取关系颜色 (用于UI显示)
func get_relation_color() -> Color:
	match relation_type:
		RelationType.STRANGER:
			return Color.GRAY
		RelationType.ACQUAINTANCE:
			return Color.WHITE
		RelationType.FRIEND:
			return Color.GREEN
		RelationType.CLOSE_FRIEND:
			return Color.CYAN
		RelationType.ROMANTIC:
			return Color.DEEP_PINK
		RelationType.RIVAL:
			return Color.ORANGE
		RelationType.ENEMY:
			return Color.RED
		_:
			return Color.WHITE

## 添加共享记忆
func add_shared_memory(memory: String):
	var timestamp = Time.get_datetime_string_from_system()
	shared_memories.append("[%s] %s" % [timestamp, memory])

	# 限制记忆数量，保留最近50条
	if shared_memories.size() > 50:
		shared_memories = shared_memories.slice(-50)

## 记录关系变化历史
func record_history(event_type: String, delta: int, reason: String):
	relationship_history.append({
		"time": Time.get_unix_time_from_system(),
		"event": event_type,
		"delta": delta,
		"reason": reason,
		"affection": affection,
		"trust": trust,
		"relation_type": relation_type
	})

	# 限制历史记录数量
	if relationship_history.size() > 100:
		relationship_history = relationship_history.slice(-100)

## 获取关系质量评分 (综合评估)
func get_relationship_score() -> int:
	# 综合好感度和信任度
	var base_score = (affection + trust) / 2

	# 根据关系类型调整
	match relation_type:
		RelationType.ROMANTIC:
			base_score += 20
		RelationType.CLOSE_FRIEND:
			base_score += 10
		RelationType.ENEMY:
			base_score -= 30
		RelationType.RIVAL:
			base_score -= 15

	return clamp(base_score, 0, 100)

## 检查是否可以发展为恋人 (公共接口)
## 返回是否满足恋人发展条件，供外部调用
func can_become_romantic() -> bool:
	# 使用内部方法进行判断
	return _can_be_romantic()

## 获取无法成为恋人的原因
func get_romantic_blockers() -> Array[String]:
	var blockers: Array[String] = []

	if affection < 80:
		blockers.append("好感度不足 (当前: %d, 需要: 80)" % affection)
	if trust < 75:
		blockers.append("信任度不足 (当前: %d, 需要: 75)" % trust)
	if compatibility < 65:
		blockers.append("性格不合 (兼容度: %d, 需要: 65)" % compatibility)
	if is_romantic_rejected:
		blockers.append("曾经被拒绝过告白")
	if is_in_cold_war:
		blockers.append("正在冷战中")
	if interaction_count < 10:
		blockers.append("互动次数不足 (当前: %d, 需要: 10)" % interaction_count)
	if shared_memories.size() < 3:
		blockers.append("共享记忆不足 (当前: %d, 需要: 3)" % shared_memories.size())

	return blockers

## 检查是否需要关系衰减
func needs_decay(current_time: float) -> bool:
	var time_since_interaction = current_time - last_interaction_time
	var one_day = 86400.0  # 24小时的秒数
	return time_since_interaction > one_day

## 获取自上次互动的天数
func get_days_since_interaction() -> int:
	var current_time = Time.get_unix_time_from_system()
	var time_since = current_time - last_interaction_time
	return int(time_since / 86400.0)

## 开始冷战
func start_cold_war():
	is_in_cold_war = true
	cold_war_start_time = Time.get_unix_time_from_system()

## 结束冷战
func end_cold_war():
	is_in_cold_war = false
	cold_war_start_time = 0.0

## 获取冷战持续天数
func get_cold_war_days() -> int:
	if not is_in_cold_war:
		return 0
	var current_time = Time.get_unix_time_from_system()
	return int((current_time - cold_war_start_time) / 86400.0)

## 序列化为字典 (用于存档)
func to_dict() -> Dictionary:
	return {
		"char1": char1_name,
		"char2": char2_name,
		"type": relation_type,
		"affection": affection,
		"trust": trust,
		"compatibility": compatibility,
		"last_interaction": last_interaction_time,
		"interaction_count": interaction_count,
		"created_at": created_at,
		"shared_memories": shared_memories,
		"history": relationship_history,
		"romantic_rejected": is_romantic_rejected,
		"jealousy": jealousy_level,
		"conflicts": conflict_count,
		"in_cold_war": is_in_cold_war,
		"cold_war_start": cold_war_start_time
	}

## 从字典反序列化 (用于读档)
func from_dict(data: Dictionary):
	char1_name = data.get("char1", "")
	char2_name = data.get("char2", "")
	relation_type = data.get("type", RelationType.STRANGER)
	affection = data.get("affection", 10)
	trust = data.get("trust", 50)
	compatibility = data.get("compatibility", 50)
	last_interaction_time = data.get("last_interaction", 0.0)
	interaction_count = data.get("interaction_count", 0)
	created_at = data.get("created_at", 0.0)
	shared_memories.assign(data.get("shared_memories", []))
	relationship_history.assign(data.get("history", []))
	is_romantic_rejected = data.get("romantic_rejected", false)
	jealousy_level = data.get("jealousy", 0)
	conflict_count = data.get("conflicts", 0)
	is_in_cold_war = data.get("in_cold_war", false)
	cold_war_start_time = data.get("cold_war_start", 0.0)

## 获取关系的简短描述
func get_short_description() -> String:
	return "%s %s ↔ %s: %s (好感:%d, 信任:%d)" % [
		get_relation_icon(),
		char1_name,
		char2_name,
		get_relation_name(),
		affection,
		trust
	]

## 调试用：打印关系详情
func debug_print():
	print("========================================")
	print("关系: %s ↔ %s" % [char1_name, char2_name])
	print("类型: %s %s" % [get_relation_icon(), get_relation_name()])
	print("好感度: %d/100" % affection)
	print("信任度: %d/100" % trust)
	print("兼容度: %d/100" % compatibility)
	print("互动次数: %d" % interaction_count)
	print("共享记忆: %d 条" % shared_memories.size())
	print("冲突次数: %d" % conflict_count)
	if is_in_cold_war:
		print("冷战中: %d 天" % get_cold_war_days())
	print("========================================")
