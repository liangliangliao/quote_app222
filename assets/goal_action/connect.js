'use strict'
// Numeric IDs 1–41 are drawer items, 42–63 are Discovery items in the inventory.
const points={
 aim:['目标','我想要什么现实结果','选择理由、可验证的结果和限制','编辑目标，确认标准','edit','flag','plan',[1,4,12,26,27,45,58]],
 plan:['计划','哪些路线值得走','比较资源与代价，选择一份阶段计划','比较路线','plan','route','act',[48,49,51,37]],
 act:['行动','下一步怎样开始','确定时间、第一步、交付物和备选动作','安排这一行动','editAct','play','fact',[8,9,25,54,60]],
 fact:['反馈','现实中发生了什么','一次记录，区分实际尝试、未开始和等待','记录现实结果','result','pen','check',[22,46,53,40]],
 check:['兑现','达到最初标准了吗','比对实际产出与标准。由你确认，或继续调整','核对目标','complete','flag','grow',[46,45,40,26]],
 motive:['重新选择','要不要继续','比较当前动机、代价和边界，允许改道或暂停','比较动机','mirror','compass','plan',[51,11,1,12,4,45]],
 start:['启动','想做却迟迟没开始','把意图转成一个有触发条件的动作','解决启动困难','guide:start','play','act',[25,8,9,54,60]],
 mind:['信念与自尊','害怕失败、评价或做得不够好','把担心写成可检验的预测，用一次小尝试找证据','检验一次想法','guide:mind','heart','fact',[7,14,15,18,33,41,47,52,40,32]],
 rest:['恢复','疲惫、失望或压力太大','先恢复，再决定继续、减量或暂停','先照顾状态','guide:rest','leaf','act',[43,29,59,10,13,7,18,41]],
 skill:['方法与技能','不知道怎么做','找到一个范例，模仿一小步，再脱离范例验证','补足一个方法','guide:skill','bulb','act',[49,36,54,48,31]],
 resource:['现实条件','缺时间、工具、交通或信息','核实一个前提，改变条件或换用替代方案','处理外部条件','guide:resource','clock','plan',[37,49,48,9,5]],
 people:['沟通与边界','需要配合、被拒绝或被打断','明确请求与界限，演练后再联系，等待期间能继续行动','准备一次沟通','guide:people','msg','fact',[2,3,5,39,37]],
 unknown:['查明原因','多种因素交织，暂时说不清','将观察、推测和未知分开，先验证区分度最大的一项','核实一条判断','guide:unknown','search','fact',[5,6,16,17,22,53,52,40]],
 review:['失败复盘','哪里偏离了预期','沿用同一结果，对照事实和预期，再选择改变或保留','复盘最近一次','review','log','change',[42,32,13,16,17,46,53]],
 change:['改变与验证','这次只换一个条件','将改变带进下一次行动，比较实际效果','设计一次改变','guide:change','sprout','fact',[34,35,55,36,40,45,46]],
 grow:['保留经验','下次还可以怎么做','把有用的做法及适用条件留给下一次，保留无效记录','查看实际经历','log','sprout','plan',[45,40,53,24,44,50,46,51]],
 learn:['选用知识','有没有值得试的观点','选一条观点，转成当前动作，再看它是否有帮助','选择参考方法','method','log','act',[27,28,30,31,36,54,32,34,29]],
 separate:['自选支持','按需参考与恢复','自己选择知识练习、记录和恢复安排。私人资料和测评分数默认留在原功能。','查看范围','index','layers','',[19,20,21,23,38,56,57,61,62,63]]
}
const mainLine=['aim','plan','act','fact','check']
const helpGroups=[['内在困扰',['start','mind','rest','motive']],['外部困难',['resource','skill','people']],['原因交织',['unknown','change']]]
const sourceName=id=>modules[id-1][0]
const names=ids=>ids.map(sourceName).join(' · ')
const sources=ids=>`<div class="sourceRow">${ids.map(id=>`<button type="button" data-go="${typeof workReady==='function'&&workReady(goal())&&workTitles[id]?workCmd(id):'module:'+(id-1)}">${esc(sourceName(id))}</button>`).join('')}</div>`
const sourceList=k=>points[k][7]
const cue=k=>points[k][0]
const short=(s,n=32)=>s.length>n?s.slice(0,n-1)+'…':s
function contextBar(g){
 return `<div class="caseGoal">${icon('flag',16)}<span>${esc(g.title)}</span>${icon('down',14)}<strong>${esc(g.steps[g.at].name)}</strong></div>`
}


