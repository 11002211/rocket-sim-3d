extends Control
var game
var buttons=[]
var held={}
var pointers={}
var font=ThemeDB.fallback_font
var bold=FontVariation.new()
var w=1200.
var h=800.
var ink=Color('0b202d')
var panel=Color('0d202ded')
var white=Color('f6f5eb')
var grey=Color('b7cace')
var gold=Color('ffb43e')
var mint=Color('7de1c1')
var badges_open=false
var page=0
var fleet_page=0
var garage_page=0
var audio_page=false
var styles={}
const WEATHER=["Şafak","Gündüz","Gün batımı","Gece","Fırtına"]
const SKY_COLORS=[Color("ffa8aa"),Color("91dbff"),Color("ffc181"),Color("adbaff"),Color("c9b2ff")]
func _ready():
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 bold.base_font=font
 bold.variation_embolden=.65
 mouse_filter=MOUSE_FILTER_IGNORE
func box(x,y,width,height,c,r=12):
 var key=(c.to_rgba32()<<6)+int(r)
 if not styles.has(key):
  var style=StyleBoxFlat.new()
  style.bg_color=c
  style.set_corner_radius_all(r)
  if r>=8:
   style.set_border_width_all(1)
   style.border_color=Color("ffe2a9ac") if c==gold else Color("9bd5ee35")
  styles[key]=style
 draw_style_box(styles[key],Rect2(x,y,width,height))
func label(x,y,t,sz=18,c=white,heavy=false,align=0):
 var face=bold if heavy else font
 var pos=Vector2(x,y)
 if align!=0:pos.x-=face.get_string_size(str(t),0,-1,sz).x*align*.5
 draw_string(face,pos,str(t),0,-1,sz,c)
func btn(x,y,width,title,action,hot=false,height=56):
 box(x,y,width,height,gold if hot else Color('173348f5'),11)
 label(x+width/2,y+height/2+6,title,17,ink if hot else white,true,1)
 buttons.append([Rect2(x,y,width,height),action])
func shade(top):
 var band=280./16.
 for i in 16:
  var a=1.-(i+.5)/16.
  draw_rect(Rect2(0,i*band if top else h-(i+1)*band,w,band),Color(.017,.061,.115,.84*a*a))
func logo():
 for s in [-1,1]:
  for j in 3:
   var p=Vector2(69+s*7,34+8*j)
   draw_colored_polygon(PackedVector2Array([p,p+Vector2((32-j*7)*s,-4),p+Vector2((26-j*7)*s,2),p+Vector2(0,5)]),gold)
 draw_colored_polygon(PackedVector2Array([Vector2(69,23),Vector2(76,48),Vector2(69,58),Vector2(62,48)]),gold)
 label(120,53,"A E R I O N",29,white,true)
func topbar():
 shade(true)
 logo()
 label(w-227,49,"%s  KR"%game.cash,20,gold,true,2)
 btn(w-200,17,164,"Ayarlar","settings",false,51)
func home():
 topbar()
 shade(false)
 var g=game
 box(29,87,261,103,Color("081d2c8c"))
 label(43,116,"%02d    /    %s"%[g.frame+1,g.ERAS[g.frame].to_upper()],16,gold,true)
 label(40,168,g.TYPES[g.frame],46,white,true)
 if g.can_resume:btn(w-359,88,323,"Kuzgun ile devam et   •   1.118 KR","resume_profile",false,54)
 var y=h-134
 box(31,y,w-62,111,panel,18)
 btn(47,y+23,139,"Filo","fleet",false,65)
 btn(196,y+23,144,"Atölye","garage",false,65)
 draw_line(Vector2(362,y+21),Vector2(362,y+90),Color('385262'),2)
 label(387,y+36,"GÖREV %02d     /     %s KR"%[g.job+1,g.job_reward(g.job)] if g.job>=0 else ("KEŞİF" if g.job==-1 else g.ZONES[g.zone].to_upper()),15,gold,true)
 label(386,y+72,g.JOBS[g.job][0] if g.job>=0 else ("Serbest uçuş" if g.job==-1 else g.Contract.TASKS[g.task]),22,white,true)
 btn(w-445,y+23,165,"Görevler","jobs",false,65)
 btn(w-270,y+23,221,"UÇUŞA BAŞLA   ›","launch",true,65)
 box(w*.5-234,h-183,468,36,Color("081d2c8c"))
 label(w*.5,h-157,"Sürükle ve döndür    •    İki parmakla yakınlaştır",16,white,false,1)
