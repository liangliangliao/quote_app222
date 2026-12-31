'use strict'
// Host transport. Requests only come from bundled scripts (see index.html).
const embedded=typeof GoalHost!=='undefined'
const replies=new Map()
let saveSeq=0, savedSeq=0, hostWarning='', booted=false, sheetVersion=0
const postHost=data=>GoalHost.postMessage(JSON.stringify(data))
function invoke(cmd,data={}){
 if(!embedded)return Promise.reject(Error('请在名人名言 App 的知行页面使用此服务。'))
 const request=uid()
 return new Promise((resolve,reject)=>{
  replies.set(request,{resolve,reject})
  postHost({...data,cmd,request})
 })
}
function persistence(){
 const el=$('#persistence')
 if(el)el.textContent=local?(saveSeq===savedSeq?'记录保存在本机':'保存中…'):'保存失败，点此重试'
 const warning=$('#hostWarning')
 if(warning){warning.textContent=hostWarning;warning.hidden=!hostWarning}
}
function receiveHost(data){
 const [kind,val]=JSON.parse(new TextDecoder().decode(Uint8Array.from(atob(data),x=>x.charCodeAt(0))))
 if(kind==='bootstrap'&&!booted){
  if(val)db=val
  else {db.welcome=true;db.use=false;db.schema=1}
  booted=true;draw();return
 }
 if(kind==='reply'){
  const cb=replies.get(val.request);replies.delete(val.request)
  if(cb)val.error?cb.reject(Error(val.error)):cb.resolve(val.result)
 }
 if(kind==='saved' && val>=savedSeq){savedSeq=val;if(val===saveSeq){local=true;if(hostWarning.startsWith('保存失败'))hostWarning=''}}
 if(kind==='saveError'&&val===saveSeq){local=false;hostWarning='保存失败，离开前请点页面下方重试或在设置中导出记录。'}
 if(kind==='warn')hostWarning=val
 if(kind==='refresh'&&!D.open){draw();if(booted&&!db.welcome)sourceWatch(goal())}
 if(kind==='back'){
  if(D.open)close()
  else if(tab!=='today')goTo('today')
  else postHost({cmd:'home'})
 }
 if(kind==='open'){
  const [,gid,aid,stamp]=val.split('/'),g=db.goals.find(x=>x.id===gid)
  if(!g||isClosed(g)||!g.alerts||g.sourceWarning||g.status==='paused'||(v2Blocked(g)&&aid===g.act.id))return notify('这个提醒已失效')
  const f=g.follows?.find(x=>x.id===aid),a=f||g.act
  const h=g.help?.id===aid?g.help:null
  if((!h&&!f&&(!['active','wait'].includes(g.status)||g.hold||g.act.started||unmet(g)||g.help))||(!h&&a.id!==aid)||Number(stamp)!==+new Date((h?h.restDay:a.date)+'T'+(h?h.restAt:a.time)))return notify('计划已经调整，原提醒失效')
  if(D.open)return notify('请先完成当前编辑，再从我的目标查看提醒。')
  db.id=g.id;db.welcome=false;finish('已定位到这次安排','today')
  if(f)route('news:'+f.id)
 }
 persistence()
}
function welcomePage(){
 return `<section class="hero intro"><span class="label">知行 · 目标与行动</span><h1>想让哪件事<br>真正发生？</h1><p class="hin">写下一个愿望，选好第一步。<br>过程中遇到困难，我们再一起调整。</p><div class="ctas">${btn('创建我的目标','new','primary','plus')}${btn('先看求职示例','demo')}</div></section>
 <section class="panel gap">${item('接着以前的目标做','从向己、六模块、待办、未来军师或知行树选择','importGoals','flag')}${item('只解决眼前的问题','无须创建目标，可单独求解和验证','one','bulb','orange')}</section>`
}
function launchers(g){
 if(isClosed(g)||g.status==='paused')return btn('解决单个问题','one','min','help')
 return `<div class="line wrap toolsbar">${btn('帮我想办法','ask','min','bulb')}${btn('解决单个问题','one','min','help')}${!isClosed(g)&&!g.demo?btn(g.alerts?'提醒已开':'开启提醒','alerts','min','clock'):''}</div>`
}
function extraSupport(g){
 if(!allowedToAct(g)||activeHelp(g)||g.hold||disposition(g))return ''
 return `<section class="panel gap"><div class="line wrap"><h2>这一步需要什么帮助？</h2>${link('行动地图','tab:tools')}</div>
 ${lastFact(g)&&!lastFact(g).tal&&db.use&&!g.demo&&!unmet(g)?item('从这次结果做深度复盘','带入原计划和实际结果，使用失败复盘学习卡','deepReview:'+lastFact(g).id,'sprout'):''}
 ${g.status!=='next'?item('检查行动能否落地','把这一步、时间与限制带入六模块的行动预测','forecast','target'):''}
 ${item('参考一个方法',db.use?'检索成长知识库或本人保存的复盘卡，选择要试的一步':'知识参考已关闭。可按需开启。',db.use?'book':'settings','log','sea')}
 ${item('条件变了','机会已过、收到拒绝、需要恢复或重新选择','timing','route','orange')}</section>`
}
function busyPage(title){show(title,'<p class="muted">正在读取，可随时关闭。</p>');return sheetVersion}
function handleError(err){notify(err.message||'操作未完成，已保留原计划')}
async function alerts(){
 const g=goal(),enabled=g.alerts
 if(!enabled){
  if(g.sourceWarning)return sourceRefresh(g)
  const ok=await invoke('permission')
  if(!ok)return notify('请在系统设置中允许通知')
  if(goal()!==g||g.sourceWarning||isClosed(g)||g.status==='paused')return
 }
 g.alerts=!enabled;hostWarning=''
 finish(g.alerts?'仅提醒有明确时间的未来行动及跟进。系统可能延迟。':'已关闭这个目标的提醒')
}
let sourceRows=[]
async function loadPrevious(kind){
 const ver=busyPage('选择以前的目标')
 try{
  const rows=await invoke('records',{kind})
  if(ver!==sheetVersion)return
  sourceRows=rows
  show('选择以前的目标',hint('选择后可修改。再次选择会核对同一来源的版本，原记录不会自动改动。')+
   (rows.map((r,i)=>item(r.title,[r.standard,sourceKeyText(r)].filter(Boolean).join(' · '),'sourceGoal:'+i,'flag')).join('')||'<p>暂无可带入的记录。私密旅程和已结束的目标留在原模块。</p>')+link('返回','importGoals'))
 }catch(e){if(ver===sheetVersion)show('暂时读不到目标',hint(esc(e.message))+link('重试','importGoals'))}
}
function pickPrevious(i){sourceImport(i)}
async function actionForecast(){
 const g=goal(),token=stampScope(g),ver=sheetVersion
 const ok=await invoke('forecast',{action:g.act.name,notes:[g.act.first,g.act.proof,g.policy?.rule,vTemp(g.act)].filter(Boolean).join('\n')})
 if(!ok||sheetVersion!==ver||!sameStage(goal(),token)||goal().act.id!==token.act||!allowedToAct(g))return
 startPractice(34,{x:g.act.first||g.act.name,y:ok,test:g.act.proof,source:'prediction'})
}
let bookRows=[]
async function loadBook(kind){
 if(!db.use)return settings()
 const ver=busyPage('查找方法')
 try{
  const rows=await invoke('records',{kind})
  if(ver!==sheetVersion)return
  bookRows=rows
  show('选一个方法试试',`<div class="ctas">${btn('成长知识库','book','min') }${btn('我的复盘卡','memory','min')}</div>
    ${field('lookup','搜索方法、情境或出处','','例如 失败、完美主义、启动')}<div id="sources"></div>`)
  bookFilter()
 }catch(e){if(ver===sheetVersion)show('暂时无法读取',hint(esc(e.message))+link('返回','book'))}
}
function bookFilter(){
 const query=v('lookup').toLowerCase(),g=goal()
 const category=({mind:'信念',attempted:'失败',idle:'行动',next:'复盘',decision:'目标'})[stateOf(g)]||'行动'
 const rows=bookRows.map((r,i)=>({r,i})).filter(({r})=>[r.category,r.claim,r.source,r.title,...r.steps].join(' ').toLowerCase().includes(query))
 rows.sort((a,b)=>Number(b.r.category.startsWith(category))-Number(a.r.category.startsWith(category)))
 $('#sources').innerHTML=rows.map(({r,i})=>item(r.title,r.category+' · '+short(r.claim,50),'read:'+i,'log')).join('')||'<p>未找到相关内容，可以换个词。</p>'
}
function readSource(i){
 const r=bookRows[i]
 show(r.title,`<p class="muted">${esc(r.source)}</p><div class="gap">${hint(esc(r.claim))}</div>
 ${r.limits?'<p class="slim">适用边界 · '+esc(r.limits)+'</p>':''}
 <h3 class="gap">选一步带回当前行动</h3>${(r.steps.length?r.steps:[r.claim]).map((x,j)=>item(x,'预览并修改，不会自动采纳','experimentFrom:'+i+'-'+j,'sprout')).join('')}${link('只看，不使用','close')}`)
}
function trySource(k){
 const [i,j]=k.split('-').map(Number),r=bookRows[i]
 if(!db.use||!r)return
 startPractice(34,{x:goal().act.first||goal().act.name,y:(r.steps[j]||r.claim).slice(0,1500),test:goal().act.proof||'记录与上次尝试的差异',source:'kb:'+r.id})
 if(bridge?.id===34)bridge.reference={id:r.id,title:r.title,source:r.source}
}

