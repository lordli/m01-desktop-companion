import Cocoa
import SceneKit

// Props that follow the weather and the clock. Pure decision, so stale or missing weather can be tested.
struct Ambience:Equatable {
    var umbrella=false,scarf=false,lamp=false
    static func pick(degrees:Double?,wet:Bool,fresh:Bool,hour:Int)->Ambience {
        Ambience(umbrella:fresh && wet,scarf:fresh && (degrees ?? 99)<=14,lamp:hour>=20 || hour<5)
    }
}
// Fullness and cleanliness drift down slowly, stop at 20 and never hurt the pet. Time away counts as two hours at most.
struct Care:Codable,Equatable {
    var full=70.0,clean=70.0
    var at=Date()
    static func of(_ f:Friend)->Care {
        prefs.data(forKey:"care."+f.name).flatMap{try? JSONDecoder().decode(Care.self,from:$0)} ?? Care()
    }
    func save(_ f:Friend){prefs.set(try? JSONEncoder().encode(self),forKey:"care."+f.name)}
    mutating func advance(_ now:Date){
        let hours=min(2,max(0,now.timeIntervalSince(at))/3600)
        at=now
        full=20+(full-20)*pow(0.5,hours/5)
        clean=20+(clean-20)*pow(0.5,hours/24)
    }
}
// Friendship belongs to a pair, whichever of the two is the main pet. Affinity with the user is separate.
enum Friendship {
    static let stages=[(0,"剛認識"),(20,"朋友"),(50,"好友"),(80,"摯友")]
    static func key(_ a:Friend,_ b:Friend)->String {"friends."+[a.name,b.name].sorted().joined(separator:"+")}
    static func points(_ a:Friend,_ b:Friend)->Int {prefs.integer(forKey:key(a,b))}
    static func stage(_ points:Int)->String {stages.last{$0.0<=points}!.1}
    static func add(_ game:Duo,_ a:Friend,_ b:Friend){
        let n=game == .gift || game == .comfort ? 4:game == .wrestle ? 3:2
        prefs.set(min(100,points(a,b)+n),forKey:key(a,b))
    }
}
extension Friend {
    var snack:String {["我的電池格少了一格…","只是提醒你，碗是空的喵。","如果有紅蘿蔔就好了。","肚子在打拍子，咕嚕咕嚕。","有骨頭嗎？有骨頭嗎？汪！","竹子…好像吃完了。","隊長需要補給！吼！"][rawValue]}
}

