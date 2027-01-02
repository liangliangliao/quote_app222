'use strict'
// Source coordinates refer to quote_app222@c5b80d43365f718bf886e9cb9988771385d9fc8f. Conditions and recipients are prototype decisions.
const inventory=[
 {
  "id": 1,
  "type": "方向",
  "when": "分不清是自己想要还是别人要求",
  "out": "本人愿意投入的理由和界限",
  "to": 51,
  "skip": "本人已经认可目标时跳过",
  "line": 333,
  "name": "自我决定成长系统 · SDT Growth"
 },
 {
  "id": 2,
  "type": "边界",
  "when": "对方提出具体要求，责任或界限不清",
  "out": "我接受的部分和拒绝的部分",
  "to": 3,
  "skip": "只有对方可能评价我的担心时不推断越界",
  "line": 341,
  "name": "边界行动教练 · Boundary Action Coach"
 },
 {
  "id": 3,
  "type": "边界",
  "when": "已经明确界限，还没找到合适说法",
  "out": "本人修改过的一句话和一次表达结果",
  "to": 22,
  "skip": "对方明确拒绝后不再劝说",
  "line": 349,
  "name": "边界练习场 · Boundary Practice"
 },
 {
  "id": 4,
  "type": "方向",
  "when": "原来的成功标准已不再认同",
  "out": "愿意保留与舍弃的标准",
  "to": 26,
  "skip": "执行顺利时不主动打断",
  "line": 357,
  "name": "新榜 New Tablets"
 },
 {
  "id": 5,
  "type": "辨别",
  "when": "看清外部事实后仍有几种回应方式",
  "out": "区分能控制的条件与需要协商的条件",
  "to": 49,
  "skip": "事实仍未知时先求证",
  "line": 364,
  "name": "成熟适应力罗盘 · Adaptation Compass"
 },
 {
  "id": 6,
  "type": "辨别",
  "when": "本人想查明重复回避背后的可能解释",
  "out": "一个能被事实否定的解释",
  "to": 53,
  "skip": "单次未启动不推断防御机制",
  "line": 371,
  "name": "自我防御罗盘 · Ego Defense Compass"
 },
 {
  "id": 7,
  "type": "恢复",
  "when": "遭遇挫折，暂时无法接受现实结果",
  "out": "本人承认的事实与愿意承受的下一步",
  "to": 10,
  "skip": "本人只需技术解决方法时跳过",
  "line": 378,
  "name": "真实积极行动系统 · Realistic Positivity OS"
 },
 {
  "id": 8,
  "type": "启动",
  "when": "执行意愿明确，有可预见的中断点",
  "out": "本人同意的触发条件和应对动作",
  "to": 9,
  "skip": "机会已过或需要休息时不催执行",
  "line": 385,
  "name": "WOOP 行动引擎 · 愿望转行动"
 },
 {
  "id": 9,
  "type": "执行",
  "when": "选定路线，准备落到具体场所和时间",
  "out": "含对象、时机、第一步、产出与验收的行动",
  "to": 22,
  "skip": "仍未决定路线时只存草稿",
  "line": 392,
  "name": "ActionMind · 行动心理学引擎"
 },
 {
  "id": 10,
  "type": "恢复",
  "when": "情绪还在，本人愿意带着它试一点",
  "out": "选择继续、减量或休息",
  "to": 54,
  "skip": "本人要求暂停时立刻停止",
  "line": 399,
  "name": "行愿 Compass · ACT 心理灵活性"
 },
 {
  "id": 11,
  "type": "方向",
  "when": "既想做又想躲开，有互相冲突的收益",
  "out": "继续与暂缓分别保护什么",
  "to": 51,
  "skip": "外部条件缺失不能归因于内心矛盾",
  "line": 406,
  "name": "第二念 · 矛盾心理价值行动引擎"
 },
 {
  "id": 12,
  "type": "方向",
  "when": "本人愿意探索改变，却说不出自己的理由",
  "out": "本人重述的一项改变意愿",
  "to": 1,
  "skip": "未同意时不引导改变",
  "line": 413,
  "name": "向内生长 · MI 成长向导"
 },
 {
  "id": 13,
  "type": "恢复",
  "when": "连续投入挤压了休息或质量",
  "out": "可以降低的工作量与保留的最低质量",
  "to": 9,
  "skip": "必要质量要求不能擅自降低",
  "line": 420,
  "name": "可持续卓越实验室"
 },
 {
  "id": 14,
  "type": "信念",
  "when": "一次受挫后出现永久化或全面化解释",
  "out": "一条同样符合事实的替代解释",
  "to": 33,
  "skip": "未发生的事不写进事实",
  "line": 427,
  "name": "现实主义乐观训练系统"
 },
 {
  "id": 15,
  "type": "信念",
  "when": "已有替代解释，需要在环境中检验",
  "out": "改变一个环境条件的试验",
  "to": 35,
  "skip": "一次顺利不推广为普遍规律",
  "line": 434,
  "name": "现实乐观信念行动系统"
 },
 {
  "id": 16,
  "type": "辨别",
  "when": "承诺与行为有客观差异，且本人想看原因",
  "out": "同一次事件中的承诺、行动、差距",
  "to": 17,
  "skip": "普通犹豫或不同意见不等于认知失调",
  "line": 441,
  "name": "足下认知一致性"
 },
 {
  "id": 17,
  "type": "辨别",
  "when": "已有明确差距，需要选择处理办法",
  "out": "修订承诺、现实核对或行动试验三选一",
  "to": 35,
  "skip": "和上一项共用记录，不再建一个案件",
  "line": 448,
  "name": "认知失调解决方法中心"
 },
 {
  "id": 18,
  "type": "恢复",
  "when": "本人把某次表现等同于个人价值",
  "out": "具体责任、不能归咎自己的部分和补救范围",
  "to": 41,
  "skip": "不读取私人经历推断羞耻",
  "line": 455,
  "name": "足下真实自我"
 },
 {
  "id": 19,
  "type": "知识参考",
  "when": "想借助一种可选的思想方法重新看待眼前的行动",
  "out": "知行树中的自选观点、尝试动作及核对信号",
  "to": 0,
  "skip": "不参与推荐",
  "line": 462,
  "name": "中国传统文化与哲学思想"
 },
 {
  "id": 20,
  "type": "知识参考",
  "when": "想借助一种可选的思想方法重新看待眼前的行动",
  "out": "知行树中的自选观点、尝试动作及核对信号",
  "to": 0,
  "skip": "不参与推荐",
  "line": 474,
  "name": "西方文化与哲学思想"
 },
 {
  "id": 21,
  "type": "知识参考",
  "when": "想借助一种可选的思想方法重新看待眼前的行动",
  "out": "知行树中的自选观点、尝试动作及核对信号",
  "to": 0,
  "skip": "不参与推荐",
  "line": 486,
  "name": "心理学"
 },
 {
  "id": 22,
  "type": "事实",
  "when": "用户记录实际发生的动作、时间或未启动",
  "out": "事实和本人观察到的变化",
  "to": 46,
  "skip": "提醒响起、点开始、预演都不算做过",
  "line": 498,
  "name": "行为观察"
 },
 {
  "id": 23,
  "type": "自选支持",
  "when": "需要核对两段表述或标题",
  "out": "核对结论和待查差异",
  "to": 0,
  "skip": "不据此判断个人经历真假",
  "line": 505,
  "name": "语义一致性精判"
 },
 {
  "id": 24,
  "type": "可选",
  "when": "本人手动挑选与目标有关的一段经历",
  "out": "一段授权引用，注明适用范围",
  "to": 45,
  "skip": "不扫描书单或个人历史",
  "line": 512,
  "name": "人生注解"
 },
 {
  "id": 25,
  "type": "启动",
  "when": "条件已具备、意图明确，只差起步",
  "out": "眼下可做的第一件身体动作",
  "to": 9,
  "skip": "体力不允许时先恢复",
  "line": 519,
  "name": "意志实验室"
 },
 {
  "id": 26,
  "type": "目标",
  "when": "已经选定方向，仍缺可观察的目标",
  "out": "同一目标下的成果描述",
  "to": 27,
  "skip": "同一愿景不重复创建目标",
  "line": 526,
  "name": "目标人生"
 },
 {
  "id": 27,
  "type": "目标",
  "when": "不清楚怎样才算达成",
  "out": "可观察的验收标准与期限",
  "to": 48,
  "skip": "不强制先上目标课程",
  "line": 533,
  "name": "目标设定知行课"
 },
 {
  "id": 28,
  "type": "可选",
  "when": "本人从幸福课挑出与困境有关的练习",
  "out": "愿意实践的一条具体做法",
  "to": 36,
  "skip": "不把完成课程当成实现目标",
  "line": 540,
  "name": "知行合一幸福课"
 },
 {
  "id": 29,
  "type": "恢复",
  "when": "当前负担过重或本人明确疲惫",
  "out": "恢复安排、复查时间和减量选择",
  "to": 59,
  "skip": "不把精力问题解释成缺少自律",
  "line": 547,
  "name": "压力与恢复知行实验室"
 },
 {
  "id": 30,
  "type": "可选",
  "when": "主动选择积极心理学的某个观点",
  "out": "区分适用条件与一次可试的练习",
  "to": 36,
  "skip": "不自动施加乐观标准",
  "line": 554,
  "name": "积极心理知行课"
 },
 {
  "id": 31,
  "type": "可选",
  "when": "想检验自己是否真的理解一个道理",
  "out": "一条现实中看得到的行为",
  "to": 36,
  "skip": "不要求认同任何人物的全部观点",
  "line": 561,
  "name": "知行书院"
 },
 {
  "id": 32,
  "type": "复盘",
  "when": "因怕做不好反复推迟或受挫后苛责自己",
  "out": "拆开要保留的质量和可放下的苛求",
  "to": 42,
  "skip": "不把客观硬标准降成随便完成",
  "line": 568,
  "name": "失败与完美主义"
 },
 {
  "id": 33,
  "type": "信念",
  "when": "对自己或结果有一条可检验的预测",
  "out": "这次预计发生什么和怎样检验",
  "to": 22,
  "skip": "价值偏好不需要实验证伪",
  "line": 575,
  "name": "信念工坊"
 },
 {
  "id": 34,
  "type": "改变",
  "when": "选定了想改的具体行为",
  "out": "原做法和要改变的一个条件",
  "to": 35,
  "skip": "仅学完材料不算改变",
  "line": 582,
  "name": "有意识的改变"
 },
 {
  "id": 35,
  "type": "改变",
  "when": "已有基线和一个改变条件",
  "out": "改变动作、验证点和下一次结果",
  "to": 40,
  "skip": "没有用过的办法不评价效果",
  "line": 589,
  "name": "改变实验室"
 },
 {
  "id": 36,
  "type": "技能",
  "when": "看懂概念但不知道如何操作",
  "out": "一个示范、一项练习及独立复现的要求",
  "to": 54,
  "skip": "虚拟训练不算真实交付",
  "line": 596,
  "name": "概念实践引擎"
 },
 {
  "id": 37,
  "type": "条件",
  "when": "实际计划被未知信息、资源或依赖卡住",
  "out": "在问题树里保存必要前提、核查动作和依据",
  "to": 49,
  "skip": "不自动读取或改写 OneNote 和 To Do",
  "line": 603,
  "name": "外部数据同步"
 },
 {
  "id": 38,
  "type": "自选支持",
  "when": "用户单独选择声音或祝福",
  "out": "本人选定的短句、音色或合成结果",
  "to": 0,
  "skip": "不默认播报私密内容",
  "line": 610,
  "name": "美好的祝福"
 },
 {
  "id": 39,
  "type": "可选",
  "when": "本人愿意先模拟一次困难对话",
  "out": "可以修改的一句练习用语",
  "to": 3,
  "skip": "模拟互动不算真实沟通",
  "line": 617,
  "name": "电影角色实验室"
 },
 {
  "id": 40,
  "type": "证据",
  "when": "已经获得行为记录，需要核对原判断",
  "out": "按情境保存的支持证据或反例",
  "to": 45,
  "skip": "单次失败不写成人格结论",
  "line": 624,
  "name": "自我证据 Self Evidence"
 },
 {
  "id": 41,
  "type": "恢复",
  "when": "反复用他人认可衡量自己",
  "out": "自己能负责的一件小事",
  "to": 9,
  "skip": "不要求靠完成任务证明自身价值",
  "line": 632,
  "name": "真实自尊 SelfWorth AI"
 },
 {
  "id": 42,
  "type": "复盘",
  "when": "用户愿意回顾落差或保留成功经验",
  "out": "预期与实际、只改变一件事、下次两问",
  "to": 35,
  "skip": "可略过、先恢复、暂停或结束",
  "line": 2536,
  "name": "失败 · 复盘 · 改变"
 },
 {
  "id": 43,
  "type": "可选",
  "when": "本人愿意补充当下感受",
  "out": "仅本次选择记录的状态",
  "to": 29,
  "skip": "不同意就不读取情绪记录",
  "line": 2545,
  "name": "当下心情与情绪分析"
 },
 {
  "id": 44,
  "type": "可选",
  "when": "本人手动选中与目标相关的一句话",
  "out": "授权片段及其与行动的关联",
  "to": 53,
  "skip": "不自动导入日记",
  "line": 2553,
  "name": "写日记"
 },
 {
  "id": 45,
  "type": "经验",
  "when": "有尝试结果且情境仍可比较",
  "out": "含条件、反例和适用界限的经验候选",
  "to": 48,
  "skip": "条件不同或本人未认可时不套用",
  "line": 2563,
  "name": "成为自己 · Self OS"
 },
 {
  "id": 46,
  "type": "主线",
  "when": "建立目标、确认计划、行动回填或验收",
  "out": "保留目标、计划版本、原行动、结果的共同身份",
  "to": 42,
  "skip": "普通进展直接继续，复盘由用户选择",
  "line": 2572,
  "name": "六模块证据成长"
 },
 {
  "id": 47,
  "type": "信念",
  "when": "同一预测已有后续观察",
  "out": "保留、修订或暂不判断信念",
  "to": 40,
  "skip": "同一预测不建第二份证据账",
  "line": 2582,
  "name": "Belief Mentor"
 },
 {
  "id": 48,
  "type": "计划",
  "when": "本人认可目标，需比较多条实现方式",
  "out": "各路线的前提、代价、阶段和第一步",
  "to": 9,
  "skip": "选择前不写入正式计划",
  "line": 2591,
  "name": "向己 · 智能目标导师"
 },
 {
  "id": 49,
  "type": "条件",
  "when": "有关键未知或既有方法无法解决实际问题",
  "out": "能核查的事实、替代方案和验证顺序",
  "to": 48,
  "skip": "先核实客观前提，个人价值取舍交还本人",
  "line": 2601,
  "name": "向己 · 未来军师"
 },
 {
  "id": 50,
  "type": "可选",
  "when": "本人希望调用一个有帮助的回忆",
  "out": "经本人认可的一段经验",
  "to": 45,
  "skip": "不唤起未授权记忆",
  "line": 2609,
  "name": "火种"
 },
 {
  "id": 51,
  "type": "方向",
  "when": "多个动机或路线同时成立",
  "out": "愿意承受的代价、选定路线或暂缓决定",
  "to": 48,
  "skip": "观点与模型候选不能替代本人决定",
  "line": 2616,
  "name": "意志之镜"
 },
 {
  "id": 52,
  "type": "可选",
  "when": "本人明确希望听到不同解释",
  "out": "一项值得核对的反例或质疑",
  "to": 53,
  "skip": "不激将、不羞辱、不虚构外部敌意",
  "line": 2624,
  "name": "美丽的敌人"
 },
 {
  "id": 53,
  "type": "辨别",
  "when": "有行为事实和个人解释需要区分",
  "out": "已知事实、推测、仍未知及求证方式",
  "to": 49,
  "skip": "没有证据时保持未知",
  "line": 2632,
  "name": "照见"
 },
 {
  "id": 54,
  "type": "执行",
  "when": "路线或知识已选定，但下一步仍抽象",
  "out": "最小动作、预期产物和完成信号",
  "to": 9,
  "skip": "同一个动作不另开任务",
  "line": 2639,
  "name": "知行树 · 智能行动成长"
 },
 {
  "id": 55,
  "type": "可选",
  "when": "本人选择一种改变练习",
  "out": "一项可在下次验证的改动",
  "to": 35,
  "skip": "没有同意就不启动练习",
  "line": 2646,
  "name": "改变 · 心理自助"
 },
 {
  "id": 56,
  "type": "自选支持",
  "when": "本人单独使用课程评估",
  "out": "自选课程练习，评估留在原功能",
  "to": 0,
  "skip": "不设为行动门槛",
  "line": 2653,
  "name": "心理健康体检 · 幸福课23讲"
 },
 {
  "id": 57,
  "type": "自选支持",
  "when": "本人主动使用量表",
  "out": "个人量表结果独立保存",
  "to": 0,
  "skip": "不借用结果推断能力或人格",
  "line": 2660,
  "name": "心理量表测评中心"
 },
 {
  "id": 58,
  "type": "目标",
  "when": "有长期愿景，还未选定本次成果",
  "out": "本人愿意投入的一个方向",
  "to": 26,
  "skip": "只更新同一目标",
  "line": 2667,
  "name": "愿景与目标"
 },
 {
  "id": 59,
  "type": "恢复",
  "when": "本人选择休息、睡眠或减量",
  "out": "可再次评估的时间和状态",
  "to": 9,
  "skip": "状态不适宜时不催继续",
  "line": 2674,
  "name": "生理赋能"
 },
 {
  "id": 60,
  "type": "提醒",
  "when": "本人为该行动选择提醒时间",
  "out": "返回同一行动的提醒安排",
  "to": 9,
  "skip": "提醒与响应不等于执行，提醒需另行开启",
  "line": 2683,
  "name": "语音闹钟"
 },
 {
  "id": 61,
  "type": "自选支持",
  "when": "主动选择听音乐",
  "out": "仅带回本人选择的内容或安排",
  "to": 0,
  "skip": "不自动播放或算作目标进度",
  "line": 2690,
  "name": "听音乐"
 },
 {
  "id": 62,
  "type": "自选支持",
  "when": "主动选择观影",
  "out": "仅带回本人选择的内容或安排",
  "to": 0,
  "skip": "不自动播放或计作现实练习",
  "line": 2697,
  "name": "看电影"
 },
 {
  "id": 63,
  "type": "自选支持",
  "when": "主动选择浏览星空",
  "out": "仅带回本人选择的内容或安排",
  "to": 0,
  "skip": "不强行连接到目标任务",
  "line": 2704,
  "name": "看宇宙"
 }
]


