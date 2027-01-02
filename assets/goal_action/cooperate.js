'use strict'
const practices=Object.fromEntries(`1|找到我自己的理由|哪些来自别人的期待？|自己愿意投入的理由
2|把边界说清楚|我愿意负责的部分|需要对方确认的条件
3|试说一句再决定|想跟谁说？|我愿意使用的一句话
4|重估原有标准|不再认可的要求|我愿意采用的标准
5|核实能改变的部分|暂时不能改变的事实|能协商的条件
6|核对回避背后的解释|重复发生的事实|我猜自己在保护什么？
7|接纳现实，选择一小步|此刻的困难|愿意做的一件小事
8|给中断准备一个动作|哪一刻容易停下？|碰到它就先做什么？
9|把行动放进具体场景|在哪、什么时候做？|什么产出说明做到了？
10|带着感受去做|想守住的价值|一件能表达它的行动
11|权衡继续与暂缓|继续能得到什么？|暂缓能保护什么？
12|找出改变的理由|想改变的现状|自己的理由
13|减量并保留质量|不能降低的质量要求|先交付的最小部分
14|核对悲观的解释|担心出现的结果|能验证另一种解释的行动
15|改变一个环境条件|原来哪里容易停下？|愿意改变的环境条件
16|对照承诺与行动|原先的承诺|当时实际发生了什么？
17|选一个修复动作|我认可的落差|准备试的补救方法
18|划清责任，做一次补救|由别人决定的部分|我的补救行动
22|从一条事实继续|真实行为或停下的位置|原先希望看到什么？
24|带入一段自选经历|愿意使用的经历|值得再用的做法
25|找到身体能开始的第一步|什么时刻可以动起来？|两分钟内能做的第一个动作
26|让方向成为具体成果|目标方向|做到什么才算达成？
27|明确验收依据|具体成果|用什么证明？
28|把课内练习带到现实|自选练习|本次实践场景与动作
29|先恢复，再评估|目前承受的负担|愿意采用的恢复方式
30|检验一个观点|自选观点|怎样用一次行动检验？
31|检验自己是否会用|想验证的知识|离开材料做什么？
32|区分必要质量和额外苛求|必须做到的要求|额外要求造成了什么影响？
33|用事实检验担心|担心会发生什么？|可以怎样低成本验证一次？
34|只改一个具体行为|原来的做法|这次只换哪一步？
35|核对改变后的事实|试过的改动|实际观察或反例
36|从模仿走到独立完成|哪个步骤不会？|用哪个范例练？
37|找出必须先核实的条件|哪项条件会改变决定？|去哪里核对？
39|把对话预演带回现实|准备练习的场景|我愿意试说的话
40|从证据提取经验|实际观察或反例|自己愿意保留的条件性做法
41|把评价换成具体责任|无法控制的评价|我能负责的一件事
42|由结果确定下次改变|最具体的落差|下一次只改变什么？
43|根据心情安排恢复|当下感受|怎样照顾自己？
44|只用一段选中的记录|我愿意使用的日记片段|其中哪些还是推测？
45|把经验放回计划|适用情境|下轮想优先采用的做法
46|用阶段结果复盘|实际结果|预期标准
47|根据观察核对信念|原来的预测|支持或反驳它的实际观察
48|把路线缩成今天的一步|先推进哪个阶段？|最先做的一个动作
49|用关键条件筛选路线|需要满足什么？|最可靠的核实途径
50|带入有帮助的回忆|自选具体经历|愿意再试的做法
51|让自己的选择改变计划|继续做的理由|暂缓或换路的理由
52|主动寻找反例|当前判断|哪条事实能推翻它？
53|分清事实与推测|能确认的事实|还不能确定的解释
54|把方法变成一个动作|准备使用的具体方法|看得见的产出
55|试用一种改变练习|之前的方式|本次选择的改变
58|选一个能兑现的愿景|希望生活发生的变化|本次可验证的成果
59|恢复后再决定工作量|此刻能承担多少？|愿意恢复的一小步
60|倒推出发时间|约定到达时间|单程分钟数`.split('\n').map(r=>{const [id,...v]=r.split('|');return [+id,v]}))