extension Playground {
    func buildWorld(_ bot:Bot){
        for n in [bowl,tub,present,umbrella,lamp] {bot.stage.rootNode.addChildNode(n);n.isHidden=true}
        let mint=rgb(0x21bdb0),gold=rgb(0xffb826),berry=rgb(0xe0456e),wood=rgb(0x9a5236)
        part(bowl,SCNCone(topRadius:0.52,bottomRadius:0.36,height:0.34),V(),berry)
        part(bowl,SCNTorus(ringRadius:0.5,pipeRadius:0.05),V(0,0.17,0))
        bowl.position=V(0,-1.33,1.45)
        bot.stage.rootNode.addChildNode(food);food.isHidden=true
        part(tub,SCNTube(innerRadius:1.62,outerRadius:1.8,height:0.95),V(0,-1.13,0),snow)
        part(tub,SCNTorus(ringRadius:1.71,pipeRadius:0.12),V(0,-0.65,0),mint)
        for i in 0..<16 {
            let bubble=part(tub,SCNSphere(radius:0.17+CGFloat(i%3)*0.06),V(),NSColor(red:0.86,green:0.95,blue:1,alpha:0.9))
            bubbles.append(bubble)
        }
        part(present,box(0.72,0.6,0.6,0.06),V(),berry)
        part(present,box(0.76,0.16,0.64,0.04),V(0,0.3,0),berry)
        part(present,box(0.15,0.8,0.66,0.02),V(0,0.03,0),gold)
        for x:CGFloat in [-1,1] {part(present,SCNTorus(ringRadius:0.13,pipeRadius:0.045),V(x*0.15,0.5,0),gold).eulerAngles=V(CGFloat.pi/2,0,x*0.5)}
        // Canopy sits behind the head so ears, hats and faces stay visible.
        part(umbrella,SCNCylinder(radius:0.05,height:2.6),V(0,-1.0,0),wood)
        // A flattened ball, striped by thin wedges, with scallops hiding its lower half.
        oval(umbrella,V(),V(1.3,0.62,1.3),berry)
        for i in 0..<8 {
            let a=CGFloat(i)*CGFloat.pi/4
            oval(umbrella,V(sin(a)*0.08,0.02,cos(a)*0.08),V(0.17,0.63,1.27),snow).eulerAngles.y=a
            oval(umbrella,V(sin(a+0.39)*1.17,-0.1,cos(a+0.39)*1.17),V(0.3,0.17,0.3),berry)
        }
        part(umbrella,SCNSphere(radius:0.1),V(0,0.68,0),gold)
        part(lamp,SCNCylinder(radius:0.3,height:0.12),V(0,-0.36,0),wood)
        part(lamp,SCNSphere(radius:0.31),V(),rgb(0xffe28a)).geometry!.firstMaterial!.emission.contents=rgb(0xffc94d)
        part(lamp,SCNCylinder(radius:0.24,height:0.1),V(0,0.32,0),wood)
        part(lamp,SCNTorus(ringRadius:0.16,pipeRadius:0.03),V(0,0.47,0),wood).eulerAngles.x = .pi/2
        lamp.position=V(-1.95,-1.05,0.9)
    }
    func serve(_ f:Friend){
        guard served != f else{return}
        served=f
        food.childNodes.forEach{$0.removeFromParentNode()}
        let green=rgb(0x4caf50)
        switch f {
        case .robot:
            part(food,SCNCylinder(radius:0.2,height:0.55),V(),green)
            part(food,SCNCylinder(radius:0.09,height:0.12),V(0,0.33,0),alloy)
        case .cat,.penguin:
            let c=f == .cat ? rgb(0x4f9fe0):rgb(0x9fb4c8)
            oval(food,V(),V(0.4,0.2,0.14),c)
            part(food,SCNCone(topRadius:0.02,bottomRadius:0.2,height:0.28),V(0.45,0,0),c).eulerAngles.z = .pi/2
            part(food,SCNSphere(radius:0.035),V(-0.24,0.05,0.12),ink)
        case .rabbit:
            part(food,SCNCone(topRadius:0.19,bottomRadius:0.03,height:0.7),V(),rgb(0xff8a2b))
            for x:CGFloat in [-1,0,1] {oval(food,V(x*0.09,0.48,0),V(0.06,0.2,0.06),green).eulerAngles.z = -x*0.4}
        case .shiba:
            part(food,SCNCylinder(radius:0.09,height:0.55),V()).eulerAngles.z = .pi/2
            for x:CGFloat in [-1,1] {for y:CGFloat in [-1,1] {part(food,SCNSphere(radius:0.13),V(x*0.32,y*0.1,0))}}
        case .panda:
            for x:CGFloat in [-1,1] {
                part(food,SCNCylinder(radius:0.09,height:0.75),V(x*0.12,0,0),green)
                for y:CGFloat in [-1,0,1] {part(food,SCNTorus(ringRadius:0.09,pipeRadius:0.025),V(x*0.12,y*0.22,0),rgb(0x2e7d32))}
            }
        case .dino:
            oval(food,V(0,0.06,0),V(0.3,0.26,0.24),rgb(0xb5562f))
            part(food,SCNCylinder(radius:0.07,height:0.5),V(0,-0.3,0))
            part(food,SCNSphere(radius:0.11),V(0,-0.55,0))
        }
    }
    func eat(_ b:Bot,_ u:Double,_ ease:Double){
        serve(b.friend)
        bowl.isHidden=false
        bowl.scale=V(ease,ease,ease)
        let up=min(1,max(0,min(u-0.12,0.86-u)*7)),bite=max(0,sin(u*Double.pi*14))
        let size=ease*(1-0.75*min(1,max(0,(u-0.25)/0.55)))
        food.isHidden=false
        food.position=V(0,-1.0+(b.friend == .robot ? 1.45:1.15)*up,1.5)
        food.scale=V(size,size,size)
        b.head.eulerAngles.x=0.16*ease+0.12*bite*up
    }
    func wash(_ b:Bot,_ u:Double,_ ease:Double){
        tub.isHidden=false
        tub.scale=V(ease,ease,ease)
        b.head.eulerAngles.z=0.12*sin(u*Double.pi*8)*ease
        b.base.position.y+=0.05*sin(u*Double.pi*8)
        for (i,n) in bubbles.enumerated(){
            // Half sit on the rim as foam; the rest float up.
            let a=Double(i)*2.4,h=i%2==0 ? 0:(u*3+Double(i)/16).truncatingRemainder(dividingBy:1)
            n.position=V(sin(a)*1.45,-0.55+h*2.3,cos(a)*1.45*(i%2==0 ? 1:0.6)+0.2)
            n.opacity=1-h
        }
    }
}

