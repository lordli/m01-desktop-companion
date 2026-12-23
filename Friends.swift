import Cocoa
import SceneKit

enum Friend: Int, CaseIterable {
    case robot, cat, rabbit, penguin, shiba, panda, dino
    var name:String { ["M-01","橘子","棉花","墨墨","阿栗","糰子","芽芽"][rawValue] }
    var label:String { ["M-01　維修機器人","橘子　虎斑貓","棉花　垂耳兔","墨墨　耳機企鵝","阿栗　柴犬","糰子　熊貓","芽芽　小恐龍"][rawValue] }
    var chatter:[String] {
        switch self {
        case .robot: return ["嗯…螺絲都還在。","咕嚕…好想滑個坡。","剛剛那顆像素動了耶。","欸，我剛剛數到哪了？","嗯哼～今天輪子很順。","小聲一點…我在巡邏。","我的影子變淡了耶。","嘿，還有三格勇氣。"]
        case .cat: return ["鍵盤還熱嗎？想躺。","剛才那隻滑鼠呢？","呼嚕…再摸一下。","這個角落歸我了。"]
        case .rabbit: return ["咦？有人拆零食嗎？","今天也想蹦高一點。","耳朵借你，慢慢說。","想吃一小口蘋果。"]
        case .shiba: return ["聽到散步兩個字了嗎？","巡邏一圈回來啦！","球丟遠一點，汪！"]
        case .panda: return ["先讓我抱一下竹子。","這裡好適合滾一圈。","坐著也能陪你呀。"]
        case .dino: return ["吼！小小聲的那種。","這個按鍵長得好像化石。","我的背鰭又長高了嗎？"]
        case .penguin: return ["這首歌適合搖擺。","再滑兩步就到南極了。","噓…副歌來了。","冰塊加兩顆，謝謝。"]
        }
    }
}
func rgb(_ n:Int)->NSColor {
    NSColor(srgbRed:CGFloat(n>>16)/255,green:CGFloat((n>>8)&255)/255,blue:CGFloat(n&255)/255,alpha:1)
}
@discardableResult func oval(_ p:SCNNode,_ v:V,_ size:V,_ c:NSColor)->SCNNode {
    let ball = SCNSphere(radius:1)
    ball.segmentCount = 36
    let n = part(p,ball,v,c)
    n.scale = size
    ball.firstMaterial?.specular.contents = NSColor(white:0.09,alpha:1)
    return n
}
extension Bot {
    func dress(_ f:Friend){
        friend = f
        base.childNodes.forEach{$0.removeFromParentNode()}
        head.childNodes.forEach{$0.removeFromParentNode()}
        arms.removeAll(); eyes.removeAll(); wheels.removeAll(); paws.removeAll(); ears.removeAll()
        tail = nil
        head.position.y = 0.93; base.eulerAngles.z = 0
        if f == .robot {robot();return}
        let cat = f == .cat, bun = f == .rabbit, bird = f == .penguin
        let cream = rgb(0xfff4d9), orange = rgb(0xfa992d), blue = rgb(0x182a4c)
        let pink = rgb(0xff8d9c), stripe = rgb(0xad4217), teal = rgb(0x10a79f)
        let dog=f == .shiba, panda=f == .panda, dino=f == .dino
        let coat:NSColor
        switch f {
        case .shiba:coat=rgb(0xe97c28)
        case .panda:coat=rgb(0xfffaf1)
        case .dino:coat=rgb(0x43c4a2)
        default:coat=cat ? orange : bun ? rgb(0xffe5eb) : blue
        }
        base.addChildNode(head)
        oval(base,V(0,-0.65,0),V(0.85,0.88,0.69),coat)
        oval(base,V(0,-0.72,0.28),V(0.69,0.73,0.48),cream)
        oval(head,V(),V(1.19,1.02,0.95),coat)
        if cat {
            let pivot = part(base,nil,V(0.55,-1.03,-0.32))
            tail = pivot
            for i in 0...18 {
                let a = CGFloat(i)*0.13
                oval(pivot,V(0.96*sin(a),0.9*(1-cos(a)),0),V(0.195,0.2,0.195),i>15 ? cream : (i/3)%2==0 ? stripe : orange)
            }
            for i:CGFloat in [-1,0,1]{
                oval(head,V(i*0.24,0.79,0.55),V(0.08,0.31,0.085),stripe).eulerAngles.x = -0.76
            }
        }
        if dog || dino {
            let pivot=part(base,nil,V(0.54,-1,-0.3))
            tail=pivot
            for i in 0...15 {
                let u=CGFloat(i)/15, a=u*4.55
                let radius=dog ? 0.22:0.36-0.28*u
                let point=dog ? V(0.55+0.45*sin(a),0.46-0.45*cos(a),0):V(u*1.33,0.68*u*u-0.06,-u*0.3)
                oval(pivot,point,V(radius,radius,radius),dog && i>9 ? cream:coat)
                if dino && i%4==1 {part(pivot,SCNCone(topRadius:0.035,bottomRadius:0.13,height:0.3),V(point.x,point.y+radius,point.z),orange)}
            }
        }
        if dino {
            for i in -1...1 {
                let fin=part(head,SCNCone(topRadius:0.065,bottomRadius:0.32,height:0.6),V(CGFloat(i)*0.55,i==0 ? 1.15:0.98,0),orange)
                fin.eulerAngles.z = -CGFloat(i)*0.45
            }
            oval(head,V(0,-0.28,0.87),V(0.70,0.37,0.40),rgb(0xb4efbc))
        }
        if bird {
            let band = part(head,SCNTorus(ringRadius:1.14,pipeRadius:0.084),V(),teal)
            band.eulerAngles.x = .pi/2
            band.scale.z = 0.93
        }
        for x:CGFloat in [-1,1]{
            let ear = part(head,nil,V(x*(bird ? 1.15:0.76),bird ? 0.05:0.65,0))
            ears.append(ear)
            if panda {
                oval(ear,V(0,0.22,0),V(0.41,0.40,0.27),blue)
                oval(ear,V(0,0.23,0.19),V(0.23,0.21,0.10),rgb(0x45597c))
                oval(head,V(x*0.5,0.02,0.79),V(0.34,0.39,0.16),blue).eulerAngles.z = -x*0.51
            } else if dino {
                ear.isHidden=true
                oval(head,V(x*0.24,-0.16,1.23),V(0.052,0.04,0.03),rgb(0x25715e))
                part(head,SCNCone(topRadius:0.09,bottomRadius:0.015,height:0.17),V(x*0.36,-0.61,1.01),snow)
            } else if cat || dog {
                if dog {
                    oval(head,V(x*0.5,0.38,0.79),V(0.16,0.08,0.07),cream)
                    oval(head,V(x*0.44,-0.37,0.60),V(0.62,0.40,0.31),cream)
                }
                for (r,h,z,c) in [(0.49,0.91,0.0,coat),(0.30,0.58,0.19,pink)] {
                    let cone = SCNCone(topRadius:0.065,bottomRadius:r,height:h)
                    let n = part(ear,cone,V(0,h*0.47,z),c)
                    n.scale.z = 0.68
                }
            } else if bun {
                oval(ear,V(0,0.73,0),V(0.33,0.93,0.29),coat)
                oval(ear,V(0,0.75,0.13),V(0.23,0.76,0.19),pink)
            } else {
                oval(ear,V(),V(0.28,0.49,0.48),ink)
                oval(ear,V(x*0.145,0,0),V(0.25,0.405,0.4),teal)
                oval(ear,V(x*0.32,0,0),V(0.095,0.23,0.23),cream)
                oval(head,V(x*0.38,-0.07,0.55),V(0.61,0.76,0.41),cream)
            }
            let eye = part(head,nil,V(x*0.46,0.025,bird || panda ? 0.96:0.88))
            eyes.append(eye)
            oval(eye,V(),V(0.148,0.205,0.102),rgb(0x271a26))
            oval(eye,V(-0.04,0.075,0.083),V(0.049,0.055,0.027),.white)
            oval(head,V(x*0.7,-0.22,bird ? 0.89:0.74),V(0.145,0.065,0.06),pink)
            if !bird && !dino {
                oval(head,V(x*0.158,-0.23,0.91),V(0.23,0.18,0.11),cream)
                oval(head,V(x*0.068,-0.23,1.018),V(0.084,0.022,0.018),ink).eulerAngles.z = x*0.38
            }
            let foot = part(base,nil,V(x*0.43,-1.32,0.28))
            paws.append(foot)
            oval(foot,V(),V(0.36,0.21,0.5),panda ? blue:bird ? orange : cream)
            let arm=part(base,nil,V(x*0.69,-0.29,0.18))
            oval(arm,V(0,-0.39,0),V(0.235,0.48,0.29),panda ? blue:coat)
            arms.append(arm)
            arm.eulerAngles.z = x*0.35
        }
        if !dino {
            let size=bird ? V(0.24,0.125,0.19):(panda || dog ? V(0.145,0.10,0.095):V(0.104,0.074,0.066))
            oval(head,V(0,-0.135,1.005),size,bird ? orange:(panda || dog ? ink:rgb(0x783c45)))
        }
        part(base,SCNTorus(ringRadius:0.712,pipeRadius:0.108),V(0,-0.275,0),dog ? .systemRed:panda ? .systemGreen:bun ? rgb(0xd85f84):teal)
        oval(base,V(0,-0.39,0.79),V(0.13,0.14,0.07),rgb(0xffbb20))
        animateFriend(0,false,false)
    }
    func animateFriend(_ t:Double,_ moving:Bool,_ sleep:Bool){
        guard friend != .robot else{return}
        head.position.y -= 0.42
        let stride = moving ? sin(t*11) : 0
        if friend == .rabbit {base.position.y = moving ? 0.20*abs(stride):0}
        if friend == .penguin {base.eulerAngles.z = moving ? stride*0.14:sin(t*3)*0.045}
        for i in 0...1 {
            let sign:CGFloat = i == 0 ? -1:1
            paws[i].position.y = -1.32+max(0,sign*stride)*0.15
            paws[i].position.z = 0.28+sign*stride*0.23
            let spread:CGFloat = friend == .rabbit ? 1.91 : 0.37
            ears[i].eulerAngles.z = -sign*(spread+sin(t*3+sign)*0.08+(sleep ? 0.28:0))
        }
        tail?.eulerAngles.z = sin(t*(friend == .shiba ? 6.0:2.2))*0.22
    }
}
