# RelationshipNetworkGraph.gd
# 关系网络图可视化组件
# 使用力导向算法绘制角色之间的关系网络
extends Control

## 节点数据
var nodes: Array[Dictionary] = []
## 边数据
var edges: Array[Dictionary] = []

## 节点半径
const NODE_RADIUS: float = 25.0
## 节点间的理想距离
const IDEAL_DISTANCE: float = 150.0
## 弹簧系数
const SPRING_K: float = 0.01
## 排斥系数
const REPULSION_K: float = 5000.0
## 阻尼系数
const DAMPING: float = 0.85
## 最大速度
const MAX_VELOCITY: float = 10.0

## 是否正在模拟
var is_simulating: bool = false
## 模拟迭代次数
var simulation_iterations: int = 0
const MAX_ITERATIONS: int = 300

## 节点颜色映射
var node_colors: Dictionary = {
	"Stephen": Color(0.8, 0.2, 0.2),  # 红色 - 老板
	"Tom": Color(0.8, 0.5, 0.2),       # 橙色 - 秘书
	"Lea": Color(0.9, 0.7, 0.3),       # 黄色 - 前台
	"Alice": Color(0.3, 0.7, 0.3),     # 绿色 - 前端
	"Grace": Color(0.5, 0.3, 0.7),     # 紫色 - HR
	"Jack": Color(0.2, 0.5, 0.8),      # 蓝色 - 后端
	"Joe": Color(0.3, 0.7, 0.7),       # 青色 - 测试
	"Monica": Color(0.8, 0.3, 0.6),    # 粉色 - 产品经理
}

func _ready():
	set_process(false)

## 初始化网络图
func initialize_graph():
	nodes.clear()
	edges.clear()

	var relationship_system = get_node_or_null("/root/RelationshipSystem")
	if not relationship_system:
		return

	# 创建节点
	var characters = CharacterPersonality.PERSONALITY_CONFIG.keys()
	var center = size / 2
	var angle_step = TAU / characters.size()

	for i in range(characters.size()):
		var char_name = characters[i]
		# 初始位置：圆形分布
		var angle = i * angle_step
		var pos = center + Vector2(cos(angle), sin(angle)) * 150

		nodes.append({
			"name": char_name,
			"position": pos,
			"velocity": Vector2.ZERO,
			"color": node_colors.get(char_name, Color.WHITE)
		})

	# 创建边
	var all_relations = relationship_system.get_all_relationships_info()
	for rel_info in all_relations:
		var node1_idx = _find_node_index(rel_info.char1)
		var node2_idx = _find_node_index(rel_info.char2)

		if node1_idx >= 0 and node2_idx >= 0:
			var rel = relationship_system.get_relationship(rel_info.char1, rel_info.char2)
			edges.append({
				"from": node1_idx,
				"to": node2_idx,
				"affection": rel.affection,
				"relation_type": rel.relation_type,
				"color": rel.get_relation_color()
			})

	# 开始模拟
	is_simulating = true
	simulation_iterations = 0
	set_process(true)

## 查找节点索引
func _find_node_index(name: String) -> int:
	for i in range(nodes.size()):
		if nodes[i].name == name:
			return i
	return -1

func _process(delta):
	if not is_simulating:
		return

	_simulate_step()
	simulation_iterations += 1

	if simulation_iterations >= MAX_ITERATIONS:
		is_simulating = false
		set_process(false)

	queue_redraw()

## 力导向算法模拟步骤
func _simulate_step():
	var forces: Array[Vector2] = []
	for _i in range(nodes.size()):
		forces.append(Vector2.ZERO)

	# 计算排斥力 (所有节点之间)
	for i in range(nodes.size()):
		for j in range(i + 1, nodes.size()):
			var diff = nodes[i].position - nodes[j].position
			var distance = diff.length()
			if distance < 1:
				distance = 1

			var repulsion = diff.normalized() * (REPULSION_K / (distance * distance))
			forces[i] += repulsion
			forces[j] -= repulsion

	# 计算弹簧力 (边连接的节点之间)
	for edge in edges:
		var node_from = nodes[edge.from]
		var node_to = nodes[edge.to]

		var diff = node_to.position - node_from.position
		var distance = diff.length()

		# 根据好感度调整理想距离
		var affection = edge.affection
		var ideal = IDEAL_DISTANCE * (1.5 - affection / 100.0)  # 好感度越高，距离越近

		var spring_force = diff.normalized() * SPRING_K * (distance - ideal)
		forces[edge.from] += spring_force
		forces[edge.to] -= spring_force

	# 应用力
	for i in range(nodes.size()):
		nodes[i].velocity = (nodes[i].velocity + forces[i]) * DAMPING
		nodes[i].velocity = nodes[i].velocity.limit_length(MAX_VELOCITY)
		nodes[i].position += nodes[i].velocity

		# 边界约束
		nodes[i].position.x = clamp(nodes[i].position.x, NODE_RADIUS, size.x - NODE_RADIUS)
		nodes[i].position.y = clamp(nodes[i].position.y, NODE_RADIUS, size.y - NODE_RADIUS)

## 绘制
func _draw():
	if nodes.is_empty():
		return

	# 绘制边
	for edge in edges:
		var from_pos = nodes[edge.from].position
		var to_pos = nodes[edge.to].position

		var edge_color = edge.color
		var line_width = 1.0 + edge.affection / 25.0  # 好感度越高，线越粗

		draw_line(from_pos, to_pos, edge_color, line_width)

	# 绘制节点
	for node in nodes:
		# 外圈
		draw_circle(node.position, NODE_RADIUS + 2, Color.WHITE)
		# 内圈
		draw_circle(node.position, NODE_RADIUS, node.color)

		# 名称
		var font = ThemeDB.fallback_font
		var font_size = 12
		var text_size = font.get_string_size(node.name, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		var text_pos = node.position - Vector2(text_size.x / 2, -NODE_RADIUS - 5)
		draw_string(font, text_pos, node.name, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, Color.WHITE)

## 重新计算布局
func recalculate_layout():
	simulation_iterations = 0
	is_simulating = true
	set_process(true)

## 获取鼠标悬停的节点
func get_node_at_position(pos: Vector2) -> String:
	for node in nodes:
		if node.position.distance_to(pos) <= NODE_RADIUS:
			return node.name
	return ""
