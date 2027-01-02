"use strict"
const $=s=>document.querySelector(s),D=$('#dlg'),app=$('#app'),key='zhixing.trial.v1'
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]))
const icon=(n,z=19)=>`<svg width="${z}" height="${z}" viewBox="0 0 24 24" fill="${n==='play'?'currentColor':'none'}" stroke="currentColor" stroke-width="${n==='check'?2.4:1.85}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${glyphs[n]||glyphs.grid}"/></svg>`
const btn=(title,cmd,style='',glyph='')=>`<button type="button" class="btn ${style}" data-go="${cmd}">${glyph?icon(glyph):''}${title}</button>`
const link=(title,cmd,n='')=>`<button type="button" class="text" data-go="${cmd}">${n?icon(n,17):''}${title}</button>`
const small=(v,c='')=>`<span class="tag ${c}">${esc(v)}</span>`
const chip=(v,cmd,ch=false)=>`<button class="chip ${ch?'on':''}" type="button" data-go="${cmd}">${esc(v)}</button>`
const art=(n,c='')=>`<span class="art ${c}">${icon(n,24)}</span>`
const item=(h,t,cmd,sym,c='',k='item',end='')=>`<button type="button" class="${k}" data-go="${cmd}">${sym?art(sym,c):''}<span class="itbody"><strong>${esc(h)}</strong>${t?`<small>${esc(t)}</small>`:''}</span>${end||`<span class="chev">${icon('down',17)}</span>`}</button>`
const field=(id,title,v='',ph='',kind='text',attr='')=>`<label class="field"><span class="label">${esc(title)}</span>${kind==='area'?`<textarea rows="3" id="${id}" placeholder="${esc(ph)}" maxlength="1500" ${attr}>${esc(v)}</textarea>`:`<input type="${kind}" id="${id}" value="${esc(v)}" placeholder="${esc(ph)}" maxlength="130" ${attr}>`}</label>`
const v=id=>$('#'+id)?.value?.trim()||''
const hint=(t,head='',c='')=>`<div class="hint ${c}">${head?`<strong>${esc(head)}</strong>`:''}${t}</div>`
const pair=(a,b)=>`<div class="pair">${a}${b}</div>`
const uid=()=>Date.now().toString(36)+Math.random().toString(36).slice(2,8)
const z=n=>String(n).padStart(2,'0'),day=(n=0)=>{let d=new Date();d.setDate(d.getDate()+n);return d.getFullYear()+'-'+z(d.getMonth()+1)+'-'+z(d.getDate())}
function readable(d){if(!d)return '时间自定';if(d===day())return '今天';if(d===day(1))return '明天';let [y,m,n]=d.split('-');return (y!==day().slice(0,4)?y+'年':'')+Number(m)+'月'+Number(n)+'日'}
function stamp(ms){let d=new Date(ms);return (d.getMonth()+1)+'月'+d.getDate()+'日 '+z(d.getHours())+':'+z(d.getMinutes())}
function action(name,first='',proof='',date=day(),time='',mins=15){return {id:uid(),name,first,proof,date,time,mins,started:null,elapsed:0}}
function seed(){
 const [title,standard]=examples[0],p=plans.job[0]
 return {id:uid(),title,standard,why:'找一份能发挥经验，也有成长机会的工作。',demo:true,route:p.name,steps:p.items.map((name,i)=>({name,done:i===0})),at:1,rev:1,status:'active',act:action('投递一份软件测试简历','打开收藏夹，选一个符合要求的岗位。','在投递记录中看到一条已发送的申请。',day(),'09:30',15),events:[{id:uid(),kind:'已完成阶段',what:'筛选匹配的岗位',note:'已收藏 3 个符合要求的测试岗位。',at:Date.now()-86400000,rev:1}],experiments:[]}
}
let db,local=true
try{if(!embedded)db=JSON.parse(localStorage.getItem(key))}catch{local=false}
if(!db?.goals?.length){const g=seed();db={goals:[g],id:g.id,feedback:[],use:true}}
let tab='today',subtab='map',terms='',which='全部',pending={},reviewBase=null,swapAfter='',toastTimer
const goal=()=>db.goals.find(g=>g.id===db.id)||db.goals[0]
const isClosed=g=>['done','closed'].includes(g.status)
const counts=g=>g.steps.filter(s=>s.done).length
const label=g=>({active:g.act.started?'行动中':'进行中',wait:'等待反馈',blocked:'遇到阻碍',paused:'已暂停',next:'待安排',done:'已达成',closed:'已结束'})[g.status]
function store(){
 if(embedded){if(booted){db.schema=1;postHost({cmd:'save',seq:++saveSeq,doc:db});persistence()}return}
 try{localStorage.setItem(key,JSON.stringify(db));local=true}catch{local=false}}
