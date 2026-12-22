"""Generate 1080p product film from M-01's animated SceneKit passes."""
from PIL import Image,ImageDraw,ImageFont,ImageColor,ImageFilter
from math import sin,cos,pi,exp
import numpy as np,glob,sys,subprocess,os,functools,random
from pathlib import Path
W,H=1920,1080
T=Path(sys.argv[1])
D=T/'sprites'
night='#10142E';white='#FFFFFF';ice='#A1F5FF';yellow='#FFE580';indigo='#4A45C8';paper='#F7F6F2'
ping=glob.glob('/System/Library/AssetsV2/*Font*/*/AssetData/PingFang.ttc')[0]
avenir='/System/Library/Fonts/Avenir Next.ttc'
cache=functools.lru_cache
@cache(160)
def font(size,style):
    return ImageFont.truetype(avenir if style<0 else ping,size,index=-style if style<0 else style)
def txt(pos,s,size,color=night,style=10,anchor='lm',stroke=0):
    x,y=pos
    dr.text((round(x),round(y)),s,fill=color,font=font(size,style),anchor=anchor,stroke_width=stroke)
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
    w=font(size,10).getlength(s)+78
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
    ('#B9E9F2','#E0EAFF','#EBFAFD',.68,.54)][i]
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
def pet(f,x,floor,w,t,act='idle',sh=True):
    count={'idle':120,'walk':60,'win':30,'ask':60,'work':60}[act]
    index=int(t*30+.01)%count
    w=max(2,round(w))
    if sh:shadow(x,floor,int(w*.83))
    a=Image.open(D/f'{f}-{act}-{index}.png').convert('RGBA')
    if w!=a.width:a=a.resize((w,w),Image.Resampling.BICUBIC)
    im.paste(a,(round(x-w*.5),round(floor-w*(.852 if f==0 else .808))),a)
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
    for i,(name,note,c) in enumerate(zip(['M-01','橘子','棉花','墨墨'],['維修機器人','虎斑貓','垂耳兔','耳機企鵝'],['#C4CCFF','#FFDEAA','#FFCFE0','#A9E7DF'])):
        x=306+436*i
        y=329+740*(1-pop((t-i*.14)/.64))
        active=ease((t-.72-i*.83)/.2)*(1-ease((t-1.43-i*.83)/.19))
        y-=26*active
        if y>1070:continue
        rect(x-202,y,404,630,61,c)
        if active>.4:star(x+130,y+86,35*active,white)
        pet(i,x,y+378,410+39*active,t+i*.59,'idle')
        mid(x,y+473,name,62,night,-8 if i==0 else 10)
        mid(x,y+552,note,34,night,6)
def desk(t):
    begin(bg(2).copy())
    rect(0,0,W,56,0,'#EDF1FF')
    txt((51,27),'M-01     檔案     編輯     顯示     視窗',23)
    txt((1862,28),'星期二    10:24',23,night,6,'rm')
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
def duo(t):
    begin(bg(3).copy());brand(True)
    if t<6:
        mid(960,178,'一隻顧 Codex，一隻顧 Claude Code',70,white,10,1)
        mid(960,285,'戴上安全帽，表示 AI 正在工作。',39,ice,6)
    elif t<8.84:
        mid(960,177,'等你授權，牠會提醒你',73,white,10,1)
        mid(960,281,'看見紅色驚嘆號，就回到原本的工具確認。',38,ice,6)
    else:
        mid(960,180,'回覆來了！',84,white,10,1)
        mid(960,289,'牠會跳起來，撒一把彩紙。',39,ice,6)
    for i,name in enumerate(['Codex','Claude Code']):
        x=545+i*830
        floor=917
        st=t-.5-i*.79
        fin=t-(8.84+i*1.03)
        ask=i==0 and 6<=t<8.84
        act='idle' if st<0 else 'ask' if ask else 'work'
        if fin>=0:act='win' if fin<.82 else 'idle'
        pulse=(1-clamp(st/.65))*sin(max(st,0)*11)*30
        shadow(x,floor,634,178)
        pet(i,x,floor-pulse,596,fin if fin>=0 else t,act,False)
        mid(x,991,name,48,white,-2)
        if fin>=0:bubble(x,402,'Codex 回覆好了，請查收！' if i==0 else 'Claude Code 回好了喵！',34,white,night,fin/.35)
        elif st>=0:status(x,388,('等你確認' if ask else '編輯中' if st>2 else '處理中'),'#FF615A' if ask else ice)
    dr.line((960,473,960,956),'#484980',2)
