// Run with node test-integration.cjs. Only use a sandbox, never the user's local records.
const pre=require('fs').readFileSync('test/goal_action/verify-flow.cjs','utf8').split('vm.runInNewContext(script+')[0]
new Function('require','checks',pre+"vm.runInNewContext(script+'\\n'+checks,globals)")(require,`
function input(o){for(const [k,v] of Object.entries(o))fields['#'+k]={value:String(v)}}
function reset(){
 let g=seed();db.goals=[g];db.id=g.id;db.use=true;pending={};draftHelp=null;bridge=null
 for(let k in fields)delete fields[k]
 return g
}
let g=reset()
const kinds={},data={x:'现状',y:'做法',rule:'通勤不超过30分钟',mode:'verify',mins:12,via:'材料',test:'复现',at:'00:20',date:day(2),buffer:10}
assert.equal(inventory.filter(r=>r.to).length,53);assert.equal(Object.keys(practices).length,53)
for(const r of inventory){
 g=reset();const i=r.id
 const b=receive(i,i===60?{...data,y:40}:data,g)
 if(!r.to){assert.equal(b,null);continue}
 assert.ok(b&&b.dest===r.to,r.name);assert.equal(b.ids[1],r.to)
 const saved=r.to;r.to=0;assert.equal(receive(i,data,g),null);r.to=saved
 startPractice(i)
 input({bx:'继续的理由',by:i===60?40:'下一步',bound:data.rule,leadMode:'verify',arrDay:data.date,arrAt:data.at,margin:10,maxTime:10,btest:'观察结果',way:'下一步'})
 previewBridge();assert.equal(bridge.kind,b.kind,r.name)
 if(b.kind==='plan')assert.ok(pending.routes[0].checkRule||pending.routes[0].need||i===45)
 else {
  input({exp:'',actual:'',af:'',ap:''})
  applyBridge()
  switch(b.kind){
  case 'trial':assert.ok(draftHelp.pool[0].step&&draftHelp.pool[0].test);break
  case 'experience':assert.match(pending.routes[0].first,/下一步/);break
  case 'time':assert.equal(g.act.time,'23:30');break
  case 'first':assert.ok(g.events[0].chain);break
  case 'goal':assert.equal(g.standard,'下一步');break
  case 'gap':case 'review':assert.ok(v('actual'));break
  case 'experiment':assert.equal(v('af'),'下一步');break
  case 'evidence':assert.equal(bridge.id,40);break
  default:assert.fail('missing handler')
  }
 }
 kinds[b.kind]=(kinds[b.kind]||0)+1
 assert.ok(!isClosed(g));assert.equal(counts(g),1)
}
console.log('PASS 53 receiver drafts',kinds)
g=reset()
const scopes=helpGroups.flatMap(h=>h[1])
const extract=k=>constrainedList({picks:[k]},g,[]).map(m=>[m.title,m.step,m.test])
const before=scopes.map(extract),backup=inventory.map(r=>r.to)
inventory.forEach(r=>r.to=0)
const changed=scopes.filter((k,i)=>JSON.stringify(before[i])!==JSON.stringify(extract(k)))
inventory.forEach((r,i)=>r.to=backup[i])
console.log('Changed actual proposals/verification when links removed',changed)
assert.equal(changed.length,9)
for(let k of scopes){const r=inventory[originFor[k]-1],save=r.to;r.to=0;assert.notDeepEqual(extract(k),before[scopes.indexOf(k)]);r.to=save}
for(const [status,expect] of [['reject','reject'],['unknown','uncertain'],['met','next']]){
 g=reset();let old=g.rev
 startPractice(51);input({bx:'争取项目经验',by:'保留休息',bound:data.rule,leadMode:'compare',maxTime:12})
 previewBridge();assert.equal(g.rev,old);let c=pending.routes[0];assert.equal(c.name,'先比较两个备选')
 assert.equal(c.mins,12);assert.match(c.hint,/30分钟/)
 draftPlan(0);input({route:c.name,steps:c.items.join('\\n'),an:c.first,af:c.hint,ap:c.proof,am:12,ad:day()})
 adopt();assert.equal(g.policy.rule,data.rule);assert.equal(g.act.checkRule,data.rule);assert.equal(g.rev,old+1)
 assert.ok(g.events.some(e=>e.chain?.join(',')==='51,48,9'))
 fields['#outcomes .on']={dataset:{go:'out:0'},textContent:'做完了'};fields['#also']={checked:true}
 input({conditionState:status,obs:'实测'});saveResult()
 assert.equal(stateOf(g),expect);assert.equal(g.steps[0].done,status==='met')
 assert.ok(actualLinks(g).includes(data.rule))
}
g=reset();const original=g.act.id
for(let id of [60,8]){
 startPractice(id);input({bx:'闹钟响',by:id===60?45:'双脚落地',arrDay:day(2),arrAt:'09:00',margin:15})
 previewBridge();applyBridge()
}
assert.equal(g.act.id,original);assert.equal(g.act.time,'08:00');assert.match(g.act.first,/双脚落地/);assert.equal(counts(g),1)
for(const state of ['absent','unused','miss','help']){
 const e={id:'event',did:true,observed:'观察',note:''}
 input({cueResult:state})
 cueFeedback(g,g.act,e)
 assert.equal(Boolean(e.failedCue),state==='miss')
 assert.equal(Boolean(e.learning),state==='help')
}
assert.equal(g.act.travel.travel,'45')
assert.equal(g.act.ifThen.when,'闹钟响')
console.log('PASS trigger absent, unused, miss, helpful, keep arrival and movement together')
g=reset()
startPractice(34)
input({bx:'临时写',by:'先列三项',btest:'能否完整写出三项',af:'',ap:''})
previewBridge();applyBridge();input({an:'写复现步骤',am:'10',ad:day()});saveAct()
assert.equal(g.experiments[0].appliedTo,g.act.id)
fields['#outcomes .on']={dataset:{go:'out:0'},textContent:'做完了'};fields['#also']={checked:false}
input({obs:'完成了三项',evalChange:'有帮助'});saveResult()
const e=g.events.find(e=>e.learning);assert.ok(e)
input({lessonWhen:'同类报告',lessonDo:'先列三项',lessonTest:'能否写出三项'})
rememberEvidence(e.id,true);assert.equal(eligibleTips(g).length,1)
for(let other of [{id:'other'},{rev:g.rev+1},{at:3}])assert.equal(eligibleTips({...g,...other}).length,0)
reapplyLesson(g.lessons[0].id,'applyLesson')
input({an:'写第二份报告',am:10,ad:day()});saveAct();input({obs:'没有改善',evalChange:'没有帮助'})
saveResult();assert.equal(eligibleTips(g).length,0)
console.log('PASS conditional routing, shared task, clock + interruption, experiment, scope isolation and withdrawal')
`)