const sameStage=(g,r)=>g.id===r.goalId&&g.rev===r.rev&&g.steps[g.at].name===r.stage
const stampScope=g=>({goalId:g.id,act:g.act.id,stage:g.steps[g.at].name,rev:g.rev})
const allowedToAct=g=>!isClosed(g)&&!['paused','wait'].includes(g.status)&&!awaitingReply(g)
const edge=i=>inventory[i-1]?.to||0
const pref=[1,11,12,51], knowledge=[28,30,31]
const originFor={start:25,rest:29,mind:33,skill:36,resource:37,people:2,motive:11,unknown:53,change:34}
const extras={start:[8,54],rest:[7,13,59],mind:[14,18,32,41],skill:[31,54],resource:[5,49],people:[3,39],motive:[1,12,51],unknown:[5,16,52],change:[15,17,42,55]}
const scopeFor=d=>({decision:'motive',capacity:'rest'})[gateFor(d.picks)]||gateFor(d.picks)
const asPolicy=(rule,mode='verify',from=51,data={})=>({rule,mode,from,...data})
const currentLimit=g=>g.policy?.rule?`<div class="kept">我的取舍　${esc(g.policy.rule)}${g.policy.mins?' · '+g.policy.mins+' 分钟':''}</div>`:''
function frameChoices(g,f){
 const base=choices(g.title,g.standard)
 if(!f?.rule||edge(f.from)!==48||edge(48)!==9)return base
 const r=f.rule,t=base[0],end=f.criterion||g.standard||'我的验收标准'
 function option(name,why,cost,stage,first,hint,proof,extra={}){
  return {name,why,cost,items:[...new Set([stage,...t.items])],first,hint,proof,mins:f.mins||15,...extra}
 }
 const check=option('先核实，再投入','先核实「'+r+'」，有依据再继续。','需要查资料或等待答复。','核实必要条件','核实「'+r+'」',f.via||'找到可核对的原始资料，查清这项条件。','记录依据与结论，区分已满足、不满足和仍未知。',{checkRule:r})
 const compare=option('先比较两个备选','按「'+r+'」筛选两个候选。','需准备两份信息。','按条件比较两个候选','找出两个可能符合条件的选项','逐个核对「'+r+'」，缺少依据就标为待定。','核对两条依据，自己选择合适的一个。',{checkRule:r})
 const sample=option('先做一份小样','条件满足后，做一次成本可控的尝试。','小样只能验证部分能力。','独立完成一份小样','试做一小部分 · '+t.first,t.hint,'对照「'+end+'」记录样品能证明的部分。',{need:r})
 const reuse=option('先试已有经验','先确认过去的做法是否仍适用。','一次有效不保证一直有效。','重新验证旧经验',r,f.via||'先核对今天和上次的情境。',f.proof||end)
 return ({experience:[reuse,check,compare],compare:[compare,check,sample],sample:[sample,check,compare]})[f.mode]||[check,compare,sample]
}
function departure(date,time,travel,buffer){
 if(!date||!time||[travel,buffer].some(n=>n===''||!Number.isInteger(+n)||+n<0||+n>1440))return null
 const d=new Date(date+'T'+time)
 if(isNaN(d))return null
 d.setMinutes(d.getMinutes()-Number(travel)-Number(buffer))
 return {date:d.getFullYear()+'-'+z(d.getMonth()+1)+'-'+z(d.getDate()),time:z(d.getHours())+':'+z(d.getMinutes())}
}
// A source emits facts, a choice or a practice. The receiver, not the directory, defines the draft.
function receive(i,input,g){
 const dest=edge(i),{x,y,rule,mode,mins,via,date,at,buffer,test}=input,a=g.act
 if(!dest||!practices[i])return null
 const pack=(kind,data,ids=[i,dest])=>({...stampScope(g),id:i,dest,ids,input,kind,label:practices[i][0],...data})
 const trial=(k,step,test,more={})=>pack('trial',{k,step,test,...more})
 const first=(step,more={})=>pack('first',{step,...more})
 switch(dest){
 case 1:case 51:case 48:{
  if(pref.includes(i)){
   const ids=[i];while(ids.at(-1)!==48&&edge(ids.at(-1))&&!ids.includes(edge(ids.at(-1))))ids.push(edge(ids.at(-1)))
   if(!ids.includes(48))return null
   return pack('plan',{policy:asPolicy(rule,mode,51,{reason:x,cost:y,mins})},ids)
  }
  if(i===45)return pack('plan',{policy:asPolicy(y,'experience',i,{via:'确认这次也符合「'+x+'」再采用。',proof:test||a.proof})})
  if(i===27)return pack('plan',{policy:asPolicy(x,'sample',i,{criterion:y})})
  return pack('plan',{policy:asPolicy(x,'verify',i,{via:y})})
 }
 case 26:case 27:return pack('goal',{wish:x,criterion:y})
 case 9:
  if(i===60)return pack('time',{when:departure(date,at,y,buffer),arrival:date+' '+at,step:via||a.first})
  if(i===8||i===25)return first('如果'+x+'，我就'+y,{cue:x,response:y})
  if(i===13)return first(y,{proof:'这部分保留「'+x+'」。原要求 · '+(a.proof||g.standard)})
  if(i===41)return first(y,{note:'只核对自己能做的部分，单独看待「'+x+'」。'})
  if(i===59)return first(y,{mins,note:'本人愿意承担 · '+x})
  if(i===54)return first('用「'+x+'」完成「'+y+'」')
  return first('推进「'+x+'」时，先'+y)
 case 3:return trial('people',i===2?'先试说：“我能做到'+x+'。还需要确认的是'+y+'。” 由我决定是否联系对方。':'在「'+x+'」里先试说：“'+y+'”。','分别记录预演、实际表达、收到的答复。')
 case 10:case 41:case 54:
  if(i===36)return trial('skill','照着「'+y+'」练一次「'+x+'」，再合上示例独立做一次。','不看示例能做到哪一步？记录第一次需要求助的地方。')
  if(i===18)return trial('mind','把「'+x+'」留给对方决定。自己尝试'+y,'记录本次补救行为，不以对方态度作验收。')
  return trial(i===7?'rest':'mind','带着「'+x+'」，如果愿意就试着'+y,'愿意继续、减量或暂停？')
 case 17:return pack('gap',{expected:x,actual:y})
 case 22:
  if(i===33)return trial('mind',y,'记录支持或反驳「'+x+'」的实际观察。',{prediction:x})
  if(i===3)return trial('people','对「'+x+'」预演这句话，自己决定是否表达：“'+y+'”','记录是否实际表达和对方的回应。')
  return trial('start','在「'+x+'」做一次「'+a.name+'」。','实际是否留下「'+y+'」？')
 case 29:case 59:return trial('rest',y,'到约定时间再看「'+x+'」是否仍妨碍行动，可继续、减量或暂停。',{schedule:true})
 case 33:return trial('mind',y,'对照预测与事实，证据不足时暂不判断。',{prediction:x})
 case 35:return pack('experiment',{baseline:x,change:y,test:test||a.proof||'这次改变产生了什么差异？'})
 case 36:return trial('skill','把「'+x+'」用于「'+y+'」，留下一份可以核对的结果。','离开原材料再做一次，记录独立完成的部分。')
 case 40:return pack('evidence',{claim:x,actual:y})
 case 42:case 46:return pack('review',{actual:i===32?y:x,expected:i===32?x:y})
 case 45:return pack('experience',{sourceFact:x,change:y,test:test||a.proof||g.standard})
 case 49:
  if(i===37)return trial('resource','通过「'+y+'」确认「'+x+'」。','是否满足「'+x+'」？记下依据，未知就保留未知。',{needs:x})
  if(i===53)return trial('unknown','已知「'+x+'」。找一项能区分「'+y+'」与其他解释的事实。','记录支持与反例，推测未经核实不用于改计划。')
  return trial('resource','已知「'+x+'」，先核实「'+y+'」。','是否有新的可控条件或可协商的选择？')
 case 53:return trial('unknown',i===52?'主动寻找「'+y+'」，看它能否推翻「'+x+'」。':'把「'+x+'」和猜想「'+y+'」分开，查证一项观察。','哪些有证据，哪些仍然不能确定？')
 default:return null
 }
}
const eligibleTips=(g,k)=>(g.lessons||[]).filter(t=>!t.retired&&sameStage(g,t)&&(!k||t.k===k)&&(!t.fromRef||db.use))
function suggestByReceiver(d,g,past,list){
 const k=scopeFor(d),a=g.act,m=list[0],n=short(a.name,40)
 if(!m)return list
 const fact=lastFact(g)?.observed,rule=g.policy?.rule||a.need,proof=a.proof||g.standard
 const prompts={
  start:['准备开始「'+n+'」时',a.first||m.step],mind:['我担心的事',m.step],rest:['当前的精力',m.step],
  resource:[rule||'影响「'+n+'」的必要条件','原始通知或说明'],people:['自己能负责的部分','需要对方确认的事'],
  skill:[n,'一份可靠范例'],unknown:[fact||'可直接观察到的事','待验证的解释'],change:[fact||'原来的启动方式',m.step],motive:['继续的理由','暂缓的理由']
 }
 const [x,y]=prompts[k],b=receive(originFor[k],{x,y,rule:rule||g.standard,mode:'compare',test:proof},g)
 if(!b)return list
 if(!m.from&&!m.xid&&m.code===k+'-0'){
  if(b.kind==='trial'){
   if(k==='people')m.step='先划清我能承担的部分和需要对方确认的事。'+m.step
   else if(k==='skill')m.step+=' 随后合上范例独立做一遍。'
   else if(k!=='resource'||rule)m.step=b.step
   m.test=b.test
  }
  if(b.kind==='first'){m.step=b.step;m.test='在约定的情境出现时实际做到了哪一步？'}
  if(b.kind==='plan'){m.step='比较继续和暂缓「'+n+'」分别要保护什么，选出一项不能放弃的条件。';m.test='据此重排路线、维持计划还是暂缓？'}
  if(b.kind==='experiment'){m.step=b.change;m.test='与「'+b.baseline+'」相比，是否更接近「'+short(b.test,55)+'」？'}
  m.ids=b.ids
 }
 const t=eligibleTips(g,k).find(t=>t.act!==a.id&&!past.some(v=>v.lessonId===t.id&&v.known&&v.effect!=='解决了'))
 if(t&&edge(40)===45&&edge(45)===48&&!['motive','rest'].includes(k)&&!unmet(g)&&!g.hold&&!activeHelp(g))
  list.unshift({k,title:'复用这条经验',why:'仅限「'+t.context+'」。上次记录 · '+t.evidence,step:t.change,test:t.test,ids:[40,45,48,9],code:'lesson-'+t.id,lessonId:t.id})
 return list
}


