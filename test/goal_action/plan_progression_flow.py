"""Follow a chosen plan through the actual mobile UI. Only native replies are fixtures."""
import os
from pathlib import Path

from playwright.sync_api import sync_playwright
from handoff_flow import HOST

BRIDGE = HOST.replace("else if(m.cmd==='work')", """
 else if(m.cmd==='ai') reply(m.focus?window.single:window.ai)
 else if(m.cmd==='guideEnable') reply(true)
 else if(m.cmd==='guide') reply(window.single)
 else if(m.cmd==='work')""") + """
window.single={decision:'先保留现场结果，再核对下一阶段。', recommendations:[]}
window.ai={analysis:'确认实际范围以后再拟计划',routes:[],nextQuestion:'每周能投入多少时间？'}
window.fixturePlans={analysis:'先比较时间和条件',routes:[],recommendations:[]}
for (const [i,id] of ['25.work','48.5'].entries()){
 const first=i?'做一次限时练习':'查找复习用书'
 const hint=i?'打开真题第一页':'取出大纲'
 const proof=i?'保存分数和用时':'核对教材版次'
 fixturePlans.routes.push({name:i?'先试做':'先读书',why:'适合当前进度',cost:'花时间',first,hint,proof,
  items:[i?'测起点':'选书',i?'补薄弱点':'读教材'],operationId:id,
  operationReason:i?'先缩小任务':'先动起来',fallback:'再挑一题',
  milestones:[{action:first,first:hint,proof},{action:i?'整理错题':'通读目录',first:'圈出概念',
    proof:'写出错因',need:'拿到解析',fallback:'向同学询问'}]})
 fixturePlans.recommendations.push({phase:'current',operationId:id,alternativeId:i?'25.work':'48.5',problem:'开始不了',
   condition:'有十分钟',reason:'节省切换',difference:'缩小范围或先开始',next:'看实际用时'})
}
"""


def run(p):
    errors = []
    p.on('pageerror', lambda e: errors.append(str(e)))
    p.set_default_timeout(4200)
    p.add_init_script(BRIDGE)
    p.goto(Path('assets/goal_action/index.html').resolve().as_uri())
    p.wait_for_selector('.intro')
    js = p.evaluate

    def click(key):
        root = 'dialog[open] ' if p.locator('dialog[open]').count() else ''
        p.locator(root + '[data-go="' + key + '"]:visible').first.click()
        assert not errors, errors
        assert js("document.body.scrollWidth<=innerWidth+1&&(!D.open||D.scrollWidth<=D.clientWidth+1)"), key

    click('new')
    p.fill('#gt', '准备会计考试')
    p.fill('#gs', '通过考试')
    click('askNew')
    click('generate:new')
    p.fill('#answer', '周末两个小时')
    click('refineAI')
    assert '周末两个小时' in p.input_value('#question')
    assert js("calls.filter(m=>m.cmd==='ai').length===1")
    js("window.ai=window.fixturePlans")
    click('generate:new')
    click('pickAI:0')
    assert p.is_checked('#keepFirst') and p.input_value('#an') == '查找复习用书'
    click('reroute')
    click('pickAI:1')
    assert p.is_checked('#keepFirst') and p.input_value('#an') == '做一次限时练习'
    p.fill('#steps', '补薄弱点\n测起点')
    assert p.input_value('#an') == '整理错题' and p.input_value('#req') == '拿到解析'
    assert not p.locator('#keepFirst').is_visible()
    p.fill('#steps', '测起点\n补薄弱点')
    assert p.input_value('#an') == '做一次限时练习'
    click('adopt')
    p.wait_for_function("savedSeq===saveSeq&&saveSeq>0")
    p.reload()
    p.wait_for_selector('.nowCard')
    assert js("savedStart(goal()).id==='48.5'&&goal().steps[1].plan.action==='整理错题'")
    assert js("""() => {
      const g={steps:[]}
      bindStagePlan(g,fixturePlans.routes[1],['补薄弱点','新内容','测起点'],false,false)
      return g.steps[0].plan.action==='整理错题'&&!g.steps[1].plan&&g.steps[2].plan.action==='做一次限时练习'
    }""")
    click('askOnce')
    p.fill('#onceReason', '只有十分钟')
    click('sendOnce')
    p.wait_for_selector('#guidePanel .guideDecision')
    assert js("calls.some(m=>m.cmd==='ai'&&m.focus&&m.question.includes('只有十分钟'))")
    assert js("!calls.some(m=>m.cmd==='guide')")
    click('guideEnable')
    p.wait_for_function("calls.some(m=>m.cmd==='guide')")
    click('result')
    click('out:0')
    p.fill('#obs', '用时九分钟，错了两题')
    p.check('#also')
    click('saveResult')
    p.wait_for_selector('#outcomeGuide .guideDecision')
    assert js("""calls.some(m=>m.cmd==='guide'&&m.question.includes('错了两题')&&
        m.question.includes('整理错题')&&!m.allowed.length)""")
    assert js("!savedStart(goal())&&goal().at===1&&goal().status==='next'")
    click('nextAct')
    assert [p.input_value('#' + k) for k in ['an','af','ap','req','afallback']] == [
        '整理错题','圈出概念','写出错因','拿到解析','向同学询问']
    click('saveAction')
    assert js("goal().act.afterResult===latestPublicResult(goal()).id&&!goal().act.previous")
    assert js("stateOf(goal())==='prereq'&&stepContext(goal()).includes('错了两题')")
    assert js("!stepContext(goal()).includes('查找复习用书')")
    assert not errors, errors
    print('PASS clarification, route switch, mobile reload, one-off guidance, result, confirmed next step')


if __name__ == '__main__':
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path=os.environ.get('CHROMIUM_PATH'), args=['--no-sandbox'])
        run(browser.new_page(viewport={'width':360,'height':720}, is_mobile=True, has_touch=True))
        browser.close()
