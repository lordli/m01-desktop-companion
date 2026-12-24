"""Generate 1080p product film from M-01's animated SceneKit passes."""
from PIL import Image,ImageDraw,ImageFont,ImageColor,ImageFilter
from math import sin,cos,pi,exp
import numpy as np,wave,glob,sys,subprocess,os,functools,random
from pathlib import Path
W,H=1920,1080
T=Path(sys.argv[1])
D=T/'sprites'
night='#10142E';white='#FFFFFF';ice='#A1F5FF';yellow='#FFE580';indigo='#4A45C8';paper='#F7F6F2'
ping=glob.glob('/System/Library/AssetsV2/*Font*/*/AssetData/PingFang.ttc')[0]
avenir='/System/Library/Fonts/Avenir Next.ttc'
hangul='/System/Library/Fonts/AppleSDGothicNeo.ttc'
cache=functools.lru_cache
@cache(160)
def font(size,style):
    if style==99:return ImageFont.truetype(hangul,size,index=6)
    return ImageFont.truetype(avenir if style<0 else ping,size,index=-style if style<0 else style)
def face(s,style):return 99 if any('가'<=c<='힣' for c in s) else style
def wide(s,size,style=10):return font(size,face(s,style)).getlength(s)
def txt(pos,s,size,color=night,style=10,anchor='lm',stroke=0):
    x,y=pos
    dr.text((round(x),round(y)),s,fill=color,font=font(size,face(s,style)),anchor=anchor,stroke_width=stroke)
def mid(x,y,s,size,col=night,style=10,stroke=0):txt((x,y),s,size,col,style,'mm',stroke)
def clamp(t):return max(0,min(1,t))
def ease(t):t=clamp(t);return t*t*(3-2*t)
def pop(t):
    t=clamp(t)
    return 1+(t-1)**2*(3*(t-1)+2)
def rect(x,y,w,h,r,c,edge=None,l=2):
    dr.rounded_rectangle((x,y,x+w,y+h),radius=r,fill=c,outline=edge,width=l)
def circle(x,y,r,c):dr.ellipse((x-r,y-r,x+r,y+r),fill=c)
def star(x,y,r,c):
    dr.polygon([(x+r*cos(i*pi/16)*abs(cos(i*pi/16))**2,y+r*sin(i*pi/16)*abs(sin(i*pi/16))**2) for i in range(32)],fill=c)
def icon(x,y,color):
    rect(x,y-24,68,48,21,color)
    for i in (20,40):rect(x+i,y-11,8,22,4,night if color==white else ice)
def brand(dark=False):
    c=white if dark else night
    icon(94,79,c)
    txt((183,80),'M-01',39,c,-8)
def bubble(x,y,s,size=40,fill=night,c=white,q=1,tail=0):
    w=wide(s,size)+78
    h=size+55
    y+=40*(1-pop(q))
    rect(x-w/2,y-h/2,w,h,h/2,fill)
    v=x+tail
    dr.polygon([(v-23,y+h/2-4),(v+14,y+h/2-4),(v-10,y+h/2+20)],fill)
    mid(x,y-3,s,size,c)
def tag(x,y,s,c=indigo):
    w=font(29,10).getlength(s)+78
    rect(x,y-30,w,60,30,c);mid(x+w/2,y-2,s,29,white)
def begin(img):
    global im,dr
    im=img;dr=ImageDraw.Draw(im)
