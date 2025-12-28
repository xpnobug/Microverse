# AI自主决策系统

## 📋 文档信息
- **扩展名称**: AI自主决策系统 (AI Autonomous Decision System)
- **开发难度**: ⭐⭐⭐⭐⭐ (非常困难)
- **预计工作量**: 30-40小时
- **依赖系统**: 所有现有系统
- **优先级**: 🔥🔥 最高优先级

---

## 🎯 概述

### 核心概念
让AI角色无需玩家触发，根据自身需求、环境状态和目标，自主决定下一步行动。使用**效用理论(Utility Theory)**和**目标导向行为规划(GOAP)**实现真正的自主AI。

### 与现有系统对比
```yaml
现状:
  - 玩家点击角色 → 角色移动
  - 玩家按T键 → 角色开始对话
  - AI被动响应

目标:
  - AI感到饥饿 → 自主前往食堂
  - AI社交需求高 → 主动找人聊天
  - AI任务紧急 → 主动加班
  - AI完全自主生活
```

### 关键特性
- ✅ 4维需求系统 (饥饿/能量/社交/工作)
- ✅ 效用函数计算最优行动
- ✅ 目标栈管理 (支持中断和恢复)
- ✅ 环境感知系统
- ✅ AI调用外部AI生成创意目标
- ✅ 昼夜节律影响决策

---

## 🎮 玩法设计

### 需求系统详解

#### 1. Hunger (饥饿度)
```yaml
范围: 0-100 (0=饥饿, 100=饱足)
衰减速度: -2/小时

阈值:
  < 30: 感到饥饿, 工作效率-20%
  < 15: 非常饥饿, 情绪变差
  < 5:  无法工作, 强制进食

影响行为:
  50-30: 开始考虑吃饭
  30-15: 优先进食
  < 15: 立即停止工作去吃饭

恢复方式:
  - 在食堂吃饭: +40 (15分钟)
  - 吃零食: +15 (即时)
  - 外卖: +35 (30分钟等待)
```

#### 2. Energy (能量/精力)
```yaml
范围: 0-100 (0=精疲力竭, 100=精力充沛)
衰减速度: -3/小时 (工作时-5/小时)

阈值:
  < 40: 工作效率-30%
  < 20: 严重疲劳, 可能出错
  < 10: 强制休息

影响行为:
  60-40: 考虑休息
  40-20: 优先休息
  < 20: 必须休息或回家

恢复方式:
  - 睡觉: +100 (8小时, 只能在家)
  - 午休: +30 (30分钟)
  - 喝咖啡: +15 (即时, 但2小时后-10)
  - 周末: +80

昼夜节律:
  早上8-10点: 自然恢复+10
  下午14-16点: 自然衰减+5
  晚上20点后: 快速衰减+10
```

#### 3. Social (社交需求)
```yaml
范围: 0-100 (0=孤独, 100=社交满足)
衰减速度: -1/小时

性格影响:
  外向性格 (Alice, Lea): -2/小时
  内向性格 (Jack, Joe): -0.5/小时

阈值:
  < 40: 感到孤独
  < 20: 主动寻求社交
  < 10: 情绪低落

影响行为:
  < 40: 开始主动搭话
  < 20: 优先社交活动
  > 80: 内向角色想独处

恢复方式:
  - 对话: +20 (根据关系质量)
  - 群体活动: +35
  - 密友深谈: +50

特殊机制:
  - 内向角色: 社交过度(>80)导致能量-20
  - 外向角色: 长时间独处(<20)导致工作效率-30%
```

#### 4. WorkProgress (工作进度)
```yaml
范围: 0-100 (0=没任务, 100=即将完成)
变化: 根据任务系统同步

影响因素:
  - 老板压力: 进度<30时压力+50
  - 截止日期: 临近时压力+100
  - 团队依赖: 有人等你时压力+30

影响行为:
  < 50 且截止日临近: 加班
  > 80: 放松, 考虑休闲

冲突处理:
  - 工作紧急 vs 饥饿: 点外卖边工作
  - 工作紧急 vs 疲劳: 喝咖啡续命
  - 工作完成: 庆祝 (社交需求+10)
```

