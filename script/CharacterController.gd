extends CharacterBody2D

@export var speed = 100.0
var target_position = Vector2.ZERO
var is_selected = false
var is_sitting = false
var facing_direction = "down"
var near_chair = null
var current_chair = null
var target_chair = null
var auto_sit_enabled = false

# AI代理系统
var ai_agent: AIAgent

# NavigationAgent2D节点引用
var nav_agent: NavigationAgent2D

# 移动状态机
enum MovementState {
	IDLE,           # 静止
	MOVING,         # 正常移动
	AVOIDING,       # 避障中
	STUCK,          # 卡住处理中
	ARRIVING        # 即将到达
}

var movement_state = MovementState.IDLE
var state_timer = 0.0

# 卡住检测变量
var last_distance_to_target = 0.0
var stuck_check_timer = 0.0
var stuck_check_interval = 2.0  # 每2秒检查一次
var no_progress_count = 0  # 连续无进展次数
var max_no_progress = 3  # 连续3次无进展则认为卡住
var stuck_attempts = 0  # 本次移动中卡住处理次数
var max_stuck_attempts = 3  # 最大卡住处理次数，超过则放弃移动
var total_move_time = 0.0  # 本次移动的总时间
var max_move_time = 30.0  # 最大移动时间（秒），超过则认为异常

# 移动回调
signal movement_completed
signal movement_failed

func _ready():
	add_to_group("controllable_characters")

	# 配置碰撞层和掩码
	# 碰撞层1: 角色（让其他角色和导航系统能检测到）
	# 碰撞掩码1: 检测其他角色
	# 碰撞掩码2: 检测静态障碍物（墙、桌子、椅子等）
	collision_layer = 1  # 第1层：角色
	collision_mask = 3   # 第1层和第2层：角色 + 静态障碍物

	# 设置物理材质，防止角色"黏"在墙上
	var physics_material = PhysicsMaterial.new()
	physics_material.friction = 0.0  # 无摩擦，让角色能滑过障碍物
	physics_material.bounce = 0.0    # 无弹性
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING  # 浮动模式，更适合2D顶视角

	# 创建NavigationAgent2D
	_setup_navigation_agent()

	# 创建ChatHistory节点
	if not has_node("ChatHistory"):
		var chat_history_scene = load("res://scene/ChatHistory.tscn")
		var chat_history = chat_history_scene.instantiate()
		add_child(chat_history)

	# 创建AI代理
	ai_agent = AIAgent.new()
	add_child(ai_agent)

	# 创建AI模型显示标签
	create_ai_model_label()

	# 设置初始动画
	$AnimatedSprite2D.play("idle_" + facing_direction)

# 设置NavigationAgent2D
func _setup_navigation_agent():
	nav_agent = NavigationAgent2D.new()
	nav_agent.name = "NavigationAgent2D"

	# 配置导航参数
	nav_agent.path_desired_distance = 8.0  # 到达路径点的距离阈值
	nav_agent.target_desired_distance = 12.0  # 到达目标的距离阈值（从15降到12）
	nav_agent.path_max_distance = 100.0  # 路径最大偏离距离
	nav_agent.avoidance_enabled = true  # 启用避障，让角色自动避开彼此
	nav_agent.radius = 16.0  # 角色半径
	nav_agent.max_speed = speed  # 最大速度
	nav_agent.debug_enabled = false  # 调试模式

	# 避障参数配置
	nav_agent.neighbor_distance = 80.0  # 检测邻居的距离
	nav_agent.max_neighbors = 5  # 最大邻居数量
	nav_agent.time_horizon = 1.0  # 避障预测时间（秒）
	nav_agent.avoidance_layers = 1  # 避障层（第1层）
	nav_agent.avoidance_mask = 1  # 避障掩码（检测第1层）

	add_child(nav_agent)

	# 连接信号
	nav_agent.navigation_finished.connect(_on_navigation_finished)
	nav_agent.path_changed.connect(_on_path_changed)
	nav_agent.target_reached.connect(_on_target_reached)
	nav_agent.velocity_computed.connect(_on_velocity_computed)

func set_selected(selected: bool):
	is_selected = selected
	# 切换AI代理的控制状态
	ai_agent.toggle_player_control(selected)

