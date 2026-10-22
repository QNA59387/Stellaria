"""Clean-r3: dry designed families, no engine recordings, delay or reverb."""
import numpy as np
SR = 48000

def note(hz, seconds, partials=(1, .18, .04), attack=.003, decay=5):
    t = np.arange(round(seconds*SR))/SR
    y = sum(g*np.sin(2*np.pi*hz*(i+1)*t) for i,g in enumerate(partials))
    y *= np.exp(-decay*t/seconds)
    a = min(round(attack*SR), len(y)//3)
    r = min(round(.018*SR), len(y)//3)
    y[:a] *= np.sin(np.linspace(0,np.pi/2,a))**2
    y[-r:] *= np.cos(np.linspace(0,np.pi/2,r))**2
    return y

def sequence(freqs, seconds=.075, gap=.055, partials=(1,.12), attack=.003):
    y=np.zeros(round(((len(freqs)-1)*gap+seconds)*SR))
    for i,hz in enumerate(freqs):
        n=note(hz,seconds,partials,attack)
        offset=round(i*gap*SR); y[offset:offset+len(n)] += n
    return y

def movement(hz, seconds):
    # Finite, smooth sine gesture; no noisy thrust or resonant tail.
    t=np.arange(round(seconds*SR))/SR
    phase=2*np.pi*(hz*t + .5*(hz*.8/seconds)*t*t)
    return np.sin(phase)*np.sin(np.pi*t/seconds)**3

def make(key, variant):
    detune=(1,.975,1.025)[variant]
    # Dry plucked weapon transients; unlike movement these have no pitch sweep.
    weapons={'shoot':(760,.065,(1,.32,.09)), 'drone':(1100,.045,(1,.06)),
             'enemy_shoot':(310,.085,(1,.35,.15)), 'sniper':(480,.115,(1,.15,.22)),
             'laser':(360,.13,(1,.08)), 'boss_laser':(180,.19,(1,.3,.08)),
             'sun':(620,.12,(1,.06)), 'execute':(920,.065,(1,.22,.10))}
    if key in weapons:
        hz,d,p=weapons[key]; return note(hz*detune,d,p), 'dry-pluck'
    if key in ['dash','enemy_dash','rush','phase','teleport']:
        hz,d={'dash':(420,.10),'enemy_dash':(270,.12),'rush':(220,.15),
              'phase':(670,.08),'teleport':(510,.13)}[key]
        return movement(hz,d), 'finite-motion-gesture'
    impacts={'kill':(175,.09),'explosion':(105,.18),'blast':(145,.12),
             'mine':(95,.21),'death':(85,.32),'boss_defeated':(100,.40),
             'judgment':(115,.23),'hurt':(150,.12),'hit_enemy':(520,.045)}
    if key in impacts:
        hz,d=impacts[key]
        y=note(hz*detune,d,(1,.22,.05),.003,7)
        return y, 'muted-impact'
    # A dry two-mode mallet: restrained brightness, short fixed decay, no echo.
    glass={'crit':(980,.10),'shield_hit':(690,.10),'parry':(1170,.13),
           'freeze':(1320,.15),'xp':(1050,.055),'card_rare':(880,.20)}
    if key in glass:
        hz,d=glass[key]; hz*=detune
        return note(hz,d,(1,.03))+.25*note(hz*1.48,d,(1,),decay=8), 'short-glass'
    rhythms={'chain':([880,1170],.035,.028), 'burn':([250,320],.03,.025),
             'boss_skill':([330,330],.07,.12), 'boss':([220,277,220],.12,.16),
             'boss_phase':([277,330,440],.12,.14),
             'shield_break':([700,460,300],.055,.045),
             'shield_cast':([440,660],.09,.055), 'wave':([220,330],.09,.06),
             'gravity_pull':([240,180],.08,.065), 'singularity':([300,225,150],.09,.07),
             'nova':([330,495,660],.10,.055), 'ultimate':([330,440,660],.14,.07),
             'ultimate_ready':([660,880,1100],.11,.10), 'revive':([440,550,660],.15,.12),
             'levelup':([523,659,784],.12,.09), 'buff':([660,880],.09,.07),
             'upgrade':([600,900],.085,.06), 'divine':([550,825,1100],.14,.10),
             'hatch':([350,525],.045,.04)}
    if key in rhythms:
        fs,d,g=rhythms[key]
        return sequence([f*detune for f in fs],d,g), 'articulated-signal'
    clicks={'ui_hover':(850,.025),'ui_click':(570,.040),
            'ui_open':(730,.055),'ui_close':(420,.045),
            'card_flip':(1050,.035),'card_deal':(470,.055)}
    if key in clicks:
        hz,d=clicks[key]
        return note(hz,d,(1,.28,.08),.002,8), 'dry-tactile'
    return None, 'disabled-ambient-source'
