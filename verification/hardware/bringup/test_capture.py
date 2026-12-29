import pytest
from capture import parse, summarize


@pytest.mark.parametrize('line', ['garbage', '[]', '{}',
    '{"seq":1,"ms":0,"valid":false,"c":0,"rh":0}',
    '{"seq":1,"ms":0,"valid":true,"c":NaN,"rh":1}',
    '{"seq":1,"ms":0,"valid":true,"c":1,"rh":101}'])
def test_reject(line):
    with pytest.raises((KeyError, ValueError)):
        parse(line)


def test_fault_wrap_gap():
    fault = parse('{"seq":1,"ms":4294962296,"valid":false,"c":null,"rh":null}')
    ok = parse('{"seq":2,"ms":5000,"valid":true,"c":1,"rh":2}')
    r = summarize([fault, ok, dict(ok, seq=4, ms=25000)], 10000, 100)
    assert r['recovered'] and r['invalid'] == r['missing'] == r['bad_intervals'] == 1
    assert r['elapsed_ms'] == 30000 and r['stats']['c']['mean'] == 1


def test_offline_capture(monkeypatch, tmp_path):
    import capture
    import sys
    from contextlib import nullcontext
    from unittest.mock import Mock
    out = tmp_path/'run'
    stream = Mock()
    stream.read_until.side_effect = [
        b'{"event":"boot","gpio":4,"period_ms":10000}\n',
        b'{"seq":1,"ms":10000,"valid":false,"c":null,"rh":null}\n',
        b'broken\n']
    monkeypatch.setattr(capture.serial, 'Serial', lambda *a, **kw: nullcontext(stream))
    monkeypatch.setattr(sys, 'argv', ['capture.py', str(out), '--port', 'mock', '--seconds', '7'])
    monkeypatch.setattr(capture.time, 'monotonic', iter(range(10)).__next__)
    capture.main()
    report = capture.json.loads((out/'report.json').read_text())
    assert report['errors'] == report['invalid'] == 1
    assert report['boots'] == [10000] and not report['stats']
    assert ',,,0,1,' in (out/'samples.csv').read_text()
