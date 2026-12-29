'use strict'
// Native working copies are opt-in. The workspace keeps one active action,
// and never equates a task status, timer or imported note with a result.
const fieldEnabled=g=>embedded&&!g.demo&&!isClosed(g)&&g.status!=='paused'
function fieldSnapshot(g,a,e){
 if(!fieldEnabled(g)||!e?.result)return
 const {id,name,first,proof,ifThen,date,time}=a
 e.fieldAction={id,name,first,proof,ifThen:ifThen&&{...ifThen},date,time}
}
function fieldTools(g){
 if(!fieldEnabled(g))return ''
 const title=g.status==='active'?'把这一步带到练习和执行':'回收本次行动的实际反馈'
 return item(title,'关联 WOOP、行动心理，或选取一条原生观察','fieldV2:open','route','sea')
}
function fieldResultTools(g,e){
 if(!fieldEnabled(g)||!e?.result||!sameObject(g,e)||e.rev!==g.rev)return ''
 return item('这次结果还要记到哪里？',e.did?'选填行为观察、预案日志或已关联的计划':'核对原预案或行动心理计划，不把未行动记成已做','fieldV2:fact-'+e.id,'log','sea')
}
let fieldSession=null
function fieldContext(g,event=''){
 return {goal:g.id,action:g.act.id,name:g.act.name,rev:g.rev,event,objectId:fulfillment(g).objectId}
}
function fieldCurrent(ctx){
 const g=goal()
 return fieldEnabled(g)&&JSON.stringify(fieldContext(g,ctx.event))===JSON.stringify(ctx)
}
function fieldCheck(name,header,info){
 return `<label class="field kept"><span><input type="checkbox" id="field_${name}"> <strong>${esc(header)}</strong></span><small class="muted">${esc(info)}</small></label>`
}
function fieldPanel(ctx,r,notice=''){
 const g=goal(), a=g.act, event=ctx.event
 fieldSession={ctx,r}
 const notices=[]
 if(notice)notices.push(hint(esc(notice)))
 if(r.different.length)notices.push(hint('行动内容、对象或版次已变。旧关联已隔离，需要再次使用时，请另安排一次行动。','保留历史','warn'))
 if(r.removed.length)notices.push(hint('原页已有记录被删除，不会补建该条。','尊重原页的删除','warn'))
 const available=k=>!r[k]&&!r.different.includes(k)&&!r.removed.includes(k)
 const facts=(g.events||[]).filter(e=>e.result&&e.rev===g.rev&&sameObject(g,e)&&!e.withdrawn)
 if(event){
  const add=[]
  if(r.did&&available('observation'))add.push(fieldCheck('observation','写入行为观察','本机保存上面的动作、实际结果和记录日期。'))
  if(r.cardActive&&available('log'))add.push(
    selector('field_exec','WOOP 日志 · 如果'+r.cue+'，就'+r.response,[['','这次不写日志'],['done','已执行这条预案'],['missed','没有触发或没有采用']]))
  if(r.planActive&&available('review'))add.push(fieldCheck('review','回到原行动心理计划',r.did&&r.kind==='做完了'?'记录执行复盘，同时将这条原生计划标为已完成。目标仍需验收。':'只记录执行差距，保留原生计划状态。'))
  const done=[r.observation?'行为观察 #'+r.observation:'',r.log?'WOOP 日志 #'+r.log:'',r.review?'行动心理复盘 #'+r.review:''].filter(Boolean)
  const content=notices.join('')+hint(esc(r.what)+'<br>'+esc(r.actual),stamp(r.at))+
    (done.length?'<p class="gap muted">已关联 · '+esc(done.join('、'))+'</p>':'')+
    (add.length?add.join('')+'<p class="muted">只写选中的项。不会发送给 AI 或生成提醒。</p>':
    '<p class="gap muted">没有其他可写项目。只回填本次行动关联的计划和本人已做的行为。</p>')+link('返回联动页','fieldV2:open')
  show('核对本次结果',content,add.length?'确认写入':'','fieldV2:send','暂不写入')
  return
 }
 const plan=[],actions=[]
 const cue=r.cue&&r.response?'如果'+r.cue+'，就'+r.response:''
 if(r.card)actions.push(item('WOOP 卡片 #'+r.card,r.cardActive?'查看这一次的预案，记录执行或复盘后带回结果':'查看原卡及记录','fieldV2:card','log'))
 if(r.plan)actions.push(item('行动心理计划 #'+r.plan,r.completed?'原页已标记完成。需另行核对现实结果。':'在原页的执行意图库找到本次行动，复盘后返回','fieldV2:mind','target'))
 if(r.publish&&!v2Blocked(g)&&!unmet(g)){
  if(available('card')&&cue)plan.push(fieldCheck('card','生成 WOOP 行动卡','带入目标、动作、完成依据，以及这条预案。'))
  if(available('plan')&&(r.trigger||cue))plan.push(fieldCheck('plan','生成行动心理计划','带入动作、时间或线索、最小动作、完成依据与已设预案。'))
  if(!cue&&!r.plan&&!r.card)actions.push(item('先想好卡住时怎么办','在知行设置一条如果就预案，再回来选择关联','practice:8','sprout'))
 }
 const feedback=r.feedback.map((x,i)=>item(x.source+' · '+stamp(x.at),short(x.text||x.change,75),'fieldV2:from-'+i,'log')).join('')
 const body=notices.join('')+hint(esc([g.title,a.name,r.trigger,a.proof,cue||a.first].filter(Boolean).join(' · ')),'本次行动')+
  plan.join('')+(plan.length?'<p class="muted slim">仅创建勾选的本机副本，保留原行动。后续手动回填，原生副本不代替知行提醒。</p>'+btn('确认创建所选记录','fieldV2:publish','primary gap'):'')+
  actions.join('')+(feedback?'<h3 class="gap">从原计划带回</h3>'+feedback:'')+
  (facts.length?'<h3 class="gap">把知行结果带回原模块</h3>'+facts.slice(0,5).map(e=>item(stamp(e.at)+' · '+e.kind,e.what,'fieldV2:fact-'+e.id,'log')).join(''):'')+
  '<h3 class="gap">从其他记录选一条</h3><p class="muted">只带回点选的内容，选中后仍可放弃。</p><div class="line wrap">'+
   link('行为观察','fieldV2:pick22')+link('改变实验室','fieldV2:pick35')+link('自我证据','fieldV2:pick40')+'</div>'
 show('围绕这一步协作',body)
}
function fieldPreview(ctx,entry){
 const g=goal()
 fieldSession={ctx,entry}
 const exists=g.events.some(e=>e.v2Import?.source===entry.source&&e.v2Import.key===entry.key)
 const canEdit=entry.change&&allowedToAct(g)&&!activeHelp(g)&&!v2Blocked(g)
 const change=entry.change?hint(esc(entry.change),'原记录里的做法')+
  (canEdit?btn('用这条做法起草下一次尝试','fieldV2:change','soft gap'):''):''
 show('带回这条记录？',hint(esc(g.act.name),g.title)+
  '<p class="gap"><strong>'+esc(entry.source)+' · '+esc(stamp(entry.at))+'</strong></p><p>'+esc(entry.text)+'</p>'+change+
  '<p class="muted gap">'+(exists?'这条来源已经保存过，不重复带回。':'仅保存所选观察，不修改行动、阶段或验收状态。')+'</p>',
  entry.text&&!exists?'保存为观察':'','fieldV2:accept','不带回')
}
async function fieldRequest(ctx,data){
 const op=data.op
 if(!fieldCurrent(ctx))return notify('行动已变化，请重新打开。')
 if(!local)return notify('请先重试保存知行记录。')
 const ver=busyPage(['publish','return'].includes(op)?'正在写入，请等候回执':'正在核对原记录')
 try{
  const reply=await invoke('fieldV2',{...ctx,...data})
  if(ver!==sheetVersion||!fieldCurrent(ctx))return
  if(reply?.conflict)return show('需要重新核对',hint(esc(reply.conflict))+link('再次读取','fieldV2:open'))
  if(op==='pick')return reply?fieldPreview(ctx,reply):close()
  if(op==='openCard')return fieldRequest(ctx,{op:'inspect'})
  fieldPanel(ctx,reply,['publish','return'].includes(op)?'所选记录已在本机保存并关联。':'')
 }catch(e){
  if(ver===sheetVersion)show('没有得到完整回执',hint('请重新读取核对已保存的内容。重复点击不会重复建同一条记录。')+link('重新读取','fieldV2:open'))
 }
}
async function fieldMind(ctx){
 const ver=busyPage('行动心理')
 try{
  await invoke('module',{id:9,name:inventory[8].name})
  if(ver===sheetVersion&&fieldCurrent(ctx))return fieldRequest(ctx,{op:'inspect'})
 }catch(e){if(ver===sheetVersion)fail('无法打开行动心理。请稍后重试。')}
}
function fieldDispatch(cmd,k){
 if(cmd!=='fieldV2')return false
 const g=goal()
 if(!fieldEnabled(g)){notify('请在 App 中打开一个进行中的个人目标');return true}
 const ask=(ctx,options)=>fieldRequest(ctx,options).catch(handleError)
 if(k==='open'||k.startsWith('fact-')){
  ask(fieldContext(g,k==='open'?'':k.slice(5)),{op:'inspect'})
 }else if(/^pick(22|35|40)$/.test(k)){
  ask(fieldContext(g),{op:'pick',module:Number(k.slice(4))})
 }else{
  const {ctx,r,entry}=fieldSession||{}
  if(!ctx||!fieldCurrent(ctx)){notify('请重新选择当前行动的记录');return true}
  const checked=name=>!!$('#field_'+name)?.checked
  if(k==='publish'&&r){
   const card=checked('card'),plan=checked('plan')
   if(!card&&!plan)fail('先选择要创建的项目。')
   else ask(ctx,{op:'publish',token:r.token,confirm:true,card,plan})
  }else if(k==='send'&&r){
   const observation=checked('observation'),review=checked('review'),execution=v('field_exec')
   if(!observation&&!review&&!execution)fail('先选择要回填的记录。')
   else ask(ctx,{op:'return',token:r.token,confirm:true,observation,review,execution,log:!!execution})
  }else if(k==='card'&&r)ask(ctx,{op:'openCard',token:r.token})
  else if(k==='mind')fieldMind(ctx).catch(handleError)
  else if(k.startsWith('from-')&&r)fieldPreview(ctx,r.feedback[Number(k.slice(5))])
  else if(k==='change'&&entry?.change)startPractice(34,{x:g.act.first||g.act.name,y:entry.change,test:g.act.proof,source:entry.key})
  else if(k==='accept'&&entry?.text){
   const prior=g.events.some(e=>e.v2Import?.source===entry.source&&e.v2Import.key===entry.key)
   if(prior){notify('这条记录已经带回');return true}
   const saved=v2SaveObservation(g,entry.text,entry.source,entry.key)
   if(saved){saved.sourceAt=entry.at;fieldSession=null;finish('已保存这条观察，成果仍需你核对。')}
  }
 }
 return true
}
