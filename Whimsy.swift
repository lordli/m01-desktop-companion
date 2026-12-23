import Cocoa
import SceneKit

// Small surprises: dreams, a pretend crash, a private collection, postcards and visits from friends off duty.
// Each stops at once for work, reminders or quiet time, and none can be failed or missed.
enum Dream:String,CaseIterable {case umbrella,lamp,snack,bath,gift,flag,find,ball}
enum Hobby:Int {
    case caps,relics,shells
    var name:String {["瓶蓋","舊電腦零件","貝殼"][rawValue]}
    var symbol:String {["seal.fill","opticaldisc.fill","fossil.shell.fill"][rawValue]}
    static let colors=[0xe0456e,0xffb826,0x21bdb0,0x6b63e0]
}
extension Friend {
    static let mostFinds=19
    var hobby:Hobby {[Hobby.relics,.caps,.shells,.shells,.caps,.shells,.relics][rawValue]}
    var finds:[Int] {prefs.array(forKey:"finds."+name) as? [Int] ?? []}
    var dreams:[Dream] {(prefs.stringArray(forKey:"dreams."+name) ?? []).compactMap(Dream.init(rawValue:))}
    func remember(_ d:Dream){prefs.set(([d]+dreams.filter{$0 != d}).prefix(5).map{$0.rawValue},forKey:"dreams."+name)}
    var prank:String {["重新啟動完成。騙到你了！","才沒有當機，是在測試你喵。","嚇到了嗎？對不起嘛。","剛剛是休止符，不是當機。","嘿嘿，我演得像嗎？汪！","我只是…動得比較慢。","化石模式解除！吼！"][rawValue]}
    var soup:String {["熱湯已送達，溫度剛剛好。","剛好煮太多，才不是特地送來喵。","忙了一陣子吧？喝點熱湯。","熱湯外送，附贈一段副歌。","湯來了！我一路都沒有灑出來！","慢慢喝，我也慢慢走回去。","補給隊抵達！隊長請喝湯！"][rawValue]}
    var thanks:String {["感謝支援，能量回升中。","哼，味道還可以喵。","謝謝你特地過來。","這碗湯很有節奏感。","好香！下次換我去找你！","暖暖的，想睡了。","謝謝隊員！一起守住洞口！"][rawValue]}
}
enum Whimsy {
    static var on:Bool {!prefs.bool(forKey:"noWhimsy")}
    // A pretend crash at most once a day and three digs, whatever the dice say.
    static func pick(_ roll:Double,pranks:Int,digs:Int)->Pastime? {
        if roll<0.03 {return pranks<1 ? .crash:nil}
        return roll<0.08 && digs<3 ? .dig:nil
    }
    static func count(_ key:String,_ day:String)->Int {
        let saved=prefs.stringArray(forKey:"daily."+key) ?? []
        return saved.first==day ? Int(saved.last ?? "") ?? 0:0
    }
    static func add(_ key:String,_ day:String){prefs.set([day,String(count(key,day)+1)],forKey:"daily."+key)}
}
struct Postcard:Codable,Equatable {
    let date:Date
    let friend:Int
    let place:Int
    static let away=4*3600.0
    static let places:[(name:String,line:String,sky:Int,ground:Int,symbol:String)]=[
        ("海邊","浪花一直追我的腳，我跑贏了。",0x8fd3f4,0xf6dfa4,"sun.max.fill"),
        ("雪山","留了一排腳印，回家才不會迷路。",0xb9cdf5,0xffffff,"snowflake"),
        ("夜市","聞了每一攤，最後帶著香味回來。",0x3a2f6b,0xf0784a,"party.popper.fill"),
        ("月球","這裡跳一下，要好久才落地。",0x141a3c,0xc9ccd8,"moon.stars.fill"),
        ("溫泉","泡到臉紅紅的，下次一起來。",0xf7c8b5,0x7ab8a5,"drop.fill"),
        ("圖示高山","爬到山頂，看見你的桌面在發光。",0xffc48a,0x5a7d5f,"mountain.2.fill")]
    static var album:[Postcard] {prefs.data(forKey:"postcards").flatMap{try? JSONDecoder().decode([Postcard].self,from:$0)} ?? []}
    // Go everywhere once before repeating a place.
    static func send(_ f:Friend,_ now:Date)->Postcard {
        let old=album,recent=Set(old.prefix(places.count-1).map{$0.place})
        let card=Postcard(date:now,friend:f.rawValue,place:places.indices.filter{!recent.contains($0)}.randomElement() ?? 0)
        prefs.set(try? JSONEncoder().encode(Array(([card]+old).prefix(24))),forKey:"postcards")
        return card
    }
}

