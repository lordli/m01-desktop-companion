import AVFoundation
import Cocoa
import SpriteKit

// Akane talks, watches the weather and the calendar, and has opinions. The pets keep reporting the work.
enum Stance:String,CaseIterable {
    case stand,crossed,scold,shy,wave,flick,watch,umbrella,stretch,stomp,tea
    // Some paintings already speak; their quiet face is a separate file.
    var rest:String {[.scold,.wave].contains(self) ? rawValue+"-rest":rawValue}
    var talk:String {[.scold,.wave,.stretch].contains(self) ? rawValue:rawValue+"-talk"}
    var blink:String {[.crossed,.stretch].contains(self) ? rawValue:rawValue+"-blink"}
    // Where the ponytail hangs, as a fraction of the picture from its lower left corner.
    var hair:CGPoint {self == .flick ? CGPoint(x:0.80,y:0.83):CGPoint(x:0.67,y:0.80)}
    static func image(_ name:String)->NSImage? {Bundle.main.image(forResource:"akane-"+name)}
}
struct Remark {
    let stance:Stance,text:String
    init(_ s:Stance,_ t:String){stance=s;text=t}
    // Models put the gesture in front: "[shy] ...".
    static func read(_ line:String)->Remark {
        let s=line.trimmingCharacters(in:.whitespacesAndNewlines)
        guard s.hasPrefix("["),let end=s.firstIndex(of:"]") else{return Remark(.stand,s)}
        let tag=s[s.index(after:s.startIndex)..<end].lowercased()
        return Remark(Stance(rawValue:tag) ?? .stand,s[s.index(after:end)...].trimmingCharacters(in:.whitespaces))
    }
    static let small=[Remark(.crossed,"哼，我只是剛好在這裡，才不是在陪你。"),Remark(.flick,"看什麼看？…頭髮有亂掉嗎？"),Remark(.tea,"茶泡好了。多泡了一杯而已，別想太多。"),
        Remark(.scold,"背挺直！你的坐姿我看不下去了。"),Remark(.shy,"你認真的樣子…還、還可以啦。"),Remark(.stretch,"嗯…坐太久了，你也起來動一動。"),
        Remark(.stand,"有話就說，我又沒說不聽。"),Remark(.watch,"你已經多久沒喝水了？我可是有在算。"),Remark(.crossed,"別一直看我，做你的事。"),
        Remark(.flick,"沒有我，你的桌面該有多無聊啊。"),Remark(.shy,"…你今天，還好嗎？只是問問。"),Remark(.tea,"安靜一點也不錯。有你在的那種。")]
    static let busy=[Remark(.crossed,"讓 AI 幫你做事，你倒是挺悠閒的嘛。"),Remark(.scold,"交代得那麼模糊，難怪它們要想半天。"),Remark(.tea,"它們在忙，你就趁現在休息一下，笨蛋。"),Remark(.watch,"等它們做完，記得自己檢查一遍。")]
    static let done=[Remark(.flick,"做完了？嗯，算你會用人。"),Remark(.crossed,"別急著開心，先確認結果對不對。"),Remark(.wave,"辛苦了！…我是說它們，不是說你。")]
    static let error=[Remark(.scold,"出錯了吧？先看訊息，別亂猜。"),Remark(.shy,"失敗一次而已…我又不會笑你。")]
    static let pats=[Remark(.shy,"你、你幹嘛突然摸頭！"),Remark(.stomp,"頭髮會亂啦！…再一下下就好。"),Remark(.crossed,"哼，手倒是挺溫柔的。")]
    static let pokes=[Remark(.stomp,"戳夠了沒有！"),Remark(.scold,"再戳我就生氣了喔？")]
    static let replies=[Remark(.crossed,"這種事你自己想，我又不是搜尋引擎。"),Remark(.scold,"說清楚一點，不然我怎麼幫你？"),Remark(.shy,"我有在聽啦…你繼續說。"),Remark(.flick,"哼，這題我知道，但是不告訴你。")]
    static let rest=[Remark(.scold,"連續工作 50 分鐘了，給我起來走一走！"),Remark(.tea,"休息時間。喝口水，我陪你…順便而已。")]
    static func hour(_ h:Int)->Remark {
        switch h {
        case 5..<11:return Remark(.wave,"早安。我可沒有特地等你喔。")
        case 11..<14:return Remark(.watch,"該吃午餐了，別又隨便解決。")
        case 14..<18:return Remark(.tea,"下午了，喝杯茶再繼續吧。")
        case 18..<23:return Remark(.crossed,"還在忙？晚餐吃了沒有？")
        default:return Remark(.scold,"都幾點了，還不快去睡！")
        }
    }
    static var all:[Remark] {small+busy+done+error+pats+pokes+replies+rest+[6,12,15,20,2].map(hour)}
}