def rgb(c):return np.array(ImageColor.getrgb(c),dtype='float32')
@cache(3)
def bg(i):
    a,b,hue,x,y=[
    ('#0E1029','#323181','#5560FD',.74,.48),
    ('#F8F8FA','#E8E6FF','#FFFFFF',.5,.5),
    ('#A2B9FA','#FEE4DE','#FFEDD3',.84,.46),
    ('#10122A','#1B2146','#393499',.5,.67),
    ('#EBE9FE','#C9D9FF','#FEF6FF',.35,.44),
    ('#F9DFB9','#FFF2D9','#FFF8ED',.32,.54),
    ('#B9E9F2','#E0EAFF','#EBFAFD',.68,.54),
    ('#FFD3E1','#FFEFE6','#FFF6F4',.5,.6)][i]
    yy,xx=np.mgrid[:H,:W].astype('float32');xx/=W;yy/=H
    k=np.exp(-((xx-x)**2*10+(yy-y)**2*3.6))[:,:,None]
    base=rgb(a)+(rgb(b)-rgb(a))*yy[:,:,None]
    base=base*(1-k)+k*rgb(hue)
    noise=np.random.default_rng(41).normal(0,1.05,(H,W,1)).astype('float32')
    begin(Image.fromarray(np.clip(base+noise,0,255).astype('uint8')))
    if i in (0,3):
        rng=random.Random(47)
        for _ in range(160):
            x=rng.random()*W;y=rng.random()*H
            if i==0 and x<790 and y<875:continue
            circle(x,y,rng.choice([.7,1,1.6,2]),rng.choice(['#8E97DD','#747BCC','#C1CCF8']))
    if i==0:
        for r in [394,490,610,790]:
            dr.ellipse((1380-r,530-r,1380+r,530+r),outline='#686EE0',width=2)
    if i in [0,2,6]:
        for j,c in enumerate({0:['#373590','#252670','#161A4B'],2:['#9E9ADC','#6E74C2','#4A5298'],6:['#94C9EE','#759DDF','#5774C5']}[i]):
            base=[808,727,807][[0,2,6].index(i)]+j*92
            dr.polygon([(0,H)]+[(x,base+74*sin(x/363+j*1.7)+26*sin(x/176+j*.7)) for x in range(0,W+8,8)]+[(W,H)],fill=c)
    return im
@cache(60)
def shade(w,h,alpha):
    a=Image.new('L',(w,h),0)
    ImageDraw.Draw(a).ellipse((w*.16,h*.31,w*.84,h*.69),fill=alpha)
    return a.filter(ImageFilter.GaussianBlur(h*.15))
def shadow(x,y,w,alpha=105):
    w=int(w)
    a=shade(w,round(w/6),alpha)
    im.paste((22,19,56),(round(x-w/2),round(y-a.height/2),round(x-w/2)+w,round(y-a.height/2)+a.height),a)
@cache(None)
def frames(f,act):return len(list(D.glob(f'{f}-{act}-*.png')))
def pet(f,x,floor,w,t,act='idle',sh=True):
    # Loops wrap around; one-off actions hold their last frame.
    count=frames(f,act)
    index=int(max(0,t)*30+.01)
    index=min(index,count-1) if act in ('feed','bath','gift','five','dream','crash','dig','visit') else index%count
    w=max(2,round(w))
    if sh:shadow(x,floor,int(w*.83))
    a=Image.open(D/f'{f}-{act}-{index}.png').convert('RGBA')
    if w!=a.width:a=a.resize((w,w),Image.Resampling.BICUBIC)
    im.paste(a,(round(x-w*.5),round(floor-w*(.852 if f==0 else .808))),a)
def akane(name,x,floor,h,t,sh=True):
    index=min(frames('akane',name)-1,max(0,int(t*30+.01)))
    a=Image.open(D/f'akane-{name}-{index}.png').convert('RGBA')
    h=round(h);w=round(a.width*h/a.height)
    if sh:shadow(x,floor,int(w*.8),80)
    a=a.resize((w,h),Image.Resampling.LANCZOS)
    im.paste(a,(round(x-w/2),round(floor-h*.9635)),a)
def says(x,y,s,size=38,q=1,tail=0):bubble(x,y,s,size,'#FFFBF8','#40213A',q,tail)
def length(i):
    with wave.open(str(T/f'voice{i}.wav')) as w:return w.getnframes()/w.getframerate()
def cursor(x,y,scale=1):
    points=[(0,0),(2,58),(16,44),(28,69),(41,63),(29,39),(49,39)]
    p=[(x+a*scale,y+b*scale) for a,b in points]
    dr.polygon(p,night)
    dr.line(p+[p[0]],white,4,joint='curve')
def dotbar(x,y):
    for i,c in enumerate(['#FF6158','#FFBC42','#24C992']):circle(x+36*i,y,11,c)
