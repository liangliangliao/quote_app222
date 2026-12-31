'use strict'
// Source data has its own version. The local plan, opportunity, step and
// observation IDs are separate and must all match before writing back.
const boundSourceTypes={
 mentor:['向己目标导师','当前有效步骤、验收依据，可回填原步骤反馈','target'],
 growth:['六模块证据成长','核对策略和本轮建议，私密旅程留在原页','sprout'],
 todo:['待办目标','接续本机待办目标的开放步骤，可回填本地复盘','today'],
 task:['Microsoft To Do','已同步到本机的未完成任务，最多显示 200 项','list'],
 strategist:['未来军师','读取战役目标、胜利条件及可执行行动','route'],
 tree:['知行树','读取当前目标和价值方向','sprout']
}
function sourceMenu(){
 show('接着以前的目标做',hint('按来源编号关联。同名目标保持分开，选择后可编辑。')+
   Object.entries(boundSourceTypes).map(([k,[label,note,icon]])=>item(label,note,'loadSource:'+k,icon)).join(''))
}
const sourceKind=g=>(g.origin||'').split('-')[0]
const sourceLabel=g=>boundSourceTypes[sourceKind(g)]?.[0]||'原目标'
const sourceObject=g=>g.fulfil?.objectId||''
const sourceLive=(g,b)=>!!b&&g.origin===b.row.key&&b.object===sourceObject(g)
const sourceSignature=r=>JSON.stringify(Object.keys(r||{}).sort().map(k=>[k,r[k]]))
const sourceEqual=(a,b)=>sourceSignature(a)===sourceSignature(b)
const sourceKeyText=r=>[r.status,r.due&&'原时段 '+r.due,r.scheduled&&'原任务有提醒',r.receipt&&'仍须核实实际结果',
 r.strategy&&'策略 · '+r.strategy,r.action&&'可选行动 · '+r.action].filter(Boolean).join('　')
const sourceOutcome={'做完了':'completed','做了一部分':'partially_completed','遇到阻碍':'blocked','还没开始':'not_started'}
function sourceBound(g,row){
 g.origin=row.key;g.sourceVersion=row.version
 g.sourceBinding={row:{...row},object:sourceObject(g),rev:g.rev,
   watch:!!g.sourceBinding?.watch&&sourceLive(g,g.sourceBinding),
   act:row.stepId&&g.act?.name===row.action?g.act.id:''}
 delete g.sourceWarning
}
function sourceEvent(g){
 const b=g.sourceBinding
 if(!sourceLive(g,b)||g.sourceWarning||!b.act||!['mentor','todo'].includes(sourceKind(g))||b.rev!==g.rev)return null
 return g.events.find(e=>e.result&&sourceOutcome[e.kind]&&e.act===b.act&&e.rev===b.rev&&
   (e.objectId||'')===b.object&&e.what===b.row.action&&!e.withdrawn)||null
}
function sourceTools(g){
 if(!g.origin||!boundSourceTypes[sourceKind(g)])return ''
 const e=sourceEvent(g)
 const text=g.sourceWarning?'原目标待核对':e&&!e.sourceReceipt?'回填'+sourceLabel(g):'核对'+sourceLabel(g)
 return link(text,e&&!e.sourceReceipt?'srcV2Feedback':'srcV2Hub','flag')
}
function sourceHub(g){
 const b=g.sourceBinding,r=b?.row,e=sourceEvent(g)
 const message=g.sourceWarning||(!sourceLive(g,b)?'需要重新核对来源和对象，暂不回填。':
   r.receipt?'任务已勾选。行动结果和目标达成还需你确认。':
   e?.sourceReceipt?'已回填本次事实，未自动确认目标达成。':
   e?'只回填你核对的这一次结果。':
   b.act&&b.rev===g.rev&&['mentor','todo'].includes(sourceKind(g))?'记录这一步的实际结果后，可选择回填。':
   '可重新读取原目标。不会自动覆盖当前计划。')
 show(sourceLabel(g)+' · 关联详情',
   hint(esc(r?.title||g.title),r?.version?'上次核对 · '+r.version:'关联来源')+
   (r?'<p class="slim">'+esc(sourceKeyText(r))+'</p>':'')+
   '<p class="muted gap">'+esc(message)+'</p>'+
   (e&&!e.sourceReceipt?item('核对并回填原步骤',e.observed||e.kind,'srcV2Feedback','pen'):'')+
   item('重新读取来源','对比原目标、当前步骤和本地计划','srcV2Refresh','route')+
   (sourceLive(g,b)?item(b.watch?'关闭回到知行时核对':'回到知行时核对这个目标',
     '仅读取本机已关联的目标。发现版本变化会暂停旧提醒，计划由你决定。','srcV2Watch','clock'):'')+
   link('解除关联，保留本地计划','srcV2Detach'))
}
function sourceImport(i,explicit=false){
 const r=sourceRows[i]
 if(!r)return
 const bound=db.goals.find(x=>x.origin===r.key)
 if(bound){
  db.id=bound.id;db.welcome=false
  if(sourceEqual(bound.sourceBinding?.row,r)&&sourceLive(bound,bound.sourceBinding)&&!bound.sourceWarning)
    return finish('已找到原先带入的目标','today')
  tab='today';store();draw();return sourceCompare(bound,r)
 }
 // Distinct sources with an explicit task ID in common may be related.
 // Never merge on a shared title or silently reuse the other source.
 const linked=db.goals.find(g=>g.origin&&([r.relatedTask,r.actionTask].includes(g.origin)||
   [g.sourceBinding?.row.relatedTask,g.sourceBinding?.row.actionTask].includes(r.key)))
 if(linked&&!explicit)return show('同一待办已有相关计划',
   hint(esc(linked.title),'已有目标')+hint(esc(r.title),'本次选择')+
   item('回到已有目标','不重复创建','srcV2Existing:'+linked.id,'flag'),
   '仍然单独创建','srcV2Separate:'+i)
 pending={title:r.title,standard:r.standard||'',why:r.why||'',source:r}
 createGoal()
}
let sourceReview=null
const sourceCurrent=(g,d)=>g===goal()&&d&&sameStage(g,d)&&g.act.id===d.act&&
 d.object===sourceObject(g)&&d.origin===g.origin
