#!/usr/bin/env python3
"""Run a synthetic full study plus save retry and eligibility-failure checks."""
import json
import os
import time
from collections import Counter
from pathlib import Path
from playwright.sync_api import sync_playwright

condition_id = int(os.environ.get('STUDY_CONDITION_ID', '0'))
assert condition_id in range(4)
study_name = 'adapt-generalize-cond-' + str(condition_id)
expected_profile = 'probably' if condition_id in (0, 2) else 'might'
expected_speaker = 'f' if condition_id in (0, 1) else 'm'
manual_id = os.environ.get('STUDY_MANUAL_ID') == '1'
participant_id = 'TEST_MANUAL_' + str(condition_id) if manual_id else 'TEST_BROWSER'
base = os.environ.get('STUDY_BASE_URL', 'http://127.0.0.1:9080').rstrip('/') + '/experiment/experiment-cond-' + str(condition_id) + '.html'
directory = Path(__file__).parent / 'private/responses'
completion = 'https://app.prolific.com/submissions/complete?cc=CSKF5QPH'
receipts = []
expected_attention = {'exp_trials': [], 'trials': []}

with sync_playwright() as p:
    browser = p.chromium.launch(headless=True, args=['--no-sandbox', '--autoplay-policy=no-user-gesture-required'])
    page = browser.new_page()
    stage = os.environ.get('STUDY_STAGE_DIR')
    if stage:
        def staged_resource(route):
            path = route.request.url.split('/experiment/', 1)[1].split('?', 1)[0]
            candidate = Path(stage) / path
            if candidate.is_file():
                route.fulfill(path=str(candidate), content_type='application/javascript' if path.endswith('.js') else 'text/html')
            else:
                route.continue_()
        page.route('**/experiment/**', staged_resource)
    page.on('dialog', lambda dialog: dialog.accept())
    errors = []
    http_errors = []
    page.on('pageerror', lambda error: errors.append(str(error)))
    page.on('response', lambda response: http_errors.append((response.status, response.url)) if response.status >= 400 else None)
    attempts = []

    def answer_attention(prefix, key):
        value = [0, 1, 99, 100, 50][len(expected_attention[key]) % 5]
        handle = page.locator('#' + prefix + '-slider .ui-slider-handle')
        handle.focus()
        # Real keyboard input exercises the widget and its callbacks, including
        # an explicit zero rather than accepting an untouched default.
        handle.press('End')
        if value in (0, 1):
            handle.press('Home')
        if value == 1:
            handle.press('ArrowRight')
        elif value == 99:
            handle.press('ArrowLeft')
        elif value == 50:
            track = page.locator('#' + prefix + '-slider').bounding_box()
            page.mouse.click(track['x'] + track['width'] / 2, track['y'] + track['height'] / 2)
        assert page.locator('#' + prefix + '-slider-val').input_value() == str(value)
        expected_attention[key].append(value)

    def submit_route(route):
        attempts.append(route.request.post_data_json)
        if len(attempts) == 1:
            route.abort()
        else:
            route.continue_()

    page.route('**/study-api/submit', submit_route)
    page.route('https://app.prolific.com/**', lambda route: route.fulfill(body='Prolific completion intercepted during test'))
    query = '?STUDY_ID=TEST&SESSION_ID=TEST_BROWSER'
    if not manual_id:
        query += '&PROLIFIC_PID=' + participant_id
    page.goto(base + query)
    if manual_id:
        assert page.locator('#start_button').is_disabled()
        assert page.locator('#prolific_id').get_attribute('readonly') is None
        page.locator('#prolific_id').fill('  ' + participant_id + '  ')
    else:
        assert page.locator('#prolific_id').input_value() == participant_id
        assert page.locator('#prolific_id').get_attribute('readonly') is not None
    counts = page.evaluate('({exposure: exp.exp_trials.length, test: exp.post_trials.length})')
    exposure = page.evaluate('exp.exp_trials')
    test_trials = page.evaluate('exp.post_trials')
    assert counts == {'exposure': 25, 'test': 36}
    expected_exposure = Counter({('probably', 60): 10, ('bare', 100): 5, ('might', 25): 10}) if expected_profile == 'probably' else Counter({('might', 60): 10, ('bare', 100): 5, ('probably', 90): 10})
    actual_exposure = Counter((t['modal'], int(t['percentage_blue']) if t['color'] == 'blue' else 100-int(t['percentage_blue'])) for t in exposure)
    assert actual_exposure == expected_exposure, actual_exposure
    assert sum(bool(t['catch_trial']) for t in exposure) == 6
    assert sum(bool(t['catch_trial']) for t in test_trials) == 9
    assert all((int(t['percentage_blue']) if t['color'] == 'blue' else 100-int(t['percentage_blue'])) > 0
               for t in exposure + test_trials if t['catch_trial'])
    assert all(t['video'].endswith('_' + expected_speaker) for t in exposure)
    assert {(t['pair'], t['percentage_blue'], t['color']) for t in test_trials} == {(pair, percentage, color) for pair in ['might-probably', 'could-think'] for percentage in [0,10,25,40,50,60,75,90,100] for color in ['blue','orange']}
    assert page.locator('#post-canvas img').get_attribute('src').endswith('still_' + expected_speaker + '.jpg')
    assert 'do you think' not in page.locator('#exp-attention-question').inner_text()
    assert 'do you think' not in page.locator('#post-attention-question').inner_text()
    page.locator('#start_button').click()
    page.wait_for_function('document.getElementById("test_player").readyState >= 2')
    page.wait_for_function('document.getElementById("test_player").currentTime > 0')
    print('PASS: test video loads and plays')
    page.locator('input[name=videoquestion][value="4"]').check()
    page.locator('#video_test-button').click()
    page.locator('#instructions-part1 input[type=button]').click()
    page.locator('#checkquestion-too-short').check()
    page.locator('#instructions-part2 input[type=button]').click()
    # Speed transitions; retain the real timers used by network timeouts.
    page.evaluate('''() => {
      $.fx.off = true;
      const original = window.setTimeout;
      window.setTimeout = (fn, delay, ...args) => original(fn, delay < 2000 ? 10 : delay, ...args);
    }''')
    deadline = time.monotonic() + 180
    while page.evaluate('_s.name') != 'subj_info':
        assert time.monotonic() < deadline, 'Study did not reach questionnaire'
        name = page.evaluate('_s.name')
        if name == 'exp_trial':
            check = page.evaluate('!!_s.stim.catch_trial')
            assert page.locator('#exp-button').is_disabled()
            if check:
                assert page.evaluate("$('#exp-slider').slider('option', 'disabled')")
                handle = page.locator('#exp-slider .ui-slider-handle')
                handle.focus()
                handle.press('End')
                assert page.evaluate('_s.stim.attention_rating') is None
            before = page.evaluate('exp.data_exp_trials.length')
            page.evaluate('_s.button()')
            assert page.evaluate('exp.data_exp_trials.length') == before
            page.wait_for_function('document.getElementById("exp-video").readyState >= 2')
            page.evaluate('''() => {
              const v = document.getElementById('exp-video');
              v.currentTime = Math.max(0, v.duration - 0.05); v.play();
            }''')
            page.wait_for_function('document.getElementById("exp-video").ended')
            if check:
                assert page.locator('#exp-button').is_disabled()
                assert not page.evaluate("$('#exp-slider').slider('option', 'disabled')")
                page.evaluate('_s.button()')
                assert page.evaluate('exp.data_exp_trials.length') == before
                answer_attention('exp', 'exp_trials')
            page.wait_for_function('!document.getElementById("exp-button").disabled')
            page.locator('#exp-button').click()
        elif name == 'test_instructions':
            page.locator('#test_instructions input[type=button]').click()
        elif name == 'post_trial':
            page.evaluate('''() => { $('#slider_1').slider('value', 0.6); $('#slider_2').slider('value', 0.3); $('#slider_3').slider('value', 0.1); }''')
            if page.evaluate('!!_s.stim.catch_trial'):
                assert page.locator('#post_trial input[type=button]').is_disabled()
                before = page.evaluate('exp.data_trials.length')
                page.evaluate('_s.button()')
                assert page.evaluate('exp.data_trials.length') == before
                answer_attention('post', 'trials')
            page.locator('#post_trial input[type=button]').click()
        else:
            raise AssertionError('Unexpected slide: ' + name)
        page.wait_for_timeout(60)
    page.locator('#language').fill('TEST_LANGUAGE')
    page.locator('#comments').fill('Synthetic browser test; remove this record after verification.')
    page.locator('#subj_info button').click()
    page.get_by_role('button', name='Retry saving').wait_for()
    assert page.url.startswith(base), 'Redirect occurred before confirmed saving'
    assert len(attempts) == 1
    # Reload must recover and retry the exact pending payload from session storage.
    page.reload()
    page.wait_for_url(completion)
    assert len(attempts) == 2 and attempts[0] == attempts[1]
    payload = attempts[-1]
    receipts.append(payload['submission_id'])
    assert payload['study'] == study_name
    assert payload['data']['prolific_id'] == participant_id
    assert payload['prolific']['PROLIFIC_PID'] == participant_id
    assert payload['data']['condition_id'] == condition_id
    assert payload['data']['condition'] == expected_profile
    assert payload['data']['speaker_condition'] == expected_speaker
    assert len(payload['data']['trials']) == counts['test']
    assert len(payload['data']['exp_trials']) == counts['exposure']
    record = json.loads((directory / (payload['submission_id'] + '.json')).read_text())
    assert record['payload'] == payload
    for key, expected in expected_attention.items():
        trials = record['payload']['data'][key]
        assert [t['attention_rating'] for t in trials if t['catch_trial']] == expected
        assert all(t['attention_rating'] is None for t in trials if not t['catch_trial'])
    print('PASS: real slider inputs saved exactly in JSON:', expected_attention)
    assert record['payload']['data']['prolific_id'] == participant_id
    assert record['payload']['prolific']['PROLIFIC_PID'] == participant_id
    assert not errors, errors
    assert not http_errors, http_errors
    print('PASS:', study_name, expected_profile, expected_speaker, counts, 'saved locally; participant ID recorded in both JSON fields;', 'manual entry' if manual_id else 'URL-prefilled entry', '; failed save blocks redirect; reload retries identical payload before Prolific completion')

    failure = browser.new_page()
    failure.goto(base + '?PROLIFIC_PID=TEST_FAILURE&SESSION_ID=TEST_FAILURE')
    failure.locator('#start_button').click()
    failure.locator('input[name=videoquestion][value="1"]').check()
    with failure.expect_response('**/study-api/submit') as response:
        failure.locator('#video_test-button').click()
    result = response.value.json()
    assert result['saved'] and not result.get('completion_url')
    receipts.append(result['submission_id'])
    failed_payload = json.loads((directory / (result['submission_id'] + '.json')).read_text())['payload']
    assert failed_payload['study'] == study_name
    assert failed_payload['data']['failure_mode'] == 'audio_check_failed'
    assert failure.url.startswith(base)
    print('PASS: failed audio check saved without completion redirect')
    browser.close()

for receipt in receipts:
    (directory / (receipt + '.json')).unlink()
