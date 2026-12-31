// Tests exact capability selection based on the real goal state and receipts.
const fs=require('node:fs')
const pre=fs.readFileSync('test/goal_action/verify-flow.cjs','utf8').split('vm.runInNewContext(script+')[0]
new Function('require','checks',pre+"vm.runInNewContext(script+'\\n'+checks,globals)")(require,`
const fresh=()=>{
 const g=seed();delete g.demo;g.status='active';g.act.date=day(2);g.act.time='09:00';
 g.act.fixed=false;g.act.need='';g.act.checked=true;delete g.act.ifThen;
 delete g.slot;delete g.hold;delete g.remaining;delete g.help;g.events=[];
 db.goals=[g];db.id=g.id;pending={};return g
}
const check=(g,state,expected)=>{
 const x=workStage(g)
 assert.equal(x.key,state);assert.deepEqual(Array.from(x.ops),expected)
 for (const k of x.ops) assert.ok(workTitles[Number(k.split('.')[0])])
}
let g=fresh()
check(g,'ready',[])
g.act.ifThen={when:'闹钟响',response:'坐起',text:'坐起'}
check(g,'ready',['8.work','9.2'])
g=fresh();g.act.need='报名资格';g.act.checked=false
check(g,'prereq',['37.tree','49.2'])
assert.deepEqual(Array.from(workReceiptOps(g,{module:37,operation:'37.tree',kind:'condition',data:{status:'pending'}})),['49.2'])
assert.deepEqual(Array.from(workReceiptOps(g,{module:49,operation:'49.8',kind:'fact',data:{observed:'尚未开放报名'}})),[])
g=fresh();g.hold={key:'decision',act:g.act.id}
check(g,'decision',['51.3','11.work'])
g=fresh();g.hold={key:'capacity',act:g.act.id}
check(g,'capacity',['29.work','59.2'])
g=fresh();g.hold={key:'window',act:g.act.id}
check(g,'window',['37.tree','49.2'])
g=fresh();g.status='wait'
check(g,'wait',[])
g=fresh();g.status='paused'
check(g,'paused',[])
g=fresh();g.status='blocked'
g.events=[{id:'f',act:g.act.id,rev:g.rev,stage:g.steps[g.at].name,kind:'试过了没成功',result:true,did:true,observed:'实际未达标',objectId:fulfillment(g).objectId}]
check(g,'attempted',['42.2','35.1'])
assert.deepEqual(Array.from(workReceiptOps(g,{module:22,operation:'22.work',kind:'fact',data:{}})),['42.2','46.7'])
assert.deepEqual(Array.from(workReceiptOps(g,{module:42,operation:'42.2',kind:'review',data:{}})),['35.1','48.6'])
g=fresh()
assert.deepEqual(Array.from(workReceiptOps(g,{module:22,operation:'22.work',kind:'fact',data:{}})),[])
g.status='wait'
assert.equal(workFollow({module:49,operation:'49.2',data:{actionState:'READY'}}),'')
g=fresh();g.slot={act:g.act.id,objectId:fulfillment(g).objectId,block:'past'}
g.hold={key:'capacity',act:g.act.id}
check(g,'capacity',['29.work','59.2'])
g=fresh()
assert.deepEqual(Array.from(workReceiptOps(g,{module:48,operation:'48.5',kind:'first',next:'打开报名页面'})),[])
assert.deepEqual(Array.from(workReceiptOps(g,{module:8,operation:'8.work',kind:'cue'})),['9.2'])
g.hold={key:'declined',act:g.act.id}
check(g,'declined',['48.6','49.2'])
assert.deepEqual(Array.from(workReceiptOps(g,{module:22,kind:'fact'})),['48.6'])
g=fresh();g.slot={act:g.act.id,objectId:fulfillment(g).objectId,block:'past'}
check(g,'window',['37.tree','49.2'])
assert.equal(workStage(g).cmd,'flow:slot')
console.log('PASS state-driven exact capability recommendations, native receipt routing, closed windows, waiting and no redundant exercises')
const catalog=goalPathways.operations(), relations=catalog.map(o=>goalPathways.relation(o.key))
assert.equal(catalog.length,291)
assert.equal(relations.filter(x=>x).length,291)
assert.equal(relations.filter(x=>x.route==='return').length,39)
assert.equal(relations.filter(x=>x.route==='native'||x.route==='local').length,252)
for(const o of catalog){
 const r=goalPathways.relation(o.key)
 if(r.route==='return'){assert.ok(o.to===64||o.key==='42.6');continue}
 const dst=goalPathways.describe(r.targetKey)
 assert.ok(dst,o.key)
 assert.equal(dst.id,o.to,o.key)
 if(r.route==='native')assert.ok(workExact(dst),r.targetKey)
}
assert.equal(goalPathways.relation('36.2').targetKey,'9.2')
assert.equal(goalPathways.relation('42.3').targetKey,'35.2')
assert.equal(goalPathways.relation('42.6').route,'return')
assert.equal(goalPathways.relation('46.7').targetKey,'42.2')
g=fresh()
let event=recordBridge(g,{op:'36.2',ids:[36,9],label:'具体操作',act:g.act.id},'先写用例','')
assert.equal(event.operation,'36.2');assert.equal(event.intendedReceiver,'9.2')
assert.equal(goalPathways.continueApplied(g,event).targetKey,'9.2')
g.rev+=1
assert.equal(goalPathways.continueApplied(g,event),null)
g=fresh();event=recordBridge(g,{op:'46.7',ids:[46,42],label:'证据',act:g.act.id},'已读','')
assert.equal(goalPathways.continueApplied(g,event),null) // no real observation
g=fresh();let receipt={id:100,module:36,operation:'36.2',kind:'first',next:'写用例'}
assert.equal(workExactContinuation(g,receipt),null)
g.events.push({appliedReceipt:100})
assert.equal(workExactContinuation(g,receipt),'9.2')
g.hold={key:'capacity',act:g.act.id}
assert.equal(workExactContinuation(g,receipt),null)
console.log('PASS 291 operation-to-operation or state return relations, actual operation trail, stale/unknown guard and receipt adoption')

`)

