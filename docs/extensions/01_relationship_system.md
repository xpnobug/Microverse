# 情感关系网络系统

## 📋 文档信息
- **扩展名称**: 情感关系网络系统 (Relationship Network System)
- **开发难度**: ⭐⭐⭐ (中等)
- **预计工作量**: 20-30小时
- **依赖系统**: MemoryManager, CharacterManager, DialogManager
- **优先级**: 🔥 高优先级

---

## 🎯 概述

### 核心概念
为Microverse中的AI角色添加动态的人际关系系统，角色之间会建立、维护和发展各种关系类型（朋友、恋人、竞争对手等）。关系会影响对话内容、行为决策和任务协作。

### 关键特性
- ✅ 7种关系类型 (陌生人→熟人→朋友→密友→恋人 / 竞争对手→敌人)
- ✅ 双维度评分系统 (好感度 + 信任度)
- ✅ 关系自动升级/降级机制
- ✅ 共享记忆系统
- ✅ 关系影响对话生成
- ✅ 可视化关系网络图

### 游戏性提升
- **对话深度**: 关系好的角色对话更亲密，关系差的角色互相嘲讽
- **协作效率**: 好友一起完成任务效率+30%，敌人效率-20%
- **剧情触发**: 恋爱关系解锁特殊剧情，竞争关系触发对抗事件
- **社交策略**: 玩家需要平衡角色关系，避免派系对立

---

## 🎮 玩法设计

### 关系类型详解

#### 1. STRANGER (陌生人)
```yaml
好感度范围: 0-20
特征:
  - 对话简短客套
  - 拒绝私密话题
  - 不愿协作
互动限制:
  - 无法邀请单独聚会
  - 无法查看详细信息
  - 无法借钱
```

#### 2. ACQUAINTANCE (熟人)
```yaml
好感度范围: 21-40
特征:
  - 正常职场交流
  - 偶尔闲聊
  - 普通协作
解锁功能:
  - 可邀请团队活动
  - 可查看基本兴趣
```

#### 3. FRIEND (朋友)
```yaml
好感度范围: 41-60
特征:
  - 主动打招呼
  - 分享工作吐槽
  - 愿意帮小忙
解锁功能:
  - 可邀请私人聚会
  - 可查看详细资料
  - 协作效率+15%
特殊对话:
  - "最近工作太累了..."
  - "你觉得老板怎么样?"
```

#### 4. CLOSE_FRIEND (密友)
```yaml
好感度范围: 61-80
信任度要求: >= 60
特征:
  - 分享私人秘密
  - 主动关心你
  - 无条件帮助
解锁功能:
  - 解锁"倾诉"对话
  - 可借钱(最多5000)
  - 协作效率+30%
  - 会为你说好话
特殊事件:
  - 生日会主动送礼物
  - 被批评时安慰你
```

#### 5. ROMANTIC (恋人)
```yaml
好感度范围: 81-100
信任度要求: >= 80
特殊条件: 性格兼容度 >= 70
特征:
  - 甜蜜对话
  - 独占欲(看到你和其他人聊天会吃醋)
  - 经常赠送礼物
解锁功能:
  - 解锁恋爱剧情线
  - 专属约会场景
  - 情侣合照功能
  - 共享金钱
特殊对话:
  - "下班一起吃饭吧 💕"
  - "看到你和Alice聊得那么开心..."
  - "周末想去公园走走"
```

#### 6. RIVAL (竞争对手)
```yaml
好感度范围: 21-40
信任度: < 30
特征:
  - 暗中较劲
  - 抢夺任务
  - 冷嘲热讽
影响:
  - 任务竞争+50%概率
  - 会在老板面前说坏话
  - 拒绝协作
特殊对话:
  - "你的方案也就那样吧"
  - "这次任务我肯定比你快"
```

