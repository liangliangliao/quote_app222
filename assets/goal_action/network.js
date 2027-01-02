'use strict'
// This is a read-only view over the action catalogue. The only exit to work is
// an explicit user choice, rechecked by the same dispatcher as the AI guide.
const actionNetwork=(()=>{
 // Families come from the bundled graph. The spine is a reading order, not a
 // sequence of prerequisites. A module may serve several parts of the journey.
 const stages=[
  ['确定方向',['自主决定','目标和计划']],
  ['准备出发',['前提核查与问题求解','技能和知识实践','最小行动与预案','计划时间及通知']],
  ['在现实中行动',['执行记录与等待','沟通与边界','心理恢复与负荷','信念预测与认知验证']],
  ['核对结果，再调整',['证据、验收和成长','失败复盘与改变']],
  ['按需选用',['私密与可选工具']]
 ]
 // The main native entry and a catalogue operation are distinct. The first
 // value locates a related *topic* in the graph, never a substitute command.
 // Outputs describe the actual primary work pages, including optional returns.
 const primary={
  1:[1,'分清需要和外部压力，带回自己认可的最小行动'],
  2:[2,'划清双方责任，确定能接受的范围'],
  3:[1,'排练不同回应，留下自己准备说的话'],
  4:[2,'选一条待验证的新标准，保留原记录'],
  5:[1,'对照原反应的作用，选一个替代做法'],
  6:[1,'看看当时想保护什么，保留外部条件的解释'],
  7:[1,'区分发生的事和自己的推测，选一次回应'],
  8:[2,'把触发情境和对应动作写入本机 WOOP 行动卡'],
  9:[2,'把日期、步骤和完成依据写入执行计划'],
  10:[2,'把注意力带回当下，决定是否带着不适行动'],
  11:[1,'同时保留前进和犹豫的理由，寻找小规模试探'],
  12:[2,'判断现在是否愿意改变，可以先暂停'],
  13:[3,'缩小本次交付范围，保留最终标准'],
  14:[1,'记录预测和验证信号，等待实际表现'],
  15:[4,'分开偶然发挥和可持续的投入量'],
  16:[2,'对照承诺和真实行为，区分外部限制'],
  17:[1,'给原来的矛盾情境选择一种处理方法'],
  18:[2,'找出回避的信号和可替换的动作'],
  19:[0,'自选中国思想中的一个方法，落到一件事上'],
  20:[0,'自选西方思想中的一个视角，比较选择'],
  21:[0,'自选一个心理学方法，设计小实验'],
  22:[2,'选取或记录实际做过的事，核对后再用于验收'],
  23:[2,'比对两段文字的一致性，事实仍需另外核查'],
  24:[1,'只解读本人同意提交的那段经历'],
  25:[1,'针对启动困难选择一项意志训练，提炼起步信号'],
  26:[2,'按今天可投入的时间和精力选行动强度'],
  27:[1,'用课程练习澄清想要的成果和核对标准'],
  28:[2,'选一项幸福课练习，在自己的情境中尝试'],
  29:[2,'选一次减负或恢复练习，决定能承担多少'],
  30:[2,'对同一件事考虑另一种解释'],
  31:[2,'把学过的方法迁移到下一次实际操作'],
  32:[1,'受挫后选一项练习，自愿保存自己的总结'],
  33:[2,'把信念变成可以验证的微实验步骤'],
  34:[2,'选取资料和反馈线索，明确想改变的条件'],
  35:[1,'定位卡点，确定下一次只改哪一个条件'],
  36:[2,'把一个概念拆成可以实际练习的动作'],
  37:[5,'在原问题树中保存待核实的条件、核查动作和证据要求'],
  38:[1,'选择已有声音和行动提示，合成前另行确认'],
  39:[3,'借角色情境排练对话，不推断对方的真实反应'],
  40:[2,'选出与本次行动有关的行为依据'],
  41:[1,'选择一项不依赖别人评价的自尊练习'],
  42:[2,'在同一张复盘卡上保存本次尝试和观察'],
  43:[1,'心情留在原模块，只带回自己选的节奏'],
  44:[1,'解锁后手选摘录，核对后才复制到知行'],
  45:[1,'建立自我观察课题，保留选择的阻力和下一步'],
  46:[7,'对照预期和实际证据，保留仍待观察的部分'],
  47:[2,'核查信念实验的难度，选可验证动作和备用办法'],
  48:[5,'缩小第一步或换一种做法，核对后才修改计划'],
  50:[1,'从自选经历中提取一句本人愿意带回的提示'],
  51:[3,'核对自己已经选定的路线和条件'],
  52:[1,'登记自愿承诺，单独决定是否接受他人质疑'],
  53:[1,'在照见封存事前判断，等待真实结果'],
  54:[3,'按障碍匹配知行练习，允许降低本次难度'],
  55:[1,'自己选择承受区间和练习，只带回之后的安排'],
  56:[1,'从已发布的幸福课练习中选一项，不读取个人报告'],
  57:[1,'量表答题和分数留在原页，只带回自选安排'],
  58:[5,'为当前行动计时，实际交付物需另外记录'],
  59:[2,'开始自选冥想，结束后再决定是否继续'],
  60:[1,'核对时间和语音提示，由本人确认设置提醒'],
  61:[1,'只按输入的关键词搜索，点选后播放'],
  62:[3,'选择一部本机收藏影片，带回片名与编号'],
  63:[1,'浏览天文图像，返回后决定要不要继续行动']
 }
 // A specialist can have conditional next steps in addition to the default
 // catalogue receiver. These parallel workFollow, without executing it.
 const transitions={
  '37.tree':[['前提还不清楚，需要设计一次检验','49.2'],['已选好具体核查动作，想关联待办','37.12']],
  '49.2':[['假设已保存，准备开始或登记观察','49.7'],['想关联已有待办','49.10']],
  '49.7':[['实际情况已登记，可与预测对照','49.8'],['本次检验已绑定待办','49.11']],
  '49.8':[['从问题树发起，可把观察写回原节点','37.tree'],['结果推翻假设，需要调整路线','48.6']],
  '49.10':[['已绑定待办，需要核对状态','49.11']],
  '49.11':[['核对后仍需记录实际观察','49.7']],
  '37.12':[['查看已关联的步骤','37.11']]
 }
 // High-confusion pairs are compared first. The full peer list remains
 // accessible, and a caller can explicitly select the model's alternative.
 const contrast=[
  ['37.tree','49.2'],['37.5','37.tree'],['49.7','49.8'],
  ['8.2','9.2','25.1','48.5'],['48.5','48.6'],['35.2','42.3','42.2'],
  ['32.1','42.2','35.1'],['2.2','3.1','39.3'],['27.1','48.2','26.1'],
  ['1.1','12.2','11.1','51.2'],['22.2','58.6','46.7'],['33.1','47.3','53.1'],
  ['29.2','10.2','59.2'],['40.2','46.7','48.8']
 ]
 const entryName=id=>id===64?'知行':modules[id-1]?.[0]||''
 const name=o=>o.title.startsWith(o.name)?o.title:o.name+' · '+o.title
 function build(graph){
  const nodes=new Map(),families=new Map(),byModule=new Map(),incoming=new Map()
  const register=o=>{
   nodes.set(o.key,o)
   if(!byModule.has(o.id))byModule.set(o.id,[])
   byModule.get(o.id).push(o)
  }
  const ops=goalPathways.operations()
  for(const o of ops){
   const row=graph?.operations?.[o.key]
   if(!Array.isArray(row)||!Array.isArray(row[1])||typeof row[0]!=='string')throw Error('missing operation')
   const [family,similar,input,output]=row
   const relation=goalPathways.relation(o.key)
   const node={...o,family,similar,input,output,relation,
     type:o.id===64?'知行主线':workExact(o)?'专项页面':'知行内处理'}
   if(!families.has(family))families.set(family,[])
   families.get(family).push(node)
   register(node)
   if(relation?.targetKey){
    if(!incoming.has(relation.targetKey))incoming.set(relation.targetKey,[])
    incoming.get(relation.targetKey).push(node)
   }
  }
  for(const [raw,[part,note]] of Object.entries(primary)){
   const id=+raw,key=workPrimary(id)
   if(nodes.has(key))continue
   const topic=nodes.get(part?id+'.'+part:'54.2')
   if(!topic)continue
   const tree=key==='37.tree',reserved=!part
   register({...topic,id,key,main:true,title:workTitles[id],note,relation:null,
    name:tree?'问题树':reserved?entryName(id):topic.name,
    type:reserved?'自选知识参考':'主入口专项',
    when:tree?'有一个决定能不能继续的条件还没查清':reserved?'本人希望查看知行树中的资料':topic.when,
    skip:tree?'核查过不等于条件已经满足，仍需本人核对':reserved?'不改变长期参考偏好，原栏目仍为预留':topic.skip,
    family:tree?'前提核查与问题求解':topic.family,anchor:topic.key})
  }
  const peers=o=>{
   const nearby=contrast.filter(ids=>ids.includes(o.anchor||o.key)||ids.includes(o.key)).flat()
   return [...new Set([...nearby,...o.similar])].filter(k=>k!==o.key&&k!==o.anchor&&nodes.has(k))
  }
  return {nodes,families,byModule,incoming,peers,count:ops.length}
 }
 // The map has its own modal. Inspecting a comparison must not replace the
 // user's open draft or clear its original event, source or scroll position.
 let layer=null,index=null,trail=[],screen=null,scope='',readOnly=true
 const snap=g=>g&&JSON.stringify([g.id,g.rev,g.act.id,g.act.name,g.act.first,g.act.need,g.act.checked,
  g.status,g.fulfil?.objectId,g.events[0]?.id,db.use])
 const viewOnly=()=>readOnly||D.open||!workReady(goal())||typeof guideAvailability!=='function'||
  typeof openGuidedOperation!=='function'||scope!==snap(goal())
 const button=(action,body,cls='')=>`<button type="button" class="`+(cls||'net-link')+`" data-net="${esc(action)}">${body}</button>`
 const row=(o,description='',tag='')=>button(o.key,`<span>${tag?'<small>'+esc(tag)+'</small>':''}<b>${esc(name(o))}</b>${description?'<small>'+esc(description)+'</small>':''}</span>${icon('down',16)}`,'net-row')
 const title=(t,h='')=>`<h3>${esc(t)}</h3>${h?'<p class="net-note">'+esc(h)+'</p>':''}`
 const band=(heading,body)=>`<section class="net-band"><h3>${esc(heading)}</h3>${body}</section>`
 const control=(key,t,on)=>button(key,esc(t),on?'net-tab selected':'net-tab')
 function summary(g){
  if(viewOnly())return ''
  const {preferred=[]}=guideAvailability(g)
  const list=preferred.filter(k=>index.nodes.has(k)).slice(0,2)
  if(!list.length)return ''
  const f=focusData(g)
  return `<section class="net-current"><small>本次行动 · ${esc(f.name)}</small>
   <strong>${esc(g.act.name)}</strong><div>${list.map(k=>button(k,esc(workOperationLabel(k)))).join('')}</div></section>`
 }
 function spine(){
  const {families}=index
  const known=stages.flatMap(s=>s[1]),all=[...stages]
  const extra=[...families.keys()].filter(k=>!known.includes(k))
  if(extra.length)all.push(['其他用途',extra])
  const ordinal=[...families.keys()]
  return `<p class="net-note">从想解决的问题进入。各分支按需选用，做完可根据结果换路。</p>
  <ol class="net-spine">${all.map(([label,names],i)=>`<li><span>${i<4?'0'+(i+1):'+'}</span><strong>${label}</strong>
   <div>${names.filter(k=>families.has(k)).map(k=>button('f'+ordinal.indexOf(k),`<span>${esc(k)}</span><small>${families.get(k).length}</small>`,'net-branch')).join('')}</div>
   ${i===3?'<p>↶　目标未变时，带着新证据回到前面调整。</p>':''}</li>`).join('')}</ol>`
 }
 function moduleList(){
  return [...index.byModule.keys()].sort((a,b)=>a-b).map(id=>{
   const total=index.byModule.get(id).filter(o=>!o.main).length
   return button('m'+id,`<small>${String(id).padStart(2,'0')}</small><span>${esc(entryName(id))}</span><small>${total?total+' 项':'自选参考'}</small>${icon('down',15)}`,'net-module')
  }).join('')
 }
 const fold=(head,body,opened=false)=>`<details ${opened?'open':''}><summary>${esc(head)}</summary>${body}</details>`
 function familyView(i){
  const [family,items]=[...index.families][i]
  const groups=new Map()
  for(const o of items){
   if(!groups.has(o.id))groups.set(o.id,[])
   groups.get(o.id).push(o)
  }
  return title(family,items[0].input+' → '+items[0].output)+
    [...groups.values()].map((list,j)=>fold(list[0].name+' · '+list.length+' 项',list.map(o=>row(o,o.note)).join(''),j===0)).join('')
 }
 function moduleView(id){
  const all=index.byModule.get(id)
  const primary=all.find(o=>o.key===workPrimary(id))
  return title(entryName(id),id===64?'协调目标、计划和行动，结果由本人确认。':id<42?'左侧菜单':'发现之旅')+
    (origRows(id).length?button('original:'+id,'查看原模块里的 '+origRows(id).length+' 项功能','net-apply'):'')+
    (primary?band('主入口',row(primary,primary.note)):'')+
    all.filter(o=>o!==primary).map(o=>row(o,o.note,o.key+' · '+o.family)).join('')
 }
 const normalized=x=>String(x||'').trim().normalize('NFKC').toLowerCase()
 function results(input,tab){
  const q=normalized(input)
  if(!q)return tab==='modules'?moduleList():spine()
  const tokens=q.split(/\s+/)
  const list=[...index.nodes.values()].filter(o=>{
   if(/^\d+$/.test(q))return o.id===Number(q)
   if(/^\d+\.(\d+|work|tree)$/.test(q))return o.key===q
   const hay=normalized([o.key,o.name,o.title,o.family,o.when,o.note,entryName(o.id)].join(' '))
   return tokens.every(t=>hay.includes(t))
  })
  return title(list.length?'找到 '+list.length+' 个入口或操作':'没有找到匹配项',list.length?'':'可以搜“预案”“复盘”或“37.tree”。')+
    list.map(o=>row(o,o.note,o.key+' · '+o.type)).join('')
 }
 function home(tab,q=''){
  return `<div class="net-search">${icon('search',18)}<input type="search" maxlength="80" placeholder="搜索问题、模块或具体操作" aria-label="搜索行动关系图" value="${esc(q)}"></div>
    <div class="net-tabs">${control('home','看主线',tab==='home')}${control('modules','按模块',tab==='modules')}</div>
    <div id="netContext" ${q?'hidden':''}>${summary(goal())}</div>
    <div id="netResults">${results(q,tab)}</div>`
 }

 function compare(o,other){
  const peers=index.peers(o)
  const second=index.nodes.get(other&&other!==o.key?other:peers[0])
  if(!second)return ''
  const same=o.family===second.family
  const chips=[...new Set([second.key,...peers])]
  const profile=(n,current)=>`<article class="net-option"><small>${current?'正在查看':'另一种做法'}</small>
    <strong>${esc(name(n))}</strong><p>${esc(n.when)}</p>
    <div>${esc(n.note)}</div>${current?'':button(n.key,'看它的接续 '+icon('down',15))}</article>`
  return title('两种做法怎么选',same?'共同需要 '+o.input:'分别关注 '+o.family+' 和 '+second.family)+
   `<div class="net-fork">${profile(o,true)}${profile(second,false)}</div>`+
   (chips.length>1?fold('换一项对比',chips.map(k=>button('@'+k,esc(name(index.nodes.get(k))),k===second.key?'net-peer selected':'net-peer')).join('')):'')
 }
 // A local neighbourhood of the real directed graph. Connectors only
 // navigate. The primary action above is the sole execution control.
 function neighbourhood(o,from,tos){
  const view=(id,label)=>button(id,'<small>'+esc(label)+'</small><strong>'+esc(name(index.nodes.get(id)))+'</strong>','net-node')
  const inputs=[...new Set(from)].filter(k=>index.nodes.has(k)&&k!==o.key)
  const outputs=[...new Set(tos)].filter(k=>index.nodes.has(k)&&k!==o.key)
  const nodes=(links,role)=>'<div class="net-neighbours">'+links.slice(0,2).map(id=>view(id,role)).join('')+'</div>'
  const arrow='<div class="net-arrow" aria-hidden="true">↓</div>'
  if(!inputs.length&&!outputs.length)return ''
  return '<div class="net-edges">'+(inputs.length?nodes(inputs,'可接收')+arrow:'')+
    '<div class="net-centre">'+esc(name(o))+'</div>'+
    (outputs.length?arrow+nodes(outputs,'可交给'):o.relation?.route==='return'?arrow+'<div class="net-end">'+esc(o.relation.targetTitle)+'</div>':'')+'</div>'
 }
 function connections(o){
  const r=o.relation
  const arms=transitions[o.key]||[]
  const origin=index.incoming.get(o.key)||[]
  const otherOrigins=Object.entries(transitions).filter(([k,a])=>a.some(([,target])=>target===o.key)&&!origin.some(n=>n.key===k))
  const ahead=arms.map(([label,k])=>row(index.nodes.get(k),label)).join('')
  const route=!r?'':r.route==='return'?`<p class="net-return">${esc(r.targetTitle)}</p>`:
   row(index.nodes.get(r.targetKey),index.nodes.get(r.targetKey).note,arms.length?'其他情境下可选':'')
  const previous=otherOrigins.map(([k,a])=>row(index.nodes.get(k),a.find(([,t])=>t===o.key)[0])).join('')+
    origin.map(n=>row(n,n.note)).join('')
  return title('结果可以交给谁','点名称可看相邻做法，实际接续由进展和你的选择决定。')+
   neighbourhood(o,[...otherOrigins.map(x=>x[0]),...origin.map(x=>x.key)],[...arms.map(x=>x[1]),r?.targetKey])+
   `<div class="net-flow"><strong>${esc(o.note)}</strong><div>${ahead+route||'<p class="net-return">回到知行，核对本次行动的安排。</p>'}</div></div>`+
   (previous?fold('可从哪些操作接过来',previous):'')
 }
 function detail(key,peer){
  const o=index.nodes.get(key)
  const opts=!viewOnly()&&guideAvailability(goal())
  const canUse=opts&&opts.allowed.includes(key)
  const reason=opts&&opts.reasons?.[key]
  const family=[...index.families.keys()].indexOf(o.family)
  return `<section class="net-lead"><small>${esc(o.key)}　·　${esc(o.type)}</small><h3>${esc(name(o))}</h3>
   <p>${esc(o.skip)}</p>${canUse?button('use','为当前行动选用这项','net-apply'):reason?'<p class="net-hold">'+esc(reason)+'</p>':''}</section>`+
   (origMatch(key)?button('page:'+origMatch(key).id,'原功能 · '+esc(origMatch(key).label),'net-apply'):'')+
   compare(o,peer)+connections(o)+`<div class="net-more">${button('m'+o.id,'同一模块 · '+esc(entryName(o.id)))}
    ${family<0?'':button('f'+family,'同类做法 · '+esc(o.family))}</div>`
 }
 function valid(key){
  return key==='home'||key==='modules'||index.nodes.has(key)||
    /^m\d+$/.test(key)&&index.byModule.has(+key.slice(1))||
    /^f\d+$/.test(key)&&+key.slice(1)<index.families.size
 }
 function drawMap(state){
  const {key,peer,q,scroll}=state
  screen=state
  const atTop=key==='home'||key==='modules'
  const header=atTop?'行动关系图':index.nodes.has(key)?'比较与接续':'具体操作'
  const body=atTop?home(key,q):index.nodes.has(key)?detail(key,peer):key[0]==='m'?moduleView(+key.slice(1)):familyView(+key.slice(1))
  layer.innerHTML=`<header class="net-head">${trail.length?button('back',icon('down',22)+'<span>返回</span>','net-back'):'<span></span>'}
   <h2 id="netHeading">${header}</h2><button type="button" data-net="exit" aria-label="关闭行动关系图">${icon('close',23)}</button></header>
   <div class="net-body">${atTop?'<p class="net-count">'+(index.byModule.size-1)+' 个模块和知行　·　'+index.count+' 项登记操作</p>':
     button('home',icon('route',16)+'看主线')+button('modules','按模块查')}
   ${body}</div>`
  layer.querySelector('h2').tabIndex=-1
  layer.querySelector('h2').focus({preventScroll:true})
  layer.scrollTop=scroll||0
 }
 function go(key,peer=''){
  if(!valid(key))return
  if(screen){
   if(key===screen.key&&peer===screen.peer)return
   trail.push({...screen,scroll:layer.scrollTop})
   if(trail.length>24)trail.shift()
  }
  drawMap({key,peer})
 }
 function click(event){
  const b=event.target.closest('button[data-net]')
  if(!b||!layer?.open||!layer.contains(b))return
  const id=b.dataset.net
  if(id==='exit'){layer.close();return}
  if(id.startsWith('original:')){layer.close();route('origModule:'+id.slice(9));return}
  if(id.startsWith('page:')){layer.close();route('origOpen:'+id.slice(5));return}
  if(!screen)return
  if(id==='back'){if(trail.length)drawMap(trail.pop());return}
  if(id[0]==='@'&&index.nodes.has(id.slice(1))){
   drawMap({...screen,peer:id.slice(1),scroll:Math.max(0,layer.querySelector('.net-lead').offsetHeight-8)})
   return
  }
  if(id==='use'){
   const k=screen.key
   if(viewOnly()||!index.nodes.has(k)||!guideAvailability(goal()).allowed.includes(k)){
    layer.close()
    notify('当前情况已有变化，请重新查看可用操作。')
    return
   }
   layer.close()
   openGuidedOperation(k)
   return
  }
  go(id)
 }
 function search(e){
  if(!screen||e.target.type!=='search')return
  screen.q=e.target.value
  layer.querySelector('#netContext').hidden=!!screen.q
  layer.querySelector('#netResults').innerHTML=results(screen.q,screen.key)
 }
 async function browse(raw){
  const [key,peer]=String(raw||'home').split('@')
  if(layer?.open){if(index&&screen)go(key,peer);return}
  const dialog=document.createElement('dialog')
  dialog.id='goalNetwork'
  dialog.setAttribute('aria-labelledby','netHeading')
  dialog.innerHTML='<div class="net-body"><h2 id="netHeading">正在读取本机关系图</h2>'+button('exit','返回')+'</div>'
  dialog.addEventListener('close',()=>{
   dialog.remove()
   if(layer===dialog){layer=null;trail=[];screen=null;scope='';readOnly=true}
  },{once:true})
  dialog.addEventListener('cancel',e=>{
   if(trail.length){e.preventDefault();drawMap(trail.pop())}
  })
  dialog.addEventListener('input',search)
  dialog.addEventListener('click',click)
  readOnly=D.open||db.welcome||!goal()
  scope=snap(goal())
  layer=dialog
  trail=[]
  screen=null
  document.body.appendChild(dialog)
  dialog.showModal()
  try{
   if(!index)index=build(await loadCapabilityGraph())
   if(layer===dialog&&dialog.open)go(valid(key)?key:'home',peer)
  }catch(_){
   if(layer===dialog&&dialog.open)
    dialog.innerHTML='<div class="net-body"><h2 id="netHeading">暂时无法读取完整关系图</h2><p>请返回后再试。已填写的内容仍然保留。</p>'+button('exit','返回')+'</div>'
  }
 }
 return (cmd,k)=>{
  if(cmd!=='net')return false
  browse(k).catch(handleError)
  return true
 }
})()
function networkDispatch(cmd,key){return actionNetwork(cmd,key)}
