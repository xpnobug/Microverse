# RelationshipTest.gd
# 关系系统测试脚本
# 用于测试和调试关系系统的各项功能
extends Node

## 测试结果
var test_results: Array[Dictionary] = []
var tests_passed: int = 0
var tests_failed: int = 0

func _ready():
	# 等待一帧确保所有系统初始化完成
	await get_tree().process_frame
	run_all_tests()

## 运行所有测试
func run_all_tests():
	print("\n============================================================")
	print("开始运行关系系统测试")
	print("============================================================")

	# 基础测试
	test_relationship_creation()
	test_relationship_type_determination()
	test_affection_update()
	test_trust_update()
	test_compatibility_calculation()
	test_interaction_recording()
	test_cold_war_mechanics()
	test_romantic_conditions()
	test_save_load()
	test_analysis_functions()

	# 打印测试结果
	print_test_summary()

## 测试：关系创建
func test_relationship_creation():
	var rel = Relationship.new("Alice", "Bob")

	var success = (
		rel.char1_name == "Alice" and
		rel.char2_name == "Bob" and
		rel.affection == 10 and
		rel.trust == 50 and
		rel.relation_type == Relationship.RelationType.STRANGER
	)

	record_test("关系创建", success, "基础属性初始化正确")

## 测试：关系类型判定
func test_relationship_type_determination():
	var rel = Relationship.new("Test1", "Test2")

	# 测试陌生人
	rel.affection = 10
	rel.trust = 50
	assert_equals(rel.determine_relation_type(), Relationship.RelationType.STRANGER, "陌生人判定")

	# 测试熟人
	rel.affection = 25
	assert_equals(rel.determine_relation_type(), Relationship.RelationType.ACQUAINTANCE, "熟人判定")

	# 测试朋友
	rel.affection = 45
	assert_equals(rel.determine_relation_type(), Relationship.RelationType.FRIEND, "朋友判定")

	# 测试密友
	rel.affection = 65
	rel.trust = 65
	rel.interaction_count = 6
	assert_equals(rel.determine_relation_type(), Relationship.RelationType.CLOSE_FRIEND, "密友判定")

	# 测试竞争对手
	rel.affection = 30
	rel.trust = 20
	assert_equals(rel.determine_relation_type(), Relationship.RelationType.RIVAL, "竞争对手判定")

	# 测试敌人
	rel.affection = 10
	rel.trust = 10
	rel.conflict_count = 5
	assert_equals(rel.determine_relation_type(), Relationship.RelationType.ENEMY, "敌人判定")

## 测试：好感度更新
func test_affection_update():
	var system = get_relationship_system()
	if not system:
		record_test("好感度更新", false, "无法获取RelationshipSystem")
		return

	var rel = system.get_relationship("Alice", "Jack")
	if not rel:
		record_test("好感度更新", false, "无法获取Alice-Jack关系")
		return

	var old_affection = rel.affection
	system.update_affection("Alice", "Jack", 10, "测试")
	var new_affection = rel.affection

	var success = (new_affection == old_affection + 10)
	record_test("好感度更新", success, "好感度从%d变为%d" % [old_affection, new_affection])

	# 恢复原值
	system.update_affection("Alice", "Jack", -10, "恢复测试")

## 测试：信任度更新
func test_trust_update():
	var system = get_relationship_system()
	if not system:
		record_test("信任度更新", false, "无法获取RelationshipSystem")
		return

	var rel = system.get_relationship("Alice", "Jack")
	if not rel:
		record_test("信任度更新", false, "无法获取Alice-Jack关系")
		return

	var old_trust = rel.trust
	system.update_trust("Alice", "Jack", 5, "测试")
	var new_trust = rel.trust

	var success = (new_trust == old_trust + 5)
	record_test("信任度更新", success, "信任度从%d变为%d" % [old_trust, new_trust])

	# 恢复原值
	system.update_trust("Alice", "Jack", -5, "恢复测试")

## 测试：兼容度计算
func test_compatibility_calculation():
	var system = get_relationship_system()
	if not system:
		record_test("兼容度计算", false, "无法获取RelationshipSystem")
		return

	# 测试Alice和Tom的兼容度（应该较低，因为Alice有原则，Tom阿谀奉承）
	var rel_alice_tom = system.get_relationship("Alice", "Tom")
	# 测试Grace和Lea的兼容度（应该较高，都善于社交）
	var rel_grace_lea = system.get_relationship("Grace", "Lea")

	if rel_alice_tom and rel_grace_lea:
		var success = rel_grace_lea.compatibility > rel_alice_tom.compatibility
		record_test("兼容度计算", success,
			"Grace-Lea(%d) > Alice-Tom(%d)" % [rel_grace_lea.compatibility, rel_alice_tom.compatibility])
	else:
		record_test("兼容度计算", false, "无法获取关系数据")