#### 7. ENEMY (敌人)
```yaml
好感度范围: 0-20
信任度: < 20
触发条件: 严重冲突事件
特征:
  - 拒绝对话
  - 主动破坏
  - 传播谣言
影响:
  - 见面触发负面情绪
  - 团队士气-10
  - 可能导致一方离职
特殊事件:
  - "我不想和他说话"
  - 拒绝参加同一会议
```

### 关系变化机制

#### 好感度影响因素
```gdscript
# 正面影响
+5  : 普通对话
+10 : 赞美/帮助
+15 : 共同完成任务
+20 : 送礼物
+30 : 紧急时刻救场
+50 : 恋爱告白成功

# 负面影响
-3  : 长时间不互动 (每天)
-5  : 拒绝帮助请求
-10 : 批评/嘲讽
-15 : 背叛承诺
-20 : 抢夺功劳
-30 : 当众羞辱
-50 : 严重背叛
```

#### 信任度影响因素
```gdscript
# 建立信任 (慢)
+2  : 每次守信
+5  : 保守秘密
+10 : 共同经历困难
+15 : 为对方冒险

# 失去信任 (快)
-10 : 一次失信
-20 : 泄露秘密
-30 : 背后捅刀
-50 : 严重欺骗 (几乎无法恢复)
```

### 游戏场景示例

#### 场景1: 从陌生人到朋友
```
第1天: Alice和Grace初次见面
  Alice: "你好，我是新来的设计师。"
  Grace: "欢迎加入，我是HR。" (好感度: 10)

第3天: 午餐时偶遇
  Alice: "一起吃午餐吗?"
  Grace: "好啊。" (好感度: 15)
  [共享记忆: 一起吃过午餐]

第7天: Alice帮Grace修电脑
  Grace: "太感谢了!" (好感度: 25 → 熟人)

第15天: 共同完成招聘任务
  [好感度: 40 → 朋友]
  Grace: "和你合作真愉快!"
  [解锁: 可以聊私人话题]

第30天: Grace向Alice倾诉感情问题
  Grace: "我最近有点烦恼..."
  Alice: [安慰选项]
  [好感度: 65, 信任度: 60 → 密友]
```

#### 场景2: 办公室恋情
```
前提: Alice (好感度75, 信任80) 和 Jack

触发条件:
  - 两人经常一起加班 (共享记忆 > 20条)
  - 性格测试显示兼容度 78%
  - 至少一方单身

第45天晚上 22:00, 办公室只剩两人:
  Jack: "Alice... 我有话想对你说。"
  Alice: "嗯?"
  Jack: "我觉得你很特别，不知道你愿不愿意..."

  [玩家选择 / AI自主决策]
  选项A: "我也喜欢你" → 关系变更为 ROMANTIC
  选项B: "我们还是做朋友吧" → 好感度-20, 触发尴尬期

成功后:
  - 解锁情侣专属对话
  - 其他角色gossip: "他们俩在一起了!"
  - Stephen可能警告: "办公室恋情要低调"
```

#### 场景3: 竞争对手升级为敌人
```
Monica (产品) vs Alice (设计):

起因: 需求频繁变更
  Monica: "这个设计要改成蓝色。"
  Alice: [第5次修改，情绪: 愤怒]
  Alice: "你到底想要什么?" (好感度: 45 → 35)

冲突升级:
  Monica在会议上批评Alice的设计
  Alice: [公开反驳]
  [好感度: 35 → 25, 关系变更为 RIVAL]

敌意爆发:
  Alice截止日前熬夜改设计
  Monica临时又加新需求
  Alice: "我不干了!" [当众吵架]
  [好感度: 25 → 10, 关系变更为 ENEMY]

后续影响:
  - 两人拒绝共同参与项目
  - 团队氛围变差 (全员士气-5)
  - 可能触发HR调解事件
```

---

## 🏗️ 技术架构