func garage():
 var g=game
 box(22,20,455,h-40,panel,18)
 label(47,69,"Atölye",32,white,true)
 label(449,65,"%d KR"%g.cash,21,gold,true,2)
 btn(185,37,116,"8 – 10  ›" if garage_page==0 else "‹  1 – 7","garage_page",false,43)
 for row in (7 if garage_page==0 else 3):
  var j=garage_page*7+row
  var y=97+row*76
  var lv=g.parts[j]
  label(47,y+21,g.LABELS[j]+"   "+str(lv)+"/5",20,white,true)
  label(47,y+45,("Yeni motoru gör  ›" if not g.motor_demo else "Eski motora dön  ‹") if j==0 else g.DESC[j],15,mint if j==0 else grey)
  if j==0:buttons.append([Rect2(40,y,250,68),"engine"])
  for k in 5:box(48+46*k,y+55,40,4,gold if k<lv else Color('334d5f'),2)
  var cost=g.part_cost(lv)
  if j==0 and g.frame==0:label(382,y+34,"Motorsuz",16,grey,true,1)
  else:btn(313,y+3,139,"Tam" if lv>=5 else "+  %s KR"%cost,"part"+str(j),lv<5 and cost<=g.cash,54)
 if g.motor_demo:
  box(w/2,29,490,83,panel)
  label(w/2+20,62,"ÖNİZLEME    /    Motor %d"%g.f.parts[0],21,gold,true)
  label(w/2+20,91,"İtki %.0f N    •    Kütle %.0f kg"%[g.f.power,g.f.mass],17,white)
 btn(47,h-137,186,"Boya değiştir","paint")
 btn(247,h-137,204,"Tamam","home",true)
 label(48,h-46,"%.0f kg    /    %.1f m²    /    %.0f N"%[g.f.mass,g.f.area,g.f.power],17,mint,true)
func fleet():
 var g=game
 box(20,20,427,h-40,panel,18)
 label(44,65,"Filo",31,white,true)
 label(420,63,"%s KR"%g.cash,20,gold,true,2)
 btn(40,536,386,"7 – 12  ›" if fleet_page==0 else "‹  1 – 6","fleet_page")
 for row in 6:
  var j=fleet_page*6+row
  var y=88+row*73
  if j==g.preview:box(33,y,398,61,Color("275265"))
  label(47,y+24,"%02d   %s"%[j+1,g.TYPES[j]],20,gold if g.preview==j else white,true)
  label(48,y+47,g.ERAS[j],15,grey)
  label(409,y+37,"Aktif" if j==g.frame else ("Filoda" if j in g.fleet else "%d KR"%g.COST[j]),16,mint if j in g.fleet else gold,true,2)
  buttons.append([Rect2(32,y,405,63),"type"+str(j)])
 var i=g.preview
 var owned=i in g.fleet
 label(46,630,"%.0f kg    /    %.1f m²    /    %.0f N"%[g.f.mass,g.f.area,g.f.power],17,mint,true)
 label(46,660,("%.1f km   •   %d sn   •   %d kaza"%[g.stats[i][1]/1000.,g.stats[i][0],g.stats[i][2]]) if owned else "Önizleme    /    Satın alınmadı",16,grey)
 btn(40,h-109,129,"Geri","home")
 var cost=g.COST[i]
 var title=("Aktif uçak" if g.frame==i else "Uçağı seç") if owned else (("Onayla  •  " if g.confirm else "Satın al  •  ")+str(cost)+" KR")
 if not owned and cost>g.cash:title="%d KR eksik"%(cost-g.cash)
 btn(178,h-109,248,title,"buy",owned or cost<=g.cash)
 box(w*.5-5,35,474,80,Color("091e2cd9"))
 label(w*.5+16,70,g.TYPES[i],25,white,true)
 label(w*.5+16,97,["Uzun kanat • T kuyruk","Açık radyal • Çift kanat","Çift dümen • V destek","Üstten kanat • Gözlem","Yarış profili • Kapalı kokpit","Çift motor • Kanat ucu tankları","Tek jet • Süpürülmüş kanat","Delta • Çift eğik kuyruk","Çift şamandıra • Suya iniş","İkiz motor • Akrobasi","Yüksek kanat • Ağır kargo","İleri ok kanat • V kuyruk"][i],16,mint)
func paintshop():
 var g=game
 box(22,20,440,h-40,panel,18)
 label(48,70,"Boya atölyesi",28,white,true)
 label(438,69,"%d KR"%g.cash,19,gold,true,2)
 for i in g.PAINT.size():
  var x=45+i%3*133
  var y=100+int(i/3)*78
  var selected=i==g.swatch
  box(x,y,120,69,gold if selected else Color("234153"),9)
  box(x+4,y+4,112,36,Color(g.PAINT[i]),6)
  label(x+60,y+60,g.LIVERY[i],15,ink if selected else white,true,1)
  buttons.append([Rect2(x,y,120,69),"swatch"+str(i)])
 var has=g.palette[g.frame]==g.swatch
 label(48,604,g.TYPES[g.frame]+"   /   "+g.LIVERY[g.swatch],21,white,true)
 label(48,644,"Rengi önizliyorsun. Onayda kredi harcanır." if not has else "Bu boya uçakta zaten uygulanmış.",16,grey)
 btn(46,h-111,120,"Geri","garage")
 btn(178,h-111,255,"Uygulandı" if has else "Boyat  •  %d KR"%g.price(g.swatch),"applypaint",not has)
