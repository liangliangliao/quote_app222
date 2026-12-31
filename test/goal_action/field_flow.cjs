// Exercise the WebView bridge in memory with a real action and native stubs.
const vm=require('node:vm'),assert=require('node:assert/strict'),fs=require('node:fs')
const asset=x=>fs.readFileSync('assets/goal_action/'+x,'utf8')
const script=Array.from(asset('index.html').matchAll(/<script src="([^"]+)"/g),x=>asset(x[1])).join('\n')
const calls=[], fields={}, stub={addEventListener(){},querySelector(){return {focus(){}}},style:{},showModal(){},close(){},scrollIntoView(){}}
const env={document:{querySelector:s=>fields[s]||stub,addEventListener(){}},fields,stub,calls,assert,console,GoalHost:{postMessage(m){calls.push(JSON.parse(m))}},setInterval(){},setTimeout(){},clearTimeout(){}}
vm.runInNewContext(script+`
const fixture=seed();fixture.demo=false
db.goals=[fixture];db.id=fixture.id
const actor=fixture.act
actor.ifThen={when:'分心',response:'重读目标'}
const ev={id:'e',what:actor.name,rev:1,act:actor.id,result:true,did:true,kind:'做了一部分'}
fieldSnapshot(fixture,actor,ev)
actor.ifThen.response='重新安排'
assert.equal(ev.fieldAction.ifThen.response,'重读目标')
fixture.events.unshift(ev)
const context=fieldContext(fixture)
const snapshot={token:'v1',publish:true,feedback:[],different:[],removed:[],cue:'分心',response:'重读目标'}
fieldPanel(context,snapshot)
assert.match(stub.innerHTML,/生成 WOOP 行动卡/)
assert.match(stub.innerHTML,/生成行动心理计划/)
const before=calls.length
route('fieldV2:publish')
assert.equal(calls.length,before)
fields['#field_card']={checked:true}
route('fieldV2:publish')
const send=calls.at(-1)
assert.equal(send.cmd,'fieldV2')
assert.equal(send.op,'publish')
assert.equal(send.confirm,true)
assert.equal(send.plan,false)
assert.equal(send.card,true)
assert.equal(send.token,'v1')
assert.equal(send.action,actor.id)
fieldPanel(fieldContext(fixture,'e'),{...snapshot,at:Date.now(),did:false,actual:'还没有开始',what:'行动',cardActive:true})
assert.doesNotMatch(stub.innerHTML,/写入行为观察/)
assert.match(stub.innerHTML,/WOOP 日志/)
const selected={source:'行为观察',key:'record-03',at:Date.now(),text:'第一份报告 <script> 仅完成一半',change:''}
fieldPreview(context,selected)
assert.doesNotMatch(stub.innerHTML,/<script>/)
fixture.rev++
route('fieldV2:accept')
assert.ok(!fixture.events.some(e=>e.v2Import))
fixture.rev--
fieldPreview(context,selected)
draw=()=>{}
route('fieldV2:accept')
fieldPreview(context,selected)
route('fieldV2:accept')
assert.equal(fixture.events.filter(e=>e.v2Import).length,1)
assert.equal(fixture.status,'active')
assert.equal(fixture.act.id,actor.id)
assert.ok(!fixture.acceptance)
fixture.demo=true
assert.equal(fieldTools(fixture),'')
assert.equal(fieldResultTools(fixture,ev),'')
console.log('PASS native bridge opt-in, preview, edited action, deduplication, scope and real-world outcome boundaries')
`,env)