### 文件结构
```
script/
└── relationship/
    ├── RelationshipSystem.gd        # 核心管理器 (Autoload)
    ├── Relationship.gd              # 单个关系数据类
    ├── RelationshipEvents.gd        # 关系事件系统
    ├── RelationshipUI.gd            # 关系UI显示
    └── RelationshipVisualizer.gd    # 关系网络图

scene/
└── ui/
    └── RelationshipPanel.tscn       # 关系面板UI
```

### 数据结构

#### Relationship类
```gdscript
class_name Relationship

enum RelationType {
    STRANGER,      # 0-20
    ACQUAINTANCE,  # 21-40
    FRIEND,        # 41-60
    CLOSE_FRIEND,  # 61-80
    ROMANTIC,      # 81-100 (需要信任度>=80)
    RIVAL,         # 21-40 (信任度<30)
    ENEMY          # 0-20 (信任度<20)
}

var char1_name: String
var char2_name: String
var relation_type: RelationType = RelationType.STRANGER
var affection: int = 10          # 好感度 0-100
var trust: int = 50              # 信任度 0-100
var compatibility: int = 50      # 性格兼容度 (固定值)
var last_interaction_time: float = 0.0
var interaction_count: int = 0
var shared_memories: Array[String] = []
var relationship_history: Array[Dictionary] = []

# 关系状态标记
var is_romantic_rejected: bool = false  # 是否曾被拒绝
var jealousy_level: int = 0              # 吃醋程度 (恋人专属)
var conflict_count: int = 0              # 冲突次数
```

### 核心算法

#### 关系类型自动判定
```gdscript
func determine_relation_type() -> RelationType:
    # 优先判定负面关系
    if affection <= 20 and trust < 20:
        return RelationType.ENEMY
    elif affection >= 21 and affection <= 40 and trust < 30:
        return RelationType.RIVAL

    # 判定正面关系
    if affection >= 81 and trust >= 80 and compatibility >= 70:
        return RelationType.ROMANTIC
    elif affection >= 61 and trust >= 60:
        return RelationType.CLOSE_FRIEND
    elif affection >= 41:
        return RelationType.FRIEND
    elif affection >= 21:
        return RelationType.ACQUAINTANCE
    else:
        return RelationType.STRANGER
```

#### 性格兼容度计算
```gdscript
func calculate_compatibility(char1: String, char2: String) -> int:
    var p1 = CharacterPersonality.get_personality(char1)
    var p2 = CharacterPersonality.get_personality(char2)

    var score = 50  # 基础分

    # MBTI兼容性 (如果有的话)
    if p1.has("mbti") and p2.has("mbti"):
        score += get_mbti_compatibility(p1.mbti, p2.mbti)

    # 兴趣爱好重叠度
    var common_interests = get_common_interests(p1, p2)
    score += common_interests * 5

    # 性格特质冲突 (比如perfectionist vs procrastinator)
    if has_conflicting_traits(p1, p2):
        score -= 20

    return clamp(score, 0, 100)

# MBTI兼容性表
const MBTI_COMPATIBILITY = {
    "INTJ": {"ENFP": 30, "ENTP": 25, "INTJ": 20, "INFJ": 15},
    "ENFP": {"INTJ": 30, "INFJ": 25, "ENFP": 20},
    # ... 完整表格
}
```

---

## 💻 完整代码实现

