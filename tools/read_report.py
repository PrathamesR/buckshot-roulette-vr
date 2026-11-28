#!/usr/bin/env python3
"""Summarises a playtest report zip (iteration 142; see PLAYTEST.md).

    python3 tools/read_report.py BRVR-report_2026-11-28_15-30-00.zip [--context 25] [--notes BRVR-notes_....txt] [--out DIR]

Prints: system.txt; the Windows crash entries (faulting module and offset); for every log (newest first) the mod iteration, the time
span, whether it ended cleanly (Godot's "leaked at exit" lines / the pause menu's quit) or stopped dead (a crash or a kill), the
scene timeline, the multiplayer role, script errors, and the last lines of a run that stopped dead; then every PLAYTEST MARK with the
log lines around it, and the tester's notes. The zip is also unpacked into --out (default: next to the zip, without .zip) for grep.
"""
import argparse, os, re, sys, zipfile

CLEAN = re.compile(r'leaked at exit|quit from the pause menu|RIDs of type .* were leaked')
MARK = re.compile(r'===== PLAYTEST MARK (\d+) at (\S+) \((.*?)\) by (.*?), iteration (\d+) =====')
REPORT = re.compile(r'===== PLAYTEST REPORT (\S+) being saved')
SCENE = re.compile(r'VRBoot: scene is now (\S+)')
ITER = re.compile(r'VRBoot: iteration (\d+) ready')
STAMP = re.compile(r'^\[(\d\d:\d\d:\d\d)\]')
NOISE = re.compile(r'^\s+at: |Condition "!version"|log written out|^\s*\d+ \| |^E\s+\d+->|leaderboard result')


def read(z, name):
    return z.read(name).decode('utf-8', 'replace')


def log_summary(name, text, ctx):
    lines = text.splitlines()
    it = ITER.search(text)
    clean = bool(CLEAN.search(text))
    scenes = []
    for m in SCENE.finditer(text):
        if not scenes or scenes[-1] != m.group(1):
            scenes.append(m.group(1))
    times = [m.group(1) for m in (STAMP.match(l) for l in lines) if m]
    roles = sorted(set(re.findall(r'multiplayer (host|guest)', text)))
    errs = [l for l in lines if 'SCRIPT ERROR' in l]
    print(f'\n== {name}: iteration {it.group(1) if it else "?"}, {len(lines)} lines'
          + (f', game clock {times[0]} - {times[-1]}' if times else '')
          + (', ENDED CLEANLY' if clean else ', STOPPED DEAD (crash, freeze or kill)'))
    print('   scenes: ' + ' > '.join(scenes) if scenes else '   scenes: (none)')
    if roles:
        print('   multiplayer: ' + ', '.join(roles))
    if errs:
        print(f'   SCRIPT ERRORS: {len(errs)}')
        for e in sorted(set(errs))[:8]:
            i = lines.index(e)
            print('     ' + e.strip()[:160] + ('  @ ' + lines[i + 1].strip()[:120] if i + 1 < len(lines) else ''))
    if not clean:
        tail = [l for l in lines if not NOISE.search(l)][-ctx:]
        print('   last lines before it stopped:')
        for l in tail:
            print('     | ' + l[:200])
    marks = []
    for i, l in enumerate(lines):
        m = MARK.search(l)
        if m:
            marks.append((int(m.group(1)), m.group(2), m.group(3), m.group(4), i))
    return marks, lines


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('zip')
    ap.add_argument('--context', type=int, default=25, help='log lines shown before each mark and at the end of a dead run')
    ap.add_argument('--notes', help="the tester's notes file")
    ap.add_argument('--out', help='unpack here')
    a = ap.parse_args()
    z = zipfile.ZipFile(a.zip)
    out = a.out or re.sub(r'\.zip$', '', a.zip)
    z.extractall(out)
    names = z.namelist()
    print(f'report {os.path.basename(a.zip)}: {len(names)} files, unpacked to {out}')
    if 'system.txt' in names:
        print('\n-- system.txt\n' + read(z, 'system.txt').strip())
    if 'not_included.txt' in names:
        print('\n-- not included\n' + read(z, 'not_included.txt').strip())
    if 'windows_crash_events.txt' in names:
        ev = read(z, 'windows_crash_events.txt').lstrip('\ufeff')
        print('\n-- Windows crash entries')
        hits = re.findall(r'TimeCreated\s*:\s*(.*?)\n.*?Faulting module name: ([^,\n]*).*?Exception code: (\S+).*?Fault offset: (\S+)', ev, re.S)
        if hits:
            for t, mod, code, off in hits:
                print(f'   {t.strip()}  module {mod.strip()}  exception {code}  offset {off}')
        else:
            print('   ' + ev.strip()[:600])
    logs = sorted([n for n in names if n.startswith('logs/') and n.endswith('.log')],
                  key=lambda n: (n != 'logs/godot.log', n), reverse=False)
    # godot.log is the newest run; the archived ones are named by the time they were rotated
    logs = ['logs/godot.log'] * ('logs/godot.log' in logs) + sorted([n for n in logs if n != 'logs/godot.log'], reverse=True)
    all_marks = []
    for n in logs:
        marks, lines = log_summary(n, read(z, n), a.context)
        for mk in marks:
            all_marks.append((n, mk, lines))
    print('\n-- MARKS' + ('' if all_marks else ': none in the logs'))
    for n, (num, t, where, src, i), lines in sorted(all_marks, key=lambda x: (x[0], x[1][4])):
        print(f'\n## mark {num} at {t} ({where}, by {src}) - {n} line {i + 1}')
        got = []
        for l in reversed(lines[max(0, i - 5000):i]):        # the game's shader errors can fill thousands of lines: skip them
            if not NOISE.search(l):
                got.append(l)
                if len(got) >= a.context:
                    break
        for l in reversed(got):
            print('   | ' + l[:200])
    if a.notes and os.path.exists(a.notes):
        print('\n-- notes\n' + open(a.notes, encoding='utf-8-sig', errors='replace').read().strip())


main()
