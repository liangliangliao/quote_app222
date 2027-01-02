'use strict'
// The model can name an operation. Only this page can resolve that name into a
// local action. Never execute a command, URL or field value supplied by a model.
const guideStates=new Map()
let guideVisible=true, guideGraphPromise, guideNoteDraft=null
async function loadCapabilityGraph(){
 if(globalThis.ZHIXING_GRAPH)return globalThis.ZHIXING_GRAPH
 if(!guideGraphPromise)guideGraphPromise=invoke('capabilityGraph').catch(e=>{guideGraphPromise=null;throw e})
 return guideGraphPromise
}
function guideDescribe(id){
 if(typeof id!=='string')return null
 const row=goalPathways.describe(id)
 if(row)return row
 const m=Number(id.split('.')[0])
 if(!Number.isInteger(m)||m<1||m>63||workPrimary(m)!==id)return null
 const first=goalPathways.describe(m+'.1')
 return {id:m,key:id,name:m===37?'问题树':first?.name||workName(m),
  title:m===37?'必要前提':workTitles[m],mode:'specialist',when:m===37?'必要条件未知':first?.when,
  skip:first?.skip,note:m===37?'列出需要核查的条件、核查动作与证据。':workTitles[m]}
}
const describeChoice=id=>{const o=guideDescribe(id);return o?o.title.startsWith(o.name)?o.title:o.name+' · '+o.title:''}
const guideEligible=g=>embedded&&booted&&!!g&&!g.demo&&!db.welcome&&!isClosed(g)&&g.status!=='paused'&&!g.sourceWarning
const guideSame=(g,e)=>e.rev===g.rev&&e.act===g.act.id&&sameObject(g,e)&&!e.withdrawn&&(!e.actionName||e.actionName===g.act.name)
const guideCurrentEvents=g=>g.events.filter(e=>guideSame(g,e))
const guideLatest=g=>guideCurrentEvents(g).find(e=>e.transfer)?.transfer
const guideSessionKey=g=>JSON.stringify([g.id,g.rev,g.act.id,g.act.name,fulfillment(g).objectId])
const guideText=(x,n=200)=>typeof x==='string'?Array.from(x.trim()).slice(0,n).join(''):''
const guidePrivate=id=>[24,38,43,44,50,55,56,57,59,60,61,62,63].includes(Number(id))
// A specialist reply is distinct from a user-confirmed fact. Free text of
// imported, personal or reflective records stays on the device.
function guideLastObservation(g){
 const e=guideCurrentEvents(g).find(e=>typeof e.observed==='string'&&e.observed.trim()&&
  !e.transfer&&!e.reference&&!e.v2Import&&!e.appliedReceipt&&!e.source&&
  !e.chain?.some(guidePrivate))
 return guideText(e?.observed,410)||'尚无可分享的现实反馈'
}
function guideReceiptSummary(g){
 const transfers=guideCurrentEvents(g).filter(e=>e.transfer).slice(0,3)
 const rows=transfers.map(e=>{
  const r=e.transfer,d=r.data||{}
  if(!workSourcePublic(g,r))return '自选工具已返回，内容留在本机，未判定任务结果'
  const fields=[r.operation,guideText(r.kind,24),g.events.some(t=>t.appliedReceipt===r.id&&guideSame(g,t))?'已采用':'仅带回']
  if([37,49].includes(r.module)){
   for(const k of ['status','problemState','actionState'])if(typeof d[k]==='string'&&/^[a-z_]+$/i.test(d[k]))fields.push(k+'='+d[k])
   if(d.hasFacts)fields.push('已登记观察')
   if(d.todoId)fields.push('已绑定待办')
   if(['37.tree','49.2','49.7','49.8'].includes(r.operation)){
    if(d.need)fields.push('待查 '+guideText(d.need,110))
    if(d.observed)fields.push('核查观察 '+guideText(d.observed,190))
    if(d.counter)fields.push('备选 '+guideText(d.counter,95))
   }
  }
  if([35,42,46].includes(r.module)){
   for(const k of ['choice','decision'])if(/^[A-Za-z_]+$/.test(d[k]||''))fields.push(k+'='+d[k])
   if(d.trialId)fields.push('已有待验证试验')
   if(d.observed)fields.push('本次观察 '+guideText(d.observed,160))
   if(d.change)fields.push('拟改变 '+guideText(d.change,100))
  }
  if(r.next&&!d.observed&&['first','cue','plan'].includes(r.kind))fields.push('建议 '+guideText(r.next,110))
  return fields.join(' / ')
 })
 return '本行动专项记录（由近到远，建议未必采用）　'+(rows.join(' ｜ ')||'暂无')
}
function aiOperationScope(g){
 // Local comparison only. Exclude running timer ticks, unrelated objectives and
 // other revisions. A changed outcome without a new ID still invalidates advice.
 const events=guideCurrentEvents(g)
 return JSON.stringify([guideSessionKey(g),g.title,g.standard,g.why,g.policy,g.steps,g.at,
  g.act.first,g.act.need,g.act.checked,g.act.proof,g.act.started,g.act.date,g.act.time,g.act.ifThen,
  g.status,stateOf(g),g.hold,g.help?.id,g.slot,g.sourceWarning,g.fulfil,g.block,
  events[0]?.id,events[0]?.operation,events[0]?.kind,guideLastObservation(g),guideReceiptSummary(g),stepContext(g),db.use])
}
function initialGuideOptions(){
 const keys=goalPathways.operations().map(o=>o.key)
 for(let i=1;i<=63;i++) keys.push(workPrimary(i))
 return [...new Set(keys)].filter(id=>{
  const o=guideDescribe(id)
  return o&&!guidePrivate(o.id)&&![19,20,21,52].includes(o.id)&&
   (db.use||(!o.ref&&![28,30,31,32,34,54].includes(o.id)))&&
   !['host','silence','review','gate','evidence','observation','learn','result','forecast'].includes(o.mode)&&
   !['49.7','49.8','37.2','8.3','8.4','9.4','9.5','53.2','58.6','64.4','64.5','64.6','64.7'].includes(id)
 })
}
function guideContext(g,access=guideAvailability(g),st=guideStates.get(g.id)){
 const a=g.act,events=guideCurrentEvents(g),e=events.find(x=>x.operation||x.transfer||x.result)
 const notes=st?.notesKey===guideSessionKey(g)?st.notes||[]:[]
 const stateLabel=guideText(focusData(g).name)
 return [
  '目标：'+guideText(g.title,300),'验收标准　'+guideText(g.standard,480),
  '本人理由与限制　'+guideText(g.why,250),'本人优先考虑　'+guideText(g.policy?.rule),
  '当前阶段　'+guideText(g.steps[g.at]?.name)+'，已确认 '+counts(g)+'/'+g.steps.length,
  '计划　'+guideText(g.steps.map(s=>guideText(s.name,70)+(s.done?'（已确认）':'')).join(' ｜ '),780),
  stepContext(g),'当前对象　'+guideText(g.fulfil?.label),(g.status==='next'?'上次行动　':'当前行动　')+guideText(a.name),'首步　'+guideText(a.first),
  '怎样核对　'+guideText(a.proof),'必要前提　'+(guideText(a.need)+(a.need?(a.checked?'（已核对）':'（待核对）'):'未指定')),
  '安排　'+guideText(a.date,16)+' '+guideText(a.time,10)+(a.started?'，已开始计时，实际产出待确认':''),
  '进展　'+stateLabel+' / '+access.stage+' / '+g.status,
  '限制　'+guideText(g.hold?.key,32)+' '+guideText(g.block,180),
  '最近操作　'+(guideText(e?.operation,20)||guideText(e?.transfer?.operation,20)||'无')+(e?.result?(e.did?'，已尝试':'，未确认尝试'):''),
  '本人实际反馈　'+guideLastObservation(g),guideReceiptSummary(g),
  '知识参考　'+(db.use?'可以按需推荐':'已关闭，跳过依赖知识参考的功能'),
  '当前主线　'+guideText(access.direct?.title)+' '+guideText(access.direct?.reason),
  '本地流程提示（仅供比较）　'+access.preferred.join('、'),
  ...(st?.skipScope===aiOperationScope(g)&&st.skip?.length?['此刻不考虑　'+st.skip.join('、')]:[]),
  ...notes.slice(-2).map(x=>'用户补充（未核实）　'+guideText(x,480)),
  '只依据上述信息，先判断是否需要专项。区分当前最有帮助的操作和未来条件满足后可能需要的操作。'
 ].join('\n')
}
function aiOperationChoices(rows){
 const seen=new Set(),list=[]
 for(const r of Array.isArray(rows)?rows:[]){
  if(!guideDescribe(r?.operationId)||seen.has(r.operationId)||!['current','possible'].includes(r.phase))continue
  if(r.alternativeId&&(!guideDescribe(r.alternativeId)||r.alternativeId===r.operationId))continue
  if(!['problem','condition','reason','difference','next'].every(k=>typeof r[k]==='string'&&r[k].trim()))continue
  seen.add(r.operationId)
  list.push(r)
 }
 return [...list.filter(x=>x.phase==='current'),...list.filter(x=>x.phase==='possible')].slice(0,5)
}
// Actionable explanations are anchored in the actual operation's deliverable.
// No model-supplied route, command or source ID can be forwarded to WorkOrder.
function guideReceiptFor(g,id,access){
 const r=guideLatest(g)
 if(!r||!workSourcePublic(g,r)||!access.sourceId||Number(access.sourceId)!==r.id||!workGet(r.id))return null
 const actual=goalPathways.relation(r.operation)?.targetKey===id
 const investigation=(r.operation==='37.tree'&&['49.2','37.tree','37.12','37.11'].includes(id))||
  (r.module===49&&['49.7','49.8','49.10','49.11','37.tree','48.6'].includes(id))
 if(!actual&&!investigation&&!workReceiptOps(g,r).includes(id))return null
 return r
}
function guideCommand(g,id,access){
 const o=guideDescribe(id)
 if(!o||!access.allowed.includes(id))return null
 if(o.mode==='specialist'||(o.id<64&&workExact(o))){
  const source=guideReceiptFor(g,id,access)
  return 'handoff:'+(o.mode==='specialist'?id:workOpKey(o))+(source?'@'+source.id:'')
 }
 const source=typeof workLocalSource==='function'&&workLocalSource(g,id,access)
 return 'pathV2:'+id+(source?'@'+source:'')
}
function openGuidedOperation(id){
 const g=goal()
 if(!workReady(g))return notify('请先回到进行中的个人目标')
 const access=guideAvailability(g),cmd=guideCommand(g,id,access)
 if(!cmd)return notify(access.reasons?.[id]||'情况已变化，先核对这一步的条件')
 // route() dispatches only a command assembled from the local registry above.
 return route(cmd)
}
function guideLocalChoice(id,g){
 return btn(esc(workOperationLabel(id)||describeChoice(id)),'guideLocal:'+id,'soft min')
}
function guideActionButton(mode,id,title,enabled){
 if(!enabled)return ''
 const command=mode==='new'?'guidePrefer:':mode==='guide'?'guidePick:':'pickCapability:'
 return btn(esc(title),command+id,'soft min')
}
function aiCapabilitySection(mode,choices,jev){
 if(mode==='one')return ''
 const g=goal(),initial=mode==='new'&&pending.mode==='new'
 const live=mode==='guide'||mode==='current'&&suggestion?.operationScope===aiOperationScope(g)
 const access=live?guideAvailability(g):null
 const all=aiOperationChoices(choices),available=id=>initial||!!access?.allowed.includes(id)
 const current=all.filter(x=>x.phase==='current'&&available(x.operationId))
 const possible=all.filter(x=>x.phase==='possible')
 const blocked=all.filter(x=>x.phase==='current'&&!available(x.operationId))
 const render=(r,i)=>{
  const id=r.operationId,o=guideDescribe(id),alt=guideDescribe(r.alternativeId)
  const predicted=r.phase==='possible',score=jev?.status==='JEV'?jev.answers?.['cap_'+id]:null
  const name=describeChoice(id),other=alt?describeChoice(alt.key):''
  const picked=initial&&pending.entryChoice
  const local=o.mode!=='specialist'&&!workExact(o)
  const from=!predicted&&access?(local&&typeof workLocalSource==='function'?
    workGet(workLocalSource(g,id,access))?.transfer:guideReceiptFor(g,id,access)):null
  const label=initial?(picked===id?'已选为首项':'建立目标后先用这项'):'使用「'+o.title+'」'
  const why=predicted?r.condition:r.reason
  const detail=`<div class="guideBody">
   <p><b>${predicted?'可能需要':'适用条件'}</b>　${esc(predicted?r.reason:r.condition)}</p>
   ${alt?`<div class="guideCompare"><strong>${esc(other)}</strong>
    ${r.common?'<p>共同点　'+esc(r.common)+'</p>':''}
    <p>${esc(r.difference)}</p>
    ${!predicted&&available(alt.key)?guideActionButton(mode,alt.key,initial?(picked===alt.key?'已选此替代项':'改选此项'):'改用「'+alt.title+'」',true):''}
    ${!predicted&&access&&!available(alt.key)?'<small>'+esc(access.reasons[alt.key]||'暂不符合条件')+'</small>':''}
    </div>`:'<p>'+esc(r.difference)+'</p>'}
   <p><b>怎样验证</b>　${esc(r.next)}</p>
   ${Number.isFinite(score?.score)?'<small>JEV适用性复核 '+Math.round(score.score*100)+'/100，仅反映当前匹配程度。</small>':''}
   ${link(alt?'对照这两项的输入与产出':'查看前后关联','net:'+id+(alt?'@'+alt.key:''),'layers')}
   </div>`
  return `<section class="guideChoice">
   <div class="line wrap">${small(predicted?'可能遇到':i===0?'建议先做':'可选 '+(i+1),predicted?'gray':'sea')}<strong>${esc(name)}</strong></div>
   <p>${esc(r.problem)}</p><p>${esc(why)}</p>
   ${from?'<small>将带入上一步的结果 · '+esc(from.title)+'</small>':''}
   ${guideActionButton(mode,id,label,!predicted&&available(id))}
   ${!initial&&!predicted&&available(id)?origByKey(id,from?.id,r,mode):''}
   ${i===0&&!predicted?detail:'<details class="more"><summary>查看差异和验证办法</summary>'+detail+'</details>'}
   </section>`
 }
 return (mode==='guide'?'':'<h3 class="gap">先从哪里入手</h3>')+
  (jev&&jev.status!=='JEV'?'<p class="muted">JEV 本次没有返回复核结果，下方仅显示大模型建议。</p>':'')+
  current.map(render).join('')+
  (blocked.length?'<p class="muted">有建议暂不符合当前条件，已保留原行动。</p>':'')+
  (possible.length?'<details class="guideForecast"><summary>接下来可能遇到什么 · '+possible.length+'</summary><small>以下情况有待验证，暂不启动。</small>'+possible.map(render).join('')+'</details>':'')
}
function chooseAICapability(id){
 const g=goal()
 if(!suggestion||suggestion.mode!=='current'||suggestion.operationScope!==aiOperationScope(g))
   return notify('当前行动或事实已变化，请重新分析')
 if(!wasOffered(suggestion,id,g))return notify('这项功能当前不可用，先核对条件')
 openGuidedOperation(id)
}
function wasOffered(result,id,g){
 const access=guideAvailability(g)
 return access.allowed.includes(id)&&result?.recommendations?.some(r=>r.phase==='current'&&
  access.allowed.includes(r.operationId)&&(r.operationId===id||r.alternativeId===id))
}
function guidePrefer(id){
 if(suggestion?.mode!=='new'||pending.mode!=='new'||!suggestion.recommendations?.some(r=>r.phase==='current'&&(r.operationId===id||r.alternativeId===id)))return
 pending.entryChoice=id;pending.manualChoice=true;optionsPage()
}
function guideInitialPick(){
 const g=goal(),entry=savedStart(g)
 if(!entry||!guideAvailability(g).allowed.includes(entry.id))return notify('当前状态变化，请重新分析')
 openGuidedOperation(entry.id)
}

