'use strict'
// One ledger per goal. A change of object (a different vacancy, client, etc.)
// severs eligibility, never the append-only history of previous attempts.
const fulfillmentTypes = {
  finite:'具体成果', habit:'连续维持', project:'多人验收', explore:'探索方向'
}
const fulfillment = g => g.fulfil || {kind:'finite', objectId:'', label:''}
const sameObject = (g,e) => (e.objectId||'') === fulfillment(g).objectId
const relevantObservations = g => g.events.filter(e =>
  sameObject(g,e) && (e.result || e.v2Import || e.fact) && e.observed && !e.withdrawn &&
  !['还没开始','尚未跟进','仍在等待','等待回应'].includes(e.kind))
function v2SaveObservation(g,text,source,key){
  const previous=g.events.find(e=>e.v2Import?.source===source && e.v2Import?.key===key)
  if(previous)return previous
  if(g!==goal() || !text.trim() || !key || isClosed(g))return null
  return log('带回观察',source,text,{observed:text,v2Import:{source,key}})
}
const usableProofs = g => (fulfillment(g).proofs||[]).filter(p=>
  p.rev===g.rev && sameObject(g,p) && p.standard===g.standard && p.rule===(g.policy?.rule||'') &&
  (!p.source || relevantObservations(g).some(e=>e.id===p.source)))
