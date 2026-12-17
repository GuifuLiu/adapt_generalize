#!/usr/bin/env python3
"""Export local response files to JSONL, or flatten trial data to CSV."""
import argparse
import csv
import json
import sys
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--csv', action='store_true', help='One row per trial; JSONL otherwise')
parser.add_argument('--directory', type=Path, default=Path(__file__).parent / 'private/responses')
args = parser.parse_args()
records = [json.loads(p.read_text()) for p in sorted(args.directory.glob('*.json'))]
if not args.csv:
    for record in records:
        print(json.dumps(record, ensure_ascii=False))
else:
    rows = []
    for record in records:
        payload = record['payload']
        metadata = {'submission_id': payload['submission_id'], 'received_at': record['received_at'],
                    'study': payload['study'],
                    'condition_id': payload['data'].get('condition_id', int(payload['study'][-1])),
                    'speaker_condition': payload['data'].get('speaker_condition'),
                    'condition': payload['data'].get('condition'),
                    'failure_mode': payload['data'].get('failure_mode'), **payload['prolific']}
        for block in ['trials', 'exp_trials']:
            for index, trial in enumerate(payload['data'].get(block, [])):
                row = {**trial, **metadata, 'block': block, 'trial_index': index}
                rows.append({k: json.dumps(v) if isinstance(v, (list, dict)) else v for k, v in row.items()})
    if rows:
        writer = csv.DictWriter(sys.stdout, fieldnames=sorted({key for row in rows for key in row}))
        writer.writeheader()
        writer.writerows(rows)
