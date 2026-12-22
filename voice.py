"""Render three quiet, voiced robot murmurs for the app bundle."""
import math, wave, struct
from pathlib import Path
rate = 24000
for i,phrase in enumerate([
    [(220,310,.19),(285,182,.34)],
    [(254,210,.15),(213,250,.12),(260,322,.23)],
    [(196,243,.31),(210,168,.28)]
]):
    samples = []
    for start,end,duration in phrase:
        phase = 0
        for j in range(round(duration*rate)):
            t = j/rate
            u = t/duration
            phase += math.tau*(start+(end-start)*u+5*math.sin(37*t))/rate
            envelope = math.sin(math.pi*u)**.72
            signal = math.sin(phase)+.38*math.sin(phase*2)+.15*math.sin(phase*3)
            samples.append(round(10600*envelope*signal))
        samples.extend([0]*850)
    with wave.open(str(Path("M-01.app/Contents/Resources")/f"hum{i}.wav"),"wb") as out:
        out.setparams((1,2,rate,0,"NONE",""))
        out.writeframes(struct.pack("<%dh"%len(samples),*samples))