// Each method gives a different operation, a check and a set of contributing functions.
// The draft is always local. Only the user's confirmation creates a linked attempt.
function proposals(k,g,base){
 let a=short(base.name,23),first=short(base.first||'把这件事需要的第一样东西准备好。',64)
 const job=/岗位|招聘|简历|面试|报到|到岗|投递/.test(a), study=/用例|测试报告|断言|边界值/.test(a)
 const send=/投递|简历/.test(a), depart=/面试|报到|到岗|出发|体检/.test(a)

 if(!base.first&&send)first='打开收藏的一个岗位，先核对一条要求。'
 if(!base.first&&study)first='打开练习文档，先写下第一条输入。'
 const methodsByProblem={
 start:[
 ['只做最小的一步','先把开始的难度降下来，做完再决定是否继续。',first,'两分钟内是否实际开始，做到了哪里？',[25,54,9]],
 ['给分心准备一个动作','让执行的时机明确。','如果我又想先看别的，就先把无关页面关掉，再做「'+a+'」的第一步。','触发时是否做了约定的第一步？',[8,25,9]]
 ],
 mind:[
 ['验证担心是否成立','不要求先相信自己。选择一次低风险尝试。',send?'打开一个合适的岗位，只对照一条要求，写出自己做过的对应工作。':study?'先写一个正常输入的预期结果，拿需求原文核对一次。':'给「'+a+'」做一个不公开的小样，实际对照一条要求。','记录一条支持或不支持这份担心的事实。',[33,22,47,40]],
 ['先做一个允许出错的版本','暂缓评价质量，保留修改的机会。',send?'先写一句真实项目经历，暂不发送。':'给「'+a+'」留下一份能修改的草稿。','是否留下可修改的第一版，具体还需补哪一点？',[32,9]],
 ['重新划清责任','分开他人的评价和自己能做的事。','写下一件我能控制的事，再写一件由别人决定的事。','选出今天自己能负责的一个动作。',[41,9]]
 ],
 rest:[
 ['先恢复，再看状态','允许自己此刻停下来。','离开眼前的任务，选一个舒服的姿势休息一会儿。','现在适合继续、减量还是再休息？',[29,59]],
 ['带着现在的感受做一点','只在自己愿意、条件允许时尝试。','用一句话描述此刻的感受。如果愿意，只做「'+a+'」的准备工作。','记录自己愿意承担的工作量，或选择暂停。',[10,7,18,13]]
 ],
 motive:[
 ['把两个动机放在一起','看看继续和停下分别保护了什么。','分别写下继续和暂缓「'+a+'」的一个理由，考虑各自明天的代价。','我更愿意继续、调整路线，还是暂停？',[11,51]],
 ['重选自己认可的条件','原来的承诺也可以修改。','假如不必向别人证明什么，写下我仍想要的结果和不能接受的代价。','这个方向还值得我继续吗？哪项条件需要改？',[12,4,26]]
 ],
 skill:[
 ['照着一个范例做一遍','先做出第一份可以比较的东西。',study?'找一条样例，用自己的输入重新写出预期结果。':send?'查看岗位描述，把其中一个要求改写成自己能用真实经历证明的句子。':'找一份「'+a+'」的可靠示例，只模仿第一个操作。','离开示例，自己能复现哪一步？',[36,54]],
 ['先找到缺的那一步','从结果倒推，针对性补一项技能。','对照完成依据，圈出第一个不会的步骤，查一份说明后实际试一次。','对照原标准记录已掌握的部分与剩余疑问。',[49,48,54]]
 ],
 resource:[
 ['核实一个关键前提','只查会改变下一步选择的信息。',depart?'对照原通知核实地点、截止时间和所需材料。':job?'打开岗位原始说明，核对一个影响我是否继续的条件。':'查一份原始说明，确认「'+a+'」缺少的条件是否真的必需。','记下信息来源和结论，仍未知就注明未知。',[37,49]],
 ['先用替代条件试一次','保留原验收标准，改变使用的资源。',depart?'核实另一个能到达的时段或路线。需要改期时，先向对方确认。':'选一个现成可用的替代工具或时间段，试做最小部分。','替代办法是否可行？还有哪些条件没有满足？',[49,48,9]],
 ['倒推出发时间','用确认的时间计算，跨日也会提示。','核实到达时间、路程和缓冲，再算最迟出发时间。','核对时间是否可行，来不及就换方案。',[49,9]]
 ],
 people:[
 ['提出一个能答复的问题','先预演，再自行决定是否发送。',job?'写好并核对一句话：“您好，想确认一下这个岗位的具体安排，方便补充一下吗？”':'先写一句明确请求，说明希望对方确认的事和期望的时间。','是否联系，对方怎样答复？没回复就约定回看时间。',[3,22]],
 ['准备不依赖答复的备选','尊重对方选择，先把自己能做的部分做好。',send?'再筛选一个合适岗位，记录它的匹配点。':'写下自己能接受的界限，准备一个不需要对方配合的动作。','有无可独立推进的步骤？',[5,49]]
 ],
 unknown:[
 ['先分清事实和推测','避免把一个猜测当作失败原因。','写下一件实际发生的事，再查证最能区分两种解释的一个条件。','哪些有证据，哪些仍然不清楚？',[22,53]],
 ['回到发生变化的那一刻','对照原计划，找出偏离的第一步。','回忆「'+a+'」原定怎么做，记录最早发生变化的时刻。','能否找到一个值得先改的条件？',[22,53]]
 ],
 change:[
 ['只改变启动条件','其余尽量保持不变。','开始前把所需物品放在手边，到约定时间先做「'+a+'」的第一步。','和上次相比，这次是否更容易开始？',[42,34,35,8]],
 ['换一种得到反馈的方法','尽早发现问题，节省重复投入。','先交付一个很小的样例，按照一项明确要求核对，再决定是否继续。','原来的问题是否再次出现？记录真实差异。',[35,40]]
 ]}
 let list=methodsByProblem[k].map(([title,why,step,test,ids],i)=>({title,why,step,test,ids,k,code:k+'-'+i}))
 if(k==='change'&&g.experiments.find(e=>!e.feedback&&(e.appliedTo||e.act)===g.act.id)){
 let x=g.experiments.find(e=>!e.feedback&&(e.appliedTo||e.act)===g.act.id)
 list.unshift({title:'试试复盘时选的改变',why:x.change,step:x.change,test:x.test,ids:[42,35,40],k,code:'change-'+x.id,xid:x.id})
 }
 return list
}
function activeHelp(g){
 const h=g.help
 return h&&h.act===g.act.id&&!isClosed(g)&&g.status!=='paused'?h:null
}
function lastFact(g){
 return g.events.find(e=>e.act===g.act.id&&e.result)
}
function rootInfo(g){
 const f=lastFact(g)
 return f?[f.kind,f.observed].filter(Boolean).join(' · '):''
}
function currentStage(g){
 if(isClosed(g))return 'check'
 if(g.status==='next'||g.status==='wait'||g.status==='blocked'||activeHelp(g)||waitingCase(g))return 'fact'
 return 'act'
}
function handoff(k,g){
 const f=g.events.find(e=>e.act===g.act.id&&(e.result||e.kind==='办法反馈')),end=g.events.find(e=>e.kind==='目标达成')
 return {aim:g.title,plan:g.route,act:g.act.name,fact:f?[f.kind,f.observed||f.what].filter(Boolean).join(' · '):'这次还没有反馈',check:g.status==='done'&&end?end.note:g.standard}[k]||g.act.name
}
function relation(k,g){
 const p=points[k],next=p[6]
 const input={aim:g.why||'我想实现的事',plan:g.standard,act:g.steps[g.at].name,fact:g.act.name,check:g.standard,review:handoff('fact',g),change:g.experiments.find(x=>!x.feedback&&(x.appliedTo||x.act)===g.act.id)?.change||handoff('fact',g),grow:handoff('fact',g)}[k]||problemText(g)
 return `<div class="flowsteps">${[['接收',input],['处理',p[2]],['交给'+(next?'「'+cue(next)+'」':'原应用'),next?points[next][1]:'按原入口使用，不自动接入行动']].map(([a,b])=>`<div><small>${esc(a)}</small><p>${esc(b)}</p></div>`).join('')}</div>`
}
function dest(k,g){
 if(k==='separate')return 'index'
 if(isClosed(g))return 'log'
 if(k==='act')return g.status==='next'?'nextAct':'editAct'
 if(k==='fact'&&activeHelp(g))return 'verify'
 if(k==='fact'&&g.status==='next')return 'review'
 return points[k][4]
}
function entryLabel(k,g){
 if(k==='separate')return '查看全部入口'
 if(isClosed(g))return '查看历程'
 if(k==='act'&&g.status==='next')return '安排下一步'
 if(k==='fact'&&activeHelp(g))return '记录办法的效果'
 if(k==='fact'&&g.status==='next')return '复盘这次结果'
 return points[k][3]
}
function pointInfo(k){
 let p=points[k],g=goal()
 show(p[0]+' · '+p[1],contextBar(g)+relation(k,g)+`<div class="line gap"><h3>这里衔接的原功能</h3>${small(p[7].length+' 项','gray')}</div>${sources(p[7])}<div class="ctas">${p[6]?link('下一环 · '+cue(p[6]),'point:'+p[6],'route'):''}${link('回到地图','atlas')}</div>`,entryLabel(k,g),dest(k,g))
}
function oldModule(i){detailRule(i)}
function linkGroups(){
 return helpGroups.map(([h,keys])=>`<div class="branchRow"><strong>${h}</strong><div class="tiles">${keys.map(k=>chip(cue(k),'point:'+k)).join('')}</div></div>`).join('')
}
function mapPage(g){
 const now=currentStage(g)
 return `<section class="panel atlas"><div class="line wrap"><h2>从目标到兑现</h2>${link('看功能关系图','net','layers')}${link('查看完整计划','detail','flag')}</div><p class="muted slim">点开任一环节，查看它接收什么、怎样处理、下一步交给谁。</p>
 <div class="pathline">${mainLine.map((k,i)=>`<button data-go="point:${k}" class="${now===k?'here':''}"><span class="nodenum">${now===k?icon('compass',17):'0'+(i+1)}</span><span><b>${cue(k)}</b><small>${esc(short(handoff(k,g),34))}</small></span></button>`).join('')}</div>
 ${activeTrace(g)}<div class="loop">${icon('route',20)}<span>未达标准</span>${link('复盘','point:review')}<span>→</span>${link('换一个条件','point:change')}<span>→</span>${link('再行动','point:act')}<span class="growlink">有用的做法 → ${link('保留经验','point:grow')}</span></div></section>
 <div class="columns mapcols"><section class="panel"><div class="line wrap"><h2>行动遇到困难时</h2>${link('处理当前困难','block','help')}</div><p class="muted slim">可以同时处理内在和外部困难。每种办法都回到同一个行动。</p>${linkGroups()}<div class="line wrap gap">${link('知识怎样变成行动','point:learn','bulb') }${link('知识参考','list:kb')}</div></section>
 <section class="panel"><div class="line"><h2>这次行动的经过</h2>${link('完整历程','tab:log')}</div>${journey(g)}${linkEffects(g)} </section></div>
 ${actualLinks(g)}<div class="gap panel"><div class="line wrap"><h2>原有功能怎样合作</h2>${link('查找 63 个入口','index','search')}</div><p class="muted slim">按旧名称查去向。入口可参与多个环节，同一行动只记录一次。独立功能及预留页单独标明。</p><div class="ctas">${link('查看独立与预留范围','point:separate')}${link('更多练习','list:all')}</div></div>`
}
function journey(g){
 let h=activeHelp(g),past=g.events.filter(e=>e.act===g.act.id&&(e.guided||e.result||e.kind==='复盘')).slice(0,4).reverse()
 return `<div class="flowsteps mini"><div><small>原行动</small><p>${esc(g.act.name)}</p></div>${past.map(e=>`<div><small>${esc(e.kind)}</small><p>${esc(short(e.observed||e.what,55))}</p></div>`).join('')}<div><small>${h?'待验证':'下一步'}</small><p>${esc(h?h.step:nextMove(g)[1])}</p></div></div>`
}
function nextMove(g){let n=focusData(g);return [n.label,n.why,n.cmd,'compass']}
function assistantPanel(g){return precisionAssist(g)}

