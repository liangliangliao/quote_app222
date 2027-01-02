'use strict'
// One user-selected capability per legacy entry. The operation suffix is
// meaningful to the native adapter. No route is derived from a display name.
const workTitles=[
 '', '三种需要与最小行动','场景边界与责任分工','演练对方的反应','重写判断标准',
 '分析适应方式','识别保护与替代动作','分开事件和解释','生成或核对 WOOP 行动卡','生成或核对行动心理计划',
 '当下练习与价值行动','看清矛盾动机','改变意愿与准备度','重构完美要求','事前预测与验证信号',
 '挑战与可持续基线','承诺差距分析','选择失调解决方法','回避链与替代行动','中国思想 · 从一件事练习',
 '西方思想 · 比较选择','心理学 · 做一个小实验','记录或选取实际行为','核对两段表述','解读自选经历',
 '按困难匹配意志训练','选择行动强度','选择目标设定练习','幸福课情境练习','压力分流与恢复',
 '核对解释与偏差','知行迁移练习','选择失败复盘练习','信念微实验拆步','选取改变资料与反馈',
 '定位改变卡点','拆解实践动作','问题树 · 必要前提','选取声音与行动提示','排练一次对话',
 '选取行为证据','选择自尊练习','记录本次尝试并复盘','记录行动时的心情','解锁后选摘日记',
 '建立自我观察课题','对照预期复核尝试','核查信念实验','缩小或替换当前步骤','未来军师 · 检验假设',
 '从经历提取火种','意志之镜 · 核对已选路线','登记自愿承诺','封存行动预测','按障碍匹配知行练习',
 '选择承受区间与练习','选择幸福课行动练习','查看指定量表','为当前行动开始专注','选择冥想练习',
 '设置或核对语音闹钟','搜索专注背景音乐','选择收藏影片','浏览天文图像'
]
const workPrimary=id=>({37:'37.tree',49:'49.2'})[id]||id+'.work'
const workName=id=>modules[id-1]?.[0]||'知行'
const workReady=g=>!!g&&fieldEnabled(g)&&!g.sourceWarning
const workCtx=g=>({...fieldContext(g)})
const workCurrent=ctx=>workReady(goal())&&fieldCurrent(ctx)
const workEvents=g=>g.events.filter(e=>e.transfer&&!e.withdrawn&&e.rev===g.rev&&e.act===g.act.id&&e.actionName===g.act.name&&sameObject(g,e))
const workGet=id=>workEvents(goal()).find(e=>e.transfer.id===Number(id))
const workCmd=(id,source)=>'handoff:'+workPrimary(id)+(source?'@'+source:'')
const workLabel=(id,source)=>btn((originals.length?'快捷办理 · ':'')+esc(workTitles[id]),workCmd(id,source),'soft min')
// Orchestrate existing capabilities around the actual state of one action.
// A healthy ready action must not be diverted into unrelated self-help.
// Use exact native operations rather than a module name where a real port exists.
const workOperationLabel=(key)=>({
 '37.tree':'问题树 · 核实必要前提','49.2':'未来军师 · 检验关键假设',
 '48.6':'目标导师 · 调整原路线','48.5':'目标导师 · 缩小当前第一步',
 '51.3':'意志之镜 · 带回本人选择','11.work':'第二念 · 比较矛盾动机',
 '9.2':'行动心理 · 核对或生成执行计划','8.work':'WOOP · 准备障碍预案',
 '22.work':'行为观察 · 记录实际行为','42.2':'失败复盘 · 保存本次观察',
 '35.1':'改变实验室 · 定位改变卡点','46.7':'证据成长 · 对照预期与证据',
 '47.2':'信念导师 · 核查信念实验','25.work':'意志实验室 · 针对卡点训练',
 '36.2':'概念实践 · 拆解具体动作','2.work':'边界教练 · 确定责任','3.work':'边界练习 · 预演沟通',
 '29.work':'压力与恢复 · 选择恢复办法','59.2':'生理赋能 · 自选恢复练习',
 '53.2':'照见 · 核对实际预测结果','7.work':'真实积极 · 区分事实与解释',
 '16.work':'认知一致性 · 分析承诺差距','18.work':'真实自我 · 识别回避链',
 '33.work':'信念工坊 · 设计微实验','40.work':'自我证据 · 选取行为依据',
 '43.work':'当下心情 · 记录本次状态','60.1':'语音闹钟 · 核对关键时刻'
})[key]||goalPathways.describe(key)?.title||workTitles[Number(key.split('.')[0])]
const workCapability=(key,source)=>btn(esc(workOperationLabel(key)),'handoff:'+key+(source?'@'+source:''),'soft min')
// Primary action is always taken from the existing state machine. This layer
// only chooses the specialist needed for the missing business output.
function workStage(g){
 const n=focusData(g),a=g.act
 if(['paused','ended','done','wait','pending','verify'].includes(n.key))return {key:n.key,cmd:n.cmd,ops:[]}
 if(v2Blocked(g)&&!['decision','capacity','declined'].includes(n.key))return {key:'window',cmd:'flow:slot',ops:['37.tree','49.2']}
 const ready=a.started?[]:a.ifThen?['8.work','9.2']:[]
 const by={
  prereq:['37.tree','49.2'], window:['37.tree','49.2'],
  reject:['48.6','49.2'], uncertain:['37.tree','49.2'], declined:['48.6','49.2'],
  decision:['51.3','11.work'], capacity:['29.work','59.2'],
  resource:['37.tree','49.2'], people:['2.work','3.work'], skill:['36.2'],
  mind:['18.work','33.work'], unknown:['7.work','16.work'],
  start:['25.work','48.5'], idle:['7.work','16.work'],
  attempted:['42.2','35.1'], partial:['46.7'], change:['35.1','42.2'],
  confirm:['46.7','40.work'], next:[], ready, verify:[],
  wait:[],pending:[],paused:[],done:[],ended:[]
 }
 return {key:n.key,cmd:n.cmd,ops:by[n.key]||[]}
}
// An explicit specialist receipt can yield a different next operation depending
// on whether it contains an observation, plan, condition or actual failure.
// A chosen suggestion is applied through workEdit/workApply, not duplicated in
// a second module; the existing receipt and state-machine guard remain authoritative.
function workExactContinuation(g,r){
 const relation=goalPathways.relation(r.operation)
 if(!relation||relation.route!=='native')return null
 const stage=workStage(g).key,mode=relation.mode
 if(['wait','pending','paused','ended','done','verify','decision','capacity','declined','reject','prereq','window','uncertain'].includes(stage))return null
 // A completed operation and a recorded fact are not interchangeable.
 const applied=g.events.some(e=>e.appliedReceipt===r.id)
 const modes=['review','observation','evidence','result','learn','gate']
 if(r.kind==='fact'&&['attempted','partial','confirm','next'].includes(stage)&&modes.includes(mode)){
  if(stage!=='attempted'&&relation.targetKey.startsWith('42.'))return null
  return relation.command
 }
 if(r.kind==='review'&&['attempted','change'].includes(stage)&&['change','review','skill','first','alternatives'].includes(mode))return relation.command
 if(applied&&['cue','plan','first'].includes(r.kind)&&stage==='ready'&&['cue','edit','first'].includes(mode))return relation.command
 return null
}
function orderedReceiptOps(g,r,keys){
 const next=workExactContinuation(g,r)
 return [...new Set([next,...keys].filter(k=>k&&Number(k.split('.')[0])!==r.module))].slice(0,3)
}
const workStopped=r=>['pause','exit'].includes(r.data?.choice)||['EXIT','OBSERVE'].includes(r.data?.decision)
function workReceiptOps(g,r){
 const stage=workStage(g),d=r.data||{}
 if(workStopped(r)||d.feedbackSaved===true||['paused','ended','done','wait','pending','verify','capacity','decision'].includes(stage.key))return []
 if(['prereq','window','uncertain'].includes(stage.key)){
  if(r.operation==='37.tree'&&d.status!=='completed')return ['49.2']
  return []
 }
 if(['declined','reject'].includes(stage.key))return r.module===48?[]:['48.6']
 if(r.module===49||r.operation==='37.tree')return [] // structured native transitions below
 if(r.operation==='35.1'&&d.trialId)return workTrialOpen(g,r)?['46.7']:[]
 if(r.operation==='35.1'&&['attempted','change'].includes(stage.key))return ['48.6','46.7']
 if(r.operation==='46.7'&&['attempted','change'].includes(stage.key))return ['42.2','35.1']
 if(r.operation==='33.2'&&d.prediction)return ['47.2']
 // A received observation is not necessarily an action outcome. Do not
 // manufacture failure or another experiment merely because a record exists.
 if(r.kind==='fact'){
  const keys=stage.key==='attempted'?['42.2','46.7']:
    ['partial','confirm','next'].includes(stage.key)?['46.7','40.work']:[]
  return orderedReceiptOps(g,r,keys)
 }
 if(r.kind==='review'){
  const keys=['attempted','change'].includes(stage.key)?['35.1','48.6']:
    ['partial','confirm','next'].includes(stage.key)?['46.7']:[]
  return orderedReceiptOps(g,r,keys)
 }
 if(r.kind==='condition')return d.observed?[]:['37.tree','49.2']
 if(r.kind==='cue')return orderedReceiptOps(g,r,r.module===8?['9.2']:['8.work','9.2'])
 if(r.kind==='recovery')return stage.key==='capacity'?[]:['48.5']
 if(r.kind==='plan'||r.kind==='first'||r.next)return orderedReceiptOps(g,r,[]) // adopt in the original action first
 return stage.ops.filter(k=>Number(k.split('.')[0])!==r.module).slice(0,2)
}
// A saved trial is the only receipt that can follow a new action. Its previous
// observation must never stand in for the new observation entered in 46.7.
function workTrialOpen(g,r){
 const d=r.data||{}
 return r.module===35&&r.operation==='35.1'&&!!d.trialId&&!!d.reviewId&&r.recordId===d.trialId&&!workStopped(r)&&
  !g.events.some(e=>!e.withdrawn&&e.rev===g.rev&&sameObject(g,e)&&
    e.transfer?.operation==='46.7'&&e.transfer.data?.feedbackSaved===true&&
    e.transfer.data.feedback!=='pending'&&e.transfer.data.trialId===d.trialId&&e.transfer.data.reviewId===d.reviewId)
}
function workPreviousTrial(g,id=null){
 const previous=g.act.previous
 if(!previous||previous===g.act.id||!Number.isSafeInteger(g.act.trialSource)||!workReady(g)||!allowedToAct(g)||g.hold||activeHelp(g)||
    ['paused','ended','done','wait','pending','verify','decision','capacity','declined','reject'].includes(workStage(g).key))return null
 return g.events.find(e=>e.act===previous&&e.rev===g.rev&&e.stage===g.steps[g.at].name&&sameObject(g,e)&&
   e.actionName&&!e.withdrawn&&e.transfer?.id===g.act.trialSource&&(id==null||id===e.transfer.id)&&
   e.transfer.next===g.act.first&&e.transfer.data?.check===g.act.proof&&workTrialOpen(g,e.transfer))||null
}

