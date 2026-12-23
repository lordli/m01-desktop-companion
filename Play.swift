import Cocoa
import SceneKit

enum Pastime:String,CaseIterable {
    case stretch="伸懶腰", yawn="打呵欠", coffee="喝咖啡", nap="打瞌睡", ball="玩球", treasure="開寶箱", feed="吃點心", bath="洗澡", crash="裝當機", dig="挖寶"
    var duration:Double {
        switch self {
        case .nap:return 12
        case .ball,.feed,.bath:return 7
        case .coffee,.treasure:return 6
        case .dig:return 8
        case .crash:return 5
        default:return 4
        }
    }
}
enum Duo:String,CaseIterable {
    case chat="聊天", chase="追逐", five="擊掌", rest="一起睡覺", gift="送禮", comfort="安慰", wrestle="打鬧"
    var duration:Double {self == .rest ? 14:self == .chat ? 15.5:8}
}
extension Friend {
    var trait:String {["精準好奇","傲嬌愛玩","溫柔慢熟","節奏控","活力十足","慢條斯理","愛冒險"][rawValue]}
    var favorite:Pastime {[Pastime.treasure,.ball,.nap,.stretch,.ball,.nap,.treasure][rawValue]}
    var pace:Double {[1.0,1.22,0.82,1.1,1.3,0.75,1.12][rawValue]}
    func banter(_ game:Duo,_ answer:Bool)->String {
        let lines:[[String]]
        switch game {
        case .chat:lines=[["發現一顆亮點，你看到了嗎？","掃描完畢，一切正常！"],["鍵盤暖暖的，要來躺嗎？","我才沒有偷懶喵。"],["要不要一起休息一下？","好呀，我把耳朵借給你。"],["聽，風扇也有節拍！","收到，幫你配個鼓點。"],["要去散步嗎？","我跟著你，汪！"],["分你半根竹子。","我坐在旁邊陪你。"],["去桌角探險吧！","吼，我來帶路。"]]
        case .chase:lines=[["啟動追蹤模式！","引擎全開！"],["追得到我的尾巴嗎？","等我一下喵！"],["我們小跑一圈吧。","等等我的長耳朵。"],["跟著節拍跑！","滑壘也算吧？"],["跑得贏我嗎？","汪！快追上了！"],["我用滾的比較快。","慢一點，等我！"],["小恐龍出發！","我的尾巴跟上啦。"]]
        case .five:lines=[["同步成功，擊個掌！","能量同步完成！"],["來碰個肉球！","啪！不准捏喵。"],["把手給我，好嗎？","接住你的好心情了。"],["來，拍在重拍上！","啪！剛好合拍。"],["碰一下爪子！","汪！好搭檔。"],["來個慢動作擊掌。","軟綿綿的一掌。"],["探險隊集合！","收到！小爪出擊。"]]
        case .rest:lines=[["進入雙人省電模式。","充電中…"],["分你半張墊子喵。","呼嚕嚕…"],["靠在一起暖一點。","好夢，晚點見。"],["播首搖籃曲吧。","音量調到最小了。"],["我幫你守門。","我也有點睏了。"],["睡墊分你一半。","靠在一起睡吧。"],["找個山洞午睡吧。","尾巴也收好了。"]]
        case .gift:lines=[["這是保養用的亮晶晶螺絲。","收下了，會好好保管。"],["剛好多一份，給你喵。","才沒有很高興…謝謝喵。"],["我摘了小花給你。","好香，我會放在枕邊。"],["送你一首歌的唱片！","今晚就來循環播放。"],["我最喜歡的球給你！","真的嗎？汪！謝謝！"],["留了最嫩的竹子給你。","慢慢吃，才不浪費。"],["這是探險撿到的寶石！","哇，放進寶物箱！"]]
        case .comfort:lines=[["偵測到低落，啟動陪伴。","系統回溫中，謝謝。"],["借你靠一下，就一下喵。","…再靠久一點也可以。"],["沒關係，我在這裡。","有你在，好多了。"],["放首慢歌陪你。","心跳跟上節拍了。"],["我陪你！我哪都不去！","汪…尾巴又想搖了。"],["來，抱一下再說。","暖暖的，不想動了。"],["隊友累了就休息！","休息好再出發，吼。"]]
        case .wrestle:lines=[["碰撞測試，開始！","防護罩開啟！"],["看我的貓貓拳！","躲開了喵！"],["輕輕推一下喔。","呀，換我推你。"],["對決要配鼓點！","咚！接招！"],["來玩！來玩！汪！","抓到你了，汪！"],["用肚子推你。","彈回去了…呵呵。"],["恐龍對決，吼！","小爪防禦！"]]
        }
        let line=lines[rawValue][answer ? 1:0]
        return L(line)
    }
}

