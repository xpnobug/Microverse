extends RefCounted
class_name ConversationManager

# 对话参与者
var speaker: CharacterBody2D
var listener: CharacterBody2D
var conversation_id: String
var is_active: bool = false

# 对话相关的场景引用
var dialog_bubble_scene = preload("res://scene/ui/DialogBubble.tscn")
var chat_history_scene = preload("res://scene/ChatHistory.tscn")

# AI相关脚本引用
var MemoryManager = preload("res://script/ai/memory/MemoryManager.gd")
var BackgroundStoryManager = preload("res://script/ai/background_story/BackgroundStoryManager.gd")

# HTTP请求对象
var http_request: HTTPRequest

# 信号
signal conversation_ended(conversation_id: String)
signal dialog_generated(speaker_name: String, dialog_text: String)

func _init(p_speaker: CharacterBody2D, p_listener: CharacterBody2D):
	speaker = p_speaker
	listener = p_listener
	conversation_id = generate_conversation_id()
	is_active = true
	
	# 确保说话者有ChatHistory节点
	if not speaker.has_node("ChatHistory"):
		var chat_history = chat_history_scene.instantiate()
		speaker.add_child(chat_history)
	
	# 确保听众也有ChatHistory节点
	if not listener.has_node("ChatHistory"):
		var chat_history = chat_history_scene.instantiate()
		listener.add_child(chat_history)

func generate_conversation_id() -> String:
	return "%s_%s_%d" % [speaker.name, listener.name, Time.get_unix_time_from_system()]

# 开始对话
func start_conversation():
	if not is_active:
		return
	
	print("[ConversationManager] 开始对话：%s <-> %s" % [speaker.name, listener.name])
	await generate_dialog()

# 结束对话
func end_conversation():
	if not is_active:
		return
	
	print("[ConversationManager] 结束对话：%s" % conversation_id)
	
	# 保存聊天记录
	if speaker and speaker.has_node("ChatHistory"):
		var history_node = speaker.get_node("ChatHistory")
		history_node.save_history()
	
	if listener and listener.has_node("ChatHistory"):
		var history_node = listener.get_node("ChatHistory")
		history_node.save_history()
	
	# 清理HTTP请求
	if http_request and is_instance_valid(http_request):
		http_request.queue_free()
	
	is_active = false
	conversation_ended.emit(conversation_id)

# 生成对话内容
func generate_dialog():
	if not is_active:
		return
	
	print("\n[对话系统] 开始生成对话")
	print("[对话系统] 说话者：", speaker.name)
	print("[对话系统] 听众：", listener.name)
	
	# 获取说话者和听众的人设
	var speaker_personality = CharacterPersonality.get_personality(speaker.name)
	var listener_personality = CharacterPersonality.get_personality(listener.name)
	
	# 获取说话者的详细状态信息（包括记忆）
	var speaker_status = get_character_status_info(speaker)
	
	# 获取公司基本信息和员工名单信息
	var company_basic_info = get_company_basic_info()
	var company_info = get_company_employees_info()
	
	# 获取说话者的当前任务
	var speaker_tasks = get_character_tasks(speaker)
	
	# 获取之前的聊天记录
	var chat_history = ""
	if speaker.has_node("ChatHistory"):
		var history_node = speaker.get_node("ChatHistory")
		chat_history = history_node.get_recent_conversation_with(listener.name, 5)
	
	# 构建对话prompt（不包含听众的记忆信息）
	var prompt = build_dialog_prompt(speaker_personality, listener_personality, 
									 speaker_status, "", company_basic_info, company_info, 
									 speaker_tasks, chat_history)
	
	print("[对话系统] 生成的prompt：\n", prompt)
	
	# 使用APIManager生成对话
	var api_manager = null
	var main_loop = Engine.get_main_loop() as SceneTree
	if main_loop and main_loop.root:
		api_manager = main_loop.root.get_node("APIManager")
	
	if not api_manager:
		print("[ConversationManager] 无法获取APIManager")
		return
	
	http_request = await api_manager.generate_dialog(prompt)
	
	# 连接回调函数
	if http_request and not http_request.request_completed.is_connected(_on_request_completed):
		http_request.request_completed.connect(_on_request_completed)