extension Playground {
    static func trinket(_ hobby:Hobby,_ i:Int)->SCNNode {
        let n=SCNNode(),c=rgb(Hobby.colors[i%4])
        switch (hobby,i%4) {
        case (.caps,_):
            part(n,SCNCylinder(radius:0.24,height:0.09),V(),c).eulerAngles.x = .pi/2
            for k in 0..<12 {let a=CGFloat(k)*CGFloat.pi/6;part(n,SCNSphere(radius:0.05),V(sin(a)*0.24,cos(a)*0.24,-0.02),c)}
            part(n,SCNCylinder(radius:0.13,height:0.1),V(0,0,0.01)).eulerAngles.x = .pi/2
        case (.shells,_):
            for k in -2...2 {
                let a=CGFloat(k)*0.42
                oval(n,V(sin(a)*0.15,cos(a)*0.15-0.08,0),V(0.075,0.2,0.07),k%2==0 ? c:rgb(0xfff1dc)).eulerAngles.z = -a
            }
            oval(n,V(0,-0.13,0.02),V(0.09,0.06,0.08),c)
        case (_,0):
            part(n,box(0.46,0.46,0.07,0.03),V(),rgb(0x33427a))
            part(n,box(0.3,0.2,0.02,0.01),V(0,-0.09,0.04))
            part(n,box(0.22,0.14,0.02,0.01),V(0,0.15,0.04),alloy)
        case (_,1):part(n,SCNSphere(radius:0.22),V(),rgb(0x6d7788))
        case (_,2):
            part(n,box(0.46,0.42,0.26,0.07),V(),rgb(0xf1e8d2))
            part(n,box(0.32,0.28,0.05,0.05),V(0,0.03,0.13),snow)
            part(n,box(0.12,0.04,0.02,0.01),V(-0.04,0.05,0.16),ink)
        default:
            part(n,box(0.4,0.5,0.12,0.09),V(),rgb(0x9aa0a8))
            for k in 0..<3 {part(n,box(k==2 ? 0.14:0.25,0.035,0.02,0.01),V(0,0.12-CGFloat(k)*0.11,0.065),ink)}
        }
        return n
    }
    func buildWhimsy(_ bot:Bot){
        for n in [ballOfWait,mound,flower,dream,card] {bot.stage.rootNode.addChildNode(n);n.isHidden=true}
        let wheel=NSImage(size:NSSize(width:256,height:256),flipped:false){r in
            for (i,c) in [NSColor.systemRed,.systemOrange,.systemYellow,.systemGreen,.systemTeal,.systemPurple].enumerated(){
                let p=NSBezierPath();p.move(to:NSPoint(x:128,y:128))
                p.appendArc(withCenter:NSPoint(x:128,y:128),radius:122,startAngle:CGFloat(i)*60,endAngle:CGFloat(i)*60+60.5)
                c.setFill();p.fill()
            }
            NSGradient(starting:NSColor.white.withAlphaComponent(0.6),ending:.clear)!.draw(in:NSBezierPath(ovalIn:r.insetBy(dx:6,dy:6)),relativeCenterPosition:NSPoint(x:-0.3,y:0.4))
            return true
        }
        let disc=SCNPlane(width:0.95,height:0.95)
        disc.firstMaterial!.lightingModel = .constant
        disc.firstMaterial!.diffuse.contents=wheel
        ballOfWait.addChildNode(SCNNode(geometry:disc))
        ballOfWait.position=V(1.25,1.72,0.7);ballOfWait.eulerAngles.x = -0.29
        let soil=rgb(0x8a5a3c)
        oval(mound,V(),V(0.75,0.24,0.4),soil)
        for i in 0..<8 {specks.append(oval(mound,V(),V(0.07,0.07,0.07),i%2==0 ? soil:rgb(0xb07a4f)))}
        mound.position=V(0,-1.52,1.35)
        for (r,x,y) in [(0.7,0,0),(0.14,-0.62,-0.72),(0.08,-0.83,-0.98)] as [(CGFloat,CGFloat,CGFloat)] {
            let glass=part(dream,SCNSphere(radius:r),V(x,y,0),NSColor(srgbRed:0.42,green:0.66,blue:1,alpha:0.3))
            glass.geometry!.firstMaterial!.lightingModel = .constant
            glass.geometry!.firstMaterial!.writesToDepthBuffer=false
            glass.renderingOrder=5
            // A rim facing the camera keeps the bubble readable on pale wallpaper.
            part(dream,SCNTorus(ringRadius:r,pipeRadius:0.028),V(x,y,0),rgb(0x6fa8f5)).eulerAngles.x = .pi/2-0.29
        }
        dream.addChildNode(vision)
        dream.position=V(1.55,1.6,0.7)
        part(card,box(1.15,0.8,0.05,0.03),V())
        part(card,box(1.03,0.68,0.03,0.02),V(0,0,0.02),rgb(0x8fd3f4))
        part(card,box(1.03,0.22,0.04,0.02),V(0,-0.23,0.02),rgb(0xf6dfa4))
        part(card,SCNSphere(radius:0.11),V(0.28,0.12,0.02),rgb(0xffb826))
    }
    func crash(_ b:Bot,_ u:Double){
        // Everything stops, even breathing. Then one eye checks whether you noticed.
        b.base.eulerAngles=V(0,-0.2,0);b.base.position.y=0
        b.head.position.y=0.93;b.head.eulerAngles=V(-0.14,-0.08,0.06)
        b.animateFriend(0,false,false)
        ballOfWait.isHidden=u>0.62
        ballOfWait.eulerAngles.z = -u*Double.pi*9
        if u>0.62 && u<0.8 {
            b.head.eulerAngles.z=0.2
            b.eyes.first?.scale.y=0.1;b.eyes.last?.scale.y=0.8
        }else {for eye in b.eyes {eye.scale.y=1}}
        if u>=0.8 {
            b.base.position.y=0.22*abs(sin((u-0.8)*Double.pi*15))
            b.head.eulerAngles.z=0.16*sin(u*60)
        }
    }
    func dig(_ b:Bot,_ u:Double,_ ease:Double){
        if dugAt != began {
            dugAt=began;found=Int(began*1000)%4
            flower.childNodes.forEach{$0.removeFromParentNode()}
            flower.addChildNode(Playground.trinket(b.friend.hobby,found))
            // Up to six earlier finds become petals around the new one.
            let petals=b.friend.finds.suffix(6)
            for (i,kind) in petals.enumerated(){
                let a=CGFloat(i)*CGFloat.pi*2/CGFloat(max(3,petals.count)),n=Playground.trinket(b.friend.hobby,kind)
                n.position=V(sin(a)*0.62,cos(a)*0.62,-0.05);flower.addChildNode(n)
            }
        }
        mound.isHidden=false;mound.scale=V(ease,ease,ease)
        let digging=u<0.5
        for (i,n) in specks.enumerated(){
            let h=(u*14+Double(i)/8).truncatingRemainder(dividingBy:1),side:Double=i%2==0 ? -1:1
            n.isHidden = !digging
            n.position=V(side*(0.3+h*0.9),0.1+4*h*(1-h)*0.9,0.1)
        }
        for (i,arm) in b.arms.enumerated(){
            arm.eulerAngles.x=digging ? -0.9-0.5*sin(u*Double.pi*28+Double(i)*Double.pi):0
            if !digging {arm.eulerAngles.z=(i==0 ? -1:1)*(0.35+1.0*ease)}
        }
        b.head.eulerAngles.x=digging ? 0.42*ease:-0.1
        let up=min(1,max(0,(u-0.5)*6))*min(1,(1-u)*8)
        flower.isHidden=up<=0
        flower.position=V(0,-1.35+1.0*up,1.75)
        let size=0.4+0.6*up
        flower.scale=V(size,size,size)
        flower.eulerAngles.z=0.12*sin(u*24)
    }
    func imagine(_ d:Dream,_ f:Friend){
        guard dreaming != d.rawValue+f.name else{return}
        dreaming=d.rawValue+f.name
        vision.childNodes.forEach{$0.removeFromParentNode()}
        let (node,size,y):(SCNNode,CGFloat,CGFloat)
        switch d {
        case .umbrella:(node,size,y)=(umbrella.clone(),0.33,0.24)
        case .lamp:(node,size,y)=(lamp.clone(),0.85,0)
        case .snack:serve(f);(node,size,y)=(food.clone(),0.75,0)
        case .bath:(node,size,y)=(tub.clone(),0.25,0.25)
        case .gift:(node,size,y)=(present.clone(),0.7,0)
        case .flag:(node,size,y)=(signs[.passed]!.clone(),0.55,0)
        case .find:(node,size,y)=(Playground.trinket(f.hobby,f.finds.last ?? 0),1.3,0)
        case .ball:(node,size,y)=(ball.clone(),0.9,0)
        }
        node.isHidden=false;node.opacity=1
        node.position=V(d == .flag ? -0.15:0,y,0);node.eulerAngles=V();node.scale=V(size,size,size)
        vision.addChildNode(node)
    }
}