// The prop rig is a sibling of the character so costume changes leave it intact.
final class Playground {
    var action:Pastime?
    var began=0.0, next=uptime()+21, engaged=uptime()
    var game=Duo.chat, requested:Duo?
    var cycle=0
    let cup=SCNNode(), mat=SCNNode(), ball=SCNNode(), chest=SCNNode(), lid=SCNNode()
    let mouth=SCNNode(), flash=SCNNode()
    let bowl=SCNNode(), food=SCNNode(), tub=SCNNode(), present=SCNNode(), umbrella=SCNNode(), lamp=SCNNode()
    var bubbles=[SCNNode](), served:Friend?, signs=[GitHub.Kind:SCNNode]()
    var steam=[SCNNode](), gems=[SCNNode]()
    let ballOfWait=SCNNode(), mound=SCNNode(), flower=SCNNode(), dream=SCNNode(), vision=SCNNode(), card=SCNNode()
    var specks=[SCNNode](), found=0, dugAt = -1.0, dreaming="", popped=0.0
    func build(_ bot:Bot){
        for n in [cup,mat,ball,chest,mouth,flash] {bot.stage.rootNode.addChildNode(n);n.isHidden=true}
        buildWorld(bot)
        buildSigns(bot)
        buildWhimsy(bot)
        let mint=NSColor(red:0.13,green:0.74,blue:0.69,alpha:1)
        let gold=NSColor(red:1,green:0.72,blue:0.15,alpha:1)
        let plum=NSColor(red:0.33,green:0.22,blue:0.55,alpha:1)
        part(cup,SCNCylinder(radius:0.34,height:0.57),V(),mint)
        part(cup,SCNTorus(ringRadius:0.318,pipeRadius:0.04),V(0,0.28,0))
        part(cup,SCNCylinder(radius:0.29,height:0.02),V(0,0.27,0),.brown)
        part(cup,SCNTorus(ringRadius:0.17,pipeRadius:0.055),V(0.37,0,0),mint).eulerAngles.x = .pi/2
        part(cup,SCNSphere(radius:0.107),V(0,0,0.32),gold)
        for _ in 0..<3 {steam.append(part(cup,SCNSphere(radius:0.066),V()))}
        mat.position=V(0,-1.56,0)
        part(mat,box(3.78,0.24,2.55,0.12),V(),plum)
        part(mat,box(3.57,0.20,2.35,0.10),V(0,0.10,0),mint)
        for x:CGFloat in [-1.48,-1.21,1.21,1.48] {part(mat,box(0.11,0.025,1.98,0.01),V(x,0.20,0),snow)}
        part(ball,SCNSphere(radius:0.37),V(),.systemPink)
        for angle:CGFloat in [0,.pi/2] {part(ball,SCNTorus(ringRadius:0.357,pipeRadius:0.028),V(),gold).eulerAngles.x=angle}
        chest.position=V(0,-1.13,1.24)
        part(chest,box(1.48,0.71,0.80,0.10),V(),plum)
        chest.addChildNode(lid)
        lid.position=V(0,0.35,-0.4)
        part(lid,box(1.49,0.33,0.81,0.12),V(0,0.16,0.4),copper)
        for x:CGFloat in [-0.54,0.54] {
            part(chest,box(0.13,0.72,0.84,0.04),V(x,0,0),gold)
            part(lid,box(0.14,0.35,0.86,0.06),V(x,0.16,0.4),gold)
        }
        part(chest,box(0.3,0.32,0.09,0.05),V(0,0.25,0.43),gold)
        part(chest,SCNSphere(radius:0.065),V(0,0.25,0.47),ink)
        for i in 0..<7 {gems.append(part(chest,box(0.15,0.15,0.15,0.03),V(),i%2==0 ? gold:cyan))}
        part(mouth,SCNSphere(radius:1),V(),ink)
        for i in 0..<6 {
            let a=CGFloat(i)*CGFloat.pi/3
            part(flash,box(0.07,0.23,0.07,0.03),V(-sin(a)*0.4,cos(a)*0.4,0),gold).eulerAngles.z=a
        }
    }
    func clear(){
        for node in [cup,mat,ball,chest,mouth,flash,bowl,food,tub,present,ballOfWait,mound,flower,card]+Array(signs.values) where !node.isHidden {node.isHidden=true}
    }
    func begin(_ choice:Pastime,_ t:Double,calm:Double=1){
        action=choice
        began=t
        next=t+choice.duration+Double.random(in:32...68)*calm
    }
    func paint(_ b:Bot,_ choice:Pastime,_ u:Double){
        let edge:Double=min(1.0,min(u,1.0-u)*5.0)
        let ease:Double=sin(Double.pi*0.5*edge)
        let wave=sin(u*Double.pi*2)
        let robot=b.friend == .robot
        b.base.eulerAngles.y *= 1-ease
        b.head.eulerAngles.y *= 1-ease
        switch choice {
        case .stretch:
            b.head.position.y+=0.17*ease
            b.head.eulerAngles.x-=0.4*ease
            b.base.eulerAngles.z+=0.14*wave*ease
            for (i,arm) in b.arms.enumerated(){arm.eulerAngles.z+=(i==0 ? -1:1)*1.98*ease}
        case .yawn:
            b.head.eulerAngles.x = -0.32*ease
            b.head.eulerAngles.z *= 1-ease
            mouth.isHidden=false
            if mouth.parent !== b.head {b.head.addChildNode(mouth)}
            mouth.position=b.friend == .dino ? V(0,-0.38,1.27):V(0,robot ? -0.26:-0.345,robot ? 0.91:1.067)
            mouth.scale=V(0.11*ease,0.14*ease,0.066*ease)
            if robot {mouth.childNodes.first?.geometry?.firstMaterial?.diffuse.contents=cyan}
            else {mouth.childNodes.first?.geometry?.firstMaterial?.diffuse.contents=ink}
        case .nap:
            mat.isHidden=false
            mat.scale=V(ease,1,ease)
            b.head.position.y-=ease*(0.24+0.035*wave)
            b.head.eulerAngles.x=0.33*ease
            b.head.eulerAngles.z=0.25*ease
        case .coffee:
            cup.isHidden=false
            cup.scale=V(ease,ease,ease)
            let sip=sin(.pi*min(1,max(0,(u-0.12)/0.76)))
            cup.position=V(1.34-0.99*sip,-0.96+(robot ? 1.29:0.76)*sip,1.29)
            cup.eulerAngles.z=0.40*sip
            b.head.eulerAngles.x=0.12*ease
            if let arm=b.arms.last {
                // Aim the palm at the handle as the cup rises.
                let dx=cup.position.x+0.37-arm.position.x
                let dy=cup.position.y+0.14*sip-arm.position.y
                let dz=cup.position.z-arm.position.z
                let length=hypot(hypot(dx,dy),dz)
                arm.eulerAngles=V(-atan2(dz,hypot(dx,dy)),0,atan2(dx,-dy))
                arm.scale.y=length/(robot ? 0.78:0.73)
            }
            for (i,s) in steam.enumerated(){
                let h=(u*4+Double(i)/3).truncatingRemainder(dividingBy:1)
                s.position=V(0.12*sin(9*h),0.38+h*0.65,0)
                s.opacity=1-h
            }
        case .ball:
            ball.isHidden=false
            let f=(u*4).truncatingRemainder(dividingBy:1)
            ball.position=V(1.55*cos(u*4*Double.pi),-1.14+4*f*(1-f)*1.13,1.29)
            ball.scale=V(ease,ease,ease)
            ball.eulerAngles.z = -ball.position.x/0.37
            b.head.eulerAngles.y=ball.position.x*0.29
            b.head.eulerAngles.x=0.15-ball.position.y*0.14
            for (i,arm) in b.arms.enumerated(){arm.eulerAngles.x = -max(0,(i==0 ? -1:1)*ball.position.x-0.72)*ease}
        case .feed:eat(b,u,ease)
        case .bath:wash(b,u,ease)
        case .crash:crash(b,u)
        case .dig:dig(b,u,ease)
        case .treasure:
            chest.isHidden=false
            chest.scale=V(ease,ease,ease)
            let open=min(1,max(0,min(u-0.21,0.82-u)*7))
            lid.eulerAngles.x = -1.83*open
            b.head.eulerAngles.x=0.32*ease
            for (i,g) in gems.enumerated(){
                let h=(u*3+Double(i)/7).truncatingRemainder(dividingBy:1)
                g.position=V((Double(i)-3)*(0.15+0.35*h),0.4+1.40*h,0.3)
                g.eulerAngles=V(h*7,h*5,h*9)
                g.opacity=open*sin(.pi*h)
            }
        }
        if [.stretch,.nap,.yawn].contains(choice) {for eye in b.eyes {eye.scale.y=min(eye.scale.y,1-0.93*ease)}}
    }
}

