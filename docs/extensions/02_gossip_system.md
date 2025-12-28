# 八卦传播系统

## 📋 文档信息
- **扩展名称**: 八卦传播系统 (Gossip Propagation System)
- **开发难度**: ⭐⭐ (简单-中等)
- **预计工作量**: 15-20小时
- **依赖系统**: RelationshipSystem, MemoryManager, DialogManager
- **优先级**: ⭐ 中等优先级

---

## 🎯 概述

### 核心概念
模拟办公室中的信息传播现象，角色之间会分享八卦、传播谣言。信息在传播过程中会逐渐失真，形成"传话游戏"效果。某些角色（如Lea前台）是八卦中心，信息传播速度更快。

### 关键特性
- ✅ 信息传播链追踪 (源头→传播路径→当前状态)
- ✅ 可信度衰减机制 (每次传播降低10%)
- ✅ 随机失真系统 (30%概率添加"据说""好像"等)
- ✅ 角色特质影响 (gossip_queen特质传播速度+50%)
- ✅ 八卦类型分类 (工作/感情/秘密)
- ✅ 谣言澄清机制 (当事人可辟谣)

### 游戏性提升
- **社交网络**: 八卦传播展现角色之间的信息流动
- **剧情触发**: 某些八卦传播到特定人会触发事件
- **关系影响**: 传播负面八卦降低关系，被发现传谣言关系-20
- **策略性**: 玩家可以引导八卦传播，影响舆论

---

## 🎮 玩法设计

### 八卦类型

#### 1. WORK_GOSSIP (工作八卦)
```yaml
示例:
  - "Alice昨晚加班到凌晨3点"
  - "Stephen要启动裁员计划"
  - "新项目预算被砍了一半"

传播特点:
  - 传播速度: 快 (1小时内传遍公司)
  - 影响范围: 全员
  - 可信度衰减: 标准 (0.9倍/次)

影响:
  - 影响工作情绪
  - 可能引发集体恐慌
  - 真实性高的八卦影响决策
```

#### 2. ROMANCE_GOSSIP (感情八卦)
```yaml
示例:
  - "Alice和Jack下班一起走了"
  - "看到Monica和Joe单独吃午餐"
  - "Grace收到了匿名情书"

传播特点:
  - 传播速度: 最快 (30分钟内传遍)
  - 影响范围: 全员 (人人爱听)
  - 可信度衰减: 快速 (0.7倍/次，容易失真)

影响:
  - 影响当事人关系
  - 第三者可能吃醋
  - 可能导致表白事件
```

#### 3. SECRET_GOSSIP (秘密八卦)
```yaml
示例:
  - "听说Tom偷偷在找新工作"
  - "Jack其实是富二代"
  - "Stephen的公司快倒闭了"

传播特点:
  - 传播速度: 慢 (仅在密友间传播)
  - 影响范围: 小圈子
  - 可信度衰减: 慢速 (0.95倍/次)

影响:
  - 严重影响当事人关系
  - 被发现泄密 信任度-50
  - 可能触发重大剧情
```

### 传播机制详解

#### 传播条件
```gdscript
# 角色A向角色B传播八卦的条件
func can_spread_gossip(speaker: String, listener: String, gossip: Gossip) -> bool:
    var rel = RelationshipSystem.get_relationship(speaker, listener)

    # 1. 关系要求
    if rel.relation_type == Relationship.RelationType.STRANGER:
        return false  # 陌生人不传八卦

    if gossip.type == GossipType.SECRET:
        if rel.relation_type < Relationship.RelationType.CLOSE_FRIEND:
            return false  # 秘密只传给密友

    # 2. 可信度要求
    if gossip.credibility < 0.3:
        return false  # 太不可信的八卦不传

    # 3. 相关性要求
    if not is_gossip_relevant(listener, gossip):
        return false  # 对听众不相关的八卦不传

    return true
```

#### 失真算法
```gdscript
func add_distortion(original: String, distortion_level: int) -> String:
    var result = original

    match distortion_level:
        1:
            # 添加不确定性词语
            var prefixes = ["据说", "听说", "好像"]
            result = prefixes[randi() % prefixes.size()] + result

        2:
            # 夸大数字
            result = _exaggerate_numbers(result)
            # "加班到1点" → "加班到3点"

        3:
            # 添加细节
            result = _add_fictional_details(result)
            # "Alice加班" → "Alice通宵加班还哭了"

        4:
            # 完全变形
            result = _completely_distort(result)
            # "Alice加班" → "Alice要离职了"

    return result

func _exaggerate_numbers(text: String) -> String:
    # 正则匹配数字并乘以2
    var regex = RegEx.new()
    regex.compile("(\\d+)")

    var matches = regex.search_all(text)
    for match in matches:
        var original_num = int(match.get_string())
        var exaggerated = original_num * 2
        text = text.replace(str(original_num), str(exaggerated))

    return text
```

