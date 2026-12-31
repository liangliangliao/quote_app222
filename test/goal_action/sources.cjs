// Run from the repository root with node test/goal_action/sources.cjs
const vm = require('node:vm'), assert = require('node:assert/strict'), fs = require('node:fs')
const dir='assets/goal_action/'
const script=[...fs.readFileSync(dir+'index.html','utf8').matchAll(/<script src="([^"]+)"/g)]
 .map(m=>fs.readFileSync(dir+m[1],'utf8')).join('\n')
const stub=()=>({addEventListener(){},querySelector(){return {focus(){}}},showModal(){this.open=true},
 close(){this.open=false},scrollIntoView(){},style:{}})
const elements=Object.fromEntries(['app','bar','bottom','dlg','toast','error'].map(k=>['#'+k,stub()]))
const context={document:{addEventListener(){},querySelector(s){return elements[s]||null}},
 elements,setInterval(){},setTimeout(){},clearTimeout(){},assert,structuredClone,console,
 localStorage:{getItem(){},setItem(){}}}
const test=`
;(async()=>{
const g=goal()
delete g.demo
g.events=[];g.alerts=true
const r={key:'mentor-5',version:1,title:g.title,why:g.why,standard:g.standard,stepId:3,stepVersion:1,
 action:g.act.name,first:g.act.first,proof:g.act.proof}
sourceBound(g,r)
sourceRows=[r]
sourceImport(0)
assert.equal(db.goals.length,1)
assert.equal(g.alerts,true)
// A matching title with another ID must not merge records.
sourceRows=[{...r,key:'mentor-6'}]
sourceImport(0)
assert.equal(pending.source.key,'mentor-6')
assert.equal(g.origin,r.key)
close()
// Replacing a step can leave the goal version unchanged. Keep local means
// preserving the current action and suspending obsolete writes and reminders.
const oldAct=g.act
const newer={...r,stepId:8,action:'修改报告'}
sourceRows=[newer];sourceImport(0)
assert.equal(g.act,oldAct)
assert.equal(g.alerts,false)
assert.ok(g.sourceWarning)
sourceDispatch('srcV2Keep')
assert.equal(g.act,oldAct)
assert.equal(g.sourceBinding.act,'')
sourceCompare(g,newer)
sourceReview.replace=true
const next={...newer,stepId:9,action:'请同事复验'}
invoke=async()=>[next]
// Recheck at accept time. An intervening native change must not be overwritten.
await sourceRefresh(g,true)
assert.equal(g.act,oldAct)
assert.equal(sourceReview.row.stepId,9)
sourceReview.replace=true
await sourceRefresh(g,true)
assert.equal(g.act.name,next.action)
assert.equal(g.act.time,'')
assert.equal(g.rev,2)
assert.equal(g.sourceBinding.act,g.act.id)
assert.equal(g.sourceBinding.row.stepId,9)
const event=log('做完了',g.act.name,'回执',{result:true,observed:'收到结果'})
assert.equal(sourceEvent(g),event)
g.fulfil={objectId:'other'}
assert.equal(sourceEvent(g),null)
g.fulfil={objectId:''}
assert.equal(sourceEvent(g),event)
elements['#srcConfirm']={checked:false}
elements['#srcNote']={value:'已确认结果'}
let writes=0
invoke=async(cmd,msg)=>{
 assert.equal(cmd,'sourceFeedback')
 assert.equal(msg.stepId,9)
 assert.equal(msg.eventId,event.id)
 writes++
 return {state:'recorded',receipt:'mentor-9'}
}
await sendSourceFeedback(g,event.id)
assert.equal(writes,0)
elements['#srcConfirm'].checked=true
await sendSourceFeedback(g,event.id)
await sendSourceFeedback(g,event.id)
assert.equal(writes,1)
assert.equal(event.sourceReceipt,'mentor-9')
assert.equal(isClosed(g),false)
let reads=0
invoke=async()=>{reads++;return [{...next,stepId:11}]}
close()
await sourceWatch(g)
assert.equal(reads,0)
g.sourceBinding.watch=true
g.alerts=true
await sourceWatch(g)
assert.equal(reads,1)
assert.equal(g.alerts,false)
assert.ok(g.sourceWarning)
assert.equal(g.act.name,next.action)
g.sourceBinding.watch=false
sourceCompare(g,null)
sourceDispatch('srcV2Keep')
assert.equal(g.sourceWarning,undefined)
assert.equal(g.sourceBinding.act,'')
assert.equal(g.sourceBinding.watch,false)

console.log('PASS source identity, conflicts, step expiry, explicit adoption, object isolation and feedback')
})()
`
vm.runInNewContext(script+test,context).catch(e=>{console.error(e);process.exitCode=1})