extension Controller {
    func feeling(_ t:Double)->Mood {
        if mode == .sleep {return .dreaming}
        if mode == .home && tasks.active.isEmpty {return .home}
        if tasks.active.values.contains(where:{$0.phase == .ask || $0.phase == .error}) {return .worried}
        if !tasks.active.isEmpty {return .focused}
        if play.action == .nap || play.action == .yawn || (runtime.meetSide != 0 && primary.play.game == .rest) {return .tired}
        if runtime.meetSide != 0 || play.action == .ball || play.action == .treasure || play.action == .dig {return .excited}
        if t<cheer || t<runtime.delighted {return .happy}
        if let lasting=Emotion.of(bot.friend).mood(drowsy:drowsy) {return lasting}
        if t-play.engaged>120/bot.friend.pace {return .bored}
        return .curious
    }
    var freeToPlay:Bool {
        !runtime.quiet && pet.isVisible && bot.grab==nil && tasks.active.isEmpty && tasks.pending.isEmpty &&
        deadline==nil && !motion.active && motion.touch<=uptime() && !showingAlert
    }
    func performPlay(_ choice:Pastime){
        guard freeToPlay else{return}
        if runtime.meetSide != 0 {primary.endMeeting(uptime())}
        if mode != .roam {mode = .stay}
        play.engaged=uptime()
        play.begin(choice,uptime(),calm:bot.friend.nature.calm)
        if choice == .feed || choice == .bath {tend(choice);feel(.pat)}
        else if choice != .nap {feel(.play)}
    }
    func playTogether(_ game:Duo){
        guard let other=partner,freeToPlay,other.freeToPlay,pet.screen==other.pet.screen,!prefs.bool(forKey:"noSocial") else{return}
        endMeeting(uptime())
        play.requested=game
        meetNow()
    }
    @objc func choosePlay(_ item:NSMenuItem){
        if let choice=Pastime(rawValue:item.command) {performPlay(choice)}
        else if let game=Duo(rawValue:item.command) {
            if primary.partner==nil || prefs.bool(forKey:"noSocial") {primary.meetNow()}
            else {primary.playTogether(game)}
        }
    }
    func setupPlay(){
        let choices=NSMenu()
        menu.addItem(withTitle:"動作與道具",action:nil,keyEquivalent:"").submenu=choices
        for choice in Pastime.allCases {choices.addItem(withTitle:choice.rawValue,action:#selector(choosePlay(_:)),keyEquivalent:"").target=self}
        if !secondary {
            menu.addItem(withTitle:"邀請夥伴探班",action:#selector(invite),keyEquivalent:"").target=self
            let games=NSMenu()
            menu.addItem(withTitle:"雙寵互動",action:nil,keyEquivalent:"").submenu=games
            for game in Duo.allCases {games.addItem(withTitle:game.rawValue,action:#selector(choosePlay(_:)),keyEquivalent:"").target=self}
        }
        play.build(bot)
    }
    func planPlay(_ t:Double){
        guard freeToPlay,runtime.meetSide==0,mode == .stay || mode == .roam else{
            play.action=nil
            play.next=max(play.next,t+8)
            return
        }
        if let a=play.action,t-play.began>=a.duration {play.action=nil;finished(a);if a == .nap {feel(.nap)}}
        if play.action==nil,t>=play.next,!runtime.motion,!prefs.bool(forKey:"noIdlePlay") {
            let hour=Calendar.current.component(.hour,from:Date())
            let feelings=mood
            let options:[Pastime]=feelings == .tired || drowsy ? [.nap,.yawn,.stretch]:feelings == .happy || feelings == .cuddly ? [bot.friend.favorite,.ball,.treasure,.coffee]:[bot.friend.favorite,.stretch,hour<6 || hour>=22 ? .yawn:.coffee,.ball,.nap,.treasure,.yawn]
            let day=primary.life.day
            let surprise=Whimsy.on && !drowsy ? Whimsy.pick(.random(in:0..<1),pranks:Whimsy.count("crash",day),digs:Whimsy.count("dig",day)):nil
            if let surprise {Whimsy.add(surprise == .crash ? "crash":"dig",day)}
            play.begin(surprise ?? options[play.cycle%options.count],t,calm:bot.friend.nature.calm)
            play.cycle+=1
        }
        if play.action != nil {
            target=CGPoint(x:pet.frame.midX,y:pet.frame.midY)
            nextWalk=t+0.4
        }
    }
    func animatePlay(_ t:Double){
        play.clear()
        for (i,arm) in bot.arms.enumerated(){
            arm.eulerAngles=V(0,0,(i==0 ? -1.0:1.0)*0.35)
            arm.scale=V(1,1,1)
            arm.isHidden=bot.friend == .robot
        }
        surroundings(ambience(),t)
        dream(t)
        if runtime.quiet || mode == .sleep {return}
        let emotion=feeling(t)
        switch emotion {
        case .worried:bot.head.eulerAngles.z+=0.11*sin(t*5)
        case .bored:bot.head.eulerAngles.x+=0.22;bot.head.eulerAngles.y+=0.27*sin(t*1.6)
        case .excited:bot.head.position.y+=0.06*abs(sin(t*6))
        case .happy:bot.head.eulerAngles.z+=0.08*sin(t*bot.friend.pace*6)
        case .tired:
            bot.head.eulerAngles.x+=0.16+0.05*sin(t*1.1)
            for eye in bot.eyes {eye.scale.y=min(eye.scale.y,0.45)}
        case .lonely:bot.head.eulerAngles.x+=0.18;bot.head.eulerAngles.y*=1.6;bot.head.eulerAngles.z+=0.07*sin(t*0.9)
        case .cuddly:bot.head.eulerAngles.z+=0.17*sin(t*2);bot.base.eulerAngles.z+=0.05*sin(t*2)
        default:break
        }
        if let a=play.action {
            for arm in bot.arms {arm.isHidden=false}
            play.paint(bot,a,min(1,max(0,(t-play.began)/a.duration)))
        }else if runtime.meetSide != 0 && primary.runtime.metAt>0 {
            let dt=t-primary.runtime.metAt
            switch primary.play.game {
            case .rest:play.paint(bot,.nap,min(1,dt/Duo.rest.duration))
            case .five:
                let side = -runtime.meetSide
                let lift=min(1,max(0,1.7-abs(dt-3.8)*1.7))
                let arm=bot.arms[side<0 ? 0:1]
                bot.base.eulerAngles.y=0
                bot.base.eulerAngles.z=0
                arm.isHidden=false
                arm.eulerAngles.z=side*(0.35+1.58*lift)
                arm.scale.y=1+0.54*lift
                if abs(dt-3.8)<0.34 {play.flash.position=V(side*1.88,0.27,0.52);play.flash.isHidden=false}
            default:together(primary.play.game,dt,t)
            }
        }else if mode == .stay || mode == .roam {
            if tasks.active.isEmpty && !runtime.motion {
                switch bot.friend {
                case .robot:bot.head.eulerAngles.y+=0.12*sin(t*1.5)
                case .cat:bot.ears.first?.eulerAngles.z+=0.19*pow(max(0,sin(t*3)),8)
                case .rabbit:bot.head.position.y+=0.05*sin(t*2.8)
                case .shiba:bot.head.eulerAngles.z+=0.18*sin(t*2.4)
                case .panda:bot.base.eulerAngles.z+=0.065*sin(t*1.8)
                case .dino:bot.head.position.y+=0.075*abs(sin(t*2.2))
                case .penguin:bot.arms.last?.eulerAngles.z+=0.19*sin(t*6)
                }
            }
        }
        holdSign(t)
    }
}
