// Run all three Node regression suites from the repository root.
const fs = require('node:fs')
const pre=fs.readFileSync('test/goal_action/verify-flow.cjs','utf8').split('vm.runInNewContext(script+')[0]
new Function('require','checks',pre+"vm.runInNewContext(script+'\\n'+checks,globals)")(require,`
const input=d=>{for(const k in d)fields['#'+k]={value:d[k]}}
function fresh(){
  const g=seed();delete g.demo;g.act.checkRule='30min';g.policy={rule:'30min'}
  g.standard='offer；arrival'; g.act.name='Check place'; g.act.time='09:00'
  g.act.fixed=true; g.act.need='confirmation';g.act.checked=true
  g.act.ifThen={when:'alarm',response:'sit',text:'alarm→sit'}
  g.act.first=g.act.ifThen.text
  db.goals=[g];db.id=g.id;pending={};return g
}
let g=fresh()
const reschedule=()=>{
  input({an:g.act.name,af:g.act.first,ad:day(2),at:'10:30',am:'20',req:g.act.need})
  fields['#fixed']={checked:true}
  route('saveAction')
}
route('editAct');reschedule()
assert.equal(g.act.checked,false)
assert.equal(stateOf(g),'prereq')
g=fresh()
g.status='blocked';route('retry');reschedule()
assert.equal(g.act.ifThen.response,'sit')
assert.equal(g.act.checkRule,'30min')
assert.equal(g.act.checked,false)
g=fresh();g.status='wait';route('follow');reschedule()
assert.equal(g.act.checkRule,'30min')
assert.equal(stateOf(g),'wait')
g=fresh();g.act.date=day(-1);assert.equal(stateOf(g),'window')
route('start');assert.ok(!g.act.started)
g=fresh()
const other=structuredClone(g);other.id='another';db.goals.push(other)
assert.equal(collisions(g.act,g.id).length,1)
other.status='paused';assert.equal(collisions(g.act,g.id).length,0)
g.status='next';g.act.decision='reject'
input({outcome:'applied'});fields['#reached']={checked:true}
route('finishGoal');assert.notEqual(g.status,'done')
input({criterion0:'offer received',criterion1:'checked in',criterion2:'20min'})
route('finishGoal');assert.notEqual(g.status,'done')
input({alternative:'another site'});route('finishGoal')
assert.equal(g.status,'done');assert.equal(g.acceptance.rows.length,3)
g=fresh()
const e=log('试过了没成功','未达标','',{result:true,did:true})
for(let i=0;i<2;i++){
 route('review:'+e.id);input({actual:'wrong format',chg:'validate first'});route('saveReview')
}
assert.equal(g.experiments.length,1)
assert.equal(g.events.filter(x=>x.kind==='复盘').length,1)
g=fresh()
g.status='paused'
route('start')
assert.ok(!g.act.started)
assert.ok(!launchers(g).includes('data-go="ask"'))
assert.ok(launchers(g).includes('data-go="one"'))
g=fresh()
const trial={appliedTo:g.act.id,feedback:'',change:g.act.first}
g.experiments.push(trial)
route('editAct');reschedule()
assert.equal(trial.appliedTo,g.act.id)
route('editAct')
input({an:g.act.name,af:'try something different',ad:day(3),at:'11:30',am:'20',req:g.act.need})
route('saveAction')
assert.ok(!trial.appliedTo)
assert.equal(workTitles.length,64)
for(let i=1;i<=63;i++){
 assert.ok(workTitles[i]&&workCmd(i).startsWith('handoff:'+i+'.'))
}
console.log('PASS paused plans, rescheduling, replaced trial isolation')
console.log('PASS edit, retry, follow-up, missed appointments, conflicts, proof and review deduplication')
`)
const drawer=fs.readFileSync('lib/main.dart','utf8')
const discover=fs.readFileSync('lib/pages/discover_page.dart','utf8')
const rows=JSON.parse(fs.readFileSync('assets/goal_action/links.js','utf8').split('const inventory=')[1].split('// Explicit')[0])
for(const {id,name} of rows){
  if(!(id<42?drawer:discover).includes("title: '"+name+"'"))throw Error(name)
  if(id>41&&discover.includes("'"+name+"' =>"))throw Error('obsolete home route for '+name)
}
if(drawer.includes('_openJourneyModule')||discover.includes('openForJourney')) throw Error('Generic page jump still active')
console.log('PASS 63 drawer/discovery names and exact operation destinations')
