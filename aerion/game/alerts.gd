extends AudioStreamPlayer
const MESSAGES=[
 ["HIZ DÜŞÜYOR","Gazı artır, tırmanışı azalt"],
 ["TUTUNMA KAYBI","Burnu indir, kanatları düzle"],
 ["ARAZİ","Yatışı azalt ve yüksel"],
 ["İNİŞ TAKIMI","Takımı aç"],
 ["AŞIRI YÜK","Kumandayı gevşet"],
 ["YAKIT AZ","İniş için piste dön"],
 ["MOTOR DURDU","Süzül, iniş alanı seç"],
 ["DİK YATIŞ","Kanatları düzle"]]
var clips=[]
var id=-1
var hold=0.
var cool=0.
var played=-1
var surface_time=99.
func _ready():
 for i in 8:clips.append(load("res://voice/%d.ogg"%i))
 volume_db=-1.5
func reset():
 id=-1
 hold=0.
 cool=0.
 played=-1
 stop()
func tick(g,dt):
 var f=g.f
 cool-=dt
 hold-=dt
 var next=-1
 surface_time=99.
 if f.airborne:
  for j in [0.45,1.,1.8,2.8,4.]:
   var p=f.pos+f.vel*j
   var floor_y=maxf(-12,g.world.height(p.x,p.z))
   if p.y<floor_y+2.5:
    surface_time=j
    break
  var landing=f.gear>.9 and abs(f.roll)<.18 and f.vel.y> -3.8 and absf(f.pos.x)<16. and absf(f.pos.z)<770
  if f.stall or f.loss>.35:next=1
  elif surface_time<3. and not landing and (f.vel.y< -3.2 or f.agl>10):next=2
  elif f.gear<.85 and f.agl<46 and f.vel.y<-.75:next=3
  elif f.g>4.35+f.frame*.6 or f.g< -2.6:next=4
  elif absf(f.roll)>.87 and f.agl<64:next=7
  elif f.risk>.87 and f.agl>4:next=0
  elif f.frame>0 and (f.fuel<=0 or f.health<.12):next=6
  elif f.fuel<.12:next=5
 if next==0 and f.frame==0 and f.risk<.94:next=-1
 if next!=id and (next==1 or (next==2 and id!=1) or hold<=0 or not f.airborne):
  id=next
  hold=.67
  if id<0:stop()
 if g.muted and playing:stop()
 if id>=0 and not g.muted and ((id!=played and (not playing or id in [1,2])) or cool<=0):
  stream=clips[id]
  play()
  played=id
  cool=3.1 if id in [1,2] else 7.