def status(x,y,s,col):
    w=font(32,10).getlength(s)+100
    rect(x-w/2,y-36,w,72,36,night)
    circle(x-w/2+37,y,9,col)
    mid(x+15,y-2,s,32,white)
def intro(t):
    begin(bg(0).copy())
    for j,(x,y) in enumerate([(975,240),(1710,750),(1590,120),(824,725),(1784,300)]):
        star(x,y+10*sin(t*2+j),26+9*sin(4*t+j),ice if j%2 else yellow)
    x=1380+190*(1-ease(t/.87))
    shadow(x,891,763,162)
    pet(0,x,891-25*sin(pi*clamp(t/1.18)),1000,t+1.6,sh=False)
    icon(118,111,white)
    txt((209,113),'DESKTOP  COMPANION',28,white,-2)
    txt((110,375+70*(1-ease(t/.62))),'M-01',239,white,-8)
    txt((122,590+57*(1-ease((t-.18)/.6))),'AI 桌面夥伴',94,ice,10,stroke=1)
    if t>.48:txt((125,733+46*(1-ease((t-.48)/.55))),'住在你的 Mac，陪你一起工作。',44,white,6)
    for i in range(3):circle(142+i*38,953,9,[ice,yellow,'#FFA4BC'][i])
def cast(t):
    begin(bg(1).copy());brand()
    mid(960,196,'今天，想跟誰一起工作？',78,night,10,1)
    names=['M-01','橘子','棉花','墨墨','阿栗','糰子','芽芽']
    notes=['維修機器人','虎斑貓','垂耳兔','耳機企鵝','柴犬','熊貓','小恐龍']
    tints=['#C4CCFF','#FFDEAA','#FFCFE0','#A9E7DF','#FFD0AE','#D5EBC4','#B4EFD8']
    for i,(name,note,c) in enumerate(zip(names,notes,tints)):
        x=189+257*i
        y=355+740*(1-pop((t-i*.1)/.64))
        active=ease((t-1.1-i*.62)/.18)*(1-ease((t-1.62-i*.62)/.18))
        y-=30*active
        if y>1070:continue
        rect(x-119,y,238,560,46,c)
        if active>.4:star(x+78,y+62,30*active,white)
        pet(i,x,y+338,318+34*active,t+i*.59,'idle')
        mid(x,y+420,name,46,night,-8 if i==0 else 10)
        mid(x,y+486,note,28,night,6)
def desk(t):
    begin(bg(2).copy())
    rect(0,0,W,56,0,'#EDF1FF')
    txt((51,27),'M-01     檔案     編輯     顯示     視窗',23)
    txt((1862,28),'星期三    10:24',23,night,6,'rm')
    circle(1538,277,129,'#FFF3BC')
    txt((115,223),'用滑鼠把牠拎起來',76,night,10,stroke=1)
    txt((119,334),'鬆開手，牠就彈一下，停在視窗上。',39,night,6)
    rect(747,734,1068,380,32,'#494E8D')
    rect(747,722,1068,380,32,'#FAFAFF');dotbar(795,765)
    mid(1280,762,'今日筆記',29)
    dr.line((748,804,1814,804),'#D7D7EA',2)
    for i,msg in enumerate(['整理提案素材','下午和團隊對稿']):
        rect(833,857+i*85,35,35,12,indigo if i==0 else None,indigo,3)
        if not i:dr.line([(839,873),(850,884),(862,866)],white,4)
        txt((899,870+85*i),msg,35,night,6)
    drag=ease((t-.95)/1.53)
    x=370+935*drag
    y=957-567*drag**2
    u=t-2.62
    if u>=0:
        y=390+min(332,1050*u*u)
        for a,d,b in [(.562,.43,61),(.992,.18,11)]:
            if 0<=u-a<=d:y=722-b*4*(u-a)/d*(1-(u-a)/d)
    pet(1,x,y,434,t+.48,sh=t<1 or t>3.16)
    k=ease(t/.81);q=ease((t-2.65)/.86)
    cx=106+(x-46-106)*k+245*q
    cy=443+((390 if t>=2.62 else y)-198-443)*k+136*q
    if 0.8<t<1.12 or 2.6<t<2.92:
        r=24+51*((t-(.8 if t<2 else 2.6))/.32)
        dr.ellipse((cx-r,cy-r,cx+r,cy+r),outline=white,width=4)
    cursor(cx,cy,1.13)
    if t>3.62:bubble(934,515,'這個角落歸我了。',36,q=(t-3.62)/.36,tail=115)