### RelationshipSystem.gd (核心管理器)
```gdscript
# script/relationship/RelationshipSystem.gd
extends Node

# 单例
static var instance: RelationshipSystem

# 所有关系的字典 {"Alice_Bob": Relationship, ...}
var relationships: Dictionary = {}

# 信号
signal relationship_changed(char1: String, char2: String, old_type: int, new_type: int)
signal affection_changed(char1: String, char2: String, delta: int)
signal special_event_triggered(event_type: String, participants: Array)

func _ready():
    instance = self
    add_to_group("relationship_system")

    # 初始化所有角色对的关系
    _initialize_relationships()

    # 启动每日衰减定时器
    var decay_timer = Timer.new()
    decay_timer.wait_time = 86400.0  # 24小时 (游戏内时间可调整)
    decay_timer.timeout.connect(_apply_daily_decay)
    decay_timer.autostart = true
    add_child(decay_timer)

func _initialize_relationships():
    var characters = CharacterPersonality.PERSONALITY_CONFIG.keys()

    for i in range(characters.size()):
        for j in range(i + 1, characters.size()):
            var char1 = characters[i]
            var char2 = characters[j]
            var rel = Relationship.new(char1, char2)

            # 计算性格兼容度
            rel.compatibility = _calculate_compatibility(char1, char2)

            # 根据职位设置初始好感度
            rel.affection = _get_initial_affection(char1, char2)

            relationships[_get_key(char1, char2)] = rel

    print("[RelationshipSystem] 初始化了 %d 对关系" % relationships.size())

func get_relationship(char1: String, char2: String) -> Relationship:
    var key = _get_key(char1, char2)
    return relationships.get(key)

func update_affection(char1: String, char2: String, delta: int, reason: String = ""):
    var rel = get_relationship(char1, char2)
    if not rel:
        return

    var old_affection = rel.affection
    var old_type = rel.relation_type

    rel.affection = clamp(rel.affection + delta, 0, 100)

    # 记录历史
    rel.relationship_history.append({
        "time": Time.get_unix_time_from_system(),
        "event": "affection_change",
        "delta": delta,
        "reason": reason,
        "new_affection": rel.affection
    })

    # 更新关系类型
    var new_type = rel.determine_relation_type()
    if new_type != old_type:
        rel.relation_type = new_type
        relationship_changed.emit(char1, char2, old_type, new_type)
        _handle_relationship_type_change(rel, old_type, new_type)

    # 发送信号
    affection_changed.emit(char1, char2, delta)

    print("[RelationshipSystem] %s 对 %s 的好感度 %+d (%s): %d → %d" %
        [char1, char2, delta, reason, old_affection, rel.affection])

func update_trust(char1: String, char2: String, delta: int, reason: String = ""):
    var rel = get_relationship(char1, char2)
    if not rel:
        return

    var old_trust = rel.trust
    var old_type = rel.relation_type

    rel.trust = clamp(rel.trust + delta, 0, 100)

    # 记录历史
    rel.relationship_history.append({
        "time": Time.get_unix_time_from_system(),
        "event": "trust_change",
        "delta": delta,
        "reason": reason,
        "new_trust": rel.trust
    })

    # 更新关系类型 (信任度也影响关系判定)
    var new_type = rel.determine_relation_type()
    if new_type != old_type:
        rel.relation_type = new_type
        relationship_changed.emit(char1, char2, old_type, new_type)
        _handle_relationship_type_change(rel, old_type, new_type)

    print("[RelationshipSystem] %s 对 %s 的信任度 %+d (%s): %d → %d" %
        [char1, char2, delta, reason, old_trust, rel.trust])

func add_shared_memory(char1: String, char2: String, memory: String):
    var rel = get_relationship(char1, char2)
    if not rel:
        return

    rel.shared_memories.append(memory)
    rel.interaction_count += 1
    rel.last_interaction_time = Time.get_unix_time_from_system()

    # 共享记忆过多会增加好感
    if rel.shared_memories.size() % 10 == 0:
        update_affection(char1, char2, 5, "共同经历增多")

func record_interaction(char1: String, char2: String, interaction_type: String):
    var rel = get_relationship(char1, char2)
    if not rel:
        return

    rel.interaction_count += 1
    rel.last_interaction_time = Time.get_unix_time_from_system()

    # 根据互动类型调整好感度
    match interaction_type:
        "conversation":
            update_affection(char1, char2, 3, "愉快对话")
        "cooperation":
            update_affection(char1, char2, 10, "协作完成任务")
            update_trust(char1, char2, 5, "可靠的队友")
        "conflict":
            update_affection(char1, char2, -10, "发生冲突")
            rel.conflict_count += 1
        "help":
            update_affection(char1, char2, 15, "提供帮助")
            update_trust(char1, char2, 8, "关键时刻帮助")
        "betrayal":
            update_affection(char1, char2, -30, "背叛")
            update_trust(char1, char2, -50, "严重背叛")

func _apply_daily_decay():
    # 每天自动衰减不互动的关系
    var current_time = Time.get_unix_time_from_system()
    var one_day = 86400.0

    for rel in relationships.values():
        var time_since_interaction = current_time - rel.last_interaction_time

        if time_since_interaction > one_day:
            var days_passed = int(time_since_interaction / one_day)
            var decay = min(days_passed, 5)  # 最多-5/天

            update_affection(rel.char1_name, rel.char2_name, -decay, "长时间未互动")

func _handle_relationship_type_change(rel: Relationship, old_type: int, new_type: int):
    # 关系升级/降级触发特殊事件
    var char1 = rel.char1_name
    var char2 = rel.char2_name

    match new_type:
        Relationship.RelationType.FRIEND:
            if old_type == Relationship.RelationType.ACQUAINTANCE:
                print("[RelationshipSystem] %s 和 %s 成为了朋友!" % [char1, char2])
                _trigger_friendship_event(char1, char2)

        Relationship.RelationType.CLOSE_FRIEND:
            print("[RelationshipSystem] %s 和 %s 成为了密友!" % [char1, char2])
            special_event_triggered.emit("close_friendship", [char1, char2])

        Relationship.RelationType.ROMANTIC:
            print("[RelationshipSystem] 💕 %s 和 %s 开始恋爱了!" % [char1, char2])
            _trigger_romance_event(char1, char2)
            special_event_triggered.emit("romance_started", [char1, char2])

        Relationship.RelationType.RIVAL:
            print("[RelationshipSystem] ⚔️ %s 和 %s 成为了竞争对手!" % [char1, char2])
            special_event_triggered.emit("rivalry_started", [char1, char2])

        Relationship.RelationType.ENEMY:
            print("[RelationshipSystem] 💢 %s 和 %s 成为了敌人!" % [char1, char2])
            _trigger_enemy_event(char1, char2)
            special_event_triggered.emit("hostility", [char1, char2])

func _trigger_friendship_event(char1: String, char2: String):
    # 解锁好友对话
    DialogManager.unlock_dialogue_type(char1, char2, "friendship")

    # 添加记忆
    MemoryManager.add_memory(
        _get_character_node(char1),
        "我和%s成为了朋友" % char2,
        MemoryManager.MemoryType.INTERACTION,
        MemoryManager.MemoryImportance.HIGH
    )

func _trigger_romance_event(char1: String, char2: String):
    # 解锁恋爱剧情
    DialogManager.unlock_dialogue_type(char1, char2, "romance")

    # 触发告白场景
    EventSystem.queue_event("romance_confession", {
        "char1": char1,
        "char2": char2
    })

    # 其他角色gossi p
    GossipSystem.spread_gossip("%s和%s在一起了!" % [char1, char2], char1)

func _trigger_enemy_event(char1: String, char2: String):
    # 降低团队士气
    var all_chars = _get_all_characters()
    for char in all_chars:
        char.morale -= 5

    # 可能触发离职
    if randf() < 0.3:
        EventSystem.queue_event("resignation_threat", {
            "character": [char1, char2].pick_random()
        })

func _get_initial_affection(char1: String, char2: String) -> int:
    # 根据职位关系设置初始好感度
    var p1 = CharacterPersonality.PERSONALITY_CONFIG[char1]
    var p2 = CharacterPersonality.PERSONALITY_CONFIG[char2]

    # 老板和秘书
    if (char1 == "Stephen" and char2 == "Tom") or (char1 == "Tom" and char2 == "Stephen"):
        return 60  # 较高初始好感

    # 同部门
    if _is_same_department(p1.position, p2.position):
        return 35

    # 默认
    return 20

func _calculate_compatibility(char1: String, char2: String) -> int:
    # 简化版兼容度计算
    var p1 = CharacterPersonality.PERSONALITY_CONFIG[char1]
    var p2 = CharacterPersonality.PERSONALITY_CONFIG[char2]

    var score = 50

    # 这里可以添加复杂的兼容度算法
    # 基于性格描述、说话风格等

    return clamp(score, 0, 100)

func _get_key(char1: String, char2: String) -> String:
    # 确保key的一致性 (Alice_Bob == Bob_Alice)
    if char1 < char2:
        return char1 + "_" + char2
    else:
        return char2 + "_" + char1

func _get_character_node(char_name: String) -> Node:
    var chars = get_tree().get_nodes_in_group("controllable_characters")
    for char in chars:
        if char.name == char_name:
            return char
    return null

func _get_all_characters() -> Array:
    return get_tree().get_nodes_in_group("controllable_characters")

func _is_same_department(pos1: String, pos2: String) -> bool:
    var tech_positions = ["前端工程师", "后端开发工程师", "测试工程师"]
    return pos1 in tech_positions and pos2 in tech_positions

# 保存/加载系统
func save_relationships() -> Dictionary:
    var data = {}
    for key in relationships.keys():
        data[key] = relationships[key].to_dict()
    return data

func load_relationships(data: Dictionary):
    relationships.clear()
    for key in data.keys():
        var rel = Relationship.new("", "")
        rel.from_dict(data[key])
        relationships[key] = rel
```

