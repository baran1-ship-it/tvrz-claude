# Generator hudby a zvuků pro Blyšť! (vše syntetizované, výstup OGG)
import numpy as np, subprocess, os, sys
SR=44100
OUT=sys.argv[1] if len(sys.argv)>1 else '.'
rng=np.random.default_rng(7)
def soft(x, cut=3200.0):
    from numpy.fft import rfft, irfft
    if x.ndim==1:
        F=rfft(x); fr=np.fft.rfftfreq(len(x),1/SR); F*=1/np.sqrt(1+(fr/cut)**4); return irfft(F,len(x))
    return np.stack([soft(x[:,i],cut) for i in range(x.shape[1])],1)
def save(name, x, q=5, cut=3200.0, gain=0.89):
    x=soft(np.asarray(x,dtype=np.float64),cut)
    m=np.max(np.abs(x))+1e-9; x=x/m*gain
    if x.ndim==1: x=x[:,None]
    pcm=(x*32767).astype(np.int16)
    raw='/tmp/_s.raw'; pcm.tofile(raw)
    subprocess.run(['ffmpeg','-y','-loglevel','error','-f','s16le','-ar',str(SR),'-ac',str(x.shape[1]),'-i',raw,'-c:a','libvorbis','-q:a',str(q),os.path.join(OUT,name+'.ogg')],check=True)
def t(d): return np.arange(int(SR*d))/SR
def nf(n): return 440*2**((n-69)/12)
NOTE={'C':0,'D':2,'E':4,'F':5,'G':7,'A':9,'B':11}
def midi(s):  # 'C5', 'F#4', 'Bb3'
    n=NOTE[s[0]]; i=1
    if s[i] in '#b': n+= 1 if s[i]=='#' else -1; i+=1
    return 12*(int(s[i:])+1)+n
def bell(f,d,dec=3.0,bright=1.0):
    tt=t(d); env=np.exp(-tt*dec)*(1-np.exp(-tt*90))
    y=np.sin(2*np.pi*f*tt)+0.22*bright*np.sin(2*np.pi*2*f*tt)*np.exp(-tt*3)+0.06*bright*np.sin(2*np.pi*3*f*tt)*np.exp(-tt*6)
    return y*env
def pluck(f,d,dec=4):
    tt=t(d); env=np.exp(-tt*dec)*(1-np.exp(-tt*120))
    ph=2*np.pi*f*tt; y=np.sin(ph)+0.18*np.sin(2*ph)+0.04*np.sin(3*ph)
    return y*env
def softbass(f,d):
    tt=t(d); env=np.exp(-tt*2.2)*(1-np.exp(-tt*80))
    return (np.sin(2*np.pi*f*tt)+0.25*np.sin(4*np.pi*f*tt))*env
def shaker(d,dec=40):
    tt=t(d); n=rng.standard_normal(len(tt)); n=np.diff(np.concatenate([[0],n]))  # high-pass
    return n*np.exp(-tt*dec)*0.5
def mix_at(buf,y,pos,g=1.0):
    i=int(pos*SR); j=min(len(buf),i+len(y)); buf[i:j]+=y[:j-i]*g
def reverb(x,mix=0.25):
    y=x.copy()
    for dl,g in [(0.0297,0.5),(0.0371,0.45),(0.0411,0.42),(0.0437,0.4),(0.11,0.3),(0.17,0.22)]:
        n=int(dl*SR); z=np.zeros_like(x)
        z[n:]=x[:-n]*g
        y+=z*mix*2
    return y
def stereo(x,w=0.012):
    n=int(w*SR); r=np.concatenate([np.zeros(n),x[:-n]])
    return np.stack([x*0.9+r*0.1,r*0.9+x*0.1],1)

