"""Exercise each registered button against a captured WebView host, not a device.

To use the complete catalogue, run
flutter test --dart-define=EXPORT_ORIGINALS=.dart_tool/originals.json test/goal_action/original_pages_test.dart
then run this file with CHROMIUM_PATH set. Also runs with a small fixture on JS-only CI.
"""
import json
import os
from pathlib import Path
from playwright.sync_api import sync_playwright
from handoff_flow import HOST


def run(page, entries):
    errors = []
    page.on('pageerror', lambda e: errors.append(str(e)))
    script = HOST.replace("deliver('bootstrap',JSON.parse(sessionStorage.getItem('app')))",
        "(deliver('originals',registry),deliver('bootstrap',JSON.parse(sessionStorage.getItem('app'))))")
    script = script.replace("m.cmd==='work'", "m.cmd==='work'||m.cmd==='original'")
    page.add_init_script('const registry=' + json.dumps(entries) + '\n' + script)
    page.set_default_timeout(5000)
    page.goto(Path('assets/goal_action/index.html').resolve().as_uri())
    page.wait_for_selector('.intro .ctas')
    js = page.evaluate

    def click(cmd):
        modal = 'dialog[open] ' if page.locator('dialog[open]').count() else ''
        page.locator(modal + '[data-go="' + cmd + '"]:visible').first.click()
        page.wait_for_function('!workBusy')
        assert js('document.body.scrollWidth<=innerWidth+1&&(!D.open||D.scrollWidth<=D.clientWidth+1)'),cmd

    click('origAll:')
    assert page.locator('.origGroup').count() == len({p['module'] for p in entries})
    click('origFilter:discover')
    assert page.locator('.origGroup').count() == len({p['module'] for p in entries if p['module'] > 41})
    click('origFilter:drawer')
    page.locator('#originalSearch').fill('WOOP')
    click('origOpen:8.wizard')
    assert js("calls.filter(c=>c.cmd==='original').at(-1).standalone===true&&!calls.at(-1).goal")
    click('close')
    js("""() => {
      const g=seed();db.goals=[g];db.id=g.id;db.welcome=false;g.demo=false
      g.title='取得会计毕业证';g.act.name='核查本次报名条件';g.act.need='所在省份、报考层次'
      g.act.checked=false;g.act.first='查询简章';g.act.proof='简章原文'
      g.fulfil={objectId:'exam',label:'本期报名',kind:'finite'}
      g.events=[];store();draw()
    }""")
    assert js("document.querySelector('.origPanel .origCard').dataset.go==='origOpen:37.tree'")
    click('origOpen:37.tree')
    assert js("workEvents(goal()).length===0")
    # Every menu must expose each exact page ID with a scope (no generic module calls).
    checked=js("""async () => {
      const g=goal(),before=JSON.stringify(g),seen=new Set()
      for(const [id,items] of originalByModule){
        route('origModule:'+id)
        if(D.scrollWidth>D.clientWidth+1) throw Error('overflow '+id)
        for(const p of items){
          const button=D.querySelector('[data-go="origOpen:'+p.id+'"]')
          if(!button||!button.textContent.includes(p.label))throw Error('missing '+p.id)
          button.click()
          const last=calls.at(-1)
          if(last.cmd!=='original'||last.page!==p.id||last.goal!==g.id||last.action!==g.act.id||
            last.objectId!=='exam'||last.name!==g.act.name||last.source!==null)throw Error('scope '+p.id)
          while(workBusy)await new Promise(resolve=>setTimeout(resolve,4))
          seen.add(p.id)
        }
      }
      close()
      if(JSON.stringify(g)!==before)throw Error('cancel wrote data')
      return seen.size
    }""")
    assert checked == len(entries)
    js("route('module:36')")
    assert js("D.querySelector('.origBlock .origCard').dataset.go==='origOpen:37.tree'")
    js("""queue.push({id:1,module:37,operation:'37.tree',title:'问题树·必要前提',source:null,
      at:Date.now(),text:'报名条件和日期',next:'核实截止日',kind:'condition',recordId:'zx_tree_1',
      data:{original:'37.tree',need:'报名条件和日期',status:'pending'}})""")
    click('origOpen:37.tree')
    assert js("workEvents(goal()).length===1&&unmet(goal())&&!workSourcePublic(goal(),workGet(1).transfer)")
    click('origAll:@1')
    page.locator('#originalSearch').fill('WOOP')
    click('origOpen:8.wizard@1')
    assert js("calls.filter(x=>x.cmd==='original').at(-1).source===1")
    click('close')
    click('detail')
    assert page.locator('dialog .origPanel').count()==1
    click('close')
    js("""() => {
      const g=goal()
      suggestion={mode:'current',operationScope:aiOperationScope(g),
       recommendations:[{operationId:'37.tree',pageId:'8.wizard',phase:'current'}]}
      route('origAdvice:current@37.tree')
    }""")
    page.wait_for_function('!workBusy')
    assert js("calls.filter(x=>x.cmd==='original').at(-1).page==='37.tree'")
    assert js("""() => {
      const n=calls.length
      goal().act.name='换了一件事'
      route('origAdvice:current@37.tree');route('origOpen:8.wizard@1')
      return n===calls.length
    }""")
    assert not errors, errors
    print('PASS',checked,'native web commands, search, cancel, receipt forwarding, stale and wrong AI picks')


if __name__ == '__main__':
    source = Path(os.environ.get('ORIGINALS_JSON','.dart_tool/originals.json'))
    data = json.loads(source.read_text()) if source.exists() else [
        {'id':'8.wizard','module':8,'label':'WOOP','keys':['8.2']},
        {'id':'37.tree','module':37,'label':'问题树','keys':['37.tree']},
        {'id':'58.focus','module':58,'label':'开始专注','keys':['58.5']}]
    with sync_playwright() as pw:
        browser=pw.chromium.launch(executable_path=os.environ.get('CHROMIUM_PATH'),args=['--no-sandbox'])
        run(browser.new_page(viewport={'width':350,'height':750},is_mobile=True,has_touch=True),data)
        browser.close()
