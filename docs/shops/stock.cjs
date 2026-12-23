const {start,finish,group,face,box,turn,orb,drum,tube,arc,path,paint,softer,rgb,chrome,brass,cream,paper,walnut,random,jitter,add,sub,unit,mul,lerp,W,H,TAU,PI}=require('./shelf.cjs')
const {sin,cos,pow,abs,sqrt}=Math
const stock=module.exports=[]
const at=(n,fn)=>{for(let i=0;i<n;i++)fn(i)}
const jet=paint('222026',.17), milk=paint('fff2d3',.26), berry=paint('c7243a',.21)
const leaf=paint('396e37',.07,.18), jade=paint('116354',.32), bread=paint('e09239',.037,.16)
const bacon=paint('983130',.21,.17), pickle=paint('4f7737',.28,.12), swiss=paint('ffc84b',.11,.083)
const glass=paint('234e44',.66,.071),amber=paint('ca6016',.76,.1)
const wood=paint('7d4a32',.09,.08), maple=paint('cb9255',.12,.062),white=paint('fffdf2',.145)
function shelf(y=25,w=742,x=384,z=0,trim=brass,body=walnut){
 box(x,y,z,w,23,145,body)
 box(x,y+8,z+74,w+3,4,5,trim)
 box(x,y-9,z+74,w-2,2,5,trim)
 for(let i=0;i<5;i++)box(x,y+jitter(6),z+73.5,random()*w*.66,.7,.88,softer(body,.67))
}
function placard(x,y,z=74,c=jet){
 group([x,y,z],.01,.01+jitter(.04),-.18,()=>{
  box(0,0,0,58,33,4,brass)
  box(0,0,2,53,29,2,c)
  box(0,7,4,25,3,2,paper)
  for(let i of [-14,14])box(i,-4,4,14+jitter(3),3,2,'ffc666')
  box(0,-20,-1,3,12,3,brass)
 })
}
function vessel(x,y,z,r,h,ink,label=paper,lid=brass){
 turn(x,y,z,[[0,0],[0,.84*r],[.048*h,r],[.53*h,r],[.62*h,.91*r],[.68*h,.63*r],[.72*h,.37*r],[.91*h,.35*r],[.94*h,.42*r],[.98*h,.42*r],[h,0]],ink)
 drum(x,y+.30*h,z,r+1,h*.295,label)
 drum(x,y+.35*h,z,r+1.3,h*.036,lid)
 drum(x,y+.2*h,z,r+1.3,h*.017,lid)
 drum(x,y+.955*h,z,.45*r,.105*h,lid)
 drum(x,y+.75*h,z,.406*r,.068*h,label)
}
function can(x,y,z,r,h,body,band=brass,lid=chrome){
 drum(x,y+h*.5,z,r,h,body)
 for(let t of [.04,.96])drum(x,y+h*t,z,r+1,h*.048,lid)
 for(let t of [.14,.84])drum(x,y+h*t,z,r+.5,h*.043,band)
 orb(x,y+h*.54,z+r,.59*r,.217*h,1.5,band,9)
 orb(x,y+h*.54,z+r+1,.49*r,.183*h,1.5,paper,8)
 box(x,y+h*.55,z+r+3,.83*r,.057*h,1,body)
 box(x,y+h*.48,z+r+3,.51*r,.03*h,1,body)
}
function plate(x,y,z,r){
 turn(x,y,z,[[0,0],[1,r*.63],[9,r],[13,r],[14,r*.93],[8,r*.69],[8,0]],milk,.79)
 drum(x,y+12,z,r+1,2.35,brass,.8)
}
function wheel(x,y,z,r,h,c,band){
 drum(x,y+h*.5,z,r,h,c,.87,.092,40)
 drum(x,y+h*.43,z,r+.5,h*.42,band,.87)
 for(let q of [.24,.62])drum(x,y+h*q,z,r+1,1.7,brass,.87)
 for(let i=-1;i<=1;i++) {
  const a=.73*i
  group([x+r*sin(a),y+h*.44,z+.87*r*cos(a)],a,0,0,()=>{
   orb(0,0,2,12,h*.128,2,cream,8)
   box(0,.7,4,14,2.5,1,softer(c,.5))
  })
 }
}
function wedge(x,y,z,w,h,theta){
 group([x,y,z],theta,0,0,()=>{
 const r=w*.5,q=51
 face([[-r,0,0],[r,0,0],[r,h,0],[-r,h,0]],swiss)
 face([[r,0,0],[r+18,0,-q],[r+18,h,-q],[r,h,0]],'f69d29')
 face([[-r,h,0],[r,h,0],[r+18,h,-q]],'ffe691')
 box(0,3,1,w+1,6,3,'e88517')
 for(let k=0;k<7;k++){
  const a=Math.min(w/15,h/9)*(1.1+jitter(.31))
  const u=(-.38+.124*k)*w,v=(k%2?.33:.69)*h+jitter(3)
  const mouth=path(18,t=>[u+a*cos(t*TAU),v+a*sin(t*TAU),1.1])
  for(let j=0;j<18;j++){
   const k=(j+.5)/18
   face([[u,v,1.1],mouth[j],mouth[j+1]],softer('cf8122',1-.32*sin(TAU*k)))
  }
 }
 })
}
stock[0]=()=>{
 shelf()
 for(let x of [119,334,548])for(let j=0;j<2;j++)
  wheel(x,37+j*63,-12,91,62,[berry,'bc621d',jade][(j+x)%3],['f4ce74',jet,cream][(j+x)%3])
 wedge(122,164,24,152,78,-.18)
 wheel(337,164,-11,82,77,'efae4a','a32f37')
 wedge(338,242,9,122,62,.24)
 wedge(545,165,24,152,82,-.13)
 vessel(682,37,-34,34,243,glass)
 vessel(716,37,22,26,174,amber,cream,jet)
 for(let x of [108,345,539])placard(x,63,81)
}
function bun(x,y,z,r,loaf=false){
 const stretch=loaf?.44:.54
 orb(x,y,z,r,r*stretch,.67*r,bread,19)
 for(let i=0;i<36;i++){
  let u=jitter(.91),v=random()*.63+.2
  if(u*u+v*v>.91)continue
  group([x+r*u,y+r*v*stretch,z+r*.68*sqrt(1-u*u-v*v)],0,jitter(1.6),0,()=>orb(0,0,0,3.2,1.4,1,cream,5))
 }
}
function sandwich(x,y,z,r){
 drum(x,y+12,z,r*.98,24,bread,.68,.18)
 for(let k=0;k<5;k++) {
  let meat=k==1||k==2
  for(let i=-2;i<=2;i++)group([x+i*.32*r,y+25+k*8+jitter(2),z+r*.42-jitter(7)],.04,jitter(.21),0,()=>{
   orb(0,0,0,.38*r,k===4?7:6,r*.32,[leaf,bacon,'bc5650',swiss,leaf][k],9)
   if(meat)orb(0,2,r*.30,.32*r,1.4,2,'f2ac87',7)
  })
 }
 bun(x,y+69,z,r)
}
stock[7]=()=>{
 shelf()
 for(let x of [52,151,255,387,505,623,711]){
  const y=212+jitter(30)
  tube([[x,374,-42],[x,y+57,-41]],2.2,cream)
  orb(x,y,-41,29,79,29,x%2?bacon:'82302b')
  for(let j=-2;j<=2;j++)drum(x,y+j*21,-41,29.7-j*j*1,2,cream)
  for(let j of [-12,10])tube([[x+j*.6,y+64,-21],[x+j,y,-11],[x+j*.6,y-64,-21]],1.1,paper)
  drum(x,y+61,-41,19,5,brass)
 }
 for(let x of [123,379,634]){
  plate(x,42,12,116)
  sandwich(x,49,12,96)
  placard(x,62,98,berry)
 }
}