### Relationship.gd (关系数据类)
```gdscript
# script/relationship/Relationship.gd
class_name Relationship

enum RelationType {
    STRANGER,
    ACQUAINTANCE,
    FRIEND,
    CLOSE_FRIEND,
    ROMANTIC,
    RIVAL,
    ENEMY
}

var char1_name: String
var char2_name: String
var relation_type: RelationType = RelationType.STRANGER
var affection: int = 10
var trust: int = 50
var compatibility: int = 50
var last_interaction_time: float = 0.0
var interaction_count: int = 0
var shared_memories: Array[String] = []
var relationship_history: Array[Dictionary] = []

# 特殊状态
var is_romantic_rejected: bool = false
var jealousy_level: int = 0
var conflict_count: int = 0

func _init(char1: String = "", char2: String = ""):
    char1_name = char1
    char2_name = char2
    last_interaction_time = Time.get_unix_time_from_system()

func determine_relation_type() -> RelationType:
    # 负面关系优先
    if affection <= 20 and trust < 20:
        return RelationType.ENEMY
    elif affection >= 21 and affection <= 40 and trust < 30:
        return RelationType.RIVAL

    # 正面关系
    if affection >= 81 and trust >= 80 and compatibility >= 70 and not is_romantic_rejected:
        return RelationType.ROMANTIC
    elif affection >= 61 and trust >= 60:
        return RelationType.CLOSE_FRIEND
    elif affection >= 41:
        return RelationType.FRIEND
    elif affection >= 21:
        return RelationType.ACQUAINTANCE
    else:
        return RelationType.STRANGER

func get_relation_name() -> String:
    match relation_type:
        RelationType.STRANGER: return "陌生人"
        RelationType.ACQUAINTANCE: return "熟人"
        RelationType.FRIEND: return "朋友"
        RelationType.CLOSE_FRIEND: return "密友"
        RelationType.ROMANTIC: return "恋人"
        RelationType.RIVAL: return "竞争对手"
        RelationType.ENEMY: return "敌人"
        _: return "未知"

func get_relation_icon() -> String:
    match relation_type:
        RelationType.CLOSE_FRIEND: return "💙"
        RelationType.ROMANTIC: return "💖"
        RelationType.RIVAL: return "⚔️"
        RelationType.ENEMY: return "💢"
        _: return "👤"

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
        "shared_memories": shared_memories,
        "history": relationship_history,
        "romantic_rejected": is_romantic_rejected,
        "jealousy": jealousy_level,
        "conflicts": conflict_count
    }

func from_dict(data: Dictionary):
    char1_name = data.get("char1", "")
    char2_name = data.get("char2", "")
    relation_type = data.get("type", RelationType.STRANGER)
    affection = data.get("affection", 10)
    trust = data.get("trust", 50)
    compatibility = data.get("compatibility", 50)
    last_interaction_time = data.get("last_interaction", 0.0)
    interaction_count = data.get("interaction_count", 0)
    shared_memories = data.get("shared_memories", [])
    relationship_history = data.get("history", [])
    is_romantic_rejected = data.get("romantic_rejected", false)
    jealousy_level = data.get("jealousy", 0)
    conflict_count = data.get("conflicts", 0)
```

