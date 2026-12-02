"""Original warm village arrangements and soft non-tonal footsteps. No external samples."""
from pathlib import Path
from functools import lru_cache
import json, wave
import numpy as np
ROOT=Path(__file__).resolve().parents[1]/"assets/audio"
SR=22050
SPECS={
 "town":(110,62,"nylon",1.0),
 "spring":(111,62,"mandolin",1.0), "summer":(119,67,"dulcimer",1.08),
 "autumn":(102,60,"nylon",.90), "winter":(94,65,"dulcimer",.82),
 "interior":(108,60,"piano",.83), "night":(88,65,"guitar",.55),
 "rain":(102,62,"piano",.72), "falls":(100,67,"nylon",.77)}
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
 attack={"guitar":.006,"piano":.008,"bass":.015,"pad":.16,"nylon":.005,"mandolin":.006,"dulcimer":.004,"upright":.009}[kind]
 release=min(duration*.3,.22 if kind=="pad" else .09)
 env=np.minimum(t/attack,1)*np.clip((duration-t)/release,0,1)
 if kind=="guitar":
  y=sum(np.sin(phase*k+.05*k)*np.exp(-t*(1.25+.48*k))/(k**1.5) for k in range(1,9))
  y+=smooth_noise(len(t),midi*100+len(t),15)*np.exp(-t*85)*.07
 elif kind=="nylon":
  # Pluck position shapes the attack; the upper partials decay ahead of the string.
  y=sum(np.cos(k*phase)*np.sin(k*np.pi*.22)*np.exp(-(1.1+k*.85)*t)/k**1.32
        for k in range(1,min(16,int(SR*.45/hz))+1))
  y+=.1*np.sin(phase*2)*np.exp(-t*12)
 elif kind=="mandolin":
  y=sum((np.sin(k*phase)+.85*np.sin(k*phase*.9972))*np.exp(-t*(2.6+.9*k))
        *np.sin(np.pi*.21*k)/k**1.15 for k in range(1,min(12,int(SR*.45/hz))+1))
 elif kind=="dulcimer":
  y=sum(np.sin(phase*ratio)*gain*np.exp(-t*decay)
        for ratio,gain,decay in [(1,.8,2.5),(2,.28,4),(3.01,.19,5),(4.05,.11,9)])
 elif kind=="upright":
  y=sum(np.sin(k*phase+.25*np.exp(-35*t))*np.exp(-t*(2+k*.7))/k**1.35 for k in range(1,7))
 elif kind=="piano":
  y=sum(np.sin(phase*k)*np.exp(-t*(1.05+.32*k))/(k**1.9) for k in range(1,7))
 elif kind=="bass":y=(np.sin(phase)+.21*np.sin(phase*2)+.045*np.sin(phase*3))*np.exp(-t*1.7)
 elif kind=="pad":y=(np.sin(phase*.999)+np.sin(phase*1.001)+.16*np.sin(phase*3))*.46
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
# Each phrase lists onset, length and scale degree. The gaps leave room for replies.
TOWN_VERSE = [
 [(0,.9,4),(1.5,.4,2),(2,1.25,5),(3.5,.38,4)],
 [(0,.95,2),(1,.35,0),(1.5,1.4,1)],
 [(.5,.4,1),(1,.9,3),(2,.75,5),(3,.75,7)],
 [(0,1.4,6),(1.5,.4,5),(2,1.3,4)],
 [(0,.85,2),(1.55,.38,4),(2,.8,7),(3,.75,6)],
 [(0,1.35,5),(1.6,.35,3),(2,.85,2)],
 [(.55,.38,1),(1,.82,3),(2,.45,2),(2.6,.9,1)],
 [(0,2.25,0)]]
TOWN_BRIDGE = [
 [(0,1.35,5),(1.55,.38,7),(2,1.35,8)],
 [(0,.85,7),(1,.45,4),(1.55,1.4,2)],
 [(.55,.38,3),(1,.85,5),(2,1.4,6)],
 [(0,1.4,4),(2,.8,2),(3,.75,4)],
 [(0,.85,5),(1,1.35,7),(2.55,.85,5)],
 [(0,.85,3),(1.55,.4,2),(2,1.5,1)],
 [(0,1.4,1),(1.55,.38,3),(2,1.5,5)],
 [(0,1.8,4),(2.55,.4,3),(3,.8,1)]]


@lru_cache(maxsize=3)
def town_percussion(kind):
 return percussion(kind)