### 游戏场景示例

#### 场景1: 失真的传话游戏
```
10:00 - 真相发生:
  Alice昨晚加班到23:00完成了设计

10:30 - Grace目击并告诉Lea:
  "Alice昨晚加班到很晚"
  [可信度: 100%, 失真度: 0]

11:00 - Lea告诉Monica:
  "听说Alice昨晚加班到凌晨1点"
  [可信度: 90%, 失真度: 1]
  [Lea有gossip_queen特质,传播速度+50%]

12:00 - Monica告诉Joe:
  "据说Alice昨晚通宵加班到3点"
  [可信度: 81%, 失真度: 2]

14:00 - Joe告诉Jack:
  "好像Alice连续三天通宵加班了"
  [可信度: 73%, 失真度: 3]

15:00 - Jack告诉Tom:
  "听说Alice要过劳死了"
  [可信度: 66%, 失真度: 4]

16:00 - Tom告诉Stephen:
  "老板,Alice好像出事了!"
  [Stephen慌了,触发关怀事件]

17:00 - Alice辟谣:
  "我就加班了2小时好吗!"
  [八卦可信度→0%, 标记为"已辟谣"]
```

#### 场景2: 恋爱八卦引发风波
```
事件: Joe看到Alice和Jack一起吃午餐

传播链:
Joe → Lea: "看到Alice和Jack一起吃饭"
Lea → 全员广播 (gossip_queen特质):
  "Alice和Jack在约会!"

影响:
1. Grace (Alice的密友): 找Alice确认
   Alice: "我们只是讨论项目..."

2. Monica (暗恋Jack): 吃醋 (情绪→Sad)
   对Alice好感度-15

3. Stephen: 担心办公室恋情
   触发"禁止办公室恋情"会议

结果:
  Alice和Jack尴尬 (关系变化)
  Monica和Alice关系恶化
  Lea被Alice抱怨 "能不能别乱说"
```

---

## 🏗️ 技术架构

### 文件结构
```
script/
└── gossip/
    ├── GossipSystem.gd          # 核心管理器
    ├── Gossip.gd                # 八卦数据类
    ├── GossipSpreadAI.gd        # AI传播决策
    └── GossipUI.gd              # 八卦显示UI
```

### 数据结构

```gdscript
class_name Gossip

enum GossipType {
    WORK,      # 工作相关
    ROMANCE,   # 感情相关
    SECRET,    # 秘密
    RUMOR      # 纯谣言
}

var gossip_id: String
var content: String                    # 当前内容
var original_content: String           # 原始内容
var source: String                     # 信息源
var type: GossipType
var credibility: float = 1.0           # 可信度 0-1
var spread_count: int = 0              # 传播次数
var distortion_level: int = 0          # 失真程度 0-5
var creation_time: float
var last_spread_time: float
var spread_path: Array[String] = []    # 传播路径
var is_debunked: bool = false          # 是否已辟谣
var related_characters: Array[String] = []  # 相关角色

# 传播统计
var total_believers: int = 0           # 相信的人数
var total_skeptics: int = 0            # 怀疑的人数
```

---

## 💻 完整代码实现