// No state write on AI response. Only an explicit selection reaches draftPlan.
let suggestion=null
const aiOperationScope=g=>JSON.stringify([g.id,g.rev,g.title,g.standard,g.why,g.policy,g.steps,g.at,g.act.id,g.act.name,g.act.first,g.act.need,g.act.checked,g.act.proof,g.act.started,g.act.date,g.act.time,g.status,stateOf(g),fulfillment(g).objectId,g.hold,g.help?.id,g.sourceWarning,g.events[0]?.id,db.use])
// The original problem-tree port has a named ID, distinct from OneNote 37.1.
const aiDescribe=id=>id==='37.tree'?{name:'问题树',title:'核实必要前提'}:goalPathways.describe(id)
const aiAllowed=(g,id)=>id==='37.tree'?workReady(g)&&workStage(g).ops.includes(id):goalPathways.recommendationAllowed(g,id)
function aiDispatch(id){if(id==='37.tree')return workDispatch('handoff',id);return pathDispatch('pathV2',id)}
function aiOperationChoices(rows){
 const seen=new Set()
 return (Array.isArray(rows)?rows:[]).filter(r=>{
  const o=aiDescribe(r?.operationId)
  if(!o||seen.has(r.operationId)||!['current','possible'].includes(r.phase))return false
  if(r.alternativeId&&(!aiDescribe(r.alternativeId)||r.alternativeId===r.operationId))return false
  if(!['problem','condition','reason','difference','next'].every(k=>typeof r[k]==='string'&&r[k].trim()))return false
  seen.add(r.operationId);return true
 }).slice(0,5)
}
function aiCapabilitySection(mode,choices,jev){
 if(mode==='one')return ''
 const g=goal(),live=mode==='guide'||mode==='current'&&suggestion?.operationScope===aiOperationScope(g)
 const current=choices.filter(x=>x.phase==='current'),possible=choices.filter(x=>x.phase==='possible')
 const render=(r,i)=>{
  const id=r.operationId,o=aiDescribe(id),alt=aiDescribe(r.alternativeId)
  const score=jev?.status==='JEV'?jev.answers?.['cap_'+id]:null
  const initial=mode==='new'&&r.phase==='current'&&pending.mode==='new'
  const good=live&&r.phase==='current'&&aiAllowed(g,id)
  const alternate=live&&r.phase==='current'&&alt&&aiAllowed(g,r.alternativeId)
  const nextLabel=goalPathways.relation(id)?.targetTitle
  return '<section class="panel gap">'+small(r.phase==='possible'?'条件性预测':'当前优先 '+(i+1),'sea')+
   '<h3>'+esc(o.name+' · '+o.title)+'</h3><p>'+esc(r.problem)+'</p>'+
   '<p><strong>为什么选它：</strong>'+esc(r.reason)+'</p>'+
   '<p><strong>适用条件：</strong>'+esc(r.condition)+'</p>'+
   '<p><strong>与相似功能的差异：</strong>'+esc(r.difference)+'</p>'+
   (alt?hint(esc(alt.name+' · '+alt.title),'另一种具体选择'):'')+
   '<p>下一步 · '+esc(r.next)+'</p>'+
   (nextLabel?'<p class="muted">目录中的接续候选 · '+esc(nextLabel)+'（以真实反馈判断）</p>':'')+
   (score&&typeof score.score==='number'&&Number.isFinite(score.score)?'<p class="muted">JEV适用性复核 '+Math.round(score.score*100)+'/100；不是行动成功概率。'+(typeof score.confidence==='number'?' 模型信心 '+Math.round(score.confidence*100)+'/100。':'')+'</p>':'')+
   (initial?btn(pending.entryChoice===id?'已选为第一项':'选为目标的首选功能','guidePrefer:'+id,'soft'):good?btn('使用这项已有功能',(mode==='guide'?'guidePick:':'pickCapability:')+id,'soft'): '<p class="muted">仅作参考；当前状态或所列条件未确认时不自动调用。</p>')+
   (initial&&alt?btn(pending.entryChoice===r.alternativeId?'已选此替代功能':'选另一项为首选','guidePrefer:'+r.alternativeId,'soft'):alternate?btn('改用另一项已有功能',(mode==='guide'?'guidePick:':'pickCapability:')+r.alternativeId,'soft'):'')+'</section>'
 }
 return '<h2 class="gap">AI · 现有能力决策与预测</h2>'+
  '<p class="muted">这些候选是基于目录和本次事实的模型判断，不是已发生的困难，也不代表有保证的结果。</p>'+
  (jev&&jev.status!=='JEV'?'<p class="muted">JEV复核没有可用结果，以下仅为LLM建议。</p>':'')+
  (choices.length?'': '<p class="muted">AI未返回有效的目录操作，可继续采用下方路线或已有专项。</p>')+
  current.map(render).join('')+(possible.length?'<h3>后续可能遇到的问题</h3>'+possible.map(render).join(''):'')
}
function chooseAICapability(id){
 const g=goal()
 if(!suggestion||suggestion.mode!=='current'||suggestion.operationScope!==aiOperationScope(g))
   return notify('当前行动或事实已变化，请重新分析')
 const offered=suggestion.recommendations?.some(r=>r.phase==='current'&&(r.operationId===id||r.alternativeId===id))
 if(!offered||!aiAllowed(g,id))return notify('这项功能当前不可用，先核对条件')
 aiDispatch(id)
}
// Session-scoped, explicit opt-in. An unchanged checkpoint never re-queries;
// an actual result or changed action causes a fresh all-catalogue decision.
const guideStates=new Map(), initialGuideChoices=new Map()
function guidePrefer(id){
 if(suggestion?.mode!=='new'||pending.mode!=='new'||!suggestion.recommendations?.some(r=>r.phase==='current'&&(r.operationId===id||r.alternativeId===id)))return
 pending.entryChoice=id;optionsPage()
}
function guideInitialPick(){
 const g=goal(),entry=initialGuideChoices.get(g.id)
 if(!entry||entry.scope!==aiOperationScope(g)||!aiAllowed(g,entry.id))return notify('当前状态变化，请重新分析')
 initialGuideChoices.delete(g.id);aiDispatch(entry.id)
}
const guideEligible=g=>embedded&&booted&&!!g&&!g.demo&&!db.welcome&&!isClosed(g)&&g.status!=='paused'&&!g.sourceWarning
function guideContext(g){
 const a=g.act,limit=(x,n=300)=>String(x??'').slice(0,n)
 const event=g.events[0],lastResult=g.events.find(e=>e.act===a.id&&e.rev===g.rev&&e.result)
 const receipt=workEvents(g)[0]?.transfer
 return ['目标：'+limit(g.title),'达成标准：'+limit(g.standard,600),
 '本人理由及限制：'+limit(g.why),'优先条件：'+limit(g.policy?.rule),
 '阶段：'+limit(g.steps[g.at]?.name)+'；已完成 '+counts(g)+'/'+g.steps.length,
 '计划阶段：'+g.steps.map(s=>limit(s.name,70)+(s.done?'（已确认）':'')).join('｜').slice(0,1000),
 '当前行动：'+limit(a.name),'第一步：'+limit(a.first),'完成依据：'+limit(a.proof),
 '前提：'+limit(a.need)+(a.need?(a.checked?'（已核对）':'（待核对）'):''),
 '当前安排：'+limit(a.date)+' '+limit(a.time),'当前状态：'+stateOf(g)+' / '+g.status,
 '限制类型：'+limit(g.hold?.key),'最近实际记录：'+(event?[limit(event.kind),limit(event.what),limit(event.observed||event.note,600),event.operation?'原操作 '+event.operation:''].filter(Boolean).join('；'):'暂无'),
 '最近本行动结果：'+(lastResult?[limit(lastResult.kind),limit(lastResult.observed||lastResult.note,500)].join('；'):'暂无'),
 '最近原生专项回执：'+(receipt?[limit(receipt.operation),limit(receipt.kind),limit(receipt.data?.status),limit(receipt.data?.actionState),limit(receipt.data?.observed||receipt.text,600)].filter(Boolean).join('；'):'暂无'),
 '知识参考：'+(db.use?'可以按需推荐':'关闭，不推荐依赖知识参考的操作'),
 '只推荐与当前事实相关的可选操作。'].join('\n')
}
function guidePanel(g){
 if(!embedded||g.demo||isClosed(g)||g.status==='paused')return ''
 const st=guideStates.get(g.id)
 if(!st){const entry=initialGuideChoices.get(g.id),o=entry&&entry.scope===aiOperationScope(g)&&aiDescribe(entry.id);return '<section class="panel gap"><h2>AI 全程引路</h2>'+(o?hint(esc(o.name+' · '+o.title),'建立目标时选择的首项功能')+(aiAllowed(g,entry.id)?btn('进入首选功能','guideInitialPick','soft'):'<p class="muted">还需符合当前条件才可进入。</p>'):'')+'<p class="muted">从全部已有功能中选择最适合当下的一步，实际结果改变后重新判断。</p>'+btn('启用全程引路','guideEnable','soft','bulb')+'</section>'}
 const live=st.scope===aiOperationScope(g)&&st.result
 return '<section class="panel gap"><div class="line wrap"><h2>AI 全程引路</h2>'+link('关闭','guideDisable')+'</div>'+
 (live?hint(esc(st.result.decision),'此刻最适合的方向')+aiCapabilitySection('guide',st.result.recommendations||[]):
   st.running?'<p class="muted">正在根据最新进展重新推理全功能网络…</p>':
   st.error?'<p class="muted">暂时无法获取建议。既有路线与记录不受影响。</p>':
   '<p class="muted">等待重新分析当前进展。</p>')+
 (st.error?btn('重试','guideRetry','soft'):'')+'</section>'
}
async function guideEnable(){
 const g=goal()
 if(!guideEligible(g)||guideStates.has(g.id))return
 const accepted=await invoke('guideEnable',{goal:g.id,question:guideContext(g)})
 if(!accepted)return
 if(goal()!==g||!guideEligible(g)){invoke('guideDisable',{goal:g.id}).catch(()=>{});return}
 guideStates.set(g.id,{scope:null,running:false,result:null,error:false})
 draw()
}
function guideDisable(){
 const g=goal();guideStates.delete(g.id);invoke('guideDisable',{goal:g.id}).catch(()=>{});draw()
}
function guideRetry(){
 const st=guideStates.get(goal().id);if(!st||st.running)return
 st.scope=null;st.error=false;draw()
}
async function guideTick(g){
 const st=guideStates.get(g?.id)
 if(!st||!guideEligible(g)||tab!=='today'||D.open||st.running)return
 const scope=aiOperationScope(g)
 if(st.scope===scope)return
 st.scope=scope;st.result=null;st.error=false;st.running=true
 const node=$('#guidePanel');if(node)node.innerHTML=guidePanel(g)
 try{
  const result=await invoke('guide',{goal:g.id,question:guideContext(g)})
  if(guideStates.get(g.id)!==st||goal()!==g||!guideEligible(g)||scope!==aiOperationScope(g))return
  if(!result||typeof result.decision!=='string'||!result.decision.trim()){st.error=true;return}
  st.result={decision:result.decision,recommendations:aiOperationChoices(result.recommendations)}
 }catch(_){if(guideStates.get(g.id)===st)st.error=true}
 finally{
  st.running=false
  if(guideStates.get(g.id)===st&&goal()===g&&tab==='today'&&!D.open){
   const el=$('#guidePanel');if(el)el.innerHTML=guidePanel(g)
   // A new fact may have arrived while the first decision was pending.
   if(guideEligible(g)&&st.scope!==aiOperationScope(g))guideTick(g)
  }
 }
}
function guidePick(id){
 const g=goal(),st=guideStates.get(g.id)
 if(!st||st.scope!==aiOperationScope(g)||!guideEligible(g)||
   !st.result?.recommendations.some(r=>r.phase==='current'&&(r.operationId===id||r.alternativeId===id))||
   !aiAllowed(g,id))return notify('当前情况已改变，先等待最新建议')
 aiDispatch(id)
}
function askOptions(mode='current',draft){
 const g=goal(),a=g.act,newGoal=mode==='new',one=mode==='one'
 const prompt=draft??(one?'':[
 '目标 · '+(newGoal?pending.title:g.title),'达成标准 · '+(newGoal?pending.standard:g.standard),
 '本人意愿与限制 · '+((newGoal?pending.why:g.why)||'未填'),
 '优先条件 · '+((newGoal?pending:g).policy?.rule||'未指定'),
 ...(newGoal?[]:['计划阶段 · '+(g.steps[g.at]?.name||'未指定'),
  '已有阶段 · '+g.steps.map(step=>step.name).join(' / ').slice(0,400),
  '行动 · '+a.name,'第一步 · '+(a.first||'未指定'),'现实完成依据 · '+(a.proof||'未指定'),
  '当前情况 · '+focusData(g).name,
  '必要前提 · '+(a.need||'尚未指定')+(a.need?'（'+(a.checked?'已核对':'待核对')+'）':''),
  '当前时间安排 · '+(a.date||'未定')+' '+(a.time||''),
  '最近事实 · '+(lastFact(g)?.observed||'暂无')])
 ].join('\n'))
 show(one?'解决眼前的问题':newGoal?'AI · 从全 APP 选择实现目标的路线':'请 AI 帮我想办法',
  field('question',one?'哪件事需要解决？':'检查下面的内容，删掉不想发送的信息',prompt,one?'例如，瓶盖拧不开，怎样安全打开？':'补充具体困难','area','style="min-height:155px"')+
  '<p class="muted slim">调用 App 里配置的模型，需要联网。结果仅供核对和选择。</p>'+
  (one&&guideEligible(g)?btn('关联当前目标，比较全 APP 已有功能','problemForGoal','soft','route'):'')+
  (one?btn('先用本地方法','manualProblem','soft'):btn('继续用本地路线',newGoal?'backRoutes':'plan','soft'))+
  (one?(db.problems||[]).slice(0,10).map((r,i)=>item(r.q,r.result+' · '+r.fact,'problemHistory:'+i,'note')).join(''):''),
  '预览并发送','generate:'+mode)
}
async function generate(mode){
 const question=v('question')
 if(!question)return fail('请描述要解决的问题。')
 const g=goal(),token=stampScope(g)
 show('正在整理可选方案',hint(esc(question))+'<p class="muted">返回后，迟到的回答不会改动你的计划。</p>'+btn('返回编辑','cancelRequest','soft'))
 const ver=sheetVersion
 suggestion={mode,question,token,operationScope:aiOperationScope(g)}
 try{
  const result=await invoke('ai',{question,problem:mode==='one'})
  if(ver!==sheetVersion||!sameStage(goal(),token)||goal().act.id!==token.act||suggestion.operationScope!==aiOperationScope(goal()))return
  if(!result)return askOptions(mode,question)
  suggestion.routes=result.routes.map(r=>({
    name:String(r.name),why:String(r.why),cost:String(r.cost),items:r.items.slice(0,30),
    first:String(r.first),hint:String(r.hint||''),proof:String(r.proof),need:String(r.need||'')
  }))
  suggestion.analysis=result.analysis
  suggestion.recommendations=aiOperationChoices(result.recommendations)
  suggestion.jev=result.jev
  optionsPage()
 }catch(e){
  if(sheetVersion===ver){askOptions(mode,question);fail(e.message)}
 }
}
function optionsPage(){
 const {question,mode,analysis,routes}=suggestion
 show(mode==='one'?'可以怎样验证':'比较可选路线',
  hint(esc(analysis||question),'先核对前提')+aiCapabilitySection(mode,suggestion.recommendations||[],suggestion.jev)+routes.map((r,i)=>`<section class="panel gap"><h3>${esc(r.name)}</h3>
   <p>${esc(r.why)}</p><p class="muted">代价与边界 · ${esc(r.cost)}</p>${r.need?hint(esc(r.need),'先确认'):''}
   <ol>${r.items.map(x=>'<li>'+esc(x)+'</li>').join('')}</ol>
   <p>先做 · ${esc(r.first)}</p><p>验证 · ${esc(r.proof)}</p>
   ${btn(mode==='one'?'记录这次尝试':'按这条路线起草计划','pickAI:'+i,'soft')}</section>`).join('')+
   btn('我想换个问法','cancelRequest')+btn('暂不采用','close','text'))
}
function chooseAI(i){
 const {mode,routes,token,question}=suggestion,r=routes[i]
 if(mode==='one')return problemForm(question,r.first,r.proof)
 const g=goal()
 if(!sameStage(g,token)||token.act!==g.act.id)return notify('当前任务已改变，请重新选择')
 if(mode!=='new')pending={mode:'switch',policy:g.policy}
 const rule=pending.policy?.rule
 pending.routes=[{...r,...(rule?{need:[rule,r.need].filter(Boolean).join('。')}:{})}]
 pending.ai=true;draftPlan(0)
}
function problemForm(q,step='',proof=''){
 if(!q)return fail('请先写一件事。')
 const cap=/瓶盖|开瓶/.test(q)
 show('核实并试一步',field('prob','问题',q,'','area')+
 field('probStep','准备尝试的方法',step||(cap?'先看开盖标识，确认是普通旋盖且容器完好。擦干手和盖，用干布增加摩擦，按标识轻轻旋开。遇破损、异常压力或需要强力时停止并求助。':''),'先核实最关键的条件','area')+
 field('probCheck','如何核对',proof||(cap?'是否安全打开，不能打开则停止强拧':'先记下能验证的实际变化'))+
 selector('probResult','这次的情况',[['未尝试','未尝试'],['已解决','已解决'],['没解决','没解决'],['未知','未知，需要核实']],'未尝试')+
 field('probFact','观察或求助安排','','可以稍后再来验证')+'<p class="muted">记录单独保存在本机，不增加目标进度。</p>','保存','saveProblem')
}
function saveProblem(){
 const entry={q:v('prob'),step:v('probStep'),proof:v('probCheck'),result:v('probResult'),fact:v('probFact'),at:Date.now()}
 if(!entry.q||!entry.step||entry.result!=='未尝试'&&!entry.fact)return fail('请写下问题、尝试的方法和实际观察。')
 db.problems??=[];db.problems.unshift(entry);store()
 if(entry.result==='已解决')return finish('已记录你的解决方法')
 show('问题仍可继续',hint(esc(entry.fact||entry.step))+item('换一个办法','带着上一次的观察重新求解','problemAgain:0','bulb')+item('先保存，稍后再试','回到“解决单个问题”可继续','close','clock'))
}
function isLate(a,now=Date.now()){
 const slot=goal()?.slot
 const deadline=slot&&slot.act===a.id&&!slot.block&&slot.departAt?slot.departAt:Date.parse(a.date+'T'+a.time)
 return a.fixed&&a.date&&a.time&&!a.started&&deadline<now&&a.lateAllowed!==a.date+'T'+a.time
}
function collisions(a,gid){
 if(!a.date||!a.time)return []
 const t=Date.parse(a.date+'T'+a.time)
 return db.goals.filter(g=>!g.demo&&g.id!==gid&&!isClosed(g)&&g.status!=='paused').flatMap(g=>
  [...(['active','wait'].includes(g.status)&&!g.hold&&!v2Blocked(g)?[g.act]:[]),...(g.follows||[])].filter(b=>{
    if(!b.time||!b.date)return false
    const start=Date.parse(b.date+'T'+b.time)
    const end=g.slot?.act===b.id&&g.slot.arriveAt?g.slot.arriveAt:start
    return t<end+60000*b.mins&&start<t+60000*a.mins
  }).map(b=>g.title+' · '+b.time+' '+b.name))
}
function confirmSlot(a){
 if(a.fixed&&(!a.time||!a.date)){fail('固定预约需要日期与时间。');return false}
 const hits=collisions(a,pending.mode==='new'?'':goal().id)
 const node=$('#conflict')
 if(!hits.length||!node)return true
 const key=[a.date,a.time,a.mins,...hits].join('/')
 if(node.dataset.slot===key&&$('#acceptOverlap')?.checked)return true
 node.dataset.slot=key
 node.innerHTML=hint(esc(hits.join('、')),'时间冲突，建议调整时段','warn')+'<label><input type="checkbox" id="acceptOverlap"> 已核实可以并行，保留这个时间</label>'
 node.scrollIntoView({block:'center'});return false
}
function carryAction(a,old,edit,mode){
 const repeat=mode==='retry'||mode==='follow'||edit
 if(!repeat||a.name!==old.name)return
 const sameTime=a.date===old.date&&a.time===old.time
 if(old.checkRule)a.checkRule=old.checkRule
 if(old.need===a.need)a.checked=old.checked&&sameTime
 if(!sameTime&&old.checked&&a.need)a.checked=false
 if(a.first===old.first&&old.ifThen)a.ifThen=old.ifThen
 if(old.travel&&a.time&&a.date){
   const t=new Date(a.date+'T'+a.time)
   t.setMinutes(t.getMinutes()+Number(old.travel.travel)+Number(old.travel.buffer))
   const end=t.getFullYear()+'-'+z(t.getMonth()+1)+'-'+z(t.getDate())+' '+z(t.getHours())+':'+z(t.getMinutes())
   a.travel={...old.travel,arrival:end}
   a.cue='按新出发时间预计 '+end+' 到达，请核实预约时段'
 }
 if(!edit)a.previous=old.id
}
function checks(g){
 return [...new Set([...(g.standard||'').split(/[\n；;。]+/),g.policy?.rule||''].map(x=>x.trim()).filter(Boolean))]
}
function verifyFinish(g){
 const rows=checks(g).map((criterion,i)=>({criterion,observed:v('criterion'+i)}))
 if(!rows.length||rows.some(r=>!r.observed)){fail('请逐项填写依据。缺少证据时可以先保留进展。');return false}
 if((disposition(g)||unmet(g)||g.hold||g.status==='wait'||awaitingReply(g)||g.act.checkRule&&g.act.decision!=='met')&&!v('alternative')){
  fail('仍有不符合或待确认的条件。请先核实，或说明其他达成途径。');return false
 }
 g.acceptance={rows,alternative:v('alternative'),rev:g.rev}
 return true
}

