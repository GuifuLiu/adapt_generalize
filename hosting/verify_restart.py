#!/usr/bin/env python3
"""Verify a response survives stopping and restarting the local study stack."""
import json
import subprocess
import time
import urllib.request
import uuid
from pathlib import Path

submission_id = str(uuid.uuid4())
payload = {'submission_id': submission_id, 'study': 'adapt-generalize-cond-0',
           'prolific': {'PROLIFIC_PID': 'TEST_RESTART'},
           'data': {'failure_mode': None, 'trials': [], 'exp_trials': []}}
target = Path(__file__).parent / 'private/responses' / (submission_id + '.json')

def submit_when_ready():
    deadline = time.monotonic() + 120
    while True:
        try:
            request = urllib.request.Request('http://127.0.0.1:9080/study-api/submit',
                data=json.dumps(payload).encode(), headers={'Content-Type': 'application/json'})
            with urllib.request.urlopen(request, timeout=5) as response:
                assert json.load(response)['saved']
            return
        except Exception:
            if time.monotonic() > deadline:
                raise
            time.sleep(1)

try:
    submit_when_ready()
    before = target.read_bytes()
    subprocess.run(['docker', 'compose', '-p', 'adapt-study', 'stop'], check=True, cwd=Path(__file__).parent)
    assert target.read_bytes() == before
    subprocess.run(['docker', 'compose', '-p', 'adapt-study', 'up', '-d'], check=True, cwd=Path(__file__).parent)
    submit_when_ready()
    assert target.read_bytes() == before
    print('PASS: saved response survives complete stack stop/start; retry remains idempotent')
finally:
    target.unlink(missing_ok=True)