### 效用理论决策

#### 效用函数公式
```gdscript
func calculate_utility(action: Action, needs: Dictionary) -> float:
    var utility = 0.0

    # 基础收益
    utility += action.need_satisfaction[need_type] * need_urgency

    # 时间成本
    utility -= action.time_cost * time_pressure

    # 机会成本
    utility -= calculate_opportunity_cost(action)

    # 性格偏好
    utility *= get_personality_modifier(action)

    return utility
```

#### 具体例子
```
当前状态:
  hunger: 25 (饿了)
  energy: 60 (还行)
  social: 45 (一般)
  work_progress: 70 (快完成)
  时间: 11:45 (快午餐时间)

候选行动及效用计算:
[吃午餐]
  - 需求满足: +40 hunger, +10 social (遇到同事)
  - 时间成本: 30分钟
  - 机会成本: 工作延迟30分钟 (可接受)
  - 时间加成: 午餐时间 (x1.5)
  - 效用得分: 65

[继续工作]
  - 需求满足: +5 work_progress
  - 时间成本: 0
  - 惩罚: hunger继续下降 (-5)
  - 效用得分: 20

[找人聊天]
  - 需求满足: +25 social
  - 时间成本: 15分钟
  - 惩罚: 社交需求不紧急
  - 效用得分: 30

决策: 吃午餐 (效用最高)
```

### 目标系统 (GOAP)

#### 目标类型
```gdscript
enum GoalType {
    SATISFY_NEED,     # 满足需求
    COMPLETE_TASK,    # 完成任务
    BUILD_RELATIONSHIP, # 建立关系
    EXPLORE,          # 探索环境
    ENTERTAINMENT     # 娱乐休闲
}

class Goal:
    var type: GoalType
    var priority: int = 0
    var target: Variant = null
    var preconditions: Array[Condition] = []
    var actions: Array[Action] = []
    var is_interruptible: bool = true
```

#### 目标规划示例
```
目标: 完成设计任务
前置条件:
  - energy > 30
  - 有可用电脑
  - 不被打扰

行动序列:
  1. 如果 energy < 30: 先喝咖啡
  2. 找到空闲电脑
  3. 坐下开始工作
  4. 持续工作直到完成或被中断

中断条件:
  - hunger < 15 (必须吃饭)
  - 老板呼叫 (优先级更高)
  - 下班时间 (可选择继续或离开)
```

### 游戏场景示例

#### 场景1: 一天的自主生活
```
08:30 - Alice醒来 (家中)
  needs: {hunger: 40, energy: 100, social: 50, work: 0}
  决策: 吃早餐 → 出门

09:00 - 到达办公室
  发现: Grace也刚到
  社交需求触发: 主动打招呼
  "早上好Grace!" (social: 50→60)

09:15 - 开始工作
  任务: 设计新UI界面
  目标: work_progress 0→100
  预计: 需要4小时

11:45 - 工作进行中
  needs: {hunger: 30, energy: 65, social: 55, work: 50}
  检测: 快到午餐时间
  决策: 继续工作15分钟 (想完成当前部分)

12:00 - 午餐时间
  hunger < 30 触发: 必须吃饭
  环境扫描: 看到Jack也在食堂
  决策: 邀请Jack一起吃饭
  [关系+5, social: 55→75, hunger: 30→70]

13:00 - 午休
  energy: 65 → 可以继续工作, 但...
  发现: Lea在休息区聊天
  社交欲望: 加入聊天 (15分钟)
  [social: 75→85, energy: 65→70 (轻松聊天恢复精力)]

13:30-17:30 - 下午工作
  work_progress: 50→95
  energy: 70→35

17:30 - 快下班
  needs: {hunger: 45, energy: 35, social: 80, work: 95}
  决策冲突:
    - 工作还差5%: 效用+30
    - 很累了: 效用-40
    - 想回家: 效用+50
  决策: 明天再做, 下班回家

晚上:
  - 回家吃饭: hunger→90
  - 看剧休息: energy→60, social→75 (降低,没社交)
  - 睡觉: energy→100

循环往复...
```