// Explicit user choices precede suggestions. No automatic interpretation of free text.
const handoffs=inventory.map(r=>[Object.keys(points).find(k=>sourceList(k).includes(r.id))||"separate",r.out,r.type])
const gates={
 reject:['本次不符合条件','换一个备选','checkNext',[22,49,48],'保留要求，先核实其他对象。','不重复推进已排除的对象。'],
 uncertain:['仍缺一条依据','换个来源核实','checkNext',[22,49,48],'找另一份可靠说明，或暂缓。','缺少信息不等于不符合。'],
 ended:['已主动结束','回看这段经历','log',[46],'这次由你决定结束，已有进展仍然保留。','不会把结束当成达成。'],
 prereq:['前提尚未确认','核对必要条件','preflight',[37,49,9],'先核实你指定的条件。','未核实之前不催启动。'],
 pending:['已询问，等待外部消息','记录消息','news',[22,46],'保留原行动和回看时间。','没有答复不等于拒绝，暂不重复询问。'],
 done:['已核对成果','查看这次经历','log',[46,40,45],'由本人确认最终成果。','保留可复用经验，不再催促执行。'],
 paused:['暂时停下','由我决定何时继续','resume',[51,45],'你决定暂停，原计划照常保留。','不提供催办或挑战。'],
 decision:['还想不想继续','比较两个动机','mirror',[11,51,48],'先弄清这件事是否仍值得做。','暂不引入意志训练或催办。'],
 wait:['等待外部结果','查看跟进安排','result',[22,46,9],'自己的部分和对方的答复分开记录。','没有答复不等于拒绝，也不自动再发一遍。'],
 window:['机会或时间有变化','核实机会是否还在','windowDetails',[37,49,48],'先核对时段和必要条件，再安排出发或改期。','条件尚未确定，暂不推动原定出发动作。'],
 declined:['这条路已经关闭','比较替代路线','closedOptions',[22,49,48],'这个机会已经结束，原目标可以继续。','尊重明确拒绝，不继续联系或练习说服对方。'],
 capacity:['先照顾状态','选择恢复办法','guide:rest',[29,59,9],'精力不足时，先留下重新评估的时间。','不将疲惫归因为缺少意志。'],
 resource:['缺少必要条件','核实一个前提','guide:resource',[37,49,48],'先核验资源、工具、权限或时段，条件成立后再做原行动。','不把客观缺口当作心理问题。'],
 people:['需要配合或设立界限','准备一句表达','guide:people',[2,3,22],'先界定责任，预演实际请求，再由你决定是否联系。','对方已明确拒绝时结束该请求。'],
 skill:['不会操作','练一个具体步骤','guide:skill',[36,54,9],'先模仿一步，再脱离范例独立完成。','预演、观看和阅读不能算交付。'],
 mind:['害怕失败或被评价','设计一次低风险验证','guide:mind',[33,22,47,40],'把担心当作预测，记录这一次实际发生的事。','不把他人意图或自己的能力猜测当作事实。'],
 unknown:['事实和推测混在一起','先分开事实与解释','guide:unknown',[22,53,49],'确认一个能区分不同解释的事实。','没有材料就保留未知，不替你归因。'],
 start:['想做，条件具备，尚未启动','缩小第一步','guide:start',[25,8,9,22],'先确定身体能做到的第一步，遇到分心时再用预案。','仅凭未启动不能推断意志薄弱。'],
 idle:['尚未开始','看看什么挡住了第一步','block',[22,53],'保留事实，先分辨条件、意愿和可用精力。','没有实际尝试，暂不评判方法是否有效。'],
 attempted:['试过但没达到预期','对照这次结果','review',[22,42,35,40],'用本次事实对照预期，决定只改变哪一个条件。','没有新证据时不重复相同建议。'],
 partial:['已完成一部分','从剩下的部分继续','remainder',[22,9,46],'保留已有产出，只安排尚未完成的部分。','不让你从头重做。'],
 verify:['办法已选，等待验证','记录尝试与效果','verify',[35,22,40],'先问有没有试，再看效果。','处理困难并不等于原任务完成。'],
 confirm:['阶段已结束','核对现实成果','complete',[46,40,45],'按最初设定的标准判断现实里发生了什么。','计划全部勾选也不会自动宣布成功。'],
 next:['已有一次结果','安排下一步','nextAct',[46,48,9],'在原目标下继续推进。','不要求每次都写复盘。'],
 ready:['准备行动','开始眼前这一步','start',[48,9,22],'当前没有已知阻碍，直接去做。','不要求先学理论或做问卷。'],
 change:['换个条件验证','设计一个改变','guide:change',[42,35,40],'保留原做法，只换一个条件再观察。','未采用的方法不评价效果。']
}
function stateOf(g){
 if(isClosed(g))return g.status==='done'?'done':'ended'
 if(g.status==='paused')return 'paused'
 if(activeHelp(g))return 'verify'
 if(g.status==='wait')return 'wait'
 if(g.status==='active'&&isLate(g.act)&&!g.hold&&!unmet(g)&&!awaitingReply(g))return 'window'
 const r=lastFact(g)
 if(g.hold?.act===g.act.id&&g.hold.key!=='window')return g.hold.key
 if(awaitingReply(g)&&g.status!=='next')return 'pending'
 if(g.hold?.act===g.act.id)return g.hold.key
 if(g.status!=='next'&&unmet(g))return 'prereq'
 if(disposition(g))return disposition(g)==='reject'?'reject':'uncertain'
 if(g.status==='next')return counts(g)===g.steps.length?'confirm':r?.kind==='做了一部分'?'partial':'next'
 if(waitingCase(g))return gateFor(g.remaining.picks)
 if(g.status==='blocked')return r?.kind==='还没开始'||r?.kind==='尚未跟进'?'idle':r?.kind==='收到不利结果'?'window':'attempted'
 return 'ready'
}
const gateFor=picks=>{
 const order=['rest','motive','resource','people','skill','unknown','mind','start','change']
 const k=order.find(x=>picks.includes(x))||'unknown'
 return ({rest:'capacity',motive:'decision'})[k]||k
}
function focusData(g){
 let key=stateOf(g),[name,label,cmd,ids,why,skip]=gates[key]
 if(key==='pending'){const f=awaitingReply(g);cmd='news:'+f.id;why='约定回看 · '+readable(f.date)+' '+f.time+'。收到消息后，再确认能否继续。'}
 if(key==='prereq')why=g.act.need
 if(key==='window'&&g.hold?.act!==g.act.id)cmd='timing'
 if(key==='verify')ids=[...new Set([...(g.help.ids||[]),22,40])]
 if(key==='ready'&&g.act.started){cmd='live';label='继续当前行动'}
 if(key==='wait'&&g.act.date)why=readable(g.act.date)+' '+g.act.time+' · '+g.act.name
 if(key==='wait'&&g.act.date&&g.act.date+'T'+(g.act.time||'00:00')>day()+'T'+new Date().toTimeString().slice(0,5)){cmd='follow';label='调整回看时间'}
 if(waitingCase(g)&&!activeHelp(g)&&!g.hold&&!['wait','prereq','pending','next','partial','confirm','paused','done'].includes(key)){cmd='moreHelp';label='处理剩下的困难'}
 return {key,name,label,cmd,ids,why,skip}
}
const nodeLink=id=>`<button class="station" data-go="${typeof workReady==='function'&&workReady(goal())&&workTitles[id]?workCmd(id):'module:'+(id-1)}" >${esc(({37:'问题树 · 必要前提',48:'向己 · 目标导师',49:'向己 · 未来军师',9:'ActionMind · 行动',46:'六模块证据成长'})[id]||sourceName(id).split(' · ')[0])}</button>`
function pathOf(ids){
 return `<div class="stations">${ids.map((id,i)=>(i?'<span>→</span>':'')+nodeLink(id)).join('')}</div>`
}
function activeTrace(g){
 const n=focusData(g)
 return `<div class="priority"><div class="line wrap"><strong>此刻 · ${n.name}</strong>${link(n.label,n.cmd,'compass')}</div><p>${esc(n.why)}</p>${pathOf(n.ids)}<small>${esc(n.skip)}</small></div>`
}
function precisionAssist(g){
 const n=focusData(g)
 let extras=[]
 if(n.key==='done'||n.key==='ended'||n.key==='paused')extras.push(['保留过的记录','查看路线、行动与经验','log','log'])
 else if(['reject','uncertain'].includes(n.key))extras.push(['重新考虑条件','原目标仍然保留','practice:51','compass'])
 else if(n.key==='verify')extras.push(['查看刚才选的办法',g.help.step,'workHelp','route'])
 else if(['window','declined','decision'].includes(n.key))extras.push(['这条路先放下','暂停并保留原计划','pause','pause'])
 else if(n.key==='pending')extras.push(['先做别的','保留回看安排，不重复询问','another','clock'])
 else if(n.key==='prereq')extras.push(['修改原行动','调整前提或计划日期','editAct','pen'])
 else if(n.key==='wait')extras.push(['等回复时先做别的','保留跟进日期，换到可以推进的事','another','clock'])
 else if(n.key==='attempted')extras.push(['先恢复，再决定','现在不必找到原因','guide:rest','heart'])
 else if(n.key==='capacity')extras.push(['暂时休息','暂停目标，保留进展','pause','pause'])
 else if(n.key==='ready')extras.push(['预演一次可能的中断','如果知道会卡在哪里，先准备一个应对动作','ifthen','route'])
 else extras.push(['看看其他困难','保留这次事实，换一个角度','block','help'])
 return `<div class="line panelTop"><h2>接下来怎么做</h2>${link('为什么是这一步','explain')}</div>
 ${item(n.label,short(n.why,54),n.cmd,'compass','purple')}
 ${extras.map(x=>item(...x,'sea')).join('')}
 ${!['done','ended','paused','reject','uncertain','wait','declined','verify','next','confirm','partial','pending'].includes(n.key)?item('情况变了','时机、意愿或现实条件有变化','timing','clock','orange'):''}
 ${['attempted','idle'].includes(n.key)&&lastFact(g)?item('想核对承诺与行动的差距','用同一次记录，看是否需要调整','compareGap','route','sea'):''}
 <div class="slim">${link('查看同一目标的记录','log','log')}</div>`
}
function detailRule(i){
 let g=goal(),r=inventory[i],n=focusData(g),direct=n.ids.includes(r.id),sources=inventory.filter(o=>o.to===r.id)
 const html=`<div class="row wrap">${small(modules[i][1]+' '+modules[i][3],'gray')}${small(r.type)}${direct?small('此刻相关','green'):''}</div>
 ${origModuleBlock(r.id)}${typeof workReady==='function'&&workReady(g)?`<div class="workChips">${workLabel(r.id)}${[19,20,21].includes(r.id)?'':btn('更多具体功能','pathV2:m'+r.id,'min','route')}</div>`:r.to?btn('按具体功能处理','pathV2:m'+r.id,'soft gap','route'):''}
 ${allowedToAct(g)&&r.to?showSource(r.id):""}
 <div class="flowsteps"><div><small>什么时候介入</small><p>${esc(r.when)}</p></div>
 <div><small>什么时候跳过</small><p>${esc(r.skip)}</p></div>
 <div><small>交付什么</small><p>${esc(r.out)}</p></div></div>
 ${r.to?`<p class="muted gap">通常交给</p>${pathOf([r.id,r.to])}<p class="slim">${esc(inventory[r.to-1].when)}时，才继续这一步。</p>`:''}
 ${sources.length?`<p class="muted gap">可接收这些功能的结果</p><div class="sourceRow">${sources.map(o=>nodeLink(o.id)).join('')}</div>`:''}
 <div class="hint gap"><strong>当前状态 · ${n.name}</strong>${direct?'这项能力参与当前处理。':'当前不自动调用。'}${esc(n.why)}</div>
 ${typeof workReady==='function'&&workReady(g)?link('携带当前行动选择其他专项','workMenu'):hint('在 App 中切换至本人目标后可以办理并带回结果。')}`
 show(r.name,html,r.to&&direct?n.label:'回到地图',r.to&&direct?n.cmd:'atlas','返回目录','index')
}
function timing(){
 const g=goal()
 show('眼下哪个条件最关键？',contextBar(g)+`<p class="slim">${esc(g.act.name)}</p><p class="muted slim">只在情况发生变化时选择。不会替你发送消息或改期。</p><div class="gap"></div>`+
 item('时间已过，或不确定是否还能去','先确认机会是否仍然有效','gate:window','clock','orange','tile')+
 item('对方已明确拒绝或机会已取消','不再推进这一次，保留原目标','gate:declined','route','purple','tile')+
 item('目前不适合继续','先停下恢复，再评估能否继续','gate:capacity','heart','pink','tile')+
 item('我还没决定是否继续','先比较代价，可以改目标或暂停','gate:decision','compass','sea','tile')+
 item('我愿意继续，条件也已经具备','回到原行动，保留之前的记录','gate:ready','check','','tile')+
 link('还有其他情况','block'))
}
function setGate(k){
 const g=goal()
 if(g.hold?.key==='declined'&&g.hold.act===g.act.id)return switchClosed()
 if(!['decision','window','declined','ready','capacity'].includes(k))return
 stopClock(g.act)
 if(activeHelp(g)){log('暂放办法',g.help.title,g.help.step,{guided:true,trial:g.help.id});delete g.help}
 g.hold=k==='ready'?null:{key:k,act:g.act.id}
 if(k==='ready'&&g.status==='blocked'){g.status='active';g.act.elapsed=0}
 if(g.remaining?.act===g.act.id)delete g.remaining
 const msg={decision:'重新考虑是否继续',window:'需要确认时段是否有效',declined:'明确拒绝或机会已结束',capacity:'目前不适合继续',ready:'本人已确认愿意继续且条件具备'}[k]
 log('条件变化',msg,g.act.name,{guided:true,gate:k})
 store();draw()
 if(k==='window')return confirmWindow()
 if(k==='declined')return switchClosed()
 if(k==='capacity')return block('rest')
 if(k==='decision')return startPractice(11)
 finish('已回到原行动','today')
}
function confirmWindow(){
 const g=goal()
 show('先核实机会是否仍在',contextBar(g)+`<div class="gap">${hint(esc(g.act.name),'原行动先保留')}</div><p class="slim">先看通知的时段和变更说明。必要时向负责方询问能否补办或改期。如已明确拒绝，就停止这次请求。</p>${pathOf([37,49,48])}`+
 item('还不清楚，先核实','准备核对内容和询问草稿','clarify','search','','tile')+
 item('本人已核实，现在可以继续','保留这次行动与原预约记录','resumeWindow','check','','tile')+
 item('确认仍有效，重新安排','按已确认的信息修改行动时间','moveDate','clock','sea','tile')+
 item('确认已经结束','换一条路，停止这次请求','gate:declined','route','orange','tile'))
}
function switchClosed(){
 show('这次机会已经结束',hint(esc(goal().act.name),'暂停原行动')+'<p class="gap">这次机会已关闭。你可以为同一个目标另找机会，也可以暂时放下。</p>'+pathOf([22,49,48])+
 item('比较其他路线','保留这次结果，新计划需要本人确认','plan','route','purple','tile')+
 item('安排另一个机会','在同一阶段写一件不同的事','replaceClosed','plus','','tile')+
 item('先暂停目标','保留原进度','pause','pause','orange','tile'))
}
function remainingPart(){
 let g=goal(),e=lastFact(g)
 pending={};nextAct('retry',g.act.name,'已完成的部分 · '+(e?.observed||'已保留部分进展')+'。只安排剩余工作。')
 $('#an').value='';$('#an').placeholder='写下尚未完成的下一件事'
}
function customRoutes(cmd,k){
 const g=goal()
 if(cmd==='preflight'){preflight();return true}
 if(cmd==='compareGap'){compareGap();return true}
 if(cmd==='reqVerify'){requirementOptions();return true}
 if(cmd==='reqMet'){
   if(!unmet(g))return true
   g.act.checked=true
   log('前提已确认',g.act.need,v('basis')||'本人确认',{guided:true})
   if(g.remaining?.act===g.act.id)g.remaining.picks=g.remaining.picks.filter(k=>k!=='resource')
   finish('已核实，原行动等你开始','today');return true
 }
 if(cmd==='explain'){const n=focusData(g);show('为什么是这一步',contextBar(g)+activeTrace(g)+'<p class="muted slim">点功能名可以处理当前行动。你可以跳过建议。</p>');return true}
 if(cmd==='timing'){timing();return true}
 if(cmd==='remainder'){remainingPart();return true}
 if(cmd==='gate'){setGate(k);return true}
 if(cmd==='windowDetails'){confirmWindow();return true}
 if(cmd==='closedOptions'){switchClosed();return true}
 if(cmd==='moveDate'){pending={clearWindow:true};nextAct('editAct');return true}
 if(cmd==='replaceClosed'){pending={different:true};nextAct('nextAct','','选择一个新对象，不再向明确拒绝的一方重复请求。');$('#an').value='';return true}
 if(cmd==='clarify'){
  const p={k:'resource',title:'确认能否补办或改期',why:'当前时段尚未确认。',step:'核对原通知。如有必要，先写下一个问题：“原约定时间已过，请问还有可选的办理时段吗？”',test:'以明确答复为准。未收到答复时只设置回看时间。',ids:[37,49,2],code:'recheck-window'}
  draftHelp={act:g.act.id,picks:['resource'],fact:'原时段是否有效仍需核实',pool:[p]}
  chooseProposal(0);return true
 }
 return false
}