function serviceRoute(cmd,k){
 const g=goal()
 switch(cmd){
 case 'mirrorChoice':useMirror().catch(handleError);break
 case 'deepReview':talReview(k).catch(handleError);break
 case 'sendTal':talResult(k).catch(handleError);break
 case 'demo':db.welcome=false;finish('这是示例，数据仅在本机。','today');break
 case 'persist':store();break
 case 'importGoals':sourceMenu();break
 case 'loadSource':loadPrevious(k);break
 case 'sourceGoal':pickPrevious(+k);break
 case 'forecast':actionForecast().catch(handleError);break
 case 'lookup':case 'book':loadBook('knowledge');break
 case 'memory':loadBook('memory');break
 case 'read':readSource(+k);break
 case 'experimentFrom':trySource(k);break
 case 'alerts':alerts().catch(handleError);break
 case 'one':askOptions('one');break
 case 'problemForGoal':{
  const q=v('question')
  if(!q.trim())return fail('请描述当前遇到的问题。')
  if(!guideEligible(g))return notify('请先选定一个正在处理的个人目标')
  // Explicit editable preview; do not send or adopt anything automatically.
  askOptions('current',guideContext(g)+'\n用户当前遇到的具体问题：'+q)
  break
 }
 case 'newAI':askOptions('new');break
 case 'ask':askOptions();break
 case 'backRoutes':routeList('new',pending.policy,pending.routeBridge);break
 case 'cancelRequest':askOptions(suggestion.mode,suggestion.question);break
 case 'generate':generate(k);break
 case 'pickAI':chooseAI(+k);break
 case 'pickCapability':chooseAICapability(k);break
 case 'guidePrefer':guidePrefer(k);break
 case 'guideInitialPick':guideInitialPick();break
 case 'guideEnable':guideEnable().catch(handleError);break
 case 'guideDisable':guideDisable();break
 case 'guideRetry':guideRetry();break
 case 'guidePick':guidePick(k);break
 case 'manualProblem':problemForm(v('question'));break
 case 'saveProblem':saveProblem();break
 case 'problemHistory':{
  const p=db.problems[+k]
  show(p.q,hint(esc(p.step),'试过或准备试的方法')+hint(esc(p.fact||'待核实'),p.result)+btn('继续验证','recheckProblem:'+k)+btn('换办法','problemAgain:'+k,'soft'));break
 }
 case 'recheckProblem':{const p=db.problems[+k];problemForm(p.q,p.step,p.proof);break}
 case 'problemAgain':{const p=db.problems[+k];askOptions('one',p.q+'\n试过或考虑过 · '+p.step+'\n观察 · '+p.fact+'。请提供其他可核实的办法。');break}
 case 'resumeWindow':g.act.lateAllowed=g.act.date+'T'+g.act.time;setGate('ready');break
 case 'start':if(isLate(g.act)&&!g.hold&&!unmet(g)&&!g.act.started){setGate('window');return true}return false
 case 'copy':case 'download':if(!embedded)return false
   invoke('copy',{text:$('#'+(k||'content')).value}).then(()=>notify('已复制，请妥善保管')).catch(handleError);break
 case 'eraseProblems':show('清除单独问题的记录？','只清除这里的独立问题，不影响目标与原模块。','确认清除','eraseConfirmed');break
 case 'eraseConfirmed':db.problems=[];finish('记录已清除');break
 default:return false
 }
 return true
}

