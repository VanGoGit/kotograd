"""Original short, mono effects for the waterfront. Run with Python, NumPy and SciPy.
The browser reads the finished WAVs, without synthesis or additional dependencies.
"""
from pathlib import Path
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, lfilter

RATE = 22050
TARGET = Path(__file__).resolve().parents[1] / "assets" / "sounds"
rng = np.random.default_rng(216)
tau = 2 * np.pi


def time(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def curve(t, *knots):
    x, y = zip(*knots)
    return PchipInterpolator(x, y)(np.clip(t, x[0], x[-1]))


def phase(hz):
    return tau * np.cumsum(hz) / RATE


def breath(t, lo, hi):
    filtered = sosfilt(butter(2, (lo, hi), btype="bandpass", fs=RATE, output="sos"),
                       rng.normal(size=t.size))
    return filtered / np.std(filtered)


def bell(t, hz, fall, partials):
    return sum(a * np.sin(tau * hz * k * t) * np.exp(-t * fall * k ** .65)
               for k, a in partials)


def write(name, signal, peak=.62):
    sample = signal - np.mean(signal)
    n = round(.009 * RATE)
    fade = np.sin(np.linspace(0, np.pi / 2, n)) ** 2
    sample[:n] *= fade
    sample[-n:] *= fade[::-1]
    sample *= peak / np.max(np.abs(sample))
    wavfile.write(TARGET / (name + ".wav"), RATE, np.rint(sample * 32767).astype("<i2"))


def purr():
    t = time(1.86)
    pulse = phase(25 + 2.1 * np.sin(tau * 1.04*t) + .45 * breath(t, 2, 16))
    raw = np.maximum(0, np.cos(pulse))**8
    raw *= 1 + .2 * breath(t, 5, 28)
    rumble = np.zeros_like(t)
    for f, gain, decay in [(125, 1, 102), (275, .86, 178), (560, .54, 280), (865, .15, 322)]:
        r = np.exp(-decay / RATE)
        rumble += gain * lfilter([1-r], [1, -2*r*np.cos(tau*f/RATE), r*r], np.diff(raw, prepend=0))
    env = curve(t, (0, 0), (.21, 1), (.59, .67), (.77, .23), (.97, .87), (1.3, .67),
                (1.45, .26), (1.59, .56), (1.86, 0))
    rustle = breath(t, 100, 670) + .17 * breath(t, 1100, 2450)
    purr = env * (rumble + .024*(raw+.36)*rustle)
    chime = np.zeros_like(t)
    for delay, hz, volume in [(0, 587, .9), (.13, 740, .74), (.23, 880, .53)]:
        s = np.maximum(0, t-delay)
        chime += volume * (1-np.exp(-s*150)) * bell(s, hz, 9.5, [(1, 1), (2, .14), (3.01, .06)])
    write("purr", .23 * purr / np.max(np.abs(purr)) + .29 * chime, .44)


def traffic():
    t = time(.54)
    notes = np.zeros_like(t)
    for start, length, f in [(0, .136, 587), (.184, .222, 494)]:
        v = (t-start)/length
        env = curve(v, (0, 0), (.14, 1), (.66, .82), (1, 0))
        ph = phase(f * curve(v, (0, .86), (.17, 1.026), (.5, 1), (1, .95)))
        notes += env * (.78*np.sin(ph) + .15*np.sin(2*ph) + .11*np.sin(1.51*ph))
    write("beep", notes, .42)

    t = time(1.38)
    d = (t-.66)/.33
    env = np.sin(t * np.pi/1.38)**1.5 / (1 + .46*d*d)
    rev = phase(121 - 19*np.tanh(d) + 1.6*np.sin(11*t))
    motor = .42*np.sin(rev) + .4*np.sin(2*rev) + .19*np.sin(3*rev) + .1*np.sin(5*rev)
    tires = .17*breath(t, 260, 1450) + .11*breath(t, 1150, 3400)
    write("pass", env * (motor + tires + .12 * breath(t, 74, 390)), .52)

    t = time(.98)
    hits = np.zeros_like(t)
    for start, volume in [(0, .88), (.158, 1)]:
        s = np.maximum(0,t-start)
        hits += volume * (1-np.exp(-s*620)) * bell(s, 1256, 6, [(1, 1),(1.008, .62),(2.62, .32),(3.86,.19)])
    write("ring", hits, .4)


def soft_paws():
    # One padded step. The game places it on a footfall and alternates the pitch.
    t = time(.108)
    pad = np.sin(phase(475 + 170 * np.exp(-t*75)))
    down = breath(t, 450, 1060)
    fluff = breath(t, 1120, 2340)
    env = curve(t, (0, 0), (.014, .87), (.023, 1), (.05, .26), (.095, 0))
    write("step", env * (.62*pad + .38*down + .08*fluff), .34)

    t = time(.29)
    y = np.zeros_like(t)
    for delay, hz, volume in [(0, 320, 1), (.09, 390, .77)]:
        s = np.maximum(0,t-delay)
        osc = np.sin(phase(130+hz*np.exp(-s*49)))
        y += volume * (1-np.exp(-s*200)) * np.exp(-s*26) * (osc + .25*breath(t, 300, 1270))
    write("paws", y, .49)
    t = time(.77)
    y = np.zeros_like(t)
    for start, amp in [(0,.75),(.22,.96),(.445,.71)]:
        s = np.maximum(0,t-start)
        grains = .70 + .30*np.sin(tau*(63*s-100*s*s))
        brush = breath(t, 480, 2000) + .31*breath(t, 1550, 4300)
        y += amp * (1-np.exp(-s*80)) * np.exp(-s*18) * grains * brush
    write("scratch", y, .48)


if __name__ == "__main__":
    TARGET.mkdir(exist_ok=True)
    purr()
    traffic()
    soft_paws()