let draftHelp=null
function block(seedKey='',resume=false){
 let g=goal(),h=activeHelp(g),old=resume&&draftHelp?.act===g.act.id?draftHelp:h
 let picks=seedKey?[...new Set([seedKey,...(old?.picks||[])])]:old?.picks||[]
 draftHelp={act:g.act.id,picks:[...picks],fact:old?.fact||rootInfo(g),origin:old?.origin||lastFact(g)?.id,original:old?.original||old?.fact||'',lastUpdate:old?.lastUpdate,custom:old?.custom||'',chosen:old?.chosen}
 if(seedKey)return compareHelp()
 show('是什么让你停下来了？',`${contextBar(g)}<h3 class="slim">${esc(g.act.name)}</h3>
 <p class="muted slim">可以多选，原计划会保留。</p>
 <div class="slim">${link("已错过时段、收到拒绝或意愿变了","timing","clock")}</div><div id="causebox">${helpGroups.map(([title,keys])=>`<div class="causeRow"><b>${title}</b><div class="tiles">${keys.map(k=>chip(({start:'迟迟没开始',mind:'怕失败或被评价',rest:'疲惫或情绪低落',motive:'不确定还想不想做',resource:'时间或资源不足',skill:'不知道怎么做',people:'需要别人配合',unknown:'说不清原因',change:'原办法没用'})[k],'cause:'+k,picks.includes(k))).join('')}</div></div>`).join('')}</div>
 ${field('caseFact','已经发生了什么？（可选）',draftHelp.fact,'可以只选上面的情况，稍后再补充。','text','maxlength="1500"')}
 <div class="ctas">${link('先休息，暂停目标','pause') }${link('只记一次结果','result') }${link('只做复盘','review')}</div>`,'看看可行办法','options')
}
function chooseCause(k){
 const s=draftHelp.picks
 if(s.includes(k))s.splice(s.indexOf(k),1);else s.push(k)
 $('#causebox').querySelectorAll('button').forEach(b=>{const active=s.includes(b.dataset.go.split(':')[1]);b.classList.toggle('on',active);b.setAttribute('aria-pressed',active)})
}
function compareHelp(){
 const d=draftHelp,g=goal()
 if(!d||d.act!==g.act.id)return block()
 if(!d.picks.length)d.picks.push('unknown')
 const past=(g.trials||[]).filter(t=>t.act===g.act.id),bad=new Set(past.filter(t=>t.effect==='没起作用'||t.effect==='还没解决').map(t=>t.code))
 let sorted=constrainedList(d,g,past)
 const gate=gates[gateFor(d.picks)]

 const old=activeHelp(g)
 if(old)sorted=sorted.filter(p=>p.code!==old.code)
 const tried=sorted.filter(p=>bad.has(p.code)),fresh=sorted.filter(p=>!bad.has(p.code))

 d.pool=[...fresh,...tried,{title:'我自己的办法',why:'保留自己的判断。',step:d.custom,test:'我会看到什么具体变化？',ids:[],k:({capacity:'rest',decision:'motive'})[gateFor(d.picks)]||gateFor(d.picks),code:'custom'}]
 const card=p=>`<button data-go="option:${d.pool.indexOf(p)}" class="tile choice planOption"><div class="line">${small((p.from&&p.from!==p.k?cue(p.from)+' → ':'')+cue(p.k),'gray')}<span class="text">选用 →</span></div><h3 class="slim">${esc(p.title)}</h3><p>${esc(p.step)}</p><small>${esc(p.why)}</small></button>`
 const steps=d.picks.map(k=>cue(k)).join('、')
 show('先试哪一种？',`${contextBar(g)}<div class="slim">${hint(esc(d.fact||g.act.name),'当前情况 · '+steps)}</div>
 ${d.lastUpdate?`<p class="slim">上一步 · ${esc(d.lastUpdate)}</p>`:''}
 ${d.original&&d.original!==d.fact?`<p class="muted slim">最初遇到的情况 · ${esc(d.original)}</p>`:''}
 <div class="priority"><strong>先处理 · ${gate[0]}</strong><p>${gate[4]}</p>${pathOf(gate[3])}<small>${gate[5]}</small></div>
 ${d.picks.length===1?btn('从具体功能选择办法','pathV2:'+d.picks[0],'soft gap','compass'):''}
 ${fitting(d,g)}<p class="muted slim">本地建议，先试一个办法。其他困难会保留。</p>
 ${d.picks.length>1?`<div class="slim line wrap">${d.picks.map(k=>small(cue(k))).join('')}${link('修改选择','pickAgain')}</div>`:''}
 <div class="gap">${fresh.slice(0,2).map(card).join('')}</div>
 ${fresh.length>2?`<details class="more"><summary>其他办法 · ${fresh.length-2}</summary>${fresh.slice(2).map(card).join('')}</details>`:''}
 ${tried.length?`<details class="more"><summary>上次未解决问题的办法 · ${tried.length}</summary>${tried.map(card).join('')}</details>`:''}
 <div class="tiles slim">${chip('我自己写','option:'+(d.pool.length-1))}${chip('换条路线','plan')}${chip('先暂停','pause')}</div>
 <div class="ctas">${link('重新选择困难','pickAgain')}${link('整理成给 AI 的问题','askHelp')}</div>`)
}
function chooseProposal(i){
 let d=draftHelp,p=d.pool[i],g=goal()
 d.pick=i
 let chosen=d.chosen??''
 let selector=db.use?`<label class="field"><span class="label">可选参考 · 不选也能继续</span><select id="refPick"><option value="">不用知识参考</option>${methods.map((m,j)=>`<option value="${j}" ${String(j)===chosen?'selected':''}>${esc(m[1]+' · '+m[0])}</option>`).join('')}</select></label><p id="refText" class="muted slim"></p>`:''
 let clock=p.code==='resource-2'
 show('把办法放进这次行动',`${contextBar(g)}
 <div class="gap">${hint(esc(g.act.name),'解决后回到原行动')}</div>
 <h3 class="gap">${esc(p.title)}</h3>
 ${clock?`${field('arrival','到达时间','09:00','','time')}${pair(field('travel','路程（分钟）','45','','number'),field('buffer','缓冲（分钟）','15','','number'))}<div class="gap hint" id="calc"></div>`:''}
 ${p.code==='rest-time'?pair(field('restDay','再看状态的日期',p.restDay||day(1),'','date'),field('restAt','时间',p.restAt||'09:00','','time'))+'<p class="muted slim">只记回看时间，不会响铃。到时也可以继续休息。</p>':''}
 ${p.code==='mind-0'||p.prediction?field('prediction','我担心会发生什么？（可选）',p.prediction||'','例如，我担心找不到一项匹配的经历'):''}
 ${field('tryStep','现在先做什么？',p.step,'写一个你愿意做的小动作','area')}
 ${field('tryCheck','怎样知道有效？',p.code==='custom'?'':p.test,'如，收到对方确认，或能开始第一步')}
 ${field('tryCue','在什么情况下做？（可改）',d.fact&&!d.fact.startsWith('待确认')?short(d.fact,90):'下次准备做「'+short(g.act.name)+'」时')}
 ${selector}
 ${p.ids.length?`<details class="more"><summary>这一步连接了哪些能力</summary>${p.ids.map(id=>`<p class="slim"><b>${esc(sourceName(id))}</b> · ${esc(handoffs[id-1][1])}</p>`).join('')}</details>`:''}
 <p class="muted slim">这一步单独验证，不会替你勾选原行动。${activeHelp(g)?'确认后将保留上一个办法的记录。':''}</p>`,'采用这一步','useProposal',p.bridge?'修改输入':'返回比较',p.bridge?'reviseBridge':p.code?.startsWith('req-')?'reqVerify':p.code==='recheck-window'?'windowDetails':'optionsBack')
 if(clock)recalc()
 referenceText()
}
function referenceText(){
 let el=$('#refText');if(!el)return
 let r=v('refPick');el.innerText=r!==''?methods[+r][4]:''
}
function useProposal(){
 const d=draftHelp,g=goal(),p=d.pool[d.pick]
 if(!v('tryStep')||!v('tryCheck'))return fail('请写下想试的动作和判断依据。')
 if($('#calc')&&!$('#calc').dataset.ok)return fail('请先检查出发时间。')
 const restDay=v('restDay'),restAt=v('restAt'),prediction=v('prediction')
 if(p.code==='rest-time'&&(!restDay||!restAt||restDay+'T'+restAt<=day()+'T'+new Date().toTimeString().slice(0,5)))return fail('请约一个稍后再看状态的时间。')
 const prev=activeHelp(g)
 if(prev)log('切换办法',prev.title,prev.step,{guided:true,trial:prev.id})
 stopClock(g.act)
 const ref=v('refPick')===''?'':methods[+v('refPick')][1]+' · '+methods[+v('refPick')][4]
 const h={id:uid(),act:g.act.id,bridge:p.bridge,lessonId:p.lessonId,parent:g.act.name,requirement:g.act.need,restDay,restAt,prediction,origin:d.origin,picks:d.picks,k:p.k,target:p.target||p.k,code:p.code,title:p.title,step:v('tryStep'),test:v('tryCheck'),trigger:v('tryCue'),original:d.original||d.fact,fact:d.fact,ids:p.ids,ref,xid:p.xid,chosen:v('refPick'),clock:restDay?restDay+' '+restAt:$('#calc')?.innerText||'',rev:g.rev}
 g.help=h
 if(p.bridge)recordBridge(g,p.bridge,h.step+'。验证 · '+h.test,h.origin)
 else if(p.lessonId)recordBridge(g,{ids:[40,45,48,9],kind:'lesson',label:'复用经验'},h.step,h.origin)
 log('选用办法',h.title,[h.original&&h.original!==h.fact?h.original:'',h.fact,h.trigger&&h.trigger!==h.fact?'如果 · '+h.trigger:'',h.prediction?'我的预测 · '+h.prediction:'','先做 · '+h.step,'检验 · '+h.test,h.ref,h.clock].filter(Boolean).join('\n'),{trial:h.id,source:h.origin,guided:true})
 draftHelp=null;finish('已放入今天的行动，原计划保留','today')
}
function helpHero(g,h){
 return `<section class="hero remedy">${switcher(g)}<h1>${esc(h.title)}</h1><div class="meta">${small('当前先处理 · '+cue(h.k))}${h.picks.length>1?small('另有 '+(h.picks.length-1)+' 项待确认','gray'):''}</div>
 <div class="hin">${esc((h.restDay?readable(h.restDay)+` `+h.restAt+` · `:``)+short(h.step,105))}</div><div class="ctas">${btn('查看步骤','workHelp','primary','play')}${btn('记录效果','verify','','pen')}${btn('换个办法','alternatives','text')}</div></section>
 <div class="returnline">${icon('route',20)}<div><small>处理后回到</small><b>${esc(g.act.name)}</b></div>${link('直接返回','release')}</div>`
}
function workHelp(){
 let g=goal(),h=activeHelp(g)
 if(!h)return
 show('处理眼前的困难',`${contextBar(g)}<h3 class="gap">${esc(h.title)}</h3>
 <div class="flowsteps">${[['遇到',h.trigger],['我的预测',h.prediction],['我先做',h.step],['核对时间',h.clock],['我选的参考',h.ref],['观察什么',h.test],['完成后回到',h.parent]].filter(x=>x[1]).map(([a,b])=>`<div><small>${a}</small><p>${esc(b)}</p></div>`).join('')}</div>
 ${h.ids.length?`<p class="muted gap">关联能力 · ${esc(names(h.ids))}</p>`:''}<div class="ctas">${link('修改办法','adjustHelp')}${link('跳过，回原行动','release')}</div>`,'记录效果','verify','收起')
}
function verify(){const g=goal(),h=activeHelp(g);if(h)askEffect(g,h)}
function evaluateHelp(){return verifyAction()}
function releaseHelp(){
 let g=goal(),h=activeHelp(g)
 if(h){log('暂放办法',h.title,h.step,{guided:true,trial:h.id});delete g.help}
 if(g.status==='blocked'&&g.hold?.act!==g.act.id){g.act.started=null;g.act.elapsed=0;g.status='active'}
 finish('已回到原行动，实际结果由你记录','today')
}
function callHelp(k,param){
 const g=goal()
 switch(k){
 case 'libraryView':subtab='all';goTo('tools');break
 case 'atlas':subtab='map';goTo('tools');break
 case 'point':pointInfo(param);break
 case 'guide':block(param);break
 case 'cause':chooseCause(param);break
 case 'pickAgain':block('',true);break
 case 'options':draftHelp.fact=v('caseFact');draftHelp.original||=draftHelp.fact;compareHelp();break
 case 'optionsBack':compareHelp();break
 case 'moreHelp':draftHelp={...g.remaining,picks:[...g.remaining.picks]};compareHelp();break
 case 'alternatives':{let h=activeHelp(g);if(h.code==='recheck-window'){confirmWindow();break}if(h.code?.startsWith('req-')){requirementOptions();break}draftHelp={...h};compareHelp();break}
 case 'option':chooseProposal(+param);break
 case 'adjustHelp':{const h=activeHelp(g);draftHelp={...h,pool:[h]};chooseProposal(0);break}
 case 'useProposal':useProposal();break
 case 'workHelp':workHelp();break
 case 'verify':verify();break
 case 'verdict':$('#verdict').querySelectorAll('button').forEach((b,i)=>b.classList.toggle('on',b.dataset.go==='verdict:'+param));$('#againTime').classList.toggle('hid',param!=='3');break
 case 'doneHelp':evaluateHelp();break
 case 'returnAct':case 'release':releaseHelp();break
 case 'askHelp':ask();$('#askText').value+='\n我遇到的困难是'+draftHelp.picks.map(cue).join('、')+'。'+(draftHelp.fact?'实际情况是'+draftHelp.fact:'')+'\n请优先寻找能验证关键假设的行动。';break
 default:return false
 }
 return true
}
document.addEventListener('change',e=>{if(e.target.id==='refPick')referenceText()})


