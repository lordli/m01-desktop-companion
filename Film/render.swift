import SwiftUI
import AVFoundation
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
let controller = Controller(), c = controller, b = c.bot, play = c.play
b.assemble()
c.language(0)
for node in b.stage.rootNode.childNodes where node.geometry is SCNPlane {node.isHidden = true}
c.props.build(b)
play.build(b)
let render = SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil)
render.scene = b.stage
render.pointOfView = b.pointOfView
b.stage.background.contents = NSColor.clear
let folder = CommandLine.arguments[2]
// The idle sway every clip starts from; a is the position in the loop.
func rest(_ a:Double,_ t:Double,_ turn:Double){
    b.base.eulerAngles = V(0,turn+0.31*sin(a),0)
    b.base.position.y = 0
    b.head.eulerAngles = V(-0.22+0.065*cos(2*a),0.15*sin(a+0.35),0.105*sin(a+0.5))
    b.head.position.y = 0.93+0.032*sin(2*a)
    b.animateFriend(t,false,false)
    play.clear()
    play.umbrella.isHidden = true
    for (i,arm) in b.arms.enumerated() {
        arm.eulerAngles = V(0,0,(i==0 ? -1.0:1.0)*0.35)
        arm.scale = V(1,1,1)
        arm.isHidden = b.friend == .robot
    }
}
let shell = Bundle(path:"M-01.app")!
for f in Friend.allCases {NSImage(contentsOf:shell.url(forResource:f.name,withExtension:"png")!)!.setName(f.name)}
func save(_ img:CGImage,_ name:String){
    try! NSBitmapImageRep(cgImage:img).representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:folder+"/"+name+".png"))
}
if CommandLine.arguments[3] == "akane" {
    let a = c.akane
    precondition(Stance.image("stand") != nil,"Akane's paintings must sit beside this program")
    prefs.set(2,forKey:"akaneSize")
    a.resize()
    Akane.on = true
    func spoken(_ i:Int)->Double {try! AVAudioPlayer(contentsOf:URL(fileURLWithPath:folder+"/../voice\(i).wav")).duration}
    var now = 1000.0
    // Cues are (second, action); the app's own drawing does the rest.
    func scene(_ name:String,_ seconds:Int,_ cues:[(Double,(Double)->Void)]){
        var left = cues
        for i in 0..<seconds*30 {
            autoreleasepool {
                while let cue = left.first,cue.0 <= Double(i)/30+0.001 {cue.1(now);left.removeFirst()}
                a.draw(now,CGPoint(x:a.panel.frame.midX,y:0))
                save(a.view.texture(from:a.scene)!.cgImage(),"akane-\(name)-\(i)")
                now += 1/30.0
            }
        }
    }
    // Her lips move for 0.15 seconds a character, so a line can be given any length.
    func say(_ s:Stance,_ seconds:Double)->(Double)->Void {{a.say(String(repeating:"。",count:Int(seconds/0.15)),s,$0)}}
    let stroll:(Double)->Void = {t in
        a.take(.stand,t);a.move(CGPoint(x:c.area.maxX,y:c.area.minY));a.stroll(t,to:c.area.minX)
    }
    scene("meet",8,[(0.5,say(.wave,2.2)),(4,say(.umbrella,3))])
    scene("voice",10,[(0,{a.take(.stand,$0)}),(1,say(.crossed,spoken(0))),(5,say(.shy,spoken(1)))])
    scene("visit",8,[(0,stroll),(2.2,say(.pet,2)),(6,say(.pet,1.6))])
    a.wear(1)
    scene("gown",6,[(0,stroll),(2.2,say(.shy,2.6))])
    a.wear(0)
    scene("bye",4,[(0,{a.take(.stand,$0)}),(1,say(.wave,1.2))])
    exit(0)
}
func face(_ side:Double){
    c.runtime.meetSide = CGFloat(side)
    b.base.eulerAngles.y = -side*0.2
    b.head.eulerAngles.y = -side*0.61
}
if CommandLine.arguments[3].hasPrefix("0") {
    // The real album cards, one trip each.
    MainActor.assumeIsolated {
        for (i,(friend,place)) in [(3,0),(1,3),(6,1),(5,4)].enumerated() {
            let date = Calendar.current.date(from:DateComponents(year:2026,month:12,day:23-i*2))!
            let card = ImageRenderer(content:Board(c:c).postcard(Postcard(date:date,friend:friend,place:place)).foregroundStyle(Color(rgb(0x10142e))))
            card.scale = 3
            save(card.cgImage!,"card-\(i)")
        }
    }
}
for f in CommandLine.arguments[3].split(separator:",").map({Friend(rawValue:Int($0)!)!}) {
    b.dress(f)
    func clip(_ name:String,_ n:Int,_ dim:Int,_ from:SCNRenderer=render,_ pose:(Double,Double)->Void){
        for i in 0..<n {
            autoreleasepool {
                let t = Double(i)/30.0, a = Double.pi*2*Double(i)/Double(n)
                rest(a,t,f == .cat ? 0.33:-0.33)
                c.props.pose(b,nil,t,-1)
                for eye in b.eyes {eye.scale.y = max(0.1,min(1,abs(Double(i)-Double(n)*0.69)/2.5))}
                pose(t,Double(i)/Double(n))
                let img = from.snapshot(atTime:t,with:CGSize(width:dim,height:dim),antialiasingMode:.multisampling4X)
                save(img.cgImage(forProposedRect:nil,context:nil,hints:nil)!,"\(f.rawValue)-\(name)-\(i)")
            }
        }
    }
    func action(_ kind:Pastime,_ n:Int){clip(kind == .feed ? "feed":"bath",n,800){_,u in
        for arm in b.arms {arm.isHidden = false}
        play.paint(b,kind,u)
    }}
    func five(_ side:Double){clip("five",60,800){t,_ in
        // Same reach as Controller.animatePlay, peaking one second in.
        face(side)
        let lift = min(1,max(0,1.7-abs(t-1)*1.7)), arm = b.arms[side>0 ? 0:1]
        b.base.eulerAngles = V(0,0,0)
        arm.isHidden = false
        arm.eulerAngles.z = -side*(0.35+1.58*lift)
        arm.scale.y = 1+0.54*lift
        if side<0 && abs(t-1)<0.34 {play.flash.position = V(-side*1.88,0.27,0.52);play.flash.isHidden = false}
    }}
    func gift(_ side:Double){
        c.secondary = side>0
        clip("gift",120,800){t,_ in face(side);c.together(.gift,t*1.7,t)}
        c.secondary = false
    }
    b.cold = false;b.outfit([])
    clip("idle",120,f == .robot ? 1000:700){_,_ in}
    switch f {
    case .robot,.cat:
        clip("work",60,700){t,_ in b.base.eulerAngles.y = 0.04;c.props.pose(b,.edit,t,-1)}
        clip("win",30,900){t,_ in
            b.base.position.y += t<0.8 ? 0.36*abs(sin(t*7.854)):0
            c.props.pose(b,nil,t,0.8)
        }
        if f == .cat {gift(1);five(1);clip("crash",150,800){_,u in play.crash(b,u)}}
        else {
            clip("ask",60,700){t,_ in c.props.pose(b,.ask,t,-1)}
            clip("flag",120,900){t,u in
                b.base.eulerAngles.y = -0.1+0.1*sin(u*Double.pi*2)
                c.runtime.sign = .passed
                let sign = play.signs[.passed]!,arm = b.arms[1],w = sin(u*Double.pi*4)
                // Same pose as Controller.holdSign.
                arm.isHidden = false;arm.eulerAngles.z = 1.75+0.08*w
                sign.isHidden = false;sign.scale = V(1,1,1)
                sign.position = V(1.55,0.15+0.05*w,1.05)
                sign.eulerAngles = V(0,-0.15,0.08*w-0.1)
            }
        }
    case .rabbit:
        b.cold = true;b.outfit([])
        clip("rain",120,900){t,_ in
            c.surroundings(Ambience(umbrella:true,scarf:true),t)
            play.umbrella.isHidden = false
            play.umbrella.position = V(0.95,1.28,-1.5)
            play.umbrella.eulerAngles = V(0,0,-0.38)
            play.umbrella.scale = V(0.88,0.88,0.88)
        }
        b.cold = false;b.outfit([])
        gift(-1);five(-1)
        // The app dreams for seven seconds a scene; the film shows three in six and lets a click end it.
        clip("dream",210,900){t,_ in
            play.paint(b,.nap,0.5+0.1*sin(t))
            for eye in b.eyes {eye.scale.y = 0.1}
            play.imagine([.umbrella,.snack,.gift][min(2,Int(t/1.75))],f)
            play.dream.isHidden = t>=5.2
            play.dream.position.y = 1.6+0.05*sin(t*1.3)
            play.vision.eulerAngles.y = 0.5*sin(t*0.8)
        }
    case .shiba:
        action(.feed,180)
        prefs.set([0,1,2,3,0,1],forKey:"finds."+f.name)
        play.began = 12.002
        clip("dig",210,900){_,u in
            for arm in b.arms {arm.isHidden = false}
            play.paint(b,.dig,u)
        }
        prefs.removeObject(forKey:"finds."+f.name)
    case .panda:
        action(.bath,180)
        // The visitor leans in from the right edge, so its own window supplies the crop.
        c.pet.setFrameOrigin(NSPoint(x:c.area.minX,y:c.area.minY))
        let guest = Guest(f,c,0),door = SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil)
        guest.panel.orderOut(nil)
        door.scene = guest.bot.stage
        door.pointOfView = guest.bot.pointOfView
        guest.bot.stage.background.contents = NSColor.clear
        for node in guest.bot.stage.rootNode.childNodes where node.geometry is SCNPlane {node.isHidden = true}
        // Fourteen seconds on the desktop, seven here: skip the quiet middle.
        clip("visit",210,900,door){t,_ in guest.pose(t<4.4 ? t:t+7)}
        guest.leave()
    case .penguin:
        clip("card",120,900){t,u in
            b.base.eulerAngles.y = -0.1+0.1*sin(u*Double.pi*2)
            let arm = b.arms[1],w = sin(u*Double.pi*4)
            arm.isHidden = false;arm.eulerAngles.z = 1.75+0.08*w
            play.card.isHidden = false;play.card.scale = V(1,1,1)
            play.card.position = V(1.55,0.15+0.05*w,1.05)
            play.card.eulerAngles = V(0,-0.15,0.08*w-0.1)
        }
    default:break
    }
}
