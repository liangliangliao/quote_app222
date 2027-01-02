'use strict'

// A recommendation may only offer a choice. Access to the specialist, saving
// its record and adopting the result are separate, user-confirmed operations.
// Manual browsing remains available even for tools excluded from AI advice.
function guideAvailability(g,source=null){
 const out={allowed:[],reasons:{},preferred:[],stage:'new',direct:null,sourceId:null}
 const a=g?.act
 if(!a?.id||!a.name||!g.steps?.[g.at]||!Array.isArray(g.events)||!Array.isArray(g.experiments))return out
 const catalog=goalPathways.operations()
 // Primary ports such as 37.tree are not necessarily represented by any
 // numbered catalogue entry. 49.2 is already there; never invent 49.work.
 for(let id=1;id<=63;id++){
  const key=workPrimary(id)
  if(!goalPathways.describe(key))catalog.push({id,key,primary:true})
 }
 const stop=why=>{
  for(const o of catalog)out.reasons[o.key]=why
  return out
 }
 if(g.demo||!embedded)return stop('仅本人在 App 中的实际目标可调用专项')
 if(isClosed(g)||g.status==='paused'){
  out.stage=stateOf(g)
  return stop('当前目标已暂停或结束')
 }
 if(g.sourceWarning){
  out.stage='source'
  out.direct={title:'核对原目标',reason:'原记录已经变化，原来的计划可能不再适用。',cmd:'srcV2Hub'}
  return stop('请先核对关联来源')
 }
 const current=e=>!e.withdrawn&&e.rev===g.rev&&e.act===a.id&&sameObject(g,e)&&
  (!e.actionName||e.actionName===a.name)&&(!e.fieldAction||e.fieldAction.name===a.name)
 const events=g.events.filter(current)
 const receipts=workEvents(g).filter(current).map(e=>e.transfer)
 // Resolve a selected reference from the current action, never trust the
 // caller to supply the receipt's data or a different goal's record.
 const r=source==null?receipts[0]:receipts.find(t=>t.id===source.id)
 if(source!=null&&!r)return stop('来源已改变，请重新选择当前行动的记录')
 const d=r?.data||{}
 const focus=focusData(g),flow=workStage(g),stage=out.stage=flow.key
 const direct=(title,reason,cmd)=>{out.direct={title,reason,cmd}}
 direct(focus.label,focus.why,focus.cmd)
 if(stage==='wait'||stage==='pending')return stop('等待对方消息，暂不催办或判断结果')
 if(stage==='verify')return stop('先登记已选办法有无尝试和实际效果')
 if(!allowedToAct(g))return stop('当前尚不能推进行动')
 if(v2Blocked(g)&&stage==='window')direct('核对原安排',g.slot.summary||'时段或条件有变化，先确认再行动。','flow:slot')
 const actual=events.find(e=>e.result)
 const tried=!!actual?.did&&!!actual.observed?.trim()
 const fact=tried||events.some(e=>(e.fact||e.v2Import)&&e.observed?.trim())
 const readyToReview=tried||events.some(e=>e.known&&e.tried&&e.observed?.trim())
 const adopted=r&&events.some(e=>e.appliedReceipt===r.id)
 const recent=events.find(e=>e.transfer||e.result||e.appliedReceipt||e.operation||
   ['修改行动','前提已确认','复盘','按约定调整时间','办法反馈'].includes(e.kind))
 const active=r&&recent?.transfer?.id===r.id
 // An explicit selection may carry an older reference. Auto guidance stops
 // forwarding a source once the user changes the plan or records an outcome.
 if(r&&(active||source!=null)&&Number.isSafeInteger(r.id))out.sourceId=r.id
 const primary=[],prefer=(...keys)=>primary.push(...keys)
 let only=null,why=''
 const limit=(keys,reason)=>{only=new Set(keys);why=reason}
 const refCheck=['37.tree','49.2','49.7','49.8','49.11','37.11']
 const need=['prereq','uncertain','window','resource'].includes(stage)
 const hypothesis=active&&['49.2','49.7','49.8'].includes(r.operation)
 const tree=active&&r.operation==='37.tree'
 const todo=active&&['49.10','49.11','37.12','37.11'].includes(r.operation)
 const prior=receipts.find(t=>t.id===r?.source)
 const failed=hypothesis&&d.status==='CONTRADICTED'||tree&&prior?.module===49&&
  prior.data?.status==='CONTRADICTED'&&prior.data?.sourceId===r.recordId
 const changed=stage==='declined'||stage==='reject'||stage==='window'&&['limit','cancel'].includes(g.slot?.block)
 const linkedTree=hypothesis&&d.sourceId&&receipts.some(t=>t.operation==='37.tree'&&t.recordId===d.sourceId)
 const scheduled=receipts.find(t=>t.module===60)?.data?.scheduled===true
 const adjust=scheduled?['60.5']:[]
 const followReceipt=(title,reason)=>direct(title,reason,'workView:'+r.id)

 // A pause or a request to observe is not an invitation to press on.
 if(active&&((r.module===42&&['pause','exit'].includes(d.choice))||
    (r.module===46&&['EXIT','OBSERVE'].includes(d.decision)))){
  out.stage='reflect'
  followReceipt('查看这次决定','已保留这次选择，等有新情况再决定。')
  return stop('已选择观察、暂停或退出，不安排执行')
 }
 // Strong states override all incoming suggestions, including past success.
 if(stage==='decision'){
  limit(['1.1','1.2','1.work','11.work','12.work','51.work','51.3','64.2',
    '11.1','11.2','11.4','11.5','12.1','12.2','51.1','51.2','4.1','45.1'],'先决定是否继续，暂不安排执行')
  prefer('11.work','51.2','1.2','12.2')
 }else if(stage==='capacity'){
  limit(['29.work','59.2','59.work','10.work','10.1','10.2','29.1','29.2','29.3','29.5','29.7',
    '13.4','9.3','55.1','55.3','55.work','5.3',...adjust],'先恢复或减轻负荷，不催办原任务')
  prefer('29.2','29.work','10.2','59.2')
 }else if(changed||failed){
  limit(['48.6',...adjust,...(linkedTree?['37.tree']:[])],'原条件不成立，先换一条路')
  prefer('48.6')
  if(failed&&!changed){
   if(linkedTree)prefer('37.tree')
   followReceipt('核对反证与改道条件','观察与假设冲突。先核对这次结果，保留目标，再决定是否换路。')
  }
 }else if(active&&r.module===35&&d.trialId){
  limit(['46.7'],'先记录这次改变的实际效果，不重复建立试验')
  prefer('46.7')
  followReceipt('查看要验证的改变','先在现实中尝试。取得实际观察后再核验。')
 }else if(active&&['plan','cue','first'].includes(r.kind)&&r.next&&!adopted&&
          !['window','uncertain','prereq','resource'].includes(stage)&&!a.started){
  followReceipt('核对刚带回的建议','建议还没有采用。先看会改变哪一步，或保留原安排。')
  return stop('未采用的建议不能当作已执行的计划')
 }else if(stage==='next'&&planAvailable(g)){
  direct('核对并安排下一步','你已确认完成上一阶段。请看下一阶段的做法，决定是否采用。','nextAct')
  return stop('先确认下一阶段的动作，不重复上一项行动')
 }else if(stage==='confirm'||stage==='next'||stage==='partial'){
  // Never replace the completed part or offer to start the previous action.
  limit(['46.7','46.10','46.work','40.work','40.2','48.7','48.8','48.9','45.4','42.5',
    '53.2','58.7','22.3','22.4','64.6',...adjust],'保留已有产出，先核对现实结果')
  prefer('48.8','46.7','46.10')
 }else if(a.started){
  limit(['22.work','22.1','22.2','48.7','58.6',...adjust],'行动进行中，先记录事实或继续，暂不改计划')
  prefer('22.2','22.work')
 }else if(hypothesis&&d.hasFacts&&d.problemState==='VERIFYING'){
  limit(['49.8',...adjust],'有实际观察，先验算原假设')
  prefer('49.8')
  followReceipt('核对检验结果','已有观察，先与原来的预测作比较，确认后才能下结论。')
 }else if(hypothesis&&!d.hasFacts&&['READY','IN_PROGRESS','BLOCKED','DONE'].includes(d.actionState)){
  limit(['49.7','49.11',...adjust],'检验已经建立，按原进度继续，不重复建立')
  if(d.todoId&&d.actionState==='IN_PROGRESS')prefer('49.11')
  prefer('49.7')
  followReceipt('继续本次检验',d.actionState==='READY'?'已保存假设，尚未开始检验。':'等待实际观察。待办状态不能代替观察。')
 }else if(todo){
  const key={'49.10':'49.11','49.11':'49.7','37.12':'37.11','37.11':'37.tree'}[r.operation]
  limit([key,...adjust],'需要先核对关联的原记录')
  prefer(key)
  followReceipt('核对关联记录','同步的待办状态仍需与现实情况对照。')
 }else if((hypothesis||tree)&&d.observed){
  limit([...(linkedTree?['37.tree']:[]),'49.2','48.6',...adjust],'实际观察与满足前提须分别确认')
  if(linkedTree)prefer('37.tree')
  if(unmet(g))direct('用这条观察核对前提','核查已完成。请判断这条依据是否能说明前提成立。','workBasis:'+r.id)
  else followReceipt('核对这条观察','核查有了回音。请核实它是否足以支持这一步。')
 }else if(need||tree){
  limit([...refCheck,'46.2','2.1','7.2','37.5','51.4',...adjust],'先核实外部条件，再安排执行')
  if(tree)prefer('49.2','37.tree')
  else prefer('37.tree','49.2')
 }else if(active&&r.kind==='fact'&&!adopted){
  direct('核对并记录这次观察','带回的内容还没有记为本次观察，不能据此认定达成。','workView:'+r.id)
  return stop('请先核对带回的事实，再选择复盘或验收')
 }else if(stage==='attempted'&&!readyToReview){
  // The app also uses "blocked" for an attempt without a recorded fact.
  limit(['22.2','22.work','7.1','7.work','16.2','37.5','29.1'],'还没有足够的事实，先补充发生了什么')
  prefer('22.2','7.1')
  direct('补充实际发生的事','还没有可对照的现实记录。','result')
 }else{
  const applied=recent?.operation&&goalPathways.continueApplied(g,recent)
  if(applied)prefer(applied.targetKey)
  if(r&&(active||adopted))prefer(...workReceiptOps(g,r))
  prefer(...flow.ops)
  if(stage==='start')prefer('8.2','14.2')
  if(stage==='skill')prefer('26.3','36.1')
  if(stage==='people')prefer('2.2','3.1')
  if(stage==='mind')prefer('33.1','47.1')
  if(stage==='idle')prefer('37.5','16.2')
  if(stage==='change')prefer('35.2')
 }


 const localBlocker=goalPathways.localBlocker(g)
 const focusSession=receipts.find(t=>t.module===58&&t.recordId)
 const past=(...keys)=>receipts.some(t=>keys.includes(t.operation)&&t.recordId)
 const factsPending=g.experiments.some(t=>!t.feedback&&t.appliedTo===a.id)
 const failedTrial=g.trials?.find(t=>t.act===a.id&&t.rev===g.rev&&t.known&&t.bridge?.op)
 const learned=events.some(e=>e.learning&&!e.savedLesson)
 const failedOp=failedTrial&&failedTrial.effect!=='解决了'?failedTrial.bridge.op:null
 const excluded=new Set([
  '13.1','13.5','29.6','37.1','37.2','37.12','45.6','49.10','51.7',
  '53.5','54.6','55.2','59.1','59.3','59.4','60.2','64.1','64.7'
 ])
 const voluntary=new Set([19,20,21,24,38,43,44,50,52,56,57,61,62,63])
 const reference=new Set([19,20,21,28,30,31,32,34,54])
 const protect='由你主动选用，不自动推荐或读取'
 const needFacts='还没有相应的实际观察'
 function deny(o){
  const k=o.key,id=o.id
  const native=o.primary||workExact(o)
  if(!db.use&&(o.ref||reference.has(id)))return '知识参考已关闭'
  if(voluntary.has(id)||excluded.has(k)||o.mode==='silence')return protect
  if(only&&!only.has(k))return why
  if(k===failedOp)return '上次这项尝试没有解决问题，优先换个条件'
  if(!native){
   const blocked=localBlocker(o)
   if(blocked)return blocked
  }
  // Mirror doWork and the native WOOP / ActionMind publication contract.
  if(native&&[8,9,58,60].includes(id)&&k!=='60.5'&&(g.hold||unmet(g)||v2Blocked(g)||isLate(a)))return '当前条件或时段尚未核实'
  if(native&&(id===8||id===9)){
   const linked=receipts.some(t=>t.module===id&&t.recordId)
   if(!linked&&g.status!=='active')return '解除阻碍并确认当前行动后再生成计划'
   if(!linked&&['8.3','8.4','9.4','9.5'].includes(k))return '还没有本次行动的关联计划'
   if(!linked&&id===9&&!a.date&&!a.time&&!(a.ifThen?.when&&a.ifThen?.response))return '先约定时间或触发条件'
  }
  if(k==='46.7'&&active&&r.module===35&&d.trialId)return ''
  if(k==='37.tree'&&!need&&!hypothesis&&!tree&&!todo&&stage!=='unknown'&&stage!=='idle'&&stage!=='attempted')return '当前没有需要核查的前提'
  if(k==='49.8'&&!(hypothesis&&d.hasFacts&&d.problemState==='VERIFYING'))return '取得本次实际观察后才能验算'
  if(k==='49.7'&&!(hypothesis&&!d.hasFacts&&['READY','IN_PROGRESS','BLOCKED','DONE'].includes(d.actionState))&&
     !(todo&&r.operation==='49.11'))return '先保存一条待检验的假设'
  if(k==='49.11'&&!(active&&r.module===49&&d.todoId&&!d.hasFacts))return '尚未关联本次检验的待办'
  if(k==='37.11'&&!(active&&r.module===37&&d.todoId))return '尚未关联原问题树的待办'
  if(k==='60.5'&&!scheduled)return '本次行动没有已排定的语音提醒'
  if(k==='58.6'&&!focusSession)return '尚未开始本次专注'
  if(k==='22.3'&&focusSession?.data?.state!=='finished')return '本次专注尚无结束记录'
  if(k==='53.2'&&!past('53.1','53.work','53.2'))return '先封存一次预测，之后再核对'
  if(['8.5','32.5'].includes(k)&&events.filter(e=>e.result&&e.did).length<2)return '需要多次实际尝试'
  if(['35.3','35.5','42.4','64.6'].includes(k)&&!g.experiments.some(x=>x.appliedTo===a.id))return '尚无本次行动的改变试验'
  if(factsPending&&(o.mode==='change'||['48.work','48.6','48.5','36.2','25.work','35.work'].includes(k)))return '先回填原试验的实际观察'
  if(o.mode==='learn'&&!learned)return '需要一次有帮助且尚未保存的观察'
  if((o.mode==='review'||['42.work','42.3','35.4','64.5'].includes(k))&&!readyToReview&&
      !['46.7','53.2'].includes(k))return needFacts
  if((['46.7','46.work','40.2','47.3','48.8','46.8','46.9'].includes(k)||o.mode==='gate')&&!fact&&stage!=='confirm')return needFacts
  if(['42.1','42.2','42.work','64.5'].includes(k)&&(!['attempted','change'].includes(stage)||
       recent?.kind==='复盘'||active&&r.module===42))return '只针对尚需复盘的实际尝试'
  return ''
 }
 for(const o of catalog){
  const reason=deny(o)
  if(reason)out.reasons[o.key]=reason
  else out.allowed.push(o.key)
 }
 if(source==null&&r&&voluntary.has(r.module))out.sourceId=null
 out.preferred=[...new Set(primary)].filter(k=>out.allowed.includes(k))
 return out
}