function remainingLine(g){
 if(focusData(g).cmd==='moreHelp'||activeHelp(g)||isClosed(g)||g.status==='paused'||g.hold?.act===g.act.id||unmet(g)||awaitingReply(g)||g.remaining?.act!==g.act.id||!g.remaining.picks.length)return ''
 return `<div class="returnline">${icon('help',20)}<div><small>还有困难待确认</small><b>${esc(g.remaining.picks.map(cue).join(' · '))}</b></div>${link('继续处理','moreHelp')}${link('略过','ignoreRest')}</div>`
}
function summaryHelp(g){
 const t=(g.trials||[]).slice(0,6)
 if(!t.length)return ''
 return `<section class="panel"><h2>办法与实际反馈</h2>${t.map(a=>`<div class="quest">${small(a.effect,a.effect==='解决了'?'green':'gray')}<h3 class="slim">${esc(a.title)}</h3><p class="muted slim">${esc(a.parent)}</p><p>${esc(a.observed||a.step)}</p>${isClosed(g)?'':link('查看经过','trial:'+a.id)}</div>`).join('')}</section>`
}
function showTrial(id){
 const g=goal(),t=g.trials.find(x=>x.id===id)
 show('从困难到结果',`<div class="flowsteps">${[['原行动',t.parent],['最初遇到的情况',t.original!==t.fact?t.original:''],['当时的困难',t.fact||t.picks.map(cue).join(' · ')],['采用的办法',t.step],['使用条件',t.trigger],['参考',t.ref],['我的预测',t.prediction],['原先预期',t.test],['我的判断',t.belief],['实际情况',t.effect+' '+t.observed],['跟进结果',t.response],['共同使用的能力',names(t.ids)]].filter(a=>a[1]).map(([k,v])=>`<div><small>${k}</small><p>${esc(v)}</p></div>`).join('')}</div><p class="muted gap">再次试用时会先让你核对当前行动，手动确认后才生效。</p>`,t.effect==='解决了'?'改写后再试':'看看其他办法',(t.effect==='解决了'?'reuse:':'guide:')+(t.effect==='解决了'?id:t.k))
}
function stageBar(g){
 return `<div class="stagebar"><button data-go="detail">${icon('flag',18)}<span>${esc(short(g.standard,50))}</span></button><button class="text" data-go="atlas">${icon('route',17)}行动地图</button></div>`
}
function nextGate(g){
 const x=g.experiments.find(e=>!e.feedback&&e.appliedTo===g.act.id)
 if(!x)return ''
 return `<div class="slim">${hint(esc(x.change),'这次尝试的改变')}</div><label class="field"><span class="label">改变的效果（可选）</span><select id="evalChange"><option value="">暂不评价</option><option>有帮助</option><option>没有帮助</option><option>还说不清</option><option>没有采用</option></select></label>`
}