func badge(x,y,width,title,color):
 box(x,y,width,24,Color(color,.125),7)
 label(x+width*.5,y+17,title,14,color,true,1)

func checkmark(x,y):
 draw_circle(Vector2(x,y),10,Color(mint,.16))
 draw_line(Vector2(x-5,y),Vector2(x-1,y+4),mint,2.3,true)
 draw_line(Vector2(x-1,y+4),Vector2(x+6,y-4),mint,2.3,true)

func active_card(x,y,width,height):
 box(x,y,width,height,Color("204459"),12)
 box(x,y+9,4,height-18,gold,2)
 draw_line(Vector2(x+15,y+1),Vector2(x+width-15,y+1),Color(gold,.53),1.5)

func jobs():
 var g=game
 var x=w*.5-463
 box(x,23,926,h-46,panel,20)
 label(x+31,78,"Uçuş defteri",34,white,true)
 btn(x+335,42,236,"Görevlere dön" if badges_open else "Rozetler  %d/10"%g.badges.size(),"badges",badges_open,45)
 label(x+890,74,"REKOR   /   %.2f km"%(g.best/1000.),18,mint,true,2)
 if badges_open:
  var row=0
  for key in g.BADGES:
   var entry=g.BADGES[key]
   var earned=key in g.badges
   var top=110+row*55
   box(x+26,top,874,49,Color("12383e") if earned else Color("102838"))
   if earned:checkmark(x+54,top+25)
   label(x+83,top+31,entry[0],17,white if earned else grey,true)
   label(x+725,top+31,"Açıldı" if earned else "Kilitli",15,mint if earned else grey,true,2)
   label(x+872,top+31,"+%d KR"%entry[1],17,gold,true,2)
   row+=1
  btn(x+25,h-113,433,"Görevler","badges")
  btn(x+479,h-113,433,"Hangar","home",true)
  return
 for j in 8:
  var n=j+page*8
  var y=100+j*68
  var done=n<g.unlocked or (n==23 and g.final_complete)
  var locked=n>g.unlocked
  var selected=n==g.job and not locked
  var weather=g.job_weather(n)
  if selected:active_card(x+24,y,877,62)
  else:box(x+24,y,877,62,Color("0e2433") if locked else (Color("12383e") if done else Color("153246")))
  var col=Color("8ca4b2") if locked else white
  label(x+55,y+27,"%02d"%(n+1),17,grey if locked else gold,true,1)
  if done:checkmark(x+55,y+44)
  label(x+88,y+26,g.JOBS[n][0],19,col,true)
  var description=g.JOBS[n][1]
  label(x+88,y+49,description,14,col if locked else grey)
  label(x+295,y+26,("Yalnız %s" if n in g.EXACT_FRAME else "Min: %s")%g.TYPES[g.MIN_FRAME[n]],13,col if locked else gold,true)
  label(x+537,y+29,g.ZONES[g.JOB_REGIONS[n]],15,grey,true,2)
  badge(x+550,y+19,112,WEATHER[weather],SKY_COLORS[weather])
  label(x+765,y+38,"%d KR"%g.job_reward(n),17,grey if locked else gold,true,2)
  if not locked:btn(x+783,y+6,111,"Seçildi" if selected else "Seç","job"+str(n),selected,50)
  else:label(x+839,y+38,"Kilitli",16,grey,true,1)
 btn(x+24,h-113,188,["9 – 16  ›","17 – 24  ›","1 – 8  ›"][page],"page")
 btn(x+228,h-113,269,"Serbest uçuş","free")
 btn(x+517,h-113,189,"Sözleşmeler","contracts",true)
 btn(x+719,h-113,182,"Hangar","home")

