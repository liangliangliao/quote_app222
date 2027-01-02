'use strict'

// A row names one source operation, its intended consumer, and its actual local
// handler. “host” never claims to have extracted a result from a native page.
// The operation key is the stable V2 design ID, not the receiver of the whole module.
const goalPathways=(()=>{
 const catalogue={
  1:["自我决定","只说“应该”，说不出本人为何要做","明确认同时不反复审问",[["三种基本需要评估",12,"needs","针对缺少自主、胜任或联结，只追问一项"],["目标动机分析",51,"why","分开列本人认同的理由与外部压力"],["最小行动建议",48,"first","生成本人愿意做的最小版本"],["失败恢复",29,"rest","将需要支持的部分交给恢复选择"]]],
  2:["边界教练","目标受他人要求牵制","人身危险转安全支持，不安排对抗",[["区分双方责任",49,"ask","指明由谁确认或交付，排除越权行动"],["确定可接受范围",3,"talk","产生一句明确的请求或拒绝"],["按场景组织步骤",9,"cuetalk","把表达时机、退出条件写入行动"]]],
  3:["边界练习","已明确边界，仍不知道怎样开口","对方明确拒绝后不再劝说",[["对方反应演练",9,"talk","选好对方同意、拖延、拒绝时的回应"],["边界行动安排",22,"say","只跟踪本人实际表达和收到的原话"],["内疚处理",10,"rest","表达后仍内疚时可先安顿感受"],["表达后复盘",42,"review","回收结果与可承担的后果"]]],
  4:["新榜","怀疑自己一直照着别人设定的标准活","不自动替换用户已选价值",[["旧标准检视",11,"why","找出不认同却仍服从的要求"],["重写判断标准",51,"why","对照另一种自选标准"],["自主承诺",48,"criteria","把承诺翻译为可观察的改变"],["创造性产出",40,"review","留下作品和当时的具体做法"]]],
  5:["适应力","反复遇到同一种关系或现实冲突","不凭一次冲突贴人格标签",[["适应方式分析",53,"predict","将当前反应与可替代解释并列"],["关系修复记录",2,"ask","由本人决定哪些责任要修复"],["多维平衡记录",29,"budget","负荷过高时保留不可推迟事项"],["替代行动跟踪",42,"review","核对更换反应后发生了什么"]]],
  6:["防御罗盘","用户主动想理解回避或自我保护","解释只供本人核对，不作诊断",[["分析保护与代价",53,"predict","同时求证外部限制和心理解释"],["成熟替代动作",35,"change","一次仅换一个具体反应"],["月度回顾",45,"learn","附场景、例外和有效期"]]],
  7:["真实积极","受挫后全盘否定，有余力整理经历","先承认困难，不强迫找好处",[["事件与解释拆分",53,"predict","分开可核实事件和主动解释"],["提取可用资源",49,"probe","选择这次可调用的支持"],["从记录创建实验",35,"change","只采用一个可执行的对照"],["行动证据",40,"review","关联真实结果，保留无效尝试"]]],
  8:["WOOP","明确想做，但能预见具体阻碍","外部硬条件未满足时先核实",[["愿望与障碍对照",9,"cue","保存本人认可的障碍和对应动作"],["如果就预案",58,"cue","把可由设备识别的线索与内心线索分开"],["预案执行日志",22,"result","分别确认线索出现、执行反应、结果"],["复盘愿望和阻碍",51,"why","本人选择坚持、改法或放下"],["重复障碍统计",35,"change","只对重复出现的同类卡点提出新实验"]]],
  9:["行动心理","已有阶段，需要落实到时间、环境和动作","不额外建第二张任务",[["目标层次梳理",48,"stages","指向已存在的阶段和达标依据"],["执行计划",64,"edit","合并时间、地点、工具、最小动作与后备方案"],["情绪资源记录",10,"rest","仅在本人表示受阻时提供练习"],["计划状态变化",22,"result","核对实际开始、完成或中断时间"],["执行回顾",8,"cue","更新下一轮预案的线索与反应"],["反复卡住时选择工具",5,"predict","本人发现同一关系冲突反复阻碍行动，再看适应方式"]]],
  10:["心理灵活性","明知想做，却被念头或情绪拖住","不要求先消除所有不适",[["灵活性自评",64,"rest","自选本次最需要的练习"],["当下练习",9,"ground","练后重新选择开始、缩小或休息"],["价值行动试验",35,"change","检验带着不适做一小步是否可行"],["承诺行动复盘",46,"review","记录有没有行动与实际代价"]]],
  11:["第二念","同时想去又想退，两个动机在拉扯","已作决定后不循环分析",[["前进理由梳理",51,"why","支持和反对分别列出，可补充反例"],["保存矛盾情境",12,"why","询问哪一方的顾虑尚未被理解"],["小规模试探",49,"probe","不可逆决定前先验证影响最大的未知数"],["选择回看",51,"why","新证据出现后允许改选"],["顾虑来自旧标准",4,"why","只检查本人希望重写的一条要求"]]],
  12:["MI成长","目标来自他人，或尚未准备行动","允许明确拒绝，不以说服成功为目标",[["引导本人说理由",1,"why","仅保留本人认同的改变理由"],["判断是否进入计划",64,"needs","未准备好可留在探索或停止"],["形成一个具体步骤",48,"first","用户改写后再确定下一步"],["实践回访",11,"why","若出现反向理由，回到取舍"]]],
  13:["可持续卓越","完美要求抬高启动或交付门槛","不能降低安全门槛和最终必须标准",[["从待办还原案例",64,"source","复用来源任务标识，保留原计划"],["完美主义检查",32,"predict","区分证据不足和害怕交付"],["过程重构",9,"first","把第一版范围缩至可交付样本"],["恢复计划",29,"rest","提出降负荷时段和复查点"],["写入试验待办",37,"host","合并同一来源的远程任务，发送前另行确认"]]],
  14:["乐观训练","预测一定失败或只注意负面线索","没有现实观察时不调高胜算",[["事前预测",46,"predict","记录原先估计和观察信号"],["清理环境干扰",9,"first","选一个干扰源，列入开始前准备"],["行动后证据",47,"review","对比原预测与实际，不抹去反例"],["恢复回顾",42,"review","记录恢复用时与再次启动的条件"]]],
  15:["现实乐观","试过后需要重新校准难度与期待","一次成功不推高长期要求",[["挑战与期待重构",35,"change","分离短期挑战和可持续基线"],["挑战行动日志",40,"review","记录本次在什么条件下做到了"],["未通过后的调整",42,"review","指明仍未满足的条件"],["基线记录",9,"budget","下一轮默认负荷须经本人确认"]]],
  16:["认知一致性","承诺与行为有可验证的差距","等待外部回复或身体受限不推断自欺",[["关联行动轨迹",22,"review","把承诺指回同一行动的事实"],["差距解释",17,"diagnosis","让本人在行动、解释、条件、承诺中选调整位置"],["核对解释依据",53,"probe","列出能支持和推翻解释的观察"],["关联真实自我记录",18,"predict","只带本人勾选的情境"],["持续冲突且想先理解保护机制",6,"predict","只提供本人挑选的差距，询问解释是否符合"]]],
  17:["失调解决方法","本人承认有差距并希望试一种解决方法","与16共享事件，禁建第二个案例",[["采用一种方法",35,"change","为同一偏差登记唯一试验"],["反态度实验回看",46,"review","补记真实尝试带来的新证据"],["关系纠偏",2,"say","把修复责任交给能控制的一方"],["检验方法",16,"review","核对承诺差距是否收窄"]]],
  18:["真实自我","怕被评价或羞耻导致回避","不默认用户有错，不强迫暴露",[["情境命名",10,"ground","把本人确认的感受与事实分开"],["识别回避链",8,"cue","找到退出前的可识别信号"],["责任边界与修复",2,"ask","仅对确有责任的部分设计沟通"],["身份记录",40,"review","由实际行为支持，避免固定人格结论"]]],
  22:["行为观察","准备开始、实际执行或回填中断","日历、屏幕时长和闹钟响起均不能单独证明完成",[["预设行为",9,"cue","关联同一行动与预定线索，按需启用提醒"],["记录实际行为",64,"observation","绑定尝试、起止时间与本人记录"],["专注时段回收",58,"host","去重同一专注时段，只补投入时间"],["预定和实际对比",16,"review","定位尚未启动、被打断或已完成的差异"],["日常阻碍分析",8,"cue","只提议重写多次失效的预案"],["核实已有时间承诺",9,"slot","选择时段并避开冲突，不读取会议正文"]]],
  23:["语义精判","资料很多，需核对表述是否忠实","独立工具，仅手选两段文字，不能证明现实已发生",[["检索重排",54,"host","形成待核对来源次序"],["严格比对事实表述",49,"host","标出陈述冲突，交回原资料查证"],["检查标题忠实性",36,"host","提醒方法标题可能夸大适用范围"]]],
  24:["人生注解","本人愿意从经历中寻找一个方向","不读取整本日记，不把书单当安排",[["解读主动提供的经历",45,"why","给出可能重视的事，用户可否认"],["思想匹配",51,"why","展示可认同或拒绝的解释"],["延伸阅读",54,"read","只收藏本人选择的材料，待核实出处"]]],
  25:["意志实验室","已经决定，行动临近却启动不了","尚未决定或确实不具备条件时不催促",[["意志训练方案",8,"cue","从分心、犹豫等场景中提炼启动信号"],["记录训练执行",22,"review","训练与现实动作分开计，以执行编号关联"],["取回该次复盘",35,"change","仅根据同一次执行修改启动方法"],["阶段状态",9,"first","只续做尚未完成的步骤"]]],
  26:["目标人生","有方向但不知道如何分层实践","不复制愿景与目标页中的同一目标",[["工坊生成行动草稿",48,"stages","对齐阶段、交付物与目标条件"],["分层行动",9,"first","同一任务可选最低版、标准版或挑战版"],["情境推荐",36,"skill","当用户缺熟练度时选训练"],["实际行动记录",46,"review","沿用执行编号，回填本轮观察"],["后续反馈回到工坊",48,"stages","展示哪些阶段该调整，保留已验证成果"],["工作坊目标草稿",27,"criteria","提交物仍不清楚时才调用标准澄清"]]],
  27:["目标设定课","目标过于笼统或难以验收","已能判断达成时跳过课程",[["澄清所求",48,"criteria","提出可核对的事实，区分必需和偏好"],["给出行动选项",26,"why","提供不同实践场景和代价"],["分析过往实践",35,"change","提出一项待验证的方案修改"]]],
  28:["幸福课","想把所学用到当前情境","不强制学课或通关",[["概念视角",36,"read","保留所选概念及限度"],["情境连续步骤",9,"first","只放入当前能执行的那一步"],["根据复盘推荐",35,"change","下一步仍待本人确认"]]],
  29:["压力与恢复","本人报告负荷太高或需要休息","不因低分自动停工，急迫安全问题优先",[["按压力问题分流",64,"recover","提供休息、减量或求助"],["降负荷方案",9,"budget","写入本次可用分钟与回来时间"],["恢复行动状态",59,"rest","回访本人感觉能否继续"],["压力变化趋势",15,"learn","用于回看可持续负荷，禁止当作成绩"],["负荷缓解后的整理",7,"ground","本人想重新理解经历时再看积极资源"],["本人想看情绪变化",43,"host","仅在原页看自选时段，不向计划共享情绪明细"],["想自主选择调节练习",55,"ground","只传用户请求，不默认做测量"]]],
  30:["积极心理课","本人希望对同一事件换种解释","不强制积极解释现实损失",[["识别可能偏差",53,"predict","供本人核对，不写进事实"],["替代解释",47,"predict","并列原判断和可观察的竞争假设"],["课程行动",35,"change","试一个可以证伪的方法"]]],
  31:["知行书院","道理明白却反复没有行动","用户不选思想时不引用",[["检查知行差距",9,"diagnosis","判断缺场景、技能还是具体动作"],["自适应训练分支",36,"skill","先练最弱一步，保留对应现实动作"],["操练纠偏",35,"change","把纠偏缩成一次可验证变化"],["下一轮实践建议",48,"first","不直接开启新任务"]]],
  32:["失败与完美主义","受挫后自责或不敢提交第一版","先允许恢复，避免和42重复复盘",[["选择3P或练习模板",13,"read","选择缩小第一版范围的办法"],["记录练习",42,"review","同一次失败仅补充练习事实"],["保存个人学习卡",54,"read","仅本人选中后作为方法候选"],["概念关联",36,"read","查找当前卡点对应的一条练习"],["多次相似尝试",14,"predict","恢复后想核对先前悲观估计时才提供原观察"]]],
  33:["信念工坊","知道自己的担忧，希望拿事实检验","排练与想象不能记成现实证据",[["选择微实验",47,"predict","明确要检验的原信念"],["行动模板拆步",9,"first","选取一个有对照信号的最小动作"],["情境回放",36,"skill","先练可能回避的部分"],["保存练习进展",47,"review","练习结束后询问现实中实际做了什么"]]],
  34:["有意识的改变","用户选定书中一段作为做法来源","不把阅读进度或媒体互动当作习惯改变",[["按章导入",54,"read","仅携带本人选择的资料定位"],["章节内容定位",36,"read","把选段转换成可观察动作候选"],["解析互动反馈链",35,"change","将一次反馈分支转成待试方法"],["预览互动",9,"skill","看完后自行选择是否开始现实试验"]]],
  35:["改变实验室","同一策略卡住，决定换一个条件","同一次试验只改一个关键因素，允许跳过",[["诊断与概念选择",36,"skill","把卡点对应到具体练习"],["启动试验",9,"change","记录原做法、新做法、验证条件和期限"],["标记这次无效",42,"review","更新原尝试，防止再次无条件推荐"],["再次尝试",64,"change","新尝试引用父尝试，必须重新核对前提"],["完成试验",46,"review","依据现实观察判断保留、撤回或再测"]]],
  36:["概念实践","不理解概念、不会操作、缺技能","提供可直接做的动作时跳过讲解",[["拆解概念",49,"probe","区分缺知识与缺资源"],["形成行为步骤",9,"first","把动词、对象、产物和顺序传给执行计划"],["生成演练情境",39,"talk","有沟通需求才开启角色演练"],["记下具体卡点",35,"change","确认下一次只练哪一步"],["保存训练执行",22,"review","区分模拟练习、实操与交付"]]],
  37:["外部数据与待办","本人指定已有任务或明确开启同步","本地优先，登录、读取、写回、完成分别授权",[["OneNote · 选取已同步笔记",54,"host","从本机已同步资料选一页，仅带回允许的内容"],["从待办提取目标",48,"source","显示已有目标候选，合并前核对对象"],["价值目标步骤",9,"stages","关联原步骤与最低标准"],["詹姆斯意志训练投影",25,"cue","保留原任务与意志训练的对应关系"],["改变路径阻力判断",35,"diagnosis","区分资源不足与难启动"],["降级动作",9,"first","用户可先做小版本，最终要求不变"],["失败后的替代步骤",49,"alternatives","展示可改时、换资源和换路径的方案"],["保存失败成长记录",42,"review","对应同一失败，复用原复盘编号"],["抬高基线实践回填",15,"learn","观察是否能长期维持后再调默认量"],["未来意义记录",51,"why","只引用本人仍然认同的长期理由"],["标记已写回",64,"host","核对本地已有待办与步骤的关联，不发起云端写入"],["绑定已同步的待办编号",64,"host","建立本地步骤与远端任务的对应，重试不另建"]]],
  38:["语音素材","用户明确想要语音提示","独立服务，默认用普通通知，不自动上传或克隆声音",[["选择可用声音",60,"host","本人试听同意后记录音色标识"],["合成选定提示",60,"host","确认发送范围后只读非敏感短句"],["删除提示音",64,"host","撤下引用，回退到系统默认音"]]],
  39:["电影角色实验","想预演一次困难的对话","角色行为不推断现实中对方的态度",[["选择情境依据",3,"talk","提取想练的一类反应"],["生成或选择片段",36,"talk","比较不同沟通情境"],["对话演练",3,"say","保留本人选中的一句话，转向现实沟通"]]],
  40:["自我证据","从一次结果推断自己永远不行","保持情境范围，不自动写人格标签",[["自我标签检视",47,"predict","把标签改成能检验的具体预测"],["保存行为证据",46,"observation","关联原事实、场景及来源"],["检查证据力度",45,"learn","附样本范围和反例，待本人认可"],["周期回看",41,"review","看见付出、可控选择与变化"]]],
  41:["真实自尊","结果动摇自我评价或过度依赖他评","不要求用户公开隐私或证明自身价值",[["生成自尊实践",9,"first","选择一个不依赖他人认可的动作"],["保存实践证据",40,"review","区分他人评价与自己的选择"],["回看责任与练习",45,"learn","由本人判断愿意坚持的做法"]]],
  42:["失败复盘与改变","本次尝试有观察，愿意整理原因或下一步","不强迫复盘，不擅自把未行动定为失败",[["取本次实际事件",64,"review","沿用原行动与尝试编号，重复打开读原稿"],["保存观察与选择",51,"review","区分继续、调整、暂停和主动退出"],["设计下一次试验",35,"change","带入触发条件、动作和检验标准"],["追加实际验证",46,"review","将本人观察按证据编号写回原试验"],["修订经验",45,"learn","保存适用情境和例外，不抹去原判断"],["拒绝一个建议",54,"silence","当前问题不再主动推同一方法"]]],
  43:["当下心情","本人希望在行动前后比较感受","默认不共享情绪文本或自尊分数",[["按时段读取情绪",29,"rest","仅交付本人认可的状态说明"],["整理情绪变化",35,"review","对比本人所选前后时段，不推断因果"],["查看当时情境",44,"host","本人决定是否补充一次背景记录"]]],
  44:["日记","主动从日记选择一件已经发生的事","须保留原解锁流程，不自动扫描日记",[["读取选中日记",53,"predict","本人在原页摘取一句，先区分事实和解释"],["标签关联",64,"host","建立可撤销的私密引用，默认不复制正文"],["保存个人叙述",24,"host","选择一段后再发起解读，云端发送另行确认"]]],
  45:["成为自己","多次尝试后，想知道什么办法适合自己","一次经历不足以推断永久特征",[["展开可能动机",51,"why","对照本人认可的理由"],["选择自我实验",35,"change","把“我希望成为”转成行动条件"],["记录一次自我观察",40,"review","分开行为、当时条件与他人反应"],["形成个人原则候选",64,"learn","附上有效与无效案例，用户确认后才收藏"],["检查能否迁移",48,"learn","跨场景需重新验证，允许撤回"],["希望回想影响自己的经历",50,"host","仅从本人手选的未释放条目中取理由"]]],
  46:["六模块证据成长","需要持续追踪同一问题的多轮尝试","未确认的推断不进入下一轮信念",[["从问题整理目标",48,"criteria","对齐目标与标准，策略单列"],["整理行动条件",9,"probe","区分已知、缺失与可调整信号"],["行动发生预测",8,"forecast","仅用可改变的瓶颈起草预案，显示未知"],["比较改善情景",35,"change","预览修改对行动的影响，不能计作实绩"],["建立一轮现实尝试",64,"change","绑定目标、计划版本、行动编号和原预测"],["预测结果回填",47,"review","将本人实际行动与原预测并列核对"],["证据反馈",42,"review","只传本次相关观察，避免生成第二份表"],["确认下一轮改变",48,"change","只在用户选择继续时更新下一步"],["新一轮验证",35,"change","引用父尝试并保留上一轮结果"],["按生命周期选择验收方式",64,"gate","一次性核成果，探索核决定，持续性核维持情况"]]],
  47:["信念导师","“我肯定做不到”等判断正在阻碍当前行动","不因未行动推断没有能力",[["确认本人持有的判断",33,"predict","把绝对判断变成可检验的预期"],["生成信念实验",35,"change","在合适情境安排一次验证，先查风险"],["登记支持或反驳材料",40,"observation","绑定事实及出处，反例不能丢失"],["重新评估信念",46,"review","标出前后差异，请用户解释变化"],["标记仍待核实",49,"probe","建议最便宜的一次现实检验"]]],
  48:["向己目标导师","已有愿望，或想继续一个已有目标","不默认批量导入，避免重复激活旧目标",[["选取已有目标",64,"source","按来源、版本和本人选择匹配"],["修改目标标准",64,"criteria","原达成依据按新标准重新核对"],["设定个人支持偏好",9,"budget","采用本目标的时间、语气与可承受强度"],["读取当前步骤",64,"source","继承原步骤编号、最小版及证据要求"],["缩小一步",9,"first","缩减这次范围，保留原交付物"],["更换行动",49,"alternatives","旧方法失效时比较真有差异的路径"],["暂存回填",46,"observation","先留原话，不自动采纳解释"],["本人核定证据",64,"evidence","对应到具体标准，不能自动宣布整个目标达成"],["复盘与续接",42,"review","复用原观察，只补缺项"],["替换当前步骤",64,"edit","仅经版本比对和用户确认才替换，保留失败的原记录"]]],
  49:["未来军师","不知道如何做、事实不足或旧办法已失效","明确可算问题先验算，不强凑多条路线",[["保存问题版本",64,"source","锁定当前限制和已有事实"],["核验关键假设",53,"probe","找到最能区分两种解释的观察"],["比较案例差异",54,"read","指明哪些经验不适用于本次"],["构造策略选项",51,"why","比较不同资源、代价、时限、停止条件"],["用户选定策略",48,"stages","将策略翻译为阶段产物，不能只复制一句话"],["创建待执行方案",9,"edit","交付今天的动词、对象、条件和证据"],["登记外部结果",46,"observation","区分本人行动、对方反馈和依然未知"],["用结果修正假设",53,"predict","把过时判断标为待修订"],["使旧行动失效",64,"slot","仅撤销该路线尚未发生的承诺和提醒"],["绑定已有待办",37,"host","优先复用原任务，远端状态不替代现实结果"],["待办完成回传",64,"host","只标来源动作状态，仍须验证目标结果"]]],
  50:["火种","本人想回想曾经支持自己的具体经历","不调用已释放条目，不自动揭示私人回忆",[["唤起一次回忆",51,"why","选择想保留的动机提示"],["记录取舍",45,"learn","区分仍重要、想放下和尚未决定"],["待回访的条目",64,"host","本人同意后才加入回看安排"],["释放回忆",64,"host","停止引用与提醒，不将放下视为失败"]]],
  51:["意志之镜","需要辨别动机、在路线之间作出本人选择","用户可全部拒绝、新建路径或不决定",[["挑选本人认可的动机",48,"why","说明为什么愿意为本目标投入"],["整理支持与反对理由",49,"why","保留担忧、未验证前提和机会成本"],["主动选择一条路线",64,"why","经差异预览后才替换活动版本"],["补充反证",53,"probe","重新检查路线依据，暂停依赖该假设的步骤"],["核查路线是否过期",49,"probe","只重新求解受影响的部分"],["继续同一现实课题",45,"learn","将新观察接入下一轮自我认识"],["撤回依据",64,"host","失效受影响的派生判断，要求本人重新核实"]]],
  52:["美丽的敌人","用户邀请他人视角挑战当前解释","允许拒绝或停用，低承受力时不推质疑",[["本人承诺",16,"review","绑定原先明示的承诺和期限"],["接受一次质疑",53,"predict","把质疑写成待检验问题"],["拒绝一次质疑",64,"silence","停止这条建议，不降低完成度"],["自选回应动作",9,"first","从回应中选出能执行的一步"],["回看挑战效果",42,"review","记录帮助或负担，作为后续启用依据"]]],
  53:["照见","事实与推测混杂或预测和实际不符","不揭示未来结果，不把猜测写成观察",[["保存事前判断",46,"predict","冻结当时预测，保留版本"],["实际结果揭晓",49,"review","对照新事实，指出需要修订的前提"],["提出假设",35,"change","指定能区分原因的下一次观察"],["知道与做到的差距",16,"review","区分想做、决定、开始和实际交付"],["主动请求质疑",52,"predict","仅在本人愿意被挑战时传一个待核对的判断"]]],
  54:["知行树","某一环节需要方法或已有任务需要复用","不选理论也能推进，奖励不代替证据",[["按来源取候选目标",64,"source","读取知行树本地、目标价值和微软待办的候选，不自动合并"],["追溯知识出处",36,"read","附定位、适用条件和可操作步骤"],["从方法生成练习",9,"read","先显示哪些字段将变化，拒绝则无副作用"],["降低本次练习难度",48,"first","与向己缩小一步共用同一草稿"],["回填与奖励",46,"review","仅把行为事实送往复盘，奖励留在原模块"],["导入选定资料",34,"host","用户明确要逐章练习时只传资料定位，不重复导书"],["选择课程练习",28,"read","本人选幸福课时只取当前情境练习"],["选取解释视角",30,"predict","本人选积极心理课时对照替代解释"],["选择知行练习",31,"skill","本人选知行书院时检查知行差距"]]],
  55:["心理自助","用户主动表示不适，想选择更合适的节奏","不诊断，不把摄像头测量或自评直接当成工作能力",[["自选当前承受区间",29,"recover","只交付本人同意的节奏偏好"],["测量质量检查",64,"host","质量不合格时保持未知，原读数留在原页"],["分区辅助练习",10,"ground","选择练习后再决定是否回到原行动"]]],
  56:["心理健康体检","本人独立使用课程行动及复验","本功能独立，原始回答、分值和风险信息不进入目标系统",[["已发布的行为练习",9,"host","只允许主动选一项无敏感内容的练习"],["建立练习计划",64,"host","本人自愿关联时只显示任务别名，避免重复提醒"],["比较复验",29,"host","仅接受本人选出的节奏，不共享结果"]]],
  57:["量表中心","本人希望独立了解自己的状态","量表默认隔离，拒绝后不再问，不参与行动评分",[["查看量表题目",64,"host","评估全程留在原页，只提供返回原任务"],["本地计分留存",64,"host","不传题目答案与总分，仅由本人决定是否休息"],["查看历次结果",29,"host","只接收用户重新填写的当下安排"]]],
  58:["愿景与目标","已有愿景，需要把行动锚定到时间与地点","定位、解锁等触发需逐项授权",[["愿景记录",48,"why","统一目标身份与本人想要的改变"],["现有愿景预案",8,"cue","与同一障碍的预案合并，冲突时本人选择"],["时间、地点或解锁线索",64,"slot","校验权限与时间窗，缺权限改用普通提醒"],["触发器同步",60,"alerts","同一时段只保留一个提醒执行方"],["开始专注",22,"focus","写入真实开始时间，保留暂停时段"],["完成专注",22,"result","仅记录投入分钟，继续询问产物"],["专注后反思",42,"review","沿用原执行记录"]]],
  59:["生理赋能","准备安排恢复，或目标本身与运动相关","不从健康数据推断人格与意志，拒绝授权时可自报",[["运动实际记录",22,"observation","用户确认关联后带回时间与行动类别"],["自选冥想",29,"rest","作为可选恢复活动，结束后再问是否继续"],["睡眠相关提示",9,"budget","仅供本人选择降低负荷，不自动排课"],["饮食回看",46,"review","仅当目标明确相关且授权时使用选择的事实"]]],
  60:["语音闹钟","本人希望在某个关键时刻得到提醒","仅明确选用，尊重静默和取消，播完不算已行动",[["排定闹钟",64,"alerts","关联行动、计划版本和触发时间，返回排程状态"],["准备语音",38,"host","提供本人确认的简短提示，锁屏不泄露隐私"],["同步当日信息",9,"slot","比对目标版本和任务日期，失配则提示手动核实"],["唤醒记录",22,"review","区分已提醒、回应与本人实际开始"],["取消单个提醒",64,"alerts","改期或退出时只撤销原动作对应的排程"]]],
  61:["音乐","用户主动需要专注背景","独立可选，播放不计入贡献和完成",[["选择音乐",58,"host","仅关联本次专注偏好"],["开始背景播放",58,"host","由用户发起，不启动任务计时"],["停止播放",64,"host","回到当前行动，不写入结果"]]],
  62:["电影","本人想寻找榜样或沟通示范","独立可选，不根据观影记录擅自推测偏好",[["查看已保存的分析",39,"host","选取本人想练的一种处境"],["生成影片分析",36,"host","本人提取可尝试的方法，标注为艺术情境"],["已收藏影片",39,"host","只传选中的影片标识，重新选择角色"]]],
  63:["宇宙探索","主动选择短暂停顿或开拓视角","完全可跳过，浏览不增加目标进度",[["浏览天文图像",29,"host","由用户选为放松方式，原目标保持原态"],["查看地球图像",44,"host","用户可另记个人感受，不自动写日记"],["查看媒体详情",64,"host","退出时可继续、改期或暂停"]]],
  64:["知行","贯穿本人选择的同一个目标","仅负责协调，不取代各原模块的专业记录",[["读取获准资料",48,"source","按来源标识对齐，重复导入回到原目标"],["选择意志之镜路线",51,"mirror","查看支持、反对与首步，确认后再改变计划"],["统一AI求解",49,"ai","将事实问题和个人选择分别处理"],["核对当前应有提醒",60,"alerts","单一调度方，撤下暂停、过期和已结束安排"],["带事实进入原生复盘",42,"tal","用同一事件编号恢复学习卡"],["回填试验观察",42,"tal","确认属于原试验，重复发送不增计"],["工作区版本写入",46,"ledger","业务状态提交后再通知订阅方，保留冲突"]]]
 }

 // Rank by an explicit difficulty and by what happened to this exact attempt.
 // A result never becomes an inferred motive or a grade for the person.
 const groups={
  plan:['想把目标排成计划','27.1 哪些事实能说明做到了|26.1 从交付物倒推阶段|49.4 先比较不同路径|22.6 核对可用时段'],
  motive:['还没决定要不要做','1.1 是我的选择，还是别人的期待|11.1 两个理由拉扯，先保留我的底线|11.3 做一个可逆的小试探|51.3 自己决定方向和代价'],
  start:['想做，但还没开始','25.1 到关键时刻容易分心|48.5 想只做一个很小的动作|14.2 先移开一项环境干扰|13.3 总想等到完美才交'],
  resource:['外部条件不具备','49.2 先核实一个必要条件|2.1 需要别人提供东西|22.6 时间与别的事冲突|37.7 原办法行不通，想换路'],
  people:['需要配合或设边界','2.2 明确可接受的范围|3.1 演练对方的不同回应|3.2 想清楚实际要说的话|3.3 说完后仍然有负担'],
  skill:['不会做，想练一步','36.1 缺方法，还是缺材料|26.3 照着例子练最难的一步|36.2 把概念变成一个动作|36.4 练过还是卡住，换一个条件'],
  rest:['负担太重，先恢复','29.1 现在能承受多少|29.2 减少本次用时|10.2 先缓一下，回来再决定|59.2 自选一项恢复活动'],
  mind:['担心失败或他人评价','18.1 很在意别人怎么看我|47.1 担心自己一定做不到|33.3 想先排练一次|18.2 发现自己准备回避'],
  unknown:['不确定卡在哪里','37.5 分清外部限制和启动问题|7.1 分开事实与我的解释|53.3 试一个能分辨原因的改变|16.2 对照之前的承诺'],
  change:['试过了，准备调整','42.2 回看这次的现实结果|42.3 只改一件事再试|35.4 一次失败后重新安排|48.6 改用不同路径'],
  proof:['检查结果和积累经验','48.8 用已有观察核验目标|46.10 按目标类型核对|47.3 核对支持和反驳的事实|45.4 只留下有依据的经验'],
  knowledge:['想参考一个方法','54.2 先看出处和适用条件|32.1 初稿不完美，怎样试着交付|30.2 同一事件还有别的解释吗|31.2 学过却不熟练，试着独立操作']
 }
 const opList=Object.entries(catalogue).flatMap(([id,[name,when,skip,rows]])=>
  rows.map(([title,to,mode,note],ix)=>({
   key:id+'.'+(ix+1),id:+id,title,name,to,mode,when,skip,note,
   ref:[28,30,31,34].includes(+id)||mode==='read'
  })))
 const lookup=new Map(opList.map(o=>[o.key,o]))
 const receivers={
  1:["12.2","51.1","48.5","29.1"],
  2:["49.2","3.1","9.2"],
  3:["9.2","22.2","10.2","42.2"],
  4:["11.1","51.2","48.2","40.2"],
  5:["53.1","2.1","29.2","42.2"],
  6:["53.1","35.2","45.4"],
  7:["53.1","49.2","35.2","40.2"],
  8:["9.2","58.3","22.2","51.2","35.2"],
  9:["48.10","goal.adopt","10.2","22.2","8.2","5.1"],
  10:["goal.recover","9.3","35.2","46.7"],
  11:["51.2","12.2","49.2","51.2","4.1"],
  12:["1.2","goal.adopt","48.5","11.1"],
  13:["goal.adopt","32.1","9.2","29.2","37.12"],
  14:["46.3","9.2","47.3","42.2"],
  15:["35.2","40.2","42.2","9.2"],
  16:["22.2","17.1","53.1","18.1","6.1"],
  17:["35.2","46.7","2.1","16.2"],
  18:["10.2","8.2","2.1","40.2"],
  22:["9.2","goal.observe","58.7","16.1","8.2","9.2"],
  23:["54.2","49.2","36.1"],
  24:["45.1","51.1","54.2"],
  25:["8.2","22.2","35.2","9.2"],
  26:["48.10","9.2","36.2","46.7","48.10","27.1"],
  27:["48.2","26.2","35.2"],
  28:["36.1","9.2","35.2"],
  29:["goal.recover","9.2","59.2","15.4","7.1","43.1","55.3"],
  30:["53.1","47.1","35.2"],
  31:["9.5","36.2","35.2","48.5"],
  32:["13.2","42.2","54.2","36.1","14.1"],
  33:["47.1","9.2","36.3","47.3"],
  34:["54.6","36.1","35.2","9.2"],
  35:["36.1","9.2","42.2","goal.adopt","46.7"],
  36:["49.2","9.2","39.1","35.1","22.2"],
  37:["54.6","48.1","9.1","25.1","35.1","9.2","49.4","42.2","15.4","51.1","goal.observe","goal.observe"],
  38:["60.1","60.1","goal.schedule"],
  39:["3.1","36.3","3.1"],
  40:["47.1","46.7","45.4","41.3"],
  41:["9.2","40.2","45.4"],
  42:["goal.observe","51.2","35.2","46.7","45.4","goal.silence"],
  43:["29.1","35.5","44.1"],
  44:["53.1","goal.private","24.1"],
  45:["51.1","35.2","40.2","goal.learn","48.4","50.1"],
  46:["48.2","9.2","8.2","35.2","goal.adopt","47.3","42.2","48.10","35.4","goal.verify"],
  47:["33.1","35.2","40.2","46.7","49.2"],
  48:["goal.adopt","goal.adopt","9.2","goal.adopt","9.2","49.4","46.7","goal.verify","42.2","goal.adopt"],
  49:["goal.adopt","53.2","54.2","51.2","48.10","9.2","46.7","53.2","goal.schedule","37.12","goal.observe"],
  50:["51.1","45.1","goal.private","goal.private"],
  51:["48.4","49.4","goal.adopt","53.1","49.2","45.4","goal.private"],
  52:["16.1","53.1","goal.private","9.2","42.2"],
  53:["46.3","49.8","35.2","16.2","52.2"],
  54:["goal.adopt","36.1","9.2","48.5","46.7","34.1","28.1","30.2","31.2"],
  55:["29.1","goal.private","10.2"],
  56:["9.2","goal.adopt","29.1"],
  57:["goal.private","goal.private","29.1"],
  58:["48.2","8.2","goal.schedule","60.1","22.3","22.3","42.2"],
  59:["22.2","29.3","9.2","46.7"],
  60:["goal.schedule","38.2","9.2","22.2","goal.schedule"],
  61:["58.5","58.5","goal.private"],
  62:["39.1","36.1","39.1"],
  63:["29.3","44.3","goal.private"],
  64:["48.1","51.3","49.2","60.1","42.2","42.4","46.7"],
 }
 const returnNames={
  'goal.adopt':'知行 · 核对并更新原计划','goal.observe':'知行 · 核对实际结果','goal.recover':'知行 · 本人选择恢复节奏',
  'goal.verify':'知行 · 核对现实成果','goal.learn':'知行 · 保留有效经验','goal.schedule':'知行 · 核对原安排',
  'goal.private':'知行 · 保留原任务和隐私边界','goal.silence':'知行 · 尊重拒绝，不再推荐方法'
 }
 function relation(key){
  const source=lookup.get(key);if(!source)return null
  const [id,num]=key.split('.').map(Number),targetKey=receivers[id]?.[num-1]
  if(!targetKey)return null
  if(targetKey.startsWith('goal.'))return {source:key,targetKey,targetTitle:returnNames[targetKey],route:'return',note:source.note}
  const target=lookup.get(targetKey);if(!target)return null
  const native=target.id<64&&workExact(target)
  return {source:key,targetKey,targetTitle:target.name+' · '+target.title,route:native?'native':'local',command:native?workOpKey(target):target.key,mode:target.mode,note:source.note}
 }
 const edges=ids=>[...new Set(ids.filter(i=>i>=1&&i<=63))]
 const choice=(title,desc,command,ico='compass')=>item(title,desc,command,ico,'','tile')
 const original=(g,o)=>embedded&&!g.demo&&!isClosed(g)&&g.status!=='paused'&&o.id<64
 const external=g=>typeof v2Blocked==='function'&&v2Blocked(g)
 const task=g=>g.events.find(e=>e.act===g.act.id&&e.rev===g.rev&&e.stage===g.steps[g.at].name&&!e.withdrawn&&(typeof sameObject!=='function'||sameObject(g,e))&&(e.result||e.kind==='办法反馈'||e.v2Import||e.fact))
 const attempt=g=>(g.trials||[]).find(t=>t.act===g.act.id&&t.rev===g.rev&&t.bridge?.op)
 const selectedRef=o=>!o.ref||db.use
 const isPlan=o=>['why','needs','alternatives','stages','mirror','source'].includes(o.mode)
 const blockedEdit=o=>['first','cue','cuetalk','budget'].includes(o.mode)
 const oldExperiment=g=>g.experiments.find(x=>!x.feedback&&x.appliedTo===g.act.id)
 const joinName=o=>{
  const destination=relation(o.key)
  return o.name+' · '+o.title+' → '+(destination?.targetTitle||catalogue[o.to][0])
 }
 const localHint=t=>'<p class="muted slim">'+esc(t)+'</p>'
 const header=(g,o)=>contextBar(g)+origByKey(o.key)+(o.mode!=='host'&&workExact(o)&&workReady(g)?workOpButton(g,o):'')+'<p class="slim">'+esc(short(g.act.name,68))+'</p>'+
  '<div class="line wrap">'+small(joinName(o),'gray')+'</div>'+localHint(o.note+'。'+o.skip+'。')
 const homeKey=k=>'pathV2'+(k?':'+k:'')
 const guard=g=>{
  if(!allowedToAct(g)||activeHelp(g))return focusData(g)
  if(external(g))return {label:'核实当前条件',why:'当前机会的条件或时段尚未通过。先核对，再安排行动。',cmd:'flow:slot'}
  if(isLate(g.act)&&g.status==='active'&&!g.hold&&!unmet(g))return {label:'核实约定',why:'当前时间窗已过，先核实还能否继续。',cmd:'timing'}
  if(['window','declined','reject','uncertain'].includes(stateOf(g)))return focusData(g)
  return null
 }
 function blocked(g,o){
  if(!selectedRef(o))return ['选择是否启用知识参考','当前已关闭，仍可使用自己的办法。','settings']
  if(o.mode==='host')return null
  if(unmet(g)&&g.status!=='next'&&(!['ask','probe','why','rest','recover','review','diagnosis'].includes(o.mode)))return ['核查必要条件',g.act.need,'preflight']
  if(g.hold?.act===g.act.id){
   const k=g.hold.key
   if(k==='decision'&&!isPlan(o))return ['先决定是否继续','可以比较两个动机，也可以暂停。',homeKey('motive')]
   if(k==='capacity'&&!['rest','ground','recover','budget'].includes(o.mode))return ['先选择一种恢复办法','休息后再回到这一步。',homeKey('rest')]
  }
  if(g.status==='next'&&['cue','cuetalk','budget','focus','result','ground','predict','ask','probe','talk','say','skill','rest','slot','edit','forecast'].includes(o.mode))return ['先安排下一步','这次行动已有结果，保留原记录，再为新行动设置办法。','nextAct']
  if(blockedEdit(o)){
   if(g.act.started)return ['先处理进行中的行动','请先暂停计时，避免改写进行中的步骤。','live']
   if(g.status!=='next'&&oldExperiment(g)&&o.mode!=='budget')return ['先核对上次采用的改变','原试验还在等这一步的观察。','result']
  }
  return null
 }
 function entry(g){
  if(!g||isClosed(g)||g.status==='paused')return ''
  return btn('按当前情况找办法','pathV2','min','compass')
 }
 function hub(g){
  const gate=guard(g)
  if(gate)return show('先处理当前情况',contextBar(g)+choice(gate.label,gate.why,gate.cmd)+localHint('原目标与已有观察都将保留。'))
  const state=stateOf(g),fact=task(g),prev=attempt(g)
  let topic=({capacity:'rest',decision:'motive',idle:'start',next:'proof',confirm:'proof',attempted:'change',prereq:'resource',partial:'change'})[state]||state
  if(!groups[topic])topic='plan'
  let lead=''
  if(fact?.v2Import||fact?.fact){
   lead=choice('用这条观察复盘',short(fact.observed,72),homeKey('42.2'),'log')+
    choice('关联到成果标准','这条观察能说明哪一项？由你核对。','flow:from.'+fact.id,'shield')
  }else if(prev&&prev.known&&prev.effect!=='解决了'&&prev.observed&&prev.id===fact?.trial){
   lead=choice('换个条件，再试一次',short(prev.observed,60)+' · 不重复同一办法',homeKey('42.3'),'sprout')
  }else if(fact?.failedCue){
   lead=choice('保留原线索，换个反应',short(fact.failedCue.when,60),homeKey('8.2'),'clock')
  }else if(fact?.learning&&!fact.savedLesson){
   lead=choice('留下这一轮有效的做法',short(fact.observed||fact.learning.change,60),homeKey('45.4'),'sprout')
  }
  let current=focusData(g)
  if(unmet(g)&&g.status!=='next')lead=choice('先核查前提',g.act.need,'preflight')
  else if(state==='confirm')lead=choice('核实达成依据',g.standard,'flow:evidence')
  else if(state==='partial')lead=choice('从剩下的部分接着做',g.act.name,'remainder')
  else if(state==='next'&&!lead)lead=choice('为当前阶段安排行动',g.steps[g.at].name,'nextAct')
  const row=k=>chip(groups[k][0],homeKey(k),k===topic)
  const group=(name,keys)=>'<h3 class="gap">'+name+'</h3><div class="tiles slim">'+keys.map(row).join('')+'</div>'
  show('现在最需要什么？',contextBar(g)+hint(esc(short(g.act.name,80)),current.name)+lead+
   group('决定方向和安排',['motive','plan','start'])+
   group('应对外部困难',['resource','people','skill'])+
   group('照顾自己',['mind','rest','unknown'])+
   group('根据结果调整',['change','proof',...(db.use?['knowledge']:[])])+
   '<div class="ctas">'+link('先暂停','pause')+link('不采用，回原行动','close')+'</div>')
 }
 function options(g,key){
  if(key==='knowledge'&&!db.use)return show('知识参考已关闭',choice('使用自己的方法','不需要启用参考资料。','pathV2')+link('调整偏好','settings'))
  const [name,rows]=groups[key]
  const trial=attempt(g)
  const unusable=trial?.known&&trial.effect!=='解决了'?trial.bridge?.op:null
  const recent=task(g)
  const body=rows.split('|').map(row=>{
   const [id,title]=row.split(' '),o=lookup.get(id)
   if(!selectedRef(o)||id===unusable)return ''
   const stop=blocked(g,o)
   return stop?'':choice(title,o.note,homeKey(id))
  }).join('')
  const gate=unmet(g)&&g.status!=='next'?choice('核实必要条件',g.act.need,'preflight'):g.status==='next'?choice('安排下一步',g.steps[g.at].name,'nextAct'):''
  const help=!body&&g.hold?.key==='capacity'?choice('先恢复再决定','保留断点',homeKey('rest')):!body&&g.hold?.key==='decision'?choice('看我的取舍','保留原计划',homeKey('motive')):''
  let direct=''
  if(embedded&&!g.demo){
   if(key==='motive')direct=link('取回意志之镜已选路线','mirrorChoice','compass')
   if(key==='knowledge')direct=link('查知识库原文和适用范围','book','log')+link('查我的学习卡','memory')
   if(key==='change'&&db.use&&recent?.result&&!recent.tal)direct=talControls(g,recent)
   if(key==='proof')direct=link('选取原生行为记录','fieldV2:pick22','log')+link('选取自我证据','fieldV2:pick40')
  }
  show(name,contextBar(g)+hint(esc(short(recent?.observed||g.act.name,90)),recent?.observed?'这次记录':'原行动')+gate+help+body+
   '<div class="ctas">'+direct+link('换个角度','pathV2')+link('暂不处理','close')+'</div>')
 }
 function fromModule(g,id){
  const m=catalogue[id]
  if(!m)return show('此处尚无可联动的功能',contextBar(g)+link('返回','close'))
  const rows=opList.filter(o=>o.id===id)
  show(m[0],contextBar(g)+localHint(m[1]+'。'+m[2]+'。')+origModuleBlock(id)+(id<64&&workReady(g)?workLabel(id):'')+rows.map(o=>choice(o.title,
   o.mode==='host'?workOpNote(o):o.ref&&!db.use?'知识参考已关闭':o.note,homeKey(o.key))).join('')+
   link('按当前情况找办法','pathV2'))
 }


 // These buttons enter the existing, separately confirmed native or workspace flow.
 // No source contents are loaded while building this screen.
 function connectors(g,o){
  const event=task(g),host=original(g,o),self=embedded&&!g.demo
  const rows=[]
  const add=(label,cmd)=>rows.push(link(label,cmd))
  if(self){
   if(o.id===37&&g.origin)add('核对来源与回填记录','srcV2Hub')
   if(o.id===48||o.id===46||o.id===49||o.id===54||o.mode==='source'){
    if(g.origin)add('核对原目标版本','srcV2Refresh')
    if(o.mode==='source'){
     const key=({37:'todo',46:'growth',48:'mentor',49:'strategist',54:'tree',13:'task'})[o.id]
     add('选取已有目标或步骤',key?'loadSource:'+key:'importGoals')
     if(o.id===37)add('选取微软待办','loadSource:task')
    }
   }
   if(o.id===22||o.mode==='observation')add('选取行为观察记录','fieldV2:pick22')
   if(o.id===40||o.to===40)add('选取自我证据','fieldV2:pick40')
   if(o.id===35||o.to===35)add('回看改变实验室记录','fieldV2:pick35')
   if([8,9].includes(o.id))add('关联原生预案或计划','fieldV2:open')
   if(o.id===51||o.mode==='mirror')add('带入意志之镜所选动机','mirrorChoice')
   if(o.mode==='ai')add('预览准备发送的内容','ask')
   if(o.mode==='forecast')add('打开行动预测','forecast')
   if(db.use&&o.mode==='read'){
    add('自选成长知识','book')
    add('查我的学习卡','memory')
   }
   if(db.use&&event?.result&&(o.id===42||o.to===42||o.mode==='tal'))rows.push(talControls(g,event))
  }
  if(host)add(workTitles[o.id],workCmd(o.id))
  return rows.some(Boolean)?'<details class="more"><summary>选用 App 中的记录或工具</summary><div class="ctas">'+rows.join('')+'</div>'+localHint('在专项中核对带入的内容。只将本人选择的结果保留在当前行动。')+'</details>':''
 }
 function branch(g,o){
  const event=task(g)
  const next=(label,key)=>choice(label,lookup.get(key).note,homeKey(key))
  const use=(label,cmd,why)=>choice(label,why,cmd)
  const native=connectors(g,o)
  const known=event?.observed
  const real=()=>g.status==='next'?use('回看这次记录','tab:log','已经记录的行动不重复计入。'):use('我来填写实际结果','result','分开记录完成、部分完成、等待和未启动。')
  const review=()=>next('用已有事实复盘','42.2')
  const cases={
   needs:()=>next('怕辜负他人的期待','1.2')+next('我愿意，只缺把握','47.1')+next('我需要有人配合','2.1')+use('我还没准备好','pause','先保留目标，稍后由我决定。'),
   diagnosis:()=>next('必要条件还没有落实','49.2')+next('想做，但到点没开始','25.1')+next('条件具备，做起来却不会','26.3')+next('对原决定有疑问','11.1')+next('已经试过，只有解释没有依据','7.1'),
   recover:()=>next('想减少本次用时','29.2')+next('需要一个恢复时段','13.4')+next('我需要请求帮助','2.1')+use('先暂停','pause','恢复后再核实原来的安排。'),
   alternatives:()=>use('换一个时段','editAct','保留原任务，改期后重新核实条件。')+next('试用另一种资源','7.2')+next('重新比较路线','49.4')+use('改换这次机会','flow:object','保留目标，原对象的证据留在历史。'),
   result:()=>real()+(known?review():''),
   slot:()=>use('核实时间和行动条件','flow:slot','对照现有约定，核实可用时间。')+use('只调整本次时间','editAct','保留当前行动和已知限制。'),
   edit:()=>use('编辑当前行动','editAct','先核对日期、起步动作、必须条件和完成信号。'),
   focus:()=>use(g.act.started?'回到本次专注':'开始计时',g.act.started?'live':'start','投入时间和最终成果分别记录。'),
   criteria:()=>use('核对或修改标准','edit','每行只写一个能核查的必要事实。')+use('选择验收方式','flow:mode','一次性、探索和持续目标分别核验。'),
   stages:()=>use('调整现有阶段','changePlan','每一行写一个交付物。只沿用内容与对象都未变的阶段。')+next('想换一条路线','49.4'),
   observation:()=>real()+review()+use('核对已有证据','flow:evidence','区分已经做了什么、外界怎样回应、还有哪些条件不确定。'),
   evidence:()=>use('查看每一项的依据','flow:evidence','同一目标、对象与版本下，核实尚缺的事实。')+review(),
   gate:()=>use('选择核验方式','flow:mode','单次、探索和维持各有不同的完成依据。')+use('对照事实','flow:evidence','只核实结果，不自动宣布达成。'),
   learn:()=>{
    if(!event?.learning||event.savedLesson)return localHint('这一轮尚无可提炼的新效果。要有一次已试过且有帮助的实际观察，才建议留下方法。')+
      (eligibleTips(g).length?use('回看已保存的做法','lessons','核对适用情境或停止推荐。'):'')+review()
    return use('保留做法，注明适用条件','remember:'+event.id,short(event.learning.evidence,95))
   },
   ledger:()=>use('核对已发生的协作','flow:ledger','查看对应的行动和计划版本，原生回执以各来源记录为准。'),
   tal:()=>review(),
   alerts:()=>use('核实关键时刻','flow:slot','先核对时段和条件。')+
    (embedded&&!g.demo?use(g.alerts?'关闭目标提醒':'申请开启目标提醒','alerts','仅调整本目标的知行提醒。语音闹钟请在原页单独核对。'):''),
   host:()=>workOpButton(g,o),
   source:()=>localHint('从已有来源核对记录。选择内容并确认后才会带入。')+(!native?localHint('请在 App 中切换至本人目标后选取。'):''),
   ai:()=>next('使用本地路线','49.4'),
   forecast:()=>next('我自己写一个可核对的预期','14.1'),
   mirror:()=>next('我自己写下取舍','11.1'),
   silence:()=>use('本次不采用','close','保留原有安排。')+use('管理参考偏好','settings','可关闭知识参考，不影响当前行动。')
  }
  const render=cases[o.mode]
  if(!render)return false
  show(o.title,header(g,o)+localHint('这里只提供当前可用的处理方式，外部记录须另行选取。')+(known?hint(esc(short(known,100)),'本次观察'):'')+render()+(o.mode==='host'?'':native)+
    '<div class="ctas">'+link('换个角度','pathV2')+link('回原行动','close')+'</div>')
  return true
 }

 // Operation-specific wording describes the next real move, not a generic note.
 // The four columns are situation, action, observation prompt, and example.
 const custom={
  '1.2':['哪一点是我自己愿意的？','谁的期待让我感到压力？（可选）'],
  '1.3':['什么条件下我愿意先试一下？','我自己愿意开始的最小动作'],
  '2.1':['哪件事需要别人确认？','我可以请谁、通过什么方式核实？','谁答复了？哪些条件仍不明确？'],
  '2.2':['我的边界是什么？','请把请求或拒绝试说成一句话。','我实际说了什么？对方有没有明确答复？','今天我能完成初稿，明天能否再给审核意见？'],
  '2.3':['出现哪种反应时我要停止或说明边界？','当时我能说或做什么？'],
  '3.1':['对方可能如何回应？','这时我想怎样回应或结束对话？','实际交流与预演有哪些不同？'],
  '3.2':['希望澄清哪一件事？','我准备实际表达的一句话','是否开口、对方怎样回复，分别记下。'],
  '4.1':['目前要求自己遵守什么？','我不再认同的部分（可选）'],
  '6.1':['这种反应可能在保护什么？','怎样查明还有没有外部限制？','看到哪些支持或不支持原解释的事实？'],
  '7.1':['我对这件事的解释或预测','可以怎样查证，避免拿猜想当事实？','哪些是观察，哪些仍是推测？'],
  '7.2':['可用的支持或资源','怎么核实它现在能否使用？','是否真有资源可用？实际限制是什么？'],
  '8.1':['预见什么阻碍时会动摇？','遇见时先做什么？'],
  '10.2':['什么时候想稍停一下？','我愿意做的短练习','回来后愿意开始、缩小动作，还是休息？','看一眼脚下和面前的物件，再决定下一步'],
  '11.3':['哪个未知数会改变我的选择？','做一次小而可逆的尝试','实际代价和结果是否值得继续？'],
  '13.2':['我担心第一版会怎样？','选择一次低风险检查','缺少必要证据，还是已经够用？'],
  '13.3':['初版最少要保留的要求','先做出怎样的小样？','','写一条能交给同伴复现的用例'],
  '14.2':['最影响开头的一项干扰','开始前我只清除这一项','','把手机放到另一个房间'],
  '18.1':['这种感受常出现在什么场合？（不用写隐私）','在安全的前提下，下一步自己可以做什么？','感受仍在时，有没有完成自己选的这一步？'],
  '18.2':['准备退出前，我能识别什么信号？','此时能做的一个选择'],
  '25.1':['出现什么情况时最容易分心？','我的第一个身体动作','','坐起，双脚落地'],
  '26.3':['具体卡在哪个步骤？','想照着练哪一个例子？','合上范例后能独立做到哪一步？'],
  '33.3':['最容易回避哪个场景？','只演练其中哪一个动作？','从排练回到现实后，实际做到了哪一步？'],
  '36.2':['眼下要产出的东西','我能立刻开始的一个动作','','先写下一个测试步骤和预期结果'],
  '36.4':['上次独立操作时卡在哪里？','这一次只改哪个练习条件？','能否独立做过上次卡住的那一步？'],
  '37.6':['原任务要求保留什么？','先做一个可检查的最小版本'],
  '40.1':['把对自己的标签改成一次具体预测','我准备怎样检验这个预测？','有哪些反例？一次结果只说明这一次。'],
  '42.3':['上一次的做法或观察','这次只改变哪一个条件？','什么可观察结果能判断这项改变有用？'],
  '47.1':['我担心会出现什么具体结果？','我自愿尝试的一个小动作','真实反馈是否支持原判断？','不看稿试讲一条缺陷，记录卡住的位置'],
  '48.5':['本次要保留的交付要求','第一步缩小到什么程度？','','打开报告，只填一组前置数据'],
  '49.2':['哪条必要条件还没有核实？','去哪里、怎样核实它？','是否满足这条条件？依据是什么？'],
  '51.4':['什么新事实有可能推翻原先的判断？','到哪里查证？','该路线还能满足我的条件吗？'],
  '54.2':['资料名称与位置','我想采用的一个具体做法','用到哪里算有效？出现什么情况就停止？']
 }


 const forms={
  first:['保留的要求或使用情境','原行动的第一小步'],
  cue:['如果出现这个情境','我就先做这个动作'],
  cuetalk:['在哪种情况下要表达边界？','明确一句回应或退出条件'],
  budget:['本次必须保留的部分','本次可用分钟（只调本次）'],
  why:['我认同的理由','我也在乎的代价或顾虑（可选）'],
  predict:['这次想验证的一个具体判断','我愿意做的安全小尝试','看什么事实能支持或推翻这个判断？'],
  probe:['还缺的事实','我能查证的一个动作','什么信息可以区分不同解释？'],
  ask:['需要对方确认的事','由我提出的具体请求','对方有没有回应？未收到回复时保留等待。'],
  talk:['想练习的处境','想先练习的一句话','预演和真实表达分开记录。'],
  say:['我能承担的部分','现实中准备表达的话或行动','是否真正表达？有答复还是仍在等待？'],
  skill:['这一轮只练哪一步？','准备用什么示例练习？','不看范例，能独立做到哪一步？'],
  rest:['我想回来看哪一步？','我选择的恢复方式','恢复后能否继续，还是需要减量或暂停？'],
  ground:['我主动选择的情境','我想先试的当下练习','练后重新决定要不要继续。'],
  change:['原来的做法','本次只换一个变量','用哪一项观察对比前后结果？'],
  read:['我选择的出处和适用情境','这次只采用的一个做法','通过什么结果判断这次有没有用？']
 }
 const snapshot=g=>JSON.stringify([stampScope(g),g.act.name,g.act.first,g.act.proof,g.act.need,g.act.checked,g.act.started,g.act.date,g.act.time,g.act.mins,g.status,g.standard,g.events[0]?.id,g.fulfil?.objectId,g.fulfil?.contract])
 function draft(g,o,f={},transfer=null){
  const [xLabel,yLabel,testLabel,example]=custom[o.key]||forms[o.mode]
  const a=g.act, m=o.mode, fact=task(g)
  const prior=m==='cue'?fact?.failedCue?.when||a.ifThen?.when:
    m==='first'?a.proof||g.standard:m==='change'?fact?.observed||a.first||a.name:
    m==='rest'?a.name:m==='why'?g.policy?.reason:m==='probe'?unmet(g)?a.need:'':m==='budget'?a.proof||a.name:''
  const x=f.x??transfer?.x??prior??'',y=f.y??transfer?.y??(m==='budget'?a.mins:m==='why'?g.policy?.cost||'':'')
  const details=m==='why'?
   field('pathRule','我决定保留的必要条件，也会用于核验',f.rule??g.policy?.rule??'','如单程通勤不超过30分钟')+
   selector('pathMode','下一步想怎样决定？',[['verify','先核实'],['compare','比较不同选项'],['sample','先试小样']],f.mode||g.policy?.mode)+
   localHint('选择路线后再确认是否更新。也可以完全不采用。'):
   ['change','read'].includes(m)?field('pathTest',testLabel,f.test??transfer?.test??'',a.proof||'填写可观察的差异'):''
  const note=['change','read'].includes(m)?'先起草下一轮，保存行动时才建立试验。':m==='why'?'新路线须本人确认。':'先预览，再决定是否采用。'
  pending={pathV2:{o,initial:snapshot(g),transfer}}
  show(o.title,header(g,o)+transferNotice(transfer)+
   field('pathX',xLabel,x,'按自己实际情况填写','area')+
   field('pathY',yLabel,y,example||'只选一个具体做法',m==='budget'?'number':'area')+
   details+localHint('知行本地练习 · '+note)+connectors(g,o),'预览影响','pathV2Preview',transfer?'返回原结果':'不采用',transfer?'workView:'+transfer.id:'close')
 }
 function transferNotice(t){
  return t?hint('只带入这次要用的内容。可以改写或放弃，原记录会保留。','来自 · '+esc(t.title||workName(t.module))):''
 }
 function open(g,o){
  const b=blocked(g,o)
  if(b)return show('先核对当前安排',contextBar(g)+choice(...b)+link('回到原行动','close'))
  if(branch(g,o))return
  if(o.mode==='review')return reviewFrom(g,o)
  draft(g,o)
 }

 // Keep a single review record. The originating operation chooses the missing
 // question, never overwriting the user's existing fact or expected result.
 const reviewQuestions={
  '3.4':'实际说了什么？收到什么回复？尚未答复就留下等待。',
  '4.4':'留下了什么作品？这次用了什么具体做法？',
  '5.4':'换一种反应后，现场发生了什么变化？',
  '7.4':'采取什么行动后，情况改善、没有变化或仍不确定？',
  '10.4':'履行了哪一部分承诺？实际代价多大？',
  '14.3':'哪些观察符合预测？哪些反例需要保留？',
  '14.4':'休息多久后重新开始？当时有哪些条件不同？',
  '15.2':'实际完成了多少？当时有哪些可重复的条件？',
  '15.3':'哪些要求已经满足，哪些还缺条件？',
  '16.1':'与原承诺对应的实际动作、时间或产物是什么？',
  '17.2':'试过相反做法后，实际发生了什么？',
  '17.4':'换了方法后，实际行动与承诺的差距有变化吗？',
  '18.4':'这次真正做了哪件事？不需要给自己定性。',
  '22.4':'是尚未启动、被打断，还是已经交付？实际进展是什么？',
  '25.2':'练了哪一个起步动作？现实中的任务启动了吗？',
  '26.4':'本阶段交付了什么？还要谁来验收？',
  '32.2':'哪项练习真的做过？练习后有实际提交吗？',
  '33.4':'排练后在现实中做了什么？结果能支持原判断吗？',
  '35.3':'原先只改了哪个条件？怎样发现这次没有效果？',
  '35.5':'在什么条件下看到了什么结果？证据足够吗？',
  '36.5':'练习、独立操作和实际交付分别进行到哪一步？',
  '37.8':'已有任务实际卡在哪一步？任务状态和现实结果分别如何？',
  '40.4':'哪些部分由自己完成？哪些条件取决于别人？',
  '41.2':'自己做出的选择是什么？反馈和选择分开记录。',
  '42.2':'刚才实际发生了什么？只记事实也可以。',
  '42.4':'这次是否真的用了改变后的方法？看到什么差异？',
  '43.2':'只写本人愿意分享的前后差异，不用抄录情绪记录。',
  '45.3':'当时有哪些条件？自己做了什么？对方怎样回应？',
  '46.6':'原先预计会发生什么？实际发生了什么？',
  '46.7':'本次证据支持了什么？哪一项还需要补充？',
  '47.4':'原判断和现在的判断有哪些差异？依据是什么？',
  '48.9':'上轮实际完成到哪里？还缺哪项结果？',
  '52.1':'承诺在哪个时限完成？当时实际做到了什么？',
  '52.5':'这次质疑具体帮助了哪一步，还是增加了负担？',
  '53.2':'出现了哪些可以查证的新事实？原先预测如何？',
  '53.4':'停在想做、决定、开始还是交付？观察到了什么？',
  '54.5':'离开材料后真正做到哪一步？省略积分或奖励。',
  '58.7':'投入了多长时间？产生了什么实际产物？',
  '59.4':'仅保留与本目标直接相关且愿意共享的事实。',
  '60.4':'提醒是否响起？有没有回应？实际开始了吗？'
 }
 function reviewFrom(g,o){
  const e=task(g)
  pending={reviewBridge:attachment(g,o)}
  review(e?.id||'no-current-observation')
  const label=$('#actual')?.closest?.('label')?.querySelector('.label')
  if(label&&reviewQuestions[o.key])label.textContent=reviewQuestions[o.key]
  D.querySelector('.sheetBody')?.insertAdjacentHTML?.('afterbegin',hint(esc(o.note),o.title)+
   localHint('知行本地复盘 · 沿用当前行动与观察，只有保存后才进入历程。')+connectors(g,o))
 }


 function attachment(g,o,more=[]){
  const transfer=pending.pathV2?.o===o?pending.pathV2.transfer:null
  return {...stampScope(g),op:o.key,label:o.title+' · '+o.key,source:transfer?.source||task(g)?.id,
   ids:edges([...(transfer?[transfer.module]:[]),o.id,o.to,...more])}
 }
 function active(g){
  const p=pending.pathV2
  if(!p||p.initial!==snapshot(g)||guard(g)||blocked(g,p.o))return null
  if(p.transfer){
   const current=workLocalInput(g,p.o.key,p.transfer.id,guideAvailability(g),true)
   if(!current||JSON.stringify(current)!==JSON.stringify(p.transfer))return null
  }
  return p
 }
 function preview(g,p){
  const f={x:v('pathX'),y:v('pathY'),test:v('pathTest'),rule:v('pathRule'),mode:v('pathMode')}
  const o=p.o,m=o.mode
  if(!f.x||m!=='why'&&!f.y)return fail('请补充一个具体情况和做法。')
  if(m==='why'&&!f.rule)return fail('请写下决定保留的条件，或选择不采用。')
  if(['change','read'].includes(m)&&!f.test)return fail('请注明本次如何验证。')
  if(m==='budget'&&(!Number.isInteger(+f.y)||+f.y<1||+f.y>1440))return fail('请输入 1 到 1440 之间的整分钟。')
  const a=g.act
  const bridge=attachment(g,o)
  if(m==='why'){
   // The legacy policy builder takes the decision through #51 before #48.
   bridge.ids=edges([...bridge.ids,51,48])
   return routeList('switch',asPolicy(f.rule,f.mode,51,{reason:f.x,cost:f.y}),bridge)
  }
  if(!['first','cue','cuetalk','budget','change','read'].includes(m))return prepareTrial(g,p,f)
  const isCue=['cue','cuetalk'].includes(m),experiment=['change','read'].includes(m)
  const step=isCue?'如果'+f.x+'，我就'+f.y:m==='budget'?f.y+' 分钟':f.y
  const before=m==='budget'?a.mins+' 分钟':experiment?f.x:a.first||a.name
  const title=experiment?'准备下一次试验':g.status==='next'?'起草下一步':'更新当前行动'
  const info=experiment?'原行动和本次事实保留。下一步还可编辑日期、时间和完成信号。':
   g.status==='next'?'这次行动已经留下结果，将起草下一次行动。':
   a.ifThen&&m!=='budget'?'采用后将替换原预案。原行动和完成要求保留。':'原行动和完成要求保留。不会标为完成或新增同名任务。'
  p.f=f
  show(title,header(g,o)+transferNotice(p.transfer)+
   '<div class="flowsteps"><div><small>原来</small><p>'+esc(before)+'</p></div><div><small>采用后</small><p>'+esc(step)+'</p></div></div>'+
   hint(esc(f.test||a.proof||g.standard),'要核实的结果')+localHint(info)+'<div id="conflict"></div>'+link('不采用',p.transfer?'workView:'+p.transfer.id:'close'),
   experiment||g.status==='next'?'继续安排':'确认修改','pathV2Apply','修改内容','pathV2Back')
 }
 function prepareTrial(g,p,f){
  const {o}=p,m=o.mode
  const [,,test]=custom[o.key]||forms[m]
  const k=({rest:'rest',ground:'rest',predict:'mind',probe:'resource',ask:'people',talk:'people',say:'people',skill:'skill'})[m]
  const step=({talk:'先练习一句话，是否实际表达再由我选择。',skill:'先照着示例练「'+f.x+'」，再合上范例独立试一次。',ask:'由我决定是否提出请求。'})[m]||''
  p.f=f
  const b=attachment(g,o,[22])
  const previous=g.remaining?.act===g.act.id?g.remaining:null
  const h={k,title:o.title,step:step+f.y,test:p.transfer?.test||test||'记录实际效果。',ids:b.ids,code:m==='rest'||m==='ground'?'rest-time':'path-'+o.key,
    prediction:m==='predict'?f.x:'',bridge:b}
  const picks=[...new Set([k,...(previous?.picks||[])])]
  draftHelp={act:g.act.id,picks,origin:b.source,fact:f.x,original:previous?.original||f.x,pool:[h]}
  chooseProposal(0)
  if(m==='predict')$('#tryCue').value='下一次准备做「'+short(g.act.name,54)+'」时'
  const back=D.querySelector('.sheetFoot button')
  if(back)back.dataset.go='pathV2Back'
  const adopt=D.querySelector('.sheetFoot .primary')
  if(adopt)adopt.dataset.go='pathV2Use'
 }
 function apply(g,p){
  if(!p.f)return fail('请先预览。')
  const {o,f}=p,m=o.mode,a=g.act
  if(['change','read'].includes(m)||g.status==='next'){
   const b={...attachment(g,o,[35,9]),baseline:f.x,change:f.y,test:f.test||a.proof||g.standard}
   if(m==='read')b.reference={id:'method-'+o.key,title:o.name,source:f.x}
   pending={changeBridge:b,...(p.transfer?{pathV2:p}:{})}
   nextAct('nextAct',g.status==='next'?g.steps[g.at].name:a.name,'原来 · '+f.x+'。这次核对 · '+b.test)
   $('#af').value=f.y
   $('#ap').value=g.status==='next'?'':a.proof||''
   return
  }
  const prior=a.first||a.name
  if(m==='budget'){
   if(!confirmSlot({...a,mins:+f.y}))return
   const old=a.mins
   a.mins=+f.y
   const b=attachment(g,o,[9])
   recordBridge(g,b,f.x+' · '+old+' → '+a.mins+' 分钟',b.source)
  }else{
   const cue=m==='cue'||m==='cuetalk'
   const next=cue?'如果'+f.x+'，我就'+f.y:f.y
   if(cue)a.ifThen={when:f.x,response:f.y,text:next}
   else delete a.ifThen
   a.first=next
   if(!a.travel)a.cue=next
   const b=attachment(g,o,cue?[8,9]:[9])
   const event=recordBridge(g,b,(cue?'':f.x+' · ')+prior+' → '+next,b.source)
   if(p.transfer)event.appliedReceipt=p.transfer.id
  }
  if(m==='budget'&&g.hold?.act===a.id&&g.hold.key==='capacity')delete g.hold
  if(g.status==='blocked'&&!g.hold){g.status='active';a.elapsed=0}
  finish('已放进原行动，等你回填实际结果','today')
 }
 function dispatch(cmd,key){
  if(cmd==='saveAction'&&pending.pathV2?.transfer&&pending.changeBridge&&!active(goal())){
   fail('行动或来源已变化，请回到当前行动重新选择。')
   return true
  }
  if(!cmd.startsWith('pathV2'))return false
  const g=goal()
  if(!g)return true
  if(cmd==='pathV2'){
   key=(key||'').replace(/^0(?=[1-9]\.)/,'')
   if(key.includes('@')){
    const match=/^(\d+\.\d+)@([1-9]\d*)$/.exec(key)
    const transfer=match&&workLocalInput(g,match[1],Number(match[2]),guideAvailability(g),true)
    if(!transfer)fail('这条结果无法带入此操作。请回到当前行动重新选择。')
    else draft(g,lookup.get(match[1]),{},transfer)
    return true
   }
   const operation=lookup.get(key)
   if(/^m\d+$/.test(key))fromModule(g,+key.slice(1))
   // Where an existing specialist port is available, enter it directly from
   // the current plan instead of first recreating its practice in a second form.
   // Preparation is read-only; the native page owns permission and submission.
   else if(operation&&workReady(g)&&workExact(operation)&&
       (operation.mode==='host'||!guard(g)&&!blocked(g,operation))){
     doWork(workOpKey(operation)).catch(handleError)
   }
   else if(operation?.mode==='host')open(g,operation)
   else if(operation&&workReady(g)&&workExact(operation)&&(guard(g)||blocked(g,operation)))show(operation.title,contextBar(g)+workOpButton(g,operation)+link('返回当前行动','tab:today'))
   else if(guard(g))hub(g)
   else if(operation)open(g,operation)
   else if(Object.hasOwn(groups,key))options(g,key)
   else hub(g)
   return true
  }
  const p=active(g)
  if(!p){fail('行动、来源或条件已变化。请回到当前行动重新选择。');return true}
  if(cmd==='pathV2Back')draft(g,p.o,p.f,p.transfer)
  if(cmd==='pathV2Preview')preview(g,p)
  if(cmd==='pathV2Apply')apply(g,p)
  if(cmd==='pathV2Use'&&draftHelp?.act===g.act.id&&draftHelp.pool?.[0].bridge?.op===p.o.key){
   if(!guardRoute('useProposal'))useProposal()
  }
  return true
 }
 function continueApplied(g,e){
  if(!e?.operation||e.rev!==g.rev||e.act!==g.act.id||!sameObject(g,e)||e.withdrawn)return null
  const r=relation(e.operation)
  if(!r||r.route==='return'||guard(g))return null
  const receiver=lookup.get(r.targetKey),state=stateOf(g)
  if(!receiver||blocked(g,receiver))return null
  // An applied proposal is not proof an action happened. Result-dependent
  // receivers appear only after the real event is available.
  if(['review','result','observation','evidence','learn','gate'].includes(receiver.mode)&&!task(g)?.result)return null
  if(['change','predict','skill','probe','ask','talk','say','recover','rest','ground'].includes(receiver.mode)&&state==='ready')return null
  return r
 }
 function recommendationAllowed(g,key){
  const o=lookup.get(key)
  if(!o||!workReady(g)||o.ref&&!db.use||blocked(g,o))return false
  const state=stateOf(g)
  if(['paused','done','ended','wait','pending','verify','declined','reject'].includes(state))return false
  const gate=guard(g)
  if(!gate)return true
  // A guarded action can only suggest an already allowed exact specialist,
  // never bypass the workflow's real state or required prerequisite.
  if(!workExact(o))return false
  return workStage(g).ops.some(k=>k===workOpKey(o)||k===o.id+'.work')
 }
 // Build once per ranking. Local operations use the same preconditions as
 // their actual preview and apply pages, even if the model suggests otherwise.
 function localBlocker(g){
  const gate=guard(g)
  return o=>gate?.label||blocked(g,o)?.[0]||''
 }
 return {entry,dispatch,targets:()=>opList.filter(o=>o.id<64&&workExact(o)),relation,continueApplied,recommendationAllowed,localBlocker,describe:key=>lookup.get(key)||null,operations:()=>opList.map(o=>({...o}))}
})()
function pathDispatch(cmd,key){return goalPathways.dispatch(cmd,key)}
function pathTools(g){return goalPathways.entry(g)}