extension Controller {
    func ambience()->Ambience {
        guard !prefs.bool(forKey:"noAmbience") else{return Ambience()}
        let life=primary.life
        return Ambience.pick(degrees:life.degrees,wet:life.wet,fresh:!life.freshWeather.isEmpty,hour:Calendar.current.component(.hour,from:Date()))
    }
    func surroundings(_ now:Ambience,_ t:Double){
        if bot.cold != now.scarf {bot.cold=now.scarf;bot.outfit(bot.friend.clothes)}
        let before=(play.lamp.isHidden,play.umbrella.isHidden)
        let idle=tasks.active.isEmpty && tasks.pending.isEmpty && !runtime.quiet && mode != .home && !motion.active && bot.grab==nil
        play.lamp.isHidden = !(now.lamp && idle && play.action==nil && runtime.meetSide==0)
        play.umbrella.isHidden = !(now.umbrella && idle && play.action==nil && runtime.meetSide==0 && mode != .sleep)
        if before.0 && !play.lamp.isHidden {bot.friend.remember(.lamp)}
        if before.1 && !play.umbrella.isHidden {bot.friend.remember(.umbrella)}
        if !play.umbrella.isHidden {
            play.umbrella.position=V(0.95,1.28+0.03*sin(t*2.7),-1.5)
            play.umbrella.eulerAngles=V(0,0,-0.38+0.03*sin(t*1.5))
            play.umbrella.scale=V(0.88,0.88,0.88)
        }
    }
    func tend(_ choice:Pastime){
        let f=bot.friend
        var c=Care.of(f)
        c.advance(Date())
        if choice == .feed {c.full=min(100,c.full+30)}
        if choice == .bath {c.clean=100}
        c.save(f)
        f.remember(choice == .feed ? .snack:.bath)
    }
    var wellbeing:String {
        let c=Care.of(bot.friend)
        return localized("飽足 %@ · 清潔 %@",String(Int(c.full.rounded())),String(Int(c.clean.rounded())))
    }
    // Spoken in place of an ordinary murmur, once a day at most.
    func snackLine()->String? {
        guard primary.jobs.isEmpty,Care.of(bot.friend).full<35,prefs.string(forKey:"snackDay") != primary.life.day else{return nil}
        prefs.set(primary.life.day,forKey:"snackDay")
        return L(bot.friend.snack)
    }
    // Only a pet's lasting mood counts here, so being busy or mid-game is never mistaken for sadness.
    var needsComfort:Bool {[.lonely,.tired].contains(Emotion.of(bot.friend).mood(drowsy:drowsy))}
    func together(_ game:Duo,_ dt:Double,_ t:Double){
        let side = -runtime.meetSide,first=secondary==primary.runtime.partnerAsks
        let arm=bot.arms[side<0 ? 0:1]
        switch game {
        case .gift:
            arm.isHidden=false
            arm.eulerAngles.z=side*1.25
            let mine=(dt<3.8)==first
            play.present.isHidden = !mine
            let away=first ? min(1,dt/3.8):max(0,1-(dt-3.8)/1.5)
            play.present.position=V(side*(0.75+1.1*away),-0.75+0.08*sin(t*4),1.35)
            if !first && dt>5.3 {bot.head.eulerAngles.x+=0.2;bot.head.position.y+=0.08*abs(sin(t*6))}
        case .comfort:
            bot.base.eulerAngles.z = -side*0.1
            if first {arm.isHidden=false;arm.eulerAngles.z=side*(1.5+0.22*sin(t*5));arm.scale.y=1.35}
            else {
                bot.head.eulerAngles.z = -side*0.24
                for eye in bot.eyes {eye.scale.y=min(eye.scale.y,0.3)}
            }
        case .wrestle:
            let push=sin(t*7)
            bot.base.eulerAngles.z = -side*(0.1+0.13*push)
            bot.base.position.y+=0.1*abs(push)
            for (i,a) in bot.arms.enumerated(){a.isHidden=false;a.eulerAngles.z=(i==0 ? -1.0:1)*(1.3+0.4*sin(t*9))}
        default:break
        }
    }
}