# --- Tichá noc (menu) — hrací skříňka, 6/8, osminy ---
def ticha_noc():
    mel=[('G4',3),('A4',1),('G4',2),('E4',6),('G4',3),('A4',1),('G4',2),('E4',6),('D5',4),('D5',2),('B4',6),('C5',4),('C5',2),('G4',6),
         ('A4',4),('A4',2),('C5',3),('B4',1),('A4',2),('G4',3),('A4',1),('G4',2),('E4',6),('A4',4),('A4',2),('C5',3),('B4',1),('A4',2),('G4',3),('A4',1),('G4',2),('E4',6),
         ('D5',4),('D5',2),('F5',3),('D5',1),('B4',2),('C5',6),('E5',6),('C5',3),('G4',1),('E4',2),('G4',3),('F4',1),('D4',2),('C4',12)]
    chords=['C','C','G7','C','F','C','F','C','G7','C','CG','C']
    CH={'C':['C3','G3','C4','E4'],'G7':['G2','D3','F3','B3'],'F':['F2','C3','F3','A3'],'CG':['C3','G3','C4','E4']}
    e=60/70/2  # osmina (tempo 70 na čtvrťovou s tečkou ~)
    total=sum(d for _,d in mel)*e+3
    buf=np.zeros(int(total*SR))
    pos=0
    for n,d in mel:
        mix_at(buf,bell(nf(midi(n)),min(d*e+1.5,4),dec=2.0),pos,0.55); pos+=d*e
    for bar,c in enumerate(chords):
        p0=bar*12*e
        notes=CH['C'] if c!='CG' else CH['C']
        if c=='CG':
            for k,nn in enumerate(['C3','E3','G3']): mix_at(buf,pluck(nf(midi(nn)),1.4,3),p0+k*e*2,0.25)
            for k,nn in enumerate(['G2','B2','D3']): mix_at(buf,pluck(nf(midi(nn)),1.4,3),p0+6*e+k*e*2,0.25)
            continue
        notes=CH[c]
        mix_at(buf,softbass(nf(midi(notes[0])),2.5),p0,0.5)
        arp=[notes[1],notes[2],notes[3],notes[2],notes[1],notes[2]]
        for k,nn in enumerate(arp):
            mix_at(buf,pluck(nf(midi(nn)),1.2,3.5),p0+k*2*e,0.18)
            mix_at(buf,pluck(nf(midi(nn)),1.2,3.5),p0+6*e+k*2*e,0.15)
    loop_len=sum(d for _,d in mel)*e
    out=reverb(buf,0.3)
    # smyčka: přičíst dozvuk konce na začátek
    L=int(loop_len*SR); tail=out[L:]; res=out[:L].copy(); res[:len(tail)]+=tail
    return stereo(res)

# --- Rolničky (hra) — veselé, 4/4 ~150 bpm ---
def rolnicky():
    q=60/150
    ref=[('B4',1),('B4',1),('B4',2),('B4',1),('B4',1),('B4',2),('B4',1),('D5',1),('G4',1.5),('A4',0.5),('B4',4),
         ('C5',1),('C5',1),('C5',1.5),('C5',0.5),('C5',1),('B4',1),('B4',1),('B4',0.5),('B4',0.5),('B4',1),('A4',1),('A4',1),('B4',1),('A4',2),('D5',2),
         ('B4',1),('B4',1),('B4',2),('B4',1),('B4',1),('B4',2),('B4',1),('D5',1),('G4',1.5),('A4',0.5),('B4',4),
         ('C5',1),('C5',1),('C5',1.5),('C5',0.5),('C5',1),('B4',1),('B4',1),('B4',0.5),('B4',0.5),('D5',1),('D5',1),('C5',1),('A4',1),('G4',4)]
    chords=['G','G','G','G','C','G','A7','D7','G','G','G','G','C','G','D7','G']
    ROOT={'G':['G2','D3','B3','D4'],'C':['C3','G3','E4','G4'],'A7':['A2','E3','C#4','G4'],'D7':['D3','A3','F#4','C4']}
    bars=len(chords); total=bars*4*q*2+3
    buf=np.zeros(int(total*SR))
    for rep in range(2):
        off=rep*bars*4*q; pos=off
        for n,d in ref:
            m=midi(n)
            mix_at(buf,bell(nf(m),min(d*q+1.0,3),dec=3.2),pos,0.5)
            if rep==1: mix_at(buf,pluck(nf(midi(n)),d*q+0.5,5),pos,0.18)
            pos+=d*q
        for b,c in enumerate(chords):
            p0=off+b*4*q; nn=ROOT[c]
            for beat in range(4):
                bn=nn[0] if beat%2==0 else nn[1]
                mix_at(buf,softbass(nf(midi(bn)),q*1.2),p0+beat*q,0.45)
                mix_at(buf,pluck(nf(midi(nn[2])),0.35,9),p0+beat*q+q/2,0.12)
                mix_at(buf,pluck(nf(midi(nn[3])),0.35,9),p0+beat*q+q/2,0.10)
            for k in range(8):
                mix_at(buf,soft(shaker(0.12,45 if k%2 else 30),2500),p0+k*q/2,0.18 if k%2 else 0.28)
    L=int(bars*4*q*2*SR); out=reverb(buf,0.18); tail=out[L:]; res=out[:L].copy(); res[:len(tail)]+=tail
    return stereo(res)

# --- Finále (krátká slavnostní znělka) ---
def fanfara():
    q=60/132; seq=[('G4',.5),('C5',.5),('E5',.5),('G5',1.5),('E5',.5),('G5',2)]
    buf=np.zeros(int(6*SR)); p=0
    for n,d in seq:
        mix_at(buf,bell(nf(midi(n)),2.5,2.5),p,0.6); mix_at(buf,pluck(nf(midi(n)-12),1.5,3),p,0.3); p+=d*q
    for nn in ['C3','G3','C4','E4']: mix_at(buf,pluck(nf(midi(nn)),3,1.5),p-2*q,0.25)
    for k in range(10): mix_at(buf,shaker(0.15,35),k*q/2,0.3)
    return stereo(reverb(buf,0.3))