function log(kind,what,note='',extra={}){let g=goal(),ev={id:uid(),kind,what,note,at:Date.now(),rev:g.rev,act:g.act.id,stage:g.steps[g.at]?.name,objectId:fulfillment(g).objectId,...extra};g.events.unshift(ev);return ev}
function notify(t){clearTimeout(toastTimer);$('#toast').textContent=t;$('#toast').className='show';toastTimer=setTimeout(()=>$('#toast').className='',2900)}
function fail(t,ok=false){const e=$('#error');if(!e){notify(t);return}e.style.color=ok?'#166659':'';e.innerText=t;e.scrollIntoView({block:'nearest'})}
function close(){sheetVersion++;pending={};D.close();D.innerHTML='';if(booted&&tab==='today'&&!db.welcome)setTimeout(()=>{if(!D.open&&tab==='today')guideTick(goal())},0)}
function finish(t='',to=tab){close();tab=to;store();draw();if(t)notify(local?t:'未能保存到浏览器，请在关闭前复制记录。')}
function show(title,body,ok='',cmd='',cancel='取消',back='close'){
 sheetVersion++;D.innerHTML=`<div class="line sheetHead"><h2 id="sheet-title">${esc(title)}</h2><button class="ico" data-go="close" type="button" aria-label="关闭窗口">${icon('close',23)}</button></div><div class="sheetBody">${body}<p id="error" class="error" role="alert"></p></div>${ok?`<div class="sheetFoot">${btn(cancel,back)}${btn(ok,cmd,'primary')}</div>`:''}`
 if(!D.open)D.showModal()
 D.scrollTop=0;D.querySelector('.ico').focus({preventScroll:true})
}
function goTo(t){if(D.open)close();tab=t;draw();window.scrollTo(0,0)}
function elapsed(a){let s=a.elapsed||0;if(a.started)s+=Date.now()-a.started;return Math.max(0,Math.floor(s/1000))}
function formatTimer(a){let n=elapsed(a);return (n>=3600?z(Math.floor(n/3600))+':':'')+z(Math.floor(n/60)%60)+':'+z(n%60)}
function stopClock(a){a.elapsed=elapsed(a)*1000;a.started=null}
setInterval(()=>document.querySelectorAll('.timecode').forEach(el=>el.textContent=formatTimer(goal().act)),1000)
const tabs=[['today','今日行动','today'],['goals','我的目标','target'],['log','复盘成长','log'],['tools','行动地图','route']]
function switcher(g){return `<button class="goalSwitch" type="button" data-go="switch" aria-label="切换目标，${esc(g.title)}">${icon('flag',17)}<span>${esc(g.title)}</span>${g.demo?'<small>示例</small>':''}${icon('down',15)}</button>`}
function draw(){
 if(booted&&embedded)guideCleanup()
 if(db.welcome){
  $('#bar').innerHTML='<div class="top-inner"><strong>知行</strong></div>'
  app.innerHTML=welcomePage()
  $('#bottom').innerHTML=''
  return
 }
 let g=goal(),dt=new Date(),dy=(dt.getMonth()+1)+'月'+dt.getDate()+'日　星期'+'日一二三四五六'[dt.getDay()]
 $('#bar').innerHTML=`<div class="top-inner"><button class="brand" data-go="tab:today"><img src="mark.svg" alt="">知行</button><nav class="links">${tabs.map(([k,t,n])=>`<button class="${k===tab?'on':''}" data-go="tab:${k}" ${k===tab?'aria-current="page"':''}>${icon(n,20)}${k==='tools'&&originals.length?'功能地图':t}</button>`).join('')}</nav><div class="row ad"><button class="feedback" data-go="feedback">${icon('msg',18)}使用反馈</button><button class="avatar" data-go="settings" title="知行设置" aria-label="知行设置"></button></div></div>`
 app.innerHTML=`<div class="line topTitle"><div class="row"><h1>${tabs.find(t=>t[0]===tab)[1]}</h1>${tab==='today'?`<span class="date">${dy}</span>`:''}</div>${['today','goals'].includes(tab)?btn('新建目标','new',tab==='today'?'':'primary','plus'):switcher(g)}</div>`+(tab==='today'?(isPersonalDay(g)?todayPage(g):origPanel(g)+home(g)+launchers(g)+extraSupport(g)):tab==='goals'?btn('从原有目标带入','importGoals','soft')+myGoals():tab==='log'?historyPage(g):tools(g))
 $('#bottom').innerHTML=`<span class="label">${icon('shield',16)}<button id="persistence" class="text" data-go="persist">本机记录</button></span><button data-go="${originals.length?'origAll':'index'}">${icon('layers',16)}${originals.length?'查找原模块功能':'原有 63 个入口的去向'}</button>`
 if(typeof workRestore==='function'&&tab==='today')workRestore(g)
 persistence();if(tab==='tools'&&subtab==='index')filterList();if(tab==='today')guideTick(g)
}
function home(g){
 let a=g.act,s=g.status,x=g.experiments?.find(e=>!e.feedback&&e.appliedTo===g.act.id),title=a.name,first=a.first,timer=a.started,buttons=btn(timer?`<span class="timecode">${formatTimer(a)}</span>`:'开始行动',timer?'live':'start','primary','play')+btn('我卡住了','block','','help')+btn('记录结果','result','text','pen')
 let meta=`<span class="label">${icon('clock',17)}${readable(a.date)} ${esc(a.time)}</span><span class="label">${icon('watch',17)}预计 ${a.mins} 分钟</span><button class="ico" data-go="editAct" aria-label="编辑行动" title="编辑行动">${icon('pen',17)}</button>`
 if(s==='wait'){title='等待反馈 · '+a.name;first='上次进展已保留。约好跟进前，可以先做别的事。';buttons=btn('记录新消息','result','primary','pen')+btn('调整跟进','follow','','clock')+btn('先做别的','another','text')}
 if(s==='blocked'){title='这一步卡住了';first=g.block||a.name;buttons=btn('看看解决办法','block','primary','compass')+btn('复盘调整','review','','log')+btn('再试一次','retry','text')}
 if(s==='next'){title='下一步由你决定';first='已记录「'+a.name+'」的结果。';buttons=btn('安排下一步','nextAct','primary','plus')+btn('回顾这次行动','review','','log')+btn('核对目标','complete','text');meta=small('等待你安排')}
 if(s==='paused'||isClosed(g)){title=s==='paused'?'目标已暂停':s==='done'?'达成了，留住这段经验':'这个目标已结束';first=s==='done'?g.outcome:'上次进展和尝试均已保留。';meta=small(label(g),s==='done'?'green':'gray');buttons=btn('查看历程','tab:log','primary','log')+btn(s==='paused'?'继续目标':'重新打开','resume','','play')+btn('新建目标','new','text')}
 const h=activeHelp(g)
 return `${h?helpHero(g,h):slotHero(g)||statusHero(g)||`<section class="hero">${switcher(g)}<h1>${esc(title)}</h1><div class="meta">${meta}</div>${first?`<div class="hin">${s==='active'?'先做这一步　':''}${esc(first)}</div>`:''}<div class="ctas">${buttons}</div></section>
 `}
 ${stageBar(g)}<div id="guidePanel">${guidePanel(g)}</div>${actionDesk(g)}${contextualNext(g)}${todayAssist(g)}${remainingLine(g)}${followPanel(g)}
 ${x&&!isClosed(g)&&!h?`<div class="line gap hint wrap"><div><strong>这次要验证的改变</strong>${esc(x.change)}</div>${btn('记录效果','effect:'+x.id,'min')}</div>`:''}
 <div class="columns"><section class="panel"><div class="line panelTop"><h2>目标路线</h2>${link('查看完整计划','detail')}</div>
 <div class="line"><div class="goal-name">${esc(g.title)}</div><div class="progress"><b>${counts(g)}</b> / ${g.steps.length} 阶段</div></div>${progress(g)}${road(g,true)}</section>
 <section class="panel helpers">${assistantPanel(g)}</section></div>`
}
function progress(g){return `<div class="track"><span style="width:${100*counts(g)/g.steps.length}%"></span></div>`}
function road(g,brief=false){
 let offset=brief?Math.max(0,Math.min(g.steps.length-4,g.at-1)):0
 let rows=g.steps.slice(offset,brief?offset+4:undefined).map((s,j)=>{let i=j+offset,now=g.at===i&&!isClosed(g)&&!s.done
 return `<button class="stop ${s.done?'done':now?'current':''}" data-go="stage:${i}"><span class="dot">${s.done?icon('check',14):''}</span><span>${esc(s.name)}</span><small>${s.done?'已完成':now?'当前阶段':'待进行'}</small></button>`}).join('')
 return `<div class="road">${rows}</div>${brief&&g.steps.length>4?link('展开全部 '+g.steps.length+' 个阶段','detail'):''}`
}
function myGoals(){return `<div class="grid goals">${db.goals.map(g=>`<section class="panel ${g.id===db.id?'activeCard':''}"><div class="line"><div class="row wrap">${small(label(g),g.status==='done'?'green':g.status==='blocked'?'gold':'')}${g.demo?small('示例','gray'):''}${g.id===db.id?small('当前目标','gray'):''}</div><button class="ico" data-go="manage:${g.id}" aria-label="管理目标">${icon('settings',20)}</button></div><h2>${esc(g.title)}</h2><p class="muted">${esc(g.standard)}</p><div class="line gap"><span class="sm">${esc(g.route)}</span><span class="progress">${counts(g)} / ${g.steps.length} 阶段</span></div>${progress(g)}<div class="ctas">${btn(isClosed(g)?'查看历程':'回到行动','pick:'+g.id,'primary') }${btn('完整计划','open:'+g.id)}${btn('编辑目标','modify:'+g.id,'text')}</div></section>`).join('')}</div>`}
function historyPage(g){
 let events=g.events,attempts=events.filter(e=>e.result),s=g.status
 return `<div class="columns"><section class="panel"><div class="line panelTop"><h2>行动历程</h2>${btn('写复盘','review','soft min','pen')}</div><div class="slim">${events.map(e=>`<article class="record"><div class="line">${small(e.kind,e.kind.includes('受阻')?'gold':e.result?'green':'')}<small>${stamp(e.at)}</small></div><h3 class="slim">${esc(e.what)}</h3>${e.note?`<p>${esc(e.note)}</p>`:''}<div class="line slim"><small>计划 v${e.rev} · ${esc(e.stage||'目标')}</small>${e.result?link('复盘这一次','review:'+e.id):''}</div>${e.transfer&&typeof workGet==='function'&&workReady(g)&&workGet(e.transfer.id)?link('查看与转交','workView:'+e.transfer.id):''}${talControls(g,e)}</article>`).join('')||'<p>还没有记录，可以先从一件小事开始。</p>'}</div></section>
 <div>${!isClosed(g)?g.events.filter(e=>e.learning&&!e.savedLesson).slice(0,2).map(e=>`<div class="panel"><p>${esc(e.learning.evidence)}</p>${offerExperience(e)}</div>`).join(''):''}${summaryHelp(g)}<section class="panel"><h2>现实进展</h2><div class="stats">${[[attempts.filter(e=>e.did).length,'实际尝试'],[counts(g),'达成阶段'],[g.experiments.length,'改变实验']].map(([n,t])=>`<div class="stat"><b>${n}</b><small>${t}</small></div>`).join('')}</div><p class="muted">按本人记录的实际尝试统计。点击开始和未启动的记录不计入。</p><div class="ctas">${btn('回到行动','tab:today','soft') }${btn('导出历程','export')}</div></section><section class="panel"><h2>我的改变实验</h2>${g.experiments.map(e=>`<div class="quest"><h3>${esc(e.change)}</h3><p class="muted slim">${esc(e.test)}</p>${e.feedback?`<p class="slim">实际效果 · ${esc(e.feedback)}</p>`:btn('记录效果','effect:'+e.id,'soft min slim')}</div>`).join('')||'<p class="muted slim">复盘时选择一件想改变的事。下次做完，再来看看它是否有用。</p>'}</section></div></div>`
}

const utility=[
 ['意志之镜','看见想做与不想做的两面','mirror','compass','purple'],['路线比较','把资源、代价和第一步摆在一起','plan','route',''],['核实条件','分清可计算的事实与价值判断','facts','search','sea'],
 ['启动一小步','把难以下手的动作缩小','starter','play','orange'],['预演障碍','给困难配一个“如果……就……”','ifthen','plan','purple'],['信念工坊','用事实检验自己的想法','belief','heart','pink'],
 ['休息与恢复','先照顾此刻的状态','restore','leaf','sea'],['沟通练习','核实信息或表达自己的边界','talk','msg',''],['失败与复盘','回看事实，试着改变一件事','review','sprout','sea'],
 ['自我证据','区分观察、推测和未知','evidence','shield',''],['个人注解','留下一段自己选择的经历','journal','note','orange'],['借助 AI 思考','调用已配置的模型，比较不同方案','ask','star','purple']]