function constrainedList(d,g,past){
 return suggestByReceiver(d,g,past,baseCandidates(d,g,past))
}
function baseCandidates(d,g,past){
 // A prior method may hand off to one adjacent function only on the basis of its verified result.
 const chosen=gateFor(d.picks),scope=({capacity:'rest',decision:'motive'})[chosen]||chosen
 const last=past.find(x=>x.id&&x.effect!=='还没试')
 const list=proposals(scope,g,g.act)
 const blocked=['还没解决','没起作用'].includes(last?.effect)
 const feedback=blocked&&g.events.some(e=>e.id===d.origin&&e.trial===last.id)
 const certain=feedback&&(last.target||last.k)===scope
 if(scope==='rest')return [list[0],{...list[1],code:'rest-time',title:'只约下次查看状态的时间',step:'选择自己愿意再评估的时间，届时只判断能否继续。',test:'到时我的精力和环境是否允许行动？',ids:[29,59]}]
 if(scope==='resource'){
   let pair=[list[0],list[1]]
   if(/出发|到岗|报到|到达|赶车/.test(g.act.name))pair=[list[0],list[2]]
   if(certain&&last.code==='resource-0'){
     const p=proposals('people',g,g.act)[0]
     p.target='resource';p.from='resource'
     p.why='上次查资料没有解决问题。需要别人确认时，可以自己决定是否询问。'
     if(/面试方式|远程面试|线上面试/.test(last.observed)&&/岗位|面试|投递|简历/.test(g.act.name)){
       p.title='核实面试方式';p.step='先拟一条询问，由我决定是否发送。“您好，想确认这个岗位可以线上面试吗？”'
     }
     pair=[p,list[1]]
   }
   return pair
 }
 if(scope==='people'&&certain&&last.code==='people-0')return [list[1]]
 if(scope==='start'&&certain){
  const q=proposals('unknown',g,g.act)[1]
  q.target='start';q.from='start';q.why='上次已经缩小动作，仍未奏效。先看看实际停在哪一刻。'
  return [q,list[1]]
 }
 if(scope==='mind'&&certain&&last.code==='mind-0')return [list[1],list[2]]
 if(scope==='change'&&list[0].xid)return [list[0],list[1]]
 return list
}
function checkFirst(k){
 const g=goal(),h=activeHelp(g)
 if(!h)return
 const b=$('#useFlag')
 b.querySelectorAll('button').forEach(btn=>btn.classList.toggle('on',btn.dataset.go==='tried:'+k))
 b.dataset.value=k
 $('#effects').classList.toggle('hid',k!=='yes')
 $('#verdict').querySelectorAll('button').forEach(el=>el.classList.remove('on'))
 $('#againTime').classList.add('hid')
 $('#unknownEffect').textContent=k==='yes'?'':'这次效果保持未知，不影响原计划。'
}
function askEffect(g,h){
 show('这一步实际试过吗？',`${contextBar(g)}<div class="gap">${hint(esc(h.step),h.title)}</div>
 <h3 class="gap">这次做了吗？</h3>
 <div class="tiles slim" id="useFlag">${chip('试过了','tried:yes')}${chip('还没试','tried:no')}${chip('不确定','tried:unknown')}</div>
 <p id="unknownEffect" class="slim muted"></p><div class="hid" id="effects"><h3 class="slim">结果怎么样？</h3><p>${esc(h.test)}</p>
 ${h.prediction?hint(esc(h.prediction),'当时的预测')+'<label class="field"><span class="label">这次观察和预测一致吗？</span><select id="belief"><option value="">暂不判断</option><option>观察支持这一预测</option><option>观察与预测不同</option><option>只有一部分相符</option></select></label>':''}
 <div class="tiles slim" id="verdict">${['解决了','还没解决','没起作用','等待回复','暂时看不出'].map((s,i)=>i===3&&!['people','resource'].includes(h.k)?'':chip(s,'verdict:'+i)).join('')}</div></div>
 ${field('afterTry','实际发生了什么？（可选）','','写下一条观察，留给下次判断。','area')}
 <div id="againTime" class="hid">${pair(field('againDate','回看日期',day(1),'','date'),field('againHour','时间','15:00','','time'))}</div>
 <p class="muted slim">这里只核对办法。原行动「${esc(h.parent)}」仍需单独确认。</p>`,'保存反馈','doneHelp')
}
function verifyAction(){
 let g=goal(),h=activeHelp(g)
 if(!h)return
 const b=$('#useFlag'),mode=b?.dataset.value,el=$('#verdict .on')
 if(b&&!mode)return fail('请先选择这次是否试过。')
 if((!mode||mode==='yes')&&!el)return fail('先选择结果，也可以选暂时看不出。')
 const effect=mode==='no'?'还没试':mode==='unknown'?'不确定':el.textContent
 const tried=mode?mode==='yes':effect!=='还没试'&&effect!=='不确定'
 const observed=v('afterTry'),wait=effect==='等待回复',ok=effect==='解决了'
 const known=tried&&!wait&&effect!=='暂时看不出'
 if(wait&&!v('againDate'))return fail('请填回看日期。')
 const belief=known&&h.prediction?v('belief'):''
 Object.assign(h,{effect,belief,observed,at:Date.now(),tried:mode==='unknown'?null:tried,known})
 const target=h.target||h.k
 if(wait){g.follows??=[];g.follows.push({...action('跟进 · '+short(h.step,48),'','',v('againDate'),v('againHour'),5),stage:g.steps[g.at].name,trial:h.id})}
 const x=g.experiments.find(x=>x.id===h.xid)
 if(x&&known)x.feedback=[effect,observed].filter(Boolean).join(' · ')
 g.trials??=[];g.trials.unshift(h)
 const follow=wait?'回看 · '+v('againDate')+' '+v('againHour'):''
 const e=log('办法反馈',h.title+' · '+effect,[h.prediction?'预测 · '+h.prediction:'',observed,belief,!known?'效果未知':'',follow,'原行动 · '+h.parent].filter(Boolean).join('\n'),{trial:h.id,guided:true,source:h.origin,observed:observed||effect,expected:h.test,known,tried:h.tried})
 reflectTrial(g,h,e)
 delete g.help
 const left=(ok||wait)?h.picks.filter(k=>k!==target):h.picks
 if(ok&&!left.length&&g.status==='blocked'&&!g.hold){g.status='active';g.act.elapsed=0}
 if(ok&&target==='rest'&&g.hold?.act===g.act.id&&g.hold.key==='capacity')delete g.hold
 g.remaining={act:g.act.id,picks:left,original:h.original||h.fact,lastUpdate:observed||effect,fact:(ok||wait)&&left.length?'待确认 · '+left.map(cue).join('、'):(observed||h.fact),origin:e.id}
 store();draw();draftHelp={...g.remaining}
 const isTiming=h.code==='recheck-window',need=unmet(g)
 const pendingReply=awaitingReply(g)
 const next=pendingReply?item('回到今天','等有新消息再处理，保留原行动。','close','clock','sea','tile'):isTiming?item('更新机会状态','只有你确认有效，才重新安排行动。','windowDetails','clock','sea','tile'):need?item('核对原来的前提',g.act.need,'preflight','search','sea','tile'):item('回到原行动',h.parent,'returnAct','play','','tile')
 let options=offerExperience(e)
 if(!known&&!wait)options+=item('保留原办法，稍后再看','这次不判为失败，也不会更改原进度。','defer:'+h.id,'clock','sea','tile')
 if(left.length&&!isTiming&&!need&&!pendingReply)options+=item(ok||wait?'继续处理剩下的困难':'另选办法',left.map(cue).join(' · '),'optionsBack','route','purple','tile')
 options+=next
 if(known)options+=item('复盘这次尝试','沿用这次事实，决定下一轮是否改变','review:'+e.id,'sprout','sea','tile')
 show(ok?'一个困难已解决':known?'下一次想换什么？':'这次效果待确认',`${hint(esc(observed||effect),'试用办法 · '+h.title)}
 <p class="muted gap">原行动的进度没有改变。${esc(follow)}</p><div class="gap"></div>${options}
 <div class="ctas">${link('换路线','plan')}${link('先暂停','pause')}${link('回到今天','close')}</div>`)
}
function guardRoute(cmd,k){
 const g=goal()
 if(['start','live','timing','gate','block','option','guide','useProposal','applyEx','replaceClosed','remainder','moveDate'].includes(cmd)){
  if(isClosed(g))return true
  if(g.status==='paused'){show('目标处于暂停状态',hint('只有你决定继续，才重新安排行动。'),'继续目标','resume');return true}
 }
 if(cmd==='timing'&&g.hold?.key==='declined'&&g.hold.act===g.act.id){switchClosed();return true}
 if(['start','live','block','guide','retry','moreHelp'].includes(cmd)&&!activeHelp(g)){
  const s=stateOf(g)
  if(s==='pending'){route('news:'+awaitingReply(g).id);return true}
  if(s==='prereq'){preflight();return true}
 }
 if(cmd==='tried'){checkFirst(k);return true}
 if(cmd==='defer'){
  const old=g.trials.find(t=>t.id===k&&t.act===g.act.id)
  if(old){let h={...old,id:uid()};for(let f of ['tried','known','effect','observed','at'])delete h[f];g.help=h;finish('已保留，等你愿意时继续','today')}
  return true
 }
 if(g.hold?.act===g.act.id&&!activeHelp(g)&&['start','live','block','retry','guide','applyEx','moreHelp','reuse'].includes(cmd)){
   if(cmd==='applyEx'&&k==='mirror'&&g.hold.key==='decision')return false
   if(g.hold.key==='declined'){switchClosed();return true}
   if(g.hold.key==='window'){confirmWindow();return true}
   if(g.hold.key==='decision'){exercise('mirror');return true}
   if(g.hold.key==='capacity'){block('rest');return true}
 }
 return false
}
function statusHero(g){
 const n=focusData(g),hold=g.hold?.act===g.act.id
 if(g.status==='paused'||isClosed(g)||activeHelp(g)||!hold&&n.cmd!=='moreHelp'&&!['reject','uncertain','partial','idle','confirm','window','attempted','prereq','pending'].includes(n.key))return null
 if(disposition(g))return `<section class="hero remedy">${switcher(g)}<h1>${n.name}</h1><div class="hin">${esc(g.act.checkRule)}</div><div class="ctas">${btn(n.label,n.cmd,'primary') }${btn('核实记录','log')}</div></section>`
 if(n.cmd==='moreHelp')return `<section class="hero remedy">${switcher(g)}<h1>${esc(n.name)}</h1><div class="meta">${small('原行动 · '+short(g.act.name,24))}</div>
 <div class="hin">${esc(n.why)}</div><div class="ctas">${btn('继续处理','moreHelp','primary')}${btn('回到原行动','ignoreRest')}${btn('看记录','log','text')}</div></section>`
 const headline={partial:'接着上次的进度做',idle:'还没开始，可以重新安排',declined:'这次机会已经结束',window:'先确认还能不能继续',capacity:'先让自己缓一缓',decision:'这件事还想继续吗？',attempted:'试过了，结果和预期不同',confirm:'对照最初约定的成果'}
 return `<section class="hero remedy">${switcher(g)}<h1>${esc(headline[n.key]||n.name)}</h1><div class="meta">${small('原行动 · '+short(g.act.name,24))}</div>
 <div class="hin">${esc(hold||n.key==='pending'||n.key==='prereq'?n.why:lastFact(g)?.observed||n.why)}</div><div class="ctas">${btn(n.key==='pending'?'记录消息':n.key==='prereq'?'核对条件':n.key==='window'?'核实时段':n.key==='declined'?'换条路线':n.key==='capacity'?'先恢复':n.key==='decision'?'比较动机':n.key==='partial'?'继续剩余':n.key==='idle'?'看看原因':n.key==='confirm'?'核对目标':'复盘这次',n.cmd,'primary')}
 ${btn(n.key==='pending'?'先做别的':n.key==='declined'?'先暂停':hold?'情况变了':n.key==='partial'?'核对目标':'调整计划',n.key==='pending'?'another':n.key==='declined'?'pause':hold?'timing':n.key==='partial'?'complete':'changePlan')}
 ${btn('看记录','log','text')}</div></section>`
}