// An invitation to compare a later observation never counts as a result.
function workTrialOffer(g){
 const trial=workPreviousTrial(g)
 if(!trial)return ''
 return item('对照这次试验，核对后写回原复盘卡',trial.transfer.data.check,'handoff:46.7@'+trial.transfer.id,'log','sea','tile')
}
function workTrialRecorded(g,source,r,evt){
 const d=r.data
 if(!source||r.operation!=='46.7'||!d?.feedbackSaved||!d.observed||
    source.transfer.id!==g.act.trialSource||source.transfer.id!==r.source||
    source.transfer.data.trialId!==d.trialId||source.transfer.data.reviewId!==d.reviewId)return
 const x=g.experiments.find(t=>t.appliedTo===g.act.id&&t.source===source.id)
 const verdict=({helped:'有帮助',not_helped:'没有帮助',unclear:'还说不清'})[d.feedback]
 if(!x||!verdict)return
 x.trialFeedback=evt.id
 if(!x.feedback)x.feedback=verdict+' · '+d.observed
}
function workTrialResult(g,r){
 return r.operation==='46.7'&&r.source===g.act.trialSource&&r.data?.trialId&&
   r.data.feedbackSaved===true&&r.data.observed&&g.status==='active'&&!g.hold&&!activeHelp(g)&&
   workEvents(g)[0]?.transfer.id===r.id&&
   g.experiments.some(x=>x.appliedTo===g.act.id&&x.trialFeedback===workGet(r.id)?.id)
}
function prepareWorkPlan(g,r){
 const trial=workTrialOpen(g,r),when=trial&&r.data.when||''
 let note='带入 · '+r.title
 if(trial){
  pending.changeBridge.trialSource=r.id
  note+='。'+(when?'约定试验时间为「'+when+'」，请核对下方安排。':'')+
    '改动第一步或完成依据会作为独立尝试保留。'
 }
 nextAct('nextAct',g.status==='next'?g.steps[g.at]?.name:g.act.name,note)
 if($('#af'))$('#af').value=r.next
 if($('#ap'))$('#ap').value=r.data?.check||g.act.proof||''
 if(!when)return
 // Do not turn relative phrases such as “next Monday” into an unrelated
 // appointment by silently copying the old date and reminder.
 const m=/^(\d{4}-\d{2}-\d{2})(?:[ T]([01]\d|2[0-3]):([0-5]\d))?$/.exec(when.trim())
 const date=m&&m[1]>=day()?m[1]:''
 if($('#ad'))$('#ad').value=date
 if($('#at'))$('#at').value=date&&m[2]?m[2]+':'+m[3]:''
 if($('#fixed'))$('#fixed').checked=false
}
// Explicit input contracts for local operations. A receipt's narrative, private
// note or AI hypothesis is never used as a factual outcome. Only the matching
// typed fields can seed these editable forms.
function workLocalFields(r){
 const d=r.data||{},text=v=>typeof v==='string'?v.trim():''
 const next=text(r.next),observed=text(d.observed),prior=text(d.prior)
 const change=text(d.change)||text(d.response)||next,check=text(d.check)
 const fields={}
 const offer=(keys,x,y,test='')=>{
  if(x||y)for(const key of keys)fields[key]={x,y,test}
 }
 if(workStopped(r)||d.feedbackSaved===true||d.trialId)return fields
 if(['42.2','42.work','46.7','46.work'].includes(r.operation)&&r.kind==='review'||
    ['35.1','35.work'].includes(r.operation)&&r.kind==='plan'){
  if(change&&(observed||prior)){
   const preferred={42:'42.3',35:'35.2',46:'46.8'}[r.module]
   offer([preferred,'42.3','35.2','35.4','46.8','46.9'],observed||prior,change,check)
  }
 }
 if(['33.2','33.work','47.2','47.work'].includes(r.operation)&&text(d.prediction)){
  offer(['47.1','33.1','14.1'],text(d.prediction),change,check)
 }
 if([8,9,18,25,35].includes(r.module)&&r.kind==='cue'&&text(d.when)&&text(d.response)){
  offer(['8.2','25.1'],text(d.when),text(d.response))
  if(r.module===18)offer(['18.2'],text(d.when),text(d.response))
 }
 if(r.operation==='37.tree'&&text(d.need)&&!observed&&d.status!=='completed'){
  offer(['46.2','51.4'],text(d.need),next,text(d.proof))
 }
 if(r.module===2&&r.kind==='condition'&&text(d.scene))offer(['2.1','3.2'],text(d.scene),'')
 if(r.module===3&&r.kind==='cue'&&text(d.reaction)&&!['declined','unsafe'].includes(d.reaction)){
  offer(['3.1'],text(d.reaction),text(d.response))
 }
 return fields
}
// A derived receipt can still contain a private note in a public-looking field.
// Follow every original id inside this action. A broken lineage or a cycle is
// not permission to share the derivative with the guide.
function workSourcePublic(g,r){
 if(!g?.act||!Number.isSafeInteger(r?.id)||r.id<=0)return false
 const events=workEvents(g)
 const privateId=n=>guidePrivate(n)||[19,20,21,52].includes(Number(n))
 const seen=new Set()
 let id=r.id
 while(id!=null){
  const p=events.find(e=>e.transfer.id===id),t=p?.transfer
  if(!p||seen.has(id)||p.stage!==g.steps[g.at]?.name||!workTitles[t.module]||
     typeof t.operation!=='string'||t.module!==Number(t.operation.split('.')[0])||
     t.data?.original||privateId(t.module)||p.chain?.some(privateId)||t.module===37&&t.operation!=='37.tree'||
     p.reference||p.v2Import)return false
  seen.add(id)
  id=t.source
 }
 return true
}
function workLocalInput(g,key,id,access=guideAvailability(g),manual=false){
 if(g!==goal()||!workReady(g)||!Number.isSafeInteger(id)||id<=0||access.sourceId!==id)return null
 const o=goalPathways.describe(key),e=workEvents(g)[0],r=e?.transfer
 if(!o||workExact(o)||r?.id!==id||!workSourcePublic(g,r))return null
 const input=workLocalFields(r)[key]
 if(!input||goalPathways.localBlocker(g)(o))return null
 // An unadopted plan can be edited manually from the result, never treated by
 // the guide as an executed action. It grants no review or verification rights.
 const edit=manual&&(['cue','predict','talk'].includes(o.mode)||key==='35.2')&&
   ['cue','plan'].includes(r.kind)&&access.direct?.cmd==='workView:'+id&&
   !g.act.started&&!g.hold&&!unmet(g)&&!v2Blocked(g)&&!isLate(g.act)&&
   !['partial','confirm','next','verify','pending','wait'].includes(access.stage)&&
   !g.events.some(t=>t.appliedReceipt===id)
 if(!access.allowed.includes(key)&&!edit)return null
 return {id,source:e.id,module:r.module,title:r.title,recordId:r.recordId,...input}
}
function workLocalSource(g,id,access=guideAvailability(g)){
 return workLocalInput(g,id,access.sourceId,access)?.id??null
}
function workLocalOptions(g,r){
 const keys=Object.keys(workLocalFields(r))
 if(!keys.length)return ''
 const access=guideAvailability(g)
 const key=keys.find(k=>workLocalInput(g,k,r.id,access,true))
 if(!key)return ''
 return item(describeChoice(key),'带入知行，先编辑再确认。不会改写专项原记录。','pathV2:'+key+'@'+r.id,'pen','sea')
}
function workDesk(g){
 if(!workReady(g))return ''
 const list=workEvents(g),latest=list[0],trial=workPreviousTrial(g)||
   (allowedToAct(g)&&!g.hold&&!activeHelp(g)?list.find(e=>e.stage===g.steps[g.at].name&&workTrialOpen(g,e.transfer)):null)
 return `<div class="workDesk"><div class="line wrap"><strong>当前行动的专项</strong>${isPersonalDay(g)&&guideEligible(g)?'':link('关系图','net','layers')}${link('全部专项','workMenu','search')}</div>
   ${trial?item('核对上一次试验，填写本次观察',short(trial.transfer.data.check||trial.transfer.title,59),'handoff:46.7@'+trial.transfer.id,'log','sea'):''}
   ${latest?`<div class="workRecent">${item(latest.transfer.title,short(latest.transfer.text,59),'workView:'+latest.transfer.id,'log','sea')}
    ${link('本次行动的回传记录 · '+list.length,'workHistory')}</div>`:''}</div>`
}
function workDirectory(source){
 const g=goal(),entry=workGet(source)
 if(source&&!entry)return fail('这条记录不属于当前行动。')
 const recommended=entry?workReceiptOps(g,entry.transfer):workStage(g).ops
 const order=modules.map((_,i)=>i+1).filter(i=>workTitles[i])
 show(source?'把这份结果交给…':'按具体功能处理',contextBar(g)+
   (entry?hint(esc(short(entry.transfer.text,160)),entry.transfer.title):'')+origPanel(g,source||null)+
   (recommended.length?'<h3>当前业务所需</h3><div class="workChips">'+recommended.map(key=>workCapability(key,source)).join('')+'</div>':'')+
   '<input class="inp gap" type="search" id="workSearch" aria-label="搜索专项" placeholder="输入模块或操作，例如：问题树、核查、复盘">'+
   '<h3>按需选择已有模块</h3><div class="workList">'+order.map(id=>item(workTitles[id],workName(id),workCmd(id,source),'route','sea')).join('')+'</div>'+
   '<h3 class="gap">其他具体操作</h3><div class="workList workExtra">'+goalPathways.targets().map(o=>item(o.title,o.name,'handoff:'+workOpKey(o)+(source?'@'+source:''),'route','sea')).join('')+'</div>')
 $('#workSearch').addEventListener('input',()=>{
   const q=v('workSearch').toLowerCase()
   D.querySelectorAll('.workList button').forEach(b=>b.style.display=b.textContent.toLowerCase().includes(q)?'':'none')
 })
}
function workHistory(){
 const rows=workEvents(goal())
 show('本次行动的回传记录',contextBar(goal())+(rows.map(({transfer:r})=>item(r.title,stamp(r.at)+' · '+short(r.text,54),'workView:'+r.id,'log','sea')).join('')||hint('当前没有回传。'))+link('选择要处理的事项','workMenu'))
}
// The native outbox survives loss of the webview between submit and save.
// Never assign a late result to whichever goal happens to be visible now.
function addWork(ctx,r){
 if(!workCurrent(ctx)||!Number.isSafeInteger(r?.id)||r.id<=0||!workTitles[r.module]||!r.text||
    goal().events.some(e=>e.transfer?.id===r.id))return false
 const source=workGet(r.source)||(r.source&&r.operation==='46.7'?workPreviousTrial(goal(),r.source):null)
 const ids=source?[source.transfer.module,r.module]:[r.module]
 const evt=log('带回结果',workName(r.module)+' · '+r.title,[r.text,r.next&&'可选下一步 · '+r.next,r.data?.note].filter(Boolean).join('\n'),
   {transfer:r,actionName:ctx.name,at:r.at,chain:ids,source:source?.id})
 workTrialRecorded(goal(),source,r,evt)
 return true
}
let inboxScope='',workBusy=false
async function workRestore(g,force=false){
 if(!workReady(g)||!booted||db.welcome||workBusy)return
 const ctx=workCtx(g),scope=JSON.stringify(ctx)
 if(!force&&inboxScope===scope)return
 inboxScope=scope
 try{
  let since=0,more=true,added=0
  while(more&&workCurrent(ctx)){
   const rows=await invoke('workInbox',{...ctx,since})
   if(!Array.isArray(rows)||!workCurrent(ctx))return
   for(const r of rows)if(addWork(ctx,r))added++
   const last=rows.at(-1)?.id
   more=rows.length===64&&last>since
   since=last||since
  }
  if(added&&workCurrent(ctx)){store();draw();notify('已恢复 '+added+' 条跨模块结果')}
 }catch(_){if(inboxScope===scope)inboxScope=''}
}
async function doWork(k){
 const [op,from]=k.split('@'),id=Number(op.split('.')[0]),g=goal(),source=from?Number(from):null
 if(!workTitles[id]||!workReady(g))return notify('请在 App 里选择一个可用的个人目标。')
 if(workBusy)return
 if(k.includes('@')&&(!/^[^@]+@[1-9]\d*$/.test(k)||!Number.isSafeInteger(source)||
    !workGet(source)&&!(op==='46.7'&&workPreviousTrial(g,source))))return fail('请从当前行动重新选择来源。')
 if([8,9,58,60].includes(id)&&!['60.5','60.2'].includes(op)&&(!allowedToAct(g)||g.hold||activeHelp(g)||unmet(g)||v2Blocked(g)||isLate(g.act))){
   if(unmet(g))return preflight()
   return show('先核对这次安排',contextBar(g)+item('核实当前情况',focusData(g).why,v2Blocked(g)?'flow:slot':focusData(g).cmd,'clock'))
 }
 const ctx=workCtx(g),version=sheetVersion
 workBusy=true
 try{
   const result=await invoke('work',{...ctx,module:id,operation:op,source})
   if(!result)return
   if(!workCurrent(ctx)){inboxScope='';notify('结果保留在原行动中。');return}
   if(addWork(ctx,result)){store();draw()}
   if(sheetVersion===version&&workGet(result.id))workView(result.id)
   else notify('已带回本次行动，在回传记录中可查看。')
 }catch(e){
   if(workCurrent(ctx)&&version===sheetVersion)show('这一步暂未完成',contextBar(g)+hint(esc(e.message),workTitles[id],'warn')+
    '<div class="ctas">'+link('选择其他专项','workMenu')+link('回到原行动','tab:today')+'</div>')
 }finally{workBusy=false}
}
// Drive the next operation from actual native state, not the fact that a page was opened.
function workFollow(r){
 const active=workStage(goal()).key
 // Waiting, a decision hold or recovery belong to the existing goal state
 // machine; a historic receipt cannot restart a native business operation.
 if(['paused','ended','done','wait','pending','verify','decision','capacity','declined','reject'].includes(active))return ''
 const d=r.data||{}, options=[]
 const offer=(label,key)=>options.push(btn(label,'handoff:'+key+'@'+r.id,'min soft'))
 if(r.module===49&&['49.2','49.7','49.8'].includes(r.operation)){
   if(d.hasFacts&&d.problemState==='VERIFYING')offer('对照预测，判断结果','49.8')
   else if(!d.hasFacts&&d.actionState==='READY')offer('开始这次检验','49.7')
   else if(!d.hasFacts&&d.todoId&&d.actionState==='IN_PROGRESS')offer('核对待办完成状态','49.11')
   else if(!d.hasFacts&&d.actionState)offer('登记实际观察','49.7')
   if(!d.hasFacts&&!d.todoId)offer('关联已有待办','49.10')
   if(d.observed&&d.sourceId)offer('把观察交回原问题树','37.tree')
   if(d.status==='CONTRADICTED')offer('请目标导师帮我换路','48.6')
 }else if(r.operation==='37.tree'){
   if(d.status!=='completed')offer('更新本条核查','37.tree')
   if(d.todoId)offer('核对待办关联','37.11')
   else if(d.status!=='completed')offer('关联已有待办','37.12')
 }else if(r.operation==='49.10')offer('核对待办完成状态','49.11')
 else if(r.operation==='49.11')offer('回到本次检验','49.7')
 else if(r.operation==='37.12')offer('核对待办关联','37.11')
 else if(r.module===38&&d.line&&!r.recordId)offer('选音色并合成','38.2')
 else if(r.module===60&&d.scheduled)offer('管理这次提醒','60.5')
 if(d.observed&&unmet(goal()))options.push(btn('用这条观察核对前提','workBasis:'+r.id,'min'))
 return options.length?'<div class="workChips">'+options.join('')+'</div>':''
}
function workFinished(r){
 const d=r.data||{}
 return workStopped(r)||d.feedbackSaved===true||(r.module===49&&(d.hasFacts||d.status==='CONTRADICTED'))||(r.operation==='37.tree'&&['completed','failed'].includes(d.status))
}
function canUseWork(g,r){
 if(workFinished(r))return false
 return !!(r.next||r.data?.need)&&g.status==='active'&&!g.act.started&&allowedToAct(g)&&!activeHelp(g)&&!g.hold&&
  !isLate(g.act)&&!v2Blocked(g)&&!g.experiments.some(x=>x.appliedTo===g.act.id&&!x.feedback)
}
function workView(id){
 const g=goal(),e=workGet(id)
 if(!e)return fail('当前行动已改变，回传仍在原历程中。')
 if(pending.pathV2?.transfer||pending.workReceipt)pending={}
 workDraft=null
 const r=e.transfer,src=workGet(r.source),proposed=r.data?.need||'',others=workReceiptOps(g,r)
 const already=g.events.some(t=>t.appliedReceipt===r.id)
 const candidate=canUseWork(g,r)&&!already
 const before=`<div class="workReceipt">${small(workName(r.module),'green')} ${small(stamp(r.at),'gray')}
   ${src?`<div>${link('来自 · '+esc(src.transfer.title),'workView:'+src.transfer.id)}</div>`:''}
   <h3>${esc(g.act.name)}</h3><p>${esc(r.text)}</p>
   ${r.data?.note?`<p>${esc(r.data.note)}</p>`:''}
   ${r.data?.status==='CONTRADICTED'?hint(esc(r.data.counter||'请重新选择下一步。'),'与预期不符，考虑改道','warn'):r.next&&!workFinished(r)?hint(esc(r.next),'可以这样继续'):''}
   ${r.recordId?`<details class="more"><summary>查看原记录编号</summary><small>${esc(r.recordId)}</small></details>`:''}</div>`
 const follow=r.operation?.endsWith('.original')?'':workFollow(r),local=already||r.data?.original?'':workLocalOptions(g,r)
 const action=workTrialResult(g,r)?btn('用本次观察起草行动结果','workOutcome:'+r.id,'primary gap'):
   already?hint('这份结果已采用，保留在本次行动的历程中。'):
   r.kind==='fact'?btn('核对后记为本次观察','workFact:'+r.id,'soft gap'):
   candidate?btn(proposed?'核对前提与核查动作':'核对并调整第一步','workEdit:'+r.id,'primary gap'):
   !local&&canPlanWork(g,r)?
    btn('带入下一次行动草稿','workNew:'+r.id,'soft gap'):''
 const again=originalById.get(r.data?.original)
 show(r.title,before+action+follow+local+origPanel(g,r.id)+guideReceiptSlot(g,r)+
   `<p class="muted gap">${proposed?'保存前提不会把它标为已满足。':'带回的内容已保留，行动结果由你确认。'}</p>
   <div class="line wrap gap"><h3>带着结果继续</h3>${link('交给其他专项','workMenu:'+r.id)}</div>
   <div class="workChips">${others.map(key=>workCapability(key,r.id)).join('')}</div>
   <div class="ctas">${again?link('再打开原功能',origCmd(again,r.id)):r.data?.original?'':link('再打开这一项','handoff:'+r.operation+(r.source?'@'+r.source:''))}
   ${link('回传记录','workHistory')}${unmet(g)?link('核查原前提','preflight'):''}${link('回到原行动','tab:today')}</div>`)
 if(typeof guideTick==='function')guideTick(g)
}
let workDraft=null
function canPlanWork(g,r){
 return r.next&&!workFinished(r)&&['blocked','next'].includes(g.status)&&!g.hold&&!activeHelp(g)&&allowedToAct(g)&&!v2Blocked(g)
}
const workPlanSnapshot=(g,e)=>JSON.stringify([stampScope(g),workCtx(g),g.events[0]?.id,e.id,e.transfer,g.status,g.act.first,g.act.proof])
function workDispatch(cmd,k){
 if(cmd==='saveAction'&&pending.workReceipt){
   const g=goal(),e=workGet(pending.workReceipt.id)
   if(!workReady(g)||!e||e.stage!==g.steps[g.at].name||!canPlanWork(g,e.transfer)||
      workPlanSnapshot(g,e)!==pending.workReceipt.snapshot){
    fail('原行动或专项结果已改变，请重新核对。')
    return true
   }
 }
 if(!['handoff','workView','workMenu','workHistory','workEdit','workApply','workFact','workNew','workBasis','workOutcome'].includes(cmd))return false
 const g=goal(),a=g.act
 if(!workReady(g)){notify('请先切换到可用的个人目标');return true}
 if(cmd==='handoff'){doWork(k).catch(handleError);return true}
 if(cmd==='workView'){workView(k);return true}
 if(cmd==='workMenu'){workDirectory(k);return true}
 if(cmd==='workHistory'){workHistory();return true}
 const e=workGet(k),r=e?.transfer
 if(cmd==='workOutcome'){
   if(!r||!workTrialResult(g,r)){notify('当前试验或行动已变化。');return true}
   result()
   if($('#obs'))$('#obs').value=r.data.observed
   return true
 }
 if(cmd==='workBasis'&&r?.data?.observed&&unmet(g)){
   preflight();if($('#basis'))$('#basis').value=r.data.observed
   return true
 }
 if(!e||g.events.some(t=>t.appliedReceipt===r.id)){notify('该结果已处理，或当前行动有变化。');return true}
 if(cmd==='workFact'&&r.kind==='fact'){
   const taken=v2SaveObservation(g,r.text,workName(r.module),'work-'+(r.recordId||r.id)+'-'+r.id)
   if(taken){taken.appliedReceipt=r.id;taken.source=e.id;store();draw();show('已记为观察',hint(esc(r.text),'仍需逐项核验')+
    item('核对成果依据','把这条观察对应到验收标准','flow:from.'+taken.id,'shield')+
    item('交给复盘','对照预期与事实','handoff:42.work@'+r.id,'log')+link('回到原行动','tab:today'))}
   return true
 }
 if(cmd==='workNew'&&canPlanWork(g,r)){
   pending={workReceipt:{id:r.id,snapshot:workPlanSnapshot(g,e)},
    changeBridge:{...stampScope(g),ids:[r.module,9],act:a.id,source:e.id,op:r.operation,label:r.title,
      baseline:r.data?.prior||a.first||a.name,change:r.next,test:r.data?.check||a.proof||g.standard}}
   prepareWorkPlan(g,r)
   return true
 }
 if(!canUseWork(g,r)){notify('原安排已变化，请先处理当前情况。');return true}
 const snapshot=()=>JSON.stringify([workCtx(g),a,g.status,g.standard])
 if(cmd==='workEdit'){
   workDraft={id:r.id,snapshot:snapshot()}
   show('核对后应用到原行动',contextBar(g)+hint(esc(a.first||a.name),'原来的第一步')+(a.need&&r.data?.need?hint(esc(a.need),'原来的必要前提'):'')+
    (r.data?.need?field('workNeed','必要前提',r.data.need,'','area'):'')+
    field('workStep',r.data?.need?'先做的核查动作':'调整后的第一步',r.next||a.first,'','area')+
    '<p class="muted">保留目标、行动名称、时间和验收标准。修改第一步会替换原预案，之前的安排留在历程里。</p>',
    '确认应用','workApply:'+r.id,'返回结果','workView:'+r.id)
 }else if(cmd==='workApply'){
   if(workDraft?.id!==r.id||workDraft.snapshot!==snapshot()){fail('原行动有变化，请重新核对。');return true}
   const next=v('workStep'),need=v('workNeed'),old=a.first||a.name,prior=a.need
   if(!next||r.data?.need&&!need){fail('请补全前提和具体动作。');return true}
   if(need){a.need=need;a.checked=false}
   if(a.first!==next){delete a.ifThen;if(!a.travel)a.cue=next}
   a.first=next
   if(r.kind==='cue'&&r.data?.when&&r.data?.response===next)a.ifThen={when:r.data.when,response:next,text:'如果'+r.data.when+'，就'+next}
   const event=recordBridge(g,{act:a.id,ids:[r.module,9],label:r.title,op:r.operation},[prior&&'原前提 · '+prior,need&&'待核实 · '+need,'原步骤 · '+old,'调整为 · '+next].filter(Boolean).join('\n'),e.id)
   event.appliedReceipt=r.id
   workDraft=null
   finish('已更新原行动','today')
   if(unmet(g))preflight()
   else if(r.module===8&&a.ifThen)show('预案已放入原行动',hint(esc(a.ifThen.text),'核对后可保存到 WOOP')+workLabel(8)+link('仅保留在知行','close'))
 }
 return true
}