# 移动到目标位置
func move_to(target: Vector2):
	if is_sitting:
		return

	# 只有在不是自动坐下模式时才重置目标椅子状态
	if not auto_sit_enabled:
		target_chair = null

	# 使用NavigationAgent2D设置目标
	target_position = target
	original_target_position = target  # 保存原始目标
	nav_agent.target_position = target

	# 重置状态
	movement_state = MovementState.MOVING
	state_timer = 0.0
	stuck_check_timer = 0.0
	no_progress_count = 0
	stuck_attempts = 0  # 重置卡住尝试次数
	total_move_time = 0.0  # 重置总移动时间
	last_distance_to_target = global_position.distance_to(target)

	print("[CharacterController] %s 开始移动到 (%.1f, %.1f)" % [name, target.x, target.y])

# 检查是否正在移动
func is_moving() -> bool:
	return movement_state == MovementState.MOVING or movement_state == MovementState.AVOIDING

# 获取移动进度（0.0 - 1.0）
func get_movement_progress() -> float:
	if target_position == Vector2.ZERO:
		return 1.0

	var initial_distance = last_distance_to_target
	if initial_distance <= 0:
		return 1.0

	var current_distance = global_position.distance_to(target_position)
	var progress = 1.0 - (current_distance / initial_distance)
	return clamp(progress, 0.0, 1.0)

# 停止移动
func stop_movement():
	target_position = Vector2.ZERO
	original_target_position = Vector2.ZERO
	movement_state = MovementState.IDLE
	velocity = Vector2.ZERO
	nav_agent.target_position = global_position  # 设置当前位置为目标以停止导航

# 导航完成回调
func _on_navigation_finished():
	if movement_state != MovementState.IDLE:
		# 检查是否是绕行点，需要继续移动到原始目标
		if original_target_position != Vector2.ZERO and target_position != original_target_position:
			var distance_to_original = global_position.distance_to(original_target_position)
			if distance_to_original > 50.0:
				print("[CharacterController] %s 绕行点到达，继续移动到原始目标" % name)
				target_position = original_target_position
				nav_agent.target_position = original_target_position
				last_distance_to_target = distance_to_original
				movement_state = MovementState.MOVING
				return

		print("[CharacterController] %s 导航完成" % name)
		movement_state = MovementState.IDLE
		velocity = Vector2.ZERO
		original_target_position = Vector2.ZERO
		_check_auto_sit()
		movement_completed.emit()

# 目标到达回调
func _on_target_reached():
	# 检查是否是绕行点，需要继续移动到原始目标
	if original_target_position != Vector2.ZERO and target_position != original_target_position:
		var distance_to_original = global_position.distance_to(original_target_position)
		if distance_to_original > 50.0:
			print("[CharacterController] %s 绕行点到达，继续移动到原始目标" % name)
			target_position = original_target_position
			nav_agent.target_position = original_target_position
			last_distance_to_target = distance_to_original
			movement_state = MovementState.MOVING
			return

	print("[CharacterController] %s 到达目标" % name)
	movement_state = MovementState.IDLE
	velocity = Vector2.ZERO
	original_target_position = Vector2.ZERO
	_check_auto_sit()
	movement_completed.emit()

# 路径改变回调
func _on_path_changed():
	if movement_state == MovementState.STUCK:
		print("[CharacterController] %s 路径已重新计算" % name)
		movement_state = MovementState.MOVING
		no_progress_count = 0

func _physics_process(delta):
	# AI控制的角色或被选中的角色都可以移动
	if not is_selected and ai_agent.is_player_controlled:
		return

	# 处理键盘输入 - 只有被选中的角色才能响应键盘输入
	var input_direction = Vector2.ZERO
	if is_selected:
		input_direction.x = Input.get_axis("move_left", "move_right")
		input_direction.y = Input.get_axis("move_up", "move_down")
		input_direction = input_direction.normalized()

	if input_direction != Vector2.ZERO:
		# 键盘控制优先，取消寻路
		stop_movement()
		velocity = input_direction * speed

		if abs(input_direction.x) > abs(input_direction.y):
			facing_direction = "right" if input_direction.x > 0 else "left"
		else:
			facing_direction = "down" if input_direction.y > 0 else "up"
	elif movement_state != MovementState.IDLE:
		# 使用NavigationAgent2D进行导航
		_process_navigation(delta)
	else:
		velocity = Vector2.ZERO

	# 更新动画
	update_animation()

	if not is_sitting:
		move_and_slide()