func contracts():
 var g=game
 var x=w*.5-470
 var cleared=0
 for i in g.Contract.TASKS.size():
  if g.Contract.completion_key(g.zone,i) in g.completed:cleared+=1
 box(x,28,940,h-56,panel,18)
 label(x+28,72,"Sözleşmeler",28,white,true)
 label(x+30,98,"Toplam  %d / 128"%g.completed.size(),15,grey)
 label(x+310,73,"Bölge    %d / 16"%cleared,18,mint,true)
 box(x+310,85,228,6,Color("29495b"),3)
 if cleared>0:box(x+310,85,228.*cleared/16.,6,mint,3)
 btn(x+572,48,337,g.ZONES[g.zone]+"   ›","zone",true,50)
 for i in g.Contract.TASKS.size():
  var px=x+25+(i%2)*451
  var py=113+int(i/2)*70
  var checked=g.Contract.completion_key(g.zone,i) in g.completed
  var weather=g.contract_weather(i)
  if g.job==-2 and g.task==i:active_card(px,py,436,66)
  else:box(px,py,436,66,Color("12383e") if checked else Color("173548"))
  label(px+16,py+25,g.Contract.TASKS[i],16,white,true)
  var tag=WEATHER[weather]
  if i in [7,12,14]:tag="Süreli"
  elif i==10:tag="Hassas"
  elif i==5:tag="Yakıt sınırı"
  badge(px+193,py+6,104,tag,gold if i in [5,7,10] else SKY_COLORS[weather])
  label(px+16,py+52,g.Contract.HINTS[i],13,grey)
  if checked:
   box(px+306,py+7,119,52,Color("174e4d"),11)
   checkmark(px+329,py+33)
   label(px+347,py+39,"%d KR"%g.Contract.payout(i,g.zone,true),16,mint,true)
   buttons.append([Rect2(px+306,py+7,119,52),"task"+str(i)])
  else:btn(px+306,py+7,119,"%d KR"%g.Contract.payout(i,g.zone),"task"+str(i),true,52)
 btn(x+25,h-115,433,"Kariyer","jobs")
 btn(x+479,h-115,433,"Hangar","home")

func settings():
 var x=w*.5-345
 var g=game
 box(x,29,690,h-58,panel,17)
 label(x+31,82,"Uçuş ayarları",30,white,true)
 btn(x+341,45,137,"Genel","general_page",not audio_page,44)
 btn(x+487,45,168,"Ses ve kontrol","audio_page",audio_page,44)
 var lines=[
  ["Görüntü",["Ekonomik","Dengeli","Yüksek","Ultra","Sinematik"][g.preset],"quality","Çözünürlük, gölgeler ve görüş mesafesi"],
  ["Pilot yardımı",["Kolay","Sportif","Serbest"][g.mode],"mode","Uçuş dengeleme desteğini ayarlar."],
  ["Gökyüzü",WEATHER[g.weather_id],"weather","Sabit havalı görevler dışında geçerlidir."],
  ["Genel ses","Kapalı" if g.muted else "Açık","mute","Tüm oyun seslerini açar veya kapatır."],
  ["Eğimle kontrol","Açık" if g.gyro else "Kapalı","gyro","Tableti eğerek uçağı yönlendirin."],
  ["Serbest uçuş bölgesi",g.ZONES[g.zone],"zone","Keşif ve sözleşme haritasını seçer."]]
 if audio_page:
  lines=[
   ["Motor",g.engine_volume,"engine_volume","Pervane, türbin ve art yakıcı sesi"],
   ["Efektler",g.effects_volume,"effects_volume","Rüzgâr, hava, mekanik ve menü sesleri"],
   ["Sesli uyarılar","Açık" if g.voice_enabled else "Kapalı","voice","Ekran uyarıları her zaman görünür."],
   ["Dokunma hassasiyeti",["Yavaş","Normal","Hızlı"][g.touch_sensitivity],"sensitivity","Daha yumuşak veya seri dönüş tepkisi"],
   ["FPS göstergesi","Açık" if g.show_fps else "Kapalı","fps","Uçuşta kare hızını sağ üstte gösterir."],
   ["Genel ses","Kapalı" if g.muted else "Açık","mute","Diğer ses tercihlerinizi değiştirmez."]]
 for i in lines.size():
  var row=lines[i]
  var y=102+i*69
  label(x+35,y+23,row[0],19,white,true)
  label(x+35,y+47,row[3],14,grey)
  if audio_page and i<2:
   btn(x+341,y,66,"−",row[2]+"_down")
   btn(x+589,y,66,"+",row[2]+"_up")
   label(x+498,y+26,"%%%d"%row[1],18,white,true,1)
   box(x+420,y+39,156,6,Color("29495b"),3)
   if row[1]>0:box(x+420,y+39,1.56*row[1],6,mint,3)
  else:btn(x+341,y,314,row[1]+"   ›",row[2])
 label(x+34,565,"Sağ çubuk yukarı → tırmanış   •   Sol sürgü → gaz",18,mint)
 label(x+34,604,"WASD / oklar   •   Shift / Ctrl gaz   •   C kamera   •   F flap",17,grey)
 label(x+34,638,"Q / E dümen   •   Boşluk gaz kes   •   Esc duraklat",17,grey)
 btn(x+33,h-118,624,"Kaydet ve dön","home",true,61)