function showSource(i){
 if(!edge(i)||!practices[i]||knowledge.includes(i)&&!db.use)return ''
 return `<button class="pairlink" data-go="practice:${i}">${practices[i][0]} ${icon('down',16)}</button>`
}
function fitting(d,g){
 const k=scopeFor(d),i=originFor[k],other=[...extras[k]]
 if(!edge(i))return ''
 if(k==='resource'&&/面试|体检|报到|出发|前往|约定|到达/.test(g.act.name))other.unshift(60)
 return `<div class="tailor"><b>用我的实际情况调整</b>${showSource(i)}<details><summary>其他切入点</summary>${other.map(showSource).join('')}</details></div>`
}
function recordBridge(g,b,summary,source){
 const relation=b.op&&typeof goalPathways!=='undefined'?goalPathways.relation(b.op):null
 let e=log('应用到行动',b.label,summary,{chain:b.ids,source,fromAction:b.act||g.act.id,guided:true,
  ...(b.op?{operation:b.op}:{}),...(relation?{intendedReceiver:relation.targetKey}:{} )})
 return e
}
function actualOperationTrail(g,e){
 const r=goalPathways.relation(e.operation), next=goalPathways.continueApplied(g,e)
 return '<small>实际操作 '+esc(e.operation)+(r?' · 下一候选 '+esc(r.targetTitle)+'（尚未执行）':'')+'</small>'+
   (next?'<div>'+link('沿当前行动继续 · '+esc(next.targetTitle),'pathV2:'+next.targetKey)+'</div>':'')
}
function actualLinks(g){
 let rows=g.events.filter(e=>e.chain).slice(0,6)
 return `<section class="panel gap prooftrail"><div class="line wrap"><h2>哪些记录改变了计划</h2>${link('完整历程','tab:log')}</div>
 ${rows.length?rows.map(e=>`<article><div class="line wrap"><b>${esc(e.what)}</b><small>${esc(stamp(e.at))} · 计划 v${e.rev}</small></div>${pathOf(e.chain)}${e.operation?actualOperationTrail(g,e):''}<p>${esc(e.note)}</p></article>`).join(''):'<p class="muted slim">确认计划、应用办法或验证改变后，这里保留实际输入和去向。</p>'}</section>`
}
function todayAssist(g){
 if(!allowedToAct(g)||activeHelp(g)||g.hold?.act===g.act.id||unmet(g)||disposition(g))return ''
 let t=eligibleTips(g)
 return `<section class="integrate"><div class="line wrap"><div><small>我的行动依据</small><strong>${esc(g.policy?.rule||'让计划符合我的实际情况')}</strong></div><div class="row wrap">${btn(g.policy?'调整取舍':'按我的条件排计划','practice:51','min','compass')}
 ${g.status==='next'?'':btn('准备关键时刻','moment','min','clock')}
 ${t.length?btn('可复用经验 '+t.length,'lessons','min','sprout'):''}</div></div>${g.act.cue?`<p class="slim">${esc(g.act.cue)}</p>`:''}</section>`
}
const selector=(id,label,opts,selected)=>`<label class="field"><span class="label">${esc(label)}</span><select id="${id}">${opts.map(([k,v])=>`<option value="${k}" ${selected===k?'selected':''}>${v}</option>`).join('')}</select></label>`
let bridge=null
function startPractice(i,pre={}){
 const g=goal(),a=g.act,p=g.policy||{},f=lastFact(g),choice=pref.includes(i)
 if(!edge(i)||!allowedToAct(g)||knowledge.includes(i)&&!db.use)return notify('这项功能当前不可用')
 const hold=g.hold?.act===a.id&&g.hold.key
 if(hold==='declined'&&!choice&&![26,27,45,58].includes(i))return switchClosed()
 if(hold==='window')return confirmWindow()
 if(hold==='decision'&&!choice)return startPractice(51)
 if(hold==='capacity'&&![7,29,43,59].includes(i))return block('rest')
 if(unmet(g)&&!choice&&![37,49,29].includes(i))return preflight()
 if(g.status==='next'&&!choice&&![4,15,16,17,22,24,26,27,32,34,35,40,42,45,46,47,49,50,55,58].includes(i))return show('先安排下一步',hint('这次结果已保存。请把新的做法安排到下一次行动。'),'安排下一步','nextAct')
 const [name,q,w]=practices[i]
 bridge={...stampScope(g),id:i,source:pre.source||f?.id}
 const x0=pre.x??([22,34,42,46].includes(i)?f?.observed:i===16?f?.expected:i===37?a.need||p.rule:i===51?p.reason:i===26?g.title:'')
 const y0=pre.y??([22,46].includes(i)?f?.expected:i===16?f?.observed:i===51?p.cost:'')
 const example={8:['闹钟响后又想继续睡','坐起来，双脚落地'],33:['我说不清项目经历','不看稿试讲一个缺陷案例'],37:['单程通勤不超过30分钟','岗位地址和实际路线'],36:['构造异常输入','项目里的范例用例'],51:['争取合适的工作','避免过长通勤'],25:['早餐后','打开测试文档'],29:['精力不足','离开屏幕休息一会儿']}[i]||[]
 let body=i===60?field('arrDay','到达日期',pre.date||(a.date>=day()?a.date:day(1)),'','date')+field('arrAt',q,pre.at||a.time||'09:00','','time')+pair(field('by',w,pre.y||45,'','number'),field('margin','另留多少分钟？',pre.buffer||15,'','number'))+field('way','到点先做什么？',pre.via||a.first||'','准备材料并出发')+'<p class="muted slim">保存后可开启系统提醒，语音闹钟需单独设置。</p>':
 field('bx',q+(choice?'（选填）':''),x0||'',example[0]||'写一条具体内容')+field('by',w+(choice?'（选填）':''),y0||'',example[1]||'用自己的话填写')
 if(i===51)body=btn('带入意志之镜已选路线','mirrorChoice','soft gap')+body
 if(choice)body+=field('bound','我一定要保留的条件',pre.rule??p.rule??'','例如，单程通勤不超过30分钟')+selector('leadMode','这次想优先做什么？',[['verify','先核实条件，再投入'],['compare','先比较不同的备选'],['sample','条件满足后先做小样']],pre.mode||p.mode)+field('maxTime','第一步预留多少分钟？（可选）',pre.mins||p.mins||'','例如，15','number')+`<div class="ctas">${link('维持原计划','close') }${link('暂时放下','pause') }${link('先不设条件','clearPolicy')}</div>`
 if([15,17,24,34,40,42,45,50,55].includes(i))body+=field('btest','下次怎样验证？（选填）',pre.test||'','写一条能观察的变化')
 if(i===59)body+=field('maxTime','本次预计用时（分钟）',pre.mins||5,'','number')
 show(name,contextBar(g)+pathOf([i,edge(i)])+`<p class="muted slim">${esc(inventory[i-1].skip)}。</p>`+body+'<p class="muted gap">下一步先看草稿，确认后才写入。</p>',choice?'比较新路线':'看看会怎样改变','previewBridge')
}
function activeBridge(g){return bridge&&sameStage(g,bridge)&&bridge.act===g.act.id&&allowedToAct(g)}
function previewBridge(){
 const g=goal()
 if(!activeBridge(g))return fail('当前行动已变化，请重新选择')
 const i=bridge.id,data={x:v('bx'),y:v('by'),rule:v('bound'),mode:v('leadMode'),mins:+v('maxTime')||undefined,date:v('arrDay'),at:v('arrAt'),via:v('way'),buffer:v('margin'),test:v('btest')}
 if(v('maxTime')&&(!Number.isInteger(data.mins)||data.mins<1||data.mins>1440))return fail('请输入 1 到 1440 之间的整分钟。')
 if(pref.includes(i)){if(!data.rule)return fail('请填写要保留的条件，也可以选择先不设条件。')}
 else if(i!==60&&(!data.x||!data.y))return fail('请填入两项具体内容。')
 const b=receive(i,data,g)
 if(!b)return fail('接收方不可用，原计划保持不变。')
 Object.assign(bridge,b)
 if(b.kind==='time'&&(!b.when||b.when.date+'T'+b.when.time<=day()+'T'+new Date().toTimeString().slice(0,5)))return fail('请核对日期、路程和缓冲。倒推的出发时间须晚于现在。')
 if(b.kind==='plan')return routeList('switch',b.policy,bridge)
 let [name,body,note,cmd]={
  goal:['新验收标准',b.criterion,'方向 · '+b.wish,'更新标准'],
  first:['原行动的新起步动作',b.step,b.note||b.proof||g.act.proof||g.standard,'写入原行动'],
  time:['最迟出发',b.when?.date+' '+b.when?.time,'到达 '+b.arrival+'，路程 '+data.y+' 分钟，预留 '+data.buffer+' 分钟。','确认出发时间'],
  trial:['实际尝试',b.step,b.test,'继续编辑办法'],
  experiment:['下一次只改变一件事',b.change,'验证 · '+b.test,'安排下次验证'],
  review:['沿用这次事实',b.actual,'对照 · '+b.expected,'继续复盘'],
  gap:['我的打算',b.expected,'实际 · '+b.actual,'只改一件事'],
  experience:['待验证的做法',b.change,'适用依据 · '+b.sourceFact,'比较下一轮路线'],
  evidence:['原判断或改变',b.claim,'观察 · '+b.actual,'提炼一条经验']
 }[b.kind]
 show('这一步会改变什么',contextBar(g)+pathOf(b.ids)+hint(esc(body),name)+`<p class="gap">${esc(note)}</p><div id="conflict"></div>`+
 (b.kind==='gap'?item('调整承诺','重新选择自己的条件','practice:51','flag','','tile')+item('核对事实','保留观察，明确仍未知的部分','gapCheck','search','','tile'):'')+
 (b.needs?link('用这项条件重新排计划','conditionPlan'):'')+'<p class="muted gap">不会自动勾选原行动或目标。</p>',cmd,'acceptBridge','修改输入','reviseBridge')
}
function applyBridge(){
 const g=goal(),a=g.act,b=bridge
 if(!activeBridge(g)||edge(b.id)!==b.dest)return fail('行动或处理方式已变化。')
 if(b.kind==='trial'){
  let p={k:b.k,title:b.label,step:b.step,test:b.test,ids:b.ids,code:b.schedule?'rest-time':'bridge-'+b.id,prediction:b.prediction,bridge:b}
  let picks=draftHelp?.act===a.id&&draftHelp.picks.includes(b.k)?[...draftHelp.picks]:[b.k]
  draftHelp={act:a.id,picks,fact:b.input.x,origin:b.source,pool:[p]};return chooseProposal(0)
 }
 if(['review','gap'].includes(b.kind)){pending={reviewBridge:b};review(b.source);$('#exp').value=b.expected;$('#actual').value=b.actual;return}
 if(b.kind==='experiment'){pending={changeBridge:b};nextAct('nextAct',a.name,'原做法 · '+b.baseline+'。验证 · '+b.test);$('#af').value=b.change;$('#ap').value=a.proof||'';return}
 if(b.kind==='experience')return routeList('switch',asPolicy(b.change,'experience',45,{via:'先核实情境是否相同 · '+b.sourceFact,proof:b.test}),{...b,ids:[...b.ids,48]})
 if(b.kind==='evidence')return startPractice(40,{x:b.claim+' → '+b.actual,source:b.source})
 let detail=''
 if(b.kind==='goal'){detail='原标准 · '+g.standard+' → 新标准 · '+b.criterion+'。方向 · '+b.wish;g.standard=b.criterion}
 else if(b.kind==='first'||b.kind==='time'){
  if(g.status==='next'||unmet(g)||activeHelp(g))return fail('请先处理前提或已选办法，再修改行动。')
  detail='原先 · '+(a.first||a.name)+' → '+(b.step||a.name)
  if(b.when){const scheduled={...a,date:b.when.date,time:b.when.time,fixed:true};if(!confirmSlot(scheduled))return;a.fixed=true;a.date=b.when.date;a.time=b.when.time;a.travel={arrival:b.arrival,travel:b.input.y,buffer:b.input.buffer};detail+='。出发 '+a.date+' '+a.time+'，到达 '+b.arrival}
  if(b.proof)a.proof=b.proof
  if(b.mins)a.mins=b.mins
  if(b.step&&(!a.ifThen||!b.when))a.first=b.step
  if(b.id===8||b.id===25)a.ifThen={when:b.cue,response:b.response,text:b.step}
  else if(!b.when&&a.ifThen)delete a.ifThen
  if(b.note)detail+='。'+b.note
  a.cue=a.travel?'到达 '+a.travel.arrival+' · 路程 '+a.travel.travel+' 分钟 · 缓冲 '+a.travel.buffer+' 分钟':b.note||b.step
  if(g.hold?.act===a.id&&g.hold.key==='capacity'&&b.id===59)delete g.hold
  if(g.status==='blocked'&&!g.hold){g.status='active';a.elapsed=0}
  if(g.remaining?.act===a.id)g.remaining.picks=g.remaining.picks.filter(k=>originFor[k]!==b.id)
 }else return
 recordBridge(g,b,detail,b.source)
 finish('已更新，现实结果仍由你确认','today')
}
function momentSheet(){
 const g=goal()
 show('准备关键时刻',contextBar(g)+`<p class="gap">${esc(g.act.name)}</p><p class="muted slim">出发时间和中断预案可以先后写入同一个行动。</p><div class="gap"></div>`+
 item('必要条件还不清楚','找一件会改变决定的事，先核实','practice:37','search','','tile')+
 item('知道到达时间，倒推出发','按路程与缓冲时间安排，支持跨日','practice:60','clock','sea','tile')+
 item('到点后容易犹豫或分心','如果遇到这件事，我会先做什么？','practice:8','play','orange','tile')+
 item('我还没决定要不要去','比较继续和暂缓的理由','practice:11','compass','purple','tile')+link('这次机会变了','timing'))
}