def click(x,y,t):
    if 0<t<.32:
        r=24+51*t/.32
        dr.ellipse((x-r,y-r,x+r,y+r),outline=white,width=4)
def duo(t):
    begin(bg(3).copy());brand(True)
    if t<4.2:
        mid(960,178,'一隻顧 Codex，一隻顧 Claude Code',70,white,10,1)
        mid(960,285,'戴上安全帽，表示 AI 正在工作。',39,ice,6)
    elif t<8.9:
        mid(960,177,'等你授權，點牠就切過去',73,white,10,1)
        mid(960,281,'看見紅色驚嘆號，點一下寵物，回到原本的 App。',38,ice,6)
    else:
        mid(960,180,'回覆來了！',84,white,10,1)
        mid(960,289,'牠會跳起來，撒一把彩紙。',39,ice,6)
    for i,name in enumerate(['Codex','Claude Code']):
        x=545+i*830
        floor=917
        st=t-.5-i*.79
        fin=t-(8.9+i*1.03)
        ask=i==0 and 4.2<=t<7.9
        act='idle' if st<0 else 'ask' if ask else 'work'
        if fin>=0:act='win' if fin<.82 else 'idle'
        pulse=(1-clamp(st/.65))*sin(max(st,0)*11)*30
        shadow(x,floor,634,178)
        pet(i,x,floor-pulse,596,fin if fin>=0 else t,act,False)
        mid(x,991,name,48,white,-2)
        if fin>=0:bubble(x,402,'Codex 回覆好了，請查收！' if i==0 else 'Claude Code 回好了喵，換你啦。',34,white,night,fin/.35)
        elif st>=0:status(x,388,('等你確認' if ask else '編輯中' if st>2 else '處理中'),'#FF615A' if ask else ice)
    dr.line((960,473,960,956),'#484980',2)
    if 5.9<t<8.25:
        # The window that asked comes forward; approval always happens there, never in the pet.
        y=478+640*(1-pop((t-5.9)/.42))+640*ease((t-7.95)/.28)
        if y<1075:
            rect(742,y+10,790,424,30,'#0A0C20');rect(742,y,790,424,30,'#FAFAFF');dotbar(786,y+42)
            mid(1137,y+40,'Codex',30,night,-2)
            dr.line((743,y+80,1531,y+80),'#D7D7EA',2)
            txt((794,y+140),'要執行這個指令嗎？',38)
            rect(794,y+185,686,82,18,'#E9E8F8');txt((824,y+225),'bash test.sh',34,night,-2)
            rect(1080,y+308,184,74,37,'#E3E3EF');mid(1172,y+343,'拒絕',32)
            rect(1286,y+308,194,74,37,'#33327F' if t>7.6 else indigo);mid(1383,y+343,'允許',32,white)
    if 4.6<t<8.25:
        a=ease((t-4.6)/.95);b=ease((t-6.55)/.85)
        x=1130+(560-1130)*a+(1392-560)*b;y=1010+(690-1010)*a+(832-690)*b
        click(x,y,t-5.68);click(x,y,t-7.55)
        cursor(x,y,1.13)
