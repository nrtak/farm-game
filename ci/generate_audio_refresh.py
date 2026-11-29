"""Original warm village arrangements and soft non-tonal footsteps. No external samples."""
from pathlib import Path
from functools import lru_cache
import json, wave
import numpy as np
ROOT=Path(__file__).resolve().parents[1]/"assets/audio"
SR=22050
SPECS={
 "spring":(112,60,"reed",1.0), "summer":(120,62,"flute",1.08),
 "autumn":(104,65,"reed",.90), "winter":(96,62,"piano",.82),
 "interior":(108,60,"piano",.83), "night":(88,65,"guitar",.55),
 "rain":(102,62,"piano",.72), "falls":(100,67,"flute",.77)}
SCALE=[0,2,4,5,7,9,11]
ROOTS=[0,4,5,3,0,1,3,4]
MOTIFS=[
 [0,2,4,-9,3,2,1,0], [2,-9,1,0,2,4,3,-9],
 [2,4,5,4,2,-9,1,0], [4,-9,2,1,0,1,2,-9],
 [0,1,2,-9,4,2,1,0], [2,1,0,-9,1,2,4,2],
 [2,4,3,2,1,-9,0,1], [1,-9,2,1,0,-9,-1,-9]]
def pitch(degree,tonic):return tonic+12*(degree//7)+SCALE[degree%7]
def smooth_noise(n,seed,width):
 noise=np.random.default_rng(seed).normal(0,1,n)
 kernel=np.hanning(width);kernel/=kernel.sum()
 return np.convolve(noise,kernel,mode="same")
@lru_cache(maxsize=320)
def note(midi,duration,kind):
 t=np.arange(round(SR*duration))/SR;hz=440*2**((midi-69)/12)
 phase=2*np.pi*hz*t
 attack={"guitar":.006,"piano":.008,"bass":.015,"reed":.038,"flute":.045,"pad":.16}[kind]
 release=min(duration*.3,.22 if kind=="pad" else .09)
 env=np.minimum(t/attack,1)*np.clip((duration-t)/release,0,1)
 if kind=="guitar":
  y=sum(np.sin(phase*k+.05*k)*np.exp(-t*(1.25+.48*k))/(k**1.5) for k in range(1,9))
  y+=smooth_noise(len(t),midi*100+len(t),15)*np.exp(-t*85)*.07
 elif kind=="piano":
  y=sum(np.sin(phase*k)*np.exp(-t*(1.05+.32*k))/(k**1.9) for k in range(1,7))
 elif kind=="bass":y=(np.sin(phase)+.21*np.sin(phase*2)+.045*np.sin(phase*3))*np.exp(-t*1.7)
 elif kind=="pad":y=(np.sin(phase*.999)+np.sin(phase*1.001)+.16*np.sin(phase*3))*.46
 elif kind=="reed":
  vibrato=.18*np.sin(2*np.pi*4.7*t)*np.minimum(t/.25,1)
  y=(np.sin(phase+vibrato)+.12*np.sin(phase*2)+.15*np.sin(phase*3)+.025*np.sin(phase*5))*.82
 else:
  vibrato=.15*np.sin(2*np.pi*4.9*t)*np.minimum(t/.25,1)
  y=(np.sin(phase+vibrato)+.13*np.sin(phase*2)+.04*np.sin(phase*3))*.87
  y+=smooth_noise(len(t),midi*37+len(t),19)*.012
 return (y*env).astype(np.float32)
def write(name,mix):
 mix=np.clip(mix,-.98,.98);path=ROOT/(name+".wav")
 with wave.open(str(path),"wb") as f:
  f.setnchannels(1 if mix.ndim==1 else mix.shape[1]);f.setsampwidth(2);f.setframerate(SR)
  f.writeframes(np.rint(mix*32767).astype("<i2").tobytes())
 return {"file":path.name,"seconds":round(len(mix)/SR,3),"channels":1 if mix.ndim==1 else mix.shape[1],"peak":round(float(np.abs(mix).max()),5),"rms":round(float(np.sqrt(np.mean(mix**2))),5)}
def percussion(kind):
 n=round(SR*{"kick":.16,"brush":.13,"shaker":.075}[kind]);t=np.arange(n)/SR
 if kind=="kick":
  # Rounded hand-drum pulse, with no hard attack.
  phase=2*np.pi*(65*t+2.7*(1-np.exp(-t*35)))
  y=np.sin(phase)*np.exp(-t*25)*(1-np.exp(-t*350))*.65
 else:
  y=smooth_noise(n,1107 if kind=="brush" else 771,13 if kind=="brush" else 7)
  y*=np.sin(np.pi*t/(n/SR))**2*np.exp(-t*(19 if kind=="brush" else 35))
  y*=1.3 if kind=="brush" else .65
 return y.astype(np.float32)
def generate_music(names=None):
 ROOT.mkdir(parents=True,exist_ok=True);records=[]
 for name in names or SPECS:
  bpm,tonic,lead,energy=SPECS[name];beat=60/bpm;bars=48;length=round(bars*4*beat*SR)
  mix=np.zeros((length,2),np.float32)
  def place(sound,at,gain,pan=0):
   start=round(at*SR)%length;balance=np.sqrt(np.array([(1-pan)/2,(1+pan)/2]))*gain
   end=min(length,start+len(sound));count=end-start
   mix[start:end]+=sound[:count,None]*balance
   if count<len(sound):mix[:len(sound)-count]+=sound[count:,None]*balance
  for bar in range(bars):
   root=ROOTS[bar%8];section=bar//8;at=bar*4*beat
   # An alternating bass, moving strum and sustained harmony keep every phrase supported.
   for offset,degree in [(0,root),(1.5,root+4),(2,root),(3.5,root+6 if bar%2 else root+4)]:
    place(note(pitch(degree,tonic-24),beat*.95,"bass"),at+offset*beat,.125*energy,-.04)
    place(note(pitch(degree,tonic-12),beat*.72,"bass"),at+offset*beat,.025*energy,.03)
   for offset in [.0,1.5,2.5,3.5]:
    for i,degree in enumerate([root,root+2,root+4]):
     place(note(pitch(degree,tonic-12),beat*.9,"guitar"),at+(offset+i*.035)*beat,.051*energy*(.85 if offset==0 else 1),-.30)
   for degree in [root+2,root+4,root+6]:
    place(note(pitch(degree,tonic-12),beat*3.9,"pad"),at,.014*energy,.25)
   for offset in [0,2]:place(percussion("kick"),at+offset*beat,.10*energy)
   for offset in [1,3]:place(percussion("brush"),at+offset*beat,.13*energy,.12)
   for i in range(8):place(percussion("shaker"),at+i*.5*beat,.065*energy*(1.0 if i%2 else .65),-.17 if i%2 else .17)
   motif=MOTIFS[bar%8]
   if section==3:motif=MOTIFS[(bar+4)%8]
   melody_kind="guitar" if section==4 else lead
   for i,degree in enumerate(motif):
    if degree==-9:continue
    if section==0 and i in [1,5] and bar%2==0:continue
    # Phrase answers and occasional harmony change the arrangement over its 48 bars.
    d=root+degree
    if section in [2,3] and i in [2,6]:d+=2
    midi=pitch(d,tonic)
    duration=beat*(.9 if i==6 and motif[7]==-9 else .44)
    place(note(midi,duration,melody_kind),at+i*.5*beat,.125 if name not in ["night","falls"] else .105,.08)
    if section in [2,5] and i in [0,4]:place(note(pitch(d-2,tonic),duration,"flute" if lead=="piano" else "guitar"),at+i*.5*beat,.032,-.14)
   if bar%2 and section>0:
    for offset,d in [(2.75,root+4),(3.25,root+2)]:place(note(pitch(d,tonic),beat*.4,"piano"),at+offset*beat,.035,-.25)
  # Short diffuse room reflections; tails wrap into the next loop without a fade or click.
  dry=mix.copy()
  for delay,gain in [(.029,.065),(.047,.055),(.083,.035),(.139,.02)]:mix+=np.roll(dry[:,::-1],round(delay*SR),axis=0)*gain
  rms=float(np.sqrt(np.mean(mix**2)));peak=float(np.max(np.abs(mix)))
  mix*=min(.16/max(rms,.0001),.70/max(peak,.0001))
  # Raised-cosine boundary bridge removes the last sub-millisecond discontinuity.
  edge=32;bridge=(mix[0]+mix[-1])*.5
  ramp=np.linspace(0,1,edge)[:,None]
  mix[:edge]=bridge*(1-ramp)+mix[:edge]*ramp;mix[-edge:]=mix[-edge:]*(1-ramp)+bridge*ramp
  record=write("music-"+name,mix);record.update({"theme":name,"bpm":bpm,"bars":bars,"voices":["strummed strings","melody","moving bass","warm harmony","soft hand percussion"],"loop_delta":float(np.max(np.abs(mix[0]-mix[-1])))})
  records.append(record);print("Music:",name,record["seconds"],"seconds",flush=True);note.cache_clear()
 existing=json.loads((ROOT/"audio-refresh-manifest.json").read_text(encoding="utf-8"))["tracks"] if (ROOT/"audio-refresh-manifest.json").exists() else []
 all_records={r["theme"]:r for r in existing};all_records.update({r["theme"]:r for r in records})
 manifest={"author":"Original compositions for Tea Blossom Hills","source_audio_used":False,"sample_rate":SR,"channels":2,"tracks":list(all_records.values())}
 score=json.loads((ROOT/"score-manifest.json").read_text(encoding="utf-8"))
 revised={r["file"]:r for r in records}
 score["tracks"]=[revised.get(r["file"],r) for r in score["tracks"]]
 score["channels"]="per track";(ROOT/"score-manifest.json").write_text(json.dumps(score,indent=2),encoding="utf-8")
 (ROOT/"audio-refresh-manifest.json").write_text(json.dumps(manifest,indent=2),encoding="utf-8")
 old=json.loads((ROOT/"seasonal-score-manifest.json").read_text(encoding="utf-8"))
 updated={r["theme"]:r for r in records}
 for entry in old["tracks"]:
  key=entry.get("season")
  if key in updated:entry.update(updated[key])
 (ROOT/"seasonal-score-manifest.json").write_text(json.dumps(old,indent=2),encoding="utf-8")
 return records
def generate_footsteps():
 records=[]
 for surface,cut in [("grass",.52),("dirt",.64),("sand",.46),("wood",.73),("stone",.88)]:
  for variant in range(3):
   n=round(SR*(.14+variant*.006));t=np.arange(n)/SR
   noise=np.random.default_rng(411+variant*37+len(surface)*73).normal(0,1,n)
   frequencies=np.fft.rfftfreq(n,1/SR)
   # Broad, damped shoe contact; no pitched oscillator or ringing resonance.
   body=np.fft.irfft(np.fft.rfft(noise)/(1+(frequencies/(230+cut*230))**4),n)
   grit=np.fft.irfft(np.fft.rfft(noise)/(1+(frequencies/(650+cut*250))**6),n)
   envelope=(1-np.exp(-t*260))*np.exp(-t*35)*np.sin(np.pi*np.arange(n)/(n-1))**.6
   y=(body*.86+grit*.14)*envelope
   toe_delay=round(SR*.022);y+=np.r_[np.zeros(toe_delay),y[:-toe_delay]]*.22
   y*=.32/max(np.abs(y).max(),.0001);y[:45]*=np.linspace(0,1,45);y[-90:]*=np.linspace(1,0,90)
   records.append(write(f"sfx-step-{surface}-{variant+1}",y))
   if surface=="dirt" and variant==0:
    compatibility=write("sfx-step",y)
    score=json.loads((ROOT/"score-manifest.json").read_text(encoding="utf-8"))
    score["tracks"]=[compatibility if r["file"]=="sfx-step.wav" else r for r in score["tracks"]]
    (ROOT/"score-manifest.json").write_text(json.dumps(score,indent=2),encoding="utf-8")
 (ROOT/"footstep-manifest.json").write_text(json.dumps({"sample_rate":SR,"variants_per_surface":3,"surfaces":["grass","dirt","sand","wood","stone"],"tonal_oscillators":False,"tracks":records},indent=2),encoding="utf-8")
 print("Generated 15 soft footfall variants",flush=True)
 return records
if __name__=="__main__":
 generate_music();generate_footsteps()
