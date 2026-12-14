"""Creates code-native ingredient icons and original synthesized audio."""
from pathlib import Path
import math, wave, struct, shutil
R=Path(__file__).resolve().parents[1]
svg={
 'moonpetal':'<g fill="#b4a0d1" stroke="#6b477e" stroke-width="2"><ellipse cx="32" cy="21" rx="9" ry="15"/><ellipse cx="21" cy="31" rx="15" ry="9"/><ellipse cx="42" cy="31" rx="15" ry="9"/><ellipse cx="26" cy="41" rx="10" ry="13"/><ellipse cx="40" cy="41" rx="10" ry="13"/></g><circle cx="32" cy="32" r="7" fill="#f5d38b"/>',
 'sunstone':'<path d="M13 36 25 9 44 15 53 34 35 56Z" fill="#e8b65c" stroke="#8c623f" stroke-width="2"/><path d="m25 9 10 47 9-41-31 21 40-2" fill="none" stroke="#fff0b0" stroke-width="3"/>',
 'whisperleaf':'<path d="M10 44C10 10 34 8 55 12 57 42 30 56 10 44Z" fill="#95ad7d" stroke="#435b44" stroke-width="2"/><path d="M10 52 46 20M27 35 26 21M35 29 47 31" fill="none" stroke="#e3e5bb" stroke-width="3"/>',
 'silvermoss':'<path d="M12 52 18 22 28 11 34 37 42 16 53 49Z" fill="#aabfc0" stroke="#526a71" stroke-width="2"/><path d="M17 46 28 22M34 49 43 29" stroke="#e8f4e7" stroke-width="3"/>',
 'emberseed':'<path d="M32 7C27 23 9 27 14 43 18 62 50 61 52 40 53 25 37 23 32 7Z" fill="#c77d63" stroke="#6a3b44" stroke-width="2"/><path d="M32 28C22 43 22 48 33 51 45 47 39 36 32 28Z" fill="#ffdba1"/>',
 'tideglass':'<path d="M32 6C28 19 12 31 12 43 12 64 53 64 53 43 53 30 36 18 32 6Z" fill="#83b9ba" stroke="#3b6876" stroke-width="2"/><path d="M23 31C14 48 25 52 28 52" fill="none" stroke="#e2f0e7" stroke-width="4"/>'}
for name,shape in svg.items():
 (R/'assets'/f'{name}.svg').write_text('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">'+shape+'</svg>')
(R/'assets/icon.svg').write_text('<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128"><rect width="128" height="128" rx="28" fill="#302036"/><path d="M86 25a37 37 0 1 0 17 63A32 32 0 0 1 86 25Z" fill="#e6c28b"/><path d="m43 31 3 8 9 1-7 6 2 9-7-5-8 5 2-9-7-6 10-1Z" fill="#b5c4a3"/></svg>')
def wav(name,seconds,fn):
 rate=22050
 with wave.open(str(R/'assets/audio'/name),'wb') as f:
  f.setparams((1,2,rate,0,'NONE','not compressed'))
  raw=bytearray()
  for i in range(int(rate*seconds)):
   t=i/rate
   value=max(-1,min(1,fn(t)))
   raw.extend(struct.pack('<h',int(value*32767)))
  f.writeframes(raw)
def ambience(t):
 fade=min(1,t/1.2,(24-t)/1.2)
 chord=[146.832,220,293.665,349.228] if t<12 else [130.813,195.998,261.626,329.628]
 pad=sum(math.sin(2*math.pi*hz*t+0.2*math.sin(t*.5+j))*.045 for j,hz in enumerate(chord))
 beat=t%3
 notes=[587.33,440,349.23,523.25,523.25,392,329.63,440]
 bell=math.sin(2*math.pi*notes[min(7,int(t/3))]*beat)*math.exp(-beat*2.3)*.09
 return (pad+bell)*max(0,fade)
wav('lantern_rain.wav',24,ambience)
wav('click.wav',.09,lambda t:math.sin(2*math.pi*660*t)*math.exp(-t*60)*.18)
wav('brew.wav',1.25,lambda t:(math.sin(2*math.pi*(180*t+170*t*t))+.3*math.sin(2*math.pi*520*t))*math.sin(math.pi*t/1.25)*.12)
wav('resolve.wav',1.5,lambda t:sum(math.sin(2*math.pi*f*t) for f in [440,554.365,659.255])*math.exp(-t*2.8)*.1)
print('Created six ingredient icons, game icon and four original audio files.')