func flight():
 var g=game
 var f=g.f
 if g.world.storm>.01:
  var rain=smoothstep(.01,1.,g.world.storm)
  var rush=.42*smoothstep(0.,72.,f.speed)+.58*smoothstep(72.,270.,f.speed)
  var cockpit=g.camera_id==1
  # Integrate travel so throttle changes never teleport the streaks.
  var travel:Vector2=get_meta(&"rain_travel",Vector2(0.,g.sim_time))
  travel.x+=clampf(g.sim_time-travel.y,0.,.075)*(1.+rush*.72)*(1.12 if cockpit else 1.)
  travel.y=g.sim_time
  set_meta(&"rain_travel",travel)
  for layer in 2:
   var close=layer==1
   var slant=-.16 if cockpit else -.31
   var streak=Vector2(slant,1.)*(25. if close else 12.)*(1.+rush*.65)
   var drops=roundi(rain*(39 if close else 72)*(1.12 if cockpit else 1.))
   var ink=Color(.83,.92,1.,(.31 if close else .17)*sqrt(rain))
   for j in drops:
    var fall=travel.x*(1280. if close else 675.)*(.86+.047*(j%7))
    var p=Vector2(fposmod(j*317.3+layer*71.+slant*fall,w),fposmod(j*139.7+j*j*7.1+fall,h+streak.y)-streak.y)
    draw_line(p,p+streak,ink,1.8 if close else 1.)
  if cockpit:
   for j in roundi(10.*rain):
    var phase=fposmod(j*.38197+travel.x*(.22+.027*(j%4)),1.)
    var edge=w*(.023+.018*(j%5)) + 4.*sin(phase*8.+j)
    var drop=Vector2(edge if j%2==0 else w-edge,h*phase)
    var opacity=rain*sin(PI*phase)
    draw_line(drop-Vector2(1.,11.+rush*13.),drop,Color(.77,.9,1.,.12*opacity),2.)
    draw_circle(drop,2.4+.6*(j%3),Color(.76,.87,.96,.22*opacity))
    draw_circle(drop-Vector2(.8,1.),1.,Color(1.,1.,1.,.5*opacity))
 shade(true)
 btn(26,20,81,"II","pause")
 var fields=[["HIZ","%d km/sa"%(f.speed*3.6)],["YERDEN","%d m"%f.agl],["İRTİFA","%d m"%f.pos.y],["YOL","%.2f km"%(g.flying_dist/1000.)],["YÜK","%.1f G"%f.g],["YAKIT","%d %%"%(f.fuel*100.)]]
 if f.jet:fields[0][0]="HIZ   M %.2f"%(f.speed/340.)
 for i in fields.size():
  var x=143+i*(w-326)/6.
  label(x,37,fields[i][0],14,grey,true)
  label(x,69,fields[i][1],23,white,true)
 btn(w-165,20,141,"Kamera","camera")
 label(w-185,110,"%+.0f m/sn"%f.vel.y,16,mint if f.vel.y>=-4. else gold,true,2)
 btn(w-165,134,141,"Duman","smoke",g.smoke_on,48)
 var distance_home=Vector2(f.pos.x,f.pos.z).length()
 if distance_home>600.:
  var bearing=wrapf(atan2(f.pos.x,f.pos.z)-f.heading,-PI,PI)
  box(w*.5-121,146,242,35,Color("071a2cdd"))
  label(w*.5,169,"PİST  %.1f km  %s %d°"%[distance_home*.001,"‹" if bearing>0. else "›",roundi(absf(rad_to_deg(bearing)))],16,mint,true,1)
 if f.airborne and f.agl<120. and absf(f.pos.x)<120. and absf(f.pos.z)<1400.:
  var hint="PİST HİZALI"
  if f.gear<.88:hint="TAKIMI AÇ"
  elif f.speed>maxf(32.,f.stall_speed*1.55):hint="YAVAŞLA"
  elif absf(f.pos.x)>18. or absf(sin(f.heading))>.18:hint="PİSTE HİZALAN"
  var alpha=1.-smoothstep(100.,120.,f.agl)
  box(w-207,192,183,37,Color(.03,.11,.17,.82*alpha))
  label(w-115,217,hint,16,Color(mint if hint=="PİST HİZALI" else gold,alpha),true,1)
 var msg=g.JOBS[g.job][1] if g.job>=0 else "Serbest uçuş    /    "+g.TYPES[g.frame]
 if g.contract and not g.contract.done:
  var task=g.contract
  msg=task.status(g)
  if g.task==5:msg+="  •  Kalan %d%%" % int((g.f.fuel-.65)*100)
  if task.ACTIONS[g.task]!="":
   var distance=task.error(g).length()
   btn(w*.5-138,h-205,276,task.ACTIONS[g.task]+"  •  %d m"%distance,"drop",distance<=task.radius and not task.drop)
   label(w*.5,h-122,"Sarıyken dokun" if not task.drop else "Yük havada",16,white,true,1)
 if g.job==4:msg+="   %d / 900"%g.low_dist
 if g.job==17:msg+="   %.1f / 2 sn"%g.hold_t
 if g.job==19:msg+="   %.1f / 5 km"%(g.flying_dist/1000.)
 if g.job==20:msg+="   %d / 2200"%g.low_dist
 if g.job==21:msg+="   %.1f / 3 sn"%g.hold_t
 if g.job==23 and g.summit_reached:msg="Zirve tamam • 1.350 km/sa hıza ulaş."
 if g.gate<g.gates.size():
  var d=g.gates[g.gate].position-f.pos
  msg+="     %d m"%d.length()
  var dir=wrapf(atan2(-d.x,-d.z)-f.heading,-PI,PI)
  msg+=("   ‹ " if dir>0 else "   › ")+str(int(absf(rad_to_deg(dir))))+"°"
 box(w*.5-345,94,690,46,Color('071a2cc2'))
 label(w*.5,124,msg,clampi(int(18.*660./maxf(1.,bold.get_string_size(msg,0,-1,18).x)),13,18),white,true,1)
 var warn=g.alert
 if warn.id>=0:
  var severe=warn.id in [1,2,4,6]
  var color=Color('be331e') if severe else Color('b66512')
  box(w*.5-232,185,464,82,Color("071a2ce8"))
  box(w*.5-232,185,9,82,color,4)
  label(w*.5,216,warn.MESSAGES[warn.id][0],22,Color("ff906d") if severe else gold,true,1)
  label(w*.5,248,warn.MESSAGES[warn.id][1],18,white,true,1)
  if severe:draw_rect(Rect2(3,3,w-6,h-6),Color(1,.26,.1,.48+.18*sin(g.sim_time*6)),false,6.)
 if f.airborne:
  box(28,136,172,65,Color("081b2cbe"))
  label(41,159,"STALL  %d km/sa"%(3.6*f.stall_speed),15,white,true)
  box(42,173,141,9,Color("49616c"),4)
  box(42,173,141*clampf(f.risk,0.,1.),9,Color("ff6040") if f.risk>.9 else (gold if f.risk>.72 else mint),4)
 var c=Vector2(w-158,h-164)
 draw_circle(c,111,Color('041e315d'))
 draw_arc(c,111,0,TAU,80,Color('f0fbffad'),2,true)
 for i in 4:
  var v=Vector2.RIGHT.rotated(i*PI/2)
  draw_line(c+v*86,c+v*104,white,3)
 draw_circle(c+g.stick*Vector2(88,-88),35,Color('ffffffaa'))
 draw_circle(c+g.stick*Vector2(88,-88),12,ink)
 box(35,h-336,96,294,Color('081c2ac6'),22)
 label(83,h-304,"GAZ",16,grey,true,1)
 box(77,h-281,12,184,Color('49616c'),6)
 box(77,h-97-f.throttle*184,12,f.throttle*184,gold,6)
 box(49,h-109-f.throttle*184,68,24,white,6)
 label(83,h-58,"%d %%"%(100*f.throttle),17,white,true,1)
 btn(150,h-105,121,"Fren","brake",f.brake)
 btn(285,h-105,121,"Flap","flaps",f.flaps)
 if g.frame>=5:btn(422,h-105,152,"İniş takımı","gear",f.gear>.5)
 if g.show_fps and f.t>1.:label(w-35,111,"%d FPS"%Engine.get_frames_per_second(),15,white,true,2)
 if f.airborne and f.health<.92:label(32,116,"Gövde %d %%"%(100*f.health),17,gold,true)
