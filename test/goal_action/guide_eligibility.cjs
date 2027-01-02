// Test stage and consent boundaries against the shipped state machine.
const fs = require('node:fs')
const vm = require('node:vm')
const assert = require('node:assert/strict')
const asset = path => fs.readFileSync('assets/goal_action/' + path, 'utf8')
const script = Array.from(asset('index.html').matchAll(/<script src="([^"]+)"/g), m => asset(m[1])).join('\n')
const stub = {addEventListener(){}, querySelector(){return this}, focus(){}, style:{}}
vm.runInNewContext(script + `
const g=seed()
delete g.demo
db.welcome=false
booted=true
db.use=false
db.goals=[g]
db.id=g.id
g.act.need=''
g.act.checked=true
g.act.date=day(1)
g.act.fixed=false
g.events=[]
const eligible=()=>guideAvailability(g)
const expect=(...ids)=>{
 const a=eligible()
 for(const id of ids)assert(a.preferred.includes(id),JSON.stringify([id,a.stage,a.preferred,a.reasons[id]]))
 assert(a.preferred.every(id=>a.allowed.includes(id)))
 assert(!a.allowed.some(id=>['19','20','21','24','44','54'].includes(id.split('.')[0])))
 assert.equal(new Set(a.allowed).size,a.allowed.length)
}
assert.ok(initialGuideOptions().includes('37.tree'))
assert.ok(!initialGuideOptions().includes('49.8'))
g.act.need='本期是否接受报名'
g.act.checked=false
expect('37.tree')
assert(!eligible().allowed.includes('49.7'))
g.act.checked=true
g.act.need=''
for (const [key,ids] of [
 ['start',['25.work','48.5','8.2','14.2']],
 ['capacity',['29.2','29.work','10.2','59.2']],
 ['decision',['11.work','51.2','1.2','12.2']]
]){
 g.hold={act:g.act.id,key}
 expect(...ids)
 assert(!eligible().allowed.includes('42.2'))
}
g.hold=null
for(const status of ['paused','wait']){
 g.status=status
 assert.equal(eligible().allowed.length,0)
}
g.status='blocked'
assert(!eligible().allowed.includes('42.2'))
log('试过了没成功','测验','',{result:true,observed:'成绩没有达标',did:true})
expect('42.2','35.1')
assert(guideContext(g).includes('成绩没有达标'))
g.status='next'
expect('48.8','46.7','46.10')
assert(!eligible().allowed.includes('42.2'))
log('导入笔记','摘要','',{transfer:{id:8,module:44,operation:'44.work',kind:'plan',next:'私密正文'},observed:'笔记原文'})
g.events.unshift({...g.events[0],act:'other',transfer:null,observed:'其他行动'})
assert(!/私密正文|笔记原文|其他行动/.test(guideContext(g)))
assert.equal(guideAvailability(g,{id:999}).allowed.length,0)
console.log('PASS prerequisites, initiation, recovery, choice, waiting, review, acceptance and privacy')
`, {assert,console,document:{addEventListener(){},querySelector(){return stub}},GoalHost:{postMessage(){}},setInterval(){},setTimeout(){}})
