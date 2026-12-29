"""Exercise the shipped mobile assets with a small native transport fixture.

CHROMIUM_PATH=/path/to/chromium python3 test/goal_action/outcomes_flow.py
Native DAO and notification behavior are tested separately under flutter test.
"""
import os
from pathlib import Path
from playwright.sync_api import sync_playwright

url = Path('assets/goal_action/index.html').resolve().as_uri()
host = """
window.GoalHost={postMessage(raw){
 const m=JSON.parse(raw)
 function send(kind, data){
  const payload=btoa(unescape(encodeURIComponent(JSON.stringify([kind,data]))))
  setTimeout(()=>window.receiveHost(payload),2)
 }
 if(m.cmd==='ready')send('bootstrap',JSON.parse(sessionStorage.getItem('app')))
 if(m.cmd==='save'){
  sessionStorage.setItem('app',JSON.stringify(m.doc))
  send('saved',m.seq)
 }
 if(m.cmd==='permission')send('reply',{request:m.request,result:true})
 if(m.cmd==='fieldCalendar')send('reply',{request:m.request,result:1})
}}
"""

def run(p):
    errors = []
    p.on('pageerror', lambda m: errors.append(str(m)))
    p.add_init_script(host)
    p.set_default_timeout(3200)
    p.goto(url)
    p.wait_for_selector('.intro')
    def wait_for(expr):
        for _ in range(60):
            if p.evaluate(expr):
                return
            p.wait_for_timeout(30)
        raise AssertionError(expr)
    def click(cmd):
        parent = 'dialog ' if p.locator('dialog[open]').count() else ''
        p.locator(parent+'[data-go="'+cmd+'"]:visible').first.click()
        assert p.evaluate('document.body.scrollWidth<=innerWidth'), cmd
    def fill(**kw):
        for name, value in kw.items():
            p.locator('#'+name).fill(value)
    def create(title, standard, action):
        click('new')
        fill(gt=title, gs=standard)
        click('choose')
        click('route:custom')
        fill(steps=action, an=action, ap=standard)
        click('adopt')
    def mode(kind):
        click('flow:settings')
        click('flow:mode')
        p.select_option('#vType', kind)
    def reload():
        wait_for('savedSeq===saveSeq')
        p.reload()
        p.wait_for_selector('.desk')
    def confirm():
        fill(outcome='已核实')
        p.check('#reached')
        click('finishGoal')
    def next_date(n):
        return p.evaluate('day('+str(n)+')')

    create('实际到岗','书面录用\n本人报到','按约定报到')
    click('flow:settings')
    click('flow:object')
    fill(vObject='甲公司')
    p.check('#vSame')
    click('flow:objectSave')
    click('alerts')
    wait_for('goal().alerts')
    click('flow:slot')
    fill(slotTrip='25',slotArrival='09:00',slotDate=next_date(2),slotLimit='30')
    p.check('#slotCalendar')
    click('flow:slotPreview')
    p.locator('#slotResolved').wait_for()
    assert '08:10' in p.inner_text('#dlg') and '08:20' in p.inner_text('#dlg')
    assert not p.evaluate('goal().act.time')
    click('flow:slotCommit')
    assert p.inner_text('#error')
    p.check('#slotResolved')
    click('flow:slotCommit')
    assert p.evaluate('goal().act.time==="08:10"&&goal().slot.arriveAt>goal().slot.departAt')
    assert p.evaluate('!isLate(goal().act,goal().slot.departAt-60000)&&isLate(goal().act,goal().slot.departAt+60000)')
    click('flow:slot')
    fill(slotTrip='55')
    click('flow:slotPreview')
    click('close')
    assert p.evaluate('!v2Blocked(goal())&&goal().act.time==="08:10"')
    click('flow:slot')
    fill(slotTrip='55')
    click('flow:slotPreview')
    click('flow:slotCommit')
    reload()
    assert p.evaluate('v2Blocked(goal())&&!goal().act.started')
    p.evaluate("route('start')")
    assert p.locator('#slotTrip').is_visible()
    fill(slotTrip='25')
    click('flow:slotPreview')
    click('flow:slotCommit')
    click('result')
    click('out:0')
    fill(obs='已在甲公司报到')
    click('saveResult')
    event=p.evaluate("lastFact(goal()).id")
    click('flow:from.'+event)
    click('flow:join.1.'+event)
    assert p.input_value('#proofObserved')=='已在甲公司报到'
    p.check('#proofOK')
    click('flow:proofSave')
    click('complete')
    confirm()
    assert p.inner_text('#error') and p.evaluate("goal().status!=='done'")
    click('close')
    click('flow:settings')
    click('flow:object')
    fill(vObject='乙公司',vCheck='核实乙公司的地点')
    p.check('#vSwitch')
    click('flow:objectSave')
    reload()
    assert p.evaluate("""!goal().alerts&&!goal().slot&&!usableProofs(goal()).length&&
        !relevantObservations(goal()).length&&goal().events.some(e=>e.observed==='已在甲公司报到')""")
    click('flow:evidence')
    click('complete')
    assert p.input_value('#criterion1')==''
    fill(criterion0='乙公司的书面通知',criterion1='乙公司首日出勤记录')
    confirm()
    assert p.evaluate("goal().status==='done'&&goal().acceptance.object==='乙公司'")

    create('每周活动','每周两天','散步')
    mode('habit')
    fill(vDay=next_date(-13),vWeeks='2',vTimes='2')
    click('flow:modeSave')
    def unit(key):
        click('flow:units')
        fill(vUnit=key,vUnitFact='按标准核对过这次实际结果')
        p.check('#vConfirmUnit')
        click('flow:addUnit')
    for i in [-13,-12,-11,-6]:
        unit(next_date(i))
    click('detail')
    click('complete')
    fill(criterion0='四次')
    confirm()
    assert p.inner_text('#error') and p.evaluate("goal().status!=='done'")
    click('close')
    unit(next_date(0))
    assert p.evaluate('countedUnits(goal()).ok')
    click('flow:units')
    click('flow:void.'+p.evaluate('goal().fulfil.units[0].id'))
    assert p.evaluate('!countedUnits(goal()).ok')

    create('产品验收','三人独立使用','完成复测')
    mode('project')
    click('flow:modeSave')
    unit('A')
    unit('ａ')
    assert p.inner_text('#error')
    click('close')
    unit('B')
    unit('C')
    reload()
    assert p.evaluate('countedUnits(goal()).ok&&countedUnits(goal()).rows.length===3')

    assert p.evaluate('!countedUnits({...goal(),standard:"新版验收"}).ok')
    assert p.evaluate('!countedUnits({...goal(),policy:{rule:"新条件"}}).ok')
    click('flow:settings')
    click('pathV2:m64')
    assert p.locator('dialog[open] [data-go^="pathV2:64."]').count()>0
    click('close')

    create('我要继续吗','实际试做','交付样品')
    mode('explore')
    click('flow:modeSave')
    click('detail')
    click('complete')
    fill(criterion0='已交样品')
    confirm()
    assert p.inner_text('#error')
    p.select_option('#discovery','转向')
    fill(discoveryFact='试过两个不同方向，决定换方向')
    confirm()
    assert p.evaluate("goal().acceptance.choice==='转向'")
    assert not errors, errors
    print('PASS appointment, conflicts, scoped evidence, restoration, weekly gates, unique reviewers, exploration')

if __name__ == '__main__':
    with sync_playwright() as pw:
        b=pw.chromium.launch(executable_path=os.environ.get('CHROMIUM_PATH'),headless=True)
        run(b.new_page(viewport={'width':360,'height':780},is_mobile=True,has_touch=True))
        b.close()