## 测试：互动记录
func test_interaction_recording():
	var system = get_relationship_system()
	if not system:
		record_test("互动记录", false, "无法获取RelationshipSystem")
		return

	var rel = system.get_relationship("Jack", "Joe")
	if not rel:
		record_test("互动记录", false, "无法获取Jack-Joe关系")
		return

	var old_count = rel.interaction_count
	system.record_interaction("Jack", "Joe", "greeting")
	var new_count = rel.interaction_count

	var success = (new_count == old_count + 1)
	record_test("互动记录", success, "互动次数从%d变为%d" % [old_count, new_count])

## 测试：冷战机制
func test_cold_war_mechanics():
	var rel = Relationship.new("Test1", "Test2")
	rel.affection = 50
	rel.trust = 60

	# 开始冷战
	rel.start_cold_war()
	var in_cold_war = rel.is_in_cold_war

	# 冷战期间关系类型应该受限
	var type_during_cold_war = rel.determine_relation_type()
	var type_limited = (type_during_cold_war == Relationship.RelationType.FRIEND)

	# 结束冷战
	rel.end_cold_war()
	var cold_war_ended = not rel.is_in_cold_war

	var success = in_cold_war and type_limited and cold_war_ended
	record_test("冷战机制", success, "冷战开始/结束正常，类型限制正确")

## 测试：恋爱条件
func test_romantic_conditions():
	var rel = Relationship.new("Test1", "Test2")

	# 设置满足恋爱条件
	rel.affection = 85
	rel.trust = 85
	rel.compatibility = 75
	rel.interaction_count = 15
	rel.shared_memories = ["记忆1", "记忆2", "记忆3"]
	rel.is_romantic_rejected = false
	rel.is_in_cold_war = false

	var can_romantic = rel.can_become_romantic()
	var is_romantic_type = (rel.determine_relation_type() == Relationship.RelationType.ROMANTIC)

	var success = can_romantic and is_romantic_type
	record_test("恋爱条件", success, "满足条件时可以成为恋人")

	# 测试阻止条件
	rel.is_romantic_rejected = true
	var blockers = rel.get_romantic_blockers()
	var has_blocker = blockers.size() > 0

	record_test("恋爱阻止条件", has_blocker, "被拒绝后无法成为恋人")

## 测试：存档/读档
func test_save_load():
	var rel = Relationship.new("SaveTest1", "SaveTest2")
	rel.affection = 75
	rel.trust = 60
	rel.compatibility = 80
	rel.interaction_count = 10
	rel.add_shared_memory("测试记忆")

	# 保存
	var saved_data = rel.to_dict()

	# 创建新关系并加载
	var rel2 = Relationship.new()
	rel2.from_dict(saved_data)

	var success = (
		rel2.char1_name == rel.char1_name and
		rel2.affection == rel.affection and
		rel2.trust == rel.trust and
		rel2.interaction_count == rel.interaction_count
	)

	record_test("存档/读档", success, "关系数据序列化和反序列化正确")

## 测试：分析函数
func test_analysis_functions():
	var system = get_relationship_system()
	if not system:
		record_test("分析函数", false, "无法获取RelationshipSystem")
		return

	# 测试统计
	var stats = system.get_statistics()
	var has_stats = stats.has("total_relationships") and stats.total_relationships > 0

	# 测试社交圈分析
	var analysis = system.analyze_social_circle("Alice")
	var has_analysis = analysis.has("social_score")

	# 测试人气排行
	var ranking = system.get_popularity_ranking()
	var has_ranking = ranking.size() > 0

	var success = has_stats and has_analysis and has_ranking
	record_test("分析函数", success, "统计、社交分析、人气排行均可用")

## 辅助方法：获取RelationshipSystem
func get_relationship_system() -> Node:
	return get_node_or_null("/root/RelationshipSystem")

## 辅助方法：断言相等
func assert_equals(actual, expected, test_name: String):
	var success = (actual == expected)
	record_test(test_name, success, "预期:%s 实际:%s" % [expected, actual])

## 记录测试结果
func record_test(test_name: String, success: bool, message: String):
	test_results.append({
		"name": test_name,
		"success": success,
		"message": message
	})

	if success:
		tests_passed += 1
		print("✅ [PASS] %s - %s" % [test_name, message])
	else:
		tests_failed += 1
		print("❌ [FAIL] %s - %s" % [test_name, message])

## 打印测试摘要
func print_test_summary():
	print("\n============================================================")
	print("测试完成")
	print("============================================================")
	print("总计: %d 个测试" % (tests_passed + tests_failed))
	print("通过: %d ✅" % tests_passed)
	print("失败: %d ❌" % tests_failed)

	if tests_failed == 0:
		print("\n🎉 所有测试通过!")
	else:
		print("\n⚠️ 有测试失败，请检查上述错误")

	print("============================================================\n")