def town_bar(place, bar, beat, tonic):
 section, measure = divmod(bar, 8)
 bridge = section in (2, 3)
 chords = (3, 0, 1, 4, 5, 3, 1, 4) if bridge else (0, 5, 3, 4, 0, 1, 4, 0)
 chord = chords[measure]
 def play(offset, duration, degree, voice, gain, pan=0):
  place(note(pitch(degree, tonic), duration * beat, voice), (bar * 4 + offset) * beat, gain, pan)

 for offset, degree in [(0, chord - 14), (2, chord - 10)]:
  play(offset, 1.08, degree, "upright", .18, -.04)
 if measure % 2:
  play(3.55, .4, chords[(measure + 1) % 8] - 15, "upright", .11)
 # Offbeat chords leave the downbeat to the lead. A soft sixth colors the cadences.
 for stroke in ([1, 3] if measure % 2 == 0 else [1, 2.58, 3]):
  for string, degree in enumerate((chord - 5, chord - 3, chord - 2 if measure in (0,4,7) else chord)):
   play(stroke + string * .023, .54, degree, "guitar", .061, -.30)
 phrase = (TOWN_BRIDGE if bridge else TOWN_VERSE)[measure]
 lead = "piano" if section in (2, 4) else SPECS["town"][2]
 for offset, duration, degree in phrase:
  play(offset, duration, degree, lead, .205, .08)
 if measure % 2 and section != 2:
  for offset, degree in [(3.08, chord + 2), (3.58, chord + 4)]:
   if offset >= phrase[-1][0] + phrase[-1][1]:
    play(offset, .36, degree, "piano", .074, -.19)
 if bridge or section == 5:
  for degree in (chord - 5, chord - 3):
   play(.5, 1.75, degree, "piano", .048, .30)
 for offset, kind, gain in [(0,"kick",.11),(1,"brush",.12),(2,"kick",.085),(3,"brush",.13)]:
  place(town_percussion(kind), (bar * 4 + offset) * beat, gain)
 for pulse in range(4):
  place(town_percussion("shaker"), (bar * 4 + pulse + .56) * beat, .065, .23)


# Farm tunes rock in triplets. Each season has its own eight-bar tune.
FARM_TUNES = {
 "spring": [(4,7,6,5),(2,4,2,0),(1,3,5,3),(4,2,1,None),(2,5,7,9),(8,5,3,None),(4,3,1,2),(0,None,2,4)],
 "summer": [(7,4,2,0),(2,4,6,7),(8,6,4,None),(5,4,2,1),(7,9,8,7),(5,3,1,3),(4,6,8,4),(7,None,4,6)],
 "autumn": [(2,1,0,2),(4,2,-1,None),(0,3,5,3),(2,1,-1,None),(5,7,6,4),(3,2,1,0),(1,3,2,-1),(0,None,1,2)],
 "winter": [(7,None,4,2),(5,3,2,None),(1,None,3,5),(4,1,-1,None),(2,4,7,6),(5,None,3,1),(4,2,1,-1),(0,None,None,4)]}


def farm_bar(place, name, bar, beat):
 _, tonic, lead, energy = SPECS[name]
 section, measure = divmod(bar, 8)
 chord = (0,5,1,4,5,3,4,0)[measure]
 def play(offset, duration, degree, instrument, gain, pan):
  place(note(pitch(degree, tonic), duration*beat, instrument),
        (bar*4+offset)*beat, gain*energy, pan)

 for offset, degree in ((0,chord-14),(2,chord-10)):
  play(offset,1.45,degree,"upright",.16,-.06)
 for step, degree in enumerate((chord-7,chord-3,chord-5,chord-7,chord-2,chord-3)):
  play(step*2/3,.61,degree,"guitar",.09,-.34)
 phrase = FARM_TUNES[name][measure]
 offsets = (0,2/3,2,10/3) if measure%2==0 else (0,4/3,2,8/3)
 for i, (offset, degree) in enumerate(zip(offsets,phrase)):
  if degree is None:
   continue
  next_beat = next((offsets[j] for j in range(i+1,4) if phrase[j] is not None),4)
  voice = "mandolin" if section==3 else lead
  play(offset,(next_beat-offset)*.89,degree,voice,.16,.09)
  if section in (2,5) and i==0:
   play(offset,1.1,degree-2,"piano" if lead=="dulcimer" else "dulcimer",.046,.28)
 if measure%2 and section!=3:
  play(3.35,.5,chord+4,"dulcimer",.055,.34)
 for offset in (0,2):
  place(town_percussion("kick"),(bar*4+offset)*beat,.083)
 for offset in (4/3,10/3):
  place(town_percussion("brush"),(bar*4+offset)*beat,.17,.20)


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
   if name=="town":
    town_bar(place,bar,beat,tonic)
    continue
   if name in FARM_TUNES:
    farm_bar(place,name,bar,beat)
    continue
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
    if section in [2,5] and i in [0,4]:place(note(pitch(d-2,tonic),duration,"dulcimer" if lead=="piano" else "guitar"),at+i*.5*beat,.032,-.14)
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
  if name in FARM_TUNES:
   melody=[pitch(degree,tonic) for phrase in FARM_TUNES[name] for degree in phrase if degree is not None]
   record.update(voices=[lead,"plucked guitar","upright bass","hammered strings","brushed percussion"],melody_midi_range=[min(melody),max(melody)])
  elif name=="town":
   record["voices"]=["nylon-string guitar","acoustic rhythm guitar","upright bass","piano","hand percussion"]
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