extension Controller {
    func dream(_ t:Double){
        let asleep=mode == .sleep || (play.action == .nap && t-play.began>2 && play.began+Pastime.nap.duration-t>1.5)
        guard asleep,Whimsy.on,!runtime.quiet,tasks.active.isEmpty,t>=play.popped else{play.dream.isHidden=true;return}
        let scenes=bot.friend.dreams+[.ball]
        play.imagine(scenes[Int(t/7)%scenes.count],bot.friend)
        play.dream.isHidden=false
        play.dream.position.y=1.6+0.05*sin(t*1.3)
        play.vision.eulerAngles.y=0.5*sin(t*0.8)
    }
    // Clicking the bubble pops it; clicking the pet itself behaves as usual.
    func popDream(_ point:CGPoint)->Bool {
        guard !play.dream.isHidden else{return false}
        let inside=bot.hitTest(point,options:nil).contains{hit in
            var n:SCNNode?=hit.node
            while let node=n,node !== play.dream {n=node.parent}
            return n != nil
        }
        guard inside else{return false}
        play.popped=uptime()+20
        play.dream.isHidden=true
        if murmurs && mode != .sleep {runtime.socialLine=["唔…再五分鐘…","剛剛夢到一半…","啵…泡泡破了…"].randomElement();if !showingAlert {until=0}}
        return true
    }
    func finished(_ a:Pastime){
        let f=bot.friend
        switch a {
        case .crash:runtime.delighted=uptime()+4;say(f.prank)
        case .dig:
            f.remember(.find)
            guard f.finds.count<Friend.mostFinds else{say("收藏滿了，看一看再埋回去。");return}
            prefs.set(f.finds+[play.found],forKey:"finds."+f.name)
            say(localized("又找到一個%@！",L(f.hobby.name)))
        default:break
        }
    }
    func say(_ line:String){
        guard murmurs else{return}
        runtime.socialLine=line
        if !showingAlert {until=0}
    }
    func whimsy(_ t:Double,idle:Double=m01IdleSeconds(),now:Date=Date()){
        let day=life.day,seen=prefs.object(forKey:"lastSeen") as? Date
        if idle<60 {
            // Wall-clock time, so a sleeping Mac or a closed app counts as being away.
            if Whimsy.on,let seen,now.timeIntervalSince(seen)>=Postcard.away,Whimsy.count("postcard",day)==0 {
                Whimsy.add("postcard",day)
                runtime.postcard=Postcard.send(bot.friend,now)
            }
            if seen==nil || abs(now.timeIntervalSince(seen!))>60 {prefs.set(now,forKey:"lastSeen")}
        }
        // Rain or a long stretch of work brings company sooner.
        let cosy=life.active>2400 || ambience().umbrella
        if Whimsy.on,t>=runtime.nextGuest-(cosy ? 1800:0),idle<120,Whimsy.count("guest",day)<2,canHost {
            Whimsy.add("guest",day)
            invite()
        }
    }
    var canHost:Bool {
        runtime.guest==nil && freeToPlay && play.action==nil && runtime.meetSide==0 && [.roam,.stay].contains(mode) && pets.allSatisfy{$0.tasks.active.isEmpty}
    }
    @objc func invite(){
        let c=primary
        guard c.canHost else{return}
        let off=Friend.allCases.filter{f in !c.pets.contains{$0.bot.friend==f}}
        c.runtime.nextGuest=uptime()+Double.random(in:5400...10800)
        c.runtime.guest=Guest(off.randomElement()!,c,uptime())
    }
    func hostGuest(_ t:Double){
        guard let guest=runtime.guest else{return}
        let calm = !runtime.quiet && pet.isVisible && pets.allSatisfy{$0.tasks.active.isEmpty} && deadline==nil && mode != .sleep && mode != .home && !pets.contains{$0.bot.friend==guest.friend}
        if !calm || !guest.tick(t) {guest.leave();runtime.guest=nil}
    }
}