# 构建对话提示
func build_dialog_prompt(speaker_personality: Dictionary, listener_personality: Dictionary,
						 speaker_status: String, listener_status: String,
						 company_basic_info: String, company_info: String, speaker_tasks: String,
						 chat_history: String) -> String:

	# 获取故事背景和社会规则
	var background_prompt = BackgroundStoryManager.generate_background_prompt()

	var prompt = "你是一个员工，名字是%s。你的职位是：%s。你的性格是：%s。你的说话风格是：%s。" % [
		speaker.name,
		speaker_personality["position"],
		speaker_personality["personality"],
		speaker_personality["speaking_style"]
	]

	# 添加故事背景和社会规则
	if not background_prompt.is_empty():
		prompt += "\n\n" + background_prompt

	# 添加公司基本信息和员工名单信息
	prompt += company_basic_info
	prompt += company_info

	# 添加说话者状态信息（包括自己的记忆）
	prompt += speaker_status

	# 添加当前任务信息
	prompt += speaker_tasks

	# 添加听众基本信息（不包括对方的记忆和详细状态）
	prompt += "\n\n你正在与%s交谈。%s的职位是：%s。%s的性格是：%s。" % [
		listener.name,
		listener.name,
		listener_personality["position"],
		listener.name,
		listener_personality["personality"]
	]

	# 添加与对话对象的具体关系信息
	var relationship_context = _get_relationship_context_for_dialog(speaker.name, listener.name)
	if not relationship_context.is_empty():
		prompt += relationship_context

	# 添加聊天记录
	if chat_history != "":
		prompt += "\n\n你们之前的对话记录：\n" + chat_history

	# 添加对话指导
	prompt += "\n\n请根据你的性格、当前状态、心情、任务和与对方的关系，生成一段自然的对话。"
	prompt += "\n注意："
	prompt += "\n- 体现出你的性格特点和说话风格"
	prompt += "\n- 考虑你当前的心情和健康状况"
	prompt += "\n- 根据你们的关系类型和亲密度调整说话方式"
	prompt += "\n- 如果有相关记忆，可以提及"
	prompt += "\n- 可以结合你的当前任务来聊天,当前突发的记忆优先级大于任务。"
	prompt += "\n- 保持对话自然流畅，不要过于正式"
	prompt += "\n- 对话长度控制在1-3句话，30字以内"
	prompt += "\n- 只返回你要说的话，不要加任何描述、动作或其他内容"
	prompt += "\n- 像真人一样直接说话，不要有'你说：'这样的前缀"

	return prompt

# 获取与对话对象的关系上下文
func _get_relationship_context_for_dialog(speaker_name: String, listener_name: String) -> String:
	var relationship_system = _get_relationship_system()
	if not relationship_system:
		return ""

	var rel = relationship_system.get_relationship(speaker_name, listener_name)
	if not rel:
		return ""

	var context = "\n\n【你与%s的关系】" % listener_name
	context += "\n关系类型：%s %s" % [rel.get_relation_icon(), rel.get_relation_name()]
	context += "\n好感度：%d/100" % rel.affection
	context += "\n信任度：%d/100" % rel.trust
	context += "\n性格兼容度：%d/100" % rel.compatibility

	# 添加互动历史提示
	if rel.interaction_count > 0:
		context += "\n你们已经互动过%d次" % rel.interaction_count

	# 添加共享记忆提示
	if rel.shared_memories.size() > 0:
		context += "\n你们有%d条共同记忆" % rel.shared_memories.size()
		# 显示最近一条共享记忆
		var last_memory = rel.shared_memories[-1]
		context += "\n最近的共同经历：%s" % last_memory

	# 添加特殊状态提示
	if rel.is_in_cold_war:
		context += "\n⚠️ 你们目前正在冷战中（已持续%d天）" % rel.get_cold_war_days()
	if rel.conflict_count > 0:
		context += "\n你们曾发生过%d次冲突" % rel.conflict_count
	if rel.is_romantic_rejected:
		context += "\n对方曾拒绝过你的告白"

	# 根据关系类型添加说话建议
	context += "\n\n【说话方式建议】"
	match rel.relation_type:
		Relationship.RelationType.STRANGER:
			context += "\n你们不太熟悉，说话时保持礼貌但有距离感"
		Relationship.RelationType.ACQUAINTANCE:
			context += "\n你们是点头之交，可以随意一些但不要太亲密"
		Relationship.RelationType.FRIEND:
			context += "\n你们是朋友，可以开玩笑、分享日常"
		Relationship.RelationType.CLOSE_FRIEND:
			context += "\n你们是密友，可以聊心事、互相吐槽、非常亲密"
		Relationship.RelationType.ROMANTIC:
			context += "\n你们是恋人关系，说话时可以撒娇、关心对方、用昵称"
		Relationship.RelationType.RIVAL:
			context += "\n你们是竞争对手，说话时可能带刺、暗讽、较劲"
		Relationship.RelationType.ENEMY:
			context += "\n你们是敌人，说话时可能冷淡、讽刺、不友善"

	return context