def pulls(t):
    begin(bg(4).copy());brand()
    tag(126,228,'GitHub PR')
    txt((119,362),'PR 有消息，',79,night,10,stroke=1)
    txt((119,473),'牠第一個告訴你。',79,night,10,stroke=1)
    done=2.6;merged=5.9
    state=0 if t<done else 1 if t<merged else 2
    for i in range(2):
        y=580+i*134
        rect(128,y,790,114,32,white)
        st=state if i==0 else 0
        col=['#8A93AB','#1F9D5F','#7A4FD0'][st]
        k=1+.35*max(0,1-abs(t-(done if st==1 else merged)-.12)/.14) if st else 1
        circle(190,y+57,25*k,col)
        if st==0:
            a=(t*300+i*90)%360
            dr.arc((178,y+45,202,y+69),a,a+250,white,5)
        else:dr.line([(179,y+57),(187,y+66),(202,y+48)],white,6,joint='curve')
        txt((242,y+54),['app #128','site #42'][i],38,night,-2)
        txt((880,y+55),[['檢查中','檢查通過','已合併'],['等待審查']*3][i][st],32,col,10,'rm')
    txt((137,905),'數字一直掛在身上，點一下就能查看。',36,'#4B4A78',10)
    circle(1400,560,379,'#C9C4FF')
    x=1385-220*(1-ease(t/.9))
    act='flag' if state==1 else 'win' if state==2 and t-merged<.82 else 'idle'
    pet(0,x,922,800,t-merged if act=='win' else t-done if act=='flag' else t,act)
    text=f'PR {1 if state==2 else 2}'
    col='#1F9D5F' if state==1 else '#64708A'
    w=wide(text,44,-8)+58
    k=1+.16*max(0,1-abs(t-(done if state<2 else merged)-.14)/.16)
    dr.rounded_rectangle((x+240-w*k/2,846-37*k,x+240+w*k/2,846+37*k),radius=round(37*k),fill=col,outline=white,width=5)
    mid(x+240,844,text,round(44*k),white,-8)
    if state==1:bubble(1385,176,'app #128 檢查通過了，可以合併。',38,night,white,(t-done)/.4,30)
    if state==2:bubble(1385,176,'app #128 合併了，辛苦啦！',38,night,white,(t-merged)/.4,30)
def morning(t):
    begin(bg(6).copy())
    rng=random.Random(5)
    for _ in range(95):
        x=rng.random()*2050;y=(rng.random()*1200+t*(820+260*rng.random()))%1200-60
        dr.line((x,y,x-9,y+38),'#8DB6E6',3)
    brand()
    tag(126,228,'今日簡報','#2F62B5')
    txt((119,362),'還沒出門，',79,night,10,stroke=1)
    txt((119,473),'牠先把傘撐好了。',79,night,10,stroke=1)
    for i,(k,v,c) in enumerate([('天氣','13°C · 有雨','#CFE4FF'),('行程','14:00 設計討論','#FFDFAC'),('待辦','整理提案素材','#CBEFD9')]):
        q=pop((t-.5-i*.3)/.45)
        x=128-960*(1-q);y=575+i*110
        rect(x,y,781,92,30,white)
        rect(x+20,y+17,112,58,20,c);mid(x+76,y+44,k,30)
        txt((x+164,y+44),v,36,night,10)
    pet(2,1415-220*(1-ease(t/.96)),942,860,t,'rain')
    if t>2.6:bubble(1330,150,'還有 10 分鐘 · 設計討論',42,night,white,(t-2.6)/.4,58)
def meter(x,y,name,v,c):
    txt((x-196,y),name,32)
    rect(x-108,y-14,238,28,14,white)
    if v>6:rect(x-108,y-14,238*v/100,28,14,c)
    txt((x+222,y),str(round(v)),32,night,-8,'rm')
def care(t):
    begin(bg(5).copy());brand()
    mid(960,190,'餓了餵點心，髒了洗個澡。',78,night,10,1)
    mid(960,296,'每隻都有自己愛吃的，忙起來忘了也不會生病。',37,'#735442',6)
    circle(520,640,290,'#FFDCA6');circle(1400,640,290,'#CFE6DC')
    pet(4,520,878,690,t,'feed')
    pet(5,1400,878,690,t-.15,'bath')
    meter(520,985,'飽足',52+30*ease((t-1.5)/2.6),'#F08A2C')
    meter(1400,985,'清潔',46+54*ease((t-1.3)/3),'#21BDB0')
