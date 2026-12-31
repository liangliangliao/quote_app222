'use strict'
// Appointment editor. The proposal has no side effects until accepted.
// The only calendar data allowed back through the native bridge is a count.
let slotDraft
const slotNow=()=>Date.now()
function slotTime(ms){
  const d=new Date(ms)
  return {date:d.getFullYear()+'-'+z(d.getMonth()+1)+'-'+z(d.getDate()),time:z(d.getHours())+':'+z(d.getMinutes())}
}
function evaluateSlot(p,now){
  if(p.status==='unknown')return {block:'unknown',summary:'地点或时间还不确定。先核实，暂停出发提醒。'}
  if(p.status==='cancel')return {block:'cancel',summary:'原预约已失效。先联系改约，或另选对象。'}
  if(!p.date||!p.arrive||!Number.isFinite(Date.parse(p.date+'T'+p.arrive)))return {error:'请填真实的预约日期与时间。'}
  if(![p.trip,p.margin,p.prep].every(x=>String(x).length&&whole(x,0,720))||p.limit!==''&&!whole(p.limit,0,720)){
    return {error:'分钟请用 0 至 720 的整数表示，无法确定时可以选择待核实。'}
  }
  if(p.limit!==''&& +p.trip> +p.limit)return {block:'limit',summary:'单程超出本人上限 '+(p.trip-p.limit)+' 分钟。暂停原安排，先核对别的地点或机会。'}
  const arriveAt=Date.parse(p.date+'T'+p.arrive)
  const departAt=arriveAt-(+p.trip + +p.margin)*60000
  const prepAt=departAt-p.prep*60000, leave=slotTime(departAt),start=slotTime(prepAt)
  if(prepAt<=now)return {block:'past',summary:'准备时刻已过，请核对还能否按时到场或重新约定。'}
  return {block:'',prepAt,departAt,arriveAt,start,leave,
    summary:readable(start.date)+' '+start.time+' 准备，'+(start.date!==leave.date?readable(leave.date)+' ':'')+leave.time+' 出发，'+(p.date!==leave.date?readable(p.date)+' ':'')+p.arrive+' 到场'}
}
function appointmentForm(g,previous){
  if(!['active','blocked'].includes(g.status)||activeHelp(g)||g.act.started||g.hold?.key==='declined'||awaitingReply(g)){
    return show('当前不适合重排',hint('请先处理当前的尝试、等待或已关闭的机会。原安排保持不变。')+
      btn('回到当前行动','close','soft')+link('更换对象','flow:object'))
  }
  const p=previous||(g.slot?.act===g.act.id?g.slot.input:null)||{}
  slotDraft={...stampScope(g),objectId:fulfillment(g).objectId}
  show('从到场时间倒推',
    hint(esc(g.act.name),fulfillment(g).label||'当前行动')+
    selector('slotStatus','预约情况',[['ok','时段和地点已核实'],['unknown','尚未确定'],['cancel','已失效']],p.status||'ok')+
    pair(field('slotDate','到场日期',p.date||g.act.date||day(),'','date'),field('slotArrival','到场时间',p.arrive||g.act.time||'','','time'))+
    pair(field('slotTrip','单程分钟',p.trip??'','','number'),field('slotLimit','上限（可空）',p.limit??'','','number'))+
    pair(field('slotPrep','准备分钟',p.prep??10,'','number'),field('slotMargin','缓冲分钟',p.margin??15,'','number'))+
    '<p class="muted slim">上限只约束本次出行。请核对它与目标标准是否一致。其他必要前提仍须单独核实。</p>'+
    (embedded&&!g.demo?'<label><input type="checkbox" id="slotCalendar"> 同时查手机日历冲突，只返回重叠数量</label>':''),
    '预览影响','flow:slotPreview')
}
function isCurrentSlot(g,p){
  return p===slotDraft&&sameStage(g,p)&&p.act===g.act.id&&sameObject(g,p)&&!isClosed(g)&&!g.act.started&&!activeHelp(g)
}
async function previewSlot(g){
  const draft=slotDraft
  if(!isCurrentSlot(g,draft))return fail('行动已变化，请重新核实。')
  const input={status:v('slotStatus'),date:v('slotDate'),arrive:v('slotArrival'),trip:v('slotTrip'),
    limit:v('slotLimit'),prep:v('slotPrep'),margin:v('slotMargin')}
  const result=evaluateSlot(input,slotNow())
  if(result.error)return fail(result.error)
  const p={...draft,...result,input}
  const calendar=$('#slotCalendar')?.checked
  if(!p.block){
    const a={...g.act,...p.start,mins:(p.arriveAt-p.prepAt)/60000+ +g.act.mins}
    p.collisions=collisions(a,g.id)
    if(calendar){
      const seq=busyPage('正在核对手机日程')
      let count
      try{count=await invoke('fieldCalendar',{start:p.prepAt,end:p.arriveAt+g.act.mins*60000})}catch(_){count=null}
      if(seq!==sheetVersion||!isCurrentSlot(goal(),draft))return
      p.calendar=Number.isInteger(count)?count:null
    }
  }
  slotDraft=p
  const conflict=p.collisions?.length||p.calendar>0||p.calendar===null
  const calendarText=p.calendar===undefined?'':p.calendar===null?'日历未授权或不可用，需手动核查。':'日历重叠 '+p.calendar+' 项。'
  show('这会改变哪一项？',hint(esc(p.summary),p.block?'先处理限制':'拟定新时间',p.block?'warn':'')+
    '<p class="gap">原安排　'+esc(g.act.name+' · '+vTemp(g.act))+'</p>'+
    (!p.block?`<p>单程 ${+input.trip} 分钟，预留 ${+input.margin} 分钟，另加准备 ${+input.prep} 分钟。</p>`:'')+
    hint(p.block?'取消本行动的原提醒，不改变其他目标。':(g.alerts&&!g.demo?'只保留准备时的一次本机提醒。':'当前提醒关闭。可在今日行动另行开启。'),'提醒变化')+
    (calendarText?'<p>'+esc(calendarText)+'</p>':'')+
    (p.collisions?.length?hint(esc(p.collisions.join('、')),'还有其他约定','warn'):'')+
    (conflict?'<label class="gap"><input type="checkbox" id="slotResolved"> 我已检查冲突，可以保留这个时段</label>':'')+
    '<p class="muted gap">返回修改或直接关闭均会保留原计划。</p>',
    p.block?'记录限制并停用旧安排':'采用这个时间','flow:slotCommit','修改','flow:slotBack')
}
function applySlot(g,p){
  if(!isCurrentSlot(g,p)||!p.input)return fail('行动有变化，请重新计算。')
  if($('#slotResolved')&&!$('#slotResolved').checked)return fail('有日程冲突或还没核实，确认前不改计划。')
  if(!p.block&&p.prepAt<=slotNow())return fail('原时间已过，请重新安排。')
  const a=g.act
  const {input,summary,block,departAt,arriveAt}=p
  g.slot={act:a.id,objectId:p.objectId,block,input,summary,departAt,arriveAt}
  if(!block){
    Object.assign(a,p.start,{fixed:true,travel:{travel:input.trip,buffer:input.margin,arrival:input.date+' '+input.arrive},cue:summary})
    delete a.lateAllowed
    if(g.hold?.key==='window')delete g.hold
    if(g.status==='blocked'&&!g.hold){g.status='active';a.elapsed=0}
  }
  log(block?'暂停原安排':'按约定调整时间',a.name,summary,{guided:true,chain:[49,22,9,58],slot:{...g.slot}})
  slotDraft=null;finish(block?'已停用这一步的出发提醒':'已更新行动时间','today')
}
function slotHero(g){
  if(!v2Blocked(g)||isClosed(g)||g.status==='paused')return ''
  return `<section class="hero">${switcher(g)}<h1>先核实，再出发</h1><p class="hin">${esc(g.slot.summary)}</p>
    <div class="ctas">${btn('重新核实','flow:slot','primary','clock')}${btn('更换对象','flow:object')}${link('解除限制','flow:release')}</div></section>`
}
function agendaDispatch(cmd){
  const g=goal()
  switch(cmd){
    case 'slot':return appointmentForm(g)
    case 'slotPreview':return previewSlot(g).catch(handleError)
    case 'slotCommit':return applySlot(g,slotDraft)
    case 'slotBack':return appointmentForm(g,slotDraft?.input)
    case 'release':return show('取消本次出行安排？',hint('移除这次预约和原时段，改成无时刻的手动行动。仍须逐项核实最初的验收条件。')+
       field('releaseWhy','什么发生了变化？','','例如，双方改为线上沟通'),'取消预约限制','flow:released')
    case 'released':{
      if(!v2Blocked(g)||!v('releaseWhy'))return fail('请说明为什么不再需要这次出行。')
      delete g.slot
      Object.assign(g.act,{date:day(),time:'',fixed:false})
      delete g.act.cue;delete g.act.travel
      log('取消本次出行',g.act.name,v('releaseWhy'))
      return finish('已取消时段，目标标准不变','today')
    }
  }
}