// Keep the opt-in and clarifications scoped to this WebView session. Only
// business results confirmed through the normal workspace enter goal history.
const aiDescribe=guideDescribe
const aiAllowed=(g,id)=>guideAvailability(g).allowed.includes(id)
function guideCleanup(){
 for(const id of guideStates.keys()){
  const target=db.goals.find(g=>g.id===id)
  if(!target||isClosed(target)||target.status==='paused'){
   guideStates.delete(id)
   invoke('guideDisable',{goal:id}).catch(()=>{})
  }
 }
 for(const [id,st] of guideStates){
  if(st.once&&(goal()?.id!==id||st.scope!==aiOperationScope(goal())))guideStates.delete(id)
 }
}
function guideReceiptSlot(g,r){
 if(!guideEligible(g)||r.id!==guideLatest(g)?.id)return ''
 return '<div id="receiptGuide" data-transfer="'+r.id+'">'+guidePanel(g,true)+'</div>'
}
function guidePanel(g,receipt=false){
 if(!guideEligible(g))return ''
 const st=guideStates.get(g.id),scope=aiOperationScope(g)
 const entry=savedStart(g)
 const first=entry&&guideDescribe(entry.id)
 const graph=link('功能关系图','net','layers')
 const heading='<div class="line wrap"><h2>'+(st?(st.once?'这一次的建议':'AI 全程引路'):'这一步需要帮助吗？')+'</h2>'+graph+'</div>'
 const firstCard=first?'<div class="guideFirst"><b>已保留的起点</b>　'+esc(describeChoice(first.key))+
  (aiAllowed(g,first.key)?btn('进入这一步','guideInitialPick','min soft'):'<p>目前条件有变化，先核对原行动。</p>')+'</div>':''
 if(!st)return '<section class="guidePanel off">'+heading+firstCard+
  (receipt===true?'':localOptions(g,first?.key))+
  '<div class="guideButtons">'+btn('说说情况，问 AI','askOnce','soft min','msg')+
   link('启用全程引路','guideEnable','bulb')+'</div></section>'
 const ok=st.scope===scope,live=ok&&st.result,access=guideAvailability(g)
 const direct=access.direct
 const footer=(direct?.cmd&&!receipt?btn(esc(direct.title),'guideDirect','min'):'')+
  (st.running?'':link('补充情况','guideNote','pen'))+link(st.once?'收起建议':'关闭引路','guideDisable')+
   (st.once&&!st.running?link('启用全程引路','guideEnable','bulb'):'')
 const tip=st.notesKey===guideSessionKey(g)&&st.notes?.length?
  '<div class="guideNote">你补充了　'+esc(short(st.notes.at(-1),65))+'</div>':''
 const reject=live?.recommendations?.some(r=>r.phase==='current')?link('换个做法','guideOther'):''
 return '<section class="guidePanel">'+heading+firstCard+tip+
  (live?'<p class="guideDecision">'+esc(live.decision)+'</p>'+
    (live.nextQuestion?'<div class="guideClarify"><b>还差一个信息</b><p>'+esc(live.nextQuestion)+'</p>'+btn('补充回答','guideNote','soft min')+'</div>':'')+
    aiCapabilitySection('guide',live.recommendations,live.jev)+
    (!live.recommendations.some(r=>r.phase==='current')&&direct?.reason?'<p class="guideReason">'+esc(direct.reason)+'</p>':''):
   st.running?'<p role="status">正在对照进展、操作条件和可选路径…</p>':
   st.error&&ok?'<p>这次没有取得 AI 建议。可以继续按本地流程处理，或检查模型设置后重试。</p>'+btn('重试判断','guideRetry','soft min')+localOptions(g):
   '<p>根据最新的行动记录重新判断。</p>')+
  '<div class="guideButtons">'+reject+footer+'</div></section>'
}
function paintGuidance(g){
 if(goal()!==g||tab!=='today')return
 const panel=$('#guidePanel')
 if(panel)panel.innerHTML=guidePanel(g)
 const summary=$('#outcomeGuide')
 if(summary&&D.open&&summary.dataset?.event===latestPublicResult(g)?.id)
  summary.innerHTML=guidePanel(g,'outcome')
 const sheet=$('#receiptGuide')
 if(sheet&&D.open&&Number(sheet.dataset?.transfer)===guideLatest(g)?.id)
  sheet.innerHTML=guidePanel(g,true)
}
let guideEnabling=false
async function guideEnable(){
 const g=goal()
 if(!guideEligible(g)||guideStates.has(g.id)&&!guideStates.get(g.id).once||guideEnabling)return
 guideEnabling=true
 const scope=aiOperationScope(g)
 try{
  const previous=guideStates.get(g.id)
  const accepted=await invoke('guideEnable',{goal:g.id,question:guideContext(g)})
  if(!accepted)return
  if(goal()!==g||!guideEligible(g)||scope!==aiOperationScope(g)){
   invoke('guideDisable',{goal:g.id}).catch(()=>{});return
  }
  guideStates.set(g.id,{scope:null,running:false,result:null,error:false,notesKey:previous?.notesKey,notes:previous?.notes||[]})
  paintGuidance(g)
  guideTick(g)
 }finally{guideEnabling=false}
}
function guideDisable(){
 const g=goal();guideStates.delete(g.id)
 invoke('guideDisable',{goal:g.id}).catch(()=>{})
 paintGuidance(g)
}
function guideRetry(){
 const g=goal(),st=guideStates.get(g.id);if(!st||st.running)return
 st.scope=null;st.error=false;st.result=null;guideTick(g)
}
function guideCanSend(g){
 if(!guideEligible(g)||!guideVisible||tab!=='today')return false
 if(!D.open)return true
 const summary=$('#outcomeGuide')
 if(summary?.dataset?.event&&summary.dataset.event===latestPublicResult(g)?.id)return true
 const sheet=$('#receiptGuide')
 return !!sheet?.dataset?.transfer&&Number(sheet.dataset.transfer)===guideLatest(g)?.id
}
async function guideTick(g){
 const st=guideStates.get(g?.id)
 if(!st||!guideCanSend(g)||st.running)return
 const scope=aiOperationScope(g)
 if(st.scope===scope||st.once&&st.scope!==null)return
 if(st.notesKey!==guideSessionKey(g)){st.notesKey=guideSessionKey(g);st.notes=[]}
 if(st.skipScope!==scope)st.skip=[]
 st.scope=scope;st.result=null;st.error=false;st.running=true
 const access=guideAvailability(g)
 const allowed=access.allowed.filter(k=>!st.skip.includes(k))
 paintGuidance(g)
 try{
  const result=await invoke(st.once?'ai':'guide',{...fieldContext(g),...(st.once?{focus:true}:{}),question:guideContext(g,access,st),allowed})
  if(guideStates.get(g.id)!==st||!guideEligible(g))return
  if(goal()!==g||scope!==aiOperationScope(g)||!guideVisible){
   if(st.once)guideStates.delete(g.id)
   else st.scope=null
   return
  }
  if(!result&&st.once){guideStates.delete(g.id);paintGuidance(g);return}
  if(!result||typeof result.decision!=='string'||!result.decision.trim()){st.error=true;return}
  const choices=aiOperationChoices(result.recommendations).filter(r=>r.phase==='possible'||!st.skip.includes(r.operationId))
   .map(r=>r.alternativeId&&r.phase==='current'&&!allowed.includes(r.alternativeId)?{...r,alternativeId:''}:r)
  st.result={decision:result.decision,recommendations:choices,nextQuestion:guideText(result.nextQuestion,220),jev:result.jev}
 }catch(_){
  if(guideStates.get(g.id)===st){st.error=true;if(!guideVisible&&!st.once)st.scope=null}
 }finally{
  st.running=false
  if(guideStates.get(g.id)===st&&goal()===g){
   paintGuidance(g)
   if(!st.once&&guideCanSend(g)&&st.scope!==aiOperationScope(g))guideTick(g)
  }
 }
}
function guidePick(id){
 const g=goal(),st=guideStates.get(g.id)
 if(!st||st.scope!==aiOperationScope(g)||!guideEligible(g)||!wasOffered(st.result,id,g))
  return notify('当前情况已改变，请等待最新建议')
 openGuidedOperation(id)
}
function guideDispatch(cmd,k){
 if(cmd==='guideLocal'){openGuidedOperation(k);return true}
 if(!['guideNote','guideNoteSend','guideOther','guideDirect'].includes(cmd))return false
 const g=goal(),st=guideStates.get(g.id)
 if(!st||!guideEligible(g)){notify('请先开启当前目标的引路');return true}
 if(cmd==='guideDirect'){
  const direct=guideAvailability(g).direct
  if(direct?.cmd)route(direct.cmd)
  return true
 }
 if(st.running){notify('正在比较当前可选做法');return true}
 if(cmd==='guideOther'){
  const current=st.result?.recommendations.filter(r=>r.phase==='current')
  if(!current?.length||st.scope!==aiOperationScope(g))return true
  st.skipScope=st.scope
  st.skip=[...new Set([...(st.skip||[]),...current.map(r=>r.operationId)])]
  guideRetry()
 }else if(cmd==='guideNote'){
  guideNoteDraft={scope:aiOperationScope(g),state:st}
  show('补充当前情况',contextBar(g)+field('guideDetails',st.result?.nextQuestion||'你眼下最想解决什么？','',
   '例如，已收到通知，报名窗口要等到下个月才开放。','area','maxlength="480"')+
   '<p class="muted">只发给已授权的服务，供本次行动参考。这里的描述不会成为完成证据。</p>',
   '重新比较','guideNoteSend')
 }else{
  const note=v('guideDetails')
  if(!note){fail('请先写一句情况说明。');return true}
  if(guideNoteDraft?.state!==st||guideNoteDraft.scope!==aiOperationScope(g)){fail('原来的行动有变化，请返回后再试。');return true}
  st.notesKey=guideSessionKey(g);st.notes=[...(st.notes||[]),note].slice(-2)
  st.skip=[];guideNoteDraft=null
  close();guideRetry()
 }
 return true
}