async function useMirror(){
 const g=goal(),act=g.act,ver=sheetVersion
 const r=await invoke('mirror')
 if(!r||ver!==sheetVersion||goal()!==g||act!==g.act)return
 startPractice(51,{x:r.yes||r.name,y:r.no,rule:r.condition||g.policy?.rule||'',mode:'verify'})
 if(bridge?.id===51 && r.first){
   const input=$('#by')
   if(input)input.closest('label').insertAdjacentHTML('afterend',hint(esc(r.first),'意志之镜中的第一步'))
 }
}
function talControls(g,e){
 if(!e.result||!db.use||isClosed(g)||g.demo)return ''
 if(e.tal)return e.talSent?small('已更新学习卡','green'):btn('把这次观察写回学习卡','sendTal:'+e.id,'soft')
 if(!allowedToAct(g)||g.hold||activeHelp(g)||unmet(g))return ''
 return link('用失败复盘学习卡继续','deepReview:'+e.id)
}
async function talReview(id){
 const g=goal(),e=g.events.find(x=>x.id===id),ver=sheetVersion,token=stampScope(g)
 if(!e||!db.use||!allowedToAct(g)||g.demo||g.hold||unmet(g))return
 const t=await invoke('tal',{goal:g.id,id:e.id,expected:e.expected||e.what,observed:e.observed||e.kind})
 if(!t||ver!==sheetVersion||!sameStage(goal(),token)||goal().act.id!==token.act)return
 const adopted=g.experiments.find(x=>x.tal?.trial===t.trial&&t.trial)
 if(adopted||!t.trial||['pause','exit'].includes(t.choice)){
   show('复盘已保留',hint(esc(t.lesson||'本次记录可在失败复盘学习卡中查看。'))+
     (adopted?hint(esc(adopted.change),'已安排过这次改变'):'')+
     (t.choice==='pause'?btn('暂停当前目标','pause'):t.choice==='exit'?btn('重新审视目标','manage:'+g.id):'')+btn('维持当前安排','close','soft'))
   return
 }
 startPractice(34,{x:e.observed||e.what,y:'当'+t.when+'，'+t.change,test:t.test,source:e.id})
 if(bridge?.id===34){
  bridge.targetName=g.act.name
  bridge.tal={event:t.event,trial:t.trial,original:'当'+t.when+'，'+t.change}
 }
}
async function talResult(id){
 const g=goal(),e=g.events.find(x=>x.id===id)
 if(!db.use||!e?.tal||e.talSent||!e.did||isClosed(g)||g.demo)return
 await invoke('talResult',{id:e.id,...e.tal})
 e.talSent=true;finish('观察已写回原来的学习卡','log')
}