func modal():
 var g=game
 var pause=g.state=='pause'
 var x=w*.5-311
 var y=h*.5-208
 draw_rect(Rect2(0,0,w,h),Color('03111f77'))
 box(x,y,622,416,panel,22)
 label(x+311,y+55,g.TYPES[g.frame].to_upper()+"   /   UÇUŞ KAYDI",16,gold,true,1)
 label(x+311,y+119,"Duraklatıldı" if pause else g.result,34,white,true,1)
 label(x+311,y+169,"%.2f km      •      %d m tepe      •      %d sn"%[g.flying_dist/1000.,g.f.peak,g.f.t],20,grey,false,1)
 if not pause and g.damage_note!="":label(x+311,y+144,g.damage_note,15,gold,true,1)
 label(x+311,y+216,"Uçuşu bitirirsen mesafe ödülünü alırsın." if pause else "+%d KR     /     Bakiye %d KR"%[g.earned,g.cash],18,mint,true,1)
 btn(x+31,y+253,272,"Yeniden uç","launch")
 btn(x+319,y+253,272,"Devam" if pause else ("Sıradaki görev" if g.win and g.job>=0 and g.job<23 else "Hangar"),"resume" if pause else ("next" if g.win and g.job>=0 and g.job<23 else "home"),true)
 btn(x+31,y+330,272,"Uçuşu bitir" if pause else "Tekrarı izle","stop" if pause else "replay")
 if pause or (g.win and g.job>=0 and g.job<23):btn(x+319,y+330,272,"Hangar","home")
 else:btn(x+319,y+330,272,"Atölye","garage")
