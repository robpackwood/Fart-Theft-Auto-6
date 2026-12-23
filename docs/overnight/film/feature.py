"""Original trailer score and foley cues, in seconds from first picture."""
def score(m):
    # The first movement is a dry, stop-start caper. The second turns the
    # same notes into a heroic brass phrase over the swim, then hands off to the action montage.
    R,sec,music,fx,put,scene,hit,boom,swell,air=m.R,m.sec,m.music,m.fx,m.put,m.scene,m.hit,m.boom,m.swell,m.air
    signal,np,rng=m.signal,m.np,m.rng
    def beat(t,kind,level,pan=0):
        a=sec(.40)
        noise=rng.normal(size=len(a))
        if kind=='snare':
            snap=signal.sosfilt(signal.butter(2,1700,btype='highpass',fs=R,output='sos'),noise)
            x=(.71*snap+.47*np.sin(6.283*186*a))*np.exp(-a*17)+np.sin(1282*a)*np.exp(-a*44)
        elif kind=='kick':
            k=6.283*(51*a+1.2*(1-np.exp(-70*a)))
            x=(np.sin(k)+.4*np.sin(k*2))*np.exp(-a*10)+.21*noise*np.exp(-a*110)
        elif kind=='hat':
            x=signal.sosfilt(signal.butter(3,7000,fs=R,btype='highpass',output='sos'),noise)*np.exp(-a*47)
        else:
            x=np.sin(6.283*(106*a+.6*(1-np.exp(-40*a))))*np.exp(-a*11)+.14*noise*np.exp(-a*29)
        put(music,t,x,level,pan,.03,.002)
    def action(at,roots,step=.375,base=-27):
        for bar,key in enumerate(roots):
            t=at+step*bar*4
            for j in range(8):
                tt=t+j*step*.5
                beat(tt,'hat',base-15-2*(j%2),-.25 if j%3 else .24)
                if j in [0,3,4]:beat(tt,'kick',base-2)
                if j in [2,6]:beat(tt,'snare',base-5,.13)
                if j in [0,1,3,5,6]:
                    hit(tt,key+[0,12,0,7,0,12,10 if bar%2 else 7,0][j],.251,base-.5+(0 if j==0 else -3),.035)
            for j in [1,3]:
                for p in (12,19,27):
                    hit(t+j*step+.01,key+p,.27,base-12,.49 if j==1 else -.47)
    action(21.34,[38,38,34,36,38,33],.375,-26)
    boom(27.68,38,-25,1.41)
    air(27.44,.33,-26)
    air(29.42,.89,-31)
    for j,k in enumerate([38,45,50,53,45,57]):hit(30.43+j*.5,k,.38,-32,.25)
    # A dead stop at the podium, then a tiny wedding march.
    for i,pitch in enumerate([62,69,65,62,67,69,74,77,69]):
        hit(33.0+i*.139,pitch,.168,-35+i*.55,.17*(-1)**i)
    boom(34.44,38,-23,.74)
    for i,key in enumerate([50,62,54,66,57]):
        hit(35.58+i*.24,key,.17,-34,.24*(-1)**i)
    swell(37.61,[38,45,54,62,69],2.55,-32)
    for i,key in enumerate([69,74,74,74,69]):
        hit(37.61+i*.443,key,.42,-34,.15)
    for i,key in enumerate([69,67,66,57]):hit(43.56+i*.245,key,.34,-32,.15)
    action(44.6,[38,34,36],.366,-28)
    air(48.13,.88,-29)
    action(49.,[38,41,36,33],.4,-26)
    for i,key in enumerate([65,62,57]):hit(55.42+i*.18,key,.22,-33)
    hit(58.14,34,.63,-28)
    # The fair starts in double time. Clear the way for the outage.
    action(60.4,[38,38,36,33],.407,-28)
    boom(67.,33,-22,1.47)
    swell(67.,[33,40,49,55,58],1.73,-30)
    air(66.32,1.5,-30)
    # One breath above the water. Music cuts out on the seat.
    for i,(key,chord) in enumerate([(38,[38,45,53,64,69]),(34,[34,41,46,53,62]),(36,[36,43,52,60,67]),(41,[41,48,57,64,69])]):
        t=69+i*2.72
        swell(t,chord,2.84 if i<3 else 2.68,-29)
        for j,pitch in enumerate([12,19,24,31]):
            hit(t+j*.59,key+pitch,.83,-34,.32*(-1)**j)
    boom(69.,38,-22,2.1)
    air(79.22,.63,-30)
    air(81.05,.92,-26)
    boom(81.84,38,-20,2.1)
    swell(81.84,[38,45,50,53,64,69,74],3.24,-25)
    for j,key in enumerate([50,57,62,65,69,74,76,81]):hit(81.88+.36*j,key,.55,-32,(-1)**j*.31)
    # 150 BPM for the police exchange, then accelerate as the set blows.
    action(85.,[38,38,34,36,38,41,36],.40,-26)
    for t,key in [(85.,38),(88.68,34),(92.73,36),(94.27,38)]:boom(t,key,-24,1.)
    # Leave the question about the colour hanging for a beat.
    air(96.03,.67,-23)
    boom(96.68,38,-20,2.09)
    swell(96.68,[38,45,53,62,69],2.65,-27)
    for i in range(7):beat(96.72+i*.35,"tom",-29,.27*(-1)**i)
    for i,key in enumerate([57,62,65,69,74]):hit(99.56+.38*i,key,.33,-31)
    air(101.82,.61,-29)
    boom(102.48,38,-19,1.77)
    action(102.5,[38,34,36,41,38,33,38],1./3.,-26)
    for j,key in enumerate([38,34,36,41]):
        swell(102.49+2.32*j,[key,key+7,key+12,key+24,key+31],2.42,-31)
    for j in range(4):beat(111.17+j*.156,'tom',-31+.85*j,.23*(-1)**j)
    # A pocket of silence for the duckling. Title on the downbeat.
    air(114.05,.79,-25)
    boom(114.8,38,-20,2.59)
    swell(114.82,[38,45,50,53,64,69,74],3.10,-26)
    for i,key in enumerate([50,57,62,65,69,74]):hit(114.8+i*.34,key,.58,-31,.22*(-1)**i)
    hit(117.18,38,1.42,-27)
    hit(117.18,45,1.41,-28)

