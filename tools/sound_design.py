"""Edit, trim, layer and normalize original Sound recordings. Offline only."""
from pathlib import Path
import numpy as np
import wave
import subprocess

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/sfx'
MUSIC = ROOT / 'assets/music'
SRC = ROOT / '.work/music'
OUT.mkdir(exist_ok=True)
SR = 48000


def load(name):
    with wave.open(str(SRC / (name + '.wav')), 'rb') as f:
        assert f.getframerate() == SR
        samples = np.frombuffer(f.readframes(f.getnframes()), '<i2')
        return samples.astype(float).reshape(-1, f.getnchannels()) / 32768


def write(path, x):
    with wave.open(str(path), 'wb') as f:
        f.setparams((1 if x.ndim == 1 else x.shape[1], 2, SR, 0, 'NONE', ''))
        f.writeframes((x.clip(-1, 1)*32767).astype('<i2').tobytes())


def soundtrack():
    for name in ['parallax','diffraction','flux','delta','orbit_waltz','horizon','umbra','airlock','continuum']:
        x = load(name)
        # Trim alternate takes at the actual end of the phrase. Blend
        # across the wrap so the station fan and score never hard-cut.
        end = {'diffraction':60., 'umbra':60.04, 'horizon':65.1, 'continuum':60.}.get(name)
        if end:
            x = x[:int(end*SR)]
        overlap = {'airlock':2.8, 'parallax':1.26, 'flux':0.16, 'delta':.42, 'orbit_waltz':.23,
                   'umbra':.035, 'horizon':.69, 'diffraction':.038, 'continuum':.068}[name]
        n = int(overlap*SR)
        fade = np.linspace(0, 1, n).reshape(-1,1)
        x[:n] = np.sqrt(fade)*x[:n] + np.sqrt(1.-fade)*x[-n:]
        x = x[:-n]
        # 3 ms edge smoothing protects the loop seam.
        edge = np.linspace(0, 1, 144).reshape(-1,1)
        x[:len(edge)] *= edge
        x[-len(edge):] *= edge[::-1]
        x *= min(0.94 / abs(x).max(), 0.145 / np.sqrt(np.mean(x*x)))
        local = SRC / (name + '_mix.wav')
        write(local, x)
        subprocess.run(['ffmpeg.exe','-hide_banner','-v','error','-y','-i', str(local),'-c:a','libvorbis','-q:a','5','-metadata','LOOPSTART=0',str(MUSIC / (name+'.ogg'))], check=True)


def edit():
    clips = [load(n).mean(axis=1) for n in ('shots','motion','prize','weapons','station','interface')]

    def cut(source, start, end, rate=1.0, volume=1.0, delay=0):
        x = clips[source][int(start*SR):int(end*SR)]
        x = np.interp(np.arange(0, len(x)-1, rate), np.arange(len(x)), x)
        x *= volume/max(1e-6,abs(x).max())
        n = min(len(x)//3, 1440)
        x[:28] *= np.linspace(0,1,28)
        x[-n:] *= np.linspace(1,0,n)
        return np.pad(x, (int(SR*delay),0))

    def mix(name, *layers):
        x = np.zeros(max(map(len,layers)))
        for layer in layers:
            x[:len(layer)] += layer
        x = np.tanh(x*1.35)
        x *= 0.88 / abs(x).max()
        write(OUT / (name + '.wav'), x)

    # Each source is an original Sound effect sheet. Edits use only
    # timing, blending and gain. Nothing is synthesised by the game.
    mix('shot0',cut(3,0,.36,1.35,.96),cut(3,10,10.36,1.32,.68),cut(4,4,4.23,1.81,.59))
    mix('shot1',cut(3,2,2.52,.88),cut(3,10,10.43,.97,.85),cut(4,10,10.51,1.28,.63))
    mix('shot2',cut(3,4,4.19,1.54),cut(3,10,10.29,1.57,.82))
    mix('shot3',cut(3,6,6.42,1.18),cut(3,0,.27,1.53,.61),cut(3,10,10.33,1.47,.65))
    mix('shot4',cut(3,8,8.52,1.75),cut(3,0,.37,1.83,.48),cut(4,8,8.19,1.24,.47))
    mix('shot5',cut(3,10,10.83,.79),cut(3,14,14.69,1.36,.71),cut(3,6,6.42,.84,.55))
    mix('shot6',cut(3,12,12.83,1.18),cut(4,1.01,1.59,1.45,.78),cut(3,10,10.34,.83,.44))
    mix('shot7',cut(3,14,14.41,1.72,.73),cut(4,8,8.26,1.79,.52),cut(3,8.05,8.47,1.61,.39))
    mix('shot8',cut(3,.39,.69,1.26),cut(0,0,.16,1.53,.46))
    mix('explode',cut(4,10,10.94,.96),cut(3,12,12.88,.8,.69))
    mix('eject',cut(4,1.86,2.28,1.16),cut(0,22.0,22.46,.86,.54))
    mix('reload',cut(4,4.0,4.63,1.46),cut(0,25.98,26.35,1.18,.73,.11))
    mix('switch',cut(0,25.98,26.42),cut(4,1.07,1.53,1.82,.48))
    mix('dash',cut(1,.25,.7,1.24),cut(4,1.01,1.55,1.12,.54))
    mix('bounce',cut(5,12,12.88,1.42),cut(4,1.04,1.49,1.36,.68))
    mix('jump',cut(1,10,10.35,1.34),cut(1,4,4.35,1.47,.38))
    mix('land',cut(4,6,6.23,.87),cut(3,4,4.18,.76,.62))
    mix('hit',cut(4,6,6.19,1.41),cut(4,8,8.18,1.92,.44))
    mix('crit',cut(5,2,2.4,1.37),cut(4,8,8.47,1.72,.67))
    mix('pop',cut(4,8,8.84,1.34),cut(3,10.0,10.34,1.14,.55),cut(0,4.5,4.9,1.5,.29))
    mix('charge',cut(4,14,15.46,1.46))
    mix('stomp',cut(4,12,12.88,.83),cut(4,0,.41,1.27,.69))
    mix('angry',cut(4,14,15.93,1.08),cut(4,10,11.06,.81,.62))
    mix('shield',cut(5,12,13.21,1.37))
    mix('hurt',cut(4,0,.58,.97),cut(1,27.99,28.46,.8,.47),cut(4,6,6.43,.79,.63))
    mix('hover',cut(5,2,2.21,1.32))
    mix('click',cut(5,4,4.28,.94))
    mix('ticket',cut(5,.188,.384,1.71))
    mix('charm',cut(5,8,9.44,1.32),cut(5,2,2.47,1.35,.42))
    mix('heal',cut(5,8,9.52,1.4),cut(5,4,4.29,1.57,.57))
    mix('ready',cut(5,4,4.41,1.19))
    mix('alert',cut(2,11.99,12.84,.92))
    mix('door',cut(4,0,1.89,1.17))
    mix('bossintro',cut(4,0,1.78,.74),cut(4,14,15.79,.88,.71))
    mix('win',cut(2,19.85,23.72))
    mix('clear',cut(5,8,9.59,1.05),cut(4,1.01,1.54,.88,.26))
    mix('lost',cut(4,0,.93,.58),cut(2,16.08,18.66,.86,.49))
    mix('power',cut(5,6.1,7.85,1.41))
    mix('freeze',cut(5,12,13.33,.79),cut(4,8,9.04,.83,.63))

if __name__ == '__main__':
    edit()
    soundtrack()
