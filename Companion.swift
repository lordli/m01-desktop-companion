import Cocoa
import IOKit.ps
import ServiceManagement

let apps = ["com.openai.codex":"Codex","com.anthropic.claudefordesktop":"Claude","com.apple.Terminal":"終端機","com.googlecode.iterm2":"iTerm2","com.microsoft.VSCode":"VS Code","com.todesktop.230313mzl4w4u92":"Cursor","com.mitchellh.ghostty":"Ghostty","dev.warp.Warp-Stable":"Warp"]
func hostApp(_ parent:Int32)->String? {
    var pid=parent
    for _ in 0..<14 {
        guard pid>1 else{break}
        if let bundle=NSRunningApplication(processIdentifier:pid)?.bundleIdentifier,apps[bundle] != nil {return bundle}
        pid=m01Parent(pid)
    }
    return nil
}
final class Runtime {
    var lastFrame=0.0, lastMeeting=0.0, contact=0.0, nextCheck=0.0
    var nextMeeting=uptime()+55, metAt=0.0, delighted=0.0
    var motion = false, muted = false, battery=false, automaticHide=false, manuallyHidden=false
    var meetSide:CGFloat=0
    var socialLine:String?
    var tapped = -9.0,sign:GitHub.Kind?
    var conversation=[String](),partnerAsks=false,nextFeel=0.0,waiting=false
    var pool=[String](),poolKey="",poolTurn=false,refilling=false
    var dialogStep=0
    var fps=30
    var single:DispatchWorkItem?
    var dashboard:Dashboard?
    var guest:Guest?,nextGuest=uptime()+Double.random(in:1800...3600),postcard:Postcard?,holding=false
    var lastFrameTime = 1.0/30
    var quiet:Bool {muted || automaticHide}
    var timer:Timer?
    var timerFPS=0
    var interval:Double { [180.0,300,600][min(2,max(0,prefs.integer(forKey:"chatterSpeed")))] }
}
extension Controller {
    var primary:Controller {leader ?? self}
    var pets:[Controller] {[self,partner].compactMap{$0}}
    var jobs:[Job] {pets.flatMap{$0.tasks.running}.sorted{$0.start<$1.start}}
    var role:String {secondary ? "Claude Code":"Codex"}
    var affinity:Int {prefs.integer(forKey:"bond."+bot.friend.name)}
    var mood:Mood {feeling(uptime())}
    func bond(_ delta:Int) {
        if uptime()-runtime.contact<5 {return}
        runtime.contact=uptime()
        play.engaged=runtime.contact
        runtime.delighted=uptime()+5
        prefs.set(min(100,affinity+delta),forKey:"bond."+bot.friend.name)
    }
    @objc func pat(){
        if mode == .sleep {mode = .stay}
        if uptime()-runtime.contact>=5 {earn(.pat)}
        if primary.growth.days>=30 {heartUntil=uptime()+1.5}
        bond(3)
        cheer=uptime()+0.8
        if tasks.running.isEmpty && tasks.pending.isEmpty && !runtime.quiet {
            runtime.socialLine=["電量補滿了，謝謝！","呼嚕…再摸一下。","最喜歡你摸摸我的耳朵。","一起搖擺吧！","汪！尾巴搖不停了。","抱緊一點，好暖和。","小恐龍的勇氣加一！"][bot.friend.rawValue]
            if !showingAlert {until=0}
        }
    }
    func click(_ count:Int){
        runtime.single?.cancel()
        let p=NSEvent.mouseLocation
        if popDream(CGPoint(x:p.x-pet.frame.minX,y:p.y-pet.frame.minY)) {return}
        if uptime()-runtime.tapped<NSEvent.doubleClickInterval || tap() {return}
        if count>=2 {jump();return}
        let job=DispatchWorkItem{[weak self] in self?.bond(1);self?.show()}
        runtime.single=job
        DispatchQueue.main.asyncAfter(deadline:.now()+NSEvent.doubleClickInterval,execute:job)
    }
    func jump(_ explicit:Job?=nil, source:String?=nil) {
        let job=explicit ?? tasks.running.first(where:{$0.phase == .ask}) ?? tasks.running.first ?? tasks.lastJob
        let name=source ?? job?.source ?? role
        let chosen=prefs.string(forKey:"jump."+name)
        let bundle = chosen ?? (source==nil ? job?.host:nil) ?? (name=="Codex" ? "com.openai.codex":"com.anthropic.claudefordesktop")
        guard apps[bundle] != nil,let url=NSWorkspace.shared.urlForApplication(withBundleIdentifier:bundle) else {
            tasks.message(localized("找不到 %@，請在控制中心設定。",name));return
        }
        let config=NSWorkspace.OpenConfiguration()
        config.activates=true
        NSWorkspace.shared.openApplication(at:url,configuration:config){[weak self] _,error in
            if error != nil {DispatchQueue.main.async {self?.tasks.message(localized("無法切換至 %@",name))}}
        }
    }
    @objc func openDashboard(){
        let c=primary
        if c.runtime.dashboard==nil {c.runtime.dashboard=Dashboard(c)}
        c.runtime.dashboard?.open()
    }
    @objc func meetNow(){
        let c=primary
        guard let p=c.partner else{c.tasks.message("打開雙寵物模式就能一起玩。");return}
        guard !prefs.bool(forKey:"noSocial") else {c.tasks.message("先在控制中心開啟夥伴互動。");return}
        guard c.jobs.isEmpty && c.pet.isVisible && p.pet.isVisible && c.pet.screen==p.pet.screen else{
            c.tasks.message("等兩隻都在同一個桌面休息時再試吧。");return
        }
        c.pets.forEach{$0.mode = .roam;$0.motion.reset();if !$0.showingAlert {$0.until=0}}
        if c.play.requested==nil {c.play.requested=Duo.allCases.randomElement()}
        c.runtime.nextMeeting=0
        c.meeting(uptime())
    }
    func endMeeting(_ t:Double){
        for c in pets {c.runtime.meetSide=0;c.runtime.socialLine=nil;c.nextWalk=t+1}
        play.requested=nil
        runtime.conversation=[];runtime.waiting=false
        runtime.metAt=0;
        // Good friends seek each other out a little more often.
        let close=partner.map{Friendship.points(bot.friend,$0.bot.friend)} ?? 0
        runtime.nextMeeting=t+Double.random(in:120...245)*(1-Double(close)/300)
    }
    func meeting(_ t:Double) {
        guard let other=partner else{return}
        let allow = !runtime.quiet && !prefs.bool(forKey:"noSocial") && pet.screen==other.pet.screen &&
            pets.allSatisfy{!$0.motion.active && $0.pet.isVisible && $0.mode == .roam && $0.bot.grab==nil && $0.tasks.active.isEmpty && $0.deadline==nil && $0.tasks.pending.isEmpty}
        if !allow {if runtime.meetSide != 0 {endMeeting(t)};return}
        if runtime.meetSide==0 {
            if t<runtime.nextMeeting || runtime.guest != nil || until>t || other.until>t {return}
            if play.requested==nil && pets.contains(where:{$0.play.action != nil}) {return}
            let turn=prefs.integer(forKey:"dialogIndex")
            // Every other visit may turn into comforting; otherwise go round the games.
            play.game=play.requested ?? (turn%2==0 && needsComfort != other.needsComfort ? .comfort:Duo.allCases[turn%Duo.allCases.count])
            play.requested=nil
            for c in pets {c.play.action=nil;c.play.engaged=t}
            runtime.meetSide = pet.frame.midX>=other.pet.frame.midX ? 1:-1
            other.runtime.meetSide = -runtime.meetSide
            runtime.dialogStep=0;runtime.lastMeeting=t
            if play.game == .chat {
                // Take turns asking, then move on to the other script: four chats before anything repeats.
                let n=prefs.integer(forKey:"talks")
                prefs.set((n+1)%4,forKey:"talks")
                runtime.partnerAsks=n%2==1
                runtime.conversation=(runtime.partnerAsks ? bot:other.bot).friend.nature.scripts[n/2%2]
                if murmurs && Claude.ready {
                    runtime.waiting=true
                    let ask=runtime.partnerAsks ? other:self,reply=runtime.partnerAsks ? self:other
                    Claude.dialogue(ask.bot.friend,reply.bot.friend){[weak self] in self?.useDialogue($0,t)}
                }
            }else{
                runtime.partnerAsks=play.game == .comfort ? needsComfort && !other.needsComfort:play.game == .gift && turn/2%2==1
                let first=runtime.partnerAsks ? other:self,second=runtime.partnerAsks ? self:other
                runtime.conversation=[first.bot.friend.banter(play.game,false),second.bot.friend.banter(play.game,true)]
            }
        }
        let elapsed=runtime.metAt==0 ? 0:t-runtime.metAt
        let chase=play.game == .chase,close=[.five,.gift,.comfort,.wrestle].contains(play.game)
        let travel=chase ? min(185,area.width*0.19)*sin(elapsed*1.13):0
        let radius=max(pet.frame.width,other.pet.frame.width)/2
        for c in pets {
            let w=c.pet.frame.width
            let gap=close ? w*0.397 : chase ? radius+20:radius+38
            let y=close ? radius:w/2
            c.target=CGPoint(x:area.midX+travel+c.runtime.meetSide*gap,y:area.minY+y)
            c.nextWalk=t+2
        }
        if runtime.metAt==0 {
            if t-runtime.lastMeeting>14 {endMeeting(t);return}
            guard pets.allSatisfy({hypot($0.pet.frame.midX-$0.target.x,$0.pet.frame.midY-$0.target.y)<13}) else{return}
            if runtime.waiting && t-runtime.lastMeeting<7 {return}
            runtime.waiting=false
            runtime.metAt=t
            for c in pets {
                c.runtime.delighted=uptime()+5
                if ![.rest,.comfort].contains(play.game) {c.cheer=t+0.8}
            }
        }
        let dt=t-runtime.metAt
        let step=runtime.dialogStep
        if step<runtime.conversation.count && dt>=Double(step)*3.7 {
            let speaker=(step%2==0) != runtime.partnerAsks ? self:other
            if murmurs {speaker.runtime.socialLine=runtime.conversation[step]}
            if play.game == .chat && step==3 {for c in pets {c.cheer=t+0.8}}
            if step==1,play.game == .gift || play.game == .comfort {speaker.heartUntil=t+1.6}
            runtime.dialogStep+=1
        }
        if dt>=play.game.duration {
            earn(.duo(play.game,other.bot.friend))
            Friendship.add(play.game,bot.friend,other.bot.friend)
            if play.game == .gift {for c in pets {c.bot.friend.remember(.gift)}}
            if play.game == .comfort {(runtime.partnerAsks ? self:other).feel(.pat)}
            if growth.games>=50 {for c in pets {c.cheer=t+0.8;c.spinUntil=t+1.2}}
            prefs.set((prefs.integer(forKey:"dialogIndex")+1)%Duo.allCases.count,forKey:"dialogIndex")
            endMeeting(t)
        }
    }
    static let quietChoices = [("關閉",0),("30 分鐘",30),("1 小時",60),("2 小時",120),("直到手動關閉",-1)]
    var quietTitle:String {
        guard prefs.bool(forKey:"quietMode") else{return L("簡報勿擾")}
        guard let end=prefs.object(forKey:"quietEnd") as? Date else{return L("🌙 勿擾中 · 手動關閉")}
        return L("🌙 勿擾至")+" "+end.formatted(date:.omitted,time:.shortened)
    }
    func setupQuietMenu(){
        quietItem.title=quietTitle
        menu.insertItem(quietItem,at:1)
        let choices=NSMenu()
        quietItem.submenu=choices
        for (title,minutes) in Controller.quietChoices {
            let option=choices.addItem(withTitle:title,action:#selector(chooseQuiet(_:)),keyEquivalent:"")
            option.target=self
            option.tag=minutes
        }
        updateQuiet(Date())
    }
    @objc func chooseQuiet(_ item:NSMenuItem){setQuiet(item.tag)}
    func setQuiet(_ minutes:Int,now:Date=Date()){
        prefs.set(minutes != 0,forKey:"quietMode")
        prefs.set(minutes>0 ? now.addingTimeInterval(Double(minutes)*60):nil,forKey:"quietEnd")
        updateQuiet(now)
    }
    func updateQuiet(_ now:Date){
        if let end=prefs.object(forKey:"quietEnd") as? Date,end<=now {
            prefs.set(false,forKey:"quietMode")
            prefs.removeObject(forKey:"quietEnd")
        }
        let on=prefs.bool(forKey:"quietMode")
        let title=on ? "M-01 🌙":"M-01"
        if status.button?.title != title {status.button?.title=title}
        let label=quietTitle
        status.button?.toolTip=label
        quietItem.title=label
        for c in pets where c.runtime.muted != on {
            c.runtime.muted=on
            if on {
                c.hum?.stop()
                c.until=0
                c.tasks.pending.removeAll()
                c.runtime.socialLine=nil
                c.bubble.orderOut(nil)
                c.badge.orderOut(nil)
            }else {c.nextHum=uptime()+15}
        }
    }
    func syncEnvironment(_ t:Double) {
        guard t>=runtime.nextCheck else{return}
        runtime.nextCheck=t+2
        updateQuiet(Date())
        whimsy(t)
        if t>=runtime.nextFeel {runtime.nextFeel=t+60;for p in pets {p.feel()}}
        if growth.diary.first?.date != Calendar.current.startOfDay(for:Date()) {for p in pets {p.earn(.visit)}}
        var battery=false
        if let info=IOPSCopyPowerSourcesInfo()?.takeRetainedValue(){
            battery=IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String? == "Battery Power"
        }
        var full=false
        if prefs.bool(forKey:"hideFullscreen"),let front=NSWorkspace.shared.frontmostApplication,
           front.processIdentifier != getpid(),let screen=pet.screen,
           let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],kCGNullWindowID) as? [[String:Any]] {
            let expected=CGRect(x:screen.frame.minX,y:(NSScreen.screens.first?.frame.maxY ?? 0)-screen.frame.maxY,width:screen.frame.width,height:screen.frame.height)
            full=list.contains {row in
                guard row["kCGWindowOwnerPID"] as? Int32 == front.processIdentifier,
                      row["kCGWindowLayer"] as? Int == 0, let b=row["kCGWindowBounds"] as? [String:CGFloat],
                      let x=b["X"],let y=b["Y"],let w=b["Width"],let h=b["Height"] else{return false}
                return CGRect(x:x,y:y,width:w,height:h).insetBy(dx:-1,dy:-1).contains(expected)
            }
        }
        for c in pets {
            _ = c.tasks.phase(t)
            c.runtime.battery=battery
            if c.runtime.automaticHide != full {
                c.runtime.automaticHide=full
                if full {c.pet.orderOut(nil)} else if !c.runtime.manuallyHidden {c.pet.orderFrontRegardless()}
            }
        }
        akane.view.preferredFramesPerSecond=battery || prefs.bool(forKey:"eco") ? 15:30
        let away=full || runtime.manuallyHidden
        if Akane.on && akane.panel.isVisible==away {if away {akane.panel.orderOut(nil);akane.box.orderOut(nil)} else {akane.panel.orderFrontRegardless()}}
    }
    func frameRate(_ t:Double)->Int {
        if !pet.isVisible {return 1}
        if mode == .sleep {return 2}
        let saver=prefs.bool(forKey:"eco") || runtime.battery
        if runtime.guest != nil || spinUntil>t || heartUntil>t || play.action != nil || bot.grab != nil || motion.active || motion.touch>t || t-motion.landed<0.32 || runtime.motion || runtime.meetSide != 0 || !tasks.running.isEmpty || cheer>t || motion.until>t {return saver ? 20:30}
        return saver ? 6:10
    }
    func pump(){
        let t=uptime()
        if !preview {syncEnvironment(t);meeting(t)}
        var rate=1
        for c in pets {
            let fps=c.frameRate(t)
            rate=max(rate,fps)
            if t-c.runtime.lastFrame >= 0.89/Double(fps) {
                c.runtime.lastFrameTime=min(0.10,t-c.runtime.lastFrame)
                c.runtime.lastFrame=t
                if fps != c.runtime.fps {c.runtime.fps=fps;c.bot.preferredFramesPerSecond=fps}
                c.tick()
            }
        }
        if rate != runtime.timerFPS {
            runtime.timer?.invalidate()
            runtime.timerFPS=rate
            let timer=Timer(timeInterval:1/Double(rate),repeats:true){[weak self] _ in self?.pump()}
            runtime.timer=timer
            RunLoop.main.add(timer,forMode:.common)
        }
    }
}