# 处理导航逻辑
func _process_navigation(delta):
	if nav_agent.is_navigation_finished():
		movement_state = MovementState.IDLE
		velocity = Vector2.ZERO
		_check_auto_sit()
		return

	# 更新状态计时器
	state_timer += delta
	stuck_check_timer += delta
	total_move_time += delta

	# 检查是否超时
	if total_move_time > max_move_time:
		print("[CharacterController] %s 移动超时 (%.1f秒)，放弃移动" % [name, total_move_time])
		movement_state = MovementState.IDLE
		velocity = Vector2.ZERO
		target_position = Vector2.ZERO
		original_target_position = Vector2.ZERO
		movement_failed.emit()
		return

	# 获取下一个路径位置
	var next_path_position = nav_agent.get_next_path_position()
	var direction = (next_path_position - global_position).normalized()

	# 使用避障系统计算速度
	if nav_agent.avoidance_enabled:
		# 设置期望速度，让避障系统计算最终速度
		var desired_velocity = direction * speed
		nav_agent.set_velocity(desired_velocity)
		# velocity 将在 _on_velocity_computed 回调中设置
	else:
		# 不使用避障时直接设置速度
		if direction != Vector2.ZERO:
			velocity = direction * speed
		else:
			velocity = Vector2.ZERO

	# 更新朝向
	if direction != Vector2.ZERO:
		if abs(direction.x) > abs(direction.y):
			facing_direction = "right" if direction.x > 0 else "left"
		else:
			facing_direction = "down" if direction.y > 0 else "up"

	# 卡住检测
	_check_stuck(delta)

# 避障系统计算完速度后的回调
func _on_velocity_computed(safe_velocity: Vector2):
	# 使用避障系统计算出的安全速度
	velocity = safe_velocity

# 智能卡住检测
func _check_stuck(delta):
	if stuck_check_timer < stuck_check_interval:
		return

	stuck_check_timer = 0.0

	# 计算到目标的当前距离
	var current_distance = global_position.distance_to(target_position)

	# 计算距离进展（应该是正数，表示在接近目标）
	var distance_progress = last_distance_to_target - current_distance

	# 动态计算最小进展阈值：速度越快要求越高，但允许绕路
	# 基础阈值为2像素/检测周期，避免过于严格
	var min_progress = max(2.0, speed * stuck_check_interval * 0.02)

	# 检查是否有进展（允许小幅负进展，因为绕路时可能暂时远离目标）
	# 如果进展小于阈值但不是严重倒退（-20像素以内），继续观察
	var is_making_progress = distance_progress >= min_progress
	var is_severely_regressing = distance_progress < -20.0

	if not is_making_progress and not is_severely_regressing:
		no_progress_count += 1
		print("[CharacterController] %s 移动进展不足 (%.1f < %.1f)，无进展次数: %d/%d" % [
			name, distance_progress, min_progress, no_progress_count, max_no_progress
		])

		if no_progress_count >= max_no_progress:
			_handle_stuck()
	elif is_severely_regressing:
		# 严重倒退，立即处理
		no_progress_count = max_no_progress
		print("[CharacterController] %s 严重倒退 (%.1f)，立即处理卡住" % [name, distance_progress])
		_handle_stuck()
	else:
		# 有进展，重置计数
		if no_progress_count > 0:
			print("[CharacterController] %s 恢复进展 (%.1f >= %.1f)，重置无进展计数" % [
				name, distance_progress, min_progress
			])
		no_progress_count = 0

	# 更新上次距离
	last_distance_to_target = current_distance

# 保存原始目标位置（用于卡住恢复）
var original_target_position = Vector2.ZERO

