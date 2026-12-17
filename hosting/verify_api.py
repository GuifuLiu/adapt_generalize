#!/usr/bin/env python3
"""Exercise the local save API, retry semantics, and private path isolation."""
import copy
import json
import os
import urllib.request
import urllib.error
import uuid
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

base = os.environ.get('STUDY_BASE_URL', 'http://127.0.0.1:9080').rstrip('/')
condition_id = int(os.environ.get('STUDY_CONDITION_ID', '0'))
assert condition_id in range(4)
directory = Path(__file__).parent / 'private/responses'
submission_id = str(uuid.uuid4())
payload = {'submission_id': submission_id, 'study': 'adapt-generalize-cond-' + str(condition_id),
           'prolific': {'PROLIFIC_PID': 'TEST_API', 'STUDY_ID': 'TEST', 'SESSION_ID': 'TEST'},
           'data': {'failure_mode': None, 'trials': [{'rating1': 0.6}], 'exp_trials': []}}

def request(path, data=None):
    req = urllib.request.Request(base + path, data=json.dumps(data).encode() if data is not None else None,
                                 headers={'Content-Type': 'application/json'} if data is not None else {})
    try:
        with urllib.request.urlopen(req, timeout=30) as response:
            return response.status, response.read()
    except urllib.error.HTTPError as error:
        return error.code, error.read()

target = directory / (submission_id + '.json')
try:
    assert request('/study-api/health')[0] == 200
    code, body = request('/study-api/submit', payload)
    assert code == 200, (code, body)
    result = json.loads(body)
    assert result['saved'] and result['submission_id'] == submission_id
    assert result['completion_url'] == 'https://app.prolific.com/submissions/complete?cc=CSKF5QPH'
    original = target.read_bytes()
    assert json.loads(original)['payload'] == payload
    assert target.stat().st_mode & 0o777 == 0o600
    with ThreadPoolExecutor(max_workers=8) as pool:
        codes = list(pool.map(lambda _: request('/study-api/submit', payload)[0], range(12)))
    assert codes == [200] * 12, codes
    assert target.read_bytes() == original
    changed = copy.deepcopy(payload)
    changed['data']['trials'][0]['rating1'] = 0.2
    assert request('/study-api/submit', changed)[0] == 409
    assert target.read_bytes() == original
    assert request('/study-api/submit', {})[0] == 400
    assert request('/study-api/submit', {**payload, 'submission_id': '../escape'})[0] == 400
    assert request('/study-api/submit', {**payload, 'study': 'adapt-generalize-cond-4'})[0] == 400
    for path in ['/hosting/.env', '/hosting/private/responses/' + target.name,
                 '/.git/config', '/settings', '/dynamicAssets/../conf/application.conf']:
        assert request(path)[0] == 404, path
    print('PASS: durable local payload, restrictive permissions, concurrent idempotent retries, conflict rejection, invalid input and private path isolation')
finally:
    target.unlink(missing_ok=True)
