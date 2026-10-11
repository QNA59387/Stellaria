"""Build distinct in-game laser WAVs from the provided reference MP3."""
from array import array
from pathlib import Path
import wave
import pyglet

ROOT=Path(__file__).resolve().parent
SOURCE=Path.home()/'Downloads'/'freesound_community-laser-gun-81720.mp3'

def decoded():
    source=pyglet.media.load(str(SOURCE),streaming=False)
    fmt=source.audio_format
    if fmt.sample_size!=16:raise RuntimeError('16-bit source required')
    values=array('h');values.frombytes(source._data)
    return values,fmt.sample_rate,fmt.channels

def render(values,rate,channels,path,seconds,echoes,lowpass=1.0):
    base=list(values[:int(seconds*rate)*channels])
    if lowpass<1:
        state=[0.]*channels
        for i,sample in enumerate(base):
            ch=i%channels;state[ch]+=lowpass*(sample-state[ch]);base[i]=int(state[ch])
    tail=max((delay for delay,_ in echoes),default=0)+.35
    out=[0.]*(len(base)+int(tail*rate)*channels)
    for i,sample in enumerate(base):out[i]+=sample
    for delay,gain in echoes:
        shift=int(delay*rate)*channels
        for i,sample in enumerate(base):out[i+shift]+=sample*gain
    peak=max(1,max(abs(v) for v in out));scale=min(1,26000/peak)
    pcm=array('h',(max(-32768,min(32767,round(v*scale))) for v in out))
    with wave.open(str(path),'wb') as wav:
        wav.setnchannels(channels);wav.setsampwidth(2);wav.setframerate(rate);wav.writeframes(pcm.tobytes())

samples,sample_rate,channel_count=decoded()
# Both sounds share the same body and low-pass treatment. The boss version only
# extends the echo tail; it is deliberately not louder or differently pitched.
shared_seconds=1.35
shared_lowpass=.30
render(samples,sample_rate,channel_count,ROOT/'laser-new.wav',shared_seconds,((.14,.18),(.29,.08)),shared_lowpass)
render(samples,sample_rate,channel_count,ROOT/'boss-laser.wav',shared_seconds,((.14,.18),(.29,.08),(.52,.055),(.78,.035)),shared_lowpass)
print('built laser-new.wav and boss-laser.wav')
