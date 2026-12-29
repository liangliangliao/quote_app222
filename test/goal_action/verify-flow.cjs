// Run with node verify-flow.cjs. Exercise the static prototype's state transitions without a network.
const vm = require('node:vm'), assert = require('node:assert/strict'), fs = require('node:fs')
const script = Array.from(fs.readFileSync('assets/goal_action/index.html','utf8').matchAll(/<script src="([^"]+)\.js"/g),m=>m[1]).map(n=>fs.readFileSync('assets/goal_action/'+n+'.js','utf8')).join('\n')
const fields={}, stub={addEventListener(){}, querySelector(){return {focus(){}}}, showModal(){},close(){},scrollIntoView(){},style:{}}
const storage={}
const globals={document:{addEventListener(){},querySelector(s){return fields[s]||(['#app','#bar','#bottom','#dlg','#toast','#error'].includes(s)?stub:null)}},setInterval(){},setTimeout(){},clearTimeout(){},assert,fields,structuredClone,console,localStorage:{getItem(k){return storage[k]},setItem(k,v){storage[k]=v}}}
vm.runInNewContext(script+`
const input=(name,value)=>{fields['#'+name]={value}}
const trial=(effect,note,idx=0)=>{
 const p=draftHelp.pool[idx];draftHelp.pick=idx;input('tryStep',p.step);input('tryCheck',p.test);input('tryCue','测试条件')
 useProposal();assert.ok(activeHelp(goal()))
 fields['#verdict .on']={textContent:effect}
 input('afterTry',note);evaluateHelp()
}
assert.equal(handoffs.length,63)
for(let i=0;i<63;i++){assert.ok(sourceList(handoffs[i][0]).includes(i+1));oldModule(i)}
for(const k of Object.keys(points)){pointInfo(k);assert.ok(sourceList(k).every(id=>sourceName(id)))}
for(const [title,branches] of helpGroups)for(const k of branches){
 block(k)
 assert.ok(draftHelp.pool.length>=3)
}
let g=goal()
const originalID=g.act.id
draftHelp={act:g.act.id,picks:['resource','mind'],fact:'要求不清楚',original:'要求不清楚'}
compareHelp()
assert.equal(draftHelp.pool[0].k,'resource')
trial('没起作用','岗位说明没写面试方式，需要找人确认。')
compareHelp()
assert.equal(draftHelp.pool[0].k,'people')
assert.equal(draftHelp.pool[0].target,'resource')
assert.match(draftHelp.pool[0].step,/线上面试/)
trial('解决了','已确定面试方式')
assert.equal(g.remaining.picks.join(','),'mind')
assert.equal(g.remaining.lastUpdate,'已确定面试方式')
compareHelp()
trial('解决了','愿意试试看')
releaseHelp()
assert.equal(g.act.id,originalID)
assert.equal(counts(g),1)
assert.equal(g.trials.length,3)
assert.equal(g.events.filter(e=>e.did).length,0)
assert.equal(waitingCase(g),null)
const outcome=(i,text,note)=>{
 fields['#outcomes .on']={dataset:{go:'out:'+i},textContent:text}
 fields['#also']={checked:false}
 input('obs',note);saveResult()
}
outcome(4,'还没开始','还没有发出申请')
assert.equal(g.events.filter(e=>e.did).length,0)
review()
input('actual','还没有发出申请');input('exp','投递一份');input('chg','先写一句');input('test','文档有内容')
saveReview()
const exp=g.experiments[0]
input('af','');input('ap','')
route('reviewAct:'+exp.id)
for(const [k,v] of Object.entries({an:'再试投递',am:'10',ad:day(),af:'先写一句'}))input(k,v)
saveAct();assert.equal(exp.appliedTo,g.act.id)
assert.ok(nextGate(g).includes('先写一句'))
input('evalChange','有帮助')
outcome(0,'做完了','申请已发出')
assert.match(exp.feedback,/有帮助/)
assert.equal(g.events.filter(e=>e.did).length,1)
assert.equal(g.status,'next')
assert.equal(counts(g),1)
assert.ok(!isClosed(g))
console.log('PASS 63 entries, 9 obstacle types, linked attempts, change verification and separate progress.')

assert.equal(inventory.length,63)
assert.equal(inventory.filter(r=>r.to).length,53)
assert.equal(new Set(inventory.map(r=>r.id)).size,63)
for(let r of inventory){
 assert.ok(r.name&&r.when&&r.out&&r.skip&&r.line>0)
 if(r.to)assert.ok(inventory[r.to-1].to)
 if(!r.to)assert.ok(sourceList('separate').includes(r.id))
}
for(let a of Object.values(gates))for(let id of a[3])assert.ok(inventory[id-1].to)
assert.equal(gateFor(['mind','skill','resource']),'resource')
assert.equal(gateFor(['start','rest','unknown']),'capacity')
assert.equal(gateFor(['mind','motive']),'decision')
assert.equal(gateFor(['start']),'start')
g.act=action('按时出发');g.status='active'
assert.equal(stateOf(g),'ready')
let p=constrainedList({picks:['start'],fact:'没有资源问题，不需要联系任何人'},g,[])
assert.equal(p[0].k,'start')
assert.equal(constrainedList({picks:['resource'],fact:''},g,[])[1].code,'resource-2')
g.act.need='确认面试时间'
assert.equal(stateOf(g),'prereq')
assert.ok(guardRoute('start'))
route('reqVerify')
assert.equal(draftHelp.pool[0].code,'req-check')
fields['#useFlag']={dataset:{value:'no'}}
trial('没起作用','这次没有用过')
assert.equal(g.trials[0].known,false)
assert.equal(g.trials[0].tried,false)
assert.equal(g.trials[0].effect,'还没试')
assert.equal(stateOf(g),'prereq')
route('reqVerify')
fields['#useFlag'].dataset.value='yes'
input('againDate',day(1));input('againHour','10:20')
trial('等待回复','已经询问',1)
assert.equal(stateOf(g),'pending')
assert.equal(g.trials[0].known,false)
let follow=awaitingReply(g)
assert.ok(follow)
input('msg','明天 10 点可以来');input('nextDate','')
route('newsSave:'+follow.id)
assert.equal(stateOf(g),'prereq')
input('basis','本人已核实')
route('reqMet');assert.equal(stateOf(g),'ready')
assert.equal(g.act.checked,true)
setGate('window')
assert.equal(stateOf(g),'window')
route('clarify')
trial('等待回复','等消息')
assert.equal(stateOf(g),'pending')
route('newsSave:'+awaitingReply(g).id)
assert.equal(stateOf(g),'window')
route('gate:declined')
assert.equal(stateOf(g),'declined')
assert.equal(guardRoute('start'),true)
assert.equal(g.events.filter(e=>e.did).length,1)
g.status='paused'
assert.equal(stateOf(g),'paused')
assert.equal(guardRoute('start'),true)
g.act=action('完成报告');g.status='active'
assert.equal(stateOf(g),'ready')
outcome(1,'做了一部分','写好开头')
assert.equal(stateOf(g),'partial')
g.act=action('补齐报告');g.status='active'
outcome(4,'还没开始','还没动笔')
assert.equal(stateOf(g),'idle')
route('compareGap')
route('review:'+lastFact(g).id)
assert.equal(reviewBase,lastFact(g).id)
g.act=action('发出报告');g.status='active'
outcome(3,'试过了没成功','格式不符合')
assert.equal(stateOf(g),'attempted')
g.status='next';g.steps.forEach(s=>s.done=true)
assert.equal(stateOf(g),'confirm')
assert.ok(!isClosed(g))
console.log("PASS prerequisites, stale windows, no implicit refusal, unknown is not failure, mixed causes, partial results and manual completion.")

`,globals)
