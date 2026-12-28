import EventKit
import Cocoa
import SceneKit

typealias V = SCNVector3
let snow = NSColor(white:0.94,alpha:1), ink = NSColor(white:0.09,alpha:1)
let alloy = NSColor(white:0.52,alpha:1), cyan = NSColor.cyan
let copper = NSColor(red:0.95,green:0.47,blue:0.21,alpha:1)
@discardableResult func part(_ p:SCNNode,_ g:SCNGeometry?,_ v:V,_ c:NSColor = snow)->SCNNode {
    let n = SCNNode(geometry:g)
    n.position = v
    if let g {
        let m = SCNMaterial()
        m.lightingModel = .blinn
        m.diffuse.contents = c
        m.specular.contents = NSColor(white:0.38,alpha:1)
        m.shininess = 0.55
        if c == cyan { m.emission.contents = cyan }
        g.materials = [m]
    }
    p.addChildNode(n)
    return n
}
func box(_ w:CGFloat,_ h:CGFloat,_ d:CGFloat,_ r:CGFloat)->SCNBox {
    let b = SCNBox(width:w,height:h,length:d,chamferRadius:r)
    b.chamferSegmentCount = 8
    return b
}
class Bot: SCNView {
    let heart=SCNNode()
    var cold=false
    let headwear=SCNNode(),bodywear=SCNNode(),house=SCNNode()
    let stage = SCNScene(), base = SCNNode(), head = SCNNode()
    var eyes = [SCNNode](), wheels = [SCNNode]()
    var friend = Friend.robot
    var paws = [SCNNode](), ears = [SCNNode]()
    var arms=[SCNNode]()
    var tail:SCNNode?
    var grab:CGPoint?, moved = false, offset=CGPoint.zero
    weak var owner:Controller?
    func assemble(){
        scene = stage
        backgroundColor = .clear
        antialiasingMode = .multisampling4X
        preferredFramesPerSecond = 30
        let root = stage.rootNode
        let cam = part(root,nil,V(0,3,10))
        cam.camera = SCNCamera()
        cam.camera!.usesOrthographicProjection = true
        cam.camera!.orthographicScale = 2.48
        cam.look(at:V(0,0,0))
        pointOfView = cam
        for (pos,power,color) in [(V(-4,6,5),1050,NSColor.white),(V(4,3,-3),1250,NSColor.systemTeal),(V(3,1,5),500,NSColor.systemOrange)]{
            let l = part(root,nil,pos)
            l.light = SCNLight()
            l.light!.type = .omni
            l.light!.intensity = CGFloat(power)
            l.light!.color = color
        }
        let fill = part(root,nil,V())
        fill.light = SCNLight()
        fill.light!.type = .ambient
        fill.light!.intensity = 360
        let shadow = SCNPlane(width:4,height:3)
        let s = part(root,shadow,V(0,-1.55,0))
        s.eulerAngles.x = -.pi/2
        let tex = NSImage(size:NSSize(width:256,height:256),flipped:false){ rect in
            NSGradient(starting:NSColor.black.withAlphaComponent(0.35),ending:.clear)!.draw(in:rect,relativeCenterPosition:.zero)
            return true
        }
        shadow.firstMaterial!.lightingModel = .constant
        shadow.firstMaterial!.diffuse.contents = tex
        root.addChildNode(base)
        base.addChildNode(head)
    }
    func robot(){
        part(base,box(1.65,0.56,1.15,0.21),V(0,-0.32,0))
        part(base,box(1.35,0.3,1,0.13),V(0,-0.57,0),ink)
        part(base,SCNCylinder(radius:0.35,height:0.55),V(0,0,0),alloy)
        let badge = SCNText(string:"M-01",extrusionDepth:0.01)
        badge.font = .monospacedSystemFont(ofSize:10,weight:.bold)
        let label = part(base,badge,V(-0.26,-0.45,0.582),ink)
        label.scale = V(0.022,0.022,0.022)
        base.addChildNode(head)
        head.position.y = 0.93
        part(head,box(2.27,1.55,1.47,0.49),V())
        part(head,box(2.1,1.38,0.93,0.43),V(0,0,0.36),alloy)
        part(head,box(2.03,1.32,0.9,0.42),V(0,0,0.43),ink)
        for x:CGFloat in [-1,1]{
            let arm=part(base,nil,V(x*0.78,-0.27,0.35))
            part(arm,box(0.22,0.73,0.22,0.09),V(0,-0.37,0),alloy)
            part(arm,SCNSphere(radius:0.22),V(0,-0.78,0),copper)
            arm.isHidden=true
            arms.append(arm)
            eyes.append(part(head,box(0.22,0.55,0.19,0.095),V(x*0.42,0,0.88),cyan))
            for (r,offset,c) in [(0.32,1.12,ink),(0.25,1.17,alloy),(0.16,1.22,copper)]{
                part(head,SCNCylinder(radius:r,height:0.1),V(x*offset,0,0),c).eulerAngles.z = .pi/2
            }
            for z:CGFloat in [-1,1]{
                let leg = part(base,nil,V(x*0.94,-0.76,z*0.69))
                leg.eulerAngles.z = x*0.51
                leg.eulerAngles.x = -z*0.39
                part(leg,SCNCylinder(radius:0.086,height:1.06),V(),ink)
                part(leg,box(0.34,0.46,0.36,0.09),V(0,0.42,0))
                for j in 0...6 {
                    part(leg,SCNTorus(ringRadius:0.112,pipeRadius:0.032),V(0,CGFloat(j)*0.089-0.39,0),copper)
                }
                let wheel = part(base,nil,V(x*1.19,-1.22,z*0.89))
                wheels.append(wheel)
                for (r,w,c) in [(0.33,0.26,ink),(0.25,0.28,alloy),(0.18,0.30,ink),(0.10,0.32,snow)] {
                    part(wheel,SCNCylinder(radius:r,height:w),V(),c).eulerAngles.z = .pi/2
                }
                part(wheel,box(0.03,0.07,0.17,0.01),V(x*0.16,0,0.115),copper)
            }
        }
    }
    override func acceptsFirstMouse(for event:NSEvent?)->Bool { true }
    override func mouseDown(with event:NSEvent){
        grab = NSEvent.mouseLocation
        if let f=window?.frame,let grab {offset=CGPoint(x:f.midX-grab.x,y:f.midY-grab.y)}
        moved = false
        owner?.motion.reset()
        owner?.motion.dragTime=uptime()
        owner?.mode = .stay
    }
    override func mouseDragged(with event:NSEvent){
        guard let g = grab else{return}
        let p = NSEvent.mouseLocation
        moved = true
        owner?.motion.drag(p.x-g.x,p.y-g.y,uptime())
        owner?.place(CGPoint(x:p.x+offset.x,y:p.y+offset.y))
        grab = p
    }
    override func mouseUp(with event:NSEvent){
        grab = nil
        if !moved {owner?.click(event.clickCount)} else {owner?.drop()}
    }
    override func rightMouseDown(with event:NSEvent){owner?.popup(event)}
}
final class Card:NSView {
    var tap:(()->Void)?
    override func acceptsFirstMouse(for event:NSEvent?)->Bool {true}
    override func hitTest(_ point:NSPoint)->NSView? {frame.contains(point) ? self:nil}
    override func mouseUp(with event:NSEvent){tap?()}
    override func resetCursorRects(){addCursorRect(bounds,cursor:.pointingHand)}
}
class Controller:NSObject,NSApplicationDelegate {
    weak var leader:Controller?
    let runtime = Runtime(), journal = Journal()
    lazy var growth=Growth.load()
    lazy var workLog=WorkLog.load()
    let friends = NSMenu()
    let tasks = Tasks()
    lazy var akane=Akane(self)
    var heartUntil=0.0,spinUntil=0.0
    var cheer = 0.0
    static let smallFrame = NSRect(x:0,y:0,width:125,height:125)
    let pet = NSPanel(contentRect:Controller.smallFrame,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    let bot = Bot(frame:Controller.smallFrame)
    let panel = NSPanel(contentRect:NSRect(x:0,y:0,width:440,height:386),styleMask:[.titled,.closable],backing:.buffered,defer:false)
    var secondary = false, partner:Controller?, monitor:Any?
    let play=Playground()
    let motion = Motion(), props = Props(), life = Life()
    let workLabel = NSTextField(labelWithString:"")
    let badge = NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    let quietItem=NSMenuItem()
    lazy var status = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
    let menu = NSMenu(), input = NSTextField(), answer = NSTextView(), state = NSTextField(labelWithString:"")
    var mode = Mode.roam, target = CGPoint.zero, nextWalk = 0.0, yaw:CGFloat = 0
    var deadline:Date?, busy = false
    lazy var events = EKEventStore()
    var calendarOn = prefs.bool(forKey:"calendarOn")
    var pollAt = 0.0
    var reminded = [String:Date]()
    let calendarTitle = "行事曆提醒（提前 10 分鐘）"
    func enableCalendar(_ on:Bool){
        calendarOn = on
        prefs.set(on,forKey:"calendarOn")
        menu.find(L(calendarTitle))?.state = on ? .on : .off
        pollAt = 0
    }
    let chooseTitle = "選擇提醒行事曆…"
    var selection = prefs.string(forKey:"calendarSelection") ?? ""
    func matches(_ key:String, _ source:String, _ calendar:String)->Bool {
        key == "account/"+source || key == "calendar/"+calendar
    }
    func chooseCalendar(){
        NSApp.activate(ignoringOtherApps:true)
        events.requestFullAccessToEvents {ok,_ in
            DispatchQueue.main.async {
                guard ok else {
                    self.enableCalendar(false)
                    let alert = NSAlert()
                    alert.messageText = L("尚未啟用行事曆提醒")
                    alert.informativeText = L("請到系統設定 → 隱私權與安全性 → 行事曆，允許 M-01 完整取用，再重新選擇行事曆。")
                    alert.runModal()
                    return
                }
                self.pickCalendar()
            }
        }
    }
    func pickCalendar(){
        let calendars = events.calendars(for:.event)
        let groups = Dictionary(grouping:calendars,by:{$0.source.sourceIdentifier})
        let picker = NSPopUpButton(frame:NSRect(x:0,y:0,width:340,height:30),pullsDown:false)
        let list = NSMenu()
        list.autoenablesItems = false
        func add(_ name:String,_ id:String){
            let item = NSMenuItem(title:name,action:nil,keyEquivalent:"")
            item.representedObject = id
            list.addItem(item)
        }
        for key in groups.keys.sorted() {
            guard let group = groups[key],let first = group.first else {continue}
            let name = first.source.title
            if list.numberOfItems > 0 {list.addItem(.separator())}
            let label = group.first(where:{$0.title.contains("@")})?.title ?? first.title
            add(localized("%@ · 全部（%@ 等）",name,label),"account/"+key)
            for c in group.sorted(by:{$0.title < $1.title}) {
                add("    "+name+"  /  "+c.title,"calendar/"+c.calendarIdentifier)
            }
        }
        let alert = NSAlert()
        alert.messageText = L("選擇 M-01 的提醒來源")
        alert.informativeText = L("請選 Claude Duet 使用的 Google 帳號或單一日曆。若找不到，請先在 Mac「行事曆」加入 Google 帳號並完成同步。")
        if !calendars.isEmpty {
            picker.menu = list
            picker.select(list.items.first(where:{($0.representedObject as? String) == selection}) ?? list.items.first(where:{$0.title.lowercased().contains("google") || $0.title.lowercased().contains("gmail")}) ?? list.items.first)
            alert.accessoryView = picker
            alert.addButton(withTitle:L("啟用提醒"))
        }
        alert.addButton(withTitle:L("取消"))
        guard alert.runModal() == .alertFirstButtonReturn,let id = picker.selectedItem?.representedObject as? String else{return}
        selection = id
        prefs.set(id,forKey:"calendarSelection")
        enableCalendar(true)
    }
    func toggleCalendar(){
        if calendarOn {enableCalendar(false)} else {chooseCalendar()}
    }
    func reminder(_ title:String,_ seconds:Double)->String? {
        guard seconds > 0 && seconds <= 600 else{return nil}
        let name = title.split(whereSeparator:{$0.isWhitespace}).joined(separator:" ")
        let short = name.isEmpty ? L("行程") : String(name.prefix(16))+(name.count>16 ? "…" : "")
        return L("還有 ")+String(Int(ceil(seconds/60)))+L(" 分鐘 · ")+short
    }
    func upcoming(_ t:Double)->String? {
        guard calendarOn,t >= pollAt else{return nil}
        pollAt = t+30
        guard EKEventStore.authorizationStatus(for:.event) == .fullAccess else {enableCalendar(false);return nil}
        let now = Date()
        reminded = reminded.filter{$0.value > now}
        let selected = events.calendars(for:.event).filter{matches(selection,$0.source.sourceIdentifier,$0.calendarIdentifier)}
        guard !selected.isEmpty else{return nil}
        let query = events.predicateForEvents(withStart:now,end:now.addingTimeInterval(601),calendars:selected)
        for event in events.events(matching:query).sorted(by:{$0.startDate < $1.startDate}) {
            guard !event.isAllDay,event.status != .canceled,
                  event.attendees?.contains(where:{$0.isCurrentUser && $0.participantStatus == .declined}) != true,
                  reminder(event.title ?? "",event.startDate.timeIntervalSince(now)) != nil else {continue}
            let id = (event.eventIdentifier ?? event.calendarItemIdentifier)+String(event.startDate.timeIntervalSince1970)
            if reminded[id] == nil {
                reminded[id] = event.startDate
                pollAt = t+9
                return Language.both{(reminder(event.title ?? "",event.startDate.timeIntervalSince(now)) ?? "")+meetingAdvice(jobs)}
            }
        }
        return nil
    }
    func meetingAdvice(_ list:[Job])->String {
        guard !prefs.bool(forKey:"noSmartCare"),!list.isEmpty else{return ""}
        if let waiting=list.first(where:{$0.phase == .ask}) {return "\n"+waiting.label+L(" 在等授權，開會前記得確認。")}
        return "\n"+localized("還有 %@ 件工作進行中，我會繼續幫你留意。",String(list.count))
    }
    let bubble = NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    let words = NSTextField(labelWithString:"")
    var onTap:(()->Void)?
    let chip = NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    let chipLabel = NSTextField(labelWithString:"")
    var hum:NSSound?
    var nextHum = ProcessInfo.processInfo.systemUptime + 15, until = 0.0
    var showingAlert=false,manualPending=false
    var chatterIndex=0
    var lastVoice = -1
    var murmurs = !prefs.bool(forKey:"quiet")
    var audible = !prefs.bool(forKey:"silent")
    func setupVoice(){
        bubble.isOpaque = false
        bubble.backgroundColor = .clear
        bubble.ignoresMouseEvents = true
        bubble.hidesOnDeactivate = false
        bubble.level = .floating
        bubble.collectionBehavior = [.canJoinAllSpaces,.ignoresCycle]
        let card = Card()
        card.tap={[weak self] in self?.tap()}
        card.wantsLayer = true
        card.layer?.cornerRadius = 16
        card.layer?.backgroundColor = NSColor(srgbRed:0.055,green:0.10,blue:0.17,alpha:0.91).cgColor
        card.layer?.borderWidth = 1
        card.layer?.borderColor = cyan.withAlphaComponent(0.38).cgColor
        words.maximumNumberOfLines=0
        words.cell?.wraps=true
        words.textColor = .white
        words.font = .systemFont(ofSize:13,weight:.medium)
        card.addSubview(words)
        bubble.contentView = card
        menu.find(L("偶爾碎念"))?.state = murmurs ? .on : .off
        menu.find(L("碎念音效"))?.state = audible ? .on : .off
    }
    func murmur(_ t:Double,manual:Bool = false){
        if runtime.quiet || !pet.isVisible || mode == .sleep || bot.grab != nil {
            aiLine=nil;aiRequest=nil
            until = 0
            onTap=nil;bubble.ignoresMouseEvents=true
            showingAlert=false
            manualPending=false
            nextHum = max(nextHum,t+15)
            if bubble.isVisible {bubble.orderOut(nil); hum?.stop()}
            return
        }
        if manual {manualPending=true}
        let ready = until <= t || (manualPending && !showingAlert)

        if ready {showingAlert=false;onTap=nil;runtime.sign=nil;runtime.holding=false;tasks.spoke=nil}
        let task = ready ? tasks.take(bot.friend) : nil
        if task != nil && tasks.lastDone && tasks.running.isEmpty {
            cheer = t+0.8
            if let other=primary.partner,primary.jobs.isEmpty,other.mode != .sleep,primary.mode != .sleep {
                primary.cheer=cheer;other.cheer=cheer
            }
        }
        // With Akane around, the day belongs to her and the pets only report work.
        let event = ready && task == nil && !Akane.on ? upcoming(t):nil
        let canRemind = ready && task == nil && event == nil && !secondary && deadline == nil
        let reminder = canRemind && !Akane.on ? morning(t) ?? life.check(t,bot.friend,jobs.count):nil
        let news=canRemind && reminder==nil && !GitHub.queue.isEmpty ? GitHub.queue.removeFirst():nil
        if let news {primary.journal.append(news.text,"提醒")}
        var mail:String?
        if canRemind,reminder==nil,news==nil,let card=runtime.postcard {
            runtime.postcard=nil
            mail=localized("你不在的時候，我去了%@，帶了明信片給你！",L(Postcard.places[card.place].name))
        }
        if event != nil || reminder != nil {primary.journal.append(event != nil ? "行事曆即將開始":"生活提醒","提醒")}
        let care = ready && !tasks.active.isEmpty && task == nil && event == nil && reminder == nil && news == nil && mail == nil && deadline == nil
            ? tasks.care(t,minutes:prefs.object(forKey:"careMinutes") as? Int ?? 15,friend:bot.friend):nil
        if let care {primary.journal.append(care,"提醒")}
        let alert = task ?? event ?? reminder ?? news?.text ?? mail ?? care
        if let job=tasks.spoke,task != nil || care != nil {onTap={[weak self] in self?.jump(job)}}
        if let news {
            announce(news,t)
            if let url=news.url {onTap={NSWorkspace.shared.open(url)}}
        }
        if mail != nil {
            runtime.holding=true
            onTap={[weak self] in guard let self else{return};self.openDashboard();self.runtime.dashboard?.show(self,page:7)}
        }
        let social = ready && alert == nil && tasks.running.isEmpty ? runtime.socialLine:nil
        if social != nil {runtime.socialLine=nil}
        let auto = tasks.pending.isEmpty && runtime.meetSide == 0 && !tasks.running.contains(where:{$0.phase == .ask}) && murmurs && t >= nextHum && deadline == nil && !panel.isVisible && !Akane.on
        if ready && (alert != nil || social != nil || manualPending || auto) {
            showingAlert = alert != nil
            let useAI = !Claude.on && localChatter
            if showingAlert || social != nil {aiLine=nil;aiRequest=nil}
            else if useAI && aiLine==nil {
                if bubble.isVisible {bubble.orderOut(nil)}
                if aiRequest==nil {generateLine()}
                return
            }
            var lines = bot.friend.chatter.map(L)
            if affinity>=20 {lines.append(L("又一起工作了，今天也請多指教！"))}
            if let nick = prefs.string(forKey:"nickname") {lines.append(localized("%@，我在這裡喔。",nick))}
            if let days = prefs.object(forKey:"together") as? Int,days>1 {lines.append(localized("今天是一起工作的第 %@ 天。",String(days)))}
            if let message=alert ?? social {
                words.stringValue=L(message)
            }else {
                let asked=manualPending
                manualPending=false
                let context=primary.life.contextLines(hour:Calendar.current.component(.hour,from:Date()),jobs:primary.jobs,replies:primary.journal.count("回覆"))
                let index=chatterIndex % (context.count+1)
                let choice=index<context.count ? context[index]:""
                words.stringValue = !choice.isEmpty && choice != words.stringValue ? choice:lines.filter{$0 != words.stringValue}.randomElement()!
                // Words follow the pet's lasting mood or the work it is waiting on, alternating with small talk.
                if choice.isEmpty,let line=(primary.jobs.isEmpty ? bot.friend.nature.lines[mood]:bot.friend.nature.wait).map(L),line != words.stringValue {words.stringValue=line}
                if let line=snackLine() ?? claudeLine(asked) {words.stringValue=line}
                if useAI,let line=aiLine,!line.isEmpty {words.stringValue=line}
                aiLine=nil
                chatterIndex+=1
            }
            words.sizeToFit()
            words.setFrameOrigin(NSPoint(x:15,y:9))
            bubble.setContentSize(NSSize(width:words.frame.width+30,height:words.frame.height+18))
            until = t + (showingAlert ? 8 : 3.6)
            nextHum = t + runtime.interval * bot.friend.nature.calm * Double.random(in:0.82...1.22)
            if audible {
                lastVoice = [0,1,2].filter{$0 != lastVoice}.randomElement()!
                hum?.stop()
                if let url = Bundle.main.url(forResource:"hum"+String(lastVoice),withExtension:"wav"){
                    hum = NSSound(contentsOf:url,byReference:false)
                    hum?.volume = Float(prefs.object(forKey:"voiceLevel") as? Double ?? 0.29)
                    hum?.play()
                }
            }
        }
        guard until > t else {
            if bubble.isVisible {bubble.orderOut(nil)}
            return
        }
        if bubble.ignoresMouseEvents != (onTap==nil) {bubble.ignoresMouseEvents=onTap==nil}
        let a = area, f = pet.frame, size = bubble.frame.size
        let y = f.midY+f.height*0.39
        bubble.setFrameOrigin(NSPoint(x:max(a.minX,min(f.midX-size.width/2,a.maxX-size.width)),y:y+size.height <= a.maxY ? y : f.minY-size.height))
        bubble.alphaValue = min(1,(until-t)/0.4)
        if !bubble.isVisible { bubble.orderFrontRegardless() }
    }
    var area:NSRect { (pet.screen ?? NSScreen.main)?.visibleFrame ?? NSRect(x:0,y:0,width:1280,height:800) }
    func startPet(){
        bot.owner = self
        bot.assemble()
        bot.buildHouse()
        pet.contentView = bot
        pet.isOpaque = false
        pet.backgroundColor = .clear
        pet.hasShadow = false
        pet.level = .floating
        pet.hidesOnDeactivate = false
        pet.collectionBehavior = [.canJoinAllSpaces,.ignoresCycle]
        let a = area
        place(CGPoint(x:a.maxX-160,y:a.minY+105))
        pet.orderFrontRegardless()
        setupBadge()
        motion.chase = prefs.bool(forKey:"chase")
        menu.addItem(withTitle:"控制中心",action:#selector(openDashboard),keyEquivalent:"").target=self
        menu.addItem(withTitle:"摸摸頭",action:#selector(pat),keyEquivalent:"").target=self
        if !secondary {menu.addItem(withTitle:"緋音",action:#selector(toggleAkane),keyEquivalent:"").target=self}
        if !secondary {menu.addItem(withTitle:"一起玩",action:#selector(meetNow),keyEquivalent:"").target=self}
        menu.addItem(withTitle:"回小屋／出門",action:#selector(goHome),keyEquivalent:"").target=self
        setupPlay()
        setupFriends()

        for title in ["開啟助理","漫遊","爬上視窗","跳上 Dock","下一個螢幕","探頭","跟隨","停留","睡覺","召回","調整大小","碎念一下","偶爾碎念","碎念音效",calendarTitle,chooseTitle,"隱藏／顯示","結束 M-01"]{
            if secondary && [calendarTitle,chooseTitle,"偶爾碎念","碎念音效","隱藏／顯示","結束 M-01"].contains(title){continue}
            menu.addItem(withTitle:title,action:#selector(action(_:)),keyEquivalent:"").target = self
        }
        menu.translate()
        menu.find(L(calendarTitle))?.state = calendarOn ? .on : .off
        if selection.isEmpty {calendarOn = false; menu.find(L(calendarTitle))?.state = .off}
        setupVoice()
        setup()
        if secondary {tidyMenu();menu.translate()}
    }
    // Items are created flat by each feature, then sorted here so the menu stays short.
    func tidyMenu(){
        var left=menu.items.filter{!$0.isSeparatorItem}
        menu.removeAllItems()
        func add(_ names:[String],to home:NSMenu){
            for name in names {
                if name=="-" {if home.items.last?.isSeparatorItem==false {home.addItem(.separator())};continue}
                if let i=left.firstIndex(where:{$0.command==name || (name=="勿擾" && $0===quietItem)}) {home.addItem(left.remove(at:i))}
            }
        }
        func group(_ title:String,_ names:[String]){
            let sub=NSMenu()
            add(names,to:sub)
            if !sub.items.isEmpty {menu.addItem(withTitle:title,action:nil,keyEquivalent:"").submenu=sub}
        }
        add(["控制中心","開啟助理","召回全部  ⌃⌥⌘M","勿擾","-","摸摸頭","動作與道具"],to:menu)
        group("移動",["漫遊","跟隨","停留","睡覺","回小屋／出門","-","爬上視窗","跳上 Dock","下一個螢幕","探頭","-","召回"])
        group("夥伴",["切換角色","雙寵物模式","Claude 夥伴","-","一起玩","雙寵互動","邀請夥伴探班"])
        group("今天",["晨間簡報","今日摘要","-",calendarTitle,chooseTitle])
        group("聲音與提醒",["碎念一下","偶爾碎念","碎念音效","-","任務完成通知","桌面互動與提醒","-","測試任務通知","測試工作動畫"])
        add(["緋音","調整大小"],to:menu)
        // Anything new that nobody sorted still shows up.
        for item in left where !["隱藏／顯示","結束 M-01"].contains(item.command) {menu.addItem(item)}
        left.removeAll{$0.menu != nil}
        add(["-","隱藏／顯示","結束 M-01"],to:menu)
    }
    func recallPets(){
        let point=NSEvent.mouseLocation
        let screen=NSScreen.screens.first{$0.visibleFrame.contains(point)}?.visibleFrame ?? area
        let gap=partner.map{(pet.frame.width+$0.pet.frame.width)/2+12} ?? 0
        let left=max(screen.minX+pet.frame.width/2,min(point.x-gap/2,screen.maxX-gap-(partner ?? self).pet.frame.width/2))
        endMeeting(uptime())
        for (i,c) in pets.enumerated(){
            c.runtime.manuallyHidden=false
            c.mode = .stay
            c.motion.reset()
            c.place(CGPoint(x:left+CGFloat(i)*gap,y:point.y))
            c.pet.orderFrontRegardless()
        }
        if Akane.on {akane.move(CGPoint(x:point.x+60,y:screen.minY));akane.dropped();akane.panel.orderFrontRegardless()}
    }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool {
        recallPets()
        return false
    }
    var recallEnabled=false
    func applicationDidFinishLaunching(_ notification:Notification){
        startPet()
        status.button?.title = "M-01"
        setupQuietMenu()
        status.menu = menu
        tasks.route = {[weak self] name,suffix,id,parent,topics,reply in self?.route(name,suffix,id:id,parent:parent,topics:topics,reply:reply)}
        tasks.listen(test:preview)
        if !preview {
            if prefs.string(forKey:"met") != life.day {
                prefs.set(life.day,forKey:"met")
                prefs.set(prefs.integer(forKey:"together")+1,forKey:"together")
            }
            pair(!prefs.bool(forKey:"solo"))
            for p in pets {p.earn(.visit);p.greet()}
            if !prefs.bool(forKey:"noAkane") {toggleAkane()}
            recallEnabled=m01RegisterRecall { controller.recallPets() }
            if recallEnabled {menu.insertItem(withTitle:"召回全部  ⌃⌥⌘M",action:#selector(action(_:)),keyEquivalent:"",at:1).target=self}
        }
        tidyMenu()
        menu.translate()
        updateQuiet(Date())
        if CommandLine.arguments.contains("--preview"){
            calendarOn = false
            tasks.enabled = true
            mode = .sleep
            precondition(tasks.tokens.count == 14)
            // The last one is a memory plugin talking to itself; if it got through, a task would stay running.
            for (event,cwd) in [("start","/tmp/work"),("done","/tmp/work"),("start",NSHomeDirectory()+"/.claude-mem/observer-sessions")] {
                let relay=Process()
                relay.executableURL=Bundle.main.bundleURL.appendingPathComponent("Contents/MacOS/m01-event")
                relay.arguments=["codex",event,"--test"]
                let pipe=Pipe()
                relay.standardInput=pipe
                try! relay.run()
                pipe.fileHandleForWriting.write(Data(#"{"session_id":"m01-test-fake","cwd":"\#(cwd)","prompt":"never forward","last_assistant_message":"修正問題，測試通過 PRIVATE-123"}"#.utf8))
                pipe.fileHandleForWriting.closeFile()
                relay.waitUntilExit()
                precondition(relay.terminationStatus==0)
            }
            for source in ["codex","claude"] {
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath:"/bin/sh")
                proc.arguments = ["-c","/bin/cat >/dev/null; /usr/bin/notifyutil -p local.desktop.m01.test."+source+"; /usr/bin/printf '{}'"]
                proc.standardInput = FileHandle.nullDevice
                let response = Pipe()
                proc.standardOutput = response
                try! proc.run()
                proc.waitUntilExit()
                precondition(response.fileHandleForReading.readDataToEndOfFile() == Data("{}".utf8))
            }
            DispatchQueue.main.asyncAfter(deadline:.now()+1.2){
                precondition(self.tasks.running.isEmpty && self.tasks.pending.count==2 && self.tasks.sessionSeen,"relay lost test session")
                let summary=self.tasks.pending.first{$0.source=="Codex"}?.recap ?? ""
                precondition(summary.contains("修正問題, 測試") && !summary.contains("PRIVATE"))
                self.tasks.active.removeAll()
                precondition(Set(self.tasks.pending.compactMap{$0.source}) == Set(self.tasks.names))
                self.mode = .stay
                self.audible = false
                let stamp = ProcessInfo.processInfo.systemUptime
                self.murmur(stamp)
                let first = self.words.stringValue
                self.murmur(stamp+9)
                precondition(self.words.stringValue != first && self.tasks.pending.isEmpty)
                self.until = 0
                self.input.stringValue = "計時 5"
                self.send()
                precondition(self.deadline != nil)
                self.input.stringValue = "取消計時"
                self.send()
                precondition(self.deadline == nil)
                self.input.stringValue = "跟隨"
                self.send()
                precondition(self.mode == .follow)
                self.input.stringValue = "停留"
                self.send()
                precondition(self.mode == .stay)
                let now = ProcessInfo.processInfo.systemUptime
                precondition(self.reminder("測試",601) == nil)
                precondition(self.reminder("測試",0) == nil)
                precondition(self.reminder("測試",599) == "還有 10 分鐘 · 測試")
                precondition(self.matches("account/g","g","1"))
                precondition(!self.matches("account/g","i","2"))
                precondition(self.matches("calendar/1","g","1"))
                precondition(!self.matches("calendar/1","g","2"))
                precondition(!self.matches("","g","1"))
                self.nextHum = now-1
                self.murmurs = true
                self.audible = true
                self.murmur(now)
                precondition(self.bubble.isVisible && self.hum != nil && self.nextHum >= now+140)
                self.mode = .sleep
                self.murmur(now+1)
                precondition(!self.bubble.isVisible)
                self.mode = .stay
                self.murmur(now+5)
                precondition(!self.bubble.isVisible)
                self.show()
                self.panel.displayIfNeeded()
                let nickname = "測試"
                precondition(Friend.cat.memory("記住 "+nickname) != nil)
                precondition(Friend.cat.notes.last == nickname)
                precondition(Friend.robot.notes.isEmpty)
                _ = Friend.cat.memory("清除記憶")
                precondition(Friend.cat.notes.isEmpty)
                self.pair(true)
                let cat = self.partner!
                cat.tasks.enabled = true
                self.changeFriend(.robot)
                cat.changeFriend(.cat)
                self.route("Codex",".start")
                self.route("Claude Code",".edit")
                self.work(uptime());cat.work(uptime())
                precondition(self.tasks.active["Codex"]?.phase == .start && cat.tasks.active["Claude Code"]?.phase == .edit)
                for (i,c) in [self,cat].enumerated(){
                    c.bot.head.position.y = i==0 ? 0.93:0.51
                    c.bot.base.eulerAngles.y = -0.1
                    c.bot.head.eulerAngles = V(0.02,0.06,0)
                    let path = FileManager.default.currentDirectoryPath+"/work"+String(i)+".png"
                    try! NSBitmapImageRep(data:c.bot.snapshot().tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:path))
                }
                self.route("Claude Code",".ask")
                precondition(cat.tasks.phase(uptime())?.1 == .ask)
                self.route("Claude Code",".resume")
                self.route("Claude Code","")
                precondition(self.tasks.pending.isEmpty && cat.tasks.pending.map{$0.text} == ["Claude Code"])
                self.pair(false)
                precondition(self.tasks.take()?.contains("Claude Code")==true)
                self.route("Codex",".interrupt")
                precondition(self.tasks.take()?.contains("中斷")==true)
                self.tasks.active.removeAll()
                self.cheer = 0
                self.work(uptime())
                let m = Motion()
                m.ledges = [NSRect(x:0,y:20,width:300,height:60)]
                m.falling = true
                var y:CGFloat = 500
                for _ in 0..<120 {if m.falling {y = m.step(CGPoint(x:100,y:y),0,90,1.0/30)}}
                precondition(!m.falling && y == 170)
                for f in Friend.allCases {
                    self.changeFriend(f)
                    self.bot.head.eulerAngles = V(-0.25,0.15,0.06)
                    self.bot.base.eulerAngles.y = -0.28
                    let img = self.bot.snapshot()
                    let path = FileManager.default.currentDirectoryPath+"/"+f.name+".png"
                    try! NSBitmapImageRep(data:img.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:path))
                }
                self.testCompanion()
                if CommandLine.arguments.contains("--claude-check"){self.testClaudeLive();return}
                if CommandLine.arguments.contains("--github-check"){self.testGitHubLive();return}
                if CommandLine.arguments.contains("--local-check"){
                    LocalAI.generate("請用一句繁體中文摘要，保留尚未完成的事項。","已把寵物尺寸改為 125 點，測試通過，尚未推送。"){line in
                        precondition(!line.isEmpty && line.contains("125"))
                        print("PASS local inference:",line)
                        NSApp.terminate(nil)
                    }
                }else {NSApp.terminate(nil)}
            }
        }
        if CommandLine.arguments.contains("--choose-calendar"){
            DispatchQueue.main.async { self.chooseCalendar() }
        }
        if CommandLine.arguments.contains("--dashboard") && !preview {openDashboard()}
        pump()
    }
    func popup(_ e:NSEvent){NSMenu.popUpContextMenu(menu,with:e,for:bot)}
    func place(_ p:CGPoint){
        let a = NSScreen.screens.first{$0.visibleFrame.contains(p)}?.visibleFrame ?? area
        let r = pet.frame.width/2
        pet.setFrameOrigin(CGPoint(x:min(a.maxX-2*r,max(a.minX,p.x-r)),y:min(a.maxY-2*r,max(a.minY,p.y-r))))
    }
    func tick(){
        let t = ProcessInfo.processInfo.systemUptime
        if let d = deadline, d <= Date(){
            deadline = nil
            if !runtime.quiet {NSSound.beep()}
            answer.string = L("時間到了！起來走走，讓眼睛休息一下。")
            if !runtime.quiet {show()}
        }
        let remain = Int(ceil(deadline?.timeIntervalSinceNow ?? 0))
        if panel.isVisible {state.stringValue = L(bot.friend.name)+"    /    "+L(mode.rawValue)+(remain>0 ? "     ◷  "+String(format:"%02d:%02d",remain/60,remain%60) : "")
        }
        murmur(t)
        if !secondary {akane.tick(t)}
        // Checking must not wait for a free bubble, or busy sessions would delay it.
        if !secondary && !runtime.quiet && deadline==nil {GitHub.tick(t)}
        wearChip()
        hostGuest(t)
        if !pet.isVisible {if badge.isVisible {badge.orderOut(nil)};return}
        physics(t,NSEvent.mouseLocation)
        planPlay(t)
        let p = NSEvent.mouseLocation, f = pet.frame, a = area
        let dx = p.x-f.midX, dy = p.y-f.midY
        if bot.grab == nil {
            let hit = abs(dx)<f.width/2 && abs(dy)<f.height/2 && bot.hitTest(CGPoint(x:dx+f.width/2,y:dy+f.height/2),options:[:]).contains{ !($0.node.geometry is SCNPlane) }
            if pet.ignoresMouseEvents == hit { pet.ignoresMouseEvents = !hit }
        }
        var vx:CGFloat = 0, vy:CGFloat = 0
        if mode == .roam && !motion.active && t>nextWalk {
            if freeToPlay && runtime.meetSide==0 && play.action==nil && !prefs.bool(forKey:"noIdlePlay") && !preview {
                let roll=Int.random(in:0..<14)
                if roll==0 && NSScreen.screens.count>1 {adventure("下一個螢幕")}
                else if roll==1,let screen=pet.screen,!Motion.dockRoute(screen.frame,a,f.width/2,p).isEmpty {adventure("跳上 Dock")}
            }
            let left = partner == nil ? a.minX:a.midX
            let right = secondary ? a.midX:a.maxX
            let lo = left+f.width/2
            target = CGPoint(x:CGFloat.random(in:lo...max(lo,right-f.width/2)),y:a.minY+f.height/2)
            if [.lonely,.cuddly].contains(mood),a.contains(p),Double.random(in:0..<1)<bot.friend.nature.initiative {
                target.x=min(a.maxX-f.width/2,max(a.minX+f.width/2,p.x+(p.x>f.midX ? -f.width:f.width)))
            }
            nextWalk = t+Double.random(in:6...11)
        }
        if mode == .follow {target = p}
        if !motion.active && (mode == .roam || mode == .follow) && (runtime.meetSide != 0 || hypot(dx,dy)>f.width*0.46 || (motion.chase && t<motion.dodge)) {
            let x = target.x-f.midX,y = target.y-f.midY,d = hypot(x,y)
            if d > (mode == .follow ? f.width*0.63 : 5) {
                let limit = runtime.meetSide != 0 ? 10.0 : (mode == .follow ? 9.0 : 4.0*bot.friend.pace*(mood == .tired ? 0.7:1))
                let speed = min(d,min(limit,d/9)*30*runtime.lastFrameTime)
                vx = x/d*speed
                vy = y/d*speed
                let next=CGPoint(x:f.midX+vx,y:f.midY+vy)
                if mode == .follow && !a.contains(p) && NSScreen.screens.contains(where:{$0.visibleFrame.contains(p)}) {
                    pet.setFrameOrigin(CGPoint(x:next.x-f.width/2,y:next.y-f.height/2))
                }else{place(next)}
            }
        }
        let sleep = mode == .sleep, moving = hypot(vx,vy)>0.1 || !motion.path.isEmpty
        runtime.motion = moving
        yaw += ((moving ? vx/10 : -0.20)-yaw)*0.13
        bot.base.eulerAngles.y = yaw
        bot.head.eulerAngles = V(sleep ? 0.35 : -0.14-atan(dy/350)*0.23,sleep ? 0 : atan(dx/400)*0.32,sin(t*1.5)*0.07+(bot.moved && bot.grab != nil ? 0.22 : 0))
        bot.head.position.y = (sleep ? 0.71 : 0.93)+sin(t*2.7)*0.035
        bot.base.position.y = moving ? sin(t*14)*0.045 : 0
        bot.animateFriend(t,moving,sleep)
        if cheer > t && !sleep && tasks.running.isEmpty {bot.base.position.y += 0.21*abs(sin((cheer-t)*7.854))}
        if bot.grab != nil && bot.moved {
            bot.base.eulerAngles.z = 0.13*sin(t*16)
            for (i,foot) in bot.paws.enumerated(){foot.position.y += 0.13*sin(t*21+Double(i)*3)}
        }else if bot.friend != .penguin {bot.base.eulerAngles.z = 0}
        if runtime.meetSide != 0 && !moving {bot.head.eulerAngles.y = -runtime.meetSide*0.61}
        if runtime.delighted>t && !sleep {bot.head.eulerAngles.z += 0.15*sin(t*7)}
        work(t)
        for eye in bot.eyes {eye.scale.y = sleep || t.truncatingRemainder(dividingBy:4.2)<0.14 ? 0.13 : 1}
        animatePlay(t)
        let working = !tasks.active.isEmpty
        bot.heart.isHidden=working || t>=heartUntil || runtime.quiet
        if !bot.heart.isHidden {
            bot.heart.position=V(1.43,1.67-(heartUntil-t)*0.51,0.4)
            bot.heart.opacity=min(1,(heartUntil-t)*3)
        }
        if t<spinUntil && !working && !runtime.quiet {
            bot.base.eulerAngles.y+=(secondary ? -1:1)*(1-(spinUntil-t)/1.2)*2*Double.pi
        }
        bot.headwear.isHidden=working
        bot.bodywear.isHidden=working
        bot.atHome(mode == .home && !working && tasks.pending.isEmpty && !showingAlert && cheer<t,t)
        gesture(t)
        for wheel in bot.wheels {wheel.eulerAngles.x += hypot(vx,vy)*0.065}
    }
    func show(){
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps:true)
        panel.makeFirstResponder(nil)
    }
    @objc func action(_ sender:AnyObject){
        guard let title=(sender as? NSMenuItem)?.command ?? (sender as? NSButton)?.identifier?.rawValue else{return}
        switch title {
        case "爬上視窗","跳上 Dock","下一個螢幕","探頭":adventure(title)
        case chooseTitle:chooseCalendar()
        case calendarTitle:toggleCalendar()
        case "偶爾碎念":
            murmurs.toggle();partner?.murmurs = murmurs
            prefs.set(!murmurs,forKey:"quiet")
            menu.find(L(title))?.state = murmurs ? .on : .off
            if !murmurs && runtime.meetSide != 0 {endMeeting(uptime())}
            if !murmurs && !showingAlert {until = 0; hum?.stop()}
        case "碎念音效":
            audible.toggle();partner?.audible = audible
            prefs.set(!audible,forKey:"silent")
            menu.find(L(title))?.state = audible ? .on : .off
            if !audible {hum?.stop()}
        case "碎念一下":murmur(ProcessInfo.processInfo.systemUptime,manual:true)
        case "開啟助理":show()
        case "結束 M-01":NSApp.terminate(nil)
        case "隱藏／顯示":
            let hide=pet.isVisible
            for c in pets {c.runtime.manuallyHidden=hide;if hide {c.pet.orderOut(nil)} else {c.pet.orderFrontRegardless()}}
            if Akane.on {if hide {akane.panel.orderOut(nil)} else {akane.panel.orderFrontRegardless()}}
        case "召回全部  ⌃⌥⌘M":recallPets()
        case "召回":
            motion.reset()
            mode = .stay
            pet.orderFrontRegardless()
            runtime.manuallyHidden=false
            place(NSEvent.mouseLocation)
        case "調整大小":
            let n:CGFloat = pet.frame.width == 180 ? 250 : pet.frame.width == 250 ? Controller.smallFrame.width : 180
            let center = CGPoint(x:pet.frame.midX,y:pet.frame.midY)
            pet.setContentSize(NSSize(width:n,height:n))
            place(center)
        case "專注 25 分":deadline = Date().addingTimeInterval(1500)
        case "取消計時":deadline = nil
        case "送出":send()
        default:
            guard let next=Mode(rawValue:title) else{return}
            motion.reset();mode = next; nextWalk = 0
        }
    }
    func setup(){
        panel.title = L(bot.friend.name)+"  ·  "+L("桌面夥伴")
        panel.center()
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        let v = panel.contentView!
        func add(_ view:NSView,_ x:Int,_ y:Int,_ w:Int,_ h:Int){
            view.frame = NSRect(x:x,y:y,width:w,height:h)
            if let field=view as? NSTextField,Language.table[field.stringValue] != nil {
                field.identifier=NSUserInterfaceItemIdentifier(field.stringValue)
                field.stringValue=L(field.stringValue)
            }
            v.addSubview(view)
        }
        func button(_ title:String,_ x:Int,_ y:Int,_ w:Int){
            let b = NSButton(title:L(title),target:self,action:#selector(action(_:)))
            b.identifier=NSUserInterfaceItemIdentifier(title)
            add(b,x,y,w,32)
        }
        state.font = .monospacedSystemFont(ofSize:17,weight:.bold)
        add(state,19,342,405,26)
        for (i,title) in ["漫遊","跟隨","停留","睡覺","召回"].enumerated(){button(title,14+82*i,303,82)}
        add(NSTextField(labelWithString:"點上方模式後用方向鍵移動，或直接拖曳機器人。"),20,275,405,22)
        button("專注 25 分",14,235,125)
        button("取消計時",140,235,115)
        button("調整大小",256,235,125)
        let sc = NSScrollView()
        sc.hasVerticalScroller = true
        answer.frame = NSRect(x:0,y:0,width:385,height:125)
        answer.isEditable = false
        answer.autoresizingMask = [.width]
        answer.textContainer?.widthTracksTextView = true
        answer.textContainerInset = NSSize(width:9,height:8)
        answer.font = .systemFont(ofSize:14)
        answer.string = L("嗨，我是你的桌面夥伴。輸入「計時 5」就能在 5 分鐘後提醒你。也可以輸入「跟隨」或「睡覺」。\n\n啟用本機模型或 Claude 後可直接提問。")
        sc.documentView = answer
        add(sc,18,100,404,125)
        input.placeholderString = L("輸入指令或單次提問")
        input.target = self
        input.action = #selector(enter)
        add(input,18,60,327,27)
        button("送出",346,57,80)
        let note = NSTextField(wrappingLabelWithString:"未開啟 Claude 時，問題只在本機處理。\n本機指令支援「記住 …」「忘記 …」「我的記憶」「計時 N」。")
        note.font = .systemFont(ofSize:11)
        add(note,19,10,405,37)
        monitor = NSEvent.addLocalMonitorForEvents(matching:.keyDown){[weak self] e in
            guard let self, self.panel.isKeyWindow, !(self.panel.firstResponder is NSTextView), (123...126).contains(e.keyCode) else{return e}
            let f = self.pet.frame
            self.motion.reset()
            self.mode = .stay
            self.place(CGPoint(x:f.midX+(e.keyCode==123 ? -20 : e.keyCode==124 ? 20 : 0),y:f.midY+(e.keyCode==125 ? -20 : e.keyCode==126 ? 20 : 0)))
            return nil
        }
    }
    @objc func enter(){send()}
    func send(){
        let q = Language.command(input.stringValue.trimmingCharacters(in:.whitespacesAndNewlines))
        guard !q.isEmpty,!busy else{return}
        if q=="晨間簡報" || q==L("晨間簡報") {input.stringValue="";primary.showBrief();return}
        if q.hasPrefix("叫我") {
            let nick = String(q.dropFirst(2).trimmingCharacters(in:.whitespaces).prefix(12))
            if nick.isEmpty {prefs.removeObject(forKey:"nickname")} else {prefs.set(nick,forKey:"nickname")}
            answer.string = nick.isEmpty ? L("已清除稱呼。"):localized("好呀，%@！",nick)
            input.stringValue = "";return
        }
        if let result = bot.friend.memory(q) {memoryChanged();answer.string = result;input.stringValue = "";return}
        if let command=["漫遊","跟隨","停留","睡覺","召回","取消計時"].first(where:{$0==q || L($0).lowercased()==q.lowercased()}){
            action(NSMenuItem(title:command,action:nil,keyEquivalent:""))
            answer.string = localized("已執行「%@」。",q)
        }else if let prefix=["計時",L("計時")].first(where:{q.lowercased().hasPrefix($0.lowercased())}){
            guard let n = Int(q.dropFirst(prefix.count).trimmingCharacters(in:.whitespaces)),(1...1440).contains(n) else{answer.string = L("請輸入「計時 1」到「計時 1440」。"); return}
            deadline = Date().addingTimeInterval(Double(n*60))
            answer.string = localized("我會在 %@ 分鐘後提醒你。",String(n))
        }else{
            if Claude.on {askClaude(q)}
            else if localChatter {askLocal(q)}
            else {answer.string = L("請啟用本機 AI 或 Claude，或使用本機指令。");return}
            input.stringValue=""
        }
    }
    var aiRequest:UUID?
    var aiLine:String?
    var aiStatus=""
    var chatterPrompt:String {
        let hour=Calendar.current.component(.hour,from:Date())
        return "現在 "+String(hour)+" 時，心情"+mood.rawValue+"，進行中 "+String(primary.jobs.count)+" 件，今天收到 "+String(primary.journal.count("回覆"))+" 則回覆。"
    }
    static func shortLine(_ text:String)->String {
        let line=text.split(whereSeparator:{$0.isWhitespace}).joined(separator:" ")
        return String(line.prefix(32))+(line.count>32 ? "…":"")
    }
    var localChatter:Bool {
        LocalAI.stub != nil || (!preview && !prefs.bool(forKey:"noLocalAI") && LocalAI.engine != nil)
    }
    static func spokenLine(_ result:String,prompt:String)->String {
        let line=result.split(whereSeparator:{$0.isNewline}).first.map(String.init) ?? ""
        let speech=String(line.components(separatedBy:"：「").last ?? line).trimmingCharacters(in:CharacterSet(charactersIn:" 「」『』“”\""))
        guard speech.count>=3,speech.count<=32,!speech.contains("進行中"),!speech.contains("則回覆"),!prompt.contains(speech) else{return ""}
        return speech
    }
    func generateLine(){
        let friend=bot.friend,prompt=chatterPrompt
        let request=UUID()
        aiRequest=request
        aiStatus="生成中"
        let finish:(String)->Void = {[weak self] result in
            guard let self,self.aiRequest==request else{return}
            self.aiRequest=nil
            let line=Controller.shortLine(result)
            let valid=self.bot.friend==friend && self.chatterPrompt==prompt && self.localChatter && !self.runtime.quiet
            self.aiLine=valid ? line:""
            self.aiStatus = !valid ? "情境已改變，使用內建台詞":line.isEmpty ? "改用內建台詞":"已產生 AI 碎念"
        }
        let hour=Calendar.current.component(.hour,from:Date())
        let period=["深夜","早晨","午後","晚上"][hour/6]
        let activity=primary.jobs.isEmpty ? "主人在休息":"主人正在忙工作"
        var context=period+"，"+activity+"。你現在很"+mood.rawValue+"，想對主人說什麼？"
        if !prefs.bool(forKey:"noMemory"),!prefs.bool(forKey:"noWorkLog"),let habit=primary.workLog.habit(Date()) {context+=" 背景（別複述）"+habit}
        if let note=friend.related("",1).first {context+=" 使用者偏好（只作背景，不照抄）"+note}
        let example=L(friend.chatter.randomElement()!)
        let style="你是"+friend.tone+friend.name+"。只輸出一句可愛的"+Language.name+"碎念，像「"+example+"」但不要照抄。用第一人稱，限20字，不要編造事件。"
        LocalAI.generate(style,context){text in
            let speech=Controller.spokenLine(text,prompt:context)
            finish(speech==example ? "":speech)
        }
    }
}
let app = NSApplication.shared
let controller = Controller()
app.setActivationPolicy(.accessory)
app.delegate = controller
app.run()