function tools(g){
 return (originals.length?origPanel(g):'')+`<div class="tools"><div class="tiles">${[['map','主线与分支'],['index','63 个入口'],['kb','知识参考'],['all','更多练习']].map(([k,n])=>chip(n,'list:'+k,subtab===k)).join('')}</div><div class="gap"></div>`+
 (subtab==='map'?mapPage(g):subtab==='all'?`<div class="grid">${utility.map(t=>item(...t,'tile',' ')).join('')}</div><p class="muted gap">所有工具都关联当前目标。选择哪些方法、是否改变计划，由你决定。</p>`:
 subtab==='kb'?`<section class="panel"><div class="line wrap"><h2>可选的知识参考</h2>${btn(db.use?'关闭参考':'开启参考','toggle','min')}</div><p class="muted slim">以下为方法转述，不是原文。只在你主动选择时带入目标。</p></section><div class="grid gap">${db.use?methods.map((m,i)=>item(m[0],m[1]+' · '+m[2],'method:'+i,'log','orange','tile')).join(''):hint('知识参考已关闭。你仍然可以手动创建目标、记录行动和复盘。')}</div>`:
 `<section class="panel"><h2>原来的功能现在用在哪里？</h2><p class="muted slim">每个入口列出适用条件。选择一项具体操作，查看对当前行动的影响。原生读写需本人选择。点选专项时会带入当前行动，确认后可以把结果交给下一项。</p>
 <div class="gap"><input class="inp" type="search" aria-label="搜索旧模块" id="search" placeholder="搜索模块，如「意志」「复盘」" value="${esc(terms)}"></div>
 <div class="tiles slim">${['全部','左侧菜单','发现之旅'].map((t,i)=>chip(t+' '+[63,41,22][i],'source:'+i,which===t)).join('')}</div><div id="matches" class="gap"></div></section>`)+'</div>'
}
function filterList(){
 let html=modules.map(([n,src,cmd,num],i)=>{
 let r=inventory[i],target=r.type+' · '+short(r.when,32)
 if((which!=='全部'&&src!==which)||!(n+target+r.name+r.out+r.skip+(typeof workTitles==='undefined'?'':workTitles[i+1])).toLowerCase().includes(terms.toLowerCase()))return ''
 return item(n,src+' '+num+'　·　'+target,'module:'+i,'layers',src==='左侧菜单'?'':'sea')}).join('')
 $('#matches').innerHTML=html||'<p class="muted">没有匹配的入口，试试更短的关键词。</p>'
}
function createGoal(edit=false){
 const g=goal(),d=edit?g:pending
 show(edit?'编辑目标':'你想实现什么？',`${edit?'':`<p class="muted">先写一句话，或选一个可修改的例子。</p><div class="tiles slim">${['找测试工作','自学软件测试','自考会计','学做报表'].map((x,i)=>chip(x,'prefill:'+i)).join('')}</div>`}
 ${field('gt','我的目标',d.title,'例如，独立完成一份测试报告')}
 ${!edit&&embedded?'<div class="planNow">'+btn('根据目标比较路线','askNew','soft min','bulb')+'<small>可先补充下方情况。发送前会请你确认。</small></div>':''}
 ${field('gs','达成需要哪些事实？每行一个必要标准',d.standard,'例如，我能独立复现一个问题，并交付报告。','area')}
 ${field('gw','为什么想做，或有什么限制？（可选）',d.why,'例如，每晚能投入半小时')}
 ${edit?'':field('newBound','选路线时要优先核实的条件（选填）',d.policy?.rule||'','如，通勤单程不能超过 30 分钟')}
 <p class="muted gap">${edit?'修改后保留以前的行动记录。':'只写目标也可以。下一步可以比较路线，或完全自己定。'}</p>`,edit?'保存目标':'选择路线',edit?'updateGoal':'choose')
}
function routeList(mode,policy,routeBridge){
 const a=mode==='new'?pending:goal()
 if(mode!=='new')pending={title:a.title,standard:a.standard,why:a.why}
 pending.mode=mode;pending.ai=false;delete pending.entryChoice;delete pending.manualChoice
 pending.policy=policy===undefined?(a.policy||null):policy
 pending.routeBridge=routeBridge
 pending.routes=frameChoices(a,pending.policy)
 show('为自己选一条路',`<div class="row wrap">${small(pending.policy?'根据你的取舍':'候选计划','gray')}<small>本地路线 · 可修改</small></div><h3 class="gap">${esc(a.title)}</h3>${currentLimit(pending)}${pending.policy?.cost?`<p class="slim">暂缓想保护的事 · ${esc(pending.policy.cost)}</p>`:""}<p class="muted slim">${a.why?'我的考虑 · '+esc(a.why):'点开一条路线，再按自己的情况调整。'}</p><div class="gap"></div>
 ${mode==='new'&&embedded?'<div class="guideStart">'+btn('请 AI 比较做法，拟定计划','newAI','primary','bulb')+link('查看功能关系图','net','layers')+'</div><h3>或先选一条本地路线</h3>':''}
 ${pending.routes.map((p,i)=>`<button class="tile choice" data-go="route:${i}"><div class="line"><strong>${esc(p.name)}</strong>${a.route===p.name?small('当前'):'<span class="text">查看计划</span>'}</div><p>${esc(p.why)}</p><p><b>代价　</b>${esc(p.cost)}</p><p><b>先做　</b>${esc(p.first)}</p></button>`).join('')}
 <div class="ctas">${mode==='new'&&!embedded?btn('请 AI 制定详细计划','newAI','soft','bulb'):''}${btn('自己写路线','route:custom','soft','pen') }${mode==='new'?link('返回修改目标','backNew'):link('请 AI 制定详细计划','ask')}</div>`)
}
function actFields(a,full=true){
 return `${field('an','下一次要做的事',a.name,'写一个具体动作，如打开岗位页')}
 ${full?field('af','第一步（可选）',a.first,'很难开始时，先做哪件小事？')+field('ap','做到哪一步算完成？（可选）',a.proof,'可观察的结果'):''}
 ${full&&a.fallback?field('afallback','如果遇阻，备用做法（可删改）',a.fallback,'','area'):''}
 ${full?field('req','必须先满足的条件（选填）',a.need||'','例如，已收到对方确认的面试时间') :''}
 ${pair(field('ad','计划日期',a.date||day(),'','date'),field('at','开始时间（可选）',a.time,'','time'))}
 ${field('am','预计用时（分钟）',a.mins||15,'','number','min="1" max="1440"')}
 <label class="label gap"><input type="checkbox" id="fixed" ${a.fixed?'checked':''}> 固定预约，错过须先核实</label><div id="conflict"></div>`
}
function readAct(){
 if(!v('an')){fail('请写下要做的具体动作。');return null}
 let mins=+v('am');if(!Number.isInteger(mins)||mins<1||mins>1440){fail('预计用时请填入 1 到 1440 之间的整数。');return null}
 const a={...action(v('an'),v('af'),v('ap'),v('ad'),v('at'),mins),need:v('req'),fixed:!!$('#fixed')?.checked}
 if(v('afallback'))a.fallback=v('afallback')
 return confirmSlot(a)?a:null
}
function draftPlan(j){
 const g=goal(),edit=j==='edit',fresh=pending.mode==='new',p=edit?{name:g.route,items:g.steps.map(x=>x.name)}:j==='custom'?{name:'我的路线',items:[]}:pending.routes[+j]
 pending.routePick=j;pending.checkRule=edit?g.act.checkRule:(p.checkRule||(pending.ai&&pending.policy?.mode==='verify'?pending.policy.rule:undefined))
 let act=edit?g.act:action(p.first||'',p.hint,p.proof,day(),'',p.mins||15)
 if(!edit){act.need=p.need||'';act.fallback=p.fallback||p.milestones?.[0]?.fallback||''}
 if(fresh&&pending.source?.action&&!pending.ai&&j!=='custom'&&!pending.policy){
    const r=pending.source;act.name=r.action;act.first=r.first||'';act.proof=r.proof||''
    p.items=[...new Set([r.action,...p.items])]
 }
 if(edit)pending.policy=g.policy
 show(edit?'调整计划':'确认计划和第一步',`${hint(esc(fresh?pending.title:g.title),fresh?'新目标':'沿用同一个目标')}
 ${currentLimit(pending)}${pending.policy?.criterion?hint(esc(pending.policy.criterion),'同时更新验收标准'):''}
 ${field('route','路线名称',p.name)}
 ${field('steps','阶段计划 · 每行一个，可增删',p.items.join('\n'),'例如，先核实条件\n再完成一次尝试','area','style="min-height:132px"') }
 <p class="muted slim">${fresh?'先从第一个阶段开始。':'切换路线后重新核实阶段，原记录保留。仅编辑原计划时可沿用已完成阶段。'}</p>
 ${edit?'<label><input id="inherit" type="checkbox" checked> 内容与对象未变，保留同名阶段进度</label>':''}
 ${startOption(p)}<div class="sep"></div><h3>当前行动</h3>${actFields(act)}
 ${fresh&&embedded?'<label class="guideOpt"><input type="checkbox" id="startGuide"><span>保存后开启 AI 全程引路<small>每次进展有变化时重新比较做法。发送前先看授权范围。</small></span></label>':''}
 <p class="muted gap">保存后可在今日行动开启本目标的系统提醒。</p>`,fresh?'确认计划':'确认新计划','adopt',edit?'取消':'重新选路',edit?'close':'reroute')
 if(!edit&&pending.ai)watchFirstStep(p)
}
function adopt(){
 const a=readAct();if(!a)return
 if(pending.checkRule)a.checkRule=pending.checkRule
 let steps=v('steps').split('\n').map(s=>s.trim()).filter(Boolean),name=v('route')||'我的路线'
 if(!steps.length)steps=[a.name]
 if(steps.length>30||new Set(steps).size!==steps.length)return fail('请使用不重复的阶段名，最多 30 个。')
 const fresh=pending.mode==='new'
 if(!fresh&&(isClosed(goal())||goal().status==='paused'))return fail('请先恢复当前目标，再调整路线。')
 if(fresh){
 let {title,why,standard}=pending,g={id:uid(),title,why,standard:standard||'待补充达成标准',rev:1,status:'active',steps:[],events:[],experiments:[]}
 if(pending.source){g.origin=pending.source.key;g.sourceVersion=pending.source.version}
 db.welcome=false;db.goals.unshift(g);db.id=g.id
 }
 let g=goal()
 if(!fresh&&g.hold?.key==='declined'&&g.act.name===a.name)return fail('原机会已经结束，请写下新的对象或行动。')
 if(!fresh){a.previous=g.act.id
 if(pending.routePick==='edit')carryAction(a,g.act,true,'editAct')
 keepFollow(g);stopClock(g.act);log('保留原计划',g.route,g.steps.map(s=>(s.done?'✓ ':'· ')+s.name).join('\n')+'\n原行动 · '+g.act.name);g.rev++}
 g.route=name
 const proposal=pending.ai?pending.routes?.[pending.routePick]:null
 bindStagePlan(g,proposal,steps,pending.routePick==='edit',!!$('#inherit')?.checked)
 const here=g.steps.findIndex(s=>!s.done);g.at=here<0?steps.length-1:here
 delete g.help;delete g.remaining;delete g.hold;g.act=a;g.status='active';g.policy=pending.policy||null;pendingPlan(g)
 if(fresh&&pending.source)sourceBound(g,pending.source)
 log(fresh?'选择路线':'调整路线',name,steps.join(' · ')+'\n先做 · '+a.name)
 const enable=fresh&&embedded&&$('#startGuide')?.checked
 delete g.entryOption
 if(proposal&&pending.entryChoice&&guideDescribe(pending.entryChoice)&&$('#keepFirst')?.checked&&
    proposal.items[0]===g.steps[g.at].name&&proposal.first===a.name&&
    (proposal.hint||'')===(a.first||'')&&(proposal.need||'')===(a.need||'')&&
    (proposal.proof||'')===(a.proof||'')&&(proposal.fallback||'')===(a.fallback||'')){
  g.entryOption={id:pending.entryChoice,manual:!!pending.manualChoice,act:g.act.id,name:a.name,
    rev:g.rev,stage:g.steps[g.at].name,objectId:fulfillment(g).objectId}
 }
 pending={};finish(fresh?'目标已建立，行动由你开始':'已更新计划，原记录已保留','today')
 if(enable)guideEnable().catch(handleError)
}
function detail(){
 let g=goal()
 show('完整计划',`<div class="line"><span class="row">${small('计划 v'+g.rev)}${small(label(g),'gray')}</span>${link('编辑目标','edit','pen')}</div><h2 class="gap">${esc(g.title)}</h2>
 <div class="slim">${hint(esc(g.standard),'达成标准')}</div>
 ${currentLimit(g)}${g.why?`<p class="muted slim">我的理由和限制 · ${esc(g.why)}</p>`:''}
 <div class="line gap"><h3>${esc(g.route)}</h3>${link('换条路线','plan')}</div>${progress(g)}${road(g)}
 <div class="sep"></div><h3>${g.status==='next'||isClosed(g)?'上次行动':'当前行动'}</h3><p class="slim">${esc(g.act.name)}</p><p class="muted">${esc(readable(g.act.date))} ${esc(g.act.time)} · 预计 ${g.act.mins} 分钟</p>
 ${g.act.proof?`<p class="muted slim">完成依据 · ${esc(g.act.proof)}</p>`:''}
 ${origPanel(g)}<div class="ctas">${isClosed(g)?btn('重新打开','resume','primary'):btn('调整计划','changePlan','soft')+btn('核对目标','complete','primary')}${!isClosed(g)?link('核验方式与对象','flow:settings'):''}${link('管理目标','manage:'+g.id)}</div>`)
}
function stage(i){
 let g=goal(),s=g.steps[i],example=suggestions.get(s.name)
 show('阶段详情',`${small(s.done?'已完成':g.at===i?'当前阶段':'待进行')}<h2 class="gap">${esc(s.name)}</h2>${stageIntent(s)}<p class="muted slim">阶段完成需要本人确认。即使全部勾选，目标也要另行核对。</p>${example&&!s.done?'<div class="gap">'+hint(esc(example[1])+'<br>完成依据 · '+esc(example[2]),'可选行动 · '+example[0])+'</div>':''}${g.events.filter(e=>e.stage===s.name).slice(0,2).map(e=>`<div class="hint gap">${esc(e.kind)} · ${esc(e.what)}</div>`).join('')}
 ${g.at===i?origPanel(g):''}<div class="ctas">${!isClosed(g)?btn(s.done?'重新打开阶段':'确认阶段完成','mark:'+i,'primary')+(!s.done?btn('为此安排动作','forstage:'+i):''):''}${link('查看计划','detail')}</div>`)
}
function mark(i){
 let g=goal(),s=g.steps[i];if(!s.done&&g.at===i)keepFollow(g);s.done=!s.done;log(s.done?'已完成阶段':'重新打开阶段',s.name,'本人确认',{stage:s.name})
 if(!s.done||i!==g.at){store();draw();detail();return}
 let idx=g.steps.findIndex(x=>!x.done);delete g.help;delete g.remaining;stopClock(g.act);g.status='next';store();draw()
 if(idx===-1){complete();return}
 g.at=idx;pending={};store();draw();nextAct('nextAct',g.steps[idx].name)
}
function nextAct(cmd='editAct',name='',why=''){
 let g=goal(),old=g.act,custom=cmd!=='editAct',a=custom?action(name||old.name,cmd==='retry'?old.first:'',cmd==='retry'?old.proof:'',day(),'',old.mins):old
 const example=!pending.changeBridge&&!pending.experimentId&&cmd==='nextAct'&&name===g.steps[pending.stage??g.at].name&&suggestions.get(name)
 const s=g.steps[pending.stage??g.at]
 const planned=cmd==='nextAct'&&!pending.changeBridge&&!pending.experimentId&&!pending.fallbackFrom&&name===s.name&&
   (pending.stage!=null?s.plan:planAvailable(g))
 if(planned){
  a=action(planned.action,planned.first,planned.proof,day(),'',old.mins||15)
  a.need=planned.need;a.fallback=planned.fallback
  why='已带入这个阶段的计划，请核对实际条件和时间。'
 }else if(example){a=action(...example);why=why||'这是该阶段的一种做法，可以修改或换成自己的动作。'}
 if(cmd==='follow')a={...old}
 if(cmd==='retry'){a.fallback=old.fallback;a.need=old.need;a.fixed=old.fixed;a.time=old.time}
 if(name===old.name&&(pending.changeBridge||pending.experimentId)){a.need=old.need;a.fixed=old.fixed;a.time=old.time;if(old.date>=day())a.date=old.date}
 pending.actionMode=cmd
 show(custom?'安排下一次行动':'编辑行动',`${hint(esc(g.steps[pending.stage??g.at].name),'所属阶段')}${why?`<p class="muted slim">${esc(why)}</p>`:''}${actFields(a)}<p class="muted gap">已开启提醒的目标将按新时间安排系统通知。</p>`,'保存行动','saveAction')
}
function keepFollow(g){
 if(g.status!=='wait')return
 g.follows??=[]
 if(!g.follows.some(f=>f.id===g.act.id))g.follows.push({...g.act,stage:g.steps[g.at].name})
}
function followPanel(g){
 if(isClosed(g)||!g.follows?.length)return ''
 return g.follows.map(f=>'<div class="line gap hint wrap"><div><strong>待跟进 · '+esc(readable(f.date)+' '+f.time)+'</strong>'+esc(f.name)+'</div>'+btn('记录消息','news:'+f.id,'min')+'</div>').join('')
}
function saveAct(){
 const a=readAct();if(!a)return
 if(pending.checkRule)a.checkRule=pending.checkRule
 const g=goal(),edit=pending.actionMode==='editAct',old=g.act
 const prior=latestPublicResult(g),oldStage=g.steps[g.at]?.name
 const sameAttemptStage=pending.stage==null||pending.stage===g.at
 const linkOld=!edit&&sameAttemptStage&&!['follow','another'].includes(pending.actionMode)&&g.status!=='wait'&&
   (!prior||prior.stage===oldStage)
 if((pending.actionMode==='follow'||(edit&&g.status==='wait'))&&!a.date)return fail('请保留跟进日期。')
 if((pending.different||pending.checkRule&&disposition(g)==='reject')&&a.name===old.name)return fail('请安排一个新的对象或动作。')
 if(pending.clearWindow&&(!a.date||!a.time))return fail('请填写已核实的日期和时段。')
 if(pending.clearWindow&&a.date+'T'+a.time<day()+'T'+new Date().toTimeString().slice(0,5))return fail('这个时间已经过去了，请确认新的安排。')
 if(pending.clearWindow){delete g.remaining;delete g.help}
 if(!edit||pending.clearWindow)delete g.hold
 if(edit&&g.slot?.act===old.id&&(a.date!==old.date||a.time!==old.time||a.name!==old.name)){
    delete g.slot;delete old.travel;delete old.cue
 }
 if(edit){if(a.need===old.need&&a.name===old.name)a.checked=old.checked;a.id=old.id;a.elapsed=old.elapsed;a.started=old.started;if(activeHelp(g))g.help.parent=a.name}
 if(!edit&&pending.actionMode!=='follow')keepFollow(g)
 if(pending.stage!=null)g.at=pending.stage
 if(!edit)stopClock(old)
 if(!edit){delete g.help;delete g.remaining}
 g.act=a;if(!(edit&&g.status==='wait'))g.status='active'
 if(pending.stage!=null&&g.steps[g.at].done)g.steps[g.at].done=false
 if(pending.actionMode==='follow')g.status='wait'
 let exp=g.experiments.find(e=>e.id===pending.experimentId)
 if(exp){
   exp.appliedTo=a.id
   exp.change=a.first||exp.change
   recordBridge(g,{label:'将复盘带入下一次行动',kind:'experiment',act:exp.act,ids:[42,35]},exp.change+'。验证 · '+exp.test,exp.id)
 }
 if(edit&&a.name===old.name&&a.first===old.first){
  a.ifThen=old.ifThen
  if(old.date===a.date&&old.time===a.time){a.cue=old.cue;a.travel=old.travel}
 }
 if((edit||['follow','retry'].includes(pending.actionMode)||a.name===old.name&&(pending.changeBridge||pending.experimentId))&&old.checkRule)a.checkRule=old.checkRule
 if(edit&&(a.name!==old.name||a.first!==old.first||a.need!==old.need||a.proof!==old.proof))delete g.entryOption
 if(edit&&(a.name!==old.name||a.first!==old.first)){
  for(const trial of g.experiments)if(trial.appliedTo===old.id&&!trial.feedback)delete trial.appliedTo
 }
 carryAction(a,old,edit,pending.actionMode)
 if(edit&&a.name===old.name&&a.first===old.first){
  if(old.previous)a.previous=old.previous
  if(old.trialSource&&a.proof===old.proof)a.trialSource=old.trialSource
  if(old.afterResult)a.afterResult=old.afterResult
 }else if(linkOld)a.previous=old.id
 else delete a.previous
 if(!edit&&prior&&pending.actionMode!=='another'&&sameAttemptStage)a.afterResult=prior.id
 bindChange(g,a)
 log(edit?'修改行动':'安排下一步',a.name,[readable(a.date),a.time,a.proof].filter(Boolean).join(' · '))
 pending={};finish('已保存行动','today')
}