# 处理卡住情况
func _handle_stuck():
	# 增加卡住尝试次数
	stuck_attempts += 1
	print("[CharacterController] %s 检测到卡住，尝试解决... (尝试次数: %d/%d)" % [name, stuck_attempts, max_stuck_attempts])

	movement_state = MovementState.STUCK
	no_progress_count = 0

	var navigation_map = get_world_2d().navigation_map

	# 如果已经很接近目标了，认为已到达（放宽阈值）
	var distance_to_target = global_position.distance_to(target_position)
	if distance_to_target < 50.0:
		print("[CharacterController] %s 已接近目标 (%.1f像素)，视为到达" % [name, distance_to_target])
		movement_state = MovementState.IDLE
		velocity = Vector2.ZERO
		original_target_position = Vector2.ZERO
		_check_auto_sit()
		movement_completed.emit()
		return

	# 检查是否超过最大尝试次数
	if stuck_attempts >= max_stuck_attempts:
		print("[CharacterController] %s 尝试侧向绕行..." % name)
		# 尝试侧向移动来绕开障碍物
		var escape_point = _find_escape_point(navigation_map)
		if escape_point != Vector2.ZERO:
			print("[CharacterController] %s 找到绕行点，尝试绕行" % name)
			nav_agent.target_position = escape_point
			last_distance_to_target = global_position.distance_to(escape_point)
			stuck_attempts = 0  # 重置尝试次数，给绕行一个机会
			movement_state = MovementState.MOVING
			return
		else:
			# 真的无法移动了，放弃
			print("[CharacterController] %s 无法绕行，放弃移动" % name)
			movement_state = MovementState.IDLE
			velocity = Vector2.ZERO
			target_position = Vector2.ZERO
			original_target_position = Vector2.ZERO
			nav_agent.target_position = global_position
			movement_failed.emit()
			return

	# 首先检查当前位置是否在导航区域内
	var current_nav_point = NavigationServer2D.map_get_closest_point(navigation_map, global_position)
	var current_on_nav = current_nav_point.distance_to(global_position) < 20.0

	if not current_on_nav:
		# 角色不在导航区域内，先移动到最近的可导航点
		print("[CharacterController] %s 不在导航区域内，移动到最近可导航点" % name)
		nav_agent.target_position = current_nav_point
		last_distance_to_target = global_position.distance_to(current_nav_point)
		movement_state = MovementState.MOVING
		return

	# 检查目标是否可达
	var target_nav_point = NavigationServer2D.map_get_closest_point(navigation_map, target_position)
	var target_reachable = target_nav_point.distance_to(target_position) < 20.0

	if not target_reachable:
		# 目标不在导航区域内，使用最近的可达点
		print("[CharacterController] %s 目标不可达，使用最近可达点" % name)
		nav_agent.target_position = target_nav_point
		target_position = target_nav_point
		last_distance_to_target = global_position.distance_to(target_nav_point)
		movement_state = MovementState.MOVING
		return

	# 根据尝试次数选择不同的策略
	var escape_point = Vector2.ZERO
	var strategy_succeeded = false

	match stuck_attempts:
		1:
			# 第一次：尝试直接重新计算路径
			print("[CharacterController] %s 策略1: 重新计算路径" % name)
			nav_agent.target_position = target_position
			last_distance_to_target = global_position.distance_to(target_position)
			strategy_succeeded = true
		2:
			# 第二次：尝试向左侧偏移
			escape_point = _find_side_point(navigation_map, true)
			if escape_point != Vector2.ZERO:
				print("[CharacterController] %s 策略2: 尝试左侧绕行到 (%.1f, %.1f)" % [name, escape_point.x, escape_point.y])
				nav_agent.target_position = escape_point
				last_distance_to_target = global_position.distance_to(escape_point)
				strategy_succeeded = true
			else:
				print("[CharacterController] %s 策略2失败: 无法找到左侧绕行点，使用原路径" % name)
				nav_agent.target_position = target_position
				last_distance_to_target = global_position.distance_to(target_position)
		_:
			# 第三次及以后：尝试向右侧偏移
			escape_point = _find_side_point(navigation_map, false)
			if escape_point != Vector2.ZERO:
				print("[CharacterController] %s 策略3: 尝试右侧绕行到 (%.1f, %.1f)" % [name, escape_point.x, escape_point.y])
				nav_agent.target_position = escape_point
				last_distance_to_target = global_position.distance_to(escape_point)
				strategy_succeeded = true
			else:
				print("[CharacterController] %s 策略3失败: 无法找到右侧绕行点，使用原路径" % name)
				nav_agent.target_position = target_position
				last_distance_to_target = global_position.distance_to(target_position)

	# 如果策略成功，重置部分计数器给新路径机会
	if strategy_succeeded:
		no_progress_count = 0  # 重置无进展计数
		stuck_check_timer = 0.0  # 重置检测计时器
		print("[CharacterController] %s 新策略已应用，重置检测状态" % name)

	movement_state = MovementState.MOVING