---

## 🔗 集成指南

### 步骤1: 添加Autoload
在 `project.godot` 中添加:
```ini
[autoload]
RelationshipSystem="*res://script/relationship/RelationshipSystem.gd"
```

### 步骤2: 集成到对话系统
修改 `DialogManager.gd`:
```gdscript
func build_dialog_prompt(speaker: String, listener: String, context: String) -> String:
    var prompt = context

    # 添加关系信息
    var rel = RelationshipSystem.get_relationship(speaker, listener)
    if rel:
        prompt += "\n\n【关系信息】"
        prompt += "\n关系类型: %s" % rel.get_relation_name()
        prompt += "\n好感度: %d/100" % rel.affection
        prompt += "\n信任度: %d/100" % rel.trust

        # 根据关系类型添加特殊指示
        match rel.relation_type:
            Relationship.RelationType.STRANGER:
                prompt += "\n[保持客套和距离感]"
            Relationship.RelationType.CLOSE_FRIEND:
                prompt += "\n[可以分享私密话题，语气亲密]"
            Relationship.RelationType.ROMANTIC:
                prompt += "\n[甜蜜的恋人对话，带有关心]"
            Relationship.RelationType.ENEMY:
                prompt += "\n[冷淡拒绝，不愿交流]"

        # 添加共享记忆
        if rel.shared_memories.size() > 0:
            prompt += "\n\n【共同回忆】"
            for mem in rel.shared_memories.slice(-3):  # 最近3条
                prompt += "\n- " + mem

    return prompt

# 对话结束后更新关系
func _on_conversation_ended(conversation_id: String):
    # ... 原有代码 ...

    # 更新关系
    RelationshipSystem.record_interaction(speaker_name, listener_name, "conversation")
    RelationshipSystem.add_shared_memory(speaker_name, listener_name,
        "在%s进行了对话" % Time.get_datetime_string_from_system())
```