# HTTP请求完成回调
func _on_request_completed(result, response_code, headers, body):
	if not is_active:
		return
	
	print("\n[对话系统] 收到API响应")
	print("[对话系统] 响应状态码：", response_code)
	
	if result != HTTPRequest.RESULT_SUCCESS:
		print("[对话系统] HTTP请求失败，错误码：", result)
		return
	

	
	var response = JSON.parse_string(body.get_string_from_utf8())
	var dialog_text = ""
	
	# 获取设置
	var settings_manager = null
	var main_loop = Engine.get_main_loop() as SceneTree
	if main_loop and main_loop.root:
		settings_manager = main_loop.root.get_node("SettingsManager")
	
	if not settings_manager:
		print("[ConversationManager] 无法获取SettingsManager")
		return
	var current_settings = settings_manager.get_settings()
	
	# 使用APIConfig统一解析响应
	dialog_text = APIConfig.parse_response(current_settings.api_type, response)
	if dialog_text == "":
		print("[对话系统] 响应解析失败")
		return
	
	# 创建对话气泡并显示对话内容
	var dialog_bubble = dialog_bubble_scene.instantiate()
	Engine.get_main_loop().root.add_child(dialog_bubble)
	# 设置目标节点为说话的角色，这样气泡会自动跟随
	dialog_bubble.target_node = speaker
	dialog_bubble.show_dialog(dialog_text)
	print("[对话系统] 生成的对话：", dialog_text)
	
	# 保存对话记录到双方的ChatHistory中
	# 格式化消息内容："说话者: 消息内容"
	var formatted_message = speaker.name + ": " + dialog_text
	
	if speaker.has_node("ChatHistory"):
		var speaker_history = speaker.get_node("ChatHistory")
		speaker_history.add_message(listener.name, formatted_message)
		print("说话者聊天记录保存成功")
	
	if listener.has_node("ChatHistory"):
		var listener_history = listener.get_node("ChatHistory")
		listener_history.add_message(speaker.name, formatted_message)
		print("听众聊天记录保存成功")
	
	# 发出对话生成信号
	dialog_generated.emit(speaker.name, dialog_text)

	# 更新关系系统：记录对话互动
	_update_relationship_after_dialog(speaker.name, listener.name, dialog_text)

	# 让对方角色回复
	if listener and is_active:
		# 交换说话者和听众的角色
		var temp = speaker
		speaker = listener
		listener = temp
		# 生成对方的回复
		await generate_dialog()

# 对话后更新关系
func _update_relationship_after_dialog(speaker_name: String, listener_name: String, dialog_text: String):
	var relationship_system = _get_relationship_system()
	if not relationship_system:
		return

	# 记录对话互动 - 这会自动增加好感度
	relationship_system.record_interaction(speaker_name, listener_name, "conversation")

	# 分析对话内容，检测特殊互动类型
	var interaction_type = _analyze_dialog_for_interaction_type(dialog_text)
	if interaction_type != "conversation":
		relationship_system.record_interaction(speaker_name, listener_name, interaction_type)

	# 添加共享记忆（简化版：每5次对话记录一次）
	var rel = relationship_system.get_relationship(speaker_name, listener_name)
	if rel and rel.interaction_count % 5 == 0:
		var memory_content = "%s对%s说：%s" % [speaker_name, listener_name, dialog_text.substr(0, 30)]
		if dialog_text.length() > 30:
			memory_content += "..."
		relationship_system.add_shared_memory(speaker_name, listener_name, memory_content)

# 分析对话内容，识别互动类型
func _analyze_dialog_for_interaction_type(dialog_text: String) -> String:
	var text_lower = dialog_text.to_lower()

	# 检测赞美/夸奖
	var praise_keywords = ["厉害", "棒", "优秀", "太好了", "真棒", "佩服", "牛", "强"]
	for keyword in praise_keywords:
		if keyword in text_lower:
			return "praise"

	# 检测帮助
	var help_keywords = ["帮你", "帮忙", "我来", "交给我", "别担心"]
	for keyword in help_keywords:
		if keyword in text_lower:
			return "help"

	# 检测侮辱/攻击
	var insult_keywords = ["笨", "蠢", "白痴", "废物", "垃圾", "滚"]
	for keyword in insult_keywords:
		if keyword in text_lower:
			return "insult"

	# 检测分享秘密
	var secret_keywords = ["告诉你一个秘密", "别告诉别人", "只有你知道", "偷偷告诉你"]
	for keyword in secret_keywords:
		if keyword in text_lower:
			return "secret_shared"

	# 默认是普通对话
	return "conversation"