async function sourceRefresh(g,apply=false){
 const review=sourceReview
 if(apply&&!sourceCurrent(g,review))return fail('当前计划已变化，请重新核对。')
 const token=apply?review:{...stampScope(g),object:sourceObject(g),origin:g.origin}
 const ver=busyPage('正在核对原目标')
 try{
  const rows=await invoke('records',{kind:sourceKind(g),origin:token.origin})
  if(sheetVersion!==ver||!sourceCurrent(g,token))return
  const r=rows.find(x=>x.key===token.origin)
  if(apply&&r&&sourceEqual(r,review.row))return sourceApply(g,r,review)
  sourceCompare(g,r)
 }catch(e){
  if(ver===sheetVersion)show('暂时无法核对',hint('未改动计划。请在原模块确认数据可用。')+link('重新核对','srcV2Refresh'))
 }
}
function sourceChanged(g,r){
  if(g.sourceWarning)return
  g.sourceWarning=!r?'原记录暂不可用。':r.receipt?'待办已勾选，仍须核实结果。':'原目标、步骤或适用对象有变化。'
  if(g.alerts){
    g.alerts=false
    log('暂停旧提醒',sourceLabel(g),g.sourceWarning+'核对后可重新开启。')
  }
  store();draw()

}
async function sourceWatch(g){
 const b=g.sourceBinding
 if(!b?.watch||!sourceLive(g,b)||g.sourceWarning||D.open||isClosed(g)||g.status==='paused')return
 const ver=sheetVersion,token={...stampScope(g),object:sourceObject(g),origin:g.origin}
 try{
  const rows=await invoke('records',{kind:sourceKind(g),origin:token.origin})
  if(!b.watch||g.sourceBinding!==b||D.open||sheetVersion!==ver||!sourceCurrent(g,token))return
  const row=rows.find(x=>x.key===token.origin)
  if(!sourceEqual(b.row,row)){
   sourceChanged(g,row)
   notify('来源发生变化，已暂停旧提醒。请核对原目标。')
  }
 }catch(e){
  if(!D.open&&ver===sheetVersion&&sourceCurrent(g,token))notify('未能核对来源。请稍后手动重试。')
 }
}
function sourceCompare(g,r){
 const b=g.sourceBinding,old=b?.row
 const changed=!r||!sourceEqual(old,r)||!sourceLive(g,b)
 // Stale obligations must not dispatch an alert while awaiting a decision.
 // The user explicitly decides whether to change, detach, or keep their plan.
 if(changed)sourceChanged(g,r)
 sourceReview={...stampScope(g),origin:g.origin,object:sourceObject(g),row:r}
 const rows=[['目标',g.title,r?.title],['达成标准',g.standard,r?.standard],['理由',g.why,r?.why],
   ['当前行动',g.act.name,r?.action],['完成依据',g.act.proof,r?.proof]]
 const conflict=old&&[['title',g.title],['standard',g.standard],['why',g.why],['action',g.act.name]]
     .some(([key,v])=>old[key]!==r?.[key]&&v!==old[key]&&v!==r?.[key])
 const canApply=r&&!r.retired&&!isClosed(g)&&g.status!=='paused'
 const canReplace=canApply&&r.action&&!g.act.started&&!g.hold&&!g.help&&g.status!=='wait'&&!g.follows?.length
 const status=!r?'暂时找不到原记录。保留本地目标，不推断对方已删除。':
   conflict?'两边都改过。请比较后再选。':changed?'发现来源或对象变化。':'上次核对后，来源未变化。'
 const opt=(id,t)=>'<p class="slim"><label><input type="checkbox" id="'+id+'"> '+esc(t)+'</label></p>'
 show('对比原目标和当前计划',hint(esc(status),'本地计划 v'+g.rev)+
   (changed?'<p class="muted slim">旧提醒已暂停。保留当前计划或调整后可手动重新开启。</p>':'')+
   (r?'<p class="slim">'+esc([r.version&&'原版本 '+r.version,sourceKeyText(r)].filter(Boolean).join(' · '))+'</p>'+
      rows.map(([name,a,b])=>a!==b&&(a||b)?hint('本地 · '+esc(a||'未填写')+'<br>来源 · '+esc(b||'未提供'),name):'').join(''):'')+
   (canApply?opt('srcMeta','采用原目标的名称、标准、理由。空项保留本地内容。')+
    (canReplace?opt('srcAct','用原步骤重新安排当前行动。旧安排留在历史，时间重新确认。'):
      r.action?'<p class="slim">先结束计时、跟进或正在处理的困难，再替换当前行动。</p>':'')+
    opt('srcMatch','已确认是同一对象和目标，允许建立新版关联。')+
    '<p class="muted slim">条件或动作变化时重新核对验收依据。保留本地将停用旧步骤回填和自动核对。</p>':'')+
   link('保留本地计划','srcV2Keep')+'　'+link('解除关联','srcV2Detach'),
   canApply?'确认并核对版本':'','srcV2Use')
}
function sourceApply(g,r,d){
 if(!sourceCurrent(g,d)||isClosed(g)||g.status==='paused'||r.retired)return sourceHub(g)
 const meta=d.meta,replace=d.replace
 const changed=replace||meta&&['title','standard','why'].some(k=>r[k]&&r[k]!==g[k])
 if(changed){
  log('保留原计划',g.title,g.act.name,{archive:{standard:g.standard,why:g.why,step:g.act,steps:g.steps}})
  g.rev++
  if(meta){
    for(const key of ['title','standard','why'])if(r[key])g[key]=r[key]
  }
  if(replace){
    const next=action(r.action,r.first||'',r.proof||'')
    next.previous=g.act.id
    if(g.policy?.mode==='verify')next.checkRule=g.policy.rule
    g.act=next;g.status='active'
    delete g.remaining;delete g.slot;delete g.block
    g.steps=g.steps.map((s,i)=>i===g.at?{...s,done:false}:s)
  }
  g.alerts=false
  delete g.acceptance
 }
 sourceBound(g,r)
 // A fresh observation is required after an opportunity or step identity
 // change. Earlier attempts with identical wording must never be reused.
 if(!replace&&(d.requiresNew||g.act.name!==r.action))g.sourceBinding.act=''
 log('已核对来源',sourceLabel(g),[r.status,r.receipt?'待办回执已更新，目标仍须核验。':'',
  meta?'已核对目标定义':'',replace?'本轮行动 · '+r.action:'保留原行动'].filter(Boolean).join(' · '))
 finish(changed?'已更新。请核实下一步时间。':'已确认来源关系','today')
}
function sourceFeedback(g){
 const e=sourceEvent(g),r=g.sourceBinding?.row
 if(!e||e.sourceReceipt)return sourceHub(g)
 const mentor=sourceKind(g)==='mentor'
 show('回填到'+sourceLabel(g),
   hint(esc(r.title)+'<br>'+esc(r.action),'原目标与步骤')+
   hint(esc(e.kind),'仅提交这一次结果')+
   field('srcNote','事实记录，提交前可以删改',e.observed||'','只填写本次实际发生的事','area')+
   '<p class="slim">'+(mentor?'向己会登记这一步的反馈、确认这条证据，目标转入反馈状态。可到向己校准下一步。':'只在本机待办目标的复盘里追加一条。不会勾选或同步远端任务。')+'</p>'+
   '<label><input type="checkbox" id="srcConfirm"> 我确认对应同一次行动，事实和结果准确。</label>',
   '确认回填','srcV2Send:'+e.id)
}
async function sendSourceFeedback(g,id){
 const e=sourceEvent(g),r=g.sourceBinding?.row,note=v('srcNote')
 if(!e||e.id!==id||e.sourceReceipt||!$('#srcConfirm')?.checked||note.length<2)
   return fail('请核实同一行动，至少写下两个字的事实。')
 const ver=busyPage('正在提交已确认的事实')
 try{
  const result=await invoke('sourceFeedback',{origin:g.origin,stepId:r.stepId,version:r.version,
    stepVersion:r.stepVersion,eventId:e.id,result:sourceOutcome[e.kind],action:r.action,note,confirmed:true})
  if(result?.state==='recorded'){
    if(!db.goals.includes(g)||!g.events.includes(e))return
    e.sourceReceipt=result.receipt
    store();draw()
    if(ver===sheetVersion)finish('已回填原步骤，目标仍须另行核验。','today')
    return
  }
  if(ver===sheetVersion)show('原步骤已变化',hint('没有写入其他步骤，原观察保留在知行。')+link('核对最新来源','srcV2Refresh'))
 }catch(err){
  if(ver===sheetVersion)show('未取得回执',hint('请核对原记录。使用同一观察重试，不会重复保存。')+link('重新核对','srcV2Feedback'))
 }
}
function sourceDispatch(cmd,k){
 if(!cmd.startsWith('srcV2'))return false
 const g=goal(),d=sourceReview
 switch(cmd){
 case 'srcV2Hub':sourceHub(g);break
 case 'srcV2Refresh':sourceRefresh(g);break
 case 'srcV2Watch':
   if(sourceLive(g,g.sourceBinding)){
    g.sourceBinding.watch=!g.sourceBinding.watch
    store();sourceHub(g)
   }
   break
 case 'srcV2Existing':db.id=k;db.welcome=false;finish('已回到已有目标','today');break
 case 'srcV2Separate':sourceImport(+k,true);break
 case 'srcV2Use':{
   if(!sourceCurrent(g,d)||!d.row||!$('#srcMatch')?.checked){fail('请先核对来源和对象。');break}
   const b=g.sourceBinding
   d.meta=!!$('#srcMeta')?.checked
   d.replace=!!$('#srcAct')?.checked
   d.requiresNew=!sourceLive(g,b)||b.act!==g.act.id||b.row.version!==d.row.version||
      b.row.stepId!==d.row.stepId||b.row.stepVersion!==d.row.stepVersion
   sourceRefresh(g,true)
   break
 }
 case 'srcV2Keep':
   if(sourceCurrent(g,d)){
     if(g.sourceBinding){
       g.sourceBinding.act=''
       g.sourceBinding.watch=false
     }
     delete g.sourceWarning
     log('保留本地计划',sourceLabel(g),'未采用来源变更。原步骤停止回填。')
     finish('已保留本地计划','today')
   }
   break
 case 'srcV2Detach':
   show('解除这个目标的关联？',hint('两边的历史记录会保留。解除后停止核对和回填，原模块数据不变。'),'确认解除','srcV2Unlink');break
 case 'srcV2Unlink':
   log('解除来源',sourceLabel(g))
   delete g.sourceBinding;delete g.origin;delete g.sourceVersion;delete g.sourceWarning
   finish('已解除关联','today');break
 case 'srcV2Feedback':sourceFeedback(g);break
 case 'srcV2Send':sendSourceFeedback(g,k);break
 }
 return true
}