func _draw():
 w=size.x
 h=size.y
 buttons.clear()
 match game.state:
  'home':home()
  'garage':garage()
  'fleet':fleet()
  'paintshop':paintshop()
  'jobs':jobs()
  'contracts':contracts()
  'settings':settings()
  'fly':flight()
  'end','pause':modal()
  'impact':
   shade(false)
   btn(w-139,h-76,111,"Atla","skip_impact",false,50)
   label(w/2,h-73,game.result.to_upper(),28,gold,true,1)
   label(w/2,h-37,game.damage_note,18,white,true,1)
  'replay':
   btn(w-187,26,155,"Geri","end")
   label(38,60,"TEKRAR    /    0.8×",18,gold,true)
 if not game.badge_messages.is_empty() and game.state not in ["impact","pause"]:
  var y=92 if game.state=="end" else 278
  box(w*.5-310,y,620,48,Color("103a3afa"))
  label(w*.5,y+31,game.badge_messages[0],17,gold,true,1)
 if game.notify_left>0 and game.state not in ['end','pause','impact'] and game.alert.id<0:
  box(w/2-270,219,540,45,Color('071a2cdf'))
  label(w/2,249,game.notice,17,mint,true,1)
func release():
 held.clear()
 pointers.clear()
 game.stick=Vector2.ZERO
func action(a):
 var g=game
 if a!="launch":g.sound.cue("click")
 match a:
  'general_page','audio_page':audio_page=a=='audio_page'
  'engine_volume_down','engine_volume_up','effects_volume_down','effects_volume_up':
   var key="engine_volume" if a.begins_with("engine") else "effects_volume"
   g.set(key,clampi(g.get(key)+(10 if a.ends_with("_up") else -10),0,100))
   g.apply_audio()
  'voice':
   g.voice_enabled=not g.voice_enabled
   g.apply_audio()
  'sensitivity':g.touch_sensitivity=(g.touch_sensitivity+1)%3
  'fps':g.show_fps=not g.show_fps
  'badges':badges_open=not badges_open
  'home','fleet','garage','settings','jobs','contracts':
   badges_open=false
   page=int(maxi(0,g.job)/8)
   fleet_page=int(g.frame/6)
   garage_page=0
   g.menu(a)
   g.save()
  'resume_profile':g.resume_profile()
  'skip_impact':
   if g.state=='impact':
    if g.breakdown and g.breakdown.flash:g.breakdown.flash.light_energy=0.
    g.state='end'
  'launch':g.launch()
  'drop':
   if g.contract:g.contract.execute(g)
  'pause':
   release()
   g.state='pause'
  'resume':g.state='fly'
  'stop':
   g.state='fly'
   g.finish("Uçuş bitti")
  'next':
   g.job+=1
   g.menu()
  'end':g.end_replay()
  'replay':
   if g.timeline.size()>0:
    g.clear_wreck()
    g.playback=0.
    g.camera_id=3
    g.state='replay'
  'page':page=(page+1)%3
  'garage_page':
   garage_page=1-garage_page
   if g.motor_demo:
    g.motor_demo=false
    g.configure()
  'fleet_page':
   fleet_page=1-fleet_page
   g.preview=fleet_page*6
   g.confirm=false
   g.configure()
  'free':
   g.job=-1
   g.menu()
  'quality':
   g.preset=(g.preset+1)%5
   g.apply_settings()
  'mode':g.mode=(g.mode+1)%3
  'mute':
   g.muted=not g.muted
   g.apply_audio()
  'gyro':g.gyro=not g.gyro
  'zone':
   g.zone=(g.zone+1)%8
   g.world.sector(g.zone)
  'weather':
   g.weather_id=(g.weather_id+1)%WEATHER.size()
   g.set_weather(g.weather_id)
  'paint':g.menu('paintshop')
  'engine':
   if g.frame==0 or g.parts[0]==5:
    g.toast("Planörde motor yok" if g.frame==0 else "Motor son seviyede")
    return
   g.motor_demo=not g.motor_demo
   g.orbit=2.25 if g.frame<5 else .98
   g.configure()
  'applypaint':
   if g.palette[g.frame]==g.swatch:return
   var cost=g.price(g.swatch)
   if g.cash<cost:
    g.toast("Yetersiz kredi")
    return
   g.can_resume=false
   g.cash-=cost
   g.sound.cue("confirm")
   g.palette[g.frame]=g.swatch
   g.save()
   g.toast("Boya uygulandı   −%d KR"%cost)
  'buy':
   var i=g.preview
   if i not in g.fleet:
    if g.cash<g.COST[i]:
     g.toast("Yetersiz kredi")
     return
    if not g.confirm:
     g.confirm=true
     return
    g.can_resume=false
    g.cash-=g.COST[i]
    g.fleet.append(i)
    g.sound.cue("confirm")
    g.toast("%s filoya katıldı   −%d KR"%[g.TYPES[i],g.COST[i]])
   g.frame=i
   g.menu()
   g.save()
  'smoke':
   g.smoke_on=not g.smoke_on
   g.smoke_timer=0.
  'brake':g.f.brake=not g.f.brake
  'flaps':
   g.f.flaps=not g.f.flaps
   g.sound.cue('flap')
  'gear':
   if g.f.airborne:g.target_gear=1.-g.target_gear
  'camera':
   g.camera_id=(g.camera_id+1)%5
   g.sync_camera(.1,true)
  _:
   if a.begins_with("task"):
    g.job=-2
    g.task=int(a.substr(4))
    g.menu()
   elif a.begins_with("job"):
    g.job=int(a.substr(3))
    g.menu()
   elif a.begins_with("swatch"):
    g.swatch=int(a.substr(6))
    g.configure()
   elif a.begins_with("type"):
    g.preview=int(a.substr(4))
    g.confirm=false
    g.configure()
   elif a.begins_with("part"):
    var i=int(a.substr(4))
    if i==0 and g.frame==0:
     g.toast("Planörde motor yok")
     return
    var price=g.part_cost(g.parts[i])
    if g.parts[i]<5 and g.cash>=price:
     g.can_resume=false
     g.cash-=price
     g.parts[i]+=1
     g.sound.cue("confirm")
     g.motor_demo=false
     g.toast(g.LABELS[i]+" yükseltildi   −%d KR"%price)
     g.configure()
     g.save()
    else:g.toast("Seviye sınırı veya yetersiz kredi")