def pals(t):
    begin(bg(7).copy());brand()
    mid(960,180,'相處久了，就成了好朋友。',78,night,10,1)
    five=t>=4
    for f,x in [(2,722),(1,1198)]:
        pet(f,x,842,640,t-4 if five else t,'five' if five else 'gift')
    if .35<t<2.2:bubble(610,330,'我摘了小花給你。',38,q=(t-.35)/.35,tail=30)
    if 2.55<t<4:bubble(1300,300,'才沒有很高興…謝謝喵。',38,q=(t-2.55)/.35,tail=-30)
    if 4.9<t<5.3:
        for a in range(10):
            r=50+300*(t-4.9);star(960+r*cos(a*pi/5),600+r*sin(a*pi/5),18*(1-(t-4.9)/.4),yellow if a%2 else '#FF8FB0')
    v=.08+.58*ease((t-.8)/4)
    rect(460,938,1000,22,11,white);rect(460,938,1000*v,22,11,'#E0456E')
    for i,name in enumerate(['剛認識','朋友','好友','摯友']):
        x=460+1000*[0,.2,.5,.8][i];on=v>=[0,.2,.5,.8][i]
        circle(x,949,20,'#E0456E' if on else '#E9C6D0');circle(x,949,8,white)
        mid(x,1008,name,32,night if on else '#A98791',10)
def whim(t):
    begin(bg(4).copy());brand()
    mid(960,180,'沒事的時候，內心戲很多。',78,night,10,1)
    circle(520,640,300,'#D3CCFF');circle(1400,640,300,'#FFE0B0')
    pet(2,520,890,760,t,'dream')
    pet(1,1400,878,690,t-.6,'crash')
    popped=t-5.2
    if 0<popped<.35:
        for a in range(8):
            r=40+230*popped;star(763+r*cos(a*pi/4),451+r*sin(a*pi/4),20*(1-popped/.35),white if a%2 else '#6FA8F5')
    k=ease((t-3.9)/1)
    if t>3.9:
        x=960-190*k;y=1000-540*k
        click(x,y,popped);cursor(x,y,1.13)
    if t>5.0:bubble(1400,300,'才沒有當機，是在測試你喵。',36,q=(t-5)/.35,tail=-20)
    mid(520,985,'夢到最近發生的事，點一下會破',36,night,10)
    mid(1400,985,'假裝當機，再偷看你一眼',36,night,10)
def finds(t):
    begin(bg(2).copy());brand()
    mid(960,180,'會挖寶收藏，朋友也會來探班。',78,night,10,1)
    pet(4,600,945,720,t,'dig')
    if 3.9<t<6.8:bubble(600,300,'又找到一個瓶蓋！',40,q=(t-3.9)/.35,tail=20)
    # The visitor's picture ends at the screen edge, exactly like its window.
    pet(5,W-400,930,800,t-.5,'visit',False)
    if 1.9<t<5:bubble(1390,318,'慢慢喝，我也慢慢走回去。',40,q=(t-1.9)/.35,tail=150)
def trip(t):
    begin(bg(6).copy());brand()
    txt((119,300),'你離開太久，',79,night,10,stroke=1)
    txt((119,411),'牠就自己去旅行。',79,night,10,stroke=1)
    txt((124,520),'回來時帶一張明信片，收進小屋的相簿。',36,'#37507E',10)
    pet(3,500-260*(1-ease(t/.9)),1010,600,t,'card')
    for i in (3,2,1,0):
        q=pop((t-.9-(3-i)*.35)/.55)
        if q<=0:continue
        a=Image.open(D/f'card-{i}.png').convert('RGBA')
        w=[560,400,400,400][i]
        a=a.resize((w,round(a.height*w/a.width)),Image.Resampling.LANCZOS).rotate([-3,6,-7,5][i],Image.Resampling.BICUBIC,expand=True)
        x,y=[(1330,600),(1660,330),(1040,330),(1690,830)][i]
        x+=1100*(1-q)
        shade_=Image.new('L',a.size,0);shade_.paste(70,(0,0),a.getchannel('A'))
        im.paste((40,60,110),(round(x-a.width/2)+8,round(y-a.height/2)+14),shade_)
        im.paste(a,(round(x-a.width/2),round(y-a.height/2)),a)