# 获取公司员工信息字符串
func get_company_employees_info() -> String:
	var employees_info = "\n\n公司员工名单及职位信息："
	
	# 遍历CharacterPersonality中的所有角色配置
	for character_name in CharacterPersonality.PERSONALITY_CONFIG:
		var personality = CharacterPersonality.PERSONALITY_CONFIG[character_name]
		employees_info += "\n- " + character_name + "：" + personality["position"]
	
	employees_info += "\n注意：在生成任何内容时，只能提及以上列出的员工，不要创造新的角色名字。"
	return employees_info

# 获取公司基本信息字符串
func get_company_basic_info() -> String:
	var company_info = "\n\n公司基本信息："
	company_info += "\n你们公司的主要产品是《CountSheep》小游戏。"
	company_info += "\n游戏宣传语：Can't Sleep? Count Sheep"
	company_info += "\n游戏玩法：通过让用户数手机屏幕上跳过的小羊，然后有九宫格数字按钮来计数得分。"
	company_info += "\n该游戏目前十分流行，吸引了许多跟时髦的小青年充值购买小羊皮肤和按键皮肤。"
	return company_info

# 获取角色详细状态信息
func get_character_status_info(character: CharacterBody2D) -> String:
	if not character:
		return "\n当前状态信息不可用。"

	# 从角色节点获取数据
	var money = character.get_meta("money", 0)
	var mood = character.get_meta("mood", "普通")
	var health = character.get_meta("health", "良好")

	var status_info = "\n\n【当前个人状态】"
	status_info += "\n💰 金钱：%d元" % money
	status_info += "\n😊 心情：%s" % mood
	status_info += "\n❤️ 健康：%s" % health

	# 使用MemoryManager获取格式化的记忆信息
	status_info += "\n\n【记忆信息】"
	var memory_manager = MemoryManager.new()
	var memory_text = memory_manager.get_formatted_memories_for_prompt(character)
	# 移除开头的换行符，因为你们已经添加了标题
	if memory_text.begins_with("\n\n记忆信息："):
		memory_text = memory_text.substr(8)  # 移除"\n\n记忆信息："
	status_info += memory_text

	# 使用新的RelationshipSystem获取情感关系信息
	status_info += "\n\n【情感关系】"
	status_info += _get_relationship_info_for_character(character.name)

	return status_info

# 从RelationshipSystem获取角色的关系信息
func _get_relationship_info_for_character(char_name: String) -> String:
	var relationship_system = _get_relationship_system()
	if not relationship_system:
		return "\n- 关系系统不可用"

	var relations = relationship_system.get_character_relationships(char_name)
	if relations.is_empty():
		return "\n- 暂无特殊情感关系"

	var info = ""
	for rel in relations:
		var other = rel.char1_name if rel.char2_name == char_name else rel.char2_name
		var relation_icon = rel.get_relation_icon()
		var relation_name = rel.get_relation_name()

		# 添加关系状态提示
		var status_hint = ""
		if rel.is_in_cold_war:
			status_hint = " [冷战中]"
		elif rel.affection >= 80:
			status_hint = " [关系很好]"
		elif rel.affection <= 20:
			status_hint = " [关系紧张]"

		info += "\n- 与%s：%s %s (好感度:%d, 信任度:%d)%s" % [
			other, relation_icon, relation_name,
			rel.affection, rel.trust, status_hint
		]

	return info

# 获取RelationshipSystem节点的辅助方法
func _get_relationship_system() -> Node:
	var main_loop = Engine.get_main_loop() as SceneTree
	if main_loop and main_loop.root:
		return main_loop.root.get_node_or_null("RelationshipSystem")
	return null

# 获取角色任务信息
func get_character_tasks(character: CharacterBody2D) -> String:
	var speaker_tasks = ""
	var speaker_metadata = character.get_meta("character_data", {})
	var tasks = speaker_metadata.get("tasks", [])
	if tasks.size() > 0:
		# 获取未完成的任务
		var active_tasks = []
		for task in tasks:
			if not task.get("completed", false):
				active_tasks.append(task)
		
		if active_tasks.size() > 0:
			# 按优先级排序，获取最重要的任务
			active_tasks.sort_custom(func(a, b): return a.priority > b.priority)
			var current_task = active_tasks[0]
			speaker_tasks = "\n\n你当前最重要的任务是：%s（渴望程度：%d）" % [current_task.description, current_task.priority]
			if active_tasks.size() > 1:
				speaker_tasks += "\n你还有其他%d个待完成的任务。" % (active_tasks.size() - 1)
	
	return speaker_tasks
