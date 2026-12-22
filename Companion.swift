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
    var dialogStep=0
    var fps=30
    var single:DispatchWorkItem?
    var dashboard:Dashboard?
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
    var mood:String {
        if mode=="睡覺" {return "好夢中"}
        if tasks.running.contains(where:{$0.phase == .ask}) {return "等你確認"}
        if !tasks.running.isEmpty {return "專心"}
        if cheer>uptime() || runtime.delighted>uptime() {return "開心"}
        if runtime.meetSide != 0 {return "玩心大開"}
        return affinity>=60 ? "安心":affinity>=20 ? "親近":"好奇"
    }
    func bond(_ delta:Int) {
        if uptime()-runtime.contact<5 {return}
        runtime.contact=uptime()
        runtime.delighted=uptime()+5
        prefs.set(min(100,affinity+delta),forKey:"bond."+bot.friend.name)
    }
    @objc func pat(){
        if mode=="睡覺" {mode="停留"}
        bond(3)
        cheer=uptime()+0.8
        if tasks.running.isEmpty && tasks.pending.isEmpty && !runtime.quiet {
            runtime.socialLine=["電量補滿了，謝謝！","呼嚕…再摸一下。","最喜歡你摸摸我的耳朵。","一起搖擺吧！"][bot.friend.rawValue]
            until=0
        }
    }
    func click(_ count:Int){
        runtime.single?.cancel()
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
            tasks.pending.append("找不到 "+name+"，請在控制中心設定。");return
        }
        let config=NSWorkspace.OpenConfiguration()
        config.activates=true
        NSWorkspace.shared.openApplication(at:url,configuration:config){[weak self] _,error in
            if error != nil {DispatchQueue.main.async {self?.tasks.pending.append("無法切換至 "+name)}}
        }
    }
    @objc func openDashboard(){
        let c=primary
        if c.runtime.dashboard==nil {c.runtime.dashboard=Dashboard(c)}
        c.runtime.dashboard?.open()
    }
    @objc func meetNow(){
        let c=primary
        guard let p=c.partner else{c.tasks.pending.append("打開雙寵物模式就能一起玩。");return}
        guard !prefs.bool(forKey:"noSocial") else {c.tasks.pending.append("先在控制中心開啟夥伴互動。");return}
        guard c.jobs.isEmpty && c.pet.isVisible && p.pet.isVisible && c.pet.screen==p.pet.screen else{
            c.tasks.pending.append("等兩隻都在同一個桌面休息時再試吧。");return
        }
        c.pets.forEach{$0.mode="漫遊";$0.motion.falling=false;$0.motion.path=[];$0.until=0}
        c.runtime.nextMeeting=0
        c.meeting(uptime())
    }
    func endMeeting(_ t:Double){
        for c in pets {c.runtime.meetSide=0;c.runtime.socialLine=nil;c.nextWalk=t+1}
        runtime.metAt=0;runtime.nextMeeting=t+Double.random(in:120...245)
    }
    func meeting(_ t:Double) {
        guard let other=partner else{return}
        let allow = !runtime.quiet && !prefs.bool(forKey:"noSocial") && pet.screen==other.pet.screen &&
            pets.allSatisfy{$0.pet.isVisible && $0.mode=="漫遊" && $0.bot.grab==nil && $0.tasks.running.isEmpty && $0.deadline==nil && $0.tasks.pending.isEmpty}
        if !allow {if runtime.meetSide != 0 {endMeeting(t)};return}
        if runtime.meetSide==0 {
            if t<runtime.nextMeeting || until>t || other.until>t {return}
            runtime.meetSide = pet.frame.midX>=other.pet.frame.midX ? 1:-1
            other.runtime.meetSide = -runtime.meetSide
            runtime.dialogStep=0;runtime.lastMeeting=t
        }
        let gap=max(166,(pet.frame.width+other.pet.frame.width)*0.48)
        for c in pets {
            c.target=CGPoint(x:area.midX+c.runtime.meetSide*gap,y:area.minY+c.pet.frame.height/2)
            c.nextWalk=t+2
        }
        if runtime.metAt==0 {
            if t-runtime.lastMeeting>14 {endMeeting(t);return}
            guard pets.allSatisfy({hypot($0.pet.frame.midX-$0.target.x,$0.pet.frame.midY-$0.target.y)<13}) else{return}
            runtime.metAt=t
            for c in pets {c.bond(1);c.cheer=t+0.8}
        }
        let dt=t-runtime.metAt
        let lines = [["巡邏結束，要散步嗎？","我先去鍵盤佔位。"],["今天也一起加油！","先擊個掌吧！"],["你在聽什麼？","風扇的節拍呀。"]]
        let i=prefs.integer(forKey:"dialogIndex")%lines.count
        if runtime.dialogStep==0 {
            if murmurs {runtime.socialLine=lines[i][0]}
            runtime.dialogStep=1
        }
        if dt>3.65 && runtime.dialogStep==1 {
            if murmurs {other.runtime.socialLine=lines[i][1]}
            for c in pets {c.cheer=t+0.8}
            runtime.dialogStep=2
        }
        if dt>7.5 {prefs.set(i+1,forKey:"dialogIndex");endMeeting(t)}
    }
    func syncEnvironment(_ t:Double) {
        guard t>=runtime.nextCheck else{return}
        runtime.nextCheck=t+2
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
            c.runtime.muted=prefs.bool(forKey:"quietMode")
            if c.runtime.automaticHide != full {
                c.runtime.automaticHide=full
                if full {c.pet.orderOut(nil)} else if !c.runtime.manuallyHidden {c.pet.orderFrontRegardless()}
            }
            for j in c.tasks.running where t-j.start>1800 && !j.warned {
                c.tasks.active[j.id]?.warned=true
                journal.append(j.label+" 已執行 30 分鐘","提醒")
                if !c.runtime.quiet {c.tasks.pending.append(j.label+" 已執行 30 分鐘。")}
            }
        }
    }
    func frameRate(_ t:Double)->Int {
        if !pet.isVisible {return 1}
        if mode=="睡覺" {return 2}
        let saver=prefs.bool(forKey:"eco") || runtime.battery
        if bot.grab != nil || motion.falling || !motion.path.isEmpty || runtime.motion || runtime.meetSide != 0 || !tasks.running.isEmpty || cheer>t || motion.until>t {return saver ? 20:30}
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
