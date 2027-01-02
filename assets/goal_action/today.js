'use strict'
// One decision at a time. The core action and optional specialists consume
// the same goal state. Visiting an option never counts as making progress.
function isPersonalDay(g){
 return embedded&&booted&&!db.welcome&&g&&!g.demo&&!isClosed(g)&&g.status!=='paused'
}
const localUses={
 '37.tree':['还不知道查什么','列出必须具备的条件，写明去哪里查。'],
 '49.2':['已经有了初步判断','用一条观察来检验它，保留不成立时的改法。'],
 '49.7':['继续已建的检验','记录自己做了什么，以及外部实际发生了什么。'],
 '49.8':['核对原来的预测','用刚才的观察判断是否需要改路。'],
 '48.5':['第一步太大','把这次的工作量缩小，保留原验收标准。'],
 '48.6':['原来的办法走不通','保留目标，换一种可以执行的做法。'],
 '25.work':['想做却动不了','找到容易中断的时刻，设计具体起步动作。'],
 '8.2':['反复被同一件事打断','给触发时刻预先配好一个应对动作。'],
 '9.2':['已经知道该怎么做','把时间、地点、工具和备用办法排进下一次行动。'],
 '42.2':['先弄清哪里没达到','对照预期和观察，再选继续、调整、暂停或退出。'],
 '35.1':['已知道要改哪里','保留原做法和可核对的差异，只改一个条件再试。'],
 '46.7':['手上有了新的证据','把观察和解释分开，核对本次改变是否有效。'],
 '48.8':['已拿到结果','逐项对照你约定的标准，由你判断是否兑现。'],
 '29.2':['今天的负担太重','减小这次投入，给自己留一个回来时间。'],
 '29.work':['先恢复状态','挑一项能承受的练习，之后再决定是否继续。'],
 '11.work':['两种想法拉扯','同时保留支持和反对的理由，看看能否小范围试一次。'],
 '51.2':['还没决定要不要做','看清自己的动机、担心和取舍。'],
 '22.2':['还缺实际观察','只记这次发生的事，不急着下结论。'],
 '7.work':['事实和猜测混在一起','把看见的事和自己的解释分开。'],
 '36.2':['知道概念却不会做','把难处变成一次可以练习的动作。']
}
function localOptions(g,skip){
 const access=guideAvailability(g)
 if(['wait','pending','confirm','next','partial','ready','reflect','verify'].includes(access.stage)&&!access.sourceId)return ''
 const ids=access.preferred.filter(id=>id!==skip).slice(0,2)
 if(!ids.length)return ''
 return '<div class="localPicks">'+ids.map(id=>{
  const o=guideDescribe(id),pair=localUses[id]||[o.title,o.note||o.when]
  return '<button type="button" data-go="guideLocal:'+esc(id)+'"><small>'+esc(describeChoice(id))+'</small>'+
   '<strong>'+esc(pair[0])+'</strong><span>'+esc(pair[1])+'</span></button>'
 }).join('')+'</div>'
}
function todayHero(g){
 const h=activeHelp(g)
 if(h)return helpHero(g,h)
 if(v2Blocked(g))return slotHero(g)
 const n=focusData(g),s=g.steps[g.at],a=g.act,key=n.key,e=latestPublicResult(g),plan=planAvailable(g)
 const access=guideAvailability(g)
 let label=n.name,headline=a.name,detail=n.why,proof='',primary=[n.label,n.cmd,'compass'],extras='',meta=''
 const secondary=(title,cmd)=>btn(title,cmd,'min')
 if(g.sourceWarning){
  label='原目标有变化';detail='先查看变化，再决定是否采用。';primary=['核对原目标','srcV2Hub','flag']
 }else if(access.stage==='reflect'){
  label='已保留你的决定';detail=access.direct.reason;primary=[access.direct.title,access.direct.cmd,'log']
  extras=secondary('管理目标','manage:'+g.id)
 }else if(key==='ready'){
  label=a.started?'行动中':'现在可以做'
  detail=a.first&&a.first!==a.name?a.first:''
  proof=a.proof
  primary=[a.started?'<span class="timecode">'+formatTimer(a)+'</span>':'开始行动',a.started?'live':'start','play']
  extras=secondary('我卡住了','block')+link('记录结果','result','pen')
  meta='<div class="nowWhen">'+icon('clock',16)+esc([readable(a.date),a.time,a.mins?'预计 '+a.mins+' 分钟':''].filter(Boolean).join('　'))+
    link('调整','editAct','pen')+'</div>'
 }else if(key==='prereq'){
  headline=a.need;detail='核实后再做「'+a.name+'」';extras=secondary('修改条件','editAct')
 }else if(key==='wait'){
  label='已做完自己的部分';headline='等待回复';detail=[readable(a.date),a.time,a.name].filter(Boolean).join(' · ')
  primary=['记录新消息','result','pen']
  extras=secondary('调整跟进','follow')+link('先做别的','another')
 }else if(key==='next'){
  label='接着上一次做';headline=plan?.action||s.name;detail=plan?.first||'请选择下一个可以实际完成的动作。'
  proof=plan?.proof||'';primary=['安排下一步','nextAct','clock']
  extras=secondary('核对目标','complete')+link('复盘','review')
 }else if(key==='confirm'){
  headline='成果符合原来的标准吗？';detail=g.standard;extras=secondary('查看依据','flow:evidence')
 }else if(key==='attempted'||key==='idle'){
  detail=e?.observed||g.block||n.why
  if(key==='attempted'&&!e?.observed){primary=['补充实际情况','result','pen']}
  extras=secondary('先缓一缓','guide:rest')+link('重新安排','retry')
 }else if(key==='partial'){
  detail=e?.observed||n.why;extras=secondary('核对依据','flow:evidence')
 }else if(n.cmd==='moreHelp'){
  extras=secondary('回到原行动','ignoreRest')
 }else if(['decision','capacity','declined','window'].includes(key)){
  extras=secondary('先暂停','pause')
 }else if(!['reject','uncertain','pending'].includes(key)){
  extras=secondary('调整行动','editAct')
 }
 const last=e&&e.observed&&e.observed!==detail?'<p class="nowLast"><b>上次记录</b>'+esc(short(e.observed,85))+'</p>':''
 return '<section class="nowCard">'+
  '<div class="line">'+switcher(g)+link('完整计划','detail')+'</div>'+
  '<div class="nowStage">'+g.steps.map((step,i)=>'<i class="'+(step.done?'past':i===g.at?'here':'')+'"></i>').join('')+'</div>'+
  '<div class="nowTag"><span>'+esc(label)+'</span><small>阶段 '+(g.at+1)+' / '+g.steps.length+(headline!==s.name?' · '+esc(short(s.name,27)):'')+'</small></div>'+
  '<h2>'+esc(headline)+'</h2>'+
  (detail?'<p class="nowLead">'+esc(detail)+'</p>':'')+
  (proof?'<p class="nowProof">'+icon('check',17)+'<span>完成依据　'+esc(proof)+'</span></p>':'')+meta+last+
  '<div class="nowActions">'+btn(primary[0],primary[1],'primary',primary[2])+extras+'</div></section>'
}
function todayPage(g){
 const x=g.experiments?.find(e=>!e.feedback&&e.appliedTo===g.act.id)
 const trial=workPreviousTrial(g)
 const tag=x&&!activeHelp(g)?'<div class="line gap hint wrap"><div><strong>这次准备改变</strong>'+esc(x.change)+
   (trial?.transfer.data.when?'<p>试验约定　'+esc(trial.transfer.data.when)+'</p>':'')+'</div>'+
   (trial?btn('核对试验效果','handoff:46.7@'+trial.transfer.id,'min'):btn('记录效果','effect:'+x.id,'min'))+'</div>':''
 const secondary=(!g.sourceWarning&&!activeHelp(g)&&!g.hold&&!disposition(g)&&g.status==='active')?
   link('按我的条件调整','practice:51')+link('预测行动难点','forecast'):''
 return '<div class="personalDay"><div>'+todayHero(g)+tag+origPanel(g)+contextualNext(g)+remainingLine(g)+followPanel(g)+
   '<div id="guidePanel">'+guidePanel(g)+'</div>'+backupOption(g)+'</div><div>'+
   actionDesk(g)+
   '<div class="dayLinks">'+link(g.alerts?'提醒已开':'开启提醒','alerts','clock')+link('解决单个问题','one','help')+(db.use?link('选择知识参考','book','layers'):'')+secondary+'</div>'+
   '<details class="dayMore"><summary>计划、复盘和更多支持</summary>'+
   '<div class="supportShelf">'+item('目标与验收标准',g.standard,'detail','flag')+
   item('重新比较路线','连同当前进展，请 AI 提供几种修改方案。','ask','route')+
   item('为什么是这一步','查看当前判断依据和可选办法。','explain','help')+
   (allowedToAct(g)&&!activeHelp(g)&&!disposition(g)&&!unmet(g)&&!g.hold?item('准备关键时刻','安排时间、预案和提醒。','moment','clock'):'')+
   (eligibleTips(g).length?item('以前有效的办法','选一个用过的经验。','lessons','sprout'):'')+
   item('查看同一目标的记录','复盘之前的尝试。','tab:log','log')+
   item('条件变了','机会已过、精力不足或想重新选择。','timing','route')+
   (db.use?'':item('选择知识参考','目前已关闭，可以按需开启。','settings','layers'))+
   (lastFact(g)&&!lastFact(g).tal&&db.use&&!unmet(g)?item('深度复盘','带入上次观察，自选学习方法。','deepReview:'+lastFact(g).id,'sprout'):'')+
   (waitingCase(g)||activeHelp(g)?link('查看用过的办法','tab:log'):'')+
   '</div></details></div></div>'
}
function resultGuideSlot(g,e){
 if(!guideEligible(g)||latestPublicResult(g)?.id!==e.id)return ''
 return '<div id="outcomeGuide" data-event="'+esc(e.id)+'">'+guidePanel(g,'outcome')+'</div>'
}
let onceScope=null
function todayDispatch(cmd){
 if(cmd!=='askOnce'&&cmd!=='sendOnce')return false
 const g=goal()
 if(!guideEligible(g)){notify('请先回到进行中的目标');return true}
 if(cmd==='askOnce'){
  onceScope=aiOperationScope(g)
  show('只问这一步',hint(esc(g.act.name),g.title)+
    field('onceReason','遇到了什么？（可选）','','例如，资料已经提交，但还没收到答复。','area','maxlength="480"')+
    '<p class="muted">只比较当前行动的不同做法。发送前可查看摘要并选择是否使用 JEV，这次不会修改计划或开启持续引导。</p>'+
    '<div class="ctas">'+btn('自己选一种困难','block','soft')+link('只记录结果','result')+'</div>',
    '查看发送内容','sendOnce')
 }else{
  if(onceScope!==aiOperationScope(g)){fail('目标或结果发生了变化，请回到现在这一步。');return true}
  const notes=v('onceReason')?[v('onceReason')]:[]
  onceScope=null
  close()
  guideStates.set(g.id,{once:true,scope:null,notesKey:guideSessionKey(g),notes,running:false,result:null})
  guideTick(g)
  $('#guidePanel')?.scrollIntoView?.({block:'start'})
 }
 return true
}