func _input(e):
 var g=game
 if e is InputEventJoypadButton and e.pressed:
  if e.button_index==JOY_BUTTON_START:action("pause" if g.state=='fly' else ("resume" if g.state=='pause' else "launch"))
  if g.state=="fly" and e.button_index==JOY_BUTTON_Y:action('camera')
  return
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_ESCAPE:
   action("pause" if g.state=="fly" else ("resume" if g.state=="pause" else "home"))
  if e.keycode==KEY_ENTER and g.state=="home":action('launch')
  if g.state=="fly":
   if e.keycode==KEY_S:action('smoke')
   if e.keycode==KEY_B:action('drop')
   if e.keycode==KEY_C:action("camera")
   if e.keycode==KEY_F:action("flaps")
   if e.keycode==KEY_G and g.frame>=5:action("gear")
  return
 if not (e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseButton or e is InputEventMouseMotion):return
 var id=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -1
 var p=e.position
 if e is InputEventMouseButton and e.button_index in [4,5]:
  if e.pressed:g.radius=clampf(g.radius+(1 if e.button_index==5 else -1),4,22)
  return
 if e is InputEventScreenTouch or e is InputEventMouseButton:
  if not e.pressed:
   if held.get(id)=='stick':g.stick=Vector2.ZERO
   held.erase(id)
   pointers.erase(id)
   return
  for b in buttons:
   if b[0].has_point(p):
    action(b[1])
    buttons.clear()
    return
  held[id]='orbit'
  if g.state=='fly':
   if p.x<150 and p.y>h-365:held[id]='gas'
   elif p.x>w-312 and p.y>h-324:held[id]='stick'
  pointers[id]=p
 if not held.has(id):return
 var diff=p-pointers[id]
 match held[id]:
  'stick':
   var value=((p-Vector2(w-158,h-164))*Vector2(1,-1)/88.).limit_length()
   if id>=0:value*=1.+(g.touch_sensitivity-1)*.24*(1.-value.length())
   g.stick=value
  'gas':
   g.f.throttle=clampf((h-97-p.y)/184.,0.,1.)
   g.f.brake=false
  'orbit':
   if held.size()==2 and g.state!='fly':
    for other in held:
     if id!=other:g.radius=clampf(g.radius+(pointers[other].distance_to(pointers[id])-pointers[other].distance_to(p))*.022,4,24)
   else:
    g.orbit-=diff.x*.007
    g.elevation=clampf(g.elevation+diff.y*.005,-.085,1.39)
 pointers[id]=p