### 步骤3: 集成到任务系统
```gdscript
# TaskSystem.gd
func calculate_cooperation_efficiency(participants: Array[String]) -> float:
    var base_efficiency = 1.0

    # 检查参与者之间的关系
    for i in range(participants.size()):
        for j in range(i + 1, participants.size()):
            var rel = RelationshipSystem.get_relationship(participants[i], participants[j])
            if rel:
                match rel.relation_type:
                    Relationship.RelationType.CLOSE_FRIEND:
                        base_efficiency *= 1.3  # +30%
                    Relationship.RelationType.FRIEND:
                        base_efficiency *= 1.15  # +15%
                    Relationship.RelationType.RIVAL:
                        base_efficiency *= 0.8  # -20%
                    Relationship.RelationType.ENEMY:
                        base_efficiency *= 0.5  # -50%

    return base_efficiency
```

---

## 🧪 测试方案

### 单元测试
```gdscript
# tests/test_relationship_system.gd
extends GdUnitTestSuite

func test_relationship_initialization():
    var rel = Relationship.new("Alice", "Bob")
    assert_int(rel.affection).is_equal(10)
    assert_int(rel.trust).is_equal(50)
    assert_int(rel.relation_type).is_equal(Relationship.RelationType.STRANGER)

func test_affection_increase():
    var system = RelationshipSystem.new()
    system._initialize_relationships()

    system.update_affection("Alice", "Bob", 50, "测试")
    var rel = system.get_relationship("Alice", "Bob")
    assert_int(rel.affection).is_greater_equal(60)
    assert_int(rel.relation_type).is_equal(Relationship.RelationType.CLOSE_FRIEND)

func test_romance_requirements():
    var rel = Relationship.new("Alice", "Jack")
    rel.affection = 85
    rel.trust = 85
    rel.compatibility = 75

    var type = rel.determine_relation_type()
    assert_int(type).is_equal(Relationship.RelationType.ROMANTIC)
```

