import Cocoa
import SwiftUI
private final class ChatterPreview:Controller {
    var response="陪你喝杯茶。"
    override func askAI(_ key:String,_ prompt:String,instructions:String,timeout:Double,completion:@escaping(String,Int)->Void){
        precondition(preview && key=="fixture" && !prompt.contains("PRIVATE"))
        completion(response,response.isEmpty ? 503:200)
    }
}
extension Controller {
    func testWorkLog(){
        precondition(preview)
        let now=Date()
        let start=WorkLog.since(now,7)
        let first=WorkLog.Run(source:"Codex",end:start.addingTimeInterval(90),seconds:120,result:"回覆")
        let second=WorkLog.Run(source:"Claude Code",end:start.addingTimeInterval(150),seconds:90,result:"回覆")
        let unknown=WorkLog.Run(source:"Codex",end:now,seconds:nil,result:"中斷")
        let old=WorkLog.Run(source:"Codex",end:start.addingTimeInterval(-100),seconds:30,result:"錯誤")
        workLog.rows=[second,first,unknown,old]
        workLog.save()
        let recent=WorkLog.load().recent(now)
        let totals=WorkLog.totals(recent,from:start)
        precondition(recent.count==3 && totals.sum==180 && totals.union==150)
        precondition(workLog.habit(now)?.contains("常用")==true)
        let sample=Tasks()
        sample.enabled=true
        let packet="claude\n0123456789abcdef\n111\n修正按鈕錯誤"
        var calls=0
        sample.route={source,suffix,id,_,_,text in
            precondition(source=="Claude Code" && suffix.isEmpty && id=="0123456789abcdef" && text=="修正按鈕錯誤")
            calls+=1
        }
        sample.readPacket("invalid")
        let dir="/private/tmp/m01-"+UUID().uuidString
        precondition(mkdir(dir,0o700)==0)
        let fd=m01Recap(dir,"recap.sock",nil)
        precondition(fd>=0 && m01Recap(dir,"recap.sock",packet)==0)
        var buf=[UInt8](repeating:0,count:2048)
        let n=recv(fd,&buf,2048,MSG_DONTWAIT)
        close(fd)
        unlink(dir+"/recap.sock")
        rmdir(dir)
        precondition(n==packet.utf8.count)
        sample.readPacket(String(decoding:buf.prefix(n),as:UTF8.self))
        sample.ingest("Claude Code","")
        precondition(calls==1)
        let one="0123456789abcdef",two="fedcba9876543210"
        let first1=sample.receive("Codex",".start",1,id:one),second1=sample.receive("Codex",".start",1,id:two)
        precondition(first1.label=="Codex · BCDEF")
        for bad in ["codex\nshort\nAIPets","codex\n"+one+"\n","codex\n"+one+"\na\nb","other\n"+one+"\nAIPets"] {sample.readProject(bad)}
        precondition(Tasks.projects.isEmpty)
        sample.readProject("codex\n"+one+"\nAIPets")
        precondition(first1.label=="Codex · AIPets" && second1.label=="Codex · 43210")
        sample.readProject("codex\n"+two+"\nAIPets")
        precondition(first1.label=="Codex · AIPets BCDEF" && second1.label=="Codex · AIPets 43210")
        _ = sample.focus(4000)
        precondition(Tasks.projects.isEmpty && sample.active.isEmpty)
        let sky=Life()
        sky.weatherFailed("x");sky.weatherFailed("x")
        precondition(sky.messages.count==1)
        print("PASS project names, duplicate folders, expiry and one notice per weather outage")
        let job=sample.receive("Codex",".ask",10,id:"ask")
        precondition(meetingAdvice([job]).contains("授權") && meetingAdvice([]).isEmpty)
        precondition(sample.care(129,minutes:15,friend:.robot)==nil)
        precondition(sample.care(130,minutes:15,friend:.robot)?.contains("授權")==true)
        precondition(sample.care(140,minutes:15,friend:.robot)==nil)
        precondition(Life.breakLine(.cat,count:2,hour:8).contains("2 件"))
        precondition(Life.breakLine(.cat,count:0,hour:23).contains("夜深"))
        print("PASS private relay, overlap, cutoff, persistence, habits and contextual care")
    }
    func testBriefing(){
        precondition(preview)
        precondition(Topic.validated(["測試","PRIVATE"])==["測試"])
        precondition(Topic.labels("Tests failed").first=="遇到阻礙")
        precondition(Topic.labels("PRIVATE-123").isEmpty)
        let sample=Tasks()
        sample.enabled=true
        sample.receive("Claude Code",".start",10,id:"first")
        sample.receive("Claude Code",".edit",11,id:"first")
        sample.receive("Claude Code","",76,id:"first",topics:["文件"])
        let recap=sample.take()!
        precondition(recap.contains("文件") && recap.contains("編輯請求 1 次") && recap.contains("01:06"))
        precondition(!Controller.morningDue(hour:7,alreadyShown:false))
        precondition(Controller.morningDue(hour:8,alreadyShown:false))
        precondition(!Controller.morningDue(hour:9,alreadyShown:true))
        precondition(!Controller.morningDue(hour:12,alreadyShown:false))
        let compact=Controller.brief(weather:"臺北 23°C",agenda:["09:00 晨會","午餐"],todos:["繳費"],compact:true)
        precondition(compact.contains("晨會") && compact.contains("繳費") && !compact.contains("午餐"))
        let full=Controller.brief(weather:"",agenda:["晨會","午餐"],todos:nil,compact:false)
        precondition(full.contains("午餐") && full.contains("未啟用"))
        words.stringValue=compact
        words.sizeToFit()
        precondition(words.frame.height>48 && words.frame.width<500)
        precondition(Controller.spokenLine("對主人說：「喵星來了～」",prompt:"早晨")=="喵星來了～")
        precondition(Controller.spokenLine("進行中 2 件，今天收到 3 則回覆。",prompt:"早晨").isEmpty)
        precondition(Controller.spokenLine("早晨，主人正在忙工作",prompt:"早晨，主人正在忙工作。").isEmpty)
        precondition(Controller.shortLine("  嘿\n 一起加油  ")=="嘿 一起加油")
        precondition(Controller.shortLine(String(repeating:"字",count:40)).count==33)
        let mock=ChatterPreview()
        mock.secret.stringValue="fixture"
        prefs.set(true,forKey:"aiChatter")
        mock.tasks.receive("Codex",".start",uptime(),id:"PRIVATE")
        mock.generateLine()
        precondition(mock.aiLine=="陪你喝杯茶。" && mock.aiRequest==nil)
        mock.response=""
        mock.generateLine()
        precondition(mock.aiLine=="" && mock.aiStatus.contains("503"))
        prefs.removeObject(forKey:"aiChatter")
        print("PASS AI chatter with simulated success and service error")
        print("PASS relay topics, private text exclusion, elapsed time, morning window and multiline brief")
    }
    func testPresence(){
        testBriefing()
        precondition(preview)
        let now=Date(), t=uptime()
        for minutes in [30,60,120] {
            setQuiet(minutes,now:now)
            updateQuiet(now.addingTimeInterval(Double(minutes*60-1)))
            precondition(runtime.muted && status.button?.title=="M-01 🌙" && quietItem.title.contains("勿擾至"))
            updateQuiet(now.addingTimeInterval(Double(minutes*60)))
            precondition(!runtime.muted && status.button?.title=="M-01" && prefs.object(forKey:"quietEnd")==nil)
        }
        setQuiet(-1)
        updateQuiet(now.addingTimeInterval(86400))
        precondition(runtime.muted)
        setQuiet(0)
        tasks.active=[:];tasks.pending=[]
        mode="停留";audible=false
        tasks.receive("Claude Code",".start",t,id:"11111")
        tasks.receive("Claude Code",".start",t+5,id:"22222")
        work(t+12)
        precondition(badge.isVisible && ["2 件","11111","00:12","22222","00:07"].allSatisfy{workLabel.stringValue.contains($0)})
        tasks.receive("Claude Code","",t+13,id:"11111")
        murmur(t+13)
        work(t+13)
        precondition(bubble.isVisible && badge.isVisible && !bubble.frame.intersects(badge.frame))
        precondition(workLabel.stringValue.contains("00:08") && words.stringValue.contains("11111"))
        tasks.receive("Claude Code","",t+14,id:"22222")
        route("Codex",".start",id:"33333")
        murmur(t+15,manual:true)
        precondition(words.stringValue.contains("11111") && tasks.pending.count==1)
        murmur(t+21)
        precondition(words.stringValue.contains("22222") && tasks.pending.isEmpty)
        chatterIndex=0
        murmur(t+29)
        precondition(words.stringValue.contains("Codex") && !manualPending)
        tasks.active=[:]
        tasks.receive("Codex",".start",t,id:"44444")
        precondition(tasks.care(t+899,minutes:15,friend:.robot)==nil)
        precondition(tasks.care(t+900,minutes:0,friend:.robot)==nil)
        precondition(tasks.care(t+900,minutes:15,friend:.robot)?.contains("44444")==true)
        precondition(tasks.care(t+1200,minutes:15,friend:.robot)==nil)
        let sample=Life()
        sample.weather="測試城市 20°C";sample.weatherAt=now
        let lines=sample.contextLines(hour:8,jobs:[],replies:5)
        precondition(lines.contains(sample.weather) && lines.contains{$0.contains("早安")} && lines.contains{$0.contains("5 則")})
        sample.weatherAt=now.addingTimeInterval(-6000)
        precondition(!sample.contextLines(hour:23,jobs:[],replies:0).contains(sample.weather))
        tasks.active=[:];until=0
        work(t)
        print("PASS timed quiet mode, two visible timers, queued replies, context and one-time care")
    }
    func testPlay(_ other:Controller){
        let t=uptime()
        until=0;showingAlert=false;other.until=0
        mode="停留";other.mode="停留"
        runtime.delighted=0;cheer=0
        play.engaged=t-180
        precondition(feeling(t)=="無聊")
        runtime.delighted=t+2
        precondition(feeling(t)=="開心")
        for (i,f) in Friend.allCases.enumerated() {
            changeFriend(f)
            for (j,a) in Pastime.allCases.enumerated() {
                performPlay(a)
                precondition(play.action==a && bot.arms.count==2)
                bot.head.position.y=0.93
                bot.base.eulerAngles=V()
                bot.head.eulerAngles=V()
                bot.animateFriend(t,false,false)
                for eye in bot.eyes {eye.scale.y=1}
                animatePlay(play.began+a.duration*(a == .ball ? 0.28:0.5))
                precondition(play.cup.isHidden == (a != .coffee) && play.mat.isHidden == (a != .nap))
                precondition(play.ball.isHidden == (a != .ball) && play.chest.isHidden == (a != .treasure))
                if a == .nap {precondition(feeling(t)=="疲倦")}
                if a == .ball {precondition(feeling(t)=="興奮")}
                let data=NSBitmapImageRep(data:bot.snapshot().tiffRepresentation!)!
                try! data.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"pose-\(i)-\(j).png"))
            }
        }
        tasks.receive("Codex",".ask",t,id:"abc")
        planPlay(t);animatePlay(t)
        precondition(play.action==nil && play.chest.isHidden && feeling(t)=="擔心")
        tasks.active.removeAll()
        changeFriend(.robot);other.changeFriend(.cat)
        for game in Duo.allCases {
            playTogether(game)
            precondition(runtime.meetSide != 0 && play.game==game)
            place(target);other.place(other.target)
            meeting(t+1)
            let start=runtime.metAt
            let old=target
            meeting(start+3.8)
            for c in pets {
                c.bot.head.position.y=0.93
                c.bot.head.eulerAngles=V(0,-c.runtime.meetSide*0.61,0)
                c.bot.animateFriend(t,false,false)
                for eye in c.bot.eyes {eye.scale.y=1}
                c.animatePlay(start+3.8)
                if game == .five {
                    let data=NSBitmapImageRep(data:c.bot.snapshot().tiffRepresentation!)!
                    try! data.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:c.runtime.meetSide<0 ? "left.png":"right.png"))
                }
                precondition(c.play.mat.isHidden == (game != .rest))
                precondition(c.play.flash.isHidden == (game != .five))
            }
            if game == .chase {precondition(old != target)}
            meeting(start+game.duration+0.1)
            precondition(runtime.meetSide==0 && other.runtime.meetSide==0)
        }
        for c in pets {c.animatePlay(t);c.runtime.delighted=0;c.runtime.contact=0;c.cheer=0}
        print("PASS 42 poses, five emotions, four duo activities and task preemption")
    }
    func testGrowth(){
        precondition(preview)
        let now=Date()
        var g=Growth()
        precondition(!g.unlocked(.hat) && g.unlocked(.glasses))
        for _ in 0..<2 {g.earn(.water,.robot,now:now);g.earn(.rest,.cat,now:now)}
        precondition(g.xp==20 && g.days==1 && g.diary[0].names.count==2)
        g.earn(.reply,.shiba,now:now)
        precondition(g.unlocked(.hat) && g.xp==40 && g.diary[0].story.contains("初次見面"))
        for i in 1...31 {g.earn(.visit,.shiba,now:Calendar.current.date(byAdding:.day,value:i,to:now)!)}
        precondition(g.days==32 && g.diary.count==30 && !g.diary[0].water)
        for _ in 1...99 {g.earn(.reply,.cat)}
        for _ in 1...50 {g.earn(.duo(.five,.panda),.dino)}
        precondition(g.diary[0].story.contains("擊掌") && g.diary[0].names.contains("糰子"))
        precondition(g.games==50 && g.unlocked(.pack) && !g.unlocked(.crown))
        g.xp=2898;g.earn(.pat,.panda)
        precondition(g.level==30 && g.unlocked(.crown))
        growth=g
        mode="停留";until=0;showingAlert=false;cheer=0
        for f in Friend.allCases {
            prefs.removeObject(forKey:"wear."+f.name)
            changeFriend(f)
            wear(.hat);wear(.scarf);wear(.glasses);wear(.pack)
            bot.head.position.y=0.93;bot.head.eulerAngles=V(-0.16,0.08,0)
            bot.base.eulerAngles=V(0,-0.23,0)
            bot.animateFriend(1,false,false)
            for e in bot.eyes {e.scale.y=1}
            func capture(_ tag:String) {
                let data=NSBitmapImageRep(data:bot.snapshot().tiffRepresentation!)!
                try! data.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:tag+"-"+String(f.rawValue)+".png"))
            }
            capture("wear")
            wear(.crown)
            precondition(!f.clothes.contains(.hat) && f.clothes.contains(.crown))
            capture("crown")
            bot.outfit([])
            bot.atHome(true,1)
            capture("home")
            bot.atHome(false,1)
            prefs.removeObject(forKey:"wear."+f.name)
        }
        changeFriend(.shiba)
        goHome();tick()
        precondition(mode=="小屋" && !bot.house.isHidden)
        tasks.receive("Codex",".start",uptime());tick()
        precondition(bot.house.isHidden && bot.headwear.isHidden)
        tasks.active=[:];tick()
        precondition(!bot.house.isHidden)
        goHome();tick()
        precondition(bot.house.isHidden)
        growth=Growth()
        earn(.reply);earn(.water);earn(.pat)
        precondition(Growth.load().xp==32)
        earn(.duo(.five,.panda))
        for f in Friend.allCases {
            precondition(!f.banter(.five,true).isEmpty && !f.tone.isEmpty && !f.label.isEmpty)
            let queue=Tasks()
            queue.enabled=true
            queue.receive("Codex",".start",1)
            precondition(queue.care(901,minutes:15,friend:f) != nil)
            queue.receive("Codex","",902)
            precondition(queue.take(f) != nil)
        }
        print("PASS growth, daily reset, five achievements, seven outfits, cottage, work priority and diary")
    }
    func testCompanion(){
        precondition(preview)
        testWorkLog()
        testPresence()
        let t=uptime()
        let a=Tasks()
        a.receive("Codex",".start",t,id:"first")
        a.receive("Codex",".start",t+1,id:"second")
        a.receive("Codex",".ask",t+2,id:"first")
        precondition(a.running.count==2 && a.phase(t+3)?.1 == .ask)
        a.receive("Codex",".resume",t+4,id:"first")
        a.receive("Codex","",t+5,id:"first")
        precondition(a.running.count==1 && a.running.first?.elapsed(t+6)=="00:05")
        a.receive("Codex",".interrupt",t+7,id:"second")
        precondition(a.running.isEmpty && a.phase(t+18)==nil)
        var seen=0
        a.enabled=true
        a.route={_,_,_,_,_,_ in seen+=1}
        a.ingest("Codex",".start")
        a.ingest("Codex",".start",id:"test")
        a.ingest("Codex","",id:"test")
        a.ingest("Codex","")
        precondition(seen==2)
        print("PASS concurrent jobs, timing, permission priority, cancellation, old + new deduplication")
        tasks.active=[:];tasks.pending=[]
        mode="睡覺";precondition(frameRate(t)==2)
        mode="停留";runtime.motion=false;runtime.battery=false;runtime.delighted=0;runtime.meetSide=0
        precondition(frameRate(t)<=10)
        pair(true)
        let b=partner!
        testDesktop()
        for c in pets {
            precondition(c.pet.frame.size == NSSize(width:125,height:125))
            for width:CGFloat in [180,250,125] {
                c.action(c.menu.item(withTitle:L("調整大小"))!)
                precondition(c.pet.frame.size == NSSize(width:width,height:width) && c.bot.frame.size == c.pet.frame.size)
            }
        }
        print("PASS both pets default to 125 and cycle through 180, 250, 125")
        for c in pets {c.pet.orderOut(nil);c.runtime.manuallyHidden=true}
        precondition(m01RegisterRecall { controller.recallPets() })
        var event:EventRef?
        var key=EventHotKeyID(signature:0x4D303152,id:1)
        precondition(CreateEvent(nil,UInt32(kEventClassKeyboard),UInt32(kEventHotKeyPressed),0,0,&event)==noErr)
        precondition(SetEventParameter(event,UInt32(kEventParamDirectObject),UInt32(typeEventHotKeyID),MemoryLayout<EventHotKeyID>.size,&key)==noErr)
        precondition(SendEventToEventTarget(event,GetApplicationEventTarget())==noErr)
        precondition(pets.allSatisfy{$0.pet.isVisible && !$0.runtime.manuallyHidden})
        precondition(!pet.frame.intersects(b.pet.frame))
        print("PASS recall both hidden pets")
        testPlay(b)
        b.mode="漫遊";mode="漫遊"
        runtime.nextMeeting=0
        meeting(t)
        precondition(runtime.meetSide != 0)
        place(target);b.place(b.target);meeting(t+1)
        precondition(runtime.dialogStep==1 && runtime.delighted>t)
        meeting(t+5)
        precondition(runtime.dialogStep==2)
        endMeeting(t+10)
        print("PASS sleep/idle, two-pet meeting, bond and dialogue")
        testGrowth()
        changeFriend(.robot);b.changeFriend(.cat)
        route("Claude Code",".start",id:"52ff9")
        route("Codex",".start",id:"41e32")
        pair(false)
        precondition(tasks.running.count==2)
        pair(true)
        precondition(partner?.tasks.running.count==1 && tasks.running.count==1)
        journal.clear()
        for (name,kind) in [("Codex · 41E32","開始"),("Claude Code · 52FF9","開始")] {journal.append(name,kind)}
        openDashboard()
        guard let view=runtime.dashboard?.win.contentView else{fatalError("Dashboard missing")}
        view.layoutSubtreeIfNeeded()
        view.displayIfNeeded()
        guard let bitmap=view.bitmapImageRepForCachingDisplay(in:view.bounds) else{fatalError("No bitmap")}
        view.cacheDisplay(in:view.bounds,to:bitmap)
        try! bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:FileManager.default.currentDirectoryPath+"/Dashboard.png"))
        for page in 1...8 {
            if CommandLine.arguments.contains("--languages") {language([0,1,2,3,4,1,2,4,1][page])}
            let v=NSHostingView(rootView:Board(c:self,page:page==8 ? 6:page,diary:page==8))
            runtime.dashboard!.win.contentView=v
            v.layoutSubtreeIfNeeded()
            v.displayIfNeeded()
            let bitmap=v.bitmapImageRepForCachingDisplay(in:v.bounds)!
            v.cacheDisplay(in:v.bounds,to:bitmap)
            let file="Page"+String(page)+".png"
            try! bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:FileManager.default.currentDirectoryPath+"/"+file))
        }
        language(0)
        print("PASS route handoff and dashboard render")
    }
}