def memory(t):
    begin(bg(1).copy());brand()
    mid(960,180,'說過的事牠記得，碎念還會五種語言。',70,night,10,1)
    mid(960,284,'也能選用 Claude 或本機模型，陪你多聊幾句。',37,'#4B4A78',6)
    pet(3,520,940,600,t,'idle')
    pet(6,1390,940,600,t+.4,'idle')
    if t<2.5:
        s='記住 我喜歡熱拿鐵'
        n=int(clamp((t-.45)/1.3)*len(s))
        rect(200,378,640,92,28,white,indigo,3)
        txt((234,422),s[:n],36,night,10)
        if int(t*3)%2==0 or 0<n<len(s):
            x=240+wide(s[:n],36);dr.line((x,402,x,446),indigo,4)
    else:bubble(520,424,'記住了「我喜歡熱拿鐵」。',38,q=(t-2.5)/.35,tail=20)
    lines=['吼！小小聲的那種。','Roar! A tiny one.','がおー！小声でね。','吼！小小声的那种。','어흥! 작게 말이야.']
    k=min(4,int(max(0,t-.6)/1.05))
    if t>.6:bubble(1390,424,lines[k],42,indigo,white,(t-.6-k*1.05)/.25 if t<5.9 else 1,-20)
def meet(t):
    begin(bg(7).copy());brand()
    tag(126,258,'新夥伴','#8A3A55')
    txt((119,392),'這位是緋音。',84,night,10,stroke=1)
    for i,s in enumerate(['寵物回報工作，','她陪你聊天、看天氣、記行程。']):
        txt((124,520+62*i),s,42,'#6B4358',10)
    txt((124,700),'嘴硬，心軟，還會跟你頂嘴。',36,'#8A6276',6)
    circle(1390,600,400,'#FFC3D3')
    akane('meet',1390+260*(1-ease(t/.8)),1030,850,t)
    if .5<t<3.8:says(1390,130,'早安。我可沒有特地等你喔。',40,(t-.5)/.35,20)
    if t>4:says(1390,130,'記得帶傘。…才不是擔心你。',40,(t-4)/.35,20)
def voice(t):
    begin(bg(3).copy());brand(True)
    txt((119,300),'她真的會說話，',79,white,10,stroke=1)
    txt((119,411),'中文、日文都行。',79,white,10,stroke=1)
    txt((124,520),'聲音在你的 Mac 上產生，不用連網。',37,ice,6)
    ja=ease((t-4.55)/.2)
    rect(124,620,560,96,48,'#2B2F66');rect(132+276*ja,628,268,80,40,'#C0486B')
    mid(266,666,'中文',36,white);mid(542,666,'日本語',36,white)
    if t>5:txt((130,770),'日文語音，中文字幕',32,'#B9BCE8',6)
    akane('voice',1390,1030,850,t,False)
    if 1<t<4.4:says(1390,130,'你終於想起我了？我才沒有在等你。',38,(t-1)/.35,20)
    if t>5:says(1390,130,'你終於想起我了？我才沒有在等你。',38,(t-5)/.35,20)
    for i,(at,n) in enumerate([(1,length(0)),(5,length(1))]):
        if at<t<at+n:
            for k in range(7):
                h=14+44*abs(sin(t*9+k*1.3))*sin(pi*(k+1)/8);rect(140+k*26,870-h/2,14,h,7,'#FF9DB6')
    if 3.6<t<5.3:
        k=ease((t-3.6)/.8);x=760+(560-760)*k;y=960+(690-960)*k
        click(x,y,t-4.5);cursor(x,y,1.13)