### 游戏内测试场景
创建测试脚本:
```gdscript
# script/debug/RelationshipDebugger.gd
extends Node

func _ready():
    if OS.is_debug_build():
        _create_debug_ui()

func _create_debug_ui():
    # 创建调试面板
    var panel = PanelContainer.new()
    # ... UI代码 ...

    # 添加快捷键
    print("关系系统调试快捷键:")
    print("F5: 显示所有关系")
    print("F6: 模拟好感度+10")
    print("F7: 触发随机关系事件")

func _input(event):
    if not OS.is_debug_build():
        return

    if event.is_action_pressed("ui_focus_next"):  # F5
        _print_all_relationships()
    elif event.is_action_pressed("ui_select"):  # F6
        _test_affection_increase()

func _print_all_relationships():
    print("\n=== 当前所有关系 ===")
    for rel in RelationshipSystem.relationships.values():
        print("%s ↔ %s: %s (好感:%d, 信任:%d)" % [
            rel.char1_name, rel.char2_name, rel.get_relation_name(),
            rel.affection, rel.trust
        ])
```

---

## 🎨 UI实现

### 关系面板UI
```gdscript
# script/ui/RelationshipPanel.gd
extends Control

@onready var character_list = $VBox/CharacterList
@onready var relation_detail = $VBox/RelationDetail
@onready var network_graph = $VBox/NetworkGraph

var selected_character: String = ""

func _ready():
    _populate_character_list()
    RelationshipSystem.relationship_changed.connect(_on_relationship_changed)

func _populate_character_list():
    character_list.clear()
    for char_name in CharacterPersonality.PERSONALITY_CONFIG.keys():
        character_list.add_item(char_name)

func _on_character_selected(index: int):
    selected_character = character_list.get_item_text(index)
    _update_detail_view()

func _update_detail_view():
    relation_detail.clear()

    var all_chars = CharacterPersonality.PERSONALITY_CONFIG.keys()
    for other_char in all_chars:
        if other_char == selected_character:
            continue

        var rel = RelationshipSystem.get_relationship(selected_character, other_char)
        if rel:
            var text = "%s %s - 好感:%d 信任:%d" % [
                rel.get_relation_icon(),
                other_char,
                rel.affection,
                rel.trust
            ]
            relation_detail.add_item(text)
```

---

## 📈 扩展建议

### 未来改进方向
1. **关系事件系统**: 自动触发关系相关剧情
2. **情侣专属玩法**: 约会、送礼、纪念日
3. **派系系统联动**: 关系影响派系归属
4. **AI学习关系**: AI记住关系模式，形成偏好
5. **关系可视化增强**: 3D关系网络图

### 平衡性调整
- 好感度增长速度 (当前可能过快)
- 关系衰减速度 (避免太惩罚性)
- 恋爱触发门槛 (避免过于容易)

---

**文档版本**: 1.0
**最后更新**: 2025-12-27
**适用版本**: Microverse v1.0+