function apple(x,y,z,r,c,pear=false){
 orb(x,y,z,r,(pear?1.08:.89)*r,r,c,10)
 if(pear)orb(x+.1*r,y+r*.47,z,.78*r,.86*r,r*.72,c,8)
 const v=pear?1.22:.77
 tube([[x,y+r*v,z],[x+5,y+(v+.36)*r,z+1]],2,wood)
 group([x+6,y+(v+.29)*r,z+2],.03,.57,0,()=>orb(3,0,0,11,4,4,leaf,6))
}
function crate(x,y,z,b,d,h){
 for(let dy of [-.35,.0,.35])box(x,y+h*(dy+.5),z+d*.5,b,h*.29,5,softer(maple,1+jitter(.09)))
 box(x,y+h*.55,z-d*.49,b,h*1.1,7,wood)
 for(let s of [-1,1]){
  box(x+s*b*.47,y+h*.51,z,16,h*1.06,d+12,wood)
  for(let v of [.14,.48,.83])orb(x+s*b*.47,y+h*v,z+d*.5+7,3,3,1.4,chrome,6)
 }
}
stock[1]=()=>{
 shelf()
 for(let line=0;line<2;line++){
  let y=38+line*158
  if(line)shelf(y-12,738,384,-27)
  for(let i=0;i<3;i++){
   let x=137+247*i,z=-31*line
   crate(x,y,z,231,106,69)
   let dye=[['c82c16','f69b18','97be29'],['6a9d37','b62e1a','f2c843']][line][i]
   for(let row=0;row<2;row++)for(let j=0;j<4-row;j++){
    let r=26+jitter(2)
    apple(x+(j-1.5+row*.5)*54+jitter(2),y+77+row*40+jitter(5),z+16-row*29,r,paint(mul(rgb(dye),1+jitter(.18)),.29,.11),i===0&&line===1)
   }
   placard(x,y+33,z+66)
  }
 }
}
function burrito(x,y,z,angle,size=1){
 group([x,y,z],.25,angle,.28,()=>{
  const r=47*size,h=141*size
  turn(0,0,0,[[0,0],[6,r*.74],[h*.94,r],[h,r*.89],[h,r*.49]],paint("f0cb87",.08,.17))
  for(let i=0;i<4;i++)drum(0,h*(.76+.062*i),0,r*.96,2,softer(bread,.85))
  for(let j=0;j<20;j++){
   const a=TAU*j/20,t=r*.71*sqrt(random())
   orb(t*cos(a),h+jitter(6),t*sin(a),11,11,10,[leaf,bacon,pickle,cream,'aa270f'][j%5],7)
  }
  drum(0,h*.28,0,r*.928,h*.49,chrome)
  for(let i=0;i<9;i++)drum(0,h*(.072+i*.056),0,r*.95,3,softer(chrome,1+jitter(.2)))
  drum(0,h*.28,0,r*.968,h*.32,berry)
  orb(0,h*.28,r,24,20,2,swiss,8)
  tube([[-9,h*.29,r+3],[-3,h*.23,r+3],[11,h*.35,r+3]],4,cream)
 })
}
stock[2]=()=>{
 shelf()
 for(let x of [127,639]){
  can(x,37,-16,75,205,x<200?berry:jade,swiss)
  drum(x,244,-16,79,12,cream)
  tube([[x,248,-16],[x,306,-16],[x+35,345,-16]],7,berry)
  at(5,i=>drum(x,248+i*12,-16,7.3,5,white))
 }
 for(let i=0;i<3;i++)burrito(330+i*56,60,-67,.64-.68*i,1.58)
 crate(384,38,0,359,170,78)
 placard(384,82,99,jade)
}
stock[18]=()=>{
 shelf()
 for(let i=0;i<2;i++){
  let y=i*151+36
  if(i)shelf(y-12,725,384,-38,chrome)
  for(let k=0;k<4;k++){
   const x=155+k*148
   burrito(x,y+15,-51*i,.37-.24*k,.78)
  }
 }
 for(let x of [61,703]){
  vessel(x,37,29,34,204,x===61?berry:jade,cream,brass)
  vessel(x+23,37,58,22,142,amber,cream,berry)
 }
}
function cake(x,y,z,r,h,top){
 drum(x,y+h*.49,z,r,h,paint('633224',.05,.25))
 for(let k=1;k<=3;k++)drum(x,y+h*k/4,z,r+.6,6,cream)
 drum(x,y+h+.5,z,r+1,15,top)
 for(let i=0;i<22;i++){
  let t=i*TAU/22
  orb(x+r*.944*cos(t),y+h-6+jitter(4),z+r*.966*sin(t),7,13+jitter(6),8,top,8)
 }
 for(let i=0;i<11;i++){
  let t=i*TAU/11, u=x+r*.767*cos(t),v=z+r*.767*sin(t)
  orb(u,y+h+11,v,15,13,14,milk,9)
  orb(u,y+h+23,v,9,11,9,berry,7)
 }
}
function stand(x,y,z,w,h){
 drum(x,y+6,z,w*.57,11,brass)
 turn(x,y,z,[[8,w*.47],[17,w*.24],[h*.43,12],[h-19,13],[h-4,w*.54]],cream)
 drum(x,y+h,z,w,11,brass)
 drum(x,y+h+4,z,w*.98,10,cream)
}
stock[3]=()=>{
 shelf()
 for(let i=0;i<3;i++){
  const x=132+i*252,h=i===1?126:55
  stand(x,38,0,113,h)
  cake(x,47+h,0,95,98,i===1?milk:paint('56291d',.32))
  if(i===1)cake(x,156+h,0,53,48,paint('fa8b99',.22))
  placard(x,67,117,berry)
 }
}
function crescent(x,y,z,t){
 group([x,y,z],.09,t,.12,()=>{
  for(let i=-4;i<=4;i++){
   let r=31-abs(i)*4
   group([i*18,-3*i*i,i*i*1.3],0,-.29*i,0,()=>{
    orb(0,0,0,19,r,r*1.13,softer(bread,1.09-.038*abs(i)),11)
    for(let j=-1;j<=1;j++)orb(j*4,jitter(1),r*1.05,1.4,r*.49,1,softer(bread,1.14),6)
   })
  }
 })
}
stock[8]=()=>{
 shelf()
 for(let i=0;i<4;i++){
  let x=110+i*182
  for(let k=0;k<4;k++){
   group([x+(k-1.5)*27,211,-46],0,-.212*(k-1.5)+jitter(.13),0,()=>{
    orb(0,0,0,23,130+jitter(16),24,softer(bread,1+jitter(.19)),16)
    for(let j=-2;j<=2;j++)group([0,33*j,22-abs(j)*1.45],0,.53,0,()=>orb(0,0,0,16,5,3,'ffe2a2',10))
   })
  }
  crate(x,81,-27,175,75,116)
  plate(x,41,29,84)
  crescent(x,103,59,jitter(.079))
 }
}
stock[10]=()=>{
 shelf()
 for(let x of [138,389,637]){
  const h=x==389?124:47
  stand(x,38,0,114,h)
  for(let j=0;j<3;j++)for(let k=0;k<3-j;k++){
    const xx=x+(k-1+j*.5)*67,y=67+h+j*34
    for(let t of [-8,8])drum(xx,y+t,0,32,15.4,softer(bread,1+jitter(.21)))
    drum(xx,y,0,32.2,6,j%2?berry:'64311a')
    for(let i=0;i<4;i++)orb(xx+jitter(24),y+16,jitter(15),3,2,3,cream,5)
  }
  arc(x,h+57,4,106,127,2.7,chrome,0,PI)
  orb(x,h+188,4,11,9,10,brass,9)
  placard(x,68,86)
 }
}

