let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
let b = Bot(frame:CGRect(x:0,y:0,width:400,height:400))
b.assemble()
for node in b.stage.rootNode.childNodes where node.geometry is SCNPlane {node.isHidden = true}
let prop = Props()
prop.build(b)
let render = SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil)
render.scene = b.stage
render.pointOfView = b.pointOfView
b.stage.background.contents = NSColor.clear
let folder = CommandLine.arguments[1]
for f in Friend.allCases {
    b.dress(f)
    let types = f.rawValue<2 ? ["idle","walk","work","win","ask"] : ["idle","walk"]
    for type in types {
        if type=="ask" && f == .cat {continue}
        let n = type=="win" ? 30: type=="idle" ? 120:60
        let dim = type=="idle" && f == .robot ? 1000:type=="walk" ? 500:700
        for i in 0..<n {
            autoreleasepool {
                let t = Double(i)/30.0, a = Double.pi*2*Double(i)/Double(n)
                let walk = type=="walk", work = type=="work", win = type=="win"
                let sign = f == .cat ? -1.0:1
                let bounce = win && t<0.8 ? abs(sin(t*7.854)) : 0
                b.base.eulerAngles.y = walk ? 0.80 : work ? 0.04 : sign*(-0.33+0.31*sin(a))
                b.base.position.y = (walk ? abs(sin(2*a))*0.07:0)+bounce*0.36
                b.head.eulerAngles = V(-0.22+0.065*cos(2*a),walk ? 0.19:0.15*sin(a+0.35),type=="ask" ? 0.16*sin(2*a):0.105*sin(a+0.5))
                b.head.position.y = 0.93+0.032*sin(2*a)
                b.animateFriend(t,walk,false)
                for eye in b.eyes {eye.scale.y = max(0.1,min(1,abs(Double(i)-Double(n)*0.69)/2.5))}
                for wheel in b.wheels {wheel.eulerAngles.x = walk ? 4*a:0}
                prop.pose(b,work ? .edit : type=="ask" ? .ask:nil,t,win ? 0.8:-1)
                let img = render.snapshot(atTime:t,with:CGSize(width:dim,height:dim),antialiasingMode:.multisampling4X)
                let png = NSBitmapImageRep(cgImage:img.cgImage(forProposedRect:nil,context:nil,hints:nil)!).representation(using:.png,properties:[:])!
                let path = folder+"/\(f.rawValue)-\(type)-\(i).png"
                try! png.write(to:URL(fileURLWithPath:path))
            }
        }
    }
}