// Someone off duty leans in from the far edge with a hot drink. Built for the visit and thrown away after.
final class Guest {
    static let stay=14.0
    let friend:Friend,began:Double,side:CGFloat
    let bot:Bot,play=Playground()
    let panel=NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    let note=NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    let label=NSTextField(labelWithString:"")
    unowned let host:Controller
    var step=0
    init(_ f:Friend,_ c:Controller,_ t:Double){
        friend=f;host=c;began=t
        let a=c.area,size=c.pet.frame.size
        side=c.pet.frame.midX>a.midX ? -1:1
        bot=Bot(frame:NSRect(origin:.zero,size:size))
        bot.assemble();bot.dress(f);bot.outfit(f.clothes)
        play.build(bot)
        for p in [panel,note] {
            p.isOpaque=false;p.backgroundColor = .clear;p.hasShadow=false
            p.ignoresMouseEvents=true;p.hidesOnDeactivate=false;p.level = .floating
            p.collectionBehavior=[.canJoinAllSpaces,.ignoresCycle]
        }
        panel.contentView=bot
        panel.setFrame(NSRect(x:side<0 ? a.minX:a.maxX-size.width,y:min(c.pet.frame.minY,a.maxY-size.height),width:size.width,height:size.height),display:false)
        let v=NSView();v.wantsLayer=true
        v.layer?.cornerRadius=16;v.layer?.backgroundColor=NSColor(srgbRed:0.055,green:0.10,blue:0.17,alpha:0.91).cgColor
        label.textColor = .white;label.font = .systemFont(ofSize:13,weight:.medium)
        v.addSubview(label);note.contentView=v
        pose(t)
        panel.orderFrontRegardless()
    }
    func leave(){panel.orderOut(nil);note.orderOut(nil);bot.scene=nil}
    func tick(_ t:Double)->Bool {
        let u=t-began
        guard u<Guest.stay else{return false}
        pose(t)
        if step==0 && u>1.4 {
            step=1
            if host.murmurs {
                label.stringValue=L(friend.soup);label.sizeToFit();label.setFrameOrigin(NSPoint(x:15,y:9))
                let a=host.area,s=NSSize(width:label.frame.width+30,height:label.frame.height+18),f=panel.frame
                let y=f.midY+f.height*0.39
                note.setFrame(NSRect(x:max(a.minX,min(f.midX-s.width/2,a.maxX-s.width)),y:y+s.height<=a.maxY ? y:f.minY-s.height,width:s.width,height:s.height),display:true)
                note.orderFrontRegardless()
            }
        }
        if step==1 && u>5.4 {step=2;note.orderOut(nil);host.runtime.delighted=t+4;host.say(host.bot.friend.thanks)}
        return true
    }
    func pose(_ t:Double){
        let u=t-began,out=min(1,max(0,min(u/0.9,(Guest.stay-u)/0.9))),ease=out*out*(3-2*out)
        bot.base.position=V(Double(side)*(4.2-2.6*ease),0,0)
        bot.base.eulerAngles=V(0,-Double(side)*0.35,Double(side)*0.2)
        bot.head.position.y=0.93+0.03*sin(t*2.7)
        bot.head.eulerAngles=V(-0.14,-Double(side)*0.3,0.08*sin(t*2))
        bot.animateFriend(t,false,false)
        for eye in bot.eyes {eye.scale.y=t.truncatingRemainder(dividingBy:4.2)<0.14 ? 0.13:1}
        for (i,arm) in bot.arms.enumerated(){
            let inner=(i==0) == (side>0)
            arm.isHidden=bot.friend == .robot && !inner
            // Offers the cup first, then waves goodbye with the same hand.
            arm.eulerAngles.z=(i==0 ? -1.0:1.0)*(inner ? (u>10 ? 2.1+0.35*sin(t*9):1.2):0.35)
        }
        play.cup.isHidden=u>10
        play.cup.position=V(Double(side)*(2.65-2.6*ease),-0.55+0.04*sin(t*3),1.1)
        for (i,s) in play.steam.enumerated(){
            let h=(u*0.7+Double(i)/3).truncatingRemainder(dividingBy:1)
            s.position=V(0.12*sin(9*h),0.38+h*0.65,0);s.opacity=1-h
        }
    }
}