// A prerequisite is supplied by the person for one action, never inferred from the task's title.
function unmet(g){return g.act.need&&!g.act.checked}
function awaitingReply(g){
 return g.follows?.find(f=>f.trial&&g.trials?.some(t=>t.id===f.trial&&t.act===g.act.id&&
   (t.code==='recheck-window'||t.code==='req-check'||t.code==='req-ask'||t.target==='resource'||t.k==='resource'||t.k==='people')))
}
function preflight(){
 const g=goal(),a=g.act
 if(!unmet(g))return
 show('先核对这个前提',contextBar(g)+`<div class="gap">${hint(esc(a.need),'你给这一步设的条件')}</div>
 <p class="slim">原行动 · ${esc(a.name)}</p>${pathOf([37,49,9])}
 ${field('basis','根据什么确认？（可选）','','例如，对方提供了新的时间和地点')}
 <div class="gap"></div>`+item('已满足，回到原行动','只记录条件已满足，不会自动开始','reqMet','check','sea','tile')+
 item('还不确定，先去核实','查原始信息，或准备一句请求','reqVerify','search','','tile')+
 item('条件无法满足','换路线，原来的进展仍然保留','plan','route','orange','tile')+link('修改这个条件','editAct'))
}
function requirementOptions(){
 const g=goal(),a=g.act
 let pool=[
 {k:'resource',title:'核对原始信息',why:'可以先从已有信息确认。',step:'在原始说明里核对这一项，写下依据或仍不清楚的地方。要核对的是“'+a.need+'”。',test:'是否有明确依据可以确认“'+a.need+'”？',ids:[37,49,22],code:'req-check'},
 {k:'people',target:'resource',title:'准备一个明确的问题',why:'只有当这项信息需要别人确认时再使用。',step:'先拟一句话，自己决定是否发送。“您好，想确认一下，'+a.need+'，目前可以确定吗？”',test:'收到明确答复了吗？等待期间只安排回看。',ids:[3,22],code:'req-ask'}]
 const previous=g.trials?.find(t=>t.act===a.id&&t.requirement===a.need&&t.known&&t.effect!=='解决了')
 if(previous&&previous.code===pool[0].code)pool.reverse()
 draftHelp={act:a.id,picks:['resource'],fact:'需要确认 · '+a.need,pool,origin:previous?g.events.find(e=>e.trial===previous.id&&e.kind==='办法反馈')?.id:undefined}
 show('怎样核实这个条件？',contextBar(g)+`<div class="gap">${hint(esc(a.need),'这次只核实这一项')}</div>`+
 pool.map((p,i)=>item(p.title+(p.code===previous?.code?' · 上次未解决':''),p.why,'option:'+i,'search','','tile')).join('')+link('改用其他路线','plan'))
}
function compareGap(){
 const g=goal(),e=lastFact(g)
 if(!e)return block('unknown')
 show('对照同一次行动',contextBar(g)+pathOf([16,17])+hint(esc(e.expected||g.act.name),'我原先的打算')+
 `<div class="slim">${hint(esc([e.kind,e.observed].filter(Boolean).join(' · ')),'实际发生的事')}</div><p class="muted gap">只有你认为存在落差时，才需要进一步处理。你想先改变什么？</p>`+
 item('修改原来的承诺','原来的要求不再适合我','changePlan','flag','','tile')+
 item('先查清事实','还有重要的条件不确定','guide:unknown','search','sea','tile')+
 item('只改一个条件再试','沿用上面这次记录，写下要验证的变化','review:'+e.id,'sprout','purple','tile')+link('这次不用处理','close'))
}
