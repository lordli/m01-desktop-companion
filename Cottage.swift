import Cocoa
import SceneKit

extension Bot {
    func outfit(_ chosen:Set<Gear>){
        let clothes=cold ? chosen.union([.scarf]):chosen
        for n in [headwear,bodywear] {n.childNodes.forEach{$0.removeFromParentNode()}}
        head.addChildNode(headwear)
        base.addChildNode(bodywear)
        let gold=rgb(0xfebd2f),berry=rgb(0xc82254),navy=rgb(0x26385d)
        let robot=friend == .robot
        if clothes.contains(.glasses) {
            let z:CGFloat=robot ? 1.01:1.11
            for x:CGFloat in [-1,1] {
                part(headwear,SCNTorus(ringRadius:0.342,pipeRadius:0.042),V(x*0.45,0.03,z),navy).eulerAngles.x = .pi/2
                part(headwear,box(0.40,0.07,0.08,0.03),V(x*0.96,0.04,z-0.12),gold).eulerAngles.y=x*0.66
            }
            part(headwear,box(0.22,0.07,0.09,0.03),V(0,0.11,z),navy)
        }
        let y:CGFloat=robot ? 0.78:1.0
        if clothes.contains(.hat){
            let cap=part(headwear,nil,V(-0.13,y,0.21))
            cap.eulerAngles.z=0.14
            oval(cap,V(),V(0.67,0.39,0.63),rgb(0x3457cb))
            oval(cap,V(0,-0.07,0.43),V(0.67,0.075,0.63),navy)
            oval(cap,V(0,0.36,0),V(0.09,0.075,0.09),gold)
            oval(cap,V(0,0.12,0.59),V(0.115,0.115,0.04),gold)
        }
        if clothes.contains(.crown){
            let crown=part(headwear,nil,V(0,y+0.05,0.22))
            part(crown,SCNCylinder(radius:0.56,height:0.24),V(),gold)
            for i in 0..<7 {
                let a=CGFloat(i)*2*CGFloat.pi/7
                let x=sin(a)*0.45,z=cos(a)*0.45
                part(crown,SCNCone(topRadius:0.02,bottomRadius:0.22,height:0.45),V(x,0.30,z),gold)
                part(crown,SCNSphere(radius:0.075),V(x,0.53,z),berry)
            }
            oval(crown,V(0,0,0.56),V(0.12,0.13,0.05),cyan)
        }
        if clothes.contains(.scarf){
            let scarf=part(bodywear,nil,V(0,robot ? -0.04:-0.36,0.06))
            part(scarf,SCNTorus(ringRadius:0.79,pipeRadius:0.16),V(),berry)
            let end=part(scarf,box(0.33,0.82,0.16,0.08),V(-0.46,-0.34,0.8),berry)
            end.eulerAngles.z = -0.32
            part(end,box(0.34,0.09,0.17,0.03),V(0,-0.24,0),gold)
        }
        if clothes.contains(.pack){
            let pack=part(bodywear,nil,V(0.97,-0.45,-0.57))
            part(pack,box(0.94,1.14,0.74,0.2),V(),navy)
            part(pack,box(0.68,0.77,0.17,0.08),V(0.11,0,0.38),rgb(0x3870ef))
            for i:CGFloat in [-1,1] {
                part(pack,box(0.10,0.39,0.06,0.03),V(0.13-i*0.04,i*0.14,0.49),gold).eulerAngles.z = -0.61
            }
            part(pack,box(0.26,0.085,0.06,0.03),V(0.13,0,0.49),gold)
        }
    }
    func buildHouse(){
        stage.rootNode.addChildNode(heart)
        heart.isHidden=true
        let red=rgb(0xf64268)
        part(heart,box(0.36,0.36,0.17,0.065),V(),red).eulerAngles.z = .pi/4
        for x:CGFloat in [-1,1] {oval(heart,V(x*0.13,0.13,0),V(0.18,0.18,0.10),red)}
        stage.rootNode.addChildNode(house)
        house.isHidden=true
        let wood=rgb(0x9a5236),trim=rgb(0xf4c28c),teal=rgb(0x147c82)
        part(house,box(4.12,0.24,3.02,0.11),V(0,-1.58,0),wood)
        part(house,box(3.95,0.11,2.95,0.05),V(0,-1.43,0),trim)
        part(house,box(3.78,2.12,0.24,0.1),V(0,-0.35,-1.15),rgb(0xffdfb5))
        for i in 0..<6 {part(house,box(0.58,0.18,0.22,0.06),V(0,0.58+CGFloat(i)*0.16,-1.13),trim).scale.x=6-CGFloat(i)}
        for x:CGFloat in [-1,1] {
            part(house,box(0.22,2.14,0.28,0.07),V(x*1.84,-0.33,-0.98),wood)
            part(house,box(2.53,0.29,2.58,0.12),V(x*1.05,1.17,-0.33),teal).eulerAngles.z = -x*0.48
            let window=part(house,box(0.69,0.82,0.15,0.07),V(x*1.26,-0.05,-0.93),wood)
            for a:CGFloat in [-1,1] {for b:CGFloat in [-1,1] {
                part(window,box(0.245,0.29,0.10,0.035),V(a*0.147,b*0.175,0.09),rgb(0xffbf41))
            }}
        }
        part(house,box(0.45,0.78,0.45,0.07),V(1.34,1.4,-0.65),wood)
        part(house,box(0.56,0.16,0.55,0.04),V(1.34,1.83,-0.65),trim)
        oval(house,V(0,-1.34,0.31),V(1.40,0.12,1.1),rgb(0xe45a59))
        part(house,SCNCylinder(radius:0.22,height:0.37),V(-1.56,-1.17,0.68),rgb(0xeb885c))
        for i:CGFloat in [-1,0,1] {
            oval(house,V(-1.56+i*0.14,-0.83,0.68),V(0.115,0.32,0.14),rgb(0x45a564)).eulerAngles.z = -i*0.6
        }
        for i in 0..<3 {
            part(house,box(0.28,0.45+CGFloat(i)*0.1,0.46,0.04),V(1.13+CGFloat(i)*0.29,-1.13+CGFloat(i)*0.05,0.79),[teal,trim,copper][i])
        }
    }
    func atHome(_ inside:Bool,_ t:Double){
        if house.isHidden==inside {house.isHidden = !inside}
        if !inside {base.scale=V(1,1,1);return}
        base.scale=V(0.66,0.66,0.66)
        base.position.y = -0.23
        head.eulerAngles.x=0.26+0.05*sin(t*2)
        head.eulerAngles.z=0.16
        for eye in eyes {eye.scale.y=0.09}
    }
}
