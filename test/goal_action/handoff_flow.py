"""Chromium WebView contract. Native resolver, form and DB tests live beside it."""
import os
from pathlib import Path
from playwright.sync_api import sync_playwright

HOST = r"""
window.calls=[]
window.queue=[]
window.inbox=[]
window.deliver = (kind,payload) => {
 const data = btoa(unescape(encodeURIComponent(JSON.stringify([kind,payload]))))
 window.receiveHost(data)
}
window.GoalHost={postMessage(raw){
 const m=JSON.parse(raw)
 calls.push(m)
 const reply=result=>setTimeout(()=>deliver('reply',{request:m.request,result}),1)
 if(m.cmd==='ready')setTimeout(()=>deliver('bootstrap',JSON.parse(sessionStorage.getItem('app'))),1)
 else if(m.cmd==='save'){
  sessionStorage.setItem('app',JSON.stringify(m.doc))
  setTimeout(()=>deliver('saved',m.seq),1)
 }else if(m.cmd==='work')reply(queue.shift()??null)
 else if(m.cmd==='workInbox')reply(inbox.filter(x=>x.id>m.since))
 else reply(null)
}}
"""


def run(p):
    errors = []
    p.on('pageerror',lambda ex:errors.append(str(ex)))
    p.add_init_script(HOST)
    p.set_default_timeout(3500)
    p.goto(Path('assets/goal_action/index.html').resolve().as_uri())
    p.wait_for_selector('.intro')
    js=p.evaluate

    def wait(expr):
        for _ in range(100):
            if js(expr):
                return
            p.wait_for_timeout(20)
        raise AssertionError([expr, errors, p.locator('body').inner_text()[-300:]])

    def click(cmd):
        prefix='dialog[open] ' if p.locator('dialog[open]').count() else ''
        p.locator(prefix+'[data-go="'+cmd+'"]:visible').first.click()
        wait('!workBusy')
        assert js("document.body.scrollWidth<=innerWidth+1&&(!D.open||D.scrollWidth<=D.clientWidth+1)"),cmd

    js("""() => {
      const g=seed();db.goals=[g];db.id=g.id;db.welcome=false;g.demo=false
      g.title='取得会计毕业证';g.standard='领到毕业证'
      g.act.name='确认本期报名';g.act.need='所在省份、专业层次、近期考试安排和每周时间'
      g.act.first='核对报考条件';g.act.proof='简章原文和网址';g.act.checked=false
      g.fulfil={objectId:'exam',label:'本期报名',kind:'finite'}
      store();draw()
    }""")
    wait('!!document.querySelector(".workDesk")')
    assert js("workTitles.length===64")
    # All drawer/discovery entries have real task links, including the old placeholders.
    checked=js("""() => {
      const g=goal(), before=JSON.stringify(g),ops=[]
      const send=doWork
      let actual
      doWork=async key=>{actual=key}
      for(let i=1;i<=63;i++){
        route('module:'+(i-1))
        if(!D.querySelector('[data-go="'+workCmd(i)+'"]'))throw Error('no primary task '+i)
        close()
        if([19,20,21].includes(i))continue
        route('pathV2:m'+i)
        const keys=[...D.querySelectorAll('[data-go^="pathV2:'+i+'."]')].map(el=>el.dataset.go)
        for(const key of keys){
          actual=null
          route(key)
          if(actual)ops.push([key,'handoff:'+actual])
          if(D.querySelector('[data-go^="original:"]'))throw Error('homepage '+key)
          const task=D.querySelector('.sheetBody .tile[data-go^="handoff:"]')
          if(task)ops.push([key,task.dataset.go])
          close()
        }
      }
      doWork=send
      if(JSON.stringify(g)!==before) throw Error('opening changed the action')
      return ops
    }""")
    # Discover the actual catalog rather than assuming a count of operation labels.
    import re,json
    content = Path('assets/goal_action/pathways.js').read_text()
    content=content.split(' const receivers={',1)[0]
    host_ops=[f'{id}.{i+1}' for id,row in re.findall(r'(?m)^\s+(\d+):(\[.*\]),?$',content)
              for i,(_,_,mode,*_) in enumerate(json.loads(row)[3]) if mode=='host']
    for op in host_ops:
        target='38.2' if op=='60.2' else op
        assert ['pathV2:'+op,'handoff:'+target] in checked,op
    assert len(host_ops)==39
    click('workMenu')
    assert p.locator('.workList:not(.workExtra) button').count()==63
    assert p.locator('.workExtra button').count() >= 39
    p.fill('#workSearch','问题树')
    assert p.locator('.workList:not(.workExtra) button:visible').count()==1
    p.fill('#workSearch','')
    assert p.locator('.workList:not(.workExtra) button:visible').count()==63
    click('close')
    before=js('JSON.stringify(goal())')
    js("route('module:36')")
    # Exactly the circled chip in the user's screenshot. Cancel keeps sheet/data.
    p.locator('.stations [data-go="handoff:37.tree"]').first.click()
    wait('!workBusy')
    assert js("calls.filter(m=>m.cmd==='work').at(-1).operation")=='37.tree'
    assert js('D.open&&JSON.stringify(goal())')==before
    js("""queue.push({id:1,module:37,operation:'37.tree',title:'问题树',at:Date.now(),
      recordId:'n1',text:'待核查 · 本省本期开考',kind:'condition',next:'核对考试院公告',
      data:{need:'本省本期开考'}})""")
    click('handoff:37.tree')
    assert js('workEvents(goal()).length===1&&!goal().act.checked')
    js("""queue.push({id:2,module:49,operation:'49.2',source:1,at:Date.now(),title:'核查假设',
       recordId:'h2',text:'<script>未验证</script>',kind:'condition',next:'查考试院公告日期',
       data:{need:'仍在报名期',actionState:'READY'}})""")
    click('handoff:49.2@1')
    assert js("calls.filter(m=>m.cmd==='work').at(-1).source===1&&!D.querySelector('script')")
    assert js("goal().act.first==='核对报考条件'")
    assert p.locator('[data-go="handoff:49.7@2"]').count()==1
    assert p.locator('[data-go="handoff:49.8@2"]').count()==0
    click('workEdit:2')
    click('workApply:2')
    assert js("goal().act.first==='查考试院公告日期'&&unmet(goal())&&!goal().act.started")
    assert js("goal().act.proof==='简章原文和网址'&&goal().events.every(e=>!e.result)")
    click('close')
    js("""() => {
      inbox.push({id:3,module:22,operation:'22.work',title:'实际观察',at:Date.now(),source:2,
       recordId:'o3',text:'简章公布了报名日期',kind:'fact',next:'',data:{}})
      return workRestore(goal(),true)
    }""")
    js("workRestore(goal(),true)")
    assert js("workEvents(goal()).length===3&&relevantObservations(goal()).length===0")
    click('workView:3')
    click('workFact:3')
    assert js('relevantObservations(goal()).length===1&&unmet(goal())')
    click('close')
    js("""() => {
      addWork(workCtx(goal()),{id:4,operation:'49.8',module:49,title:'假设不成立',at:Date.now(),recordId:'h2',text:'未开放',kind:'condition',next:'重新查',data:{need:'报考',sourceId:'n1',status:'CONTRADICTED',hasFacts:true,counter:'改查下一期',observed:'已截止'}})
      workView(4)
    }""")
    assert p.locator('[data-go="workEdit:4"]').count()==0
    assert p.locator('[data-go="handoff:37.tree@4"]').count()==1
    assert p.locator('[data-go="handoff:48.6@4"]').count()==1
    click('workBasis:4')
    assert js("v('basis')==='已截止'&&unmet(goal())")
    click('close')
    js("""() => {
      const ctx=workCtx(goal()); goal().rev++;
      if(addWork(ctx,inbox[0])||workGet(3))throw Error('stale result accepted')
      goal().rev--;goal().fulfil.objectId='different'
      if(addWork(ctx,inbox[0])||workGet(3))throw Error('wrong object')
      goal().fulfil.objectId='exam';goal().act.id='next'
      if(addWork(ctx,inbox[0])||workGet(3))throw Error('wrong action')
    }""")
    assert js("calls.every(m=>m.cmd!=='module')")
    assert not errors,errors
    print('PASS 63 modules, 39 former home routes, cancel, explicit adoption, outbox replay, scope and evidence')


if __name__ == '__main__':
    with sync_playwright() as pw:
        browser=pw.chromium.launch(executable_path=os.environ.get('CHROMIUM_PATH'),args=['--no-sandbox'])
        run(browser.new_page(viewport={'width':360,'height':720},is_mobile=True,has_touch=True))
        browser.close()