function start(){
 const g=goal(),a=g.act
 if(!a.started){a.started=Date.now();store();draw()}
 live()
}
function live(){
 let a=goal().act
 show('专注这一步',`<h2>${esc(a.name)}</h2><div class="timer timecode">${formatTimer(a)}</div><p class="muted stat">${a.started?'正在计时':'已暂停'} · 预计 ${a.mins} 分钟</p>
 <div class="gap">${hint(esc(a.first||'先做一个现在能完成的小动作。'),'第一步')}</div>${a.proof?`<p class="gap">完成依据 · ${esc(a.proof)}</p>`:''}
 <p class="muted gap">可以离开页面去做事。回来时记录真的发生了什么，计时不会自动算作完成。</p>
 <div class="ctas">${btn(a.started?'暂停计时':'继续计时','clock','',a.started?'pause':'play') }${btn('我卡住了','block','soft','help')}</div>`,'记录结果','result','收起')
}
const outcomes=[['做完了','记录这次行动的产出'],['做了一部分','保留进展，接着做'],['等待回应','我的部分已做，结果取决于外界'],['遇到阻碍','已经尝试，结果未如预期'],['还没开始','如实记录，重新安排']]
function result(){
 let g=goal(),waiting=g.status==='wait'
 if(g.status==='next')return show('这次结果已经保存',hint(esc(g.act.name),'上次行动')+'<p class="gap muted">请为下一次尝试安排动作，或回看上次的结果。</p>','安排下一步','nextAct','回看记录','tab:log')
 show(waiting?'收到什么新消息？':'现实中发生了什么？',`<p class="muted">${esc(g.act.name)}</p>${g.act.proof?`<p class="muted slim">完成依据 · ${esc(g.act.proof)}</p>`:''}
 <div class="tiles gap" id="outcomes">${outcomes.map(([t],i)=>chip(waiting?['已收到答复','有部分进展','仍在等待','收到不利结果','尚未跟进'][i]:t,'out:'+i)).join('')}</div>
 <div id="opt" class="muted slim">选择最接近的情况。</div>
 ${nextGate(g)}${checkResultBox(g)}${cueQuestions(g.act)}
 ${field('obs','实际发生的事（可选）','','例如，已经发出申请，还没有回信。','area')}
 <div class="hid" id="followFields">${field('followName','下次准备怎样跟进？',waiting?g.act.name:'核实「'+g.act.name.slice(0,50)+'」的结果') }${pair(field('fd','回看日期',day(1),'','date'),field('ft','时间','15:00','','time'))}</div>
 <label class="label gap hid" id="confirmstage"><input type="checkbox" id="also">这次也完成了当前阶段「${esc(g.steps[g.at].name)}」</label>`,'保存结果','saveResult')
}
function saveResult(){
 let k=Number($('#outcomes .on')?.dataset.go.split(':')[1]);if(!Number.isInteger(k))return fail('先选择实际发生的情况。')
 let g=goal(),a=g.act,wait=g.status==='wait',stage=g.steps[g.at]
 if(a.checkRule&&k===0&&!v('conditionState'))return fail('请区分核实结果。没有确切消息可选还不能确认。')
 if(k===2&&(!v('fd')||!v('followName')))return fail('请填写回看日期和跟进动作。')
 stopClock(a)
 let what=$('#outcomes .on').textContent
 let note=v('obs'),did=k!==4&&!wait
 let t=k===2?'下次跟进 · '+v('fd')+' '+v('ft')+' '+v('followName'):''
 let e=log(what,a.name,[note,t].filter(Boolean).join('\n'),{result:true,actionName:a.name,...(a.trialSource&&did&&k!==2?{trialSource:a.trialSource}:{}),did,observed:note,expected:a.proof||a.name,duration:elapsed(a)})
 const ex=g.experiments.find(x=>!x.feedback&&x.appliedTo===a.id)
 if(ex&&k!==4&&k!==2&&!wait&&v('evalChange')&&!['没有采用','还说不清'].includes(v('evalChange'))){ex.feedback=[v('evalChange'),note].filter(Boolean).join(' · ');log('验证改变',ex.change,ex.feedback,{source:e.id,guided:true})}
 if(db.use&&ex?.tal&&ex.tal.original===a.first&&e.did&&k!==2&&note&&['有帮助','没有帮助','还说不清'].includes(v('evalChange'))){
   e.tal={...ex.tal,fact:note,effect:({'有帮助':'helped','没有帮助':'not_helped','还说不清':'unclear'})[v('evalChange')]}
 }
 reportCondition(g,a,e,k);reflectResult(g,a,e,k,ex);cueFeedback(g,a,e);fieldSnapshot(g,a,e)
 if(activeHelp(g)){log('直接记录原行动',a.name,'没有自动判断所选办法的效果。',{guided:true});delete g.help}
 delete g.remaining
 if(wait&&k===3)g.hold={key:'window',act:a.id}
 else if(k<3)delete g.hold
 if(k===0&&(!a.checkRule||a.decision==='met')&&$('#also').checked){stage.done=true;log('已完成阶段',stage.name,'本人确认');let i=g.steps.findIndex(s=>!s.done);if(i!==-1)g.at=i}
 if(k===2){g.status='wait';g.act=action(v('followName'),'确认对方是否有新消息，决定要不要联系。','记录答复或下一次查询时间。',v('fd'),v('ft'),5);g.act.afterResult=e.id;if(a.checkRule)g.act.checkRule=a.checkRule}
 else if(k>=3){g.status='blocked';g.block=note||a.name}
 else g.status='next'
 store();draw()
 if(disposition(g))return chooseCheckNext()
 const done=counts(g)===g.steps.length
 show('结果已记入目标',`${hint(esc(note||a.name),what)}
 <p class="muted gap">${k===2?'保留之前的进展。下次回看时间为 '+esc(vTemp(g.act))+'。可在今日行动开启提醒。':k>=3?'一次结果只说明这次的情况。可以先休息，或看看哪里能调整。':done?'阶段已完成，请核对最初的达成标准。':'行动完成和目标达成分别确认。你可以继续、换路，或先停一下。'}</p>
 <div class="gap"></div>${outcomeNext(g)}${origPanel(g)}${workTrialOffer(g)}${resultGuideSlot(g,e)}
 ${addResultLinks(g,e)}${talControls(g,e)}${offerExperience(e)}
 ${k===3?item('先照顾状态','先恢复，稍后决定是否复盘','guide:rest','heart','sea','tile'):k===4?item('条件有变化','错过时段、精力不足、重新考虑意愿','timing','clock','sea','tile'):item('复盘这一次','选择一项改变，看看下次有没有用','review:'+e.id,'sprout','sea','tile')}
 ${k===4&&!wait?item('重新安排这一步','保留动作，调整时间','retry','today','','tile'):k===3&&!wait?item('处理具体困难','查看相关条件和解决办法','block','today','','tile'):''}
 ${k!==2&&!done?`<div class="ctas">${link('核对目标','complete')}${link('先停在这里','close')}</div>`:''}`)
 if(guideEligible(g))guideTick(g)
}
function vTemp(a){return a.date+' '+a.time}
function complete(){
 let g=goal()
 show('确认目标达成',`<h3>${esc(g.title)}</h3><div class="gap">${hint(esc(g.standard),'最新约定的标准')}</div>
 ${g.standard==='待补充达成标准'?`<div class="slim">${link('先补充达成标准','edit')}</div>`:''}
 ${fulfilFields(g)}
 ${disposition(g)||unmet(g)||g.hold||g.status==='wait'||awaitingReply(g)||g.act.checkRule&&g.act.decision!=='met'?hint('原来选择的条件还未通过。若有其他路径，请写清新的依据。','仍需核实','warn')+field('alternative','其他达成途径及确认经过','','例如，后来得到另一家单位的确认','area'):''}
 ${field('outcome','用一句话写下现实中的成果','','哪件事已经发生，能说明这个目标达成了？','area')}
 <label class="label gap"><input type="checkbox" id="reached">我已核对标准，确认达成。</label><p class="muted slim">已经跳过的阶段不会自动标为完成。</p>`,'确认达成','finishGoal','还没达成')
}
function exercise(key){
 if(key==='mirror'&&allowedToAct(goal()))return startPractice(51)
 if(key==='ifthen'&&allowedToAct(goal()))return startPractice(8)
 const [h,x,y,desc]=prompts[key],g=goal(),fast=key==='starter',rest=key==='restore'
 let example=key==='starter'?'例如，先打开收藏夹，只看一个岗位。':key==='ifthen'?'例如，我会把手机翻过去，先读第一行。':key==='talk'?'例如，方便确认一下明天的具体地址吗？':key==='evidence'?'例如，对方没回复，我可以明天再确认。':'用你自己的话来写。'
 show(h,`<p class="muted">关联目标 · ${esc(g.title)}</p><div class="slim">${hint(desc)}</div>
 ${field('p1',x,fast?g.act.name:'',rest?'累、担心、失望，都可以。':'一句话就可以。')}
 ${field('p2',y,'',example,'area')}
 ${fast||rest?`<div class="tiles slim">${(rest?['短暂休息，晚些再看','请信任的人陪我聊聊','今天先不做决定']:['打开要用的文件','拿出需要的材料','坐起来，双脚落地']).map(t=>chip(t,'fill:'+t)).join('')}</div>`:''}
 <div class="ctas">${btn('只记下来','saveEx:'+key,'soft') }${rest?btn('直接暂停','pause'):''}${key==='mirror'?btn('直接比较路线','plan'):''}</div>`,key==='mirror'?'记录并看路线':fast?'采用这个小动作':'记录并调整行动','applyEx:'+key)
}
function saveEx(k,apply){
 const x=v('p1'),y=v('p2'),g=goal()
 if(!x&&!y)return fail('至少写下一条自己的想法。')
 if(k==='ifthen'&&apply&&(!x||!y))return fail('请分别写下会遇到的障碍和准备采取的行动。')
 if(k==='starter'&&apply&&!y)return fail('选一个动作，或者自己写一个。')
 log('工具记录',prompts[k][0],[x,y].filter(Boolean).join('\n'));store();draw()
 if(!apply)return finish('已关联到当前目标')
 if(carryFromExercise(k,x,y))return
 if(k==='mirror'){routeList('switch');$('.sheetBody').insertAdjacentHTML('afterbegin',hint(esc([x,y].filter(Boolean).join(' / ')),'刚才对照的动机'));return}
 if(k==='starter'){if(g.status==='wait'){keepFollow(g);g.act=action(g.act.name)}stopClock(g.act);g.act.first=y;g.status='active';return finish('已更新第一步，完成后再记录结果','today')}
 pending={};nextAct('nextAct',g.act.name,[x,y].filter(Boolean).join(' · '))
 if(k!=='ifthen'){$('#af').value=g.act.first||'';$('#ap').value=g.act.proof||''}
 if(k==='ifthen'){$('#af').value='如果'+x+'，那么'+y;$('#ap').value=g.act.proof||''}
}
function review(id){
 const g=goal(),event=id?g.events.find(e=>e.id===id):g.events.find(e=>e.act===g.act.id&&(e.result||e.kind==='办法反馈'));reviewBase=event?.id||null
 show('复盘一次尝试',`${hint(esc(event?.what||g.act.name),event?'回看 · '+stamp(event.at)+' '+event.kind:'回看当前行动')}
 ${field('exp','我原本期待什么？',event?.expected||g.act.proof||g.act.name)}
 ${field('actual','现实中发生了什么？',event?.observed||'','写事实，原因不确定可以先不写。','area')}
 <label class="field"><span class="label">我认为影响来自</span><select id="factor"><option>暂不确定</option><option>内在状态</option><option>外部条件</option><option>内外都有</option><option>这次比较顺利</option></select></label>
 ${field('keep','值得保留的做法或发现（可选）','','例如，我给自己留的准备时间太短。')}
 ${field('chg','下次想改的一件事（可选）','','例如，前一晚把材料装好放在门边。')}
 ${field('test','怎样知道改变有用？（可选）','','例如，下次能否在八点前出门。')}
 <p class="muted gap">只记录事实也可以。填了改变之后，下一次行动会显示待验证的内容。</p>`,'保存复盘','saveReview')
}
function saveReview(){
 let g=goal(),x=v('actual'),change=v('chg')
 if(!x)return fail('请写下一件实际发生的事。')
 let ref=g.events.find(t=>t.id===reviewBase)
 const keyOfReview=JSON.stringify([reviewBase,v('exp'),x,v('factor'),v('keep'),change,v('test')])
 const existing=reviewBase&&g.events.find(event=>event.reviewKey===keyOfReview)
 if(existing){pending={};return finish('这次复盘已保存，无需重复记录','log')}
 let e=log('复盘',v('exp')||'回看这一次',[x,'影响来源 · '+v('factor'),v('keep'),'改变 · '+(change||'暂不调整'),v('test')].filter(Boolean).join('\n'),{reviewKey:keyOfReview,source:reviewBase,act:ref?.act||g.act.id,stage:ref?.stage||g.steps[g.at].name,observed:x})
 if(pending.reviewBridge&&sameStage(g,pending.reviewBridge)){const b=pending.reviewBridge;recordBridge(g,b,x+' → '+(change||'暂不调整'),e.id);delete pending.reviewBridge}
 if(change)g.experiments.unshift({id:e.id,act:e.act,change,test:v('test')||'核对下次行动的结果',feedback:''})
 store();draw()
 show('接下来，由你决定',`${hint(esc(change||x),change?'下一次要验证的改变':'已经记录的事实')}<div class="gap"></div>
 ${!change?item('看看可调整的条件','参考这一轮的事实，选择一个改变','guide:change','compass','purple','tile'):''}
 ${item('安排下一次行动',change||'保留方法，重新尝试','reviewAct:'+e.id,'today','','tile')}
 ${item('换一种方法','重新比较路线，原来的记录保留','plan','route','purple','tile')}
 ${item('先保存，不做决定','回到复盘成长','tab:log','log','sea','tile') }`)
}
function method(i){
 if(i===undefined||!db.use)return show('知识参考',db.use?`<p class="muted">以下是方法转述。可试用，也可以直接关闭。</p><div class="gap"></div>${methods.map((m,j)=>item(m[0],m[1]+' · '+m[2],'method:'+j,'log','orange','tile')).join('')}<div class="ctas">${link('关闭知识参考','toggle')}</div>`:`<p>你已选择关闭参考。现有的目标、行动和复盘可以照常使用。</p><div class="ctas">${btn('开启参考','toggle','soft')}</div>`)
 let [h,author,src,view,act,k]=methods[+i]
 show(h,`<p class="muted">${author} · ${src}</p><h3 class="gap">一个可参考的角度</h3><p class="slim">${view}</p><div class="gap">${hint(act,'把观点变成行动')}</div><p class="muted gap">这是方法转述，非原文或唯一答案。仅收藏不会改变计划。</p><div class="ctas">${btn('记到这个目标','saveMethod:'+i,'soft','bookmark')}</div>`,'试用这个方法',k,'先不用')
}

