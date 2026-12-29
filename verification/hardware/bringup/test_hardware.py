import json
import os
from pathlib import Path

import pytest


@pytest.mark.parametrize('case', range(1, 10), ids=[f'HW-{n:03}' for n in range(1,10)])
def test_board(case):
    if not os.getenv('HVAC_REPORT'):
        pytest.skip('No physical capture selected')
    r = json.loads(Path(os.environ['HVAC_REPORT']).read_text())
    continuous = (r['samples'] >= 2 and not r['discontinuities'] and
                  not r['errors'] and len(r['boots']) <= 1 and
                  (not r['boots'] or r['first'] == 1) and
                  r['tail'] <= r['period']/1000 + 1)
    if case == 1:
        assert r['boots'] == [r['period']] and r['first'] == 1
    elif case == 2:
        assert r['valid'] > 0
    elif case in (3,4):
        assert ('c' if case == 3 else 'rh') in r['stats']
    elif case == 5:
        assert continuous and not r['bad_intervals']
    elif case == 6:
        assert continuous and not r['bad_intervals'] and not r['invalid']
        assert r['elapsed_ms'] >= 600000 and r['host_span'] >= 600
    elif case in (7,8):
        if not r['invalid']:
            if os.getenv('HVAC_FAULT') == '1':
                pytest.fail('Expected a physical sensor fault')
            pytest.skip('No invalid record observed')
        assert continuous
        if case == 8:
            assert r['recovered'] and r['valid'] > 0
    else:
        assert continuous