def sound(m):
    scene,sample,speak=m.scene,m.sample,m.speaking
    def bank(t,kind,key,level=-24,pan=0,duration=None):
        table,file={'gas':('raspberry_bank','raspberries'),'car':('motor_cuts','motors'),'impact':('traffic_cuts','heavy-traffic')}[kind]
        data=(m.ROOT/'scripts'/(table+'.gd')).read_text()
        item=m.re.search('"'+key+r'":\s*Vector2i\((\d+),\s*(-?\d+)\)',data)
        length=abs(int(item[2]))/44100.
        scene(t,file+'.wav',int(item[1])/44100,min(length,duration or length),level,pan,tail=.055,attack=.003)
    def fart(t,key,level=-22):bank(t,'gas',key,level)
    for at,key in [
        (21.45,'choose'),(23.24,'ride'),(25.06,'premium'),(30.24,'work'),(32.89,'bugs'),
        (37.74,'vicar'),(41.94,'maybe'),(44.6,'cake'),(46.95,'tiers'),
        (49.02,'clean'),(51.82,'chili'),(55.87,'silent'),(58.69,'bread'),(61.81,'fight'),
        (66.94,'blackout'),(69.19,'call'),(83.16,'stand'),
        (85.07,'foot'),(87.27,'flying'),(88.83,'windows'),(92.51,'vehicle'),
        (94.44,'tank'),(95.63,'color'),(97.16,'losing'),(99.41,'gas'),
        (104.98,'taste'),(109.51,'feeling'),(114.95,'six'),(117.30,'cut')]:
        speak(at,key)
    speak(73.31,'bottle','Dot • You’ve got two dolphins behind you.\nThey think you’re proposing.',-18.1)
    speak(77.08,'bottle2','Dot • One’s gone to get her mother.',-18.1)
    scene(21.5,'leads02',13.38,1.5,-26)
    scene(23.,'race02',.054,3.11,-28)
    scene(26.14,'race02',3.384,.88,-26)
    scene(27.,'run02',3.23,1.76,-26)
    scene(28.76,'run02',6.56,1.54,-26)
    bank(30.31,'car','town',-36,duration=2.68)
    fart(31.76,'lovebird',-28)
    # Keep mission voices out of the live footage here.
    scene(33.28,'queen02',4.58,1.02,-35)
    fart(34.405,'rocket',-21)
    sample(34.64,'spring',-29,.21,1.22)
    sample(35.64,'latch',-26)
    fart(35.88,'pip',-21)
    sample(36.25,'cuckoo',-21)
    bank(37.6,'car','town',-36,duration=6.69)
    fart(40.735,'sousaphone',-19)
    sample(41.1,'notes',-29,-.23)
    bank(44.59,'car','sedan_intake',-27,(-.52,.36))
    bank(46.36,'impact','fold0',-25,.24,.89)
    sample(46.68,'spring',-25,.25)
    bank(47.38,'car','sedan_idle',-35,duration=1.51)
    m.air(48.44,.57,-29)
    for at,key in [(49.85,'pip'),(51.41,'rocket'),(52.41,'hiccups'),(54.46,'counter')]:
        fart(at,key,-24)
        m.air(at,.46,-31,fall=True)
    sample(55.45,'ticket',-27)
    scene(56.14,'kitchen-simmer.wav',.2,1.73,-37)
    fart(57.99,'molar',-20)
    # Use separate Foley so the fair has only one audible announcer.
    bank(60.43,'car','town',-32,duration=6.46)
    fart(61.13,'pop',-22)
    for i,t in enumerate([61.49,61.75,62.69,63.22,64.05,66.46]):
        scene(t,'street-impacts.wav',1.2*(24+i%6),.46,-26,.33*(-1)**i,.063,.002)
    fart(62.98,'low_c',-23)
    sample(65.46,'duckcall',-24)
    m.air(66.31,.27,-26)
    sample(67.13,'brownout',-25)
    sample(68.43,'breaker',-23)
    scene(69.02,'breakers.wav',.0,4.09,-29)
    sample(71.88,'bubbles',-25)
    sample(72.71,'whitecap',-24)
    scene(72.86,'breakers.wav',.23,6.94,-32)
    for i,t in enumerate([74.02,75.63,77.31,78.78]):
        sample(t,'whistle'+str(i%2),-27,(-1)**i*.36)
        sample(t+.45,'whitecap',-29,(-1)**i*.27)
    sample(79.89,'engage',-27)
    fart(80.36,'clutch',-19)
    sample(80.55,'spin',-24)
    sample(81.24,'breaker',-21)
    sample(81.88,'grid_chime2',-24)
    # Same two-harmonic wail as the patrol light bar. Cross the stereo field.
    for t,length in [(85.,1.42),(88.66,2.78),(105.51,1.6),(109.16,.91)]:
        a=m.sec(length)/1.4
        phase=2*m.np.pi*(980*a-58*m.np.sin(2*m.np.pi*a))
        m.put(m.fx,t,m.np.sin(phase)+.19*m.np.sin(2*phase),-34,(-.64,.72),.23,.06)
    scene(85.87,'leads02',18.33,1.55,-29)
    fart(87.46,'counter',-24)
    bank(88.59,'car','sedan_block',-27,(-.27,.57))
    bank(90.79,'car','scrub',-30)
    fart(91.37,'apology',-22)
    bank(92.76,'impact','fold1',-26,.35,1.24)
    bank(94.23,'car','wagon_block',-26,(-.38,.48))
    sample(94.32,'tin',-27)
    m.air(96.55,.36,-23,fall=True)
    fart(96.80,'rocket',-20)
    bank(98.51,'impact','landing',-24,.23,.91)
    fart(99.04,'flat',-24)
    scene(99.65,'shoe-contacts.wav',.0,1.38,-35)
    fart(102.43,'pop',-19)
    bank(102.58,'impact','whoomph',-22)
    bank(102.96,'impact','shower0',-31,.38)
    bank(103.4,'impact','furnace',-35,0,2.13)
    bank(105.54,'car','sedan_intake',-28,(.51,-.48))
    bank(106.68,'impact','fold2',-26,-.25,1.02)
    fart(107.63,'answer',-23)
    scene(108.66,'street-impacts.wav',30,.38,-26)
    bank(109.22,'car','sedan_block',-29)
    bank(110.61,'impact','whoomph',-25,0,1.08)
    sample(111.87,'duckcall',-23)
    sample(112.74,'duckhop',-25)
    sample(113.13,'duckwind',-22)
    fart(113.42,'hiccups',-21)
    scene(114.82,'rain02',30.1,4.98,-37)
    fart(118.82,'apology',-19)
    fart(119.49,'last_bean',-21)
    m.sub.extend([(13.58,14.64,'[A resounding fart]'),(16.36,17.55,'[The pickle gestures for silence]'),
                  (34.405,35.537,'[A fart scatters the bugs]'),(35.84,37.42,'[Tiny fart. Cuckoo!]'),
                  (40.72,41.87,'[A very loud objection]'),(46.34,46.93,'[Crash!]'),
                  (57.86,58.64,'[Fart]'),(71.92,73.19,'[Bubbling underwater]'),
                  (80.29,81.62,'[A thunderous fart]'),(81.8,83.05,'[Power surges]'),
                  (91.4,92.43,'[Muffled fart]'),(102.51,104.49,'[Pop! Then an explosion]'),
                  (111.84,113.98,'[Quacking. A duckling lets one rip.]'),
                  (118.81,119.87,'[A long fart and a little squeak]')])