### GossipSystem.gd
```gdscript
# script/gossip/GossipSystem.gd
extends Node

var active_gossips: Dictionary = {}  # {gossip_id: Gossip}
var character_knowledge: Dictionary = {}  # {char_name: [gossip_ids]}

signal gossip_created(gossip: Gossip)
signal gossip_spread(from: String, to: String, gossip: Gossip)
signal gossip_debunked(gossip: Gossip, debunker: String)

func _ready():
    add_to_group("gossip_system")

func create_gossip(content: String, source: String, type: int, related_chars: Array[String] = []) -> Gossip:
    var gossip = Gossip.new()
    gossip.gossip_id = _generate_id()
    gossip.content = content
    gossip.original_content = content
    gossip.source = source
    gossip.type = type
    gossip.creation_time = Time.get_unix_time_from_system()
    gossip.last_spread_time = gossip.creation_time
    gossip.related_characters = related_chars

    active_gossips[gossip.gossip_id] = gossip

    # 源头知道这个八卦
    _add_knowledge(source, gossip.gossip_id)

    gossip_created.emit(gossip)
    print("[GossipSystem] 新八卦产生: [%s] %s" % [source, content])

    return gossip

func spread_gossip(from: String, to: String, gossip_id: String) -> bool:
    var gossip = active_gossips.get(gossip_id)
    if not gossip:
        return false

    # 检查是否可以传播
    if not _can_spread(from, to, gossip):
        return false

    # 传播统计
    gossip.spread_count += 1
    gossip.last_spread_time = Time.get_unix_time_from_system()
    gossip.spread_path.append(to)

    # 可信度衰减
    gossip.credibility *= _get_credibility_decay_rate(gossip.type)

    # 随机失真
    if randf() < _get_distortion_probability(gossip):
        gossip.distortion_level += 1
        gossip.content = _apply_distortion(gossip.content, gossip.distortion_level)

    # 接收者知道这个八卦
    _add_knowledge(to, gossip_id)

    # 更新信任/怀疑统计
    if _does_character_believe(to, gossip):
        gossip.total_believers += 1
    else:
        gossip.total_skeptics += 1

    # 添加到接收者记忆
    MemoryManager.add_memory(
        _get_character_node(to),
        "从%s那里听说: %s" % [from, gossip.content],
        MemoryManager.MemoryType.INTERACTION,
        MemoryManager.MemoryImportance.NORMAL
    )

    gossip_spread.emit(from, to, gossip)
    print("[GossipSystem] 八卦传播: %s → %s: %s" % [from, to, gossip.content])

    # 特殊角色自动继续传播
    if _is_gossip_queen(to):
        _auto_spread_from_gossip_queen(to, gossip_id)

    return true

func attempt_debunk(character: String, gossip_id: String):
    var gossip = active_gossips.get(gossip_id)
    if not gossip:
        return

    # 只有当事人或权威人士能辟谣
    if character in gossip.related_characters or character == "Stephen":
        gossip.is_debunked = true
        gossip.credibility = 0.0

        # 传谣者关系受损
        for spreader in gossip.spread_path:
            if spreader != character:
                RelationshipSystem.update_affection(character, spreader, -10, "传播不实信息")

        gossip_debunked.emit(gossip, character)
        print("[GossipSystem] %s 辟谣: %s" % [character, gossip.original_content])

        # 广播辟谣信息
        create_gossip(
            "%s说之前的八卦是假的" % character,
            character,
            Gossip.GossipType.WORK,
            [character]
        )

func _can_spread(from: String, to: String, gossip: Gossip) -> bool:
    # 已辟谣的八卦不传播
    if gossip.is_debunked:
        return false

    # 可信度太低不传播
    if gossip.credibility < 0.2:
        return false

    # 检查关系
    var rel = RelationshipSystem.get_relationship(from, to)
    if not rel:
        return false

    # 陌生人不传八卦
    if rel.relation_type == Relationship.RelationType.STRANGER:
        return false

    # 秘密只传给密友
    if gossip.type == Gossip.GossipType.SECRET:
        if rel.relation_type < Relationship.RelationType.CLOSE_FRIEND:
            return false

    # 接收者已经知道了
    if _has_knowledge(to, gossip.gossip_id):
        return false

    return true

func _apply_distortion(content: String, level: int) -> String:
    match level:
        1:
            return ["据说", "听说", "好像", "可能"][randi() % 4] + content
        2:
            return _exaggerate_content(content)
        3:
            return _add_details(content)
        4:
            return _serious_distortion(content)
        _:
            return content

func _exaggerate_content(text: String) -> String:
    # 数字翻倍
    var regex = RegEx.new()
    regex.compile("(\\d+)")
    var matches = regex.search_all(text)

    for match in matches:
        var num = int(match.get_string())
        var exaggerated = num * 2
        text = text.replace(str(num), str(exaggerated))

    return text

func _add_details(text: String) -> String:
    var additions = [
        "，而且还哭了",
        "，情况很严重",
        "，大家都知道了",
        "，已经连续好几天了"
    ]
    return text + additions[randi() % additions.size()]

func _serious_distortion(text: String) -> String:
    # 完全变形的例子
    var distortions = {
        "加班": "要辞职",
        "一起吃饭": "在谈恋爱",
        "开会": "被批评",
        "请假": "生病住院了"
    }

    for key in distortions.keys():
        if key in text:
            text = text.replace(key, distortions[key])

    return text

func _get_credibility_decay_rate(type: int) -> float:
    match type:
        Gossip.GossipType.WORK:
            return 0.9
        Gossip.GossipType.ROMANCE:
            return 0.7  # 感情八卦失真快
        Gossip.GossipType.SECRET:
            return 0.95  # 秘密相对可靠
        _:
            return 0.8

func _get_distortion_probability(gossip: Gossip) -> float:
    var base_prob = 0.3
    # 传播次数越多越容易失真
    base_prob += gossip.spread_count * 0.05
    return min(base_prob, 0.8)

func _is_gossip_queen(character: String) -> bool:
    # Lea是八卦女王
    return character == "Lea"

func _auto_spread_from_gossip_queen(from: String, gossip_id: String):
    # 八卦女王自动传播给所有熟人
    await get_tree().create_timer(randf_range(60, 300)).timeout  # 1-5分钟后

    var all_chars = _get_all_characters()
    for char in all_chars:
        if char.name != from:
            spread_gossip(from, char.name, gossip_id)

func _does_character_believe(character: String, gossip: Gossip) -> bool:
    # 根据性格和可信度判断是否相信
    var personality = CharacterPersonality.get_personality(character)

    # 基础相信概率 = 可信度
    var believe_chance = gossip.credibility

    # 某些角色更容易相信八卦
    if character == "Tom":  # Tom容易轻信
        believe_chance += 0.2

    # Joe更skeptical
    if character == "Joe":
        believe_chance -= 0.3

    return randf() < clamp(believe_chance, 0.0, 1.0)

func _add_knowledge(character: String, gossip_id: String):
    if not character_knowledge.has(character):
        character_knowledge[character] = []
    if gossip_id not in character_knowledge[character]:
        character_knowledge[character].append(gossip_id)

func _has_knowledge(character: String, gossip_id: String) -> bool:
    if not character_knowledge.has(character):
        return false
    return gossip_id in character_knowledge[character]

func _generate_id() -> String:
    return "gossip_" + str(Time.get_unix_time_from_system()) + "_" + str(randi())

func _get_character_node(name: String) -> Node:
    var chars = get_tree().get_nodes_in_group("controllable_characters")
    for char in chars:
        if char.name == name:
            return char
    return null

func _get_all_characters() -> Array:
    return get_tree().get_nodes_in_group("controllable_characters")
```