const navy=paint("263855",.038,.12), denim=paint("395778",.047,.17), sky=paint("729cb5",.03,.13)
const rose=paint("d75e68",.109,.084), silk=paint("d5decc",.16,.074), tan=paint("a6754b",.086,.13)
const ivory=paint("f7e4b8",.045,.108),red=paint("ac2436",.11,.089),teal=paint("217277",.1,.13)
function torso(x,y,z,k,cloth,sport=false){
 group([x,y,z],-.28,0,0,()=>{
  const unit=t=>mul(t,k)
  const profile=[[0,0],[1,42],[12,51],[62,43],[111,61],[134,63],[153,23],[181,19],[184,0]]
  turn(0,0,0,profile.map(unit),cloth,.61)
  turn(0,0,0,[[110,0],[156,16],[188,16],[189,0]].map(unit),maple)
  drum(0,192*k,0,19*k,8*k,brass)
  orb(0,204*k,0,9*k,11*k,9*k,brass)
  drum(0,157*k,0,26*k,16*k,softer(cloth,.72))
  for(let s of [-1,1]){
   tube([[s*51,126,0],[s*62,120,0],[s*68,72,0],[s*70,11,6]].map(unit),[19,18,15,12].map(v=>k*v),cloth,16)
   drum(s*70*k,11*k,6*k,12*k,17*k,softer(cloth,.68))
   face([[s*22,146,43],[s*39,122,42],[0,77,44],[0,104,49]].map(unit),softer(cloth,1.4))
   face([[s*22,150,25],[s*26,123,41],[0,115,43]].map(unit),softer(cloth,.54))
   tube([[s*38,56,16],[s*24,28,32]].map(unit),k*2,softer(cloth,.65))
   if(sport)tube([[s*33,141,14],[s*53,134,11],[s*62,122,18],[s*67,70,15],[s*69,21,18]].map(unit),k*3,cream)
  }
  face([[-18,152,39],[18,152,39],[0,94,48]].map(unit),paper)
  tube([[0,5,32],[0,58,28],[0,100,43]].map(unit),1.6*k,sport?chrome:softer(cloth,.47))
  for(let i=0;i<4;i++)orb(k*4,(20+i*19)*k,(i>2?36:32)*k,3*k,3*k,3*k,brass,5)
 })
}
function pile(x,y,z,w,cuts){
 for(const [i,c] of cuts.entries()){
  const v=y+15+i*29
  group([x+jitter(w*.028),v,z],jitter(.135),0,0,()=>{
   box(0,0,0,w-28,28,90,c)
   for(let s of [-1,1])orb(s*(w*.5-14),0,1,16,14,46,c,10)
   tube([[-w*.48,1,44],[w*.48,1,44]],1.7,softer(c,.78))
   box(w*.21,-3,46,26,14,2,paper)
   box(w*.21,0,47.4,11,2.56,1,'8c6840')
  })
 }
}
function spool(x,y,z,c,r=27,h=66){
 for(let d of [5,h-5])drum(x,y+d,z,r+6,10,maple)
 drum(x,y+h*.5,z,r,h-12,c)
 for(let j=0;j<19;j++)drum(x,y+12+(h-24)*j/19,z,r+.65,1.9,softer(c,1+jitter(.29)),1,0,15)
 drum(x,y+h,z,r*.49,7,walnut)
}
stock[4]=()=>{
 shelf()
 for(let s of [-1,1]){
  for(let i=0;i<3;i++)for(let j=0;j<3-i;j++)
    spool(384+s*(180+j*64+i*31),37+i*75,-13,[red,teal,navy,rose,ivory][(i+j+(s+1)*2)%5])
 }
 torso(384,65,0,1.326,teal)
 drum(384,51,0,79,24,walnut)
 tube([[282,122,66],[292,87,78],[326,69,79],[402,69,79],[448,91,73],[457,113,74]],6,brass)
 for(let x of [154,614])placard(x,64)
}
function boot(x,y,z,c,high,tilt){
 group([x,y,z],tilt,0,0,()=>{
  orb(0,12,0,91,13,39,jet)
  box(-54,14,0,63,21,59,jet)
  orb(-7,35,0,82,29,37,c)
  orb(54,30,0,39,22,36,c)
  turn(-41,0,0,[[22,28],[61,34],[high-8,38],[high,34],[high,0]],c,.91)
  drum(-41,high-7,0,37,19,softer(c,.44),.92)
  drum(-41,high+2,0,28,2,jet,.9)
  for(let i=0;i<5;i++){
   tube([[-19,high-21-i*12,26],[-10,high-24-i*12,19],[-5,high-27-i*12,1]],2.6,brass)
   orb(-19,high-21-i*12,26,4,4,2,brass,7)
  }
  tube([[-86,20,7],[-54,21,31],[36,19,35],[76,18,24]],3.5,maple)
 })
}
stock[5]=()=>{
 shelf()
 torso(156,44,0,1.44,red,true)
 torso(378,44,-2,1.29,navy,true)
 boot(558,38,-11,tan,181,-.25)
 boot(641,41,39,'6f381e',159,-.21)
 placard(223,61)
}
stock[9]=()=>{
 shelf()
 const oak=paint('663520',.11,.073)
 for(let s of [-1,1]){
  drum(384+s*289,186,-110,18,299,oak)
  orb(384+s*289,337,-110,24,23,23,brass)
  box(384+s*274,83,96,35,100,35,oak)
 }
 box(384,211,-113,573,175,41,oak)
 box(384,212,-82,533,142,21,'aa713e')
 for(let n=0;n<13;n++)box(117+44.5*n,208,-63,16,118,17,walnut)
 box(384,90,0,590,55,205,oak)
 box(384,135,0,579,55,206,silk)
 for(let i of [-1,1]) {
  group([384+i*128,183,-58],-.15*i,.06*i,.2,()=>orb(0,0,0,137,55,58,ivory))
  orb(384+i*98,173,-22,79,56,32,teal)
  orb(384+i*98,179,11,8,8,8,brass)
 }
 box(384,145,66,586,58,95,denim)
 for(let j=0;j<21;j++)orb(104+28*j,149,97,18,36,32,softer(denim,.84+jitter(.08)),9)
 box(384,119,131,582,10,4,ivory)
 box(384,102,131,582,9,4,brass)
 box(384,85,122,596,25,15,oak)
}
function trainer(x,y,z,c,yaw,roll){
 group([x,y,z],yaw,roll,0,()=>{
  orb(3,12,0,123,13,44,jet)
  orb(1,21,0,123,17,46,cream)
  orb(-23,48,0,96,43,45,c)
  orb(-85,62,0,38,40,44,c)
  orb(68,36,0,55,23,46,c)
  orb(-57,87,0,46,19,32,softer(c,.55))
  orb(-63,93,0,36,15,16,jet)
  orb(-10,95,0,21,21,28,c)
  orb(-12,110,0,16,7,28,cream)
  for(let i=0;i<5;i++){
   const pos=[-7+13*i,84-7*i,31]
   tube([pos,add(pos,[10,8,-10]),add(pos,[14,10,-23])],3,cream)
   orb(...pos,4,4,4,brass,6)
  }
  tube([[-23,30,45],[-35,62,45],[-58,78,33]],5,cream)
  tube([[-6,32,45],[-19,65,45],[-40,76,43]],4,cream)
  tube([[-104,32,33],[-72,31,42],[8,31,46],[77,30,44],[105,32,33]],3,softer(cream,.87))
  for(let j=0;j<7;j++)box(43+j*8.2,21,43,4,8,3,c)
 })
}
stock[17]=()=>{
 shelf()
 for(let i=0;i<3;i++){
  const x=139+i*245,h=[77,168,38][i],c=[red,teal,navy][i]
  for(let k=0;k<Math.ceil(h/78);k++){
   const y=h/Math.ceil(h/78),b=37+k*y
   box(x,b+y*.5,0,209,y,120,softer(c,.9))
   box(x,b+y-6,0,217,12,127,softer(c,1.24))
   box(x-59,b+y*.42,62,61,17,2,paper)
   for(let j=0;j<7;j++)box(x-73+j*3.3,b+y*.42,64,1+j%2,10,2,jet)
  }
  trainer(x,38+h,0,c,-.336,.019)
 }
}
stock[19]=()=>{
 shelf()
 pile(192,38,0,255,[navy,sky,denim,jet,denim,sky,denim])
 pile(565,38,-21,263,[denim,navy,'465167',tan,navy])
 boot(563,190,6,walnut,123,-.34)
 placard(166,66,75)
}