#### 场景2: 紧急任务的冲突处理
```
16:00 - Jack正在编程
  needs: {hunger: 60, energy: 50, social: 30, work: 60}

突发事件: 线上bug,需要紧急修复
  工作压力: +100
  截止时间: 2小时内

重新计算效用:
[立即修复bug]
  - 避免严重后果: +200
  - 老板好感: +20
  - 时间成本: 2小时
  - 能量消耗: -30 (high intensity)
  - 效用: 190

[拒绝/找人帮忙]
  - 避免过劳: +30
  - 老板不满: -50
  - 效用: -20

决策: 立即修复 (效用高)

行动序列:
  1. 先喝咖啡 (energy: 50→65)
  2. 通知其他人勿打扰
  3. 全力修复bug
  4. 能量不足: 再喝咖啡
  5. 18:00 修复完成

结果:
  work_progress: 100 ✓
  energy: 20 (exhausted)
  hunger: 40 (forgot to eat)
  social: 10 (isolated)

后续行为:
  - 立即去吃饭 (hunger优先)
  - 早点回家休息 (energy critical)
  - 明天可能找人吐槽 (social需求)
```

---

## 🏗️ 技术架构

### 文件结构
```
script/
└── ai_autonomy/
    ├── AIAutonomySystem.gd      # 核心调度器 (Autoload)
    ├── NeedSystem.gd             # 需求管理
    ├── UtilityAI.gd              # 效用计算
    ├── GoalPlanner.gd            # 目标规划 (GOAP)
    ├── ActionLibrary.gd          # 行动库
    └── EnvironmentPerception.gd  # 环境感知
```

### 数据结构

```gdscript
class CharacterNeeds:
    var hunger: float = 100.0
    var energy: float = 100.0
    var social: float = 50.0
    var work_progress: float = 0.0

    # 衰减速率 (可根据性格调整)
    var hunger_decay_rate: float = 2.0
    var energy_decay_rate: float = 3.0
    var social_decay_rate: float = 1.0

class Action:
    var action_id: String
    var name: String
    var duration: float              # 持续时间 (秒)
    var need_changes: Dictionary     # {need_type: delta}
    var preconditions: Array[Callable]
    var execute: Callable
    var interrupt_priority: int = 0

class Goal:
    var goal_id: String
    var type: int
    var priority: int
    var target: Variant
    var action_sequence: Array[Action]
    var current_action_index: int = 0
    var is_complete: bool = false
```

---

## 💻 完整代码实现

