// Exercise the real route dispatcher with the embedded host present but offline.
const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict')
const read=name=>fs.readFileSync('assets/goal_action/'+name,'utf8')
const scripts=Array.from(read('index.html').matchAll(/<script src="([^"]+)"/g), m=>read(m[1])).join('\n')
const fields={},calls=[],stub={addEventListener(){},querySelector(){return {focus(){},dataset:{}}},showModal(){},close(){},scrollIntoView(){},style:{}}
vm.runInNewContext(scripts+`
const setInput=(name,value)=>fields['#'+name]={value}
const fresh=()=>{
 const g=seed();delete g.demo
 db.goals=[g];db.id=g.id;db.welcome=false;db.use=false;pending={}
 g.events=[];g.status='active';g.act.date=day(1);g.act.time='09:30'
 g.act.need='';g.act.checked=true;g.act.fixed=false
 delete g.act.ifThen;delete g.hold;delete g.slot;delete g.help;delete g.remaining
 return g
}
const receipt=(g,id,operation,kind,data,source=null)=>{
 const r={id,operation,module:Number(operation.split('.')[0]),recordId:'row-'+id,at:Date.now(),
   text:'专项结果',next:data.change||data.response||'',title:'核对原记录',kind,data,source}
 assert.ok(addWork(workCtx(g),r))
 return g.events[0]
}
const attempt=g=>{
 g.status='blocked'
 log('遇到阻碍','练习','',{result:true,observed:'模拟测试未达标',did:true})
 return receipt(g,9,'42.2','review',{choice:'adjust',observed:'独立练习卡在第 2 题',prior:'通读章节',
   change:'先做例题',check:'隔天复做一次',note:'私下备注不得复制'})
}
let g=fresh(),e=attempt(g),old=g.act.id
const alias='pathV2:42.3@9'
assert.equal(workLocalSource(g,'42.3',guideAvailability(g)),9)
assert.ok(workSourcePublic(g,e.transfer))
assert.equal(guideCommand(g,'42.3',guideAvailability(g)),alias)
assert.equal(workLocalSource(g,'8.2'),null)
route('workView:9')
assert.ok(D.innerHTML.includes(alias))
route(alias)
for(const s of ['独立练习卡在第 2 题','先做例题','隔天复做一次','返回原结果'])assert.ok(D.innerHTML.includes(s),s)
assert.ok(!D.innerHTML.includes('私下备注不得复制'))
route('workView:9')
assert.equal(g.act.id,old);assert.equal(g.events.length,2)
assert.equal(workGet(9).id,e.id)
route(alias)
setInput('pathX','第 2 题未通过');setInput('pathY','只练第 2 题');setInput('pathTest','隔天独立做对')
route('pathV2Preview')
assert.ok(D.innerHTML.includes('只练第 2 题'))
route('pathV2Back')
assert.ok(D.innerHTML.includes('第 2 题未通过'))
route('pathV2Preview')
for(const [key,value] of Object.entries({am:'15',af:'',an:g.act.name,ad:day(1),at:'09:00',ap:'',req:''}))setInput(key,value)
route('pathV2Apply')
assert.equal(fields['#af'].value,'只练第 2 题')
assert.equal(g.events.length,2)
e.withdrawn=true
route('saveAction')
assert.equal(g.act.id,old)
delete e.withdrawn
route('saveAction')
assert.notEqual(g.act.id,old)
assert.equal(g.act.first,'只练第 2 题')
assert.equal(g.experiments[0].source,e.id)
assert.equal(g.experiments[0].test,'隔天独立做对')
const saved=g.events.find(t=>t.operation==='42.3')
assert.equal(saved.source,e.id)
assert.equal(saved.fromAction,old)
assert.equal(g.events.find(t=>t.id===saved.source).transfer.recordId,'row-9')
assert.equal(workLocalSource(g,'42.3'),null)
assert.equal(e.transfer.data.change,'先做例题')
console.log('PASS specialist → editable next experiment → confirmed action retaining original record and changed plan')
// Stored references are resolved again at each transition. No caller can
// attach a different receipt by changing a URI or passing a private ancestor.
for(const mutate of [
 (g,e)=>e.withdrawn=true,(g,e)=>e.objectId='other',(g,e)=>e.stage='other',
 (g,e)=>e.actionName='other',(g,e)=>e.act='other',(g,e)=>e.rev++,
 g=>g.status='wait',g=>g.status='paused',g=>g.sourceWarning='原目标已更新',
 (g,e)=>e.transfer.data.choice='exit',(g,e)=>e.transfer.data.choice='pause',
 (g,e)=>e.chain=[44,42],(g,e)=>e.transfer.source=999,(g,e)=>e.transfer.source=9,
 g=>log('修改行动','改换做法')
]){
 g=fresh();e=attempt(g)
 mutate(g,e)
 assert.equal(workLocalSource(g,'42.3'),null,String(mutate))
 route(alias)
 assert.equal(pending.pathV2,undefined)
}
g=fresh()
const privateEntry=receipt(g,8,'44.work','insight',{note:'不要共享'})
e=attempt(g);e.transfer.source=privateEntry.transfer.id
assert.ok(!workSourcePublic(g,e.transfer))
const derivative=receipt(g,10,'46.7','review',{observed:'衍生细节',change:'不能直接使用'},9)
assert.ok(!workSourcePublic(g,derivative.transfer))
assert.ok(!/不要共享|衍生细节|不能直接使用/.test(guideContext(g)))
assert.equal(workLocalSource(g,'42.3'),null)
g=fresh();e=attempt(g)
for(const bad of ['42.3@wrong','42.3@0','42.3@9@2','42.3@999','8.2@9','42.2@9','42.3@9007199254740993']){
 route('pathV2:'+bad);assert.equal(pending.pathV2,undefined,bad)
}
route(alias)
e.transfer.data.change='新的改法'
route('pathV2Preview')
assert.equal(pending.pathV2.f,undefined)
console.log('PASS scoped receipts, private sources, cancellation, stale plans and changed native payloads')

// Unadopted proposals are manually editable but never AI-routed as evidence.
g=fresh();e=receipt(g,10,'25.work','cue',{when:'准备刷手机',response:'合上手机'})
assert.equal(workLocalSource(g,'8.2'),null)
route('workView:10');assert.ok(D.innerHTML.includes('pathV2:8.2@10'))
route('pathV2:8.2@10')
assert.ok(D.innerHTML.includes('准备刷手机'))
setInput('pathX','九点拿起手机');setInput('pathY','先打开题库')
route('pathV2Preview');assert.equal(g.act.ifThen,undefined)
route('pathV2Apply')
assert.equal(g.act.ifThen.response,'先打开题库')
assert.equal(g.events[0].source,e.id)
assert.equal(g.events[0].appliedReceipt,10)
assert.ok(g.events[0].chain.includes(25)&&g.events[0].chain.includes(8))
assert.equal(e.transfer.data.response,'合上手机')
assert.ok(!g.events.some(t=>t.result))

g=fresh();e=receipt(g,11,'33.2','plan',{prediction:'不看答案就完全做不出',change:'独立试做一题',check:'是否独立做对'})
assert.ok(workReceiptOps(g,e.transfer).includes('47.2'))
route('workView:11');assert.ok(D.innerHTML.includes('pathV2:47.1@11'))
route('pathV2:47.1@11')
setInput('pathX','不看答案就完全做不出');setInput('pathY','独立列出一个公式');setInput('tryCue','')
route('pathV2Preview')
assert.equal(draftHelp.origin,e.id)
assert.equal(draftHelp.pool[0].test,'是否独立做对')
setInput('tryStep','只做一题');setInput('tryCheck','自己写出公式')
route('pathV2Use')
assert.equal(g.help.origin,e.id)
assert.equal(g.events.find(t=>t.operation==='47.1').source,e.id)
assert.equal(g.help.step,'只做一题')
console.log('PASS will training → editable cue; belief experiment → concrete attempt with provenance')

g=fresh();e=receipt(g,12,'37.tree','condition',{need:'报考省份',status:'pending',proof:'考试院公告'})
assert.equal(workLocalSource(g,'46.2'),12)
route('pathV2:46.2@12')
assert.ok(D.innerHTML.includes('报考省份'))
assert.ok(!g.events.some(t=>t.result))
g=fresh();e=receipt(g,13,'35.1','plan',{prior:'通读',change:'复做错题',check:'隔天能否想起'})
route('workView:13');assert.ok(D.innerHTML.includes('pathV2:35.2@13'))
for(const field of ['af','ap']){
 g=fresh();attempt(g)
 e=receipt(g,14,'35.1','plan',{reviewId:'row-9',trialId:'row-14',change:'独立做题',check:'能否不用提示做对',when:day(2)+' 10:30'},9)
 route('workNew:14')
 assert.equal(v('ad'),day(2));assert.equal(v('at'),'10:30')
 assert.equal(v('ap'),'能否不用提示做对')
 setInput('an',g.act.name);setInput(field,'我另有想法');route('saveAction')
 assert.equal(g.act.trialSource,undefined)
 assert.equal(workPreviousTrial(g,14),null)
}
g=fresh();attempt(g)
e=receipt(g,14,'35.1','plan',{reviewId:'row-9',trialId:'row-14',change:'独立做题',check:'能否不用提示做对',when:'下周一上午'},9)
assert.equal(workLocalSource(g,'35.2'),null)
assert.deepEqual(Array.from(workReceiptOps(g,e.transfer)),['46.7'])
route('workNew:14')
assert.equal(fields['#af'].value,'独立做题')
assert.equal(v('ad'),'');assert.equal(v('at'),'')
assert.equal(v('ap'),'能否不用提示做对')
setInput('ad',day(1));setInput('at','09:00')
setInput('an',g.act.name)
route('saveAction')
assert.equal(g.act.previous,e.act)
assert.equal(g.experiments[0].source,e.id)
assert.equal(g.experiments[0].test,'能否不用提示做对')
assert.equal(workGet(14),undefined)
assert.equal(workPreviousTrial(g,14).id,e.id)
assert.ok(workDesk(g).includes('handoff:46.7@14'))
const count=calls.length
for(const invalid of ['35.1@14','46.7@9','46.7@0','46.7@invalid','46.7@14@9']){
 route('handoff:'+invalid)
 assert.equal(calls.length,count,invalid)
}
route('handoff:46.7@14')
assert.equal(calls.length,count+1)
assert.equal(calls.at(-1).operation,'46.7')
assert.equal(calls.at(-1).source,14)
assert.equal(calls.at(-1).action,g.act.id)
assert.ok(!('observed' in calls.at(-1)))
for(const [key,value] of Object.entries({stage:'其他阶段',objectId:'其他对象',withdrawn:true,rev:g.rev+1,actionName:'',act:'无关行动'})){
 const saved=e[key];e[key]=value;assert.equal(workPreviousTrial(g,14),null,key);e[key]=saved
}
const reply=receipt(g,15,'46.7','review',{reviewId:'row-9',trialId:'row-14',feedbackSaved:true,feedback:'pending'},14)
assert.equal(reply.source,e.id)
assert.equal(workPreviousTrial(g,14).id,e.id)
assert.ok(!g.experiments[0].feedback)
const final=receipt(g,16,'46.7','review',{reviewId:'row-9',trialId:'row-14',feedbackSaved:true,feedback:'helped',observed:'做对了'},14)
assert.equal(g.experiments[0].feedback,'有帮助 · 做对了')
assert.equal(g.experiments[0].trialFeedback,final.id)
assert.equal(workPreviousTrial(g,14),null)
assert.ok(!workDesk(g).includes('handoff:46.7@14'))
console.log('PASS tree prerequisite, change trial and exclusive one-step link to evidence feedback')
`,{assert,fields,calls,console,GoalHost:{postMessage(m){calls.push(JSON.parse(m))}},document:{addEventListener(){},querySelector(s){return fields[s]||(['#app','#bar','#bottom','#dlg','#toast','#error'].includes(s)?stub:null)}},setInterval(){},setTimeout(){},clearTimeout(){}})
