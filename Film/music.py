"""After the ping • 120 BPM, 58 bars built from 20 written ones. Synthesised electric piano, marimba and toy percussion."""
import sys,numpy as np
from pathlib import Path
from scipy.io import wavfile
from scipy.signal import butter,sosfilt,resample_poly
T=Path(sys.argv[1])
sr=48000
out=np.zeros((116*sr,2))
rng=np.random.default_rng(719)
def add(at,wav,pan=0):
    p=int(sr*at)
    n=min(len(wav),len(out)-p)
    if n>0:out[p:p+n]+=wav[:n,None]*np.array([(1-pan)**.5,(1+pan)**.5])
def time(d):return np.arange(int(d*sr))/sr
def tone(at,n,d,v=.12,kind=0,pan=0):
    t=time(d)
    p=2*np.pi*440*2**((n-69)/12)*t
    if kind==0:
        w=np.sin(p+.63*np.exp(-9*t)*np.sin(2*p))+.22*np.sin(p*2.003)+.095*np.sin(p*3.002)
        env=(1-np.exp(-160*t))*np.exp(-2.55*t)
    if kind==1:
        w=np.sin(p+.46*np.sin(p)*np.exp(-7*t))+.27*np.sin(2*p)+.085*np.sin(3*p)
        env=(1-np.exp(-110*t))*np.exp(-3.6*t)
    if kind==2:
        w=np.sin(p)+.4*np.sin(2.004*p)*np.exp(-7*t)+.22*np.sin(4.01*p)*np.exp(-20*t)
        env=(1-np.exp(-410*t))*np.exp(-5.1*t)
    if kind==3:
        w=np.sin(p)+.25*np.sin(2.002*p)+.16*np.sin(3.99*p)
        env=(1-np.exp(-250*t))*np.exp(-2.5*t)
    add(at,v*w*env*np.clip((d-t)/.07,0,1),pan)
def noise(at,d,vol,cut=6000,pan=0,rise=False):
    t=time(d)
    a=sosfilt(butter(2,cut,fs=sr,btype='highpass',output='sos'),rng.normal(size=len(t)))
    add(at,a*vol*(np.sin(np.pi*t/d)**3 if rise else np.exp(-6*t/d)),pan)
def kick(at,v):
    t=time(.32)
    add(at,v*np.sin(2*np.pi*(51*t+2.15*(1-np.exp(-43*t))))*np.exp(-16*t))
def click(at,v=.1):
    t=time(.052)
    add(at,np.sin(2*np.pi*t*(1000-600*t))*np.exp(-95*t)*v)
    noise(at,.045,.05,2500)
chords=[(38,[54,57,61,64]),(35,[54,57,62,66]),(31,[55,59,62,66]),(33,[52,57,59,62]),(38,[54,57,61,64]),(35,[54,57,62,66]),(31,[55,59,62,66]),(33,[52,57,59,61]),(35,[54,57,62,66]),(30,[54,57,61,64]),(31,[55,59,62,66]),(33,[52,57,61,64]),(38,[54,57,61,64]),(31,[55,59,62,66]),(30,[54,57,61,64]),(35,[54,57,62,66]),(28,[55,59,62,66]),(33,[52,57,59,64]),(31,[55,59,62,66]),(38,[54,57,61,64,69])]
motifs=[[78,81,None,76,74],[74,78,81,None,78],[83,81,78,74,76],[None,76,73,69,71],[78,81,85,83,81],[None,74,78,76,74],[71,74,78,None,81],[76,None,81,85,83],[86,81,78,74,78],[81,None,78,76,73],[None,None,71,74,78],[None,73,76,None,81],[86,85,81,78,76],[74,71,78,None,74],[73,69,76,78,81],[74,78,None,81,78],[76,79,83,None,81],[76,None,73,69,71],[74,78,83,81,78],[74,None,None,None,None]]
# Bars 1-17 as written, a second pass through the bright ones, then the original ending.
order=[*range(18),*range(2,17),8,9,12,14,15,16,*range(2,18),17,18,19]
assert len(order)*2==len(out)/sr
for place,k in enumerate(order):
    bass,chord=chords[k]
    bar=place*2
    for q in ([0] if k==19 else [0,.78,1.5]):
        for j,m in enumerate(chord):tone(bar+q+j*.012,m,1.8 if k==19 else .63,.072 if q==0 else .047,0,(j-2)*.16)
    tone(bar,bass,1.55,.2,1)
    if k!=19:tone(bar+1.03,bass+12,.45,.12,1)
    for j,(q,m) in enumerate(zip([0,.28,.75,1.04,1.52],motifs[k])):
        if m:
            v=.135 if k not in [10,11,13,15,16] else .079
            tone(bar+q,m,.84,v,2,.12)
            tone(bar+q+.375,m,.52,v*.21,2,-.46)
    if k in [0,1,10,13,19]:continue
    for q in [0,1,1.78] if k%2==0 else [0,.78,1.28]:kick(bar+q,.19)
    for q in [.5,1.5]:
        noise(bar+q,.19,.08,1650,-.18)
        tone(bar+q,64,.088,.071,2)
    for j in range(8):noise(bar+j*.25+.024*(j%2),.091,.026 if j%2 else .01,8400,.28)