### AIAutonomySystem.gd (核心调度器)
```gdscript
# script/ai_autonomy/AIAutonomySystem.gd
extends Node

# 所有角色的需求状态
var character_needs: Dictionary = {}  # {char_name: CharacterNeeds}

# 所有角色的当前目标
var character_goals: Dictionary = {}  # {char_name: Goal}

# 决策间隔 (秒)
var decision_interval: float = 5.0

# 组件
var need_system: NeedSystem
var utility_ai: UtilityAI
var goal_planner: GoalPlanner
var action_library: ActionLibrary

signal character_action_changed(char_name: String, action: Action)
signal character_goal_completed(char_name: String, goal: Goal)

func _ready():
    # 初始化子系统
    need_system = NeedSystem.new()
    add_child(need_system)

    utility_ai = UtilityAI.new()
    add_child(utility_ai)

    goal_planner = GoalPlanner.new()
    add_child(goal_planner)

    action_library = ActionLibrary.new()
    add_child(action_library)

    # 初始化所有角色的需求
    _initialize_character_needs()

    # 启动决策循环
    var decision_timer = Timer.new()
    decision_timer.wait_time = decision_interval
    decision_timer.timeout.connect(_decision_loop)
    decision_timer.autostart = true
    add_child(decision_timer)

    # 启动需求衰减
    need_system.start_decay()

func _initialize_character_needs():
    var characters = CharacterPersonality.PERSONALITY_CONFIG.keys()
    for char_name in characters:
        var needs = CharacterNeeds.new()

        # 根据性格调整衰减速率
        var personality = CharacterPersonality.get_personality(char_name)
        needs.adjust_for_personality(personality)

        character_needs[char_name] = needs

        print("[AIAutonomy] 初始化角色需求: %s" % char_name)

func _decision_loop():
    # 每个角色独立进行决策
    for char_name in character_needs.keys():
        _make_decision_for_character(char_name)

func _make_decision_for_character(char_name: String):
    var needs = character_needs[char_name]
    var current_goal = character_goals.get(char_name)

    # 如果有当前目标且未完成,继续执行
    if current_goal and not current_goal.is_complete:
        if _should_interrupt_goal(current_goal, needs):
            print("[AIAutonomy] %s: 目标被中断" % char_name)
            current_goal = null
        else:
            _continue_goal(char_name, current_goal)
            return

    # 生成候选行动
    var available_actions = action_library.get_available_actions(char_name, needs)

    if available_actions.is_empty():
        return

    # 使用效用AI选择最佳行动
    var best_action = utility_ai.select_best_action(available_actions, needs, char_name)

    if best_action:
        # 创建新目标
        var new_goal = Goal.new()
        new_goal.goal_id = _generate_goal_id()
        new_goal.type = Goal.GoalType.SATISFY_NEED
        new_goal.action_sequence = [best_action]

        character_goals[char_name] = new_goal

        # 执行行动
        _execute_action(char_name, best_action)

func _should_interrupt_goal(goal: Goal, needs: CharacterNeeds) -> bool:
    # 检查是否有紧急需求需要打断当前目标
    if not goal.is_interruptible:
        return false

    # 饥饿度过低
    if needs.hunger < 15:
        return true

    # 能量严重不足
    if needs.energy < 10:
        return true

    return false

func _continue_goal(char_name: String, goal: Goal):
    # 继续执行目标中的下一个行动
    if goal.current_action_index < goal.action_sequence.size():
        var action = goal.action_sequence[goal.current_action_index]
        _execute_action(char_name, action)
    else:
        goal.is_complete = true
        character_goal_completed.emit(char_name, goal)

func _execute_action(char_name: String, action: Action):
    print("[AIAutonomy] %s: 执行 %s" % [char_name, action.name])

    # 获取角色节点
    var character = _get_character_node(char_name)
    if not character:
        return

    # 执行行动的回调
    action.execute.call(character)

    # 发送信号
    character_action_changed.emit(char_name, action)

    # 等待行动完成后应用需求变化
    await get_tree().create_timer(action.duration).timeout
    _apply_action_effects(char_name, action)

func _apply_action_effects(char_name: String, action: Action):
    var needs = character_needs[char_name]

    for need_type in action.need_changes:
        var change = action.need_changes[need_type]

        match need_type:
            "hunger":
                needs.hunger = clamp(needs.hunger + change, 0, 100)
            "energy":
                needs.energy = clamp(needs.energy + change, 0, 100)
            "social":
                needs.social = clamp(needs.social + change, 0, 100)
            "work":
                needs.work_progress = clamp(needs.work_progress + change, 0, 100)

    print("[AIAutonomy] %s: 需求变化 - 饥饿:%d 能量:%d 社交:%d" %
        [char_name, needs.hunger, needs.energy, needs.social])

func _get_character_node(char_name: String) -> Node:
    var chars = get_tree().get_nodes_in_group("controllable_characters")
    for char in chars:
        if char.name == char_name:
            return char
    return null

func _generate_goal_id() -> String:
    return "goal_" + str(Time.get_unix_time_from_system())

# 调试接口
func get_character_status(char_name: String) -> Dictionary:
    var needs = character_needs.get(char_name)
    if not needs:
        return {}

    return {
        "hunger": needs.hunger,
        "energy": needs.energy,
        "social": needs.social,
        "work": needs.work_progress,
        "current_goal": character_goals.get(char_name)
    }
```

