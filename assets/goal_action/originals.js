'use strict'

// Flutter owns the route list. The browser only selects a registered action.
// Old hosts and the offline example may lack a native page registry.
const originals=[],originalById=new Map(),originalByModule=new Map()
let originalQuery='',originalGroup='all'
function setOriginals(list){
 if(!Array.isArray(list))return
 originalById.clear();originalByModule.clear();originals.length=0
 for(const p of list){
  if(!p||typeof p.id!=='string'||!/^[1-9]\d?\.[A-Za-z0-9_.-]+$/.test(p.id)||
    Number(p.id.split('.')[0])!==p.module||p.module>63||typeof p.label!=='string'||!Array.isArray(p.keys)||originalById.has(p.id))continue
  originals.push(p);originalById.set(p.id,p)
  if(!originalByModule.has(p.module))originalByModule.set(p.module,[])
  originalByModule.get(p.module).push(p)
 }
}
const originalLinked=g=>!db.welcome&&workReady(g)
const origFrom=id=>id?'@'+id:''
const origCmd=(p,source)=>'origOpen:'+p.id+origFrom(source)
const origRows=id=>originalByModule.get(Number(id))||[]
function origMatch(key,preferred){
 const chosen=originalById.get(preferred)
 if(chosen&&!chosen.full&&chosen.keys.includes(key))return chosen
 const pages=origRows(String(key).split('.')[0]).filter(p=>p.keys.includes(key)&&!p.full)
 return pages.find(p=>p.id===key)||pages.find(p=>p.keys.length===1)||pages[0]
}
const origCaption=p=>[19,20,21].includes(p.module)?'可选引文':p.full?'原模块入口':p.usesGoal&&originalLinked(goal())?'可带入资料':'原功能'
function origCard(p,source,module=true){
 return `<button type="button" class="origCard" data-go="${origCmd(p,source)}"><span>
  ${module?'<small>'+esc(workName(p.module))+'</small>':''}<strong>${esc(p.label)}</strong>
  ${p.hint?'<span>'+esc(p.hint)+'</span>':''}</span>
  <small>${origCaption(p)}${icon('down',15)}</small></button>`
}
function origModuleBlock(id,source,expanded=false){
 const pages=origRows(id)
 if(!pages.length)return ''
 const n=Number(id)
 return '<section class="origBlock"><div class="line wrap"><b>'+([19,20,21].includes(n)?'原入口待开发 · 可查引文':'原模块里的功能')+'</b>'+
  (!expanded?link('查看全部 '+pages.length+' 项','origModule:'+n+origFrom(source)):'')+'</div>'+
  pages.slice(0,expanded?pages.length:2).map(p=>origCard(p,source,false)).join('')+'</section>'
}
function origByKey(key,source,choice=null,mode=''){
 const p=origMatch(key,choice?.pageId)
 if(!p)return ''
 const cmd=choice?'origAdvice:'+mode+'@'+key:origCmd(p,source)
 const same=origRows(p.module).filter(x=>x.id!==p.id&&x.keys.includes(key)&&!x.full)
 return btn('进入原功能 · '+esc(p.label),cmd,'min soft')+
  (same.length&&!choice?'<details class="more"><summary>这一步还可以用哪些原功能</summary>'+
    same.map(x=>origCard(x,source,false)).join('')+'</details>':'')
}
function origAdvice(mode,id){
 const g=goal(),auto=mode==='guide',state=auto?guideStates.get(g.id):suggestion
 const advice=auto?state?.result:state,scope=auto?state?.scope:state?.operationScope
 if(!originalLinked(g)||scope!==aiOperationScope(g)||!(auto?guideEligible(g):state?.mode==='current')||!wasOffered(advice,id,g))
  return notify('情况已有变化，请重新查看当前建议。')
 const row=advice.recommendations.find(r=>r.phase==='current'&&r.operationId===id)
 if(!row)return
 const access=guideAvailability(g),source=guideReceiptFor(g,id,access)
 return origOpen(origMatch(id,row.pageId),source?.id||null)
}
function origSuggested(g,source){
 if(!originalLinked(g))return []
 const r=workGet(source)?.transfer,stage=workStage(g)
 const access=guideAvailability(g,r||null)
 const keys=r?workReceiptOps(g,r):stage.ops
 // A native receipt can be associated with several related operations. Keep
 // only targets relevant to the current goal and the selected receipt.
 const originating=originalById.get(r?.data?.original)
 const related=(originating?.keys||[]).map(key=>goalPathways.relation(key)?.targetKey)
   .filter(key=>key&&access.allowed.includes(key))
 const fallback={ready:g.act.started?[22,58]:[9,8],next:[26,48],confirm:[40,46],partial:[46,48],attempted:[42,35],prereq:[37,49],start:[25,48],change:[35,42],decision:[51,11]}
 const pages=[]
 const add=p=>{if(p&&!p.full&&p.module!==r?.module&&!pages.some(v=>p.module===v.module))pages.push(p)}
 for(const k of [...access.preferred,...related,...keys]){
  const id=Number(k.split('.')[0])
  if(!access.allowed.includes(k))continue
  add(origMatch(k)||(k.endsWith('.work')?origRows(id)[0]:null))
 }
 for(const id of fallback[stage.key]||[]){
  const p=origRows(id).find(x=>x.keys.some(k=>access.allowed.includes(k)))
  if(p)add(p)
 }
 return pages.slice(0,2)
}
function origPanel(g,source=null){
 if(!originals.length)return ''
 const pages=origSuggested(g,source)
 return `<section class="origPanel"><div class="line wrap"><h3>${source?'带着结果继续':'使用原模块功能'}</h3>${link('全部 '+originalByModule.size+' 个模块','origAll:'+origFrom(source),'layers')}</div>
  ${pages.length?'<p>按当前步骤列出，可直接进入原页面。</p>'+pages.map(p=>origCard(p,source)).join(''):''}
  <button class="origFind" data-go="origAll:${origFrom(source)}">${icon('search',17)}查找模块、页面或具体操作</button></section>`
}
const origClean=s=>String(s||'').normalize('NFKC').toLowerCase().replace(/[\s·•/、，。-]/g,'')
function origFilter(source){
 const q=origClean(originalQuery),group=originalGroup
 const target=$('#originalResults')
 if(!target)return
 const modules=[...originalByModule.keys()].sort((a,b)=>a-b)
   .filter(id=>group==='all'||(group==='drawer'?id<=41:id>41))
 let count=0
 const blocks=modules.map(id=>{
  const title=workName(id),rows=origRows(id)
  const moduleHit=q&&origClean(title).includes(q)
  const matches=!q||moduleHit?rows:rows.filter(p=>origClean([p.label,p.hint,p.id,...p.keys.map(k=>guideDescribe(k)?.title)].join(' ')).includes(q))
  if(!matches.length&&!(q&&origClean(workTitles[id]).includes(q)))return ''
  count++
  const choices=q?(matches.length?matches:rows):rows.slice(0,2)
  const placeholder=[19,20,21].includes(id)
  return `<section class="origGroup">
   <button class="origHeader" data-go="origModule:${id+origFrom(source)}"><span><small>${id<=41?'左侧菜单':'发现之旅'} · ${id}</small>
   <strong>${esc(title)}</strong></span><span>${placeholder?'原入口待开发':'全部 '+rows.length+' 项'} ${icon('down',16)}</span></button>
   ${placeholder?'<p>原模块还没有业务页，可选取名言作为参考。</p>':''}
   ${q?choices.map(p=>origCard(p,source,false)).join(''):'<div class="origShort">'+choices.map(p=>btn(esc(p.label),origCmd(p,source),'soft min')).join('')+'</div>'}
   </section>`
 }).join('')
 target.innerHTML=blocks?'<p class="muted">找到 '+count+' 个模块 · 点模块名展开所有已接入页面</p>'+blocks:'<p class="muted">没有找到匹配项。可以换个关键词，或查看全部模块。</p>'
}
function origDirectory(source){
 const g=goal(),r=workGet(source)?.transfer
 const context=originalLinked(g)?'当前行动 · '+g.act.name:'独立打开原功能，本次不关联目标。'
 show('原模块功能',`<div class="origBrowse"><p>${esc(context)}</p>
 ${r?hint(esc(short(r.text,140)),'带入上一步 · '+esc(r.title)):''}
 <div class="origSticky"><input id="originalSearch" class="input" type="search" placeholder="搜索，例如 问题树、WOOP、复盘" aria-label="搜索原模块功能">
 <div class="origShort">${[['all','全部'],['drawer','左侧菜单'],['discover','发现之旅']].map(([k,t])=>chip(t,'origFilter:'+k+origFrom(source),originalGroup===k)).join('')}</div></div>
 <div id="originalResults"></div></div>`)
 const input=$('#originalSearch')
 input.value=originalQuery
 input.addEventListener('input',()=>{originalQuery=input.value;origFilter(source)})
 origFilter(source)
}
function origModule(id,source){
 const g=goal(),pages=origRows(id)
 if(!pages.length)return
 const r=workGet(source)?.transfer
 show(workName(id),link('返回查找','origBack:'+origFrom(source))+
  (originalLinked(g)?'<p>当前行动 · '+esc(g.act.name)+'</p>':'<p>独立打开原功能，本次不关联目标。</p>')+
  (r?hint(esc(short(r.text,120)),'带入上一步 · '+esc(r.title)):'')+
  origModuleBlock(id,source,true)+
  (originalLinked(g)?'<h3 class="gap">也可以在知行里快捷办理</h3>'+workLabel(id,source):'')+
  (!source?'<div class="ctas">'+link('查看适用条件和后续步骤','pathV2:m'+id,'route')+'</div>':''))
}
async function origOpen(p,source){
 if(!p||workBusy)return
 if(p.id==='37.tree'&&!originalLinked(goal())){
   return show('把问题树关联到一项行动','<p>先选定你要核实的目标和行动。这样下次回来还能接着查看原来的节点。</p>'+btn('创建目标','new','primary')+(!db.welcome?btn('选择目标','switch','soft'):''))
 }
 const g=goal(),attached=originalLinked(g),ctx=attached?workCtx(g):{standalone:true},version=sheetVersion
 workBusy=true
 try{
  const result=await invoke('original',{...ctx,page:p.id,source})
  if(!attached||!result)return
  if(!workCurrent(ctx)){inboxScope='';notify('已留在原行动，切回后查看。');return}
  if(result.module!==p.module||result.data?.original!==p.id||result.source!==source)return fail('返回的来源与这次操作不符，请核对回传记录。')
  if(addWork(ctx,result)){store();draw()}
  if(sheetVersion===version&&workGet(result.id))workView(result.id)
  else notify('已带回，可在本次行动的回传记录中查看。')
 }catch(e){notify(e.message||'暂时无法打开原功能，请重试。')}
 finally{workBusy=false}
}
function originalDispatch(cmd,k=''){
 if(cmd==='origAdvice'){origAdvice(...k.split('@'));return true}
 if(!['origAll','origBack','origFilter','origModule','origOpen'].includes(cmd))return false
 const [id,raw]=k.split('@'),source=raw?Number(raw):null
 if(!originals.length||k.includes('@')&&(!/^[^@]*@[1-9]\d*$/.test(k)||!Number.isSafeInteger(source)||!originalLinked(goal())||!workGet(source))){
  notify('请重新选择当前行动的资料。');return true
 }
 if(cmd==='origOpen')origOpen(originalById.get(id),source)
 else if(cmd==='origModule')origModule(Number(id),source)
 else{
  if(cmd==='origAll'){originalGroup='all';originalQuery=''}
  if(cmd==='origFilter')originalGroup=id
  origDirectory(source)
 }
 return true
}