// These operations have a native counterpart in addition to the editable
// local workflow. Keep distinct operations distinct, including privacy gates.
const workDedicated=new Set([
 '1.1','1.4','24.2','24.3','32.1','33.2','34.2','35.1','36.2','8.3','8.4','9.2','9.4','9.5','22.1','37.2','42.1','42.2','44.1','45.3','46.6','46.7',
 '47.2','48.5','48.6','49.2','49.7','49.8','50.1','51.3','52.1','53.1','53.2','54.3',
 '54.4','55.1','55.3','58.5','58.6','59.2','60.1','60.5'
])
const workExact=o=>o.mode==='host'||workDedicated.has(o.key)
const workOpKey=o=>o.key==='60.2'?'38.2':o.key
const workOpNote=o=>({
 '37.1':'从本机已同步的笔记中选取，不触发云同步',
 '37.11':'核对已存在的待办和本地关联，云端状态另行核实',
 '37.12':'限本人选定的已有任务，不补造远端记录',
 '44.2':'先在日记中解锁，标签留在日记里',
 '44.3':'经本人确认后保存，私人正文留在日记里',
 '51.7':'在意志之镜中单独确认，仅带回处理状态',
 '57.2':'在量表内计分，分值不进入目标历程',
 '60.2':'在语音模块确认音色和发送给服务商的短句'
})[o.key]||o.note
function workOpButton(g,o){
 if(!workReady(g))return '<p class="muted">在 App 中选择本人目标后可使用这项功能。</p>'
 const title=({
 '32.1':'选择失败复盘练习','33.2':'设计信念微实验','34.2':'选取改变资料','35.1':'定位改变卡点','36.2':'拆解实践动作',
 '8.3':'核对 WOOP 日志','8.4':'取回 WOOP 复盘','9.2':'生成或核对执行计划','9.4':'核对计划状态','9.5':'取回执行回顾',
 '22.1':'选取或新增行为','37.2':'选择本机待办','37.11':'核对写回记录','42.1':'用本次事件做复盘','42.2':'到失败复盘保存观察',
 '44.1':'解锁后选摘日记','45.3':'建立自我观察课题','46.6':'核对实际尝试','46.7':'对照预期与证据','47.2':'核查信念实验','49.2':'在未来军师中检验假设',
 '49.7':'开始检验或回填结果','49.8':'对照预测验算假设','50.1':'从经历提取火种','51.3':'带回已经选择的路线','52.1':'在美丽的敌人中登记承诺',
 '53.1':'在照见中封存预测','53.2':'核对已揭晓的预测','54.3':'匹配知行练习','54.4':'降低练习难度','55.1':'选择承受区间','55.3':'选择具体练习',
 '58.5':'开始这次专注','58.6':'查看本次专注进展','59.2':'选择冥想练习','60.2':'合成一段提醒语音'
 })[o.key]||o.title
 return item(title,workOpNote(o),'handoff:'+workOpKey(o),'route','sea','tile')
}