function countedUnits(g){
  const m=fulfillment(g)
  const rows=(m.units||[]).filter(t=>sameObject(g,t)&&!t.withdrawn&&t.contract===m.contract&&
    t.standard===g.standard&&t.rule===(g.policy?.rule||''))
  if(m.kind==='project'){
    const count=new Set(rows.map(t=>t.key)).size
    return {rows,ok:count>=m.people,label:'独立验收 '+count+' / '+m.people+' 人'}
  }
  if(m.kind==='habit'){
    const n=Array.from({length:m.weeks},(_,i)=>new Set(rows.filter(t=>t.week===i).map(t=>t.key)).size)
    return {rows,ok:n.every(x=>x>=m.times),label:n.map((c,i)=>'第 '+(i+1)+' 周 '+c+'/'+m.times+' 天').join(' · ')}
  }
  return {rows,ok:true,label:''}
}
function v2Blocked(g){
  return !!g.slot?.block && g.slot.act===g.act.id && sameObject(g,g.slot)
}
function actionDesk(g){
  const m=fulfillment(g), total=checks(g).length, n=usableProofs(g).length, unit=countedUnits(g)
  const current=m.label||'当前目标', missed=v2Blocked(g), frozen=isClosed(g)||g.status==='paused'
  if(frozen)return ''
  const slot=g.slot?.act===g.act.id&&g.status==='active'?g.slot:null
  const contextual=slot&&!missed?slot.summary:nextSignal(g)
  const field=typeof fieldTools==='function'?fieldTools(g):''
  const source=typeof sourceTools==='function'?sourceTools(g):''
  const help=typeof pathTools==='function'?pathTools(g):''
  return `<section class="desk">
    <div class="line wrap"><div class="deskLabel">${esc(fulfillmentTypes[m.kind])}　·　${esc(current)}</div>
    ${link('调整','flow:settings','pen')}</div>
    ${contextual?`<p class="deskAdvice">${esc(contextual)}</p>`:''}
    ${unit.label?`<div class="deskMeasure">${link(esc(unit.label)+'　查看','flow:units')}</div>`:''}
    <div class="deskActions">${btn('核对依据 '+n+'/'+total,'flow:evidence','min','shield')}
    ${g.status==='active'||missed?btn(slot?'核对安排':'倒排时间','flow:slot','min','clock'):''}
    ${help}</div>
    ${typeof workDesk==='function'?workDesk(g):''}
    ${field||source?`<div class="deskLinks">${source}${field}</div>`:''}
    </section>`
}
function nextSignal(g){
  const e=g.events.find(t=>t.result&&sameObject(g,t))
  if(g.status==='wait')return '等待外部答复。可保留回看时间，同时做不依赖答复的部分。'
  if(activeHelp(g))return '先验证这次选择的办法。原行动和之前的观察会一起保留。'
  if(v2Blocked(g))return g.slot.summary
  if(g.hold||unmet(g))return ''
  if(g.status==='blocked')return e?.did?'这次有尝试。先保存差距，下一轮只改变一个条件。':'尚未启动。先查条件、意愿或精力，再决定要不要缩小一步。'
  if(g.status==='next')return '留下一条能说明进度的事实，下一步从还没满足的标准倒推。'
  if(g.act.proof)return '本次看什么　'+g.act.proof
  return ''
}
function deskPreferences(g){
  const m=fulfillment(g)
  show('这件事如何算实现',hint(esc(g.title),'目标')+
    item(fulfillmentTypes[m.kind],countedUnits(g).label||'选择成果、维持、多人验收或探索','flow:mode','target')+
    item(m.label||'指定本次对象','换单位、项目或机会时，分开处理证据与提醒','flow:object','flag')+
    item('调整计划或验收标准',g.standard,'detail','plan')+
    item('约定与时间限制','先核实条件，再倒推出发和准备时间','flow:slot','clock')+
    item('在知行里接续处理','带入资料、选择方法、跟进反馈或核实结果','pathV2:m64','layers')+
    item('查看已经发生的联动','检查哪些记录改变了计划','flow:ledger','layers'))
}
function modePage(g){
  const m=fulfillment(g)
  show('选择核验方式',selector('vType','用什么检验结果？',Object.entries(fulfillmentTypes),m.kind)+
    '<div id="modeConfig"></div>'+hint('改变核验方式会保留原始事实，清空本轮的核验选择。继续使用原设置则不变。'),
    '应用设置','flow:modeSave','取消')
  renderMode(g)
}
function renderMode(g){
  const m=fulfillment(g)
  $('#modeConfig').innerHTML={
    finite:'<p class="slim">按达成标准逐项核对现实证据，最后由你确认。</p>',
    explore:'<p class="slim">先真实试做，再记录发现和选择。继续、转向、停止都可以是探索的成果。</p>',
    project:field('vPeople','至少需要多少位独立体验者？',m.people||3,'','number','min="1" max="500"')+'<p>只记本地代号和验收观察，同一人只计一次。</p>',
    habit:field('vDay','第一个周期从哪天开始？',m.start||day(),'','date')+
      pair(field('vWeeks','连续周数',m.weeks||2,'','number','min="1" max="12"'),field('vTimes','每周至少几天',m.times||3,'','number','min="1" max="7"'))+
      '<p class="muted slim">每 7 天独立核对，同一天只计一次。可从历史日期开始，漏记可补事实。</p>'
  }[v('vType')]
}
const whole=(value,min,max)=>Number.isInteger(+value)&&+value>=min&&+value<=max
function applyMode(g){
  const m=fulfillment(g), kind=v('vType'), settings={kind}
  if(!Object.hasOwn(fulfillmentTypes,kind))return
  if(kind==='project'){
    if(!whole(v('vPeople'),1,500))return fail('请填 1 到 500 之间的整数。')
    settings.people=+v('vPeople')
  }else if(kind==='habit'){
    if(!v('vDay')||!whole(v('vWeeks'),1,12)||!whole(v('vTimes'),1,7))return fail('请填有效起点、1 到 12 周和每周 1 到 7 天。')
    Object.assign(settings,{start:v('vDay'),weeks:+v('vWeeks'),times:+v('vTimes')})
  }
  if(Object.keys(settings).every(k=>settings[k]===m[k]))return close()
  g.fulfil={...m,...settings,contract:uid(),units:[],proofs:[]}
  log('调整核验',fulfillmentTypes[kind],countedUnits(g).label||g.standard)
  finish('已保存核验方式，原行动保留','today')
}
function selectObject(g){
  const m=fulfillment(g)
  show('本次要核实哪个对象？',field('vObject','对象名称或本地代号',m.label,'例如，甲公司或报告第一版')+
    (!m.label?'<label><input type="checkbox" id="vSame"> 仅命名。现有安排、原始事实都属于这个对象。</label>':'')+
    field('vCheck','换新对象时，先做哪一步？','','例如，核对新地址和报到时间')+
    hint('换新对象会停止原提醒及跟进，归档原阶段、观察与试验。目标、标准和原有资料保留，新对象从第一个阶段重新核实。','换对象的影响','warn')+
    '<label><input type="checkbox" id="vSwitch"> 我确认要换一个对象，从头核实</label>',
    '确认处理','flow:objectSave')
}
function saveObject(g){
  const name=v('vObject'),m=fulfillment(g)
  if(!name)return fail('请写一个对象名称。')
  if($('#vSame')?.checked){
    if($('#vSwitch').checked)return fail('请只选择一种处理方式。')
    g.fulfil={...m,label:name}
    log('确认对象',name,'现有事实属于同一对象。')
    return finish('已标记本次对象')
  }
  if(!$('#vSwitch').checked||!v('vCheck')||m.label===name)return fail('要换对象，请填写不同名称、新的第一步，并核对影响。')
  stopClock(g.act)
  // Past attempts are retained but not candidates for the new object's proof.
  log('存档原机会',m.label||g.title,'本次对象变为 '+name+'。原安排和跟进已结束。',{
    archive:{steps:g.steps,actData:g.act,fulfil:m,follows:g.follows,slot:g.slot,experiments:g.experiments,help:g.help}})
  g.fulfil={...m,objectId:uid(),label:name,proofs:[],units:[]}
  g.rev++;g.at=0;g.steps=g.steps.map(s=>({...s,done:false}))
  g.act=action(v('vCheck'),'先联系可靠的信息来源','记录符合、不符合或仍未确定的依据')
  if(g.policy?.mode==='verify')g.act.checkRule=g.policy.rule
  g.status='active';g.follows=[];g.experiments=[];g.alerts=false
  for(const k of ['slot','remaining','help','hold','block','acceptance','outcome'])delete g[k]
  log('切换对象',name,'重新核实 · '+g.act.name)
  finish('已切换。新对象需要重新核实条件。','today')
}
function unitPage(g){
  const m=fulfillment(g),c=countedUnits(g)
  if(!['habit','project'].includes(m.kind))return modePage(g)
  show(m.kind==='habit'?'按周核对活动':'独立体验记录',
    hint(esc(c.label),m.kind==='habit'?'从 '+m.start+' 开始，每 7 天一周':'每位体验者只登记一次通过')+
    (m.kind==='habit'?field('vUnit','实际完成日期',day(),'','date','max="'+day()+'"'):field('vUnit','体验者本地代号','','例如，试用者 01'))+
    field('vUnitFact',m.kind==='habit'?'实际完成了什么？':'这位体验者实际通过了什么？',pending.unitFact||'','','area')+
    '<label><input type="checkbox" id="vConfirmUnit"> 已核实该次结果符合本轮要求</label>'+
    c.rows.map(t=>`<div class="line wrap gap"><span>${esc(t.show)} · ${esc(t.fact)}</span>${link('撤回','flow:void.'+t.id)}</div>`).join('')+
    '<div class="ctas">'+link('按标准核对目标','flow:evidence')+'</div>','保存这次结果','flow:addUnit')
}
function addUnit(g){
  const m=fulfillment(g), name=v('vUnit'), fact=v('vUnitFact')
  if(!name||!fact||!$('#vConfirmUnit').checked)return fail('请写下真实结果并核对。')
  const key=name.normalize('NFKC').replace(/\s+/g,'').toLowerCase()
  if(countedUnits(g).rows.some(t=>t.key===key))return fail('已经登记过，若要纠正请先撤回原记录。')
  const week=Math.floor((Date.parse(name+'T00:00Z')-Date.parse(m.start+'T00:00Z'))/604800000)
  if(m.kind==='habit'&&(!Number.isInteger(week)||week<0||week>=m.weeks||name>day()))return fail('请选择本轮周期内已经发生的日期。')
  const e=log('核实一次结果',name,fact,{observed:fact,fact:true})
  m.units.unshift({id:e.id,show:name,key,week:m.kind==='habit'?week:null,fact,standard:g.standard,rule:g.policy?.rule||'',contract:m.contract,objectId:m.objectId})
  finish('本次结果已保留。'+countedUnits(g).label,'today')
}
function undoUnit(g,id){
  const t=countedUnits(g).rows.find(t=>t.id===id)
  if(!t)return
  t.withdrawn=true
  const e=g.events.find(e=>e.id===id)
  if(e)e.withdrawn=true
  log('撤回核验',t.show,'不再计入当前目标')
  finish('已撤回，保留原始历史','today')
}