function binder(x,y,z,h,c,tilt=0){
 group([x,y,z],0,tilt,0,()=>{
 box(0,h*.5,0,46,h,92,softer(c,.83))
 box(0,h*.52,47,44,h*.937,5,c)
 box(0,h*.71,51,30,h*.26,4,paper)
 for(let j=-1;j<=1;j++)box(0,h*.71+j*9,54,j===0?21:15,2.6,.5,jet)
 orb(0,h*.23,51,10,10,2,brass)
 orb(0,h*.23,53,7,7,1,jet)
 })
}
stock[6]=()=>{
 shelf()
 for(let i=0;i<5;i++)binder(76+i*49,37,-21,232+jitter(13),[jade,red,navy,navy,jet][i])
 binder(344,48,-17,209,tan,.204)
 drum(560,52,2,152,24,walnut,.36)
 drum(560,67,2,137,9,brass,.37)
 turn(560,72,0,[[0,48],[15,44],[27,21],[47,12],[216,8],[243,4]],brass)
 tube([[414,267,0],[557,288,0],[706,250,0]],7,brass)
 orb(557,288,0,17,17,17,brass)
 for(let [x,h] of [[431,150],[685,124]]){
  for(let s of [-1,1])tube([[x,278-(x>600?26:9),0],[x+s*68,h+8,0]],2,brass)
  turn(x,h,0,[[-13,8],[-11,36],[-1,65],[6,73],[10,73],[10,0]],brass,.52)
  if(x>600)for(let j=0;j<5;j++)drum(x+jitter(7),h+15+j*8,0,26,7.8,brass)
 }
}
function tire(x,y,z,r,alloy,tilt=.0){
 group([x,y,z],tilt,.0,PI*.5,()=>{
   drum(0,0,0,r,r*.51,paint('302e30',.15,.078),1,.136,56)
   for(let i=0;i<58;i++)group([0,0,0],i*TAU/58,0,0,()=>{
    box(0,0,r,9,r*.42,6,'242328')
   })
   for(let i=0;i<4;i++)drum(0,r*(.24+.037*i),0,r*(.91-i*.052),6,softer(jet,1+jitter(.13)),1,.023,44)
   drum(0,r*.34,0,r*.68,8,chrome,1,.047,44)
   drum(0,r*.38,0,r*.618,6,jet,1,.047,44)
   drum(0,r*.41,0,r*.511,5,softer(chrome,.41))
   for(let i=0;i<7;i++)group([0,0,0],i*TAU/7,0,0,()=>{
    box(3,r*.46,r*.38,r*.105,6,r*.514,alloy)
    box(9,r*.45,r*.38,4,3,r*.5,softer(alloy,.6))
   })
   drum(0,r*.47,0,r*.226,9,alloy)
   drum(0,r*.515,0,r*.135,10,jet)
   for(let i=0;i<5;i++)orb(r*.16*cos(i*TAU/5),r*.55,r*.16*sin(i*TAU/5),3,3,3,chrome,6)
 })
}
stock[20]=()=>{
 shelf(25,742,384,0,chrome,jet)
 tire(144,162,-6,122,chrome,-.48)
 tire(613,162,-8,122,chrome,.47)
 tire(385,193,13,150,brass,.062)
}
stock[11]=()=>{
 shelf(25,742,384,0,chrome,jet)
 for(let i=0;i<4;i++)can(87+i*72,37,0,33,132,i%2?berry:navy,swiss)
 for(let i=0;i<3;i++)can(123+i*72,169,0,33,132,i%2?navy:berry,swiss)
 tire(584,172,0,132,chrome,.23)
 vessel(388,37,0,53,234,jet,swiss,berry)
}
function trumpet(x,y,z,slope){
 group([x,y,z],-.245,slope,0,()=>{
  group([0,0,0],0,-PI/2,0,()=>{
   turn(0,0,0,[[-153,9],[35,9],[96,14],[126,24],[146,41],[162,76],[166,76],[167,72],[155,41],[133,23],[101,10]],brass,1,36)
   drum(0,111,0,11,5,jet)
  })
  tube([[-193,-24,6],[66,-24,6],[104,-33,6],[112,-52,6],[103,-71,6],[67,-79,6],[-152,-79,6],[-180,-64,6],[-184,-36,8],[-171,-5,2],[-151,0,0]],8,brass)
  for(let k of [-79,-39,1]){
   drum(k,-37,12,13,116,brass)
   drum(k,34,12,5,29,chrome)
   drum(k,53,12,13,9,cream)
   drum(k,15,12,16,9,chrome)
   drum(k,-91,12,15,12,chrome)
  }
  tube([[-191,-24,6],[-204,-24,6],[-226,-24,6]],[8,11,18],chrome)
 })
}
stock[12]=()=>{
 shelf()
 for(let x of [388,485]) {
  drum(x,48,-14,31,25,walnut)
  drum(x,111,-14,7,126,brass)
 }
 trumpet(433,204,-7,.22)
 for(let x of [76,169,676]){
  can(x,38,17,39,51,red,paper)
  for(let i=0;i<2;i++)group([x,66,12],0,i?.23:-.23,0,()=>{
   drum(0,102,0,4,193,maple)
   orb(0,202,0,8,13,8,ivory,7)
  })
 }
}
function die(x,y,z,s,c,angle,roll=0){
 group([x,y,z],angle,roll,.14,()=>{
  box(0,0,0,s,s,s,c)
  for(let j=-1;j<=1;j++){
   for(let a of [-1,1])orb(a*.267*s,j*.275*s,.504*s,.078*s,.078*s,2,cream,8)
   for(let a of [-1,1])orb(a*s*.504,j*.25*s,j*.25*s,2,.081*s,.081*s,cream,8)
  }
  orb(0,s*.51,0,.085*s,2,.085*s,cream,7)
 })
}
stock[13]=()=>{
 shelf()
 for(let j=-2;j<=2;j++)group([361,110+j*.5,51-j*19],.04,j*.295,0,()=>{
  box(0,96,0,136,239,5,paper)
  box(0,96,3,124,226,3,red)
  box(0,96,5,119,221,3,cream)
  for(let offset of [[0,98,1],[-43,179,.32],[43,14,.32]]){
   const [x,y,k]=offset
   group([x,y,9],0,0,0,()=>{
    for(let a of [-1,1])orb(k*a*14,13*k,0,k*19,k*19,2,red)
    face([[-32*k,8*k,0],[32*k,8*k,0],[0,-34*k,0]],red)
   })
  }
 })
 die(105,119,24,134,berry,.28)
 die(635,113,12,125,jade,-.32)
 die(637,228,3,89,navy,.27)
}
function stem(x,y,z,r,ink){
 drum(x,y+4,z,r*.82,7,chrome)
 turn(x,y,z,[[6,22],[12,6],[95,5],[109,14],[116,r*.81],[138,r],[193,.88*r],[194,.83*r],[149,r*.77]],ink)
 drum(x,y+194,z,r*.89,3,chrome)
}
stock[14]=()=>{
 shelf()
 for(let x of [111,384,651]){
  vessel(x,38,0,56,301,x===384?'30232e':glass,paper,x===384?red:brass)
 }
 for(let x of [238,518])stem(x,38,32,56,paint('912036',.61))
}
stock[16]=()=>{
 shelf()
 for(let i=0;i<5;i++){
  const x=105+139*i,h=[144,196,237,196,144][i]
  const dye=[amber,glass,paint('ba4964',.51),paint('697897',.74),paint('916522',.51)][i]
  group([x,39,0],-.19,0,0,()=>{
    box(0,h*.49,0,112,h*.92,88,dye)
    box(0,8,0,116,16,91,chrome)
    box(0,h*.55,45,78,h*.45,3,brass)
    box(0,h*.55,48,72,h*.405,3,paper)
    box(-49,h*.53,46,3,h*.77,1,softer(white,.68))
    for(let k of [.46,.51,.643])box(0,h*k,51,k<.6?39:26,4,2,jet)
    drum(0,h,0,23,33,brass)
    orb(0,h+38,0,34,24,33,chrome,8)
  })
 }
}