### NeedSystem.gd
```gdscript
# script/ai_autonomy/NeedSystem.gd
class_name NeedSystem
extends Node

var decay_timer: Timer

func start_decay():
    decay_timer = Timer.new()
    decay_timer.wait_time = 60.0  # 每分钟衰减一次
    decay_timer.timeout.connect(_apply_decay)
    decay_timer.autostart = true
    add_child(decay_timer)

func _apply_decay():
    var autonomy = get_parent() as AIAutonomySystem
    if not autonomy:
        return

    for char_name in autonomy.character_needs.keys():
        var needs = autonomy.character_needs[char_name]

        # 应用衰减
        needs.hunger -= needs.hunger_decay_rate / 60.0  # 每分钟
        needs.energy -= needs.energy_decay_rate / 60.0
        needs.social -= needs.social_decay_rate / 60.0

        # 限制范围
        needs.hunger = clamp(needs.hunger, 0, 100)
        needs.energy = clamp(needs.energy, 0, 100)
        needs.social = clamp(needs.social, 0, 100)

class CharacterNeeds:
    var hunger: float = 100.0
    var energy: float = 100.0
    var social: float = 50.0
    var work_progress: float = 0.0

    var hunger_decay_rate: float = 2.0
    var energy_decay_rate: float = 3.0
    var social_decay_rate: float = 1.0

    func adjust_for_personality(personality: Dictionary):
        # 外向角色社交衰减快
        if "personality" in personality:
            if "外向" in personality.personality or "社交" in personality.personality:
                social_decay_rate = 2.0
            else:
                social_decay_rate = 0.5
```

### UtilityAI.gd
```gdscript
# script/ai_autonomy/UtilityAI.gd
class_name UtilityAI
extends Node

func select_best_action(actions: Array, needs: CharacterNeeds, char_name: String) -> Action:
    var best_action = null
    var best_utility = -INF

    for action in actions:
        var utility = calculate_utility(action, needs, char_name)

        if utility > best_utility:
            best_utility = utility
            best_action = action

    if best_action:
        print("[UtilityAI] %s: 最佳行动 %s (效用:%.2f)" %
            [char_name, best_action.name, best_utility])

    return best_action

func calculate_utility(action: Action, needs: CharacterNeeds, char_name: String) -> float:
    var utility = 0.0

    # 计算每个需求的紧迫性
    var hunger_urgency = _calculate_urgency(needs.hunger, true)  # true = lower is more urgent
    var energy_urgency = _calculate_urgency(needs.energy, true)
    var social_urgency = _calculate_urgency(needs.social, true)
    var work_urgency = _calculate_urgency(needs.work_progress, false)  # higher is less urgent

    # 根据行动对需求的满足计算效用
    if action.need_changes.has("hunger"):
        utility += action.need_changes.hunger * hunger_urgency

    if action.need_changes.has("energy"):
        utility += action.need_changes.energy * energy_urgency

    if action.need_changes.has("social"):
        utility += action.need_changes.social * social_urgency

    if action.need_changes.has("work"):
        utility += action.need_changes.work * work_urgency

    # 时间成本
    var time_cost = action.duration / 60.0  # 转换为分钟
    utility -= time_cost * 2  # 时间越长惩罚越大

    # 性格修正
    utility *= _get_personality_modifier(action, char_name)

    return utility

func _calculate_urgency(value: float, lower_is_urgent: bool) -> float:
    # 将需求值转换为紧迫性 (0-1)
    if lower_is_urgent:
        # 值越低越紧急 (如饥饿度)
        return (100 - value) / 100.0
    else:
        # 值越高越不紧急 (如工作进度)
        return value / 100.0

func _get_personality_modifier(action: Action, char_name: String) -> float:
    var personality = CharacterPersonality.get_personality(char_name)
    var modifier = 1.0

    # 根据行动类型和性格调整
    if action.action_id.begins_with("social_"):
        # 社交行动
        if "内向" in personality.personality:
            modifier *= 0.7  # 内向角色不太喜欢社交
        elif "外向" in personality.personality:
            modifier *= 1.3

    elif action.action_id.begins_with("work_"):
        # 工作行动
        if "工作狂" in personality.personality:
            modifier *= 1.5

    return modifier
```