// Embedded WebView: tapping an exact catalogue operation reaches the existing
// native work port without displaying a duplicate JavaScript practice form.
const vm=require('node:vm'),assert=require('node:assert/strict')
const asset=x=>fs.readFileSync('assets/goal_action/'+x,'utf8')
const source=Array.from(asset('index.html').matchAll(/<script src="([^"]+)"/g),m=>asset(m[1])).join('\n')
const calls=[], fields={}, stub={addEventListener(){},querySelector(){return {focus(){}}},style:{},showModal(){},close(){},scrollIntoView(){}}
const env={document:{querySelector:s=>fields[s]||stub,addEventListener(){}},fields,stub,calls,assert,console,GoalHost:{postMessage(m){calls.push(JSON.parse(m))}},setInterval(){},setTimeout(){},clearTimeout(){}}
vm.runInNewContext(source+`
let g=seed();g.demo=false;g.status='active';g.act.date=day(2);g.act.fixed=false;g.act.need='';g.act.checked=true
db.goals=[g];db.id=g.id
const before=JSON.stringify(g)
route('pathV2:36.2')
const call=calls.find(x=>x.cmd==='work')
assert.ok(call)
assert.equal(call.operation,'36.2')
assert.equal(call.goal,g.id)
assert.equal(call.action,g.act.id)
assert.equal(call.module,36)
assert.equal(JSON.stringify(g),before)
console.log('PASS actual WebView request to existing concept practice specialist port; no duplicate plan or write')
const exact=goalPathways.targets()
assert.equal(exact.length,81)
const selected=[]
doWork=async key=>{selected.push(key)}
db.use=true
for(const op of exact){
 const old=selected.length
 pathDispatch('pathV2',op.key)
 assert.equal(selected.length,old+1,op.key+' should enter original specialist directly')
 assert.equal(selected.at(-1),workOpKey(op))
}
console.log('PASS exact dispatch for all 81 existing specialist routes (native writes not simulated)')
`,env)

