import Cocoa
import SwiftUI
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
        let mock=Controller()
        var reply="陪你喝杯茶。",prompts=""
        LocalAI.stub={prompts+=$0+$1;return reply}
        mock.tasks.receive("Codex",".start",uptime(),id:"PRIVATE")
        mock.generateLine()
        precondition(mock.aiLine=="陪你喝杯茶。" && mock.aiRequest==nil && !prompts.contains("PRIVATE"))
        reply=""
        mock.generateLine()
        precondition(mock.aiLine=="" && mock.aiStatus=="改用內建台詞")
        reply="喵"
        mock.input.stringValue="今天好嗎";mock.send()
        precondition(mock.answer.string=="喵" && !mock.busy)
        LocalAI.stub=nil
        mock.input.stringValue="還在嗎";mock.send()
        precondition(mock.answer.string.contains("請啟用") && !mock.busy)
        print("PASS local chatter and questions with simulated success, failure and no engine")
        print("PASS relay topics, private text exclusion, elapsed time, morning window and multiline brief")
    }
    func testPresence(){
        testBriefing()
        precondition(preview)
        let now=Date(), t=uptime().rounded(.down) // Whole seconds, so adding 900 gives exactly 900.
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
        for i in 0..<2000 {
            let clock=30+Double(i)*0.137
            precondition(Job(id:"x",source:"Codex",phase:.start,start:clock+5,expiry:0).elapsed(clock+12)=="00:07")
        }
        mode = .stay;audible=false
        tasks.receive("Claude Code",".start",t,id:"11111")
        tasks.receive("Claude Code",".start",t+5,id:"22222")
        work(t+12)
        precondition(badge.isVisible && ["2 件","11111","00:12","22222","00:07"].allSatisfy{workLabel.stringValue.contains($0)})
        let two=badge.frame.size,before=tasks.active
        precondition(workLabel.stringValue.split(separator:"\n").count==2)
        for id in ["44444","55555"] {tasks.receive("Claude Code",".start",t+12,id:id)}
        work(t+12)
        precondition(workLabel.stringValue.split(separator:"\n").count==3 && workLabel.stringValue.contains("4 件"))
        precondition(badge.frame.height>two.height && badge.frame.width<two.width+20)
        let card=badge.contentView!,shot=card.bitmapImageRepForCachingDisplay(in:card.bounds)!
        card.cacheDisplay(in:card.bounds,to:shot)
        try! shot.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"work-lines.png"))
        tasks.active=before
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
    func testCharacter(_ other:Controller){
        let start=Date(timeIntervalSince1970:1_800_000_000)
        func replay()->[Mood?] {
            var e=Emotion(),seen=[Mood?]()
            e.at=start
            func pass(_ minutes:Int,_ resting:Bool=false){
                for _ in 0..<minutes {e.advance(e.at.addingTimeInterval(60),resting:resting)}
                seen.append(e.mood(drowsy:false))
            }
            pass(1);e.feel(.pat);e.feel(.pat);pass(1)
            pass(180);pass(600);pass(120,true);e.feel(.visit);pass(1)
            return seen
        }
        let moods=replay()
        precondition(moods==replay() && moods==[nil,.cuddly,nil,.lonely,.lonely,nil],"\(moods)")
        // Ignored all day it gets lonely; working all day it gets tired, and a nap or two helps.
        var busy=Emotion();busy.at=start
        for minute in 1...480 {
            busy.advance(busy.at.addingTimeInterval(60),resting:false)
            if minute%24==0 {busy.feel(.reply)}
        }
        precondition(busy.mood(drowsy:false) == .tired)
        busy.feel(.nap)
        precondition(busy.mood(drowsy:false) != .tired)
        // A week away leaves the pet rested, and one visit is enough to settle it.
        var away=Emotion();away.at=start;away.energy=5
        away.advance(start.addingTimeInterval(7*86400),resting:false)
        precondition(away.energy>99 && away.company>=15 && away.mood(drowsy:true) == .lonely)
        away.feel(.visit)
        precondition(away.mood(drowsy:true)==nil)
        away.advance(start,resting:false)
        precondition(away.at==start && away.energy>99)
        var sleepy=Emotion();sleepy.energy=50
        precondition(sleepy.mood(drowsy:true) == .tired && sleepy.mood(drowsy:false)==nil)
        for _ in 0..<50 {sleepy.feel(.pat);sleepy.feel(.play)}
        precondition(sleepy.joy==100 && sleepy.energy==0 && sleepy.company==100)
        // Every friend differs in greeting, waiting and resting, and every line is translated.
        let all=Nature.all
        precondition(all.count==Friend.allCases.count)
        for lines in [all.map{$0.greet},all.map{$0.wait},Friend.allCases.map{Life.breakLine($0,count:0,hour:12)}] {precondition(Set(lines).count==7)}
        for n in all {
            precondition(n.lines.count==4 && n.scripts.count==2 && n.scripts.allSatisfy{$0.count==4 && Set($0).count==4})
            precondition(([n.greet,n.wait]+n.lines.values+n.scripts.flatMap{$0}).allSatisfy{Language.table[$0] != nil && $0.count<=20})
        }
        // Saved per friend, and work outranks any lasting mood.
        changeFriend(.panda)
        Emotion.store[.panda]=Emotion(company:20)
        feel()
        Emotion.store=[:]
        precondition(abs(Emotion.of(.panda).company-20)<0.1 && Emotion.of(.dino).company != Emotion.of(.panda).company)
        let t=uptime()
        mode = .stay;cheer=0;runtime.delighted=0;tasks.active=[:];tasks.pending=[];play.action=nil
        precondition(feeling(t) == .lonely)
        tasks.receive("Codex",".start",t,id:"mood");precondition(feeling(t) == .focused)
        tasks.receive("Codex",".ask",t,id:"mood");precondition(feeling(t) == .worried)
        tasks.active=[:]
        until=0;showingAlert=false;murmurs=true;audible=false;chatterIndex=primary.life.contextLines(hour:Calendar.current.component(.hour,from:Date()),jobs:[],replies:journal.count("回覆")).count
        murmur(t,manual:true)
        precondition(words.stringValue==Friend.panda.nature.lines[.lonely],words.stringValue)
        for (i,m) in [Mood.tired,.lonely,.cuddly].enumerated() {
            Emotion.store[.panda]=m == .tired ? Emotion(energy:5):m == .lonely ? Emotion(company:16):Emotion(joy:90,energy:90,company:95)
            precondition(feeling(t)==m)
            bot.head.position.y=0.93;bot.head.eulerAngles=V(-0.14,0.1,0);bot.base.eulerAngles=V(0,-0.2,0)
            bot.animateFriend(t,false,false)
            for eye in bot.eyes {eye.scale.y=1}
            animatePlay(2.36)
            let data=NSBitmapImageRep(data:bot.snapshot().tiffRepresentation!)!
            try! data.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"mood-\(i).png"))
        }
        // Four chats alternate who asks; each is a full script in order, then the next chat differs.
        changeFriend(.robot);other.changeFriend(.cat)
        for f in Friend.allCases {Emotion.store[f]=Emotion()}
        prefs.set(0,forKey:"talks")
        var heard=Set<[String]>()
        func chat(){
            until=0;other.until=0
            mode = .roam;other.mode = .roam
            playTogether(.chat)
            place(target);other.place(other.target)
        }
        for n in 0..<4 {
            chat()
            var lines=[String]()
            meeting(t)
            let began=runtime.metAt
            for i in 0..<4 {
                if i>0 {meeting(began+Double(i)*3.7+0.05)}
                let speaker=(i%2==0) != (n%2==1) ? self:other,listener=speaker===self ? other:self
                precondition(listener.runtime.socialLine==nil)
                lines.append(speaker.runtime.socialLine!)
                speaker.runtime.socialLine=nil
            }
            precondition((n%2==1 ? Friend.robot:.cat).nature.scripts[n/2]==lines)
            heard.insert(lines)
            meeting(began+Duo.chat.duration+0.1)
            precondition(runtime.meetSide==0)
        }
        precondition(heard.count==4)
        for stop in 0..<3 {
            chat();meeting(t)
            precondition(runtime.dialogStep==1)
            if stop==0 {tasks.receive("Codex",".start",t,id:"stop")}
            if stop==1 {setQuiet(-1)}
            if stop==2 {changeFriend(.shiba)}
            meeting(t+4)
            precondition(runtime.meetSide==0 && runtime.conversation.isEmpty && pets.allSatisfy{$0.runtime.socialLine==nil})
            tasks.active=[:];setQuiet(0);changeFriend(.robot)
        }
        print("PASS replayable moods, seven natures, mood lines and four-line chats that yield to work, quiet and costume changes")
    }
    func testLanguages(){
        defer {language(0);prefs.removeObject(forKey:"nickname")}
        let han={(s:String) in s.unicodeScalars.contains{(0x4E00...0x9FFF).contains($0.value)}}
        for (key,row) in Language.table {
            precondition(row.count==5 && row.allSatisfy{!$0.isEmpty},key)
            precondition(Set(row.map{$0.components(separatedBy:"%@").count}).count==1,key)
            precondition(!han(row[1]) && !han(row[4]),key)
        }
        // Everything a pet can say must exist in English and Korean, not fall back to Chinese.
        let sample=Life();sample.weather="";let t=uptime()
        for index in [1,4] {
            language(index)
            var said=[String]()
            for f in Friend.allCases {
                said+=Duo.allCases.flatMap{[f.banter($0,false),f.banter($0,true)]}
                said+=f.chatter.map(L)+[L(f.snack),L(f.nature.greet),L(f.nature.wait),L(Life.breakLine(f,count:0,hour:12)),L(f.name),L(f.trait)]
                let q=Tasks();q.enabled=true
                q.receive("Codex",".start",1);said.append(q.care(901,minutes:15,friend:f)!)
                q.pending=[Tasks.Notice(text:"x",done:true)];said.append(q.take(f)!)
            }
            for hour in 0..<24 {said+=sample.contextLines(hour:hour,jobs:[],replies:3)}
            said+=sample.contextLines(hour:9,jobs:[tasks.receive("Codex",".ask",t,id:"L")],replies:0)
            said+=Topic.allCases.map{L($0.rawValue)}+Pastime.allCases.map{L($0.rawValue)}+Duo.allCases.map{L($0.rawValue)}
            tasks.active=[:]
            for line in said {precondition(!han(line),line)}
        }
        // Commands work in any language, whatever is on screen, and keep the content untouched.
        changeFriend(.robot)
        for (add,long,list,forget,clear,nick) in [
            ("remember Tea A","Always remember Black Coffee","my memories","forget tea","clear memories","call me Lee"),
            ("覚えて お茶","ずっと覚えて コーヒー","記憶一覧","忘れて お茶","記憶を消去","呼んで リー"),
            ("기억해 녹차","계속 기억해 커피","내 기억","잊어줘 녹차","기억 삭제","불러줘 리"),
            ("记住 茶","长期记住 咖啡","我的记忆","忘记 茶","清除记忆","叫我 李")] {
            func say(_ q:String)->String {input.stringValue=q;send();return answer.string}
            _ = say(add);_ = say(long)
            precondition(bot.friend.notes.count==1 && bot.friend.kept.count==1,add)
            precondition(say(list).contains(bot.friend.kept[0]) && long.hasSuffix(bot.friend.kept[0]))
            _ = say(forget);precondition(bot.friend.notes.isEmpty && bot.friend.kept.count==1,forget)
            _ = say(clear);precondition(bot.friend.kept.isEmpty)
            _ = say(nick);precondition(nick.hasSuffix(prefs.string(forKey:"nickname")!))
        }
        precondition(Language.command("forgetting things")=="forgetting things" && Language.command("call meeting")=="call meeting")
        print("PASS translations complete, no Chinese left in English or Korean speech, commands in five languages")
    }
    func testWorld(_ other:Controller){
        defer {for k in ["noAmbience","snackDay"] {prefs.removeObject(forKey:k)}}
        // Weather props need fresh data; the lamp only needs the clock.
        precondition(Ambience.pick(degrees:9,wet:true,fresh:true,hour:12)==Ambience(umbrella:true,scarf:true))
        precondition(Ambience.pick(degrees:9,wet:true,fresh:false,hour:12)==Ambience())
        precondition(Ambience.pick(degrees:nil,wet:false,fresh:true,hour:23)==Ambience(lamp:true))
        precondition(Ambience.pick(degrees:26,wet:false,fresh:true,hour:19)==Ambience())
        let life=primary.life
        life.degrees=5;life.wet=true;life.weather="";life.weatherAt=Date()
        precondition(!ambience().umbrella && !ambience().scarf)
        life.weather="x";precondition(ambience().umbrella && ambience().scarf)
        life.weatherAt=Date().addingTimeInterval(-6000);precondition(!ambience().umbrella && !ambience().scarf)
        life.weatherAt=Date();prefs.set(true,forKey:"noAmbience");precondition(ambience()==Ambience())
        prefs.set(false,forKey:"noAmbience")
        let t=uptime(),all=Ambience(umbrella:true,scarf:true,lamp:true)
        mode = .stay;tasks.active=[:];tasks.pending=[];play.action=nil;bot.grab=nil;motion.reset()
        for f in Friend.allCases {
            changeFriend(f)
            bot.cold=false
            surroundings(all,t)
            precondition(!play.umbrella.isHidden && !play.lamp.isHidden && !bot.bodywear.childNodes.isEmpty && f.clothes.isEmpty)
            bot.head.position.y=0.93;bot.head.eulerAngles=V(-0.14,0.1,0);bot.base.eulerAngles=V(0,-0.2,0);bot.animateFriend(t,false,false)
            for eye in bot.eyes {eye.scale.y=1}
            bot.headwear.isHidden=false;bot.bodywear.isHidden=false
            let data=NSBitmapImageRep(data:bot.snapshot().tiffRepresentation!)!
            try! data.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"sky-\(f.rawValue).png"))
        }
        tasks.receive("Codex",".start",t,id:"rain");surroundings(all,t)
        precondition(play.umbrella.isHidden && play.lamp.isHidden)
        tasks.active=[:];surroundings(Ambience(),t)
        precondition(play.umbrella.isHidden && play.lamp.isHidden && bot.bodywear.childNodes.isEmpty)
        life.weather="";life.wet=false;life.degrees=nil
        // Care drifts gently, survives a restart, and a month away changes little.
        let start=Date(timeIntervalSince1970:0)
        var c=Care();c.at=start
        for m in 1...600 {c.advance(start.addingTimeInterval(Double(m)*60))}
        precondition(abs(c.full-32.5)<0.1 && c.clean>55)
        var away=Care();away.at=start;away.advance(start.addingTimeInterval(30*86400))
        precondition(away.full>55 && away.clean>65)
        away.advance(start);precondition(away.full>55 && away.at==start)
        changeFriend(.panda)
        Care(full:30,clean:30).save(.panda)
        precondition(snackLine() != nil && snackLine()==nil)
        prefs.removeObject(forKey:"snackDay")
        until=0;showingAlert=false;deadline=nil;motion.touch=0
        precondition(freeToPlay)
        let untouched=Care.of(.dino).full
        performPlay(.feed);performPlay(.bath)
        precondition(abs(Care.of(.panda).full-60)<0.1 && Care.of(.panda).clean>99.9 && Care.of(.dino).full==untouched && snackLine()==nil)
        for _ in 0..<5 {performPlay(.feed)}
        precondition(Care.of(.panda).full>99.9 && wellbeing.contains("100"))
        // Friendship follows the pair, not the role, and leaves affinity with the user alone.
        changeFriend(.robot);other.changeFriend(.cat)
        for f in Friend.allCases {Emotion.store[f]=Emotion()}
        other.showingAlert=false;other.deadline=nil;other.motion.touch=0;other.tasks.pending=[];other.tasks.active=[:]
        prefs.removeObject(forKey:Friendship.key(.robot,.cat))
        let a=affinity,b=other.affinity
        func visit(_ game:Duo){
            until=0;other.until=0;mode = .roam;other.mode = .roam
            playTogether(game)
            place(target);other.place(other.target)
            meeting(t);meeting(runtime.metAt+game.duration+0.1)
            precondition(runtime.meetSide==0)
        }
        visit(.gift);visit(.wrestle);visit(.five)
        precondition(Friendship.points(.robot,.cat)==9 && affinity==a && other.affinity==b,"\(Friendship.points(.robot,.cat)) \(affinity) \(a) \(other.affinity) \(b)")
        changeFriend(.cat);other.changeFriend(.robot)
        precondition(Friendship.points(bot.friend,other.bot.friend)==9 && Friendship.points(.robot,.dino)==0)
        // The lonely one is comforted by the other, and speaks second.
        Emotion.store[.cat]=Emotion(company:16)
        until=0;other.until=0;mode = .roam;other.mode = .roam
        prefs.set(0,forKey:"dialogIndex");play.requested=nil;play.action=nil;other.play.action=nil;runtime.nextMeeting=0
        meeting(t)
        precondition(play.game == .comfort && runtime.partnerAsks)
        precondition(runtime.conversation==[Friend.robot.banter(.comfort,false),Friend.cat.banter(.comfort,true)])
        let before=Emotion.of(.cat).company
        place(target);other.place(other.target);meeting(t);meeting(runtime.metAt+Duo.comfort.duration+0.1)
        precondition(Emotion.of(.cat).company>before+26.9 && !needsComfort)
        precondition([0,19,20,50,80,100].map(Friendship.stage)==["剛認識","剛認識","朋友","好友","摯友","摯友"])
        prefs.set(99,forKey:Friendship.key(.cat,.robot));visit(.gift)
        precondition(Friendship.points(.robot,.cat)==100)
        prefs.set(0,forKey:"dialogIndex")
        for p in pets {p.cheer=0;p.heartUntil=0;p.runtime.delighted=0;p.play.action=nil}
        print("PASS weather props, stale data, care drift, feeding, bathing, friendship by pair and comforting")
    }
    func testWhimsy(_ other:Controller){
        let keys=["noWhimsy","postcards","lastSeen","daily.crash","daily.dig","daily.guest","daily.postcard"]+Friend.allCases.flatMap{["finds."+$0.name,"dreams."+$0.name]}
        func wipe(){for k in keys {prefs.removeObject(forKey:k)}}
        func shoot(_ view:NSView,_ name:String,_ size:NSSize=NSSize(width:856,height:594)){
            let image:NSBitmapImageRep
            if let b=view as? Bot {image=NSBitmapImageRep(data:b.snapshot().tiffRepresentation!)!}
            else {
                view.frame=NSRect(origin:.zero,size:size)
                view.layoutSubtreeIfNeeded();view.displayIfNeeded()
                image=view.bitmapImageRepForCachingDisplay(in:view.bounds)!;view.cacheDisplay(in:view.bounds,to:image)
            }
            try! image.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:name+".png"))
        }
        func calm(){
            for p in pets {p.mode = .stay;p.tasks.active=[:];p.tasks.pending=[];p.play.action=nil;p.runtime.socialLine=nil;p.until=0;p.showingAlert=false;p.deadline=nil;p.motion.reset();p.bot.grab=nil}
            runtime.meetSide=0;other.runtime.meetSide=0
        }
        wipe();defer {wipe();runtime.guest?.leave();runtime.guest=nil;runtime.postcard=nil;runtime.holding=false;play.popped=0;calm();changeFriend(.robot);other.changeFriend(.cat)}
        calm()
        // Limits hold whatever the dice say, and a new day starts from zero.
        precondition(Whimsy.pick(0.01,pranks:0,digs:3) == .crash && Whimsy.pick(0.01,pranks:1,digs:0)==nil)
        precondition(Whimsy.pick(0.05,pranks:1,digs:2) == .dig && Whimsy.pick(0.05,pranks:0,digs:3)==nil && Whimsy.pick(0.5,pranks:0,digs:0)==nil)
        Whimsy.add("dig","a");Whimsy.add("dig","a");precondition(Whimsy.count("dig","a")==2 && Whimsy.count("dig","b")==0)
        Whimsy.add("dig","b");precondition(Whimsy.count("dig","b")==1)
        for h in [Hobby.caps,.relics,.shells] {precondition(NSImage(systemSymbolName:h.symbol,accessibilityDescription:nil) != nil)}
        for p in Postcard.places {precondition(NSImage(systemSymbolName:p.symbol,accessibilityDescription:nil) != nil,p.symbol)}
        // The pretend crash holds perfectly still, then peeks, and leaves no spinner behind.
        func stand(_ t:Double){
            bot.head.position.y=0.93;bot.head.eulerAngles=V(-0.14,0,0);bot.base.eulerAngles=V();bot.base.position.y=0
            bot.animateFriend(t,false,false);for eye in bot.eyes {eye.scale.y=1}
        }
        for f in [Friend.robot,.cat] {
            changeFriend(f);calm()
            performPlay(.crash)
            stand(1);animatePlay(play.began+1);let still=bot.head.position.y
            if f == .cat {shoot(bot,"whim-crash-0")}
            stand(2.2);animatePlay(play.began+2.2);precondition(bot.head.position.y==still && !play.ballOfWait.isHidden)
            stand(3);animatePlay(play.began+3.5);precondition(play.ballOfWait.isHidden && bot.eyes[0].scale.y<bot.eyes[1].scale.y)
            if f == .cat {shoot(bot,"whim-crash-1")}
        }
        planPlay(play.began+5.1);precondition(play.action==nil && runtime.socialLine==Friend.cat.prank && Friend.cat.finds.isEmpty)
        // Work interrupts at once and an unfinished dig finds nothing.
        performPlay(.dig);animatePlay(play.began+1);precondition(!play.mound.isHidden)
        tasks.receive("Codex",".start",uptime(),id:"dig");planPlay(uptime());animatePlay(uptime())
        precondition(play.action==nil && play.mound.isHidden && play.flower.isHidden && Friend.cat.finds.isEmpty)
        for f in Friend.allCases {
            changeFriend(f);calm()
            prefs.set([0,1,2,3,0,1],forKey:"finds."+f.name)
            performPlay(.dig);stand(5.5);animatePlay(play.began+5.5)
            precondition(play.flower.childNodes.count==7 && !play.flower.isHidden)
            shoot(bot,"whim-dig-\(f.rawValue)")
            planPlay(play.began+8.1);precondition(f.finds.count==7 && f.finds.last==play.found && f.dreams==[.find])
        }
        prefs.set(Array(repeating:1,count:Friend.mostFinds),forKey:"finds.芽芽")
        calm();performPlay(.dig);planPlay(play.began+8.1)
        precondition(Friend.dino.finds.count==Friend.mostFinds && runtime.socialLine=="收藏滿了，看一看再埋回去。")
        // Dreams come from what happened, only while asleep, and pop when clicked.
        changeFriend(.rabbit);calm()
        for d in Dream.allCases {Friend.rabbit.remember(d)}
        precondition(Friend.rabbit.dreams==[.ball,.find,.flag,.gift,.bath])
        Friend.rabbit.remember(.bath);precondition(Friend.rabbit.dreams.first == .bath && Friend.rabbit.dreams.count==5)
        let t=uptime()
        stand(t);animatePlay(t);precondition(play.dream.isHidden)
        mode = .sleep;animatePlay(t);precondition(!play.dream.isHidden)
        for (i,d) in Dream.allCases.enumerated(){
            prefs.set([d.rawValue],forKey:"dreams.棉花");play.dreaming="";stand(t);animatePlay(Double(i)*14)
            play.popped=0;if d != .ball {precondition(play.dreaming.hasPrefix(d.rawValue))}
            shoot(bot,"whim-dream-\(i)")
        }
        let at=bot.projectPoint(play.dream.position)
        precondition(!popDream(CGPoint(x:1,y:1)) && popDream(CGPoint(x:at.x,y:at.y)) && play.dream.isHidden)
        animatePlay(uptime()+1);precondition(play.dream.isHidden);animatePlay(uptime()+21);precondition(!play.dream.isHidden)
        prefs.set(true,forKey:"noWhimsy");animatePlay(uptime()+21);precondition(play.dream.isHidden);prefs.removeObject(forKey:"noWhimsy")
        // A postcard needs four hours away, comes once a day, and never on first launch or a clock set back.
        calm();let now=Date()
        whimsy(0,idle:5,now:now);precondition(runtime.postcard==nil && Postcard.album.isEmpty)
        whimsy(0,idle:5,now:now.addingTimeInterval(3.9*3600));precondition(runtime.postcard==nil)
        whimsy(0,idle:9000,now:now.addingTimeInterval(9*3600));precondition(runtime.postcard==nil)
        whimsy(0,idle:5,now:now.addingTimeInterval(9*3600));precondition(runtime.postcard != nil && Postcard.album.count==1)
        whimsy(0,idle:5,now:now.addingTimeInterval(20*3600));precondition(Postcard.album.count==1)
        whimsy(0,idle:5,now:now.addingTimeInterval(-86400));precondition(Postcard.album.count==1)
        for i in 1...5 {_ = Postcard.send(Friend(rawValue:i)!,now.addingTimeInterval(Double(i)))}
        precondition(Set(Postcard.album.map{$0.place}).count==Postcard.places.count)
        nextHum=uptime()+900;until=0;murmur(uptime())
        precondition(runtime.postcard==nil && runtime.holding && onTap != nil && words.stringValue.contains("明信片"))
        stand(1);animatePlay(uptime());precondition(!play.card.isHidden);shoot(bot,"whim-card")
        until=0;murmur(uptime());stand(1);animatePlay(uptime());precondition(play.card.isHidden && onTap==nil)
        // Visitors are never someone already here, talk once each way, and leave for work.
        calm();whimsy(0,idle:5);precondition(runtime.guest==nil)
        runtime.nextGuest=0;whimsy(1,idle:900);precondition(runtime.guest==nil)
        whimsy(1,idle:5);precondition(runtime.guest != nil && Whimsy.count("guest",life.day)==1 && !canHost)
        precondition(!pets.contains{$0.bot.friend==runtime.guest!.friend} && area.contains(runtime.guest!.panel.frame))
        runtime.guest!.leave();runtime.guest=nil
        for f in [Friend.penguin,.shiba,.panda,.dino,.robot] {
            let guest=Guest(f,self,100)
            _ = guest.tick(105);shoot(guest.bot,"whim-guest-\(f.rawValue)")
            precondition(guest.note.isVisible && !guest.play.cup.isHidden && !guest.note.frame.intersects(pet.frame))
            _ = guest.tick(106);precondition(runtime.socialLine==bot.friend.thanks && !guest.note.isVisible)
            precondition(!guest.tick(114.1));guest.leave()
        }
        invite();precondition(runtime.guest != nil)
        tasks.receive("Codex",".start",uptime(),id:"busy");hostGuest(uptime());precondition(runtime.guest==nil)
        calm()
        prefs.set([0,1,2,3,0,1,2,3,1,1],forKey:"finds."+bot.friend.name)
        for (i,lang) in [0,1,2].enumerated() {
            language(lang)
            let board=Board(c:self),cards=Array(Postcard.album.prefix(6))
            shoot(NSHostingView(rootView:VStack(alignment:.leading,spacing:12){
                ForEach(0..<2,id:\.self){r in HStack(spacing:12){ForEach(cards[r*3..<r*3+3],id:\.date){board.postcard($0)}}}
                board.surprises
            }.frame(width:654).padding(12).background(Color(white:0.95))),"whim-cards-\(i)",NSSize(width:680,height:500))
            shoot(NSHostingView(rootView:Board(c:self,page:7)),"whim-cottage-\(i)")
            shoot(NSHostingView(rootView:Board(c:self,page:1)),"whim-friends-\(i)")
        }
        language(0)
        print("PASS dreams, pretend crash, digging, postcards and visits, with limits and interruptions")
    }
    func testAkane(_ other:Controller){
        precondition(preview)
        for s in Stance.allCases {for n in [s.rest,s.talk,s.blink] {precondition(Stance.image(n) != nil,"missing akane-"+n)}}
        precondition(Stance.image("wave-2") != nil && Stance.image("crossed-peek") != nil)
        for r in Remark.all {precondition(Language.table[r.text] != nil,r.text)}
        // The gesture tag is read, unknown ones are ignored and never spoken.
        precondition(Remark.read("[shy] 才沒有").stance == .shy && Remark.read("[shy] 才沒有").text=="才沒有")
        precondition(Remark.read("[dance] 好").stance == .stand && Remark.read("[dance] 好").text=="好" && Remark.read("好").text=="好")
        let a=akane
        for p in pets {p.tasks.active=[:];p.tasks.pending=[];p.until=0;p.showingAlert=false}
        runtime.muted=false;until=0;deadline=nil;calendarOn=false
        a.show(true)
        let t=uptime()
        a.nextTalk=t-1;a.nextAct=t+99
        a.tick(t);precondition(a.bubble.isVisible && !a.words.stringValue.isEmpty && a.until>t+3)
        // The pet no longer chats on its own, but still reports.
        nextHum=t-1;until=0;murmurs=true;murmur(t);precondition(!bubble.isVisible)
        let job=tasks.receive("Codex",".start",t,id:"akane");_ = tasks.receive("Codex","",t+1,id:"akane")
        _ = job;murmur(t+2);precondition(bubble.isVisible)
        // She waits for that report, and for any pending permission.
        a.until=0;a.nextTalk=t;a.tick(t+3);precondition(!a.bubble.isVisible)
        tasks.active=[:];tasks.pending=[];showingAlert=false;until=0;bubble.orderOut(nil)
        tasks.receive("Codex",".ask",t+4,id:"ask");a.tick(t+5);precondition(!a.bubble.isVisible)
        tasks.active=[:];tasks.pending=[]
        a.worked("開始",t);precondition(a.reaction==nil)
        a.worked("錯誤",t);a.nextTalk=t+999
        a.tick(t+5);precondition(!a.bubble.isVisible)
        a.tick(t+10);precondition(a.bubble.isVisible && Remark.error.contains{L($0.text)==a.words.stringValue})
        // Do not disturb silences her at once.
        runtime.muted=true;a.tick(t+10.5);precondition(!a.bubble.isVisible);runtime.muted=false
        // Forecast and calendar are answered on this Mac; everything else goes to Claude with her recent words.
        var asked=[(String,String)]()
        Claude.stub={asked.append(($0,$1));return "[tea] 你自己覺得呢？"}
        prefs.set(true,forKey:"claude");prefs.set(0,forKey:"claudeUsed");Claude.retryAt=0
        a.pool=[];life.weather="臺北 12°C";life.weatherAt=Date();life.degrees=12;life.wet=false
        a.ask("今天天氣如何？");precondition(asked.isEmpty && a.words.stringValue.contains("12°C") && a.words.stringValue.contains("外套"))
        a.ask("我的行程呢");precondition(asked.isEmpty)
        a.ask("我該學琴嗎");precondition(asked.count==1 && a.stance == .tea && a.words.stringValue=="你自己覺得呢？" && !a.thinking)
        a.ask("為什麼");precondition(asked[1].1.contains("我該學琴嗎") && asked[1].1.contains("你自己覺得呢") && !asked[1].1.contains("12°C"))
        Claude.stub=nil;prefs.set(false,forKey:"claude")
        a.ask("哈囉");precondition(Remark.replies.contains{L($0.text)==a.words.stringValue})
        a.pokes=[];for i in 0..<4 {a.touched(0.5,t+20+Double(i)*0.2)};precondition(Remark.pokes.contains{L($0.text)==a.words.stringValue})
        a.touched(0.9,t+40);precondition(Remark.pats.contains{L($0.text)==a.words.stringValue})
        // In Japanese she reads our own lines from the table and Claude's from the half after the bar; the bubble stays Chinese.
        prefs.set(true,forKey:"akaneJapanese");prefs.set(true,forKey:"akaneVoice")
        for r in Remark.all {precondition(Akane.aloud(L(r.text),nil)==(Language.table[r.text]![2],2))}
        let two=Remark.read(Language.output("[shy] 会议很长｜[shy] 会議、長かったわね。"))
        precondition(two.stance == .shy && two.text=="會議很長" && two.spoken=="会議、長かったわね。" && Remark.read("好｜好").spoken==nil)
        precondition(Akane.aloud("沒有翻譯的句子",nil)==("沒有翻譯的句子",Language.index) && Akane.both.contains("日文"))
        precondition(Language.kana(Language.inJapanese{a.weather()}) && Language.index==0 && a.weather().contains("外套"))
        // Meeting reminders and the morning brief are put together from pieces; every one of them must be Japanese when read.
        life.weather="臺北 12°C，近 3 小時降雨機率最高 70%";life.weatherSaid="臺北 12°C、3時間以内の降水確率は最大70%"
        let job10=tasks.receive("Codex",".start",uptime(),id:"meet");_ = job10
        for build in [{(self.reminder("Weekly Sync",600) ?? "")+self.meetingAdvice(self.jobs)},{Controller.brief(weather:self.life.freshWeather,agenda:["9:00  Weekly Sync"],todos:nil,compact:true)},{self.life.summary}] {
            let shown=Language.both(build),(read,language)=Akane.aloud(shown,nil)
            precondition(language==2 && Language.index==0 && Language.kana(read) && !Language.kana(shown),read)
            precondition(!["還","項","無","鐘","機","則"].contains(where:read.contains),read)
        }
        tasks.active=[:];tasks.pending=[];life.weather="臺北 12°C";life.weatherSaid=""
        prefs.set(false,forKey:"akaneJapanese");precondition(Akane.aloud("好","はい")==("好",0) && Akane.both.isEmpty)
        Language.heard=[:];_ = Language.both{self.life.summary};precondition(Language.heard.isEmpty)
        prefs.set(false,forKey:"akaneVoice")
        // Clicks land on her, not on the empty part of the picture.
        a.take(.stand,t);let f=a.panel.frame
        precondition(a.solid(CGPoint(x:f.midX,y:f.midY)) && !a.solid(CGPoint(x:f.minX+3,y:f.maxY-3)))
        a.say("坐",.tea,t);let low=a.bubble.frame.minY;a.say("站",.stand,t);precondition(low<a.bubble.frame.minY-20)
        for (i,s) in Stance.allCases.enumerated() {
            a.take(s,t);a.draw(t+1,CGPoint(x:f.midX,y:f.midY))
            let moved=a.bent(t+0.1).map{$0}
            precondition(moved.allSatisfy{$0.x.isFinite && $0.y.isFinite} && zip(moved,Akane.still).allSatisfy{abs($0.x-$1.x)<0.06 && abs($0.y-$1.y)<0.04})
            if let cg=a.view.texture(from:a.scene)?.cgImage() {
                try! NSBitmapImageRep(cgImage:cg).representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:String(format:"akane-%02d.png",i)))
            }
        }
        // Walking: steps change, she faces the way she goes, arrives, and talking or dragging stops her.
        for i in 1...Akane.steps {precondition(Stance.image("walk-\(i)") != nil,"missing akane-walk-\(i)")}
        precondition(Remark.read("[walk] 走").stance == .stand)
        a.move(CGPoint(x:area.midX,y:area.minY));let from=a.panel.frame.minX;var steps=Set<String>(),clock=t+50
        a.stroll(clock,to:from-400);precondition(a.stance == .walk && a.goal != nil)
        for _ in 0..<30 {clock+=0.04;a.draw(clock,.zero);steps.insert(a.shown)}
        precondition(a.panel.frame.minX<from && a.body.xScale==1 && steps.count==Akane.steps)
        for _ in 0..<400 where a.goal != nil {clock+=0.04;a.draw(clock,.zero)}
        precondition(a.goal==nil && a.stance == .stand && abs(a.panel.frame.minX-(from-400))<2)
        a.stroll(clock,to:from);a.draw(clock+0.04,.zero);precondition(a.body.xScale == -1)
        a.say("停",.crossed,clock+1);a.draw(clock+1.1,.zero);precondition(a.goal==nil && a.body.xScale==1)
        a.stroll(clock+2,to:from+100000);precondition(a.goal!<=area.maxX);a.halt();precondition(a.goal==nil)
        // Every gesture has a painting in every outfit, and changing clothes keeps the choice.
        for n in Stance.outfits.indices {
            a.wear(n)
            for s in Stance.allCases {
                a.take(s,clock);a.draw(clock+0.05,.zero);precondition(a.stance==s && !a.shown.isEmpty)
                for f in [s.rest,s.talk,s.blink] {precondition(Stance.image(f) != nil,"missing \(n) "+f)}
            }
            for i in 1...Akane.steps {precondition(Stance.image("walk-\(i)") != nil)}
            precondition(Stance.image("crossed-peek") != nil && Stance.image("wave-2") != nil && Stance.outfit==n)
        }
        a.wear(0)
        // Visits: she walks over, both speak in turn, the pet reacts, and work ends it at once.
        for k in Visit.allCases {for l in k.scripts {precondition(l.count==3 && l.allSatisfy{Language.table[$0] != nil},l[0])}}
        for (i,k) in Visit.allCases.enumerated() {
            for p in pets {p.mode = .stay;p.until=0;p.showingAlert=false;p.runtime.socialLine=nil;p.play.action=nil;p.place(CGPoint(x:area.minX+(p.secondary ? 900:i%2==0 ? 300:900),y:area.minY))}
            a.move(CGPoint(x:area.minX+(i%2==0 ? 700:300),y:area.minY));other.runtime.manuallyHidden=true;other.pet.orderOut(nil)
            clock+=100;precondition(a.visit(clock,k) && a.stance == .walk)
            for _ in 0..<200 where a.goal != nil {clock+=0.04;a.draw(clock,.zero);a.tick(clock)}
            a.tick(clock);precondition(a.outing?.met != nil && a.stance==k.stance && a.bubble.isVisible)
            precondition(abs(a.panel.frame.midX-pet.frame.midX)<a.panel.frame.width*0.6)
            a.draw(clock,.zero);if k.stance.sided {precondition((a.body.xScale<0)==(a.panel.frame.midX<pet.frame.midX))}
            a.tick(clock+3.6);precondition(a.outing!.script[1]==runtime.socialLine && (k != .treat || play.action == .feed))
            a.tick(clock+7.4);precondition(a.stance==k.after)
            if k == .quarrel {
                tasks.receive("Codex",".start",clock+8,id:"visit");a.tick(clock+8);precondition(a.outing==nil)
                tasks.active=[:];tasks.pending=[];precondition(a.free(self));runtime.muted=true;precondition(!a.visit(clock+9));runtime.muted=false
            }else {a.tick(clock+11.2);precondition(a.outing==nil && !a.stance.sided)}
            play.action=nil;heartUntil=0;cheer=0;runtime.socialLine=nil;clock+=12
        }
        other.runtime.manuallyHidden=false;other.pet.orderFrontRegardless()
        prefs.set(true,forKey:"akaneVoice")
        for i in [0,1,4] {
            language(i)
            let v=NSHostingView(rootView:Board(c:self,page:9));v.frame=NSRect(x:0,y:0,width:856,height:594)
            v.layoutSubtreeIfNeeded();v.displayIfNeeded()
            let image=v.bitmapImageRepForCachingDisplay(in:v.bounds)!;v.cacheDisplay(in:v.bounds,to:image)
            try! image.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"AkanePage\(i).png"))
        }
        language(0);prefs.set(false,forKey:"akaneVoice")
        a.show(false);precondition(!Akane.on && !a.panel.isVisible)
        life.weather="";life.degrees=nil;tasks.active=[:];tasks.pending=[];until=0;showingAlert=false
        print("PASS Akane's pictures, turn-taking with the pets, private forecast and calendar, chat, touch and quiet")
    }
    func testMemory(_ other:Controller){
        let keys=["noMemory","localNotes","claudeNotes","claude","claudeUsed","claudeDay"]
        defer {Claude.stub=nil;Claude.retryAt=0;for k in keys {prefs.removeObject(forKey:k)};for f in Friend.allCases {_ = f.memory("清除記憶")}}
        let a=Friend.robot,b=Friend.cat
        // Kept memories outlive the rolling twelve, and survive a fresh read of the stored domain.
        _ = a.memory("長期記住 我喜歡黑咖啡")
        for i in 1...13 {_ = a.memory("記住 事情\(i)")}
        precondition(a.kept==["我喜歡黑咖啡"] && a.notes.count==12 && a.notes.first=="事情2")
        prefs.synchronize()
        precondition(UserDefaults(suiteName:"local.desktop.m01.preview")!.stringArray(forKey:a.keepKey)==["我喜歡黑咖啡"])
        precondition(b.kept.isEmpty && b.notes.isEmpty && a.memory("我的記憶")!.hasPrefix("★ 我喜歡黑咖啡"))
        // Promote, edit, reject duplicates and forget one at a time.
        precondition(a.keep("事情5") && a.kept.count==2 && !a.notes.contains("事情5"))
        a.note("事情5");precondition(!a.notes.contains("事情5"))
        precondition(!a.revise("事情5","事情6") && a.revise("事情5","週五要運動") && a.kept.last=="週五要運動")
        precondition(a.memory("忘記 事情")!.contains("事情7") && a.notes.count==11)
        _ = a.memory("忘記 運動");precondition(a.kept==["我喜歡黑咖啡"])
        precondition(a.memory("忘記 不存在")!.contains("沒有找到") && a.memory("忘記密碼怎麼辦")==nil)
        precondition(Friend.tidy(" 一\n二 ")=="一 二" && Friend.tidy(" \n")==nil && Friend.tidy(String(repeating:"長",count:151))==nil)
        for i in 1..<Friend.keepLimit {precondition(b.keep("留\(i)"))}
        precondition(b.keep("最後") && !b.keep("太多") && b.kept.count==Friend.keepLimit && b.keep("留1"))
        // Prompts: consent per engine, master switch, no mixing between pets, nothing after deletion.
        precondition(a.recall("claudeNotes").isEmpty && a.related("咖啡",3).isEmpty)
        for k in ["claude","claudeNotes","localNotes"] {prefs.set(true,forKey:k)}
        precondition(a.related("我喜歡喝什麼",3).first=="我喜歡黑咖啡" && a.related("",1)==["事情13"])
        var sent=""
        Claude.stub={sent=$0+$1;return "好"}
        changeFriend(.robot)
        func ask()->String {sent="";input.stringValue="喝什麼好";send();precondition(!sent.isEmpty);return sent}
        precondition(ask().contains("黑咖啡") && !sent.contains("留1"))
        prefs.set(true,forKey:"noMemory")
        precondition(!ask().contains("黑咖啡") && ["localNotes","claudeNotes"].allSatisfy{a.recall($0).isEmpty} && a.kept.count==1)
        prefs.set(false,forKey:"noMemory")
        aiLine="黑咖啡";aiRequest=UUID()
        input.stringValue="忘記 我喜歡黑咖啡";send()
        precondition(aiLine==nil && aiRequest==nil && !ask().contains("黑咖啡"))
        changeFriend(.cat)
        precondition(ask().contains("留1") && !sent.contains("事情"))
        print("PASS memory keep, edit, forget, limits, pet separation, consent and master switch")
    }
    func testClaude(_ other:Controller){
        defer {Claude.stub=nil;Claude.retryAt=0;for k in ["claude","claudeUsed","claudeDay","claudeNotes"] {prefs.removeObject(forKey:k)}}
        let good="早安呀？\n早安喵。\n睡得好嗎？\n普通啦。",want=["早安呀？","早安喵。","睡得好嗎？","普通啦。"]
        precondition(Claude.script(good)==want)
        precondition(Claude.script("```\n企鵝：早安呀？\n橘貓：早安喵。\n\n企鵝：「睡得好嗎？」\n橘貓：普通啦。\n```")==want)
        precondition(Claude.script("1. 早安呀？\n2. 早安喵。\n3. 睡得好嗎？\n4. 普通啦。")==want)
        precondition(Claude.script("你看：星星\n早安喵。\n睡得好嗎？\n普通啦。").first=="你看：星星")
        for bad in ["","一句","早安\n早安\n早安\n早安",good+"\n多一句",good.replacingOccurrences(of:"普通啦。",with:"進度剩百分之二十")] {precondition(Claude.script(bad).isEmpty)}
        precondition(Claude.read(#"{"is_error":false,"result":" 喵 "}"#)==("喵",""))
        precondition(Claude.read("warning\n"+#"{"is_error":false,"result":"喵"}"#).0=="喵")
        precondition(Claude.read(#"{"is_error":true,"result":"Failed to authenticate"}"#).1.contains("auth login"))
        precondition(Claude.read("").0.isEmpty && !Claude.read("").1.isEmpty)
        // Off by default: nothing may reach Claude.
        var sent=[(String,String)](),reply=good
        Claude.stub={sent.append(($0,$1));return reply}
        tasks.active=[:];tasks.pending=[];murmurs=true
        changeFriend(.robot);other.changeFriend(.cat)
        for f in Friend.allCases {Emotion.store[f]=Emotion()}
        let t=uptime()
        func chat(){
            until=0;other.until=0;mode = .roam;other.mode = .roam
            prefs.set(0,forKey:"talks")
            playTogether(.chat)
        }
        chat()
        precondition(claudeLine(true)==nil && sent.isEmpty && runtime.conversation==Friend.cat.nature.scripts[0])
        prefs.set(true,forKey:"claude")
        _ = Friend.robot.memory("記住 PRIVATE-NOTE")
        tasks.receive("Codex",".start",t,id:"PRIVATE-JOB");Tasks.projects["Codex-PRIVATE-JOB"]="PRIVATE-PROJECT"
        precondition(claudeLine(true)==nil && runtime.pool.count==4)
        precondition(want.contains(claudeLine(true)!) && sent.count==1)
        tasks.active=[:];Tasks.projects=[:]
        // A new situation discards the batch instead of saying something out of place.
        precondition(claudeLine(true)==nil && sent.count==2)
        var spoken=0
        for _ in 0..<6 {if claudeLine(false) != nil {spoken+=1}}
        precondition(spoken==3)
        chat()
        precondition(runtime.conversation==want && !runtime.waiting)
        place(target);other.place(other.target);meeting(t)
        precondition(runtime.dialogStep==1)
        // A late answer must not replace lines already being spoken.
        runtime.waiting=true
        useDialogue(["晚","到","的","話"],runtime.lastMeeting)
        precondition(runtime.conversation==want)
        // Not answered yet: wait briefly, then use the script.
        chat();runtime.conversation=Friend.cat.nature.scripts[0];runtime.waiting=true;runtime.metAt=0;runtime.dialogStep=0
        place(target);other.place(other.target)
        let asked=runtime.lastMeeting
        meeting(asked+3);precondition(runtime.metAt==0)
        meeting(asked+7.1);precondition(runtime.metAt>0 && runtime.conversation==Friend.cat.nature.scripts[0])
        precondition(sent.allSatisfy{!($0.0+$0.1).contains("PRIVATE")})
        // Questions carry notes only when allowed, and never through the process arguments.
        reply="喵"
        input.stringValue="今天吃什麼";send()
        precondition(answer.string=="喵" && !busy && sent.last!.1=="今天吃什麼")
        prefs.set(true,forKey:"claudeNotes")
        input.stringValue="今天吃什麼";send()
        precondition(sent.last!.1.contains("PRIVATE-NOTE") && !sent.last!.0.contains("PRIVATE"))
        _ = Friend.robot.memory("清除記憶")
        // Failure backs off and plays the script; the daily limit stops calls.
        reply="";runtime.pool=[]
        _ = claudeLine(true)
        precondition(!Claude.ready && !runtime.refilling && Claude.status.contains("稍後"))
        let before=sent.count
        chat()
        precondition(sent.count==before && runtime.conversation==Friend.cat.nature.scripts[0])
        reply=good;Claude.retryAt=0
        prefs.set(Claude.limit,forKey:"claudeUsed")
        chat();input.stringValue="還在嗎";send()
        precondition(sent.count==before && !busy && Claude.status.contains("上限"))
        prefs.set(0.0,forKey:"claudeDay")
        precondition(Claude.used==0 && Claude.ready)
        endMeeting(t)
        print("PASS Claude opt-in, privacy, name stripping, batches, late replies, back-off and daily limit")
    }
    // Real calls through the signed-in CLI. Costs a little account usage, so it only runs on request.
    func testClaudeLive(){
        Claude.live=true
        prefs.set(true,forKey:"claude")
        let start=uptime(),group=DispatchGroup()
        var valid=0,batch=0,times=[Double]()
        let couples:[(Friend,Friend)]=[(.robot,.cat),(.rabbit,.shiba),(.penguin,.panda),(.dino,.rabbit),(.shiba,.penguin),(.cat,.dino)]
        for (a,b) in couples {
            group.enter()
            Claude.dialogue(a,b){lines in
                times.append(uptime()-start)
                if lines.isEmpty {print("rejected",a.name,b.name,Claude.problem)}
                else {valid+=1;print(a.name,"&",b.name,"|",lines.joined(separator:" / "))}
                group.leave()
            }
        }
        group.notify(queue:.main){
            self.runtime.pool=[];self.runtime.refilling=false
            _ = self.claudeLine(true)
            DispatchQueue.main.asyncAfter(deadline:.now()+8){
                batch=self.runtime.pool.count
                prefs.set(true,forKey:"claudeNotes")
                _ = self.bot.friend.memory("長期記住 我最喜歡喝黑咖啡")
                self.input.stringValue="我最喜歡喝什麼？";self.send()
                print("murmurs",batch,self.runtime.pool.joined(separator:" / "))
                print("valid",valid,"of",couples.count,"slowest",String(format:"%.1fs",times.max() ?? 0))
                precondition(valid*3>=couples.count*2 && batch>=4)
                DispatchQueue.main.asyncAfter(deadline:.now()+8){
                    print("answer",self.answer.string)
                    precondition(!self.busy && self.answer.string.contains("咖啡"))
                    print("PASS live Claude dialogue, murmurs and recalled memory")
                    NSApp.terminate(nil)
                }
            }
        }
    }
    func testPlay(_ other:Controller){
        for f in Friend.allCases {Emotion.store[f]=Emotion()}
        let t=uptime()
        until=0;showingAlert=false;other.until=0
        mode = .stay;other.mode = .stay
        runtime.delighted=0;cheer=0
        play.engaged=t-180
        precondition(feeling(t) == .bored)
        runtime.delighted=t+2
        precondition(feeling(t) == .happy)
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
                precondition(play.bowl.isHidden == (a != .feed) && play.food.isHidden == (a != .feed) && play.tub.isHidden == (a != .bath))
                if a == .nap {precondition(feeling(t) == .tired)}
                if a == .ball {precondition(feeling(t) == .excited)}
                let data=NSBitmapImageRep(data:bot.snapshot().tiffRepresentation!)!
                try! data.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"pose-\(i)-\(j).png"))
            }
        }
        tasks.receive("Codex",".ask",t,id:"abc")
        planPlay(t);animatePlay(t)
        precondition(play.action==nil && play.chest.isHidden && feeling(t) == .worried)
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
                precondition(game == .gift || c.play.present.isHidden)
                if [.gift,.comfort,.wrestle].contains(game) {
                    let data=NSBitmapImageRep(data:c.bot.snapshot().tiffRepresentation!)!
                    try! data.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"duo-\(Duo.allCases.firstIndex(of:game)!)-\(c.runtime.meetSide<0 ? 0:1).png"))
                }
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
        print("PASS 56 poses, five emotions, seven duo activities and task preemption")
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
        mode = .stay;until=0;showingAlert=false;cheer=0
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
        precondition(mode == .home && !bot.house.isHidden)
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
        mode = .sleep;precondition(frameRate(t)==2)
        mode = .stay;runtime.motion=false;runtime.battery=false;runtime.delighted=0;runtime.meetSide=0
        precondition(frameRate(t)<=10)
        pair(true)
        let b=partner!
        testDesktop()
        for c in pets {
            precondition(c.pet.frame.size == NSSize(width:125,height:125))
            for width:CGFloat in [180,250,125] {
                c.action(c.menu.find(L("調整大小"))!)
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
        testCharacter(b)
        testMemory(b)
        testAkane(b)
        testLanguages()
        testWorld(b)
        testWhimsy(b)
        testGitHub(b)
        testClaude(b)
        testPlay(b)
        b.mode = .roam;mode = .roam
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
        _ = bot.friend.memory("長期記住 我喜歡黑咖啡");_ = bot.friend.memory("記住 週五下午要運動")
        for page in 1...9 {
            if CommandLine.arguments.contains("--languages") {language([0,1,2,3,4,1,2,4,1,4][page])}
            let v=NSHostingView(rootView:Board(c:self,page:page==9 ? 6:page,diary:page==9))
            runtime.dashboard!.win.contentView=v
            v.layoutSubtreeIfNeeded()
            v.displayIfNeeded()
            let bitmap=v.bitmapImageRepForCachingDisplay(in:v.bounds)!
            v.cacheDisplay(in:v.bounds,to:bitmap)
            let file="Page"+String(page)+".png"
            try! bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:FileManager.default.currentDirectoryPath+"/"+file))
        }
        for i in [0,1,2,4] {
            language(i)
            show();panel.displayIfNeeded()
            let desk=panel.contentView!,sheet=desk.bitmapImageRepForCachingDisplay(in:desk.bounds)!
            desk.cacheDisplay(in:desk.bounds,to:sheet)
            try! sheet.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"Assistant\(i).png"))
            panel.orderOut(nil)
            let pals=NSHostingView(rootView:Board(c:self).friends.frame(width:626,height:800).background(.white).preferredColorScheme(.light))
            pals.frame.size=pals.fittingSize
            runtime.dashboard!.win.contentView=pals
            pals.layoutSubtreeIfNeeded();pals.displayIfNeeded()
            let whole=pals.bitmapImageRepForCachingDisplay(in:pals.bounds)!
            pals.cacheDisplay(in:pals.bounds,to:whole)
            try! whole.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"Friends\(i).png"))
            let m=NSHostingView(rootView:Board(c:self,page:8))
            runtime.dashboard!.win.contentView=m
            m.layoutSubtreeIfNeeded();m.displayIfNeeded()
            let shot=m.bitmapImageRepForCachingDisplay(in:m.bounds)!
            m.cacheDisplay(in:m.bounds,to:shot)
            try! shot.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"Memory\(i).png"))
            let v=NSHostingView(rootView:VStack(alignment:.leading,spacing:15){Board(c:self).briefOptions}.padding(18).frame(width:600).background(.white).preferredColorScheme(.light))
            v.frame.size=v.fittingSize
            runtime.dashboard!.win.contentView=v
            v.layoutSubtreeIfNeeded();v.displayIfNeeded()
            let bitmap=v.bitmapImageRepForCachingDisplay(in:v.bounds)!
            v.cacheDisplay(in:v.bounds,to:bitmap)
            try! bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"Options\(i).png"))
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
        let previous=Language.index
        for row in Language.table.values {
            precondition(row.count==5 && row.allSatisfy{!$0.isEmpty && $0.filter{$0=="%"}.count==row[0].filter{$0=="%"}.count})
        }
        for i in Language.names.indices {
            language(i)
            precondition(menu.find(L("桌面互動與提醒"))?.submenu?.item(withTag:2)?.command=="游標追逐")
            precondition(menu.items.count<=16 && partner!.menu.items.count<=12 && menu.find(L("結束 M-01")) != nil && menu.find(L("碎念音效"))?.menu !== menu)
            precondition(menu.find(L("跳上 Dock"))?.command=="跳上 Dock")
            precondition(partner?.menu.find(L("調整大小"))?.command=="調整大小")
            precondition(L("設定")==["設定","Settings","設定","设定","설정"][i])
            precondition(Friend.allCases.flatMap{$0.chatter}.allSatisfy{Language.table[$0] != nil})
        }
        language(previous)
        place(CGPoint(x:area.midX,y:area.midY))
        let t=uptime(),f=pet.frame
        mode = .roam;motion.chase=true;play.action=nil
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
        motion.reset();motion.chase=false;mode = .stay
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
        print("PASS Dock edges and hidden Dock, throw and 5 languages")
    }
}
extension Controller {
    func testGitHubLive(){
        prefs.set(true,forKey:"github")
        GitHub.live=true;GitHub.reset()
        GitHub.tick(uptime())
        DispatchQueue.main.asyncAfter(deadline:.now()+25){
            precondition(GitHub.problem.isEmpty && !GitHub.accounts.isEmpty && GitHub.accounts.values.allSatisfy{!$0.first},GitHub.problem)
            precondition(GitHub.queue.isEmpty,"the first look must stay quiet")
            print("PASS GitHub live:",GitHub.accounts.count,"accounts,",GitHub.pulls.count,"open PRs,",GitHub.pulls.map{$0.check})
            prefs.set(false,forKey:"github");NSApp.terminate(nil)
        }
    }
}
extension Controller {
    func testGitHub(_ other:Controller){
        defer {GitHub.live=false;GitHub.reset();prefs.removeObject(forKey:"github");prefs.removeObject(forKey:"noSmartCare")}
        func pr(_ n:Int,_ check:String,_ oid:String="a",reviews:[(String,String)]=[],state:String="CLEAN",url:String?=nil)->[String:Any] {
            ["id":"P\(n)","number":n,"url":url ?? "https://github.com/me/app/pull/\(n)","repository":["name":"app"],"mergeStateStatus":state,"mergeable":state=="DIRTY" ? "CONFLICTING":"MERGEABLE",
             "comments":["totalCount":2],"latestOpinionatedReviews":["nodes":reviews.map{["id":$0.0,"state":$0.1]}],
             "commits":["nodes":[["commit":["oid":oid,"statusCheckRollup":check.isEmpty ? NSNull():["state":check] as Any]]]]]
        }
        func page(_ mine:[[String:Any]],review:[[String:Any]]=[],merged:[[String:Any]]=[])->[String:Any] {
            ["mine":["nodes":mine],"review":["nodes":review],"merged":["nodes":merged]]
        }
        // The first look and a broken reply say nothing.
        let a=GitHub.Account()
        precondition(a.digest([:],0).isEmpty && a.first)
        precondition(a.digest(page([pr(1,"SUCCESS"),pr(2,"PENDING")],review:[pr(9,"")],merged:[pr(5,"")]),0).isEmpty && a.open.count==2 && a.busy)
        precondition(a.digest(page([pr(1,"SUCCESS"),pr(2,"PENDING")],review:[pr(9,"")]),60).isEmpty)
        // Each result is told once; a rerun with the same result is not news, a new commit is.
        var n=a.digest(page([pr(1,"SUCCESS"),pr(2,"SUCCESS",state:"BLOCKED")],review:[pr(9,"")]),120)
        precondition(n.map{$0.kind}==[.passed] && n[0].text=="app #2 檢查通過了。" && !a.busy)
        precondition(a.digest(page([pr(1,"SUCCESS"),pr(2,"PENDING")],review:[pr(9,"")]),180).isEmpty)
        precondition(a.digest(page([pr(1,"SUCCESS"),pr(2,"SUCCESS")],review:[pr(9,"")]),240).isEmpty)
        n=a.digest(page([pr(1,"FAILURE","b"),pr(2,"SUCCESS","b"),pr(3,"")],review:[pr(9,"")]),300)
        precondition(n.map{$0.kind}==[.failed,.passed] && n[1].text=="app #2 檢查通過了，可以合併。" && n[0].pull?.id=="P1")
        // Reviews, review requests and merges.
        n=a.digest(page([pr(1,"FAILURE","b",reviews:[("R1","APPROVED")]),pr(2,"SUCCESS","b"),pr(3,"",reviews:[("R2","APPROVED"),("R3","CHANGES_REQUESTED")])],review:[pr(9,""),pr(8,"")]),360)
        precondition(n.map{$0.kind}==[.approved,.changes,.review] && n[2].text=="app #8 在等你審查。")
        precondition(a.digest(page([pr(1,"FAILURE","b",reviews:[("R1","APPROVED")]),pr(3,"")],review:[pr(9,""),pr(8,"")],merged:[pr(5,"")]),420).isEmpty)
        // GitHub may list the merge later than it drops the open one. Other people's old merges stay out.
        n=a.digest(page([pr(1,"FAILURE","b")],merged:[pr(2,""),pr(5,"")]),480)
        precondition(n.map{$0.kind}==[.merged] && n[0].url?.absoluteString=="https://github.com/me/app/pull/2")
        precondition(a.digest(page([pr(1,"FAILURE","b")],merged:[pr(2,"")]),540).isEmpty)
        precondition(a.digest(page([pr(1,"FAILURE","b")],review:[pr(6,""),pr(7,"")]),600)[0].text=="有 2 個 PR 在等你審查。")
        _ = a.digest(page([pr(1,"PENDING","c")]),700);precondition(a.busy)
        _ = a.digest(page([pr(1,"PENDING","c")]),2600);precondition(!a.busy)
        GitHub.began=ISO8601DateFormatter().date(from:"2026-01-01T00:00:00Z")!
        func merged(_ n:Int,_ at:String)->[String:Any] {pr(n,"").merging(["mergedAt":at]){$1}}
        let late=GitHub.Account()
        n=late.digest(page([],merged:[merged(1,"2026-01-01T00:00:05Z"),merged(2,"2025-12-31T23:59:59Z")]),0)
        precondition(n.count==1 && n[0].kind == .merged && n[0].text.contains("#1"))
        precondition(late.digest(page([],merged:[merged(1,"2026-01-01T00:00:05Z")]),60).isEmpty)
        for bad in ["http://github.com/x","https://github.com.evil.test/x","file:///etc/passwd","javascript:1",""] {precondition(GitHub.Pull(pr(1,"",url:bad)).link==nil,bad)}
        // Failures without a machine read differently from real ones.
        func why(_ rows:[[String:Any]])->[String:Any] {["node":["commits":["nodes":[["commit":["statusCheckRollup":["contexts":["nodes":rows]]]]]]]]}
        let none=["conclusion":"CANCELLED","annotations":["nodes":[["message":"The job was not acquired by Runner of type hosted even after multiple attempts"]]]] as [String:Any]
        let real=["conclusion":"FAILURE","annotations":["nodes":[["message":"Process completed with exit code 133."]]]] as [String:Any]
        precondition(GitHub.starved(why([none,["conclusion":"SUCCESS"]])) && !GitHub.starved(why([none,real])) && !GitHub.starved(why([none,["state":"FAILURE"]])) && !GitHub.starved(why([])))
        // Shown one at a time, after tasks, with somewhere to go.
        prefs.set(true,forKey:"noSmartCare")
        other.mode = .stay;mode = .stay;audible=false;deadline=nil;runtime.quietForTest()
        tasks.enabled=true;tasks.active=[:];play.action=nil;motion.reset();bot.grab=nil;panel.orderOut(nil);pet.orderFrontRegardless()
        var t=uptime()
        let url=URL(string:"https://github.com/me/app/pull/1")
        GitHub.queue=[GitHub.News(kind:.passed,text:"測試 PR",url:url)]
        tasks.pending=[];tasks.receive("Codex","",t,id:"tap",host:"com.apple.Terminal")
        until=0;murmur(t)
        precondition(words.stringValue.contains("Codex") && onTap != nil && !bubble.ignoresMouseEvents && GitHub.queue.count==1 && tasks.spoke?.host=="com.apple.Terminal")
        t+=9;until=0;murmur(t)
        precondition(words.stringValue=="測試 PR" && onTap != nil && runtime.sign == .passed && GitHub.queue.isEmpty)
        var went=0
        onTap={went+=1};until=uptime()+5
        click(1);click(2)
        precondition(went==1 && onTap==nil && until==0)
        precondition(!tap())
        tasks.receive("Codex",".ask",uptime(),id:"ask");precondition(waitingTap() != nil)
        tasks.active=[:];precondition(waitingTap()==nil)
        // Quiet mode keeps the notice for later and leaves nothing to click.
        GitHub.queue=[GitHub.News(kind:.review,text:"稍後",url:url)];runtime.muted=true;murmur(uptime())
        precondition(GitHub.queue.count==1 && onTap==nil && bubble.ignoresMouseEvents)
        runtime.muted=false;GitHub.queue=[]
        // Pets keep working when a notice arrives; the prop only shows while idle.
        for (i,kind) in GitHub.Kind.allCases.enumerated(){
            changeFriend(Friend.allCases[i])
            until=uptime()+5;showingAlert=true;runtime.sign=kind
            let now=uptime()
            bot.head.position.y=0.93;bot.head.eulerAngles=V(-0.14,0.1,0);bot.base.eulerAngles=V(0,-0.2,0);bot.animateFriend(now,false,false)
            for eye in bot.eyes {eye.scale.y=1}
            animatePlay(now)
            precondition(kind == .merged || play.signs[kind]!.isHidden==false)
            let data=NSBitmapImageRep(data:bot.snapshot().tiffRepresentation!)!
            try! data.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"sign-\(i).png"))
        }
        runtime.sign = .passed;tasks.receive("Codex",".start",uptime(),id:"busy");animatePlay(uptime())
        precondition(play.signs[.passed]!.isHidden)
        tasks.active=[:];tasks.pending=[];until=0;showingAlert=false;runtime.sign=nil
        announce(GitHub.News(kind:.merged,text:"",url:nil),uptime());precondition(cheer>uptime() && play.requested==nil)
        mode = .roam;other.mode = .roam;announce(GitHub.News(kind:.merged,text:"",url:nil),uptime())
        precondition(play.requested == .five)
        play.requested=nil;endMeeting(uptime());cheer=0;other.cheer=0;runtime.sign=nil
        // The tag counts everything open once and takes the colour of the most pressing one.
        let mine=GitHub.Account(),work=GitHub.Account()
        prefs.set(true,forKey:"github");GitHub.accounts=["a":mine,"b":work]
        wearChip();precondition(!chip.isVisible)
        _ = mine.digest(page([pr(1,"PENDING",state:"BLOCKED")]),0);wearChip()
        precondition(chip.isVisible && chipLabel.stringValue=="PR 1" && GitHub.pulls[0].turn == .waiting && chip.frame.intersects(pet.frame))
        _ = work.digest(page([],review:[pr(1,""),pr(2,"")]),0);wearChip()
        precondition(chipLabel.stringValue=="PR 2" && GitHub.pulls.contains{$0.asked && $0.turn == .yours})
        _ = mine.digest(page([pr(1,"SUCCESS"),pr(3,"SUCCESS",state:"DIRTY")]),0);wearChip()
        precondition(chipLabel.stringValue=="PR 3" && GitHub.pulls.map{$0.turn.rawValue}.max()==2)
        for (i,colour) in ["PENDING","SUCCESS","FAILURE"].enumerated(){
            _ = mine.digest(page([pr(4,colour,state:colour=="SUCCESS" ? "CLEAN":"BLOCKED")]),0);work.wanted=[];wearChip()
            let v=chip.contentView!,image=v.bitmapImageRepForCachingDisplay(in:v.bounds)!
            v.cacheDisplay(in:v.bounds,to:image)
            try! image.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"chip-\(i).png"))
        }
        runtime.muted=true;wearChip();precondition(!chip.isVisible);runtime.muted=false
        prefs.set(false,forKey:"github");wearChip();precondition(!chip.isVisible)
        // Settings and the work page.
        let account=GitHub.Account()
        _ = account.digest(page([pr(1,"SUCCESS",reviews:[("R","APPROVED")]),pr(2,"FAILURE",state:"DIRTY"),pr(3,"PENDING",reviews:[("Q","CHANGES_REQUESTED")])]),0)
        prefs.set(true,forKey:"github");GitHub.accounts=["me":account];GitHub.updated=Date()
        for i in [0,1] {
            language(i)
            openDashboard()
            let v=NSHostingView(rootView:Board(c:self,page:2));v.frame=NSRect(x:0,y:0,width:852,height:590)
            runtime.dashboard!.win.contentView=v
            v.layoutSubtreeIfNeeded();v.displayIfNeeded()
            let image=v.bitmapImageRepForCachingDisplay(in:v.bounds)!
            v.cacheDisplay(in:v.bounds,to:image)
            try! image.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"Pulls\(i).png"))
        }
        language(0);runtime.dashboard!.win.orderOut(nil);runtime.dashboard=nil
        print("PASS GitHub first look, results once, reviews, merges, missing machines, safe links and click-through")
    }
}
private extension Runtime {func quietForTest(){muted=false;automaticHide=false}}