function reflectTrial(g,h,e){
 if(h.bridge)recordBridge(g,{...h.bridge,label:'验证 · '+h.title},h.effect+' · '+(h.observed||'暂无额外观察'),e.id)
 if(!h.known)return
 const old=(g.lessons||[]).find(t=>t.id===h.lessonId&&sameStage(g,t))
 if(old&&h.effect!=='解决了')old.retired=true
 if(h.effect==='解决了'&&h.observed&&edge(40)===45)e.learning={change:h.step,test:h.test,evidence:h.observed,k:h.target||h.k,fromRef:!!h.ref}
}
function reflectResult(g,a,e,k,x){
 if(!e.did)return
 if(a.cue||x)recordBridge(g,{label:'行动反馈',ids:x?[35,40]:[9,22,46]},[a.cue,x?.change,e.kind,e.observed].filter(Boolean).join(' · '),e.id)
 if(!x||k===2||edge(35)!==40)return
 const old=(g.lessons||[]).find(t=>t.id===x.lessonId&&sameStage(g,t))
 if(v('evalChange')==='没有帮助'&&old)old.retired=true
 if(v('evalChange')==='有帮助'&&e.observed&&edge(40)===45)e.learning={change:x.change,test:x.test,evidence:e.observed,k:x.k||'change',fromRef:!!a.reference||old?.fromRef}
}
function offerExperience(e){return e?.learning?item('把有用的做法留给下次','先写明适用条件，下次仍由我确认','remember:'+e.id,'sprout','sea','tile'):''}
function rememberEvidence(key,save=false){
 const g=goal(),e=g.events.find(r=>r.id===key)
 if(!e?.learning||e.savedLesson||isClosed(g))return notify('这条经验已保存或当前不可用。')
 const l=e.learning
 if(!save)return show('下次什么情况下再用？',pathOf([40,45,48])+hint(esc(l.evidence),'这一次的证据')+field('lessonWhen','只在这个条件下参考',e.stage,'适用情境')+field('lessonDo','保留的做法',l.change,'','area')+field('lessonTest','下次验证什么',l.test)+'<p class="muted slim">只在同一目标、计划版本和阶段主动提示。换阶段后仍可回看记录。</p>','保存经验','keepLesson:'+key)
 if(!v('lessonWhen')||!v('lessonDo')||!v('lessonTest'))return fail('请写下适用情境、做法和验证依据。')
 const t={...l,id:uid(),goalId:g.id,source:e.id,context:v('lessonWhen'),change:v('lessonDo'),test:v('lessonTest'),rev:e.rev,stage:e.stage,act:e.act}
 g.lessons??=[];g.lessons.unshift(t);e.savedLesson=t.id
 recordBridge(g,{ids:[40,45],label:'保留经验',act:e.act},t.context+' · '+t.change,e.id)
 finish('经验已保存，尚未改动计划','today')
}
function lessonList(){
 const g=goal()
 show('同一阶段积累的经验',contextBar(g)+eligibleTips(g).map(l=>`<div class="tailor"><b>${esc(l.context)}</b><p>上次观察 · ${esc(l.evidence)}</p><p>${esc(l.change)}</p><div class="ctas">${btn('带到下一次','applyLesson:'+l.id,'min') }${link('据此比较路线','planLesson:'+l.id)}${link('停止推荐','skipLesson:'+l.id)}</div></div>`).join('')+'<p class="muted slim">采用前先确认情境仍然适合。复用后如果本人反馈没有帮助，这条经验就停止推荐。</p>')
}
function reapplyLesson(k,cmd){
 const g=goal(),l=eligibleTips(g).find(r=>r.id===k)
 if(!l||!allowedToAct(g)||edge(45)!==48)return notify('当前情境不能直接使用这条经验。')
 if(cmd==='skipLesson'){l.retired=true;return finish('已停止推荐，历史仍保留')}
 if(activeHelp(g)||g.hold||unmet(g))return notify('请先处理眼前的状况。')
 const b={...stampScope(g),ids:[45,48,9],label:'复用已验证的做法',source:l.source,change:l.change,test:l.test,baseline:l.context,lessonId:l.id,k:l.k}
 if(cmd==='planLesson')return routeList('switch',asPolicy(l.change,'experience',45,{via:'先核实是否符合「'+l.context+'」',proof:l.test}),b)
 pending={changeBridge:b}
 nextAct('nextAct',g.act.name,'仅在「'+l.context+'」时适用。效果仍需再次验证。')
 $('#af').value=l.change;$('#ap').value=g.act.proof||''
}
function pendingPlan(g){
 const b=pending.routeBridge,f=pending.policy
 if(!b||!f)return
 if(f.criterion)g.standard=f.criterion
 const ids=[...b.ids]
 if(ids.at(-1)===48&&edge(48)===9)ids.push(9)
 recordBridge(g,{...b,ids},[f.reason?'继续 · '+f.reason:'',f.cost?'暂缓 · '+f.cost:'','保留 · '+f.rule,'路线 · '+g.route,'执行 · '+g.act.name].filter(Boolean).join('。'),b.source)
 if(b.lessonId)g.experiments.unshift({id:uid(),act:g.act.id,appliedTo:g.act.id,change:g.act.name,test:g.act.proof||b.test,lessonId:b.lessonId,k:b.k,feedback:''})
}
function bindChange(g,a){
 const b=pending.changeBridge
 if(!b||!sameStage(g,b)||edge(35)!==40)return
 const change=a.first||b.change
 if(b.trialSource&&a.first===b.change&&a.proof===b.test)a.trialSource=b.trialSource
 // Edited instructions are a new local experiment, not evidence for the old trial.
 const tal=b.tal?.original===change&&a.name===b.targetName?b.tal:undefined
 if(b.reference){a.reference=b.reference;log('选择知识实践',b.reference.title,b.reference.source+' · '+change,{reference:b.reference})}
 const x={id:uid(),act:b.act,appliedTo:a.id,tal,change,test:b.trialSource?(a.proof||a.name):b.test,k:b.k||'change',feedback:'',source:b.source,lessonId:b.lessonId}
 g.experiments.unshift(x)
 recordBridge(g,b,'原来 · '+b.baseline+'。改为 · '+change+'。验证 · '+x.test,b.source)
}
function checkResultBox(g){
 return g.act.checkRule?`<div class="hid kept" id="eligibility">${selector('conditionState','「'+g.act.checkRule+'」的核实结果',[['','请选择'],['met','符合，可以继续'],['reject','不符合，换个备选'],['unknown','还不能确认']])}</div>`:''
}
function reportCondition(g,a,e,k){
 if(!a.checkRule||k!==0)return
 const state=v('conditionState'),desc={met:'条件符合',reject:'不符合，另选',unknown:'还需核实'}[state]
 e.condition={rule:a.checkRule,state};a.decision=state
 e.observed=[desc,e.observed].filter(Boolean).join(' · ')
 e.note=[desc,e.note].filter(Boolean).join('\n')
 recordBridge(g,{ids:[22,49,48],label:'核实结果 · '+desc},a.checkRule+'。'+e.observed,e.id)
}
function disposition(g){const a=g.act;return g.status==='next'&&a.checkRule&&['reject','unknown'].includes(a.decision)?a.decision:null}
function chooseCheckNext(){
 const g=goal(),a=g.act,denied=disposition(g)==='reject'
 if(!disposition(g))return
 show(denied?'换一个备选，保留目标':'条件还不清楚',contextBar(g)+pathOf([22,49,48])+hint(esc(a.checkRule),denied?'这次不符合':'这次尚未确认')+
 item(denied?'核对另一个备选':'换个信息来源核实',denied?'这次对象已经排除，不再重复推进。':'保留未知，不当成拒绝。','moreChecks','search','','tile')+
 item('重新比较路线','把这个条件带进新计划，确认后才更改','plan','route','purple','tile')+
 item('重新考虑我的条件','自己决定保留或调整','practice:51','compass','sea','tile')+link('暂停这个目标','pause'))
}
function nextCheck(){
 const g=goal(),rule=g.act.checkRule,denied=disposition(g)==='reject'
 if(!disposition(g))return
 pending={checkRule:rule}
 nextAct('nextAct','',denied?'另选一个对象。核对条件 · '+rule:'换一个信息来源，继续核实 · '+rule)
 $('#an').value='';$('#an').placeholder=denied?'写下另一个对象和动作':'写下新的核实动作'
 $('#af').value=denied?'先看另一个备选是否符合「'+rule+'」。':'查找能确认「'+rule+'」的新依据。'
 $('#ap').value='记录依据和结论，未知时保留未知。'
}
function handleTeam(cmd,k){
 switch(cmd){
 case 'amendCue':amendCue(k);break
 case 'checkNext':chooseCheckNext();break
 case 'moreChecks':nextCheck();break
 case 'moment':momentSheet();break
 case 'practice':startPractice(+k);break
 case 'previewBridge':previewBridge();break
 case 'acceptBridge':applyBridge();break
 case 'reviseBridge':if(activeBridge(goal())){
   const {id,input,source,tal,reference}=bridge
   startPractice(id,{...input,source})
   if(bridge?.id===id)Object.assign(bridge,{tal,reference})
 }break
 case 'gapCheck':if(activeBridge(goal()))startPractice(53,{x:bridge.actual,source:bridge.source});break
 case 'conditionPlan':if(activeBridge(goal()))routeList('switch',asPolicy(bridge.needs,'verify',49,{via:bridge.input.y}),{...bridge,ids:[37,49,48]});break
 case 'clearPolicy':routeList('switch',null);break
 case 'remember':rememberEvidence(k);break
 case 'keepLesson':rememberEvidence(k,true);break
 case 'lessons':lessonList();break
 case 'applyLesson':case 'planLesson':case 'skipLesson':reapplyLesson(k,cmd);break
 default:return false
 }
 return true
}