const aiCalls=[], aiFields={}, aiStub={addEventListener(){},querySelector(){return {focus(){}}},style:{},showModal(){},close(){},scrollIntoView(){}}
const aiEnv={document:{querySelector:s=>aiFields[s]||aiStub,addEventListener(){}},calls:aiCalls,fields:aiFields,stub:aiStub,assert,console,GoalHost:{postMessage(m){aiCalls.push(JSON.parse(m))}},setInterval(){},setTimeout(){},clearTimeout(){}}
vm.runInNewContext(source+`
const g=seed();g.demo=false;g.status='active';g.act.date=day(2);g.act.fixed=false;g.act.need='';g.act.checked=true
db.goals=[g];db.id=g.id;db.use=true
const row={operationId:'36.2',alternativeId:'26.3',phase:'current',problem:'不会写用例',condition:'缺少操作技能',reason:'拆解实际动作',difference:'不同于情境练习',next:'写出第一个测试动作'}
const valid=aiOperationChoices([row,{...row,operationId:'999.1'},row,{...row,operationId:'49.2',alternativeId:'999.1'}, {...row,operationId:'49.2',alternativeId:'',phase:'possible'}])
assert.deepEqual(Array.from(valid,x=>x.operationId),['36.2','49.2'])
suggestion={mode:'current',operationScope:aiOperationScope(g),recommendations:valid}
assert.match(aiCapabilitySection('current',valid,{status:'JEV',answers:{'cap_36.2':{score:.75,confidence:.6}}}),/JEV适用性复核 75/)
const n=calls.length
chooseAICapability('49.2') // hypothetical future cannot be opened as present by model
assert.equal(calls.length,n)
g.act.first='changed';chooseAICapability('36.2');assert.equal(calls.length,n)
suggestion.operationScope=aiOperationScope(g)
g.hold={act:g.act.id,key:'capacity'}
suggestion.operationScope=aiOperationScope(g)
chooseAICapability('36.2');assert.equal(calls.length,n)
delete g.hold;suggestion.operationScope=aiOperationScope(g)
chooseAICapability('36.2')
assert.equal(calls.at(-1).cmd,'work')
assert.equal(calls.at(-1).operation,'36.2')
g.act.need='报名资格';g.act.checked=false
const tree={...row,operationId:'37.tree',alternativeId:'49.2',problem:'资格未知'}
assert.equal(aiOperationChoices([tree]).length,1)
assert.equal(aiAllowed(g,'37.tree'),true)
assert.notEqual(aiDescribe('37.1').title,aiDescribe('37.tree').title)
suggestion={mode:'current',operationScope:aiOperationScope(g),recommendations:[tree]}
workBusy=false
chooseAICapability('37.tree')
assert.equal(calls.at(-1).cmd,'work')
assert.equal(calls.at(-1).operation,'37.tree')
booted=true;db.welcome=false;let linked=false,preview
const q='报名资格尚未核实'
const originalAsk=askOptions
askOptions=(mode,draft)=>{linked=mode==='current';preview=draft}
fields['#question']={value:q}
serviceRoute('problemForGoal','')
assert.ok(linked);assert.match(preview,/报名资格尚未核实/);assert.match(preview,/目标：/)
askOptions=originalAsk
console.log('PASS standalone problem can explicitly opt into existing goal adviser, without sending or altering goal')
console.log('PASS AI catalogue validation, conditional predictions, JEV score display, stale/blocked guards and user-selected exact native operation')
`,aiEnv)

// Whole-journey opt-in, global re-ranking after a real result; no repeated
// model call for unchanged state, stale results never open a specialist.
const flowEnv={...aiEnv,calls:[],GoalHost:{postMessage(){}}}
const flow=vm.runInNewContext(source+`
(async()=>{
 const g=seed();delete g.demo;g.act.date=day(2);g.act.fixed=false;g.act.need='';g.act.checked=true
 db.goals=[g];db.id=g.id;db.welcome=false;db.use=true;booted=true
 let requests=[],resolve
 invoke=(cmd,args)=>{requests.push({cmd,args});return new Promise(r=>resolve=r)}
 guideTick(g);assert.equal(requests.length,0)
 guideStates.set(g.id,{scope:null,running:false,result:null,error:false})
 const first=guideTick(g);assert.equal(requests.length,1);assert.equal(requests[0].cmd,'guide')
 await guideTick(g);assert.equal(requests.length,1)
 g.events.unshift({id:'actual',act:g.act.id,rev:g.rev,kind:'实际观察',observed:'报名资格不符合'})
 const prior=resolve;prior({decision:'过时建议',recommendations:[]});await first
 assert.equal(requests.length,2);assert.match(requests[1].args.question,/报名资格不符合/)
 const prerequisite={operationId:'37.tree',alternativeId:'49.2',phase:'current',problem:'缺资格',condition:'前提有疑问',reason:'核实官方规则',difference:'真实前提和假设检验不同',next:'核对资格'}
 resolve({decision:'先核实可替代条件',recommendations:[prerequisite]})
 await Promise.resolve();await Promise.resolve()
 assert.equal(guideStates.get(g.id).result.decision,'先核实可替代条件')
 assert.equal(guideStates.get(g.id).result.recommendations[0].operationId,'37.tree')
 await guideTick(g);assert.equal(requests.length,2)
 // On the same goal, the returned observation changes the recommendation.
 g.events.unshift({id:'open',act:g.act.id,rev:g.rev,kind:'实际观察',observed:'资格确认且报名开放'})
 const next=guideTick(g);assert.equal(requests.length,3);assert.match(requests[2].args.question,/资格确认且报名开放/)
 resolve({decision:'直接提交并保存回执',recommendations:[]});await next
 assert.equal(guideStates.get(g.id).result.decision,'直接提交并保存回执')
 assert.equal(guideStates.get(g.id).result.recommendations.length,0)
 assert.equal(aiAllowed(g,'37.tree'),false)
 g.status='paused';await guideTick(g);assert.equal(requests.length,3)
 g.status='active';guideStates.delete(g.id);await guideTick(g);assert.equal(requests.length,3)
 console.log('PASS continuous guide opts in, re-ranks on real record, discards stale advice, skips unchanged and paused context')
})()
`,flowEnv)
flow.catch(e=>{console.error(e);process.exitCode=1})
