'use strict'

// A step may be renamed, inserted, moved or removed in the editor. Reattach
// details by unique, unchanged title within this route, never by stale index.
function routeSteps(p){
 if(!p||!Array.isArray(p.items)||!Array.isArray(p.milestones)||
    !p.items.length||p.items.length!==p.milestones.length)return []
 const seen=new Set(),steps=[]
 for(let i=0;i<p.items.length;i++){
  const name=guideText(p.items[i],640),m=p.milestones[i]
  if(!name||seen.has(name)||!m||!guideText(m.action)||!guideText(m.proof))return []
  seen.add(name)
  steps.push({name,plan:{action:guideText(m.action,480),first:guideText(m.first,480),
    proof:guideText(m.proof,480),need:guideText(m.need,480),fallback:guideText(m.fallback,480)}})
 }
 return steps
}
function stageIntent(s){
 const p=s?.plan
 if(!p?.action||!p.proof)return ''
 return '<div class="stepBrief"><b>'+esc(p.action)+'</b>'+
  [['先做',p.first],['前提',p.need],['核对',p.proof],['遇阻可改用',p.fallback]]
   .filter(([,v])=>v).map(([k,v])=>'<p><span>'+k+'</span>'+esc(v)+'</p>').join('')+'</div>'
}
function routeSummary(r){
 const steps=routeSteps(r)
 return steps.length?'<details class="stepDetail"><summary>逐步看行动和验收依据 · '+steps.length+' 个阶段</summary>'+
  steps.map((s,i)=>'<h3>'+(i+1)+'　'+esc(s.name)+'</h3>'+stageIntent(s)).join('')+'</details>':
  '<ol>'+r.items.map(x=>'<li>'+esc(x)+'</li>').join('')+'</ol>'
}
function routeOperation(r,options){
 const id=r?.operationId
 return id&&guideDescribe(id)&&options?.some(o=>o.phase==='current'&&[o.operationId,o.alternativeId].includes(id))?id:''
}
function routeStart(r,options){
 const id=routeOperation(r,options)
 const alt=options?.find(o=>o.operationId===id)?.alternativeId
 return (id?'<div class="routeOp"><strong>这条路线可先用　'+esc(describeChoice(id))+'</strong><p>'+esc(r.operationReason||'请先核对是否符合你的条件。')+'</p>'+
   link('看适用条件与区别','net:'+id+(alt?'@'+alt:''),'layers')+'</div>':'')+
  (r.fallback?'<p class="muted">遇阻可改用　'+esc(r.fallback)+'</p>':'')
}
function startOption(p){
 const id=pending.entryChoice
 if(!pending.ai||!id||!guideDescribe(id))return ''
 return '<label class="guideOpt"><input type="checkbox" id="keepFirst" checked><span>'+
  (pending.manualChoice?'保留我选的首项':'把首步建议留在今日行动')+' · '+esc(describeChoice(id))+
  '<small>'+esc(id===p.operationId&&p.operationReason?p.operationReason:'保存后仍需你选择是否使用。')+'</small></span></label>'
}
// Keep the draft at the top of the plan consistent with a reordered list.
// Once the user writes an action, never replace their own wording.
function watchFirstStep(p){
 const editor=$('#steps')
 if(!editor?.addEventListener||!p?.items?.length)return
 const steps=routeSteps(p),original=p.items[0]
 const fields=['an','af','ap','req','afallback']
 const values=()=>fields.map(v)
 const initial=values()
 let previous=original,edited=false
 const update=()=>{
  const name=v('steps').split('\n').map(n=>n.trim()).find(Boolean)
  if(name!==previous&&!edited){
   const plan=steps.find(s=>s.name===name)?.plan
   const next=name===original?initial:[plan?.action,plan?.first,plan?.proof,plan?.need,plan?.fallback]
   fields.forEach((id,i)=>{const f=$('#'+id);if(f)f.value=next[i]||''})
  }
  previous=name
  const label=$('#keepFirst')?.closest?.('label')
  if(label)label.hidden=name!==original||values().some((x,i)=>x!==initial[i])
 }
 editor.addEventListener('input',update)
 fields.forEach(id=>$('#'+id)?.addEventListener('input',()=>{edited=true;update()}))
}
function bindStagePlan(g,p,names,editing,inherit){
 const old=editing?g.steps:routeSteps(p)
 g.steps=names.map(name=>{
  const s=old.find(row=>row.name===name)
  return {name,done:!!(editing&&inherit&&s?.done),...(s?.plan?{plan:{...s.plan}}:{})}
 })
}
function savedStart(g){
 const s=g?.entryOption
 if(!s||s.rev!==g.rev||s.act!==g.act.id||s.name!==g.act.name||s.objectId!==fulfillment(g).objectId||
    g.act.started||g.status!=='active'||g.hold||g.sourceWarning||g.steps[g.at]?.name!==s.stage||
    g.events.some(e=>e.act===s.act&&e.rev===s.rev&&sameObject(g,e)&&!e.withdrawn&&
       (e.result||e.transfer||e.operation||e.appliedReceipt)))return null
 return guideDescribe(s.id)?s:null
}
function planAvailable(g){
 const s=g.steps[g.at]
 if(!s||s.done||stateOf(g)!=='next'||!s.plan)return null
 if(g.events.some(e=>e.act===g.act.id&&e.result&&e.stage===s.name&&e.rev===g.rev&&sameObject(g,e)))return null
 return s.plan
}
function planBackup(g){
 if(g.steps[g.at]?.done||g.status==='wait'||isClosed(g)||g.status==='paused')return ''
 return (g.status==='next'?planAvailable(g)?.fallback:g.act.fallback)||''
}
function latestPublicResult(g){
 // Only the current outcome or its explicit predecessor can travel to the
 // next attempt. No external imports, inferred results or private records.
 return g.events.find(e=>e.rev===g.rev&&sameObject(g,e)&&!e.withdrawn&&e.result&&
   !e.reference&&!e.transfer&&!e.source&&!e.v2Import&&!e.chain?.some(guidePrivate)&&
   ((e.act===g.act.id&&(!e.actionName||e.actionName===g.act.name))||e.id===g.act.afterResult))
}
function stepContext(g){
 const s=g.steps[g.at],e=latestPublicResult(g),candidate=planAvailable(g),first=savedStart(g)
 const data=[]
 if(g.status==='next')data.push('上一项行动已结束，下一项尚未采用。请勿让用户重复做上一项。')
 if(candidate)data.push('下一阶段可编辑草案　'+[candidate.action,candidate.first,candidate.need,candidate.proof].map(t=>guideText(t,110)).filter(Boolean).join(' / '))
 if(first)data.push('保存计划时保留的可选入口　'+first.id+'，仍须判断此刻是否适用')
 if(planBackup(g))data.push('预留的改法，尚需本人判断　'+guideText(planBackup(g),180))
 if(e)data.push('最近一次本人记录　'+guideText(e.stage,70)+' / '+guideText(e.what,95)+' / '+guideText(e.kind,20)+
   (e.observed?' / '+guideText(e.observed,200):' / 没有补充观察')+(e.stage!==s.name?'（上一阶段）':''))
 if(g.status==='wait')data.push('等待对方回应，回看时间不代表对方承诺。尚未取得消息时不催办。')
 if(g.status==='blocked'&&e?.did&&!e.observed)data.push('尝试过，但缺少观察，不归因。')
 return data.join('\n')
}
function outcomeNext(g){
 const key=stateOf(g),p=planAvailable(g)
 if(p)return '<div class="confirmedNext"><small>下一阶段　'+esc(g.steps[g.at].name)+'</small>'+
   stageIntent(g.steps[g.at])+btn('核对并安排这一步','nextAct','primary','clock')+'</div>'
 if(key==='confirm')return item('按原标准核对成果',g.standard,'complete','flag','sea','tile')
 if(key==='partial')return item('接着未完成的部分做','已有产出会保留。','remainder','plus','','tile')
 if(key==='wait')return item('回到今天，等待新消息','保留跟进安排，不重复提交。','close','today','','tile')
 const n=focusData(g)
 return item(n.label,n.key==='next'?g.steps[g.at].name:n.why,n.cmd,'compass','sea','tile')
}
function canFallback(g){
 return !!planBackup(g)&&!activeHelp(g)&&!g.act.started&&!g.sourceWarning&&!v2Blocked(g)&&
  !disposition(g)&&!['decision','capacity','window','declined','pending','confirm','partial','prereq'].includes(stateOf(g))
}
function openFallback(g){
 if(!canFallback(g))return notify('请先核对当前状态。')
 pending={fallbackFrom:g.act.id}
 nextAct('nextAct',planBackup(g),'预案草稿，可删改。保存前请核对新做法、前提和完成依据。')
 const draft=planAvailable(g)
 if($('#ap'))$('#ap').value=draft?.proof||g.act.proof||''
 if($('#req'))$('#req').value=draft?.need||g.act.need||''
}
function backupOption(g){
 return canFallback(g)?'<details class="stepDetail"><summary>原计划里的备用做法</summary><p>'+esc(planBackup(g))+'</p>'+
  btn('用这个办法起草行动','planBackup','soft min')+'</details>':''
}