def agenda(t):
    begin(bg(5).copy());brand()
    tag(126,228,'行事曆提醒','#9A4B29')
    txt((119,372),'再忙，也別忘了',79,night,10,stroke=1)
    txt((119,483),'下一場會議。',79,night,10,stroke=1)
    rect(128,628,781,194,38,white)
    rect(165,666,116,116,26,'#FFDFAC')
    mid(223,725,'22',54,night,-8)
    txt((323,695),'設計討論',42)
    txt((324,764),'14:00 – 14:30',32,'#5D5566',-2)
    txt((137,907),'開啟行事曆權限後，提前 10 分鐘提醒。',33,'#735442',6)
    circle(1393,555,379,'#FFC478')
    pet(2,1415-220*(1-ease(t/.96)),912,827,t,'walk' if t<1 else 'idle')
    if t>1.19:bubble(1374,231,'還有 10 分鐘 · 設計討論',42,night,white,(t-1.19)/.4,58)
    for i in range(2):star(1053+711*i,644-238*i,33+7*sin(4*t),white)
def cozy(t):
    begin(bg(6).copy());brand()
    mid(960,201,'偶爾，也聽牠們碎念幾句。',75,night,10,1)
    for i,(f,s) in enumerate([(1,'鍵盤還熱嗎？想躺。'),(3,'噓…副歌來了。')]):
        x=550+i*837
        pet(f,x,931,669,t+.34*i,'idle')
        if t>i*1.97+.28:bubble(x,386,s,42,night,white,(t-i*1.97-.28)/.45,0)
    for j in range(4):
        x=1690+54*sin(t*2+j)
        if t>2+j*.38:
            y=670-105*((t-2-j*.38)%2.3)
            circle(x,y,10,indigo);dr.line((x+8,y,x+8,y-40,x+26,y-32),indigo,6)
def end(t):
    begin(bg(3).copy())
    mid(960,238,'M-01',176,white,-8)
    mid(960,410,'你的 AI 桌面夥伴',65,ice,10,1)
    for i,f in enumerate([2,0,1,3]):
        x=352+i*405
        y=935+550*(1-pop((t-i*.09)/.6))
        shadow(x,y,398,150)
        pet(f,x,y,470+43*(f==0),t+.68*i,sh=False)
    for i,(x,y) in enumerate([(480,351),(1441,180),(123,747),(1760,600)]):star(x,y,32+9*sin(5*t+i),[yellow,ice][i%2])
def frame(n):
    t=n/30
    if t<4:intro(t)
    elif t<9:cast(t-4)
    elif t<14:desk(t-9)
    elif t<26:duo(t-14)
    elif t<31:agenda(t-26)
    elif t<36:cozy(t-31)
    else:end(t-36)
    for e in [4,9,14,26,31,36]:
        a=t-e
        if abs(a)<.25:
            x=-1500+4920*((a+.25)/.5)
            dr.polygon([(x-1420,0),(x+1130,0),(x+1420,H),(x-1130,H)],fill=ice if e in [14,36,4] else yellow)
    if t>39.5:return Image.blend(im,Image.new('RGB',(W,H),night),ease((t-39.5)/.47))
    return im
if __name__=='__main__':
    if len(sys.argv)==2:
        sheet=Image.new('RGB',(1440,5*405))
        for i,t in enumerate([2.3,7,10.7,13.31,17.3,21.1,24.3,29,34,38.5]):
            a=frame(round(t*30))
            sheet.paste(a.resize((720,405)),((i%2)*720,i//2*405))
            if i==0:a.save(T/'poster.jpg',quality=95)
        sheet.save(T/'sheet.jpg',quality=94)
    else:
        a,b=map(int,sys.argv[2:4])
        proc=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1920x1080','-r','30','-i','-','-c:v','libx264','-threads','3','-preset','veryfast','-crf','16','-pix_fmt','yuv420p','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-vf','scale=out_color_matrix=bt709',str(T/f'clip{a}.mp4')],stdin=subprocess.PIPE)
        for n in range(a,b):proc.stdin.write(frame(n).tobytes())
        proc.stdin.close()
        assert proc.wait()==0
