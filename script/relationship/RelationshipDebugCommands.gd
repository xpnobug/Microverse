# RelationshipDebugCommands.gd
# 关系系统调试命令
# 可以在游戏中通过控制台调用这些方法进行调试
extends Node

## 打印所有关系状态
static func print_all_relationships():
	var system = Engine.get_main_loop().root.get_node_or_null("RelationshipSystem")
	if system:
		system.debug_print_all()
	else:
		print("[Debug] RelationshipSystem 不可用")

## 打印兼容度矩阵
static func print_compatibility_matrix():
	var system = Engine.get_main_loop().root.get_node_or_null("RelationshipSystem")
	if system:
		system.debug_print_compatibility_matrix()
	else:
		print("[Debug] RelationshipSystem 不可用")

## 打印角色社交分析
static func analyze_character(char_name: String):
	var system = Engine.get_main_loop().root.get_node_or_null("RelationshipSystem")
	if system:
		var analysis = system.analyze_social_circle(char_name)
		print("\n=== %s 的社交分析 ===" % char_name)
		print("总关系数: %d" % analysis.total_relationships)
		print("最好的朋友: %s" % analysis.best_friend)
		print("关系最差: %s" % analysis.worst_relationship)
		print("平均好感度: %.1f" % analysis.average_affection)
		print("平均信任度: %.1f" % analysis.average_trust)
		print("社交评分: %d" % analysis.social_score)
		print("关系分布:")
		var breakdown = analysis.relationship_breakdown
		print("  恋人: %d, 密友: %d, 朋友: %d" % [breakdown.romantic, breakdown.close_friends, breakdown.friends])
		print("  熟人: %d, 陌生人: %d" % [breakdown.acquaintances, breakdown.strangers])
		print("  竞争对手: %d, 敌人: %d" % [breakdown.rivals, breakdown.enemies])
	else:
		print("[Debug] RelationshipSystem 不可用")

## 打印人气排行榜
static func print_popularity_ranking():
	var system = Engine.get_main_loop().root.get_node_or_null("RelationshipSystem")
	if system:
		var ranking = system.get_popularity_ranking()
		print("\n=== 公司人气排行榜 ===")
		for i in range(ranking.size()):
			var entry = ranking[i]
			print("%d. %s - 社交分: %d (好感: %.1f, 朋友: %d, 敌人: %d)" % [
				i + 1, entry.name, entry.social_score,
				entry.average_affection, entry.friends_count, entry.enemies_count
			])
	else:
		print("[Debug] RelationshipSystem 不可用")

## 分析两个角色之间的关系
static func analyze_relationship(char1: String, char2: String):
	var system = Engine.get_main_loop().root.get_node_or_null("RelationshipSystem")
	if system:
		var trend = system.analyze_relationship_trend(char1, char2)
		if trend.has("error"):
			print("[Debug] 错误: %s" % trend.error)
			return

		print("\n=== %s 和 %s 的关系分析 ===" % [char1, char2])
		print("当前关系: %s" % trend.current_type)
		print("好感度: %d, 信任度: %d, 兼容度: %d" % [trend.affection, trend.trust, trend.compatibility])
		print("趋势: %s" % trend.trend_direction)
		print("下一阶段: %s" % trend.next_possible_type)

		if trend.upgrade_requirements.size() > 0:
			print("升级条件:")
			for req in trend.upgrade_requirements:
				print("  - %s" % req)

		if trend.risk_factors.size() > 0:
			print("风险因素:")
			for risk in trend.risk_factors:
				print("  - %s" % risk)
	else:
		print("[Debug] RelationshipSystem 不可用")

## 手动调整好感度 (调试用)
static func set_affection(char1: String, char2: String, value: int):
	var system = Engine.get_main_loop().root.get_node_or_null("RelationshipSystem")
	if system:
		var rel = system.get_relationship(char1, char2)
		if rel:
			var old_value = rel.affection
			rel.affection = clamp(value, 0, 100)
			rel.relation_type = rel.determine_relation_type()
			print("[Debug] %s-%s 好感度: %d -> %d (关系: %s)" % [
				char1, char2, old_value, rel.affection, rel.get_relation_name()
			])
		else:
			print("[Debug] 未找到 %s 和 %s 之间的关系" % [char1, char2])
	else:
		print("[Debug] RelationshipSystem 不可用")