// Offer one optional handoff based on what the user just observed. Never infer a diagnosis or change a plan.
function waitingCase(g){
 const c=g.remaining
 return c?.act===g.act.id&&c.picks?.length&&!isClosed(g)&&g.status!=='paused'?c:null
}

function linkEffects(g){
 const h=activeHelp(g)
 const ids=h?.ids||g.trials?.find(t=>t.act===g.act.id)?.ids
 if(!ids?.length)return ''
 return `<details class="more"><summary>${h?'这次选择':'上次选择'}的能力 · ${ids.length} 项</summary>${sources(ids)}<p class="muted slim">选择一个名称，查看它使用了什么信息，以及怎样把结果交回主线。</p></details>`
}
function problemText(g){
 return activeHelp(g)?.fact||waitingCase(g)?.fact||rootInfo(g)||g.act.name
}
function carryFromExercise(k,x,y){
 const g=goal(),branch={belief:'mind',restore:'rest',facts:'resource',compare:'unknown',talk:'people',evidence:'unknown',change:'change',experiment:'skill'}[k]
 if(!branch)return false
 let prop=proposals(branch,g,g.act)[0]
 const byKey={talk:['试着表达我的请求',y,'对方实际如何回复？'],belief:['检验这个担心',prop.step,'做完后，实际出现了我担心的情况吗？'],restore:['先照顾当前状态',y,'现在继续、减量还是休息？'],facts:['核实这个条件',y,'得到的答复能解决这个问题吗？'],change:['试试这项改变',y,'下次尝试时和上次有什么区别？'],experiment:['验证一个想法',g.act.first||g.act.name,y],evidence:['查证这条推测',y,prop.test],compare:['核对计划与差异',prop.step,prop.test]}
 const [title,step,test]=byKey[k]
 draftHelp={act:g.act.id,picks:[branch],fact:[x,y].filter(Boolean).join(' · '),origin:g.events[0]?.id,pool:[{...prop,title,step:step||prop.step,test:test||prop.test,code:'personal-'+k}]}
 chooseProposal(0)
 return true
}