# 寻找侧向绕行点
func _find_side_point(navigation_map: RID, go_left: bool) -> Vector2:
	var direction_to_target = (target_position - global_position).normalized()

	# 计算垂直于目标方向的侧向向量
	var side_direction: Vector2
	if go_left:
		side_direction = Vector2(-direction_to_target.y, direction_to_target.x)  # 左侧
	else:
		side_direction = Vector2(direction_to_target.y, -direction_to_target.x)  # 右侧

	# 尝试不同距离的侧向点
	for offset_distance in [50.0, 80.0, 120.0]:
		var side_point = global_position + side_direction * offset_distance
		var nav_point = NavigationServer2D.map_get_closest_point(navigation_map, side_point)

		# 检查这个点是否在导航区域内且离当前位置足够远
		if nav_point.distance_to(side_point) < 15.0 and nav_point.distance_to(global_position) > 30.0:
			return nav_point

	return Vector2.ZERO

# 寻找逃脱点（在多个方向上尝试）
func _find_escape_point(navigation_map: RID) -> Vector2:
	var directions = [
		Vector2(1, 0),   # 右
		Vector2(-1, 0),  # 左
		Vector2(0, 1),   # 下
		Vector2(0, -1),  # 上
		Vector2(1, 1).normalized(),   # 右下
		Vector2(-1, 1).normalized(),  # 左下
		Vector2(1, -1).normalized(),  # 右上
		Vector2(-1, -1).normalized()  # 左上
	]

	# 打乱方向顺序，避免总是选择同一方向
	directions.shuffle()

	for dir in directions:
		for distance in [60.0, 100.0, 150.0]:
			var test_point = global_position + dir * distance
			var nav_point = NavigationServer2D.map_get_closest_point(navigation_map, test_point)

			# 检查这个点是否可达且离当前位置足够远
			if nav_point.distance_to(test_point) < 15.0 and nav_point.distance_to(global_position) > 40.0:
				return nav_point

	return Vector2.ZERO

func _unhandled_input(event):
	if not is_selected:
		return

	if event.is_action_pressed("sit"):
		if near_chair and not is_sitting:
			sit_on_chair(near_chair)
		elif current_chair and is_sitting:
			stand_up_from_chair()
		else:
			toggle_sit()

func sit_on_chair(chair):
	if chair.sit_character(self):
		is_sitting = true
		current_chair = chair
		stop_movement()
		facing_direction = chair.sit_direction

		var anim_name = "sit_" + facing_direction
		if facing_direction == "up":
			anim_name = "sit_up"
		elif facing_direction == "down":
			anim_name = "sit_down"

		$AnimatedSprite2D.play(anim_name)
		return true
	return false

func stand_up_from_chair():
	if current_chair and current_chair.stand_up():
		is_sitting = false
		current_chair = null

		z_index = 0

		var anim_name = "stand_" + facing_direction
		if facing_direction == "up":
			anim_name = "stand_up"
		elif facing_direction == "down":
			anim_name = "stand_down"

		$AnimatedSprite2D.play(anim_name)

		await $AnimatedSprite2D.animation_finished

		$AnimatedSprite2D.play("idle_" + facing_direction)

		stop_movement()

func toggle_sit():
	if near_chair:
		return

	is_sitting = !is_sitting
	var animated_sprite = $AnimatedSprite2D

	if is_sitting:
		stop_movement()
		animated_sprite.play("sit_" + facing_direction)
	else:
		animated_sprite.play("idle_" + facing_direction)