function settings(){
 show('知行设置',`${hint('目标与行动保存在应用本机数据库。只有主动确认时才向配置的模型发送问题。系统通知可能延迟，不代替闹钟。','知行 · 目标与行动')}
 <div class="gap"></div>${item('原有 63 个入口的去向','从旧名字找到对应的试用方法','index','layers','','tile')}
 ${item('知识参考 · '+(db.use?'已开启':'已关闭'),'点此'+(db.use?'关闭':'开启')+'可选的作者与方法','toggle','log','orange','tile')}
 ${item('我的使用反馈',db.feedback.length+' 条待复制的意见','feedback','msg','sea','tile')}
 ${item('导出所有记录','保存一份可阅读的文字副本','exportAll','note','purple','tile')}
 ${db.problems?.length?btn('清除独立问题记录','eraseProblems','text'):''}
 ${btn('重新体验求职示例','reset','text gap')}<p class="muted">只重置示例，不影响你新建的目标。</p>`)
}
function exportRecords(all){
 const fmt=(g)=>[g.title,'达成标准 · '+g.standard,g.why,'所选路线 · '+g.route,g.steps.map(s=>(s.done?'[已完成] ':'[ ] ')+s.name).join('\n'),'当前状态 · '+label(g),'当前行动 · '+g.act.name+' '+vTemp(g.act),g.act.first,g.act.proof,...(g.follows||[]).map(f=>'待跟进 · '+vTemp(f)+' '+f.name),...g.events.map(e=>stamp(e.at)+' '+e.kind+' '+e.what+'\n'+e.note)].join('\n')
 let t=(all?db.goals:[goal()]).map(fmt).join('\n\n')+(all?'\n\n使用反馈\n'+db.feedback.join('\n')+'\n独立问题\n'+(db.problems||[]).map(p=>[p.q,p.step,p.proof,p.result,p.fact].join(' · ')).join('\n'):'')
 show('导出文字副本',`<p class="muted">仅在本机生成，含个人记录，请妥善保管。</p><textarea class="gap" id="content" rows="10" readonly>${esc(t)}</textarea><div class="ctas">${btn('复制记录','copy:content','soft','copy') }</div>`)
}
async function copyText(id){
 let a=$('#'+id);a.focus();a.select();try{await navigator.clipboard.writeText(a.value);fail('已复制到剪贴板。',true)}catch{fail('内容已选中，请使用设备的复制命令。')}
}
function feedback(){
 show('使用反馈',`<p class="muted">正在体验 · ${tabs.find(t=>t[0]===tab)[1]}。想改的地方先记在这儿，复制到聊天里我才能看到。</p>
 <label class="field"><span class="label">哪个环节？</span><select id="fcat">${['目标与计划','选择路线','行动现场','受阻与恢复','复盘与改变','工具与知识','整体体验'].map(t=>'<option'+(t===({today:'行动现场',goals:'目标与计划',log:'复盘与改变',tools:'工具与知识'})[tab]?' selected':'')+'>'+t+'</option>').join('')}</select></label>
 ${field('fb','你希望这里怎么改？','','比如，早上没起身时，我只想看一个动作。','area')}
 ${db.feedback.length?`<div class="line gap"><h3>已存反馈 · ${db.feedback.length}</h3>${link('复制全部','copy:fblist','copy')}</div><textarea class="slim" rows="5" id="fblist" readonly>${esc(db.feedback.join('\n\n'))}</textarea>`:''}`,'保存到本机','saveFeedback')
}
function outside(){
 show('先解决实际条件',item('缺信息或工具','核实一个关键前提','facts','search','','tile')+item('需要别人配合','准备一句要确认的话','talk','msg','sea','tile')+item('时间不够','算一算最迟什么时候出发','calc','clock','orange','tile')+item('原路线走不通','比较其他办法和代价','plan','route','purple','tile'))
}
function calc(){
 show('倒算出发时间',`<p class="muted">按自己核实的时长计算，不含实时交通。</p>${field('arrival','到达时间','09:00','','time') }${pair(field('travel','单程分钟','45','','number'),field('buffer','另留分钟','15','','number'))}<div class="gap hint" id="calc"></div>`,'记下这个时间','saveCalc');recalc()
}
function recalc(){
 const min=+v('travel')+ +v('buffer'),el=$('#calc')
 if(!v('arrival')||!['travel','buffer'].every(id=>v(id)&&Number.isInteger(+v(id))&&+v(id)>=0)||min>=1440){el.innerText='请填写到达时间和非负整数，总时长须小于一天。';el.dataset.ok='';return}
 const [h,m]=v('arrival').split(':').map(Number),start=h*60+m-min,n=(start+1440)%1440
 el.innerText='最迟 '+(start<0?'前一天 ':'')+z(Math.floor(n/60))+':'+z(n%60)+' 出发。\n'+v('arrival')+' 到达，减去路程 '+v('travel')+' 分钟和预留 '+v('buffer')+' 分钟。';el.dataset.ok='yes'
}
function manage(g){
 show('管理目标',`<h3>${esc(g.title)}</h3><p class="muted slim">${label(g)} · ${g.events.length} 条记录</p><div class="gap"></div>
 ${item('编辑目标','调整目标、标准和限制','edit','pen','','tile')}
 ${g.status==='paused'||isClosed(g)?item('重新开始','延续原进度','resume','play','sea','tile'):item('暂停目标','保留记录，随时继续','pause','pause','orange','tile')}
 ${!isClosed(g)?item('主动结束','记录这次决定，保留以后重开的机会','end','flag','purple','tile'):''}
 <div class="ctas">${btn('导出记录','export','soft')}${db.goals.length>1||!g.demo?btn('删除这个目标','delete','danger'):''}</div>`)
}
function outsideAct(cmd){
 const g=goal()
 if((g.status==='paused'||isClosed(g))&&['ask','resumeWindow','forecast','alerts','mirrorChoice','guide','block','useProposal','reuse','start','plan','editAct','nextAct','changePlan','reviewAct','forstage','record','result','pause','retry','mark','applyEx','review','complete'].includes(cmd)){
 show(g.status==='paused'?'目标已暂停':'这个目标已结束',hint('过往成果会保留。要继续记录新的行动，请先重新打开这个目标。'),'重新打开','resume');return true}
 return false
}
document.addEventListener('change',e=>{if(e.target.id==='conditionState'){
 $('#confirmstage').classList.toggle('hid',e.target.value!=='met'||goal().steps[goal().at].done)
 if(e.target.value!=='met')$('#also').checked=false
}})
function route(str){
 let [cmd,k]=str.split(':'),g=goal(),a=g.act
 if(originalDispatch(cmd,k))return
 if(typeof networkDispatch==='function'&&networkDispatch(cmd,k))return
 if(cmd==='planBackup')return openFallback(g)
 if(todayDispatch(cmd,k))return
 if(typeof guideDispatch==='function'&&guideDispatch(cmd,k))return
 if(typeof workDispatch==='function'&&workDispatch(cmd,k))return
 if(cmd==='flow')return flowDispatch(k)
 if(v2Blocked(g)&&['start','live','clock','editAct','guide','retry','mark','nextAct','forstage','changePlan','saveAction','plan','applyEx','practice','forecast','ask','block','result','record'].includes(cmd))return route('flow:slot')
 if(sourceDispatch(cmd,k)||fieldDispatch(cmd,k)||pathDispatch(cmd,k))return
 if(outsideAct(cmd))return
 if(serviceRoute(cmd,k))return
 if(handleTeam(cmd,k)||guardRoute(cmd,k)||customRoutes(cmd,k)||callHelp(cmd,k))return
 if(cmd==='ignoreRest'){delete g.remaining;return releaseHelp()}
 if(cmd==='trial')return showTrial(k)
 if(cmd==='reuse'){let t=g.trials.find(t=>t.id===k);draftHelp={act:a.id,picks:[t.k],fact:rootInfo(g),pool:[{...t,code:'reuse-'+t.id,xid:null}]};return chooseProposal(0)}
 if(cmd==='continueCase'){let t=g.remaining;if(t?.act===g.act.id){draftHelp={...t};compareHelp()}else block();return}
 if(Object.hasOwn(prompts,cmd))return exercise(cmd)
 switch(cmd){
 case 'tab':if(k==='tools')subtab='map';goTo(k);break
 case 'close':close();break
 case 'settings':settings();break
 case 'new':pending={};createGoal();break
 case 'backNew':createGoal();break
 case 'prefill':$('#gt').value=examples[k][0];$('#gs').value=examples[k][1];break
 case 'modify':case 'manage':case 'pick':case 'open':
  db.id=k;pending={};store();draw()
  if(cmd==='pick')goTo(isClosed(goal())?'log':'today')
  if(cmd==='modify')createGoal(true)
  if(cmd==='manage')manage(goal())
  if(cmd==='open')detail()
  break
 case 'switch':show('切换目标',db.goals.map(h=>item(h.title,(h.demo?'示例 · ':'')+label(h),'pick:'+h.id,'flag',h.id===db.id?'':'sea','tile',h.id===db.id?small('当前'):'' )).join('')+`<div class="ctas">${btn('新建目标','new','soft','plus')}${link('管理目标','tab:goals')}</div>`);break
 case 'edit':createGoal(true);break
 case 'askNew':if(!v('gt'))return fail('请先写一句目标。');route('choose');askOptions('new');break
 case 'choose':if(!v('gt'))return fail('请先写一句目标。');pending={title:v('gt'),standard:v('gs'),why:v('gw'),source:pending.source};{let r=v('newBound');routeList('new',r?asPolicy(r,'verify',49):null,r?{ids:[49,48],kind:'plan',label:'核实必要条件'}:null)}break
 case 'updateGoal':if(!v('gt')||!v('gs'))return fail('请填写目标和达成标准。');if(!isClosed(g)){log('更新目标',v('gt'),'原标准 · '+g.standard+'\n新标准 · '+v('gs'));g.title=v('gt');g.standard=v('gs');g.why=v('gw');finish('已保存目标')}else fail('请先重新打开目标，再修改标准。');break
 case 'plan':routeList('switch');break
 case 'reroute':if(pending.ai&&suggestion?.routes?.length)optionsPage();else routeList(pending.mode,pending.policy,pending.routeBridge);break
 case 'route':draftPlan(k);break
 case 'changePlan':pending={mode:'edit'};draftPlan('edit');break
 case 'adopt':adopt();break
 case 'detail':detail();break
 case 'stage':stage(+k);break
 case 'mark':mark(+k);break
 case 'forstage':pending={stage:+k};nextAct('nextAct',g.steps[+k].name);break
 case 'another':pending={};nextAct('another','','原来的跟进安排会留在今日行动页，随时可以记录新消息。');$('#an').value='';break
 case 'editAct':case 'nextAct':case 'follow':case 'retry':pending={};nextAct(cmd,cmd==='nextAct'?g.steps[g.at].name:'');break
 case 'news':{let f=g.follows.find(t=>t.id===k);show('更新跟进',hint(esc(f.name),f.stage)+field('msg','实际进展','','记录收到的消息或目前的情况','area')+field('nextDate','还要跟进？选一个新日期，留空表示结束跟进','','','date')+field('nextTime','下次时间（可选）',f.time,'','time')+'<p class="muted gap">不会打断当前行动，进展会记入原阶段。</p>','保存进展','newsSave:'+k);break}
 case 'newsSave':{let f=g.follows.find(t=>t.id===k);if(!v('msg'))return fail('先记录实际进展。')
 const trial=g.trials?.find(t=>t.id===f.trial)
 if(trial)trial.response=v('msg')
 log('跟进消息',f.name,v('msg')+(v('nextDate')?'\n再次跟进 · '+v('nextDate')+' '+v('nextTime'):'\n结束跟进'),{act:trial?.act||f.id,stage:f.stage,trial:f.trial,guided:!!trial})
 if(v('nextDate')){f.date=v('nextDate');f.time=v('nextTime')}else g.follows=g.follows.filter(t=>t.id!==k)
 finish('已保留进展，当前行动不变');break}
 case 'saveAction':saveAct();break
 case 'start':start();break
 case 'clock':if(a.started)stopClock(a);else a.started=Date.now();store();draw();live();break
 case 'live':live();break
 case 'block':outsideBlock();break
 case 'outside':outside();break
 case 'fill':$('#p2').value=k;break
 case 'saveEx':case 'applyEx':saveEx(k,cmd==='applyEx');break
 case 'calc':calc();break
 case 'saveCalc':if(!$('#calc').dataset.ok)return fail('请检查数字。');log('核实条件','倒算出发时间',$('#calc').innerText);finish('已记入历程');break
 case 'result':case 'record':result();break
 case 'out':$('#eligibility')?.classList.toggle('hid',k!=='0');$('#outcomes').querySelectorAll('button').forEach((b,i)=>b.classList.toggle('on',+k===i));$('#opt').textContent=g.status==='wait'&&k==='2'?'仍未收到消息，保留上次进展。':outcomes[k][1];$('#followFields').classList.toggle('hid',k!=='2');$('#confirmstage').classList.toggle('hid',k!=='0'||g.steps[g.at].done||!!g.act.checkRule&&v('conditionState')!=='met');break
 case 'saveResult':saveResult();break
 case 'review':review(k);break
 case 'saveReview':saveReview();break
 case 'reviewAct':{let x=g.experiments.find(e=>e.id===k);pending={experimentId:x?.id};nextAct('nextAct',g.act.name,x?.change||'');if(x)$('#af').value=x.change;$('#ap').value=g.act.proof||'';break}
 case 'effect':{let x=g.experiments.find(e=>e.id===k);show('改变有效吗？',hint(esc(x.test),x.change)+'<label class="label gap"><input type="checkbox" id="didUse">我确实试过这项改变</label><p class="muted slim">还没试过可直接取消，保留为待验证。</p>'+field('effect','实际发生了什么？','','有用、无效或还不确定，都可以保留。','area'),'保存效果','saveEffect:'+k);break}
 case 'saveEffect':{let x=g.experiments.find(e=>e.id===k);if(!$('#didUse').checked)return fail('还没试过不评价效果，可以取消并保留待验证。');if(!v('effect'))return fail('请先记下实际观察。');x.feedback=v('effect');log('验证改变',x.change,x.feedback);finish('已保留这条经验');break}
 case 'complete':complete();break
 case 'finishGoal':if(g.standard==='待补充达成标准')return fail('请先补充达成标准。');if(!v('outcome')||!$('#reached').checked)return fail('请写下成果并亲自确认。');if(!fulfilCheck(g)||!verifyFinish(g))return;snapshotFulfilment(g);stopClock(a);g.outcome=v('outcome');delete g.help;delete g.remaining;g.status='done';log(g.acceptance.kind==='explore'?'探索结束':'目标达成',g.title,[g.outcome,g.acceptance.choice,g.acceptance.basis,...g.acceptance.rows.map(x=>x.criterion+' · '+x.observed),g.acceptance.alternative].filter(Boolean).join('\n'),{acceptance:g.acceptance});finish('已确认成果，保留全部尝试','today');break
 case 'pause':stopClock(a);if(g.status!=='paused')g.prev=g.status;g.status='paused';log('自主选择','暂停目标');finish('已暂停，原进度保留','today');break
 case 'resume':g.status=g.status==='paused'&&g.prev?g.prev:'active';g.prev='';log('自主选择','重新打开目标');finish('已恢复原目标','today');break
 case 'end':show('结束这个目标？',field('reason','此刻的理由（可选）','','可以随时重新打开。','area'),'结束并保留','endIt');break
 case 'endIt':stopClock(a);g.status='closed';log('自主选择','结束目标',v('reason'));finish('目标已结束，不计作失败','goals');break
 case 'delete':show('删除这个目标？',hint('将同时删除「'+esc(g.title)+'」在本机的所有行动和复盘，无法恢复。','','warn'),'确认删除','deleteIt');break
 case 'deleteIt':if(db.goals.length>1||!g.demo){db.goals=db.goals.filter(h=>h.id!==g.id);if(!db.goals.length)db.goals.push(seed());if(db.goals.every(x=>x.demo))db.welcome=true;db.id=db.goals[0].id;finish('已删除','goals')}break
 case 'reset':show('重置求职示例？',hint('重置会清除示例目标的尝试记录。其他目标和使用反馈保留。'),'重置示例','resetIt');break
 case 'resetIt':{let n=seed();db.goals=[n,...db.goals.filter(g=>!g.demo)];db.id=n.id;finish('已恢复初始示例','today');break}
 case 'log':goTo('log');break
 case 'index':which='全部';terms='';subtab='index';goTo('tools');break
 case 'list':subtab=k;if(tab!=='tools')goTo('tools');else draw();break
 case 'source':which=['全部','左侧菜单','发现之旅'][+k];draw();break
 case 'module':oldModule(+k);break
 case 'toggle':db.use=!db.use;finish(db.use?'已开启知识参考':'已关闭知识参考');break
 case 'method':method(k);break
 case 'saveMethod':log('自选参考',methods[k][0],methods[k][1]+' · '+methods[k][2]+'\n'+methods[k][4]);finish('已记下这个方法，计划不变');break

 case 'copy':copyText(k);break
 case 'saveAdvice':if(!v('advice'))return fail('请先填写想保留的建议。');log('可选建议','我选中的建议',v('advice'));finish('已记入历程，计划不变');break
 case 'feedback':feedback();break
 case 'saveFeedback':if(!v('fb'))return fail('请填写想改的地方。');db.feedback.unshift('【'+v('fcat')+'】'+v('fb'));store();feedback();break
 case 'export':case 'exportAll':exportRecords(cmd==='exportAll');break
 case 'download':{let el=document.createElement('a');el.href=URL.createObjectURL(new Blob(['\uFEFF',$('#content').value],{type:'text/plain;charset=utf-8'}));el.download='知行记录-'+day()+'.txt';D.appendChild(el);el.click();setTimeout(()=>{URL.revokeObjectURL(el.href);el.remove()},1000);break}
 }
}
function outsideBlock(){if(goal().act.started){stopClock(goal().act);store();draw()}let g=goal();if(g.remaining?.act===g.act.id&&g.remaining.picks.length&&!activeHelp(g)){draftHelp={...g.remaining,picks:[...g.remaining.picks]};block('',true)}else block()}
document.addEventListener('click',e=>{const b=e.target.closest('button[data-go]');if(b&&!b.disabled){route(b.dataset.go)}})
document.addEventListener('input',e=>{if(e.target.id==='lookup')bookFilter();if(e.target.id==='search'){terms=e.target.value.trim();filterList()}if(['arrival','travel','buffer'].includes(e.target.id))recalc()})
D.addEventListener('click',e=>{if(e.target===D){const r=D.getBoundingClientRect();if(e.clientX<r.left||e.clientX>r.right||e.clientY<r.top||e.clientY>r.bottom)close()}})
D.addEventListener('cancel',e=>{e.preventDefault();close()})
if(embedded)postHost({cmd:'ready'});else{store();draw()}
