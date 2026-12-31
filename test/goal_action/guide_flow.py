"""Exercise the shipped mobile guide. Model answers and native transport are fixtures."""
import json
import os
from pathlib import Path
from playwright.sync_api import sync_playwright
from handoff_flow import HOST

BASE = Path('assets/goal_action')
HOST = HOST.replace("else if(m.cmd==='work')", """
 else if(m.cmd==='capabilityGraph')reply(window.graph)
 else if(m.cmd==='guideEnable')reply(window.consent)
 else if(m.cmd==='guide')reply(window.response)
 else if(m.cmd==='work')""")


def run(p):
    errors = []
    p.on('pageerror', lambda ex: errors.append(str(ex)))
    p.set_default_timeout(4000)
    p.add_init_script(HOST)
    p.goto((BASE / 'index.html').resolve().as_uri())
    p.wait_for_selector('.intro')
    js = p.evaluate
    js("graph=>{window.graph=graph}", json.loads((BASE/'capability_graph.json').read_text()))
    js("""() => {
      const g=seed();db.goals=[g];db.id=g.id;db.welcome=false;g.demo=false;db.use=false
      g.title='自考取得会计本科毕业证';g.standard='拿到毕业证';g.events=[]
      g.steps=[{name:'核对报考资格'},{name:'提交申请'}];g.at=0
      g.act.name='核对本期报名条件';g.act.need='本省本期是否还接受报名'
      g.act.first='查看省考试院报考简章';g.act.proof='简章中的报名截止日';g.act.checked=false
      g.act.date=day(2);g.act.fixed=false;g.fulfil={objectId:'exam',label:'本期',kind:'finite'}
      store();draw()
    }""")
    count = "calls.filter(m=>m.cmd==='guide').length"

    def click(cmd, root=None):
        prefix = root or ('#dlg ' if p.locator('#dlg[open]').count() else '#app ')
        p.locator(prefix + '[data-go="'+cmd+'"]:visible').first.click()

    def net(cmd):
        p.locator('#goalNetwork[open] [data-net="'+cmd+'"]:visible').first.click()

    def fit():
        assert not errors, errors
        assert js("""[document.body,...document.querySelectorAll('dialog[open]')]
          .every(x=>x.scrollWidth<=x.clientWidth+1)""")

    def capture(slug):
        fit()
        if os.environ.get("GUIDE_CAPTURES"):
            p.screenshot(path=os.path.join(os.environ["GUIDE_CAPTURES"], slug+".png"))

    def rec(op, other='', phase='current'):
        return dict(operationId=op, alternativeId=other, phase=phase, reason='现阶段需要确认开放时间。',
                    problem='本期报名窗口尚未核实。', common='两项都能帮助核实条件。',
                    condition='尚未查到明确截止日期时使用。',
                    difference='问题树列出要查的条件，未来军师用实际观察检验判断。',
                    next='在省考试院简章中找到截止日期。')

    def set_response(*recommendations, decision='先核对报名窗口，再决定是否准备材料。', **extra):
        js('x=>{window.response=x}', dict(decision=decision, recommendations=recommendations, **extra))

    def ready():
        p.wait_for_function("() => !workBusy && !!guideStates.get(goal().id)?.result && !guideStates.get(goal().id).running")

    def work(op, ident, data, following, linked=None):
        previous = js(count)
        js('r=>queue.push({...r,at:Date.now()})', dict(id=ident,operation=op,module=int(op.split('.')[0]),
            source=linked,title='条件核查',text='核对报名条件',kind='condition',
            recordId='n1' if op=='37.tree' else 'h2',data=data))
        set_response(rec(following),decision='请依据本次核查继续处理。')
        click('guidePick:'+op)
        ready()
        assert js("calls.filter(m=>m.cmd==='work').at(-1).operation")==op
        assert js("calls.filter(m=>m.cmd==='work').at(-1).source")==linked
        assert js(count)==previous+1,op
        assert js("!goal().act.started && unmet(goal())")
        assert p.locator('#receiptGuide [data-go="guidePick:'+following+'"]').count()==1, (following,js('guideAvailability(goal()).preferred'))
        fit()

    before=js('JSON.stringify(goal())')
    click('net')
    p.wait_for_selector('#goalNetwork .net-spine')
    assert p.locator('.net-branch').count()==13
    capture("overview")
    net('modules')
    assert p.locator('#goalNetwork .net-module').count()==64
    p.fill('#goalNetwork input[type=search]', '37.tree')
    net('37.tree')
    assert '问题树' in p.locator('#goalNetwork .net-lead').inner_text()
    assert '未来军师' in p.locator('#goalNetwork .net-fork').inner_text()
    capture('tree')
    net('49.2')
    assert p.locator('#goalNetwork [data-net="49.7"]').count()
    net('back')
    net('exit')
    assert js('JSON.stringify(goal())')==before and js(count)==0
    js('window.consent=false')
    click('guideEnable')
    p.wait_for_function('!guideEnabling')
    assert js(count)==0
    js('window.consent=true')
    set_response(rec('37.tree','49.2'),rec('48.6',phase='possible'),rec('999.8'),rec('44.work'),
                 nextQuestion='你已经看到本期报名简章了吗？',jev={'status':'JEV','answers':{'cap_37.tree':{'score':.8}}})
    click('guideEnable')
    ready()
    assert js(count)==1 and js('JSON.stringify(goal())')==before
    assert p.locator('[data-go="guidePick:48.6"],[data-go="guidePick:44.work"]').count()==0
    assert p.locator('[data-go="guidePick:49.2"]').count()==1
    assert 'JEV适用性复核 80' in p.locator('#guidePanel').inner_text()
    js("document.querySelector('#guidePanel').scrollIntoView()")
    capture('options')
    click('net:37.tree@49.2')
    p.wait_for_selector('#goalNetwork .net-fork')
    net('exit')
    click('guideNote')
    p.fill('#guideDetails','我不知道哪里能看到报名日期')
    click('guideNoteSend')
    ready()
    assert js(count)==2 and js("calls.filter(m=>m.cmd==='guide').at(-1).question.includes('我不知道哪里')")
    assert js('JSON.stringify(goal())')==before
    work('37.tree',1,{'need':'能否按时报名','status':'pending'},'49.2')
    work('49.2',2,{'actionState':'READY','sourceId':'n1'},'49.7',1)
    work('49.7',3,{'actionState':'IN_PROGRESS','sourceId':'n1'},'49.7',2)
    work('49.7',4,{'hasFacts':True,'problemState':'VERIFYING','sourceId':'n1','observed':'昨日截止'},'49.8',3)
    work('49.8',5,{'hasFacts':True,'sourceId':'n1','observed':'昨日截止','status':'CONTRADICTED'},'48.6',4)
    last=js("calls.filter(m=>m.cmd==='guide').at(-1)")
    assert set(last['allowed'])=={'37.tree','48.6'},last['allowed']
    assert 'CONTRADICTED' in last['question'] and '昨日截止' in last['question']
    assert p.locator('#receiptGuide [data-go="guidePick:49.2"]').count()==0
    click('close')
    js('draw()')
    ready()
    assert js(count)==7
    set_response(decision='可以先保留这次结果，等待下一期公布。')
    click('guideOther')
    ready()
    assert '48.6' not in js("calls.filter(m=>m.cmd==='guide').at(-1).allowed")
    click('guideDisable')
    assert not js("guideStates.has(goal().id)")
    n=js(count)
    js("log('更新目标','改变标题');draw()")
    assert js(count)==n
    assert js("goal().status==='active'&&workEvents(goal()).length===5&&unmet(goal())")
    fit()
    print('PASS mobile map, consent, clarification, conditional comparison, scoped receipt chain, rejection and disable')


if __name__=='__main__':
    with sync_playwright() as pw:
        browser=pw.chromium.launch(executable_path=os.environ.get('CHROMIUM_PATH'),args=['--no-sandbox'])
        try:
            run(browser.new_page(viewport={'width':365,'height':792},is_mobile=True,has_touch=True))
        finally:
            browser.close()
