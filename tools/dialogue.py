"""Edit the dry Sound sessions in .work/music/fighters into mono game assets.

Each actor has one catalog voice and one continuous take. All takes share the
same specialist cue order. Generate the runtime indices and captions together
so an edit cannot silently put a different line under a combat event.
"""
import json

from sound_design import ROOT, SRC, SR, load, np, write

OUT = ROOT / 'assets/voices'
SHEET = json.loads((ROOT / 'tools/dialogue.json').read_text('utf-8'))
FIGHTER = [line['cue'] for line in SHEET['ayla']['lines']]
CONTROL = [line['cue'] for line in SHEET['control']['lines']]


def envelope(x):
    n = SR // 100
    return np.sqrt(np.mean(x[:len(x)//n*n].reshape(-1, n)**2, axis=1))


def trim(x, actor, cue):
    # Keep close breaths and unvoiced attacks. Trim in 10 ms frames and
    # shorten only the empty space between phrases, never the performance.
    n = SR // 100
    rms = envelope(x)
    floor = .0038 if actor == 'mica' else .00045
    active = np.flatnonzero(rms > max(floor, rms.max() * .009))
    if not len(active):
        raise ValueError(f'Empty clip: {actor} {cue}')
    gap = 32 if actor == 'control' or cue in ('select', 'signal') else 20
    spans = np.split(active, np.flatnonzero(np.diff(active) > gap + 5) + 1)
    parts = []
    for i, span in enumerate(spans):
        before = gap // 2 if i else 4
        after = gap // 2 if i < len(spans)-1 else 12
        part = x[max(0, span[0]-before)*n:(span[-1]+1+after)*n].copy()
        fade = np.linspace(0, 1, n)
        part[:n] *= fade
        part[-n:] *= fade[::-1]
        parts.append(part)
    return np.concatenate(parts)


def perspective(x, actor):
    # Close suit mic for the player, restricted radio bandwidth for Meridian.
    # Pad the ends so the zero-phase EQ can't wrap transients into the onset.
    pad = SR // 20
    spectrum = np.fft.rfft(np.pad(x, pad))
    hz = np.fft.rfftfreq(len(x) + 2*pad, 1/SR)
    low, high = (285, 4900) if actor == 'control' else (86, 14500)
    spectrum *= (1 - np.exp(-(hz/low)**4)) / (1 + (hz/high)**8)
    spectrum *= np.interp(hz, [0, 320, 900, 2600, 6000, 11000], [1, .9, 1, 1.14, .94, 1])
    y = np.fft.irfft(spectrum, n=len(x) + 2*pad)[pad:-pad]
    if actor == 'pax':
        # Parallel modulated copy for the automaton. Keep consonants dry.
        y *= 1 + .21 * np.sin(2*np.pi*71*np.arange(len(y))/SR)
        y[307:] += .24 * y[:-307]
    elif actor != 'control':
        # Very short, low-level reflections off the inside of the visor.
        y[171:] += .075 * y[:-171]
        y[369:] -= .044 * y[:-369]
    return y


def master(session, actor, line):
    start = max(.08, line['start'] - .31)
    x = session[round(start*SR):round((line['end']+.36)*SR)]
    cue = line['cue']
    x = trim(perspective(x, actor), actor, cue)
    # Match the body of speech, without bringing a quiet aside up to a yell.
    rms = envelope(x)
    body = rms[rms > rms.max()*.115]
    target = .141 if actor == 'control' else {
        'select': .144, 'signal': .126, 'charm': .128, 'perfect': .131,
        'power': .158, 'power_alt': .158, 'hit': .143, 'critical': .146,
    }.get(cue, .15)
    x *= target / np.sqrt(np.mean(body**2))
    if actor == 'control':
        x = .52 * np.tanh(x / .52)
    return .94 * np.tanh(x / .94)


def build():
    OUT.mkdir(exist_ok=True)
    table = {}
    assert len({role['voice_id'] for role in SHEET.values()}) == len(SHEET)
    for actor, role in SHEET.items():
        cues = CONTROL if actor == 'control' else FIGHTER
        assert [line['cue'] for line in role['lines']] == cues, actor
        session = load('fighters/' + role['source']).mean(axis=1)
        table[actor] = []
        review = []
        for i, line in enumerate(role['lines']):
            piece = master(session, actor, line)
            assert .31 < len(piece)/SR < 7, (actor, line['cue'])
            write(OUT / f'{actor}_{i}.wav', piece)
            table[actor].append(line['text'])
            review.extend((piece, np.zeros(round(SR*.19))))
        write(SRC / 'fighters' / f'review_{actor}.wav', np.concatenate(review))
        print(actor, ' '.join(f'{len(x)/SR:.2f}' for x in review[::2]))

    out = 'extends RefCounted\n\n# Generated from the cue sheet by tools/dialogue.py.\n'
    for name, cues in [('Cue', FIGHTER), ('Mission', CONTROL)]:
        out += 'enum ' + name + ' { ' + ', '.join(cues).upper() + ' }\n'
    out += 'const LINES=' + json.dumps(table, indent='\t', ensure_ascii=False) + '\n'
    path = ROOT / 'game/lines.gd'
    if not path.exists() or path.read_text('utf-8') != out:
        path.write_text(out, 'utf-8')


if __name__ == '__main__':
    build()