// Activation of a contingency, use of the strategy, and real-world task completion are independent.
function cueQuestions(a){
 if(!a.ifThen)return ''
 return `<div class="kept">${selector('cueResult','这次的预案 · '+a.ifThen.text,[['','暂不判断'],['absent','没有遇到触发情境'],['unused','遇到了，但没有采用'],['miss','实际用过，没起作用'],['help','实际用过，有帮助']])}</div>`
}
function cueFeedback(g,a,e){
 const c=a.ifThen,k=v('cueResult')
 if(!c||!k)return
 e.cueChoice=k
 const status={absent:'没有触发，效果未知',unused:'没有采用，效果未知',miss:'已采用，没有帮助',help:'本人反馈有帮助'}[k]
 e.note+='\n中断预案 · '+c.text+' · '+status
 recordBridge(g,{ids:[8,9,22,46],label:'核对中断预案'},c.text+'。'+status,e.id)
 if(k==='help'&&e.did&&e.observed&&!e.learning)e.learning={change:c.text,evidence:e.observed,test:'遇到「'+c.when+'」时，能否重新开始？',k:'start'}
 if(k==='miss')e.failedCue={...c}
}
function contextualNext(g){
 if(!allowedToAct(g)||g.hold||activeHelp(g)||unmet(g)||disposition(g))return ''
 const stage=g.steps[g.at].name,list=g.events.filter(e=>e.result&&e.rev===g.rev&&e.stage===stage)
 const e=list[0]
 if(!e)return ''
 if(e.failedCue&&g.act.id===e.act&&g.act.ifThen?.text===e.failedCue.text){
  return item('这条预案试过但没用，换一步','沿用「'+short(e.failedCue.when,26)+'」，只替换应对动作。','amendCue:'+e.id,'route','orange','tile')
 }
 const misses=list.slice(0,2)
 if(misses.length===2&&misses.every(x=>x.kind==='还没开始')&&!g.act.ifThen){
  return item('两次没有开始，先看实际原因','只比较同一阶段的记录。可以核实时段、先休息或准备中断预案。','moment','compass','sea','tile')
 }
 return ''
}
function amendCue(k){
 let g=goal(),e=g.events.find(e=>e.id===k)
 if(!e?.failedCue||e.act!==g.act.id||e.rev!==g.rev||g.hold||!allowedToAct(g))return
 if(g.status==='next')return startPractice(34,{x:e.failedCue.text,source:e.id})
 startPractice(8,{x:e.failedCue.when,source:e.id})
}