# Short stereo reflections
for delay,gain in [(.128,.07),(.254,.055),(.377,.046)]:
    i=int(sr*delay);out[i:]+=out[:-i,::-1]*gain
for t in [4,10,15,27,36,42,48,54,61,68,74,80,88,98,106,112]:noise(t-.21,.42,.024,1250,0,True)
for t in [4.1,4.2,4.3,4.4,4.5,4.6,4.7,10.84,12.62,13.19,13.58,15.5,16.29,20.68,22.55,36.5,36.8,37.1,59.2,69.95,70.3,70.65,71,92.5]:click(t)
for i in range(33):
    click(16.62+i*.07+rng.random()*.03,.022)
for i in range(10):click(74.45+i*.13+rng.random()*.03,.04)
for i in range(5):click(74.6+i*1.05,.05)
for i in range(9):tone(43.2+i*.31,[88,93,90,95][i%4],.3,.05,2,.4)
for t,n in [(19.2,76),(19.37,81),(23.93,81),(24.11,86),(24.96,85),(25.14,90),(29.6,81),(29.77,86),(32.9,81),(33.05,86),(33.2,93),(38.6,78),(38.8,81),(39,86),(50.55,83),(50.72,88),(53,86),(53.12,93),(59.2,90),(59.32,97),(64.9,81),(65.07,86),(65.24,93),(71,81),(71.17,88),(76.5,81),(76.67,86),(80.6,83),(80.77,88),(108.3,88),(108.45,93)]:
    tone(t,n,1.07,.165,3)
for t,n,p in [(1.16,1,.2),(13.66,0,.25),(33.5,1,.3),(43.6,2,-.3),(48.4,0,-.25),(59,1,.3),(62.9,0,.3),(74.7,2,.3),(102.4,2,-.2),(113.4,0,.06)]:
    rate,arr=wavfile.read(f'M-01.app/Contents/Resources/hum{n}.wav')
    add(t,resample_poly(arr.astype(float)/32768,sr,rate)*.88,p)
# Her two lines, with the band stepping back.
for i,t in enumerate([89,93]):
    rate,arr=wavfile.read(T/f'voice{i}.wav')
    a=resample_poly(arr.astype(float)/32768,sr,rate)
    a*=.13/(a**2).mean()**.5
    p=int(t*sr);n=len(a);k=int(.25*sr)
    dip=np.ones(n+2*k);dip[:k]=np.linspace(1,.3,k);dip[k:-k]=.3;dip[-k:]=np.linspace(.3,1,k)
    out[p-k:p+n+k]*=dip[:,None]
    out[p:p+n]+=a[:,None]
out[-int(sr*1.1):]*=np.linspace(1,0,int(sr*1.1))[:,None]**1.55
wavfile.write(T/'music.wav',sr,(np.tanh(out*1.6)*30000).astype('int16'))