function glitter(x,y,z,r){
 drum(x,y+r+23,z,3,52,chrome)
 drum(x,y+r,z,17,17,brass)
 orb(x,y,z,r,r,r,jet,22)
 const n=22
 for(let j=0;j<n;j++){
  const t=PI*(j/n-.5)
  let m=Math.max(5,Math.round(2*n*cos(t+PI/n*.5)))
  const p=(a,b)=>{const u=t+b*PI/n,v=TAU*a/m+.02*j;return[x+(r+2)*cos(u)*cos(v),y+(r+2)*sin(u),z+(r+2)*cos(u)*sin(v)]}
  for(let i=0;i<m;i++){
   const c=paint(mul(rgb(['ecf9ff','93d5dd','d79dd4','e6b8a0'][Math.floor(random()*4)]),.95+jitter(.51)),.88)
   face([p(i,.05),p(i+.94,.05),p(i+.94,.95),p(i,.95)],c)
  }
 }
}
stock[15]=()=>{
 shelf()
 glitter(384,232,0,111)
 for(let s of [-1,1]){
  const x=384+s*239
  group([x,48,0],-.39*s,0,0,()=>{
   drum(0,4,0,79,9,brass)
   drum(0,58,0,49,102,walnut)
   drum(0,112,0,76,13,brass)
   drum(0,133,0,33,31,brass)
   turn(0,156,0,[[0,24],[25,37],[63,56],[111,64],[117,66],[121,62],[116,54],[31,18]],brass)
   for(let side of [-1,1])arc(side*54,69+156,0,27,45,6,brass)
   drum(0,265,0,69,6,brass)
   box(0,61,51,62,51,4,brass)
   box(0,61,54,45,7,2,walnut)
  })
 }
}
function soup(x,y,r,c){
 drum(x,y+7,0,r*.62,14,c)
 turn(x,y,0,[[9,.64*r],[25,.85*r],[59,r],[70,r*.99],[72,.89*r],[47,.88*r]],cream,.84)
 drum(x,y+67,0,r,5,c,.84)
 drum(x,y+70,0,r*.945,8,paint('97af3f',.32,.167),.81)
 for(let i=0;i<37;i++){
  let t=TAU*random(),d=r*.8*sqrt(random())
  orb(x+d*cos(t),y+73,d*sin(t)*.81,7.6,6,7,[leaf,ivory,bacon][i%3],6)
 }
 tube([[x+40,y+71,0],[x+81,y+139,-14],[x+87,y+148,-16]],[5,7,4],chrome)
}
stock[21]=()=>{
 shelf()
 for(let x of [132,384,638]){
  for(let j=-1;j<=1;j++)can(x+70*j,39,-74,32,183,j==0?berry:jade,ivory)
  plate(x,45,53,108)
  soup(x,56,99,jade)
  placard(x,65,131)
 }
}
function lamp(x,y){
 drum(x,y+7,0,54,11,walnut)
 drum(x,y+15,0,42,13,brass)
 drum(x,y+141,0,6,259,brass)
 orb(x,y+104,0,17,47,17,brass)
 orb(x,y+281,0,10,24,10,brass)
 turn(x,y,0,[[147,57],[162,84],[271,51],[277,49],[277,0]],ivory,.99,16)
 drum(x,y+161,0,86,9,brass)
 drum(x,y+271,0,52,8,brass)
}
stock[22]=()=>{
 shelf()
 for(let x of [112,656])lamp(x,38)
 for(let x of [248,520]){
  turn(x,32,36,[[0,9],[25,14],[58,16],[62,15]],walnut)
 }
 box(384,113,0,299,69,98,jade)
 box(384,163,-24,286,146,36,jade)
 for(let i=0;i<8;i++)orb(260+i*35,183,-15,29,75,28,softer(jade,.84+jitter(.09)),12)
 for(let x of [314,454])orb(x,139,17,82,27,69,softer(jade,1.17))
 for(let x of [228,540]) {
   box(x,130,0,42,116,92,jade)
   orb(x,196,0,27,23,70,jade)
   orb(x,198,68,16,16,4,brass,12)
   tube([[x,80,48],[x,178,48]],3,brass)
 }
 tube([[213,88,53],[554,88,53]],3,brass)
 orb(299,178,32,37,39,19,'bd7330')
 orb(477,178,32,37,39,19,'af5240')
}
stock[23]=()=>{
 shelf()
 for(let i=0;i<5;i++){
  const x=100+i*143,h=[186,218,264,218,186][i]
  const c=['70301b','dca755','aa3720','905f3a','a78a44'][i]
  turn(x,37,0,[[0,0],[0,53],[10,63],[h-34,63],[h-12,51],[h,47],[h,0]],softer(c,.64))
  for(let k=0;k<Math.floor((h-22)/16);k++)for(let j=0;j<7;j++){
   let a=(j-3)*.392+jitter(.067)
   group([x+61*sin(a),55+k*16+jitter(3),61*cos(a)],a,jitter(.85),0,()=>orb(0,0,0,12,8,7,paint(mul(rgb(c),1+jitter(.31)),.17,.13),7))
  }
  drum(x,37+h,0,55,21,brass)
  drum(x,34+h,0,56,2,chrome)
  orb(x,37+h*.56,71,43,38,4,cream)
  orb(x,37+h*.56,76,37,32,4,jade)
  for(let j of [-1,0,1])box(x,37+h*.56+j*9,82,j==0?44:24,4,1,cream)
 }
}