### ActionLibrary.gd
```gdscript
# script/ai_autonomy/ActionLibrary.gd
class_name ActionLibrary
extends Node

var actions: Dictionary = {}

func _ready():
    _define_actions()

func _define_actions():
    # 进食行动
    actions["eat_lunch"] = Action.new()
    actions["eat_lunch"].action_id = "eat_lunch"
    actions["eat_lunch"].name = "吃午餐"
    actions["eat_lunch"].duration = 1800  # 30分钟
    actions["eat_lunch"].need_changes = {
        "hunger": 40,
        "social": 10  # 可能遇到同事
    }
    actions["eat_lunch"].preconditions = [
        func(char, time): return time >= 11.5 and time <= 13.5  # 11:30-13:30
    ]
    actions["eat_lunch"].execute = func(character):
        # 移动到食堂
        var cafeteria_pos = Vector2(300, 400)  # 示例位置
        character.move_to(cafeteria_pos)

        # 播放吃饭动画
        await get_tree().create_timer(3.0).timeout
        character.play_animation("eating")

    # 休息行动
    actions["rest"] = Action.new()
    actions["rest"].action_id = "rest"
    actions["rest"].name = "休息"
    actions["rest"].duration = 1800  # 30分钟
    actions["rest"].need_changes = {
        "energy": 30
    }
    actions["rest"].execute = func(character):
        # 移动到休息区
        var rest_area = Vector2(500, 300)
        character.move_to(rest_area)
        character.play_animation("resting")

    # 社交行动
    actions["chat_random"] = Action.new()
    actions["chat_random"].action_id = "social_chat"
    actions["chat_random"].name = "找人聊天"
    actions["chat_random"].duration = 900  # 15分钟
    actions["chat_random"].need_changes = {
        "social": 25
    }
    actions["chat_random"].execute = func(character):
        # 找附近的角色
        var nearby = CharacterManager.get_nearby_character(character)
        if nearby:
            DialogManager._try_start_conversation()

    # 工作行动
    actions["work_task"] = Action.new()
    actions["work_task"].action_id = "work_task"
    actions["work_task"].name = "工作"
    actions["work_task"].duration = 3600  # 1小时
    actions["work_task"].need_changes = {
        "work": 20,
        "energy": -15
    }
    actions["work_task"].preconditions = [
        func(char, needs): return needs.energy > 20
    ]
    actions["work_task"].execute = func(character):
        # 找工位坐下
        var desk_pos = character.get_meta("desk_position", Vector2.ZERO)
        if desk_pos != Vector2.ZERO:
            character.move_to(desk_pos)
            character.play_animation("typing")

func get_available_actions(char_name: String, needs: CharacterNeeds) -> Array:
    var available = []
    var current_time = _get_game_time_hours()

    for action in actions.values():
        # 检查前置条件
        var can_do = true
        for condition in action.preconditions:
            if not condition.call(char_name, current_time, needs):
                can_do = false
                break

        if can_do:
            available.append(action)

    return available

func _get_game_time_hours() -> float:
    # 假设有时间系统
    if has_node("/root/TimeSystem"):
        return get_node("/root/TimeSystem").current_time
    return 12.0  # 默认中午

class Action:
    var action_id: String
    var name: String
    var duration: float = 0.0
    var need_changes: Dictionary = {}
    var preconditions: Array[Callable] = []
    var execute: Callable
```

---

## 🔗 集成指南

### 步骤1: 添加Autoload
```ini
[autoload]
AIAutonomySystem="*res://script/ai_autonomy/AIAutonomySystem.gd"
```

### 步骤2: 修改CharacterController
```gdscript
# CharacterController.gd
func _ready():
    # ... 原有代码 ...

    # 连接自主系统
    AIAutonomySystem.character_action_changed.connect(_on_ai_action_changed)

func _on_ai_action_changed(char_name: String, action):
    if char_name == self.name:
        # 执行AI决定的行动
        print("[Character] %s: AI决定 %s" % [name, action.name])
```

### 步骤3: 添加调试UI
```gdscript
# DebugUI.gd
func show_character_needs():
    for char_name in CharacterPersonality.PERSONALITY_CONFIG.keys():
        var status = AIAutonomySystem.get_character_status(char_name)
        print("%s: 饥饿:%d 能量:%d 社交:%d" %
            [char_name, status.hunger, status.energy, status.social])
```

---

**文档版本**: 1.0
**最后更新**: 2025-12-27
**预计完成时间**: 40小时
