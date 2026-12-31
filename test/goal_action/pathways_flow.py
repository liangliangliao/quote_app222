"""Exercise the app's offline V2 pathways in a real Chromium dialog.

Run at repo root with python3 test/goal_action/pathways_flow.py. Install
Playwright + Chromium first or provide CHROMIUM_PATH. No native records are
read. The catalog sweep checks opening, draft generation and cancellation.
Subsequent cases verify specific accepted changes, isolation and feedback.
"""

import os
from pathlib import Path

from playwright.sync_api import sync_playwright


def run(p):
    p.set_default_timeout(4500)
    get = p.evaluate
    p.goto(Path('assets/goal_action/index.html').resolve().as_uri())

    def click(action):
        p.locator(f'dialog[open] [data-go="{action}"]').first.click()

    def fill(**fields):
        for name, value in fields.items():
            p.fill('#' + name, value)

    def reset():
        get("close(); db.goals=[seed()]; db.id=goal().id; db.use=true; draftHelp=null; draw()")

    reset()
    # Use the actual dispatch and form controls. Stable V2 IDs are included
    # for navigation, not a claim of one live native API per design item.
    counts = get("""() => {
      const captured = { opened:0, drafts:0 }
      for(let id=1;id<=64;id++) {
        if([19,20,21].includes(id)) continue
        route('pathV2:m'+id)
        const rows=[...D.querySelectorAll('button[data-go^="pathV2:'+id+'."]')]
        if(!rows.length) throw Error('missing module '+id)
        for(const {dataset:{go}} of rows) {
          close()
          const before=JSON.stringify(db)
          route(go)
          if(!D.open||D.scrollWidth>D.clientWidth+2)throw Error('layout '+go)
          if($('#pathX')) {
            $('#pathX').value='条件'
            $('#pathY').value=$('#pathY').type==='number'?'12':'具体动作'
            if($('#pathTest'))$('#pathTest').value='验证'
            if($('#pathRule'))$('#pathRule').value='标准'
            route('pathV2Preview')
            if($('#error').textContent)throw Error('preview '+go)
            captured.drafts++
          }
          close()
          if(JSON.stringify(db)!==before)throw Error('unexpected write '+go)
          captured.opened++
        }
      }
      return captured
    }""")
    assert counts['opened'] == 291 and counts['drafts'] > 100, counts

    # One stop on a path can reach different receivers. The same app action
    # stays intact and the reminder slot is not rewritten by a new trigger.
    reset()
    base = get("[goal().act.id,goal().act.time,goal().standard]")
    p.locator('[data-go="pathV2"]').first.click()
    click('pathV2:start')
    click('pathV2:25.1')
    fill(pathX='听到闹钟', pathY='坐起来，双脚着地')
    click('pathV2Preview')
    assert not get('!!goal().act.ifThen')
    click('pathV2Apply')
    assert get('goal().act.ifThen.response') == '坐起来，双脚着地'
    assert get("[goal().act.id,goal().act.time,goal().standard]") == base
    assert get("goal().events[0].chain.join(',')") == "25,8,9"

    # Trust an observed signal only after the person actually tested the idea.
    reset()
    get("route('pathV2:mind')")
    click('pathV2:47.1')
    fill(pathX='我肯定说不清', pathY='试讲一个真实案例')
    click('pathV2Preview')
    click('pathV2Back')
    click('pathV2Preview')
    click('pathV2Use')
    assert get('goal().help.prediction') == '我肯定说不清'
    get("route('verify')")
    click('tried:yes')
    click('verdict:0')
    fill(afterTry='讲清楚了其中两点')
    click('doneHelp')
    click('close')
    assert get('goal().trials[0].observed') == '讲清楚了其中两点'
    assert not get('isClosed(goal())')
    get("route('pathV2:45.4')")
    assert p.locator('[data-go^="remember:"]').count()
    p.locator('[data-go^="remember:"]').first.click()
    click('keepLesson:' + get("goal().events.find(e=>e.learning).id"))
    assert get('eligibleTips(goal()).length') == 1
    assert get('++goal().rev; eligibleTips(goal()).length') == 0

    reset()
    original = get('goal().act.id')
    get("route('pathV2:change')")
    click('pathV2:42.3')
    fill(pathX='早上准备材料耽误太久', pathY='前一天准备资料', pathTest='能否按约定时间出发')
    click('pathV2Preview')
    click('pathV2Apply')
    assert not get('goal().experiments.length')
    click('saveAction')
    assert get('goal().experiments[0].test') == '能否按约定时间出发'
    assert get('goal().experiments[0].act') == original
    assert get('goal().experiments[0].appliedTo===goal().act.id')

    # Reuse the explicit, version-bound observation in review. The same
    # observation is never counted as confirmed attainment.
    reset()
    event_id = get("v2SaveObservation(goal(),'做出一份初稿','观察','f1').id")
    get("route('pathV2:42.2')")
    assert p.input_value('#actual') == '做出一份初稿'
    fill(chg='只补初始数据', test='同事能否独立复现')
    click('saveReview')
    assert get('goal().experiments[0].test') == '同事能否独立复现'
    assert get("goal().events.find(e=>e.reviewKey).source") == event_id
    assert get('usableProofs(goal()).length') == 0

    reset()
    get("route('pathV2:51.3')")
    fill(pathX='理想工作', pathY='距离太远', pathRule='通勤小于30分钟')
    click('pathV2Preview')
    click('route:0')
    click('adopt')
    assert get('goal().act.checkRule') == '通勤小于30分钟'

    # Late apply and opt-out. A different goal/version or a missing external
    # prerequisite must not be circumvented through a module shortcut.
    reset()
    get("route('pathV2:37.6')")
    fill(pathX='可复现', pathY='首条用例')
    click('pathV2Preview')
    before = get("goal().rev++; JSON.stringify(db)")
    click('pathV2Apply')
    assert p.locator('#error').inner_text()
    assert get('JSON.stringify(db)') == before
    for state in ("goal().status='paused'", "goal().status='wait'",
                  "goal().act.need='有权限'",
                  "goal().slot={act:goal().act.id,block:'limit'}"):
        reset()
        get(state + ";route('pathV2:37.6')")
        assert not p.locator('#pathX').count(), state
    reset()
    get("db.use=false;route('pathV2:54.2')")
    assert not p.locator('#pathX').count()
    print("PASS offline V2 pathways", counts)


if __name__ == '__main__':
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path=os.environ.get('CHROMIUM_PATH'))
        page = browser.new_page(viewport={'width': 355, 'height': 738}, is_mobile=True, has_touch=True)
        errs = []
        page.on('pageerror', lambda m: errs.append(str(m)))
        try:
            run(page)
            assert not errs, errs
        finally:
            browser.close()