## 手动调整信任度 (调试用)
static func set_trust(char1: String, char2: String, value: int):
	var system = Engine.get_main_loop().root.get_node_or_null("RelationshipSystem")
	if system:
		var rel = system.get_relationship(char1, char2)
		if rel:
			var old_value = rel.trust
			rel.trust = clamp(value, 0, 100)
			rel.relation_type = rel.determine_relation_type()
			print("[Debug] %s-%s 信任度: %d -> %d (关系: %s)" % [
				char1, char2, old_value, rel.trust, rel.get_relation_name()
			])
		else:
			print("[Debug] 未找到 %s 和 %s 之间的关系" % [char1, char2])
	else:
		print("[Debug] RelationshipSystem 不可用")

## 触发冷战 (调试用)
static func start_cold_war(char1: String, char2: String):
	var system = Engine.get_main_loop().root.get_node_or_null("RelationshipSystem")
	if system:
		var rel = system.get_relationship(char1, char2)
		if rel:
			rel.start_cold_war()
			print("[Debug] %s 和 %s 开始冷战" % [char1, char2])
		else:
			print("[Debug] 未找到关系")
	else:
		print("[Debug] RelationshipSystem 不可用")

## 结束冷战 (调试用)
static func end_cold_war(char1: String, char2: String):
	var system = Engine.get_main_loop().root.get_node_or_null("RelationshipSystem")
	if system:
		var rel = system.get_relationship(char1, char2)
		if rel:
			rel.end_cold_war()
			print("[Debug] %s 和 %s 结束冷战" % [char1, char2])
		else:
			print("[Debug] 未找到关系")
	else:
		print("[Debug] RelationshipSystem 不可用")

## 尝试告白 (调试用)
static func try_confession(confessor: String, target: String):
	var system = Engine.get_main_loop().root.get_node_or_null("RelationshipSystem")
	if system:
		var result = system.attempt_confession(confessor, target)
		if result.success:
			print("[Debug] 告白成功! %s 和 %s 成为恋人" % [confessor, target])
		else:
			print("[Debug] 告白失败: %s" % result.reason)
	else:
		print("[Debug] RelationshipSystem 不可用")

## 打印系统统计
static func print_statistics():
	var system = Engine.get_main_loop().root.get_node_or_null("RelationshipSystem")
	if system:
		var stats = system.get_statistics()
		print("\n=== 关系系统统计 ===")
		print("总关系数: %d" % stats.total_relationships)
		print("平均好感度: %.1f" % stats.average_affection)
		print("平均信任度: %.1f" % stats.average_trust)
		print("平均兼容度: %.1f" % stats.average_compatibility)
		print("\n关系类型分布:")
		print("  恋人: %d" % stats.romantic)
		print("  密友: %d" % stats.close_friends)
		print("  朋友: %d" % stats.friends)
		print("  熟人: %d" % stats.acquaintances)
		print("  陌生人: %d" % stats.strangers)
		print("  竞争对手: %d" % stats.rivals)
		print("  敌人: %d" % stats.enemies)
	else:
		print("[Debug] RelationshipSystem 不可用")

## 帮助信息
static func help():
	print("\n=== 关系系统调试命令 ===")
	print("RelationshipDebugCommands.print_all_relationships() - 打印所有关系")
	print("RelationshipDebugCommands.print_compatibility_matrix() - 打印兼容度矩阵")
	print("RelationshipDebugCommands.analyze_character(\"Alice\") - 分析角色社交圈")
	print("RelationshipDebugCommands.print_popularity_ranking() - 打印人气排行")
	print("RelationshipDebugCommands.analyze_relationship(\"Alice\", \"Jack\") - 分析两人关系")
	print("RelationshipDebugCommands.set_affection(\"Alice\", \"Jack\", 80) - 设置好感度")
	print("RelationshipDebugCommands.set_trust(\"Alice\", \"Jack\", 70) - 设置信任度")
	print("RelationshipDebugCommands.start_cold_war(\"Alice\", \"Jack\") - 开始冷战")
	print("RelationshipDebugCommands.end_cold_war(\"Alice\", \"Jack\") - 结束冷战")
	print("RelationshipDebugCommands.try_confession(\"Alice\", \"Jack\") - 尝试告白")
	print("RelationshipDebugCommands.print_statistics() - 打印系统统计")