final class KeyPanel:NSPanel {override var canBecomeKey:Bool {true}}
final class AkaneView:SKView {
    weak var owner:Akane?
    private var from=CGPoint.zero,origin=CGPoint.zero,moved=false
    override func acceptsFirstMouse(for event:NSEvent?)->Bool {true}
    override func mouseDown(with e:NSEvent){from=NSEvent.mouseLocation;origin=window?.frame.origin ?? .zero;moved=false}
    override func mouseDragged(with e:NSEvent){
        let p=NSEvent.mouseLocation
        if hypot(p.x-from.x,p.y-from.y)>4 {moved=true}
        if moved {owner?.move(CGPoint(x:origin.x+p.x-from.x,y:origin.y+p.y-from.y))}
    }
    override func mouseUp(with e:NSEvent){
        guard let owner else{return}
        if moved {owner.dropped();return}
        owner.touched(e.locationInWindow.y/max(1,bounds.height),uptime())
    }
    override func rightMouseDown(with e:NSEvent){if let menu=owner?.menu() {NSMenu.popUpContextMenu(menu,with:e,for:self)}}
}

final class Akane:NSObject,SKSceneDelegate,NSTextFieldDelegate {
    static var on=false
    static let heights:[CGFloat]=[240,330,440],pauses=[60.0,120,300,.infinity]
    unowned let c:Controller
    let panel=NSPanel(contentRect:NSRect(x:0,y:0,width:220,height:330),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:true)
    let bubble=NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:true)
    let box=KeyPanel(contentRect:NSRect(x:0,y:0,width:270,height:44),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:true)
    let words=NSTextField(labelWithString:""),field=NSTextField()
    let view=AkaneView(frame:NSRect(x:0,y:0,width:220,height:330)),scene=SKScene(size:CGSize(width:220,height:330))
    let body=SKSpriteNode(),ghost=SKSpriteNode()
    lazy var speech=AVSpeechSynthesizer()
    private(set) var stance=Stance.stand
    private(set) var shown=""
    private var textures=[String:SKTexture](),mask=[UInt8](),crown:CGFloat=0.95
    private var since=0.0,mouth=0.0,look=0.0
    var until=0.0,nextTalk=uptime()+25,nextAct=uptime()+12,pokes=[Double](),reaction:(at:Double,line:Remark)?
    var pool=[Remark](),poolKey="",filling=false,thinking=false,history=[(String,String)](),recent=[String]()
    private static let across=128,down=192
    init(_ c:Controller){
        self.c=c
        super.init()
        for p in [panel,bubble,box] {
            p.isOpaque=false;p.backgroundColor = .clear;p.hasShadow=false;p.level = .floating;p.hidesOnDeactivate=false
            p.collectionBehavior=[.canJoinAllSpaces,.ignoresCycle];p.isReleasedWhenClosed=false
        }
        view.owner=self;view.allowsTransparency=true;view.preferredFramesPerSecond=30
        scene.backgroundColor = .clear;scene.scaleMode = .resizeFill;scene.delegate=self
        for n in [body,ghost] {n.anchorPoint = .zero;n.subdivisionLevels=2;scene.addChild(n)}
        ghost.alpha=0;ghost.zPosition=1
        view.presentScene(scene);panel.contentView=view
        let card=NSView()
        card.wantsLayer=true
        card.layer?.cornerRadius=16;card.layer?.borderWidth=1.5
        card.layer?.backgroundColor=NSColor(srgbRed:1,green:0.985,blue:0.975,alpha:0.97).cgColor
        card.layer?.borderColor=NSColor(srgbRed:0.48,green:0.25,blue:0.38,alpha:0.8).cgColor
        words.maximumNumberOfLines=0;words.cell?.wraps=true;words.font = .systemFont(ofSize:13.5,weight:.medium)
        words.textColor=NSColor(srgbRed:0.25,green:0.13,blue:0.22,alpha:1)
        card.addSubview(words);bubble.contentView=card;bubble.ignoresMouseEvents=true
        field.frame=NSRect(x:8,y:8,width:254,height:28);field.bezelStyle = .roundedBezel;field.font = .systemFont(ofSize:13.5);field.delegate=self
        box.contentView!.addSubview(field)
        take(.stand,uptime());resize()
    }

    // MARK: window
    func show(_ on:Bool){
        Akane.on=on
        view.isPaused = !on
        if on {
            let a=c.area,x=prefs.object(forKey:"akaneX") as? Double ?? a.maxX-panel.frame.width-230,y=prefs.object(forKey:"akaneY") as? Double ?? a.minY
            move(CGPoint(x:x,y:y));panel.orderFrontRegardless()
        }else{for p in [panel,bubble,box] {p.orderOut(nil)};hush()}
    }
    func resize(){
        let h=Akane.heights[min(2,max(0,prefs.object(forKey:"akaneSize") as? Int ?? 1))],size=CGSize(width:h*2/3,height:h)
        let foot=CGPoint(x:panel.frame.midX,y:panel.frame.minY)
        panel.setContentSize(size);scene.size=size
        for n in [body,ghost] {n.size=size}
        move(CGPoint(x:foot.x-size.width/2,y:foot.y))
    }
    func move(_ p:CGPoint){
        let size=panel.frame.size,middle=CGPoint(x:p.x+size.width/2,y:p.y+size.height/2)
        let a=NSScreen.screens.first{$0.frame.contains(middle)}?.visibleFrame ?? c.area
        panel.setFrameOrigin(CGPoint(x:max(a.minX-size.width*0.2,min(p.x,a.maxX-size.width*0.8)),y:max(a.minY-size.height*0.03,min(p.y,a.maxY-size.height*0.95))))
        follow()
    }
    func dropped(){prefs.set(Double(panel.frame.minX),forKey:"akaneX");prefs.set(Double(panel.frame.minY),forKey:"akaneY")}
    private func follow(){
        let f=panel.frame,a=(panel.screen ?? NSScreen.main)?.visibleFrame ?? c.area,s=bubble.frame.size
        var x=f.midX-s.width/2,y=f.minY+f.height*crown+3
        if y+s.height>a.maxY {y=a.maxY-s.height;x=f.midX>a.midX ? f.minX-s.width+f.width*0.2:f.maxX-f.width*0.2}
        bubble.setFrameOrigin(CGPoint(x:max(a.minX,min(x,a.maxX-s.width)),y:y))
        box.setFrameOrigin(CGPoint(x:max(a.minX,min(f.midX-box.frame.width/2,a.maxX-box.frame.width)),y:max(a.minY,f.minY+f.height*0.08)))
    }
    func menu()->NSMenu {
        let m=NSMenu()
        for (title,tag) in [("跟緋音聊天",0),("今天的安排",1),("放大／縮小",2),("用語音說話",3),("讓緋音休息",4)] {
            let i=m.addItem(withTitle:L(title),action:#selector(pick(_:)),keyEquivalent:"");i.target=self;i.tag=tag
            if tag==3 {i.state=prefs.bool(forKey:"akaneVoice") ? .on:.off}
        }
        return m
    }
    @objc func pick(_ item:NSMenuItem){
        switch item.tag {
        case 0:openChat()
        case 1:say(day(),.watch,uptime())
        case 2:prefs.set(((prefs.object(forKey:"akaneSize") as? Int ?? 1)+1)%3,forKey:"akaneSize");resize();dropped()
        case 3:prefs.set(!prefs.bool(forKey:"akaneVoice"),forKey:"akaneVoice");hush()
        default:c.toggleAkane()
        }
    }

    // MARK: drawing
    private func texture(_ name:String)->SKTexture? {
        if let hit=textures[name] {return hit}
        guard let image=Stance.image(name) ?? Stance.image(stance.rawValue) else{return nil}
        let made=SKTexture(image:image);textures[name]=made
        return made
    }
    func take(_ s:Stance,_ t:Double){
        guard s != stance || shown.isEmpty else{return}
        ghost.texture=body.texture;ghost.alpha=shown.isEmpty ? 0:1
        // Only one pose stays in memory; a full wardrobe would be large.
        stance=s;since=t;textures=[:];shown=""
        face(s.rest)
        var data=[UInt8](repeating:0,count:Akane.across*Akane.down)
        if let cg=Stance.image(s.rawValue)?.cgImage(forProposedRect:nil,context:nil,hints:nil) {
            data.withUnsafeMutableBytes{raw in
                CGContext(data:raw.baseAddress,width:Akane.across,height:Akane.down,bitsPerComponent:8,bytesPerRow:Akane.across,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:CGImageAlphaInfo.alphaOnly.rawValue)?
                    .draw(cg,in:CGRect(x:0,y:0,width:Akane.across,height:Akane.down))
            }
        }
        mask=data
        // Top of the painted figure: sitting down brings the bubble with her.
        crown=1-CGFloat((data.firstIndex{$0>60} ?? 0)/Akane.across)/CGFloat(Akane.down)
    }
    private func face(_ name:String){
        guard name != shown,let t=texture(name) else{return}
        body.texture=t;shown=name
    }
    // Transparent parts of the picture let clicks through to whatever is underneath.
    func solid(_ p:CGPoint)->Bool {
        let f=panel.frame,x=Int((p.x-f.minX)/f.width*CGFloat(Akane.across)),y=Int((1-(p.y-f.minY)/f.height)*CGFloat(Akane.down))
        guard (0..<Akane.across).contains(x),(0..<Akane.down).contains(y) else{return false}
        return mask[y*Akane.across+x]>60
    }
    static let columns=8,rows=16
    static let still:[SIMD2<Float>]=(0...rows).flatMap{r in (0...columns).map{SIMD2(Float($0)/Float(columns),Float(r)/Float(rows))}}
    // One painting, many moving parts: the head turns, the hair trails, the chest breathes and the skirt swings.
    func bent(_ t:Double)->[SIMD2<Float>] {
        let age=t-since,settle=exp(-age*3.2)
        let breath=Float(sin(t*2.1))*0.0022,sway=Float(sin(t*0.9))*0.0045,wind=Float(sin(t*1.7)+0.5*sin(t*2.9))
        let kick=Float(settle*sin(age*13)),nod=Float(look)*0.010+Float(sin(t*0.7))*0.004+kick*0.010
        let shake:Float=stance == .stomp && age<1.1 ? Float(abs(sin(age*17)))*0.010:0
        let lift:Float=stance == .stretch ? Float(min(1,age/1.2))*0.012:0
        let spot=stance.hair,hx=Float(spot.x),hy=Float(spot.y)
        return Akane.still.map{p in
            var q=p
            let up=p.y*p.y
            q.x+=sway*up;q.y+=(breath+lift)*min(1,p.y*1.4)-shake*p.y
            let head=min(1,max(0,(p.y-0.80)/0.10))
            q.x+=nod*head
            let dx=(p.x-hx)/0.13,dy=(p.y-hy)/0.15,trail=exp(-(dx*dx+dy*dy))
            q.x+=(wind*0.0050-nod*0.7+kick*0.012)*trail;q.y+=wind*0.0018*trail
            let sy=(p.y-0.30)/0.10,cloth=exp(-sy*sy)
            q.x+=(Float(sin(t*1.25+0.8))*0.0045-kick*0.012)*cloth
            return q
        }
    }
    func update(_ time:TimeInterval,for scene:SKScene){draw(uptime(),NSEvent.mouseLocation)}
    func draw(_ t:Double,_ p:CGPoint){
        guard Akane.on else{return}
        let f=panel.frame
        let hit=solid(p)
        if panel.ignoresMouseEvents == hit && NSEvent.pressedMouseButtons==0 {panel.ignoresMouseEvents = !hit}
        look+=(atan((p.x-f.midX)/420)-look)*0.08
        let speaking=t<mouth && Int(t*7.5)%5<3,wink=t.truncatingRemainder(dividingBy:4.6)<0.13
        if stance == .crossed && t>mouth && t-since>2.2 {face("crossed-peek")}
        else if stance == .wave && Int((t-since)*4.5)%2==1 && t-since<3 {face("wave-2")}
        // A blink that would also change the mouth is skipped.
        else if wink && (stance.talk != stance.rawValue || speaking) {face(stance.blink)}
        else {face(speaking ? stance.talk:stance.rest)}
        ghost.alpha=max(0,1-(t-since)/0.16)
        let grid=SKWarpGeometryGrid(columns:Akane.columns,rows:Akane.rows,sourcePositions:Akane.still,destinationPositions:bent(t))
        body.warpGeometry=grid;ghost.warpGeometry=ghost.alpha>0 ? grid:nil
    }

    // MARK: talking
    func hush(){if speech.isSpeaking {speech.stopSpeaking(at:.immediate)}}
    func say(_ text:String,_ s:Stance,_ t:Double,keep:Bool=false){
        take(s,t)
        words.preferredMaxLayoutWidth=250;words.stringValue=text
        let size=words.sizeThatFits(NSSize(width:250,height:600))
        words.frame=NSRect(x:15,y:10,width:size.width,height:size.height)
        bubble.setContentSize(NSSize(width:size.width+30,height:size.height+20))
        follow();bubble.alphaValue=1
        if panel.isVisible {bubble.orderFrontRegardless()}
        let spell=Double(text.count)*(Language.index==1 ? 0.055:0.15)
        mouth=t+min(9,max(0.8,spell));until=t+(keep ? 60:min(22,3.2+spell*1.25))
        nextAct=until+Double.random(in:9...20);rest(until)
        hush()
        if prefs.bool(forKey:"akaneVoice") && !preview {
            let line=AVSpeechUtterance(string:text)
            line.voice=AVSpeechSynthesisVoice(language:["zh-TW","en-US","ja-JP","zh-CN","ko-KR"][Language.index])
            line.pitchMultiplier=1.12;line.volume=0.8
            speech.speak(line)
        }
    }
    func say(_ r:Remark,_ t:Double){say(L(r.text),r.stance,t)}
    private func rest(_ t:Double){nextTalk=t+Akane.pauses[min(3,max(0,prefs.object(forKey:"akaneTalk") as? Int ?? 1))]*Double.random(in:0.8...1.25)}
    // Never the same line twice in a row, nor soon after.
    func choose(_ lines:[Remark])->Remark {
        let line=lines.filter{!recent.contains($0.text)}.randomElement() ?? lines.randomElement()!
        recent=Array((recent+[line.text]).suffix(9))
        return line
    }
    // The pet reports first; she only has an opinion about it, and not every time.
    func worked(_ kind:String,_ t:Double){
        guard Akane.on,["回覆","錯誤"].contains(kind),reaction==nil,kind=="錯誤" || Int.random(in:0..<3)==0 else{return}
        reaction=(t+9,choose(kind=="錯誤" ? Remark.error:Remark.done))
    }
    func tick(_ t:Double){
        guard Akane.on else{return}
        guard panel.isVisible,!c.runtime.quiet else{
            if bubble.isVisible {bubble.orderOut(nil);until=0};hush();reaction=nil;nextTalk=max(nextTalk,t+20);return
        }
        if t<until {bubble.alphaValue=min(1,(until-t)/0.35);return}
        if bubble.isVisible {bubble.orderOut(nil)}
        if stance != .stand && t>nextAct-7 {take(.stand,t)}
        guard !thinking else{return}
        if let line=c.upcoming(t) {c.journal.append("行事曆即將開始","提醒");say(line,.watch,t);return}
        if c.deadline==nil,let line=c.morning(t) ?? c.life.check(t,c.bot.friend,c.jobs.count) {
            c.journal.append("生活提醒","提醒")
            let sky=line==c.life.weather
            say(sky ? weather():L(line),sky ? (c.life.wet ? .umbrella:.wave):line.contains("\n") ? .watch:Remark.rest.first{$0.text==line}?.stance ?? .stand,t);return
        }
        // Nobody is listening: wait for them to come back.
        if !preview && m01IdleSeconds()>300 {nextTalk=max(nextTalk,t+20);return}
        // Small talk waits while the pets have something to report or need an answer.
        guard !box.isVisible,!c.pets.contains(where:{$0.showingAlert || !$0.tasks.pending.isEmpty}),!c.jobs.contains(where:{$0.phase == .ask}) else{return}
        if let r=reaction,t>=r.at {reaction=nil;say(r.line,t);return}
        if t>=nextTalk {say(chat(t),t);return}
        if t>=nextAct {
            take([.flick,.stretch,.tea,.crossed,.watch].filter{$0 != stance}.randomElement()!,t)
            nextAct=t+Double.random(in:16...30)
        }
    }
    func weather()->String {
        let now=c.life.freshWeather
        if now.isEmpty {return L("天氣？你還沒告訴我你在哪個城市。去控制中心設定，我才不想用猜的。")}
        return now+"\n"+L(c.life.wet ? "記得帶傘。淋濕了我可不管…騙你的，拿著。":(c.life.degrees ?? 22)>=30 ? "熱成這樣，水要喝夠，聽到沒有？":(c.life.degrees ?? 22)<=14 ? "很冷，外套穿上。這是命令，不是關心。":"天氣還可以，偶爾出門走走吧。")
    }
    func day()->String {
        guard let rows=c.agenda(Date()) else{return L("行事曆沒有開，我怎麼會知道你的行程？")}
        return rows.isEmpty ? L("今天沒有接下來的行程。難得清閒，別浪費了。"):L("聽好了，今天還有這些：")+"\n"+rows.prefix(5).map{String($0.prefix(34))}.joined(separator:"\n")
    }
    func chat(_ t:Double)->Remark {
        let hour=Calendar.current.component(.hour,from:Date())
        refill(hour)
        if !pool.isEmpty && Bool.random() {return pool.removeFirst()}
        var lines=Remark.small+[Remark.hour(hour)]
        if !c.jobs.isEmpty {lines=Remark.busy+Remark.small.prefix(4)}
        else if !c.life.freshWeather.isEmpty,Int.random(in:0..<8)==0 {return Remark(c.life.wet ? .umbrella:.stand,weather())}
        return choose(lines)
    }

    // MARK: Claude
    static let persona="你是緋音，26 歲的成年女性，住在使用者的電腦桌面。個性傲嬌、優雅、有點冒失：嘴上不饒人、會吐槽和回嘴，其實很關心對方。不辱罵、不貶低、不說露骨的話；對方難過或求助時，收起傲嬌，認真溫柔地回應。"
    static let gestures="每句最前面用方括號標一個動作，只能從這些選："+Stance.allCases.map{"["+$0.rawValue+"]"}.joined(separator:" ")+"。"
    func refill(_ hour:Int){
        let scene=["深夜","早晨","午後","晚上"][hour/6]+"，"+(c.jobs.isEmpty ? "對方在休息":"對方正在忙工作")+"。"
        if poolKey != scene+Language.name {pool=[]}
        guard pool.isEmpty,!filling,Claude.ready else{return}
        filling=true
        Claude.generate(Akane.persona+"用"+Language.name+"寫八句不同的碎念，每句一行，最多二十五個字，英文最多十四個單字。"+Akane.gestures+Claude.rules,scene){[weak self] text in
            guard let self else{return}
            self.filling=false;self.poolKey=scene+Language.name
            self.pool=text.split(whereSeparator:{$0.isNewline}).map{Remark.read(String($0))}.compactMap{r in Claude.clean(r.text).first.map{Remark(r.stance,$0)}}.filter{Claude.fits($0.text)}
        }
    }
    func openChat(){
        field.placeholderString=L("跟緋音說…");field.stringValue=""
        follow();box.makeKeyAndOrderFront(nil);box.makeFirstResponder(field)
        if stance == .stand {take(.crossed,uptime())}
    }
    func control(_ control:NSControl,textView:NSTextView,doCommandBy selector:Selector)->Bool {
        if selector==#selector(NSResponder.cancelOperation(_:)) {box.orderOut(nil);return true}
        // Return also confirms Chinese and Japanese input; the field only reports it once composing is over.
        guard selector==#selector(NSResponder.insertNewline(_:)) else{return false}
        let q=field.stringValue.trimmingCharacters(in:.whitespacesAndNewlines);field.stringValue=""
        if q.isEmpty {box.orderOut(nil)} else {ask(q)}
        return true
    }
    func controlTextDidEndEditing(_ n:Notification){if !thinking {box.orderOut(nil)}}
    func ask(_ q:String){
        let t=uptime(),low=q.lowercased(),has={(keys:[String]) in keys.contains{low.contains($0)}}
        // The calendar and the forecast are answered here, so they are never sent anywhere.
        if has(["天氣","天气","weather","天気","날씨"]) {say(weather(),c.life.wet ? .umbrella:.stand,t);return}
        if has(["行程","行事曆","日历","calendar","schedule","予定","일정"]) {say(day(),.watch,t);return}
        guard Claude.ready || c.localChatter else{say(choose(Remark.replies),t);return}
        guard !thinking else{return}
        thinking=true
        say("…",.crossed,t,keep:true);mouth=t
        let done:(String)->Void={[weak self] text in
            guard let self else{return}
            self.thinking=false
            guard !text.isEmpty else{self.say(self.choose(Remark.replies),uptime());return}
            let r=Remark.read(text)
            self.history=Array((self.history+[(q,r.text)]).suffix(5))
            if !self.c.runtime.quiet {self.say(String(r.text.prefix(260)),r.stance,uptime())}
        }
        let past=history.map{"對方："+$0.0+"\n緋音："+$0.1}.joined(separator:"\n")
        let input=(past.isEmpty ? "":past+"\n")+"對方："+String(q.prefix(600))
        let system=Akane.persona+"使用"+Language.name+"，用一到三句話回答。只能聊天，看不到螢幕、行事曆，也不能操作電腦。"+Akane.gestures+"只標一個動作，不寫名字。"
        if Claude.ready {Claude.generate(system,input,timeout:45,done)} else {LocalAI.generate(system,input,done)}
    }
    func touched(_ height:CGFloat,_ t:Double){
        guard !c.runtime.quiet else{openChat();return}
        pokes=pokes.filter{t-$0<4}+[t]
        if pokes.count>=4 {pokes=[];box.orderOut(nil);say(choose(Remark.pokes),t)}
        else if height>0.80 {say(choose(Remark.pats),t)}
        else if box.isVisible {box.orderOut(nil)}
        else {openChat()}
    }
}
extension Controller {
    @objc func toggleAkane(){
        let on = !Akane.on
        if !preview {prefs.set(!on,forKey:"noAkane")}
        akane.show(on)
        menu.item(withTitle:L("緋音"))?.state=on ? .on:.off
        if on {akane.say(Remark(.wave,"哼，你總算來了。"),uptime())}
    }
}