def visit(t):
    begin(bg(5).copy());brand()
    mid(960,190,'閒下來，她會去找寵物玩。',78,night,10,1)
    h=760;w=h*2/3;stop=800+w*.33
    circle(860,690,300,'#FFDCA6')
    pet(1,800,945,288,t)
    akane('visit',stop+h*.85*5.5/6*max(0,2.2-t),1000-h*.0365,h,t)
    if 2.2<t<4.3:says(1130,420,'過來，你頭上沾到灰塵了…才不是想摸你。',36,(t-2.2)/.35,-90)
    if 4.4<t<6:bubble(600,600,'再摸一下嘛！',36,q=(t-4.4)/.35,tail=110)
    if t>6:says(1130,420,'…就、就一下。不准告訴別人。',36,(t-6)/.35,-90)
    if t>3:
        for i in range(3):
            u=((t-3)*.6+i/3)%1;star(700-30*i+14*sin(t*3+i),760-150*u,17*(1-u),'#FF7FA0')
def gown(t):
    begin(bg(0).copy());brand(True)
    txt((119,392),'今晚，換上星夜禮服。',84,white,10,stroke=1)
    txt((124,512),'日常服與禮服，右鍵就能換裝。',40,ice,6)
    for j,(x,y) in enumerate([(975,240),(1710,250),(1080,725),(1784,560),(620,690)]):star(x,y+10*sin(t*2+j),24+9*sin(4*t+j),ice if j%2 else yellow)
    h=850;akane('gown',1380+h*.85*5.5/6*max(0,2.2-t),1030,h,t)
    if t>2.3:says(1380,130,'你認真的樣子…還、還可以啦。',40,(t-2.3)/.35,20)
def end(t):
    begin(bg(3).copy())
    mid(960,238,'M-01',176,white,-8)
    mid(960,410,'你的 AI 桌面夥伴',65,ice,10,1)
    for i,f in enumerate([4,2,1,0,3,5,6]):
        x=160+i*222
        y=935+550*(1-pop((t-abs(i-3)*.1)/.6))
        shadow(x,y,270,150)
        pet(f,x,y,316+50*(f==0),t+.68*i,sh=False)
    for i,(x,y) in enumerate([(480,351),(1441,180),(123,560),(1500,470)]):star(x,y,32+9*sin(5*t+i),[yellow,ice][i%2])
    akane('bye',1752+500*(1-ease((t-.5)/.6)),955,560,t)
SCENES=[(0,intro),(4,cast),(10,desk),(15,duo),(27,pulls),(36,morning),(42,care),(48,pals),(54,whim),(61,finds),(68,trip),(74,memory),(80,meet),(88,voice),(98,visit),(106,gown),(112,end)]
LENGTH=116
def frame(n):
    t=n/30
    at,scene=[x for x in SCENES if x[0]<=t][-1]
    scene(t-at)
    for i,(e,_) in enumerate(SCENES[1:]):
        a=t-e
        if abs(a)<.25:
            x=-1500+4920*((a+.25)/.5)
            dr.polygon([(x-1420,0),(x+1130,0),(x+1420,H),(x-1130,H)],fill=yellow if i%2 else ice)
    if t>LENGTH-.5:return Image.blend(im,Image.new('RGB',(W,H),night),ease((t-LENGTH+.5)/.47))
    return im
if __name__=='__main__':
    if len(sys.argv)==2:
        times=[2.3,8.4,12.4,17.5,21.6,24.4,28.8,31.6,34.2,39.8,45,49.6,53.1,56,59.5,60.6,63.4,66.2,71,73.5,76,78.2,82,86.5,90.5,95.5,99,103,105.5,107,110.5,115]
        sheet=Image.new('RGB',(1920,360*((len(times)+2)//3)))
        for i,t in enumerate(times):
            a=frame(round(t*30))
            sheet.paste(a.resize((640,360)),((i%3)*640,i//3*360))
            if i==0:a.save(T/'poster.jpg',quality=95)
        sheet.save(T/'sheet.jpg',quality=94)
    else:
        a,b=map(int,sys.argv[2:4])
        proc=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1920x1080','-r','30','-i','-','-c:v','libx264','-threads','2','-preset','veryfast','-crf','16','-pix_fmt','yuv420p','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-vf','scale=out_color_matrix=bt709',str(T/f'clip{a}.mp4')],stdin=subprocess.PIPE)
        for n in range(a,b):proc.stdin.write(frame(n).tobytes())
        proc.stdin.close()
        assert proc.wait()==0