def sfx():
    S={}
    # swish (hadr)
    d=0.22; tt=t(d); n=rng.standard_normal(len(tt)); 
    from numpy.fft import rfft, irfft
    F=rfft(n); fr=np.fft.rfftfreq(len(n),1/SR); F*=np.exp(-((fr-1000)/700)**2); n=irfft(F,len(n))
    S['swish']=0.6*n*np.sin(np.pi*tt/d)**2
    S['ding']=bell(nf(midi('E5')),1.4,3.5,0.6)
    S['ding2']=bell(nf(midi('G5')),1.4,3.5,0.6)
    b=np.zeros(int(1.6*SR))
    for k,nn in enumerate(['C5','E5','G5','C6']): mix_at(b,bell(nf(midi(nn)),1.4,3.0,0.6),k*0.09,0.7)
    S['hotovo']=reverb(b,0.25)
    # pop (bubák)
    d=0.18; tt=t(d); f=500*np.exp(-tt*18)+180; S['pop']=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-tt*22)
    # pisk bubáka
    d=0.25; tt=t(d); f=700+180*np.sin(2*np.pi*7*tt); S['pisk']=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-tt*9)*0.6
    # klik
    d=0.05; tt=t(d); S['klik']=np.sin(2*np.pi*520*tt)*np.exp(-tt*60)*(1-np.exp(-tt*800))
    # vzum (vyhozené nádobí)
    d=0.45; tt=t(d); n=rng.standard_normal(len(tt)); F=rfft(n); fr=np.fft.rfftfreq(len(n),1/SR)
    F*=np.exp(-((fr-600)/400)**2); n=irfft(F,len(n)); S['vzum']=n*np.sin(np.pi*tt/d)**2
    # cink skla / talíře
    S['cink']=bell(1300,0.9,5,0.4)+0.3*bell(1950,0.9,7,0.2)
    # třpyt
    b=np.zeros(int(1.0*SR))
    for k in range(9): mix_at(b,bell(nf(midi('C6')+[0,4,7,12,7,4,9,12,16][k]),0.6,6,0.3),k*0.05,0.35)
    S['trpyt']=b
    # mňau
    d=0.75; tt=t(d); f0=520+260*np.sin(np.pi*np.clip(tt/0.5,0,1))**1.2-120*np.clip((tt-0.45)/0.3,0,1)
    ph=2*np.pi*np.cumsum(f0)/SR; y=sum((1/k)*np.sin(k*ph) for k in range(1,9))
    env=np.sin(np.pi*np.clip(tt/d,0,1))**0.6
    F=rfft(y*env); fr=np.fft.rfftfreq(len(y),1/SR); form=np.exp(-((fr-900)/450)**2)+0.7*np.exp(-((fr-2300)/700)**2)+0.15
    S['mnau']=irfft(F*form,len(y))
    # dvířka kalendáře (dřevěné ťuk)
    d=0.2; tt=t(d); S['dvirka']=(np.sin(2*np.pi*160*tt)+0.4*np.sin(2*np.pi*330*tt))*np.exp(-tt*25)*(1-np.exp(-tt*600))
    # tik (časovač)
    d=0.06; tt=t(d); S['tik']=np.sin(2*np.pi*900*tt)*np.exp(-tt*80)*(1-np.exp(-tt*900))
    # kombo stoupající
    S['kombo']=bell(nf(midi('C5')),0.9,4,0.5)+bell(nf(midi('G5')),0.9,4,0.5)*0.6
    return S

def ohen():
    d=12; buf=0.15*rng.standard_normal(int(d*SR))
    from numpy.fft import rfft, irfft
    F=rfft(buf); fr=np.fft.rfftfreq(len(buf),1/SR); F*=1/(1+(fr/300)**2); buf=irfft(F,len(buf))
    for k in range(140):
        p=rng.random()*(d-0.05); cl=rng.standard_normal(int(0.012*SR))*np.exp(-np.arange(int(0.012*SR))/SR*400)*rng.uniform(0.3,1)
        mix_at(buf,cl,p,0.8)
    fade=int(0.5*SR); buf[:fade]*=np.linspace(0,1,fade); buf[-fade:]*=np.linspace(1,0,fade)
    return buf

if __name__=='__main__':
    save('hudba_menu',ticha_noc(),4,2800.0,0.8); save('hudba_hra',rolnicky(),4,3000.0,0.8); save('fanfara',fanfara(),5,2800.0,0.7)
    for k,v in sfx().items(): save('sfx_'+k,v,4,2600.0,0.6)
    save('amb_ohen',ohen(),3)
    print('hotovo')
