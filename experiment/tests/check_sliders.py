"""Local browser regression check; never starts or submits a participant session.

Run from the repository root:
PYTHONPATH=hosting/runtime/python PLAYWRIGHT_BROWSERS_PATH=hosting/runtime/browsers python experiment/tests/check_sliders.py
"""
from pathlib import Path
import os
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[2]

with sync_playwright() as p:
    browser = p.chromium.launch(headless=True, args=['--no-sandbox'])
    page = browser.new_page(viewport={'width': 1280, 'height': 1200})
    errors = []
    page.on('pageerror', lambda error: errors.append(str(error)))
    for condition in range(4):
        path = f'experiment/experiment-cond-{condition}.html'
        base = os.environ.get('STUDY_BASE_URL')
        page.goto(base.rstrip('/') + '/' + path if base else (ROOT / path).as_uri())
        page.evaluate("""() => {
            window.trial = exp.post_trials.find(t => t.catch_trial);
            $('.slide').hide();
            exp.slides.post_trial.present_handle(trial);
            $('#post_trial').stop(true, true).show();
        }""")
        handle = page.locator('#post-slider .ui-slider-handle')
        assert handle.bounding_box()['width'] < 40, 'Attention handle is oversized'
        handle.focus()
        handle.press('End')
        assert page.locator('#post-slider-val').input_value() == '100'

        def values():
            return page.evaluate("[1,2,3].map(n => Math.round($('#slider_' + n).slider('value') * 100))")

        def displayed():
            return [int(page.locator(f'#slider_{n}_val').input_value()) for n in (1, 2, 3)]

        first = page.locator('#slider_1 .ui-slider-handle')
        first.focus()
        # Inspect while the key is held: the slide event precedes the commit.
        page.keyboard.down('ArrowRight')
        assert values() == displayed() == [1, 0, 0], (values(), displayed())
        page.keyboard.up('ArrowRight')
        first.press('End')
        assert values() == displayed() == [100, 0, 0]
        assert page.locator('#post-button').is_enabled()

        second = page.locator('#slider_2 .ui-slider-handle')
        second.focus()
        second.press('End')
        assert values() == displayed() == [100, 0, 0], 'Budget exceeded'
        first.focus()
        first.press('ArrowLeft')
        second.focus()
        second.press('ArrowRight')
        assert values() == displayed() == [99, 1, 0]

        # Reset across trials must rebuild working handles and clear readouts.
        for repeat in range(3):
            page.evaluate("exp.slides.post_trial.present_handle(trial); $('#post_trial').stop(true, true).show();")
            assert page.locator('#post_trial .sentence-rating .ui-slider-handle').count() == 3
            assert values() == displayed() == [0, 0, 0]
            assert page.locator('#post-button').is_disabled()
            track = page.locator('#slider_1').bounding_box()
            page.mouse.move(track['x'], track['y'] + track['height'] / 2)
            page.mouse.down()
            page.mouse.move(track['x'] + track['width'] * .75, track['y'] + track['height'] / 2, steps=10)
            dragged = values()[0]
            assert 74 <= dragged <= 76, values()
            assert values() == displayed() == [dragged, 0, 0], (values(), displayed())
            page.mouse.up()
            # With 75 points used, dragging the next slider to 100 clamps at 25.
            track = page.locator('#slider_2').bounding_box()
            page.mouse.click(track['x'] + track['width'] - 2, track['y'] + track['height'] / 2)
            assert values() == displayed() == [dragged, 100 - dragged, 0], (values(), displayed())
            assert page.locator('#post-button').is_disabled(), 'Attention still unanswered'
            attention = page.locator('#post-slider .ui-slider-handle')
            attention.focus()
            attention.press('End')
            attention.press('Home')
            assert page.evaluate('trial.attention_rating') == 0
            assert page.locator('#post-button').is_enabled()
        print(f'PASS condition {condition}: live values, budget, resets, attention and continue')
    assert not errors, errors
    browser.close()