extension Controller {
    func testDesktop(){
        let m=Motion(),screen=NSRect(x:-1200,y:40,width:1200,height:900)
        let p=CGPoint(x:-600,y:180)
        precondition(Motion.dockRoute(screen,screen,64,p).isEmpty)
        for a in [NSRect(x:-1200,y:100,width:1200,height:810),NSRect(x:-1140,y:40,width:1140,height:870),NSRect(x:-1200,y:40,width:1140,height:870)] {
            let route=Motion.dockRoute(screen,a,64,p)
            precondition(route.count==22 && route.allSatisfy{a.contains($0)} && route[15] != route.last)
        }
        m.dragTime=1;m.drag(42,20,1.02)
        precondition(m.speed>0 && m.lateral>0)
        let x=m.slide(-65,screen,64,0.05)
        precondition(x == -64 && m.lateral<0)
        precondition(LocalAI.parseDialogue("貓：一起玩嗎？\n兔：好呀！")==["一起玩嗎？","好呀！"])
        precondition(LocalAI.parseDialogue("只有一句").isEmpty)
        let previous=Language.index
        for row in Language.table.values {
            precondition(row.count==5 && row.allSatisfy{!$0.isEmpty && $0.filter{$0=="%"}.count==row[0].filter{$0=="%"}.count})
        }
        for i in Language.names.indices {
            language(i)
            precondition(menu.item(withTitle:L("桌面互動與提醒"))?.submenu?.item(withTag:2)?.command=="游標追逐")
            precondition(menu.item(withTitle:L("跳上 Dock"))?.command=="跳上 Dock")
            precondition(partner?.menu.item(withTitle:L("調整大小"))?.command=="調整大小")
            precondition(L("設定")==["設定","Settings","設定","设定","설정"][i])
            precondition(Friend.allCases.flatMap{$0.chatter}.allSatisfy{Language.table[$0] != nil})
        }
        language(previous)
        place(CGPoint(x:area.midX,y:area.midY))
        let t=uptime(),f=pet.frame
        mode="漫遊";motion.chase=true;play.action=nil
        let center=CGPoint(x:f.midX,y:f.midY)
        motion.pointer=center
        physics(t,center)
        precondition(motion.touch>t)
        gesture(t+0.36)
        precondition(bot.arms[motion.paw].scale.y>1)
        physics(t+2,CGPoint(x:center.x-54,y:center.y))
        precondition(target.x>center.x || target.x==area.maxX-f.width/2)
        physics(t+4,CGPoint(x:center.x-210,y:center.y))
        precondition(target.x==center.x-210)
        motion.reset();motion.chase=false;mode="停留"
        motion.ledges=[NSRect(x:area.midX-200,y:area.minY,width:400,height:200)]
        adventure("爬上視窗")
        for i in 1...180 {physics(t+Double(i)/30,center)}
        precondition(motion.seat != nil && motion.path.isEmpty)
        gesture(Double.pi/2.7)
        precondition(bot.head.position.z>0.3)
        gesture(t+6)
        motion.ledges=[]
        physics(t+7,center)
        precondition(motion.seat==nil)
        pet.setFrameOrigin(CGPoint(x:-9000,y:-9000))
        applicationDidChangeScreenParameters(Notification(name:NSApplication.didChangeScreenParametersNotification))
        precondition(NSScreen.screens.contains{$0.visibleFrame.contains(pet.frame)})
        motion.reset();place(center)
        print("PASS Dock edges and hidden Dock, throw, dialogue parser and 5 languages")
    }
}