func update_animation():
	var animated_sprite = $AnimatedSprite2D
	if is_sitting:
		return

	if velocity == Vector2.ZERO:
		var idle_anim = "idle_" + facing_direction
		animated_sprite.play(idle_anim)
	else:
		if abs(velocity.x) > abs(velocity.y):
			if velocity.x > 0:
				animated_sprite.play("run_right")
				facing_direction = "right"
			else:
				animated_sprite.play("run_left")
				facing_direction = "left"
		else:
			if velocity.y > 0:
				animated_sprite.play("run_down")
				facing_direction = "down"
			else:
				animated_sprite.play("run_up")
				facing_direction = "up"

# 移动到椅子并自动坐下
func move_to_chair(chair):
	if is_sitting or not chair or chair.occupied:
		return false

	target_chair = chair
	auto_sit_enabled = true

	var approach_position = _calculate_chair_approach_position(chair)
	move_to(approach_position)

	print("[CharacterController] %s 开始移动到椅子: %s" % [name, chair.name])
	return true

# 计算椅子的接近位置
func _calculate_chair_approach_position(chair) -> Vector2:
	var chair_pos = chair.global_position
	var current_pos = global_position

	var direction_to_chair = (chair_pos - current_pos).normalized()
	var distance_to_chair = current_pos.distance_to(chair_pos)

	if distance_to_chair <= 25.0:
		return chair_pos

	var approach_offset = -direction_to_chair * 25.0
	return chair_pos + approach_offset

# 检查是否需要自动坐下
func _check_auto_sit():
	if not auto_sit_enabled or not target_chair:
		return

	if target_chair.occupied:
		print("[CharacterController] %s 目标椅子已被占用，取消自动坐下" % name)
		target_chair = null
		auto_sit_enabled = false
		return

	var distance_to_chair = global_position.distance_to(target_chair.global_position)
	print("[CharacterController] %s 距离椅子: %.1f 像素" % [name, distance_to_chair])

	if distance_to_chair <= 30.0 or near_chair == target_chair:
		print("[CharacterController] %s 尝试坐到椅子上..." % name)
		if sit_on_chair(target_chair):
			print("[CharacterController] %s 成功自动坐到椅子上" % name)
		else:
			print("[CharacterController] %s 无法坐到椅子上" % name)

		target_chair = null
		auto_sit_enabled = false
	else:
		print("[CharacterController] %s 距离椅子较远 (%.1f)，直接尝试坐下" % [name, distance_to_chair])
		if sit_on_chair(target_chair):
			print("[CharacterController] %s 成功坐到椅子上" % name)
		else:
			print("[CharacterController] %s 无法坐到椅子上，取消自动坐下" % name)

		target_chair = null
		auto_sit_enabled = false

# 创建AI模型显示标签
func create_ai_model_label():
	if has_node("AIModelLabel"):
		return

	var ai_label_scene = load("res://scene/ui/AIModelLabel.tscn")
	if ai_label_scene:
		var ai_label = ai_label_scene.instantiate()
		ai_label.name = "AIModelLabel"
		ai_label.position = Vector2(0, 40)
		add_child(ai_label)

		var settings_manager = get_node_or_null("/root/SettingsManager")
		if settings_manager and settings_manager.has_signal("settings_changed"):
			settings_manager.settings_changed.connect(_on_ai_settings_changed)

		print("[CharacterController] AI模型标签已创建：", name)
	else:
		print("[CharacterController错误] 无法加载AI模型标签场景")

# 设置更新回调
func _on_ai_settings_changed(new_settings):
	var ai_label = get_node_or_null("AIModelLabel")
	if ai_label and ai_label.has_method("refresh_display"):
		ai_label.refresh_display()
		print("[CharacterController] AI模型标签已更新：", name)

# 获取当前移动状态名称（用于调试）
func get_movement_state_name() -> String:
	match movement_state:
		MovementState.IDLE:
			return "IDLE"
		MovementState.MOVING:
			return "MOVING"
		MovementState.AVOIDING:
			return "AVOIDING"
		MovementState.STUCK:
			return "STUCK"
		MovementState.ARRIVING:
			return "ARRIVING"
		_:
			return "UNKNOWN"
