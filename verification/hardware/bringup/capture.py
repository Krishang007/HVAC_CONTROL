"""Collect one session, including sensor faults. Run pytest on its JSON report."""
import argparse
import csv
import json
import math
import statistics
import time
from pathlib import Path

import serial
from serial.tools import list_ports


def discover():
    devices = {}
    for p in list_ports.comports():
        if (p.vid, p.pid) == (0x10C4, 0xEA60):
            devices.setdefault(p.location or p.device, []).append(p.device)
    if len(devices) != 1:
        raise SystemExit("Need one CP2102 or an explicit --port")
    return min(next(iter(devices.values())), key=lambda s: 'usbserial' not in s)


def parse(line):
    d = json.loads(line)
    if not isinstance(d, dict):
        raise ValueError
    if d.get('event') == 'boot':
        if d.get('gpio') != 4 or type(d.get('period_ms')) != int:
            raise ValueError
        return d
    for k in ('ms', 'seq'):
        if type(d[k]) != int or not 0 <= d[k] < 2**32:
            raise ValueError
    pair = d['c'], d['rh']
    if d['valid'] is False and pair == (None, None):
        return d
    if (d['valid'] is True and
            all(type(x) in (int, float) and math.isfinite(x) for x in pair)
            and 0 <= d['rh'] <= 100):
        return d
    raise ValueError


def summarize(rows, period, tolerance):
    gaps = [(b['seq'] - a['seq']) % 2**32 for a, b in zip(rows, rows[1:])]
    intervals = [(b['ms'] - a['ms']) % 2**32 for a, b in zip(rows, rows[1:])]
    good = [r for r in rows if r['valid']]
    stats = {}
    for field in ('c', 'rh'):
        v = [r[field] for r in good]
        if v:
            stats[field] = dict(min=min(v), max=max(v), mean=statistics.mean(v),
                                std=statistics.stdev(v) if len(v) > 1 else None)
    return dict(samples=len(rows), valid=len(good), invalid=len(rows)-len(good),
                recovered=any(not a['valid'] and b['valid'] and g == 1
                              for a, b, g in zip(rows, rows[1:], gaps)),
                missing=sum(g-1 for g in gaps if 1 < g < 2**31),
                discontinuities=sum(g != 1 for g in gaps),
                bad_intervals=sum(abs(i-period) > tolerance for i in intervals),
                elapsed_ms=sum(intervals), stats=stats)


def main():
    p = argparse.ArgumentParser()
    p.add_argument('out', type=Path)
    p.add_argument('--port')
    p.add_argument('--seconds', type=float, default=630)
    p.add_argument('--period', type=int, default=10000)
    p.add_argument('--tolerance', type=int, default=100)
    p.add_argument('--plot', action='store_true')
    a = p.parse_args()
    port = a.port or discover()
    a.out.mkdir(parents=True)
    if a.plot:
        import matplotlib.pyplot as plt
        plt.ion()
        fig, axes = plt.subplots(2, sharex=True)
    rows, boots, errors = [], [], 0
    elapsed = 0
    with serial.Serial(port, 115200, timeout=.1, exclusive=True) as s, (
            a.out/'samples.csv').open('x', newline='') as f, (
            a.out/'wire.bin').open('xb') as raw:
        w = csv.writer(f)
        w.writerow(['Time_s','Temperature_C','Humidity_RH','Valid','Seq','Millis','Host_s'])
        start = time.monotonic()
        buf = b''
        while time.monotonic()-start < a.seconds:
            if a.plot:
                plt.pause(.01)
            chunk = s.read_until(size=512)
            raw.write(chunk)
            buf += chunk
            if not buf.endswith(b'\n') and len(buf) < 512:
                continue
            line, buf = buf, b''
            host = time.monotonic()-start
            try:
                d = parse(line)
            except (KeyError, ValueError, OverflowError):
                if boots or rows or line.lstrip().startswith(b'{'):
                    errors += 1
                continue
            if 'event' in d:
                boots.append(d['period_ms'])
                if rows:
                    errors += 1
                    break
                continue
            if rows:
                elapsed += (d['ms']-rows[-1]['ms']) % 2**32
            d['time'] = elapsed/1000
            d['host'] = host
            rows.append(d)
            w.writerow([d['time'], d['c'], d['rh'], int(d['valid']), d['seq'], d['ms'], host])
            f.flush()
            print(d, flush=True)
            if a.plot:
                for ax, key, label in zip(axes, ('c','rh'), ('°C','RH %')):
                    ax.clear()
                    ax.plot([r['time'] for r in rows], [r[key] for r in rows], '.-')
                    ax.set_ylabel(label)
                axes[-1].set_xlabel('Elapsed time (s)')
                fig.canvas.draw_idle()
        if buf:
            errors += 1
    report = summarize(rows, a.period, a.tolerance)
    report.update(port=port, boots=boots, errors=errors, period=a.period,
                  tolerance=a.tolerance, first=rows[0]['seq'] if rows else None,
                  host_span=rows[-1]['host']-rows[0]['host'] if rows else 0,
                  tail=time.monotonic()-start-rows[-1]['host'] if rows else None)
    result = json.dumps(report, indent=2)
    (a.out/'report.json').write_text(result)
    print(result)


if __name__ == '__main__':
    main()