### Gossip.gd
```gdscript
# script/gossip/Gossip.gd
class_name Gossip

enum GossipType {
    WORK,
    ROMANCE,
    SECRET,
    RUMOR
}

var gossip_id: String
var content: String
var original_content: String
var source: String
var type: GossipType
var credibility: float = 1.0
var spread_count: int = 0
var distortion_level: int = 0
var creation_time: float
var last_spread_time: float
var spread_path: Array[String] = []
var is_debunked: bool = false
var related_characters: Array[String] = []
var total_believers: int = 0
var total_skeptics: int = 0

func to_dict() -> Dictionary:
    return {
        "id": gossip_id,
        "content": content,
        "original": original_content,
        "source": source,
        "type": type,
        "credibility": credibility,
        "spread_count": spread_count,
        "distortion": distortion_level,
        "created": creation_time,
        "path": spread_path,
        "debunked": is_debunked,
        "related": related_characters
    }
```

---

## 🔗 集成指南

### 添加Autoload
```ini
[autoload]
GossipSystem="*res://script/gossip/GossipSystem.gd"
```

### 集成到对话系统
```gdscript
# DialogManager.gd
func _on_dialog_generated(conversation_id: String, speaker_name: String, dialog_text: String):
    # ... 原有代码 ...

    # 检测是否分享了八卦
    if _contains_gossip_keywords(dialog_text):
        var listener = _get_conversation_listener(conversation_id)
        _try_create_gossip(speaker_name, listener, dialog_text)

func _contains_gossip_keywords(text: String) -> bool:
    var keywords = ["听说", "据说", "你知道吗", "告诉你一个秘密"]
    for keyword in keywords:
        if keyword in text:
            return true
    return false
```

### 触发八卦示例
```gdscript
# 在某个事件中触发八卦
func _on_overtime_event(character: String):
    GossipSystem.create_gossip(
        "%s加班到凌晨" % character,
        "目击者",
        Gossip.GossipType.WORK,
        [character]
    )
```

---

## 🧪 测试方案

### 测试用例
```gdscript
# 测试失真机制
func test_distortion():
    var gossip = Gossip.new()
    gossip.content = "Alice加班到1点"
    gossip.distortion_level = 2

    var distorted = GossipSystem._exaggerate_content(gossip.content)
    assert_str(distorted).contains("2点")  # 数字翻倍

# 测试传播限制
func test_spread_restriction():
    var can_spread = GossipSystem._can_spread("Alice", "Stranger", secret_gossip)
    assert_bool(can_spread).is_false()  # 陌生人不能传秘密
```

---

**文档版本**: 1.0
**最后更新**: 2025-12-27