function evidencePage(g){
  const m=fulfillment(g), facts=relevantObservations(g),rows=usableProofs(g)
  const need=checks(g).findIndex(c=>!rows.some(x=>x.criterion===c))
  const criteria=checks(g)
  const units=countedUnits(g)
  show('哪些依据还缺着？',
    hint(esc(m.label||g.title),'本轮核验 · '+fulfillmentTypes[m.kind])+
    (units.label?item(units.label,'查看、补录或撤回','flow:units','target'):'')+
    criteria.map((c,i)=>{
      const x=rows.find(r=>r.criterion===c)
      return `<div class="proofRow"><div class="line wrap"><b>${i+1}　${esc(c)}</b>
        ${x?small('已关联','green'):small('缺依据','gray')}</div>
        ${x?`<p>${esc(x.observed)}</p>${link('撤回依据','flow:undo.'+i)}`:
          link('补充依据','flow:proof.'+i)+(allowedToAct(g)&&!g.hold?link('安排核实','flow:verify.'+i):'')}
        </div>`
    }).join('')+
    (g.standard==='待补充达成标准'||!criteria.length?link('先明确达成标准','edit'):'')+
    '<p class="muted slim">可选用同一对象的 '+facts.length+' 条观察，也可以手动填写。待办回执、计时和练习不会自动通过验收。</p>'+
    (need>=0?btn('先补第 '+(need+1)+' 项','flow:proof.'+need,'soft gap'):'')+
    '<div class="ctas">'+link('调整核验方式','flow:mode')+link('更换对象','flow:object')+'</div>',
    '核对最终成果','complete','回到行动')
}
function proofPage(g,i){
  const facts=relevantObservations(g)
  pending={proofIndex:i}
  show('为这一项补充事实',hint(esc(checks(g)[i]),fulfillment(g).label||'当前标准')+
    (facts.length?selector('proofFrom','选一条本次观察（可选）',[['','自己填写'],...facts.map(e=>[e.id,stamp(e.at)+'　'+short(e.observed,60)])],''):'')+
    field('proofObserved','这个事实说明了什么？','','例如，收到了注明岗位及报到时间的书面通知。','area')+
    '<label><input type="checkbox" id="proofOK"> 事实与当前对象和这一项标准相符</label>',
    '保留依据','flow:proofSave','返回','flow:evidence')
}
function writeProof(g,i,remove){
  const criterion=checks(g)[i]
  if(!criterion)return fail('标准已变化，请重新选择。')
  if(!remove&&(!v('proofObserved')||!$('#proofOK').checked))return fail('请填写依据，确认属于这一项。')
  const m=fulfillment(g)
  const old=usableProofs(g).filter(p=>p.criterion!==criterion)
  if(!remove){
    const source=v('proofFrom')
    if(source&&!relevantObservations(g).some(e=>e.id===source))return fail('原观察已变化。')
    old.push({criterion,observed:v('proofObserved'),source,objectId:m.objectId,
      rev:g.rev,standard:g.standard,rule:g.policy?.rule||''})
  }
  g.fulfil={...m,proofs:old}
  log(remove?'撤回依据':'本人关联依据',criterion,remove?'标准恢复为待核对':v('proofObserved'),{source:v('proofFrom')})
  store();draw();evidencePage(g)
}
function addResultLinks(g,e){
  let html=''
  if(typeof fieldResultTools==='function')html+=fieldResultTools(g,e)
  const m=fulfillment(g)
  if(e.observed&&sameObject(g,e)&&e.kind==='做完了'&&['habit','project'].includes(m.kind)){
    html+=item(m.kind==='habit'?'核对这次实际活动':'登记独立验收结果','带入观察，核实后才计入本轮','flow:unit.'+e.id,'target','sea','tile')
  }
  if(e.observed&&relevantObservations(g).some(r=>r.id===e.id)){
    html+=item('关联到达成标准','选一项保留这条观察，稍后再核验','flow:from.'+e.id,'shield','sea','tile')
  }
  if(typeof sourceTools==='function'&&g.origin)html+=sourceTools(g)
  return html
}
function fulfilFields(g){
  const m=fulfillment(g),u=countedUnits(g)
  const extra=u.label?item(u.label,u.ok?'已达到约定数量，仍需核对下面的标准':'补充实际结果后再核对','flow:units','target'):''
  const exploration=m.kind==='explore'?selector('discovery','试做后，我的选择',[['','我还没决定'],['继续','继续'],['转向','转向'],['停止','停止']],'')+
     field('discoveryFact','试做结果与选择的理由',relevantObservations(g)[0]?.observed||'','','area'):''
  return (m.label?hint(esc(m.label),'只核实这个对象'):'')+extra+exploration+
    checks(g).map((c,i)=>field('criterion'+i,'依据 · '+c,usableProofs(g).find(r=>r.criterion===c)?.observed||'','填写与这一项直接相关的事实','area')).join('')+
    (v2Blocked(g)?item('先处理当前限制',g.slot.summary,'flow:slot','clock','orange'):'')
}
function fulfilCheck(g){
  const m=fulfillment(g),u=countedUnits(g)
  let issue=''
  if(v2Blocked(g))issue='本次安排仍有未解决的限制。请先重新核实，或切换对象。'
  else if(!u.ok)issue='还缺实际记录。'+u.label
  else if(m.kind==='explore'&&(!v('discovery')||!v('discoveryFact')))issue='请核对试做的实际结果和自己的选择。'
  if(issue){fail(issue);return false}
  return true
}
function snapshotFulfilment(g){
  const m=fulfillment(g)
  const facts=usableProofs(g)
  for(const row of g.acceptance.rows){
    row.source=facts.find(r=>r.criterion===row.criterion&&r.observed===row.observed)?.source||''
  }
  Object.assign(g.acceptance,{objectId:m.objectId,object:m.label,kind:m.kind,units:countedUnits(g).rows.map(t=>t.id),
    choice:v('discovery'),basis:v('discoveryFact')})
}
function flowDispatch(k){
  const g=goal(),[cmd,id]=k.split('.'),i=Number(id)
  if(isClosed(g)||g.status==='paused')return notify('请先恢复当前目标。')
  switch(cmd){
    case 'settings':return deskPreferences(g)
    case 'ledger':return show('协作记录',(typeof workReady==='function'&&workReady(g)?link('本次行动的回传记录','workHistory'):'')+actualLinks(g))
    case 'mode':return modePage(g)
    case 'modeSave':return applyMode(g)
    case 'object':return selectObject(g)
    case 'objectSave':return saveObject(g)
    case 'units':pending={};return unitPage(g)
    case 'unit':pending={unitFact:relevantObservations(g).find(e=>e.id===id)?.observed};return unitPage(g)
    case 'addUnit':return addUnit(g)
    case 'void':return undoUnit(g,id)
    case 'evidence':return evidencePage(g)
    case 'from':{
      const e=relevantObservations(g).find(t=>t.id===id)
      if(!e)return evidencePage(g)
      show('这一条说明哪项标准？',hint(esc(e.observed),'本人记录')+checks(g).map((c,n)=>item(c,'关联前可修改说明','flow:join.'+n+'.'+id,'shield')).join(''))
      return
    }
    case 'join':proofPage(g,i);$('#proofFrom').value=k.split('.')[2];return fillObservation()
    case 'proof':return proofPage(g,i)
    case 'proofSave':return writeProof(g,pending.proofIndex,false)
    case 'undo':return writeProof(g,i,true)
    case 'verify':{
      const c=checks(g)[i]
      if(!c||v2Blocked(g)||!allowedToAct(g)||g.hold||activeHelp(g))return fail('请先处理当前的条件或正在试用的办法。')
      pending={}
      nextAct('nextAct','核实「'+short(c,75)+'」','确认后才替换当前行动。核实结果要由你来判断。')
      $('#ap').value=short(c,130)
      return
    }
    default:return agendaDispatch(cmd)
  }
}
function fillObservation(){
  const fact=relevantObservations(goal()).find(e=>e.id===v('proofFrom'))
  $('#proofObserved').value=fact?.observed||''
}
document.addEventListener('change',e=>{
  if(e.target.id==='proofFrom')fillObservation()
  if(e.target.id==='vType')renderMode(goal())
})
