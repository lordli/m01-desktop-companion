import Cocoa
import SwiftUI
import ServiceManagement

final class Dashboard: NSObject,NSWindowDelegate {
    let win = NSWindow(contentRect:NSRect(x:0,y:0,width:856,height:594),styleMask:[.titled,.closable,.miniaturizable,.fullSizeContentView],backing:.buffered,defer:false)
    init(_ c:Controller){
        super.init()
        win.title = "M-01  ·  控制中心"
        win.titleVisibility = .hidden
        win.titlebarAppearsTransparent = true
        win.isReleasedWhenClosed=false
        win.isMovableByWindowBackground=true
        win.contentView=NSHostingView(rootView:Board(c:c))
        win.center()
    }
    func open(){
        NSApp.activate(ignoringOtherApps:true)
        win.makeKeyAndOrderFront(nil)
    }
}

private let navy=Color(red:0.09,green:0.13,blue:0.24)
private let accent=Color(red:0.26,green:0.27,blue:0.81)
private let muted=Color(red:0.34,green:0.39,blue:0.5)
private let canvas=Color(red:0.955,green:0.964,blue:0.985)
struct Board:View {
    init(c:Controller,page:Int=0,diary:Bool=false) {self.c=c;_page=State(initialValue:page);_journalPage=State(initialValue:diary)}
    unowned var c:Controller
    @State private var page=0
    @State private var revision=0
    @State private var notice=""
    @State private var confirmClear=false
    @State private var clearWork=false
    @State private var journalPage=false
    let sections=["總覽","夥伴","工作","通知","設定","工作週報","養成","寵物小屋"]
    let glyph=["square.grid.2x2.fill","pawprint.fill","laptopcomputer","bell.fill","slider.horizontal.3","chart.bar.fill","medal.fill","house.fill"]
    func refresh(){revision+=1}
    var body:some View {
        HStack(spacing:0){
            VStack(alignment:.leading,spacing:5){
                HStack(spacing:10){
                    HStack(spacing:5){ForEach(0..<2,id:\.self){_ in Capsule().fill(Color.cyan).frame(width:5,height:15)}}
                        .frame(width:39,height:30).background(.white.opacity(0.14),in:RoundedRectangle(cornerRadius:12))
                    Text("M-01").font(.system(size:23,weight:.heavy,design:.rounded))
                }.padding(.horizontal,12).padding(.bottom,28)
                ForEach(0..<sections.count,id:\.self){i in
                    Button{page=i;notice=""} label:{
                        HStack(spacing:13){
                            Image(systemName:glyph[i]).frame(width:21)
                            Text(sections[i]).fontWeight(.semibold)
                            Spacer()
                        }.padding(.horizontal,14).frame(height:44).contentShape(Rectangle())
                    }.buttonStyle(.plain).background(page==i ? Color.white.opacity(0.16):Color.clear,in:RoundedRectangle(cornerRadius:11))
                    .foregroundStyle(page==i ? .white:.white.opacity(0.72))
                }
                Spacer()
                Label("桌面夥伴  3.3",systemImage:"sparkles").font(.system(size:12,weight:.medium)).foregroundColor(.white.opacity(0.75)).padding(.leading,10)
            }.padding(.top,55).padding(.bottom,25).padding(.horizontal,16).frame(width:174).background(navy).foregroundStyle(.white)
            TimelineView(.periodic(from:.now,by:1)){context in
                let _=revision
                VStack(alignment:.leading,spacing:17){
                    HStack {
                        Text(page==0 ? "今天的工作":(page==6 && journalPage ? "寵物日記":sections[page])).font(.system(size:26,weight:.bold))
                        Spacer()
                        if page==0 {
                            Text(context.date.formatted(.dateTime.month().day().weekday().locale(Locale(identifier:"zh_TW")))).foregroundStyle(muted)
                        }else if page==6 {
                            Button(journalPage ? "返回成就":"寵物日記"){journalPage.toggle()}
                        }else if page==3 {
                            Button("清除紀錄"){confirmClear=true}.disabled(c.journal.rows.isEmpty)
                        }
                    }
                    if page==0 {overview}
                    else if page==1 {friends}
                    else if page==2 {jobList}
                    else if page==3 {history(false)}
                    else if page==5 {week(context.date)}
                    else if page==6 {if journalPage {diary}else{growthPage}}
                    else if page==7 {cottage}
                    else {options}
                    Spacer(minLength:0)
                }.padding(.horizontal,28).padding(.top,37).padding(.bottom,17)
                    .frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topLeading).background(canvas)
            }
        }.font(.system(size:14)).foregroundStyle(navy).tint(accent).frame(width:856,height:594).preferredColorScheme(.light)
        .alert("清除工作週報與習慣紀錄？",isPresented:$clearWork){Button("清除",role:.destructive){c.workLog.rows=[];c.workLog.save();refresh()};Button("取消",role:.cancel){}}
        .alert("清除最近通知？",isPresented:$confirmClear){Button("清除",role:.destructive){c.journal.clear();refresh()};Button("取消",role:.cancel){}}
    }
    func week(_ now:Date)->some View {
        let runs=c.workLog.recent(now)
        let start=WorkLog.since(now,7)
        let totals=WorkLog.totals(runs,from:start)
        return ScrollView {
            VStack(alignment:.leading,spacing:15){
                HStack {
                    Text("近七天 · "+start.formatted(date:.abbreviated,time:.omitted)+" 至今天").font(.headline)
                    Spacer()
                    Button("清除工作紀錄"){clearWork=true}.disabled(c.workLog.rows.isEmpty)
                }
                HStack(spacing:12){
                    ForEach(c.tasks.names,id:\.self){name in
                        let list=runs.filter{$0.source==name}
                        VStack(alignment:.leading,spacing:8){
                            Text(name+" · "+String(list.count)+" 件").font(.headline)
                            Text(WorkLog.duration(WorkLog.totals(list,from:start).sum)).font(.title).monospacedDigit()
                            Text(["回覆","中斷","錯誤"].map{kind in kind+" "+String(list.filter{$0.result==kind}.count)}.joined(separator:"   ")).foregroundStyle(muted)
                        }.frame(maxWidth:.infinity,alignment:.leading).padding().background(.white,in:RoundedRectangle(cornerRadius:14))
                    }
                }
                Text("累計 "+WorkLog.duration(totals.sum)+"     扣除重疊後 "+WorkLog.duration(totals.union)).monospacedDigit().font(.headline)
                Text("只統計已結束的任務。缺少開始訊號的 "+String(runs.filter{$0.seconds==nil}.count)+" 件只計件數。").font(.caption).foregroundStyle(muted)
                Divider()
                Text("跨日記憶").font(.headline)
                Text(c.workLog.habit(now) ?? "累積兩個工作日後，這裡會顯示常用工具和工作時段。").foregroundStyle(muted)
                prefToggle("在本機保留近 28 天的任務時間與結果","noWorkLog",true)
                prefToggle("本機問答與碎念參考角色最近一筆筆記","localNotes")
                Text("在助理輸入「記住 我喜歡黑咖啡」、「我的記憶」或「清除記憶」。筆記和工作紀錄分開管理。").font(.caption).foregroundStyle(muted).fixedSize(horizontal:false,vertical:true)
            }
        }
    }
    func countCard(_ n:Int,_ title:String,_ icon:String,_ color:Color)->some View {
        VStack(alignment:.leading,spacing:5){
            Label(title,systemImage:icon).font(.system(size:13,weight:.medium)).foregroundStyle(color)
            Text(String(n)).font(.system(size:29,weight:.bold,design:.rounded)).monospacedDigit()
        }.frame(maxWidth:.infinity,alignment:.leading).padding(.horizontal,15).padding(.vertical,12).background(.white,in:RoundedRectangle(cornerRadius:15))
    }
    func portrait(_ f:Friend,_ size:CGFloat)->some View {
        Image(nsImage:NSImage(named:f.name) ?? NSImage()).resizable().scaledToFit().frame(width:size,height:size)
    }
    func buddy(_ name:String)->some View {
        let p = name=="Claude Code" ? c.partner ?? c:c
        let list = c.jobs.filter{$0.source == name}
        let focus=list.first(where:{$0.phase == .ask}) ?? list.first
        let blue=name=="Codex"
        return HStack(spacing:8){
            portrait(p.bot.friend,105)
            VStack(alignment:.leading,spacing:6){
                Text(name).font(.system(size:18,weight:.bold))
                Text(p.bot.friend.name+"  ·  "+(focus?.phase.rawValue ?? (p.mode=="睡覺" ? "睡覺":"待機"))).foregroundStyle(muted)
                Button {if let focus {p.jump(focus)}else{p.jump(source:name)}} label:{
                    Label("切換視窗",systemImage:"arrow.up.forward.app").font(.system(size:13,weight:.semibold)).foregroundStyle(accent)
                }.buttonStyle(.plain)
            }
            Spacer(minLength:0)
        }.padding(8).frame(maxWidth:.infinity).background(blue ? Color(red:0.86,green:0.89,blue:1):Color(red:1,green:0.92,blue:0.82),in:RoundedRectangle(cornerRadius:20))
    }
    var overview:some View {
        VStack(alignment:.leading,spacing:15){
            HStack(spacing:12){buddy("Codex");buddy("Claude Code")}
            HStack(spacing:10){
                countCard(c.jobs.count,"執行中","waveform",accent)
                countCard(prefs.string(forKey:"day")==c.life.day ? prefs.integer(forKey:"count.Codex")+prefs.integer(forKey:"count.Claude Code"):0,"已回覆","checkmark.circle",Color(red:0.04,green:0.45,blue:0.34))
                countCard(c.journal.count("中斷"),"中斷","pause.circle",muted)
                countCard(c.journal.count("錯誤"),"錯誤","exclamationmark.triangle",.red)
            }
            HStack{Text("最近通知").font(.headline);Spacer();Button("查看全部  ›"){page=3}.buttonStyle(.plain).foregroundStyle(accent)}
            history(true)
        }
    }
    func history(_ short:Bool)->some View {
        let rows=Array(c.journal.rows.prefix(short ? 4:100))
        return ScrollView {
            if rows.isEmpty {Label("收到工作或生活提醒後，會顯示在這裡。",systemImage:"bell").foregroundStyle(muted).padding(.vertical,36)}
            LazyVStack(spacing:0){
                ForEach(rows){r in
                    HStack{
                        Text(r.date.formatted(date:Calendar.current.isDateInToday(r.date) ? .omitted:.numeric,time:.shortened)).monospacedDigit().font(.system(size:12)).foregroundStyle(muted)
                        Text(r.title).fontWeight(.medium).lineLimit(2).help(r.title)
                        Spacer()
                        Text(r.kind).foregroundStyle(r.kind=="錯誤" ? Color.red:accent)
                    }.frame(height:42)
                    if r.id != rows.last?.id {Divider()}
                }
            }.padding(.horizontal,17)
        }.frame(maxWidth:.infinity,maxHeight:short ? 174:470).background(.white,in:RoundedRectangle(cornerRadius:16))
    }
    var friends:some View {
        ScrollView{
            VStack(alignment:.leading,spacing:15){
                HStack {
                    menuToggle("雙寵物模式")
                    Spacer()
                    Button("Lv. "+String(c.growth.level)+" · 養成"){page=6}
                    Button("小屋與穿搭"){page=7}
                }
                ForEach(c.pets,id:\.role){p in
                    HStack{
                        VStack(alignment:.leading,spacing:8){
                            Text(p.role+"  ·  "+p.bot.friend.name).font(.headline).lineLimit(1).minimumScaleFactor(0.78)
                            Text(p.mood+"    親密度 "+String(p.affinity)+" / 100").font(.system(size:13)).foregroundColor(muted).lineLimit(1)
                            ProgressView(value:Double(p.affinity),total:100).frame(width:146)
                            Text(p.bot.friend.trait+" · 喜歡"+p.bot.friend.favorite.rawValue).font(.caption).foregroundColor(muted)
                            HStack {
                                Button("摸摸頭"){p.pat();refresh()}
                                Menu("動作與道具"){
                                    ForEach(Pastime.allCases,id: \.rawValue){a in
                                        Button(a.rawValue){p.performPlay(a);refresh()}
                                    }
                                }.disabled(!p.freeToPlay)
                            }
                        }.frame(width:176,alignment:.leading)
                        Spacer()
                        ForEach(Friend.allCases,id:\.rawValue){f in
                            Button{
                                if let item=p.friends.item(withTag:f.rawValue){p.selectFriend(item);refresh()}
                            }label:{
                                VStack(spacing:1){portrait(f,54);Text(f.name).font(.caption).padding(.bottom,10)}
                            }.buttonStyle(.plain).background(f==p.bot.friend ? accent.opacity(0.12):.clear,in:RoundedRectangle(cornerRadius:12))
                        }
                    }.padding(14).background(.white,in:RoundedRectangle(cornerRadius:17))
                }
                prefToggle("自動待機動作與道具","noIdlePlay",true)
                prefToggle("空閒時雙寵互動","noSocial",true)
                HStack {
                    ForEach(Duo.allCases,id: \.rawValue){game in
                        Button(game.rawValue){c.playTogether(game);refresh()}
                    }
                }.disabled(c.partner==nil || prefs.bool(forKey:"noSocial") || !c.pets.allSatisfy{$0.freeToPlay})
                HStack{Button("一起玩"){c.meetNow()}.disabled(c.partner==nil || prefs.bool(forKey:"noSocial"));Button("測試工作動畫"){if let item=c.menu.item(withTitle:"測試工作動畫"){c.extra(item)}}}
                Text("工作、提醒與勿擾期間暫停玩耍。單擊開助理，雙擊切換工作視窗。").font(.caption).foregroundStyle(muted)
            }.padding(3)
        }
    }
    var jobList:some View {
        VStack(alignment:.leading,spacing:14){
            Text("按工作階段分開計時。短代號用來分辨同一工具的不同對話。").foregroundStyle(muted)
            ScrollView {
                if c.jobs.isEmpty {Label("目前沒有進行中的工作",systemImage:"moon.zzz").padding(36).foregroundStyle(muted)}
                ForEach(c.jobs){j in
                    HStack{
                        Circle().fill(j.phase == .ask ? .orange:accent).frame(width:9)
                        Text(j.label).fontWeight(.semibold);Spacer()
                        Text(j.phase.rawValue).foregroundStyle(muted)
                        Text(j.elapsed(uptime())).monospacedDigit()
                        Button("切換"){c.jump(j)}
                    }.padding(15).background(.white,in:RoundedRectangle(cornerRadius:14))
                }
            }.frame(maxHeight:265)
            Text("雙擊時開啟").font(.headline)
            ForEach(c.tasks.names,id:\.self){name in
                Picker(name,selection:Binding(get:{prefs.string(forKey:"jump."+name) ?? ""},set:{s in prefs.set(s.isEmpty ? nil:s,forKey:"jump."+name);refresh()})){
                    Text("自動辨識來源").tag("")
                    ForEach(apps.keys.sorted(),id:\.self){key in
                        if NSWorkspace.shared.urlForApplication(withBundleIdentifier:key) != nil {Text(apps[key]!).tag(key)}
                    }
                }.frame(width:350)
            }
            Text("切換到應用程式，不指定分頁。沒有短代號時，請檢查 /hooks 是否已信任 m01-event。").font(.caption).foregroundStyle(muted)
        }
    }
    func menuToggle(_ name:String)->some View {
        Toggle(name,isOn:Binding(get:{c.menu.item(withTitle:name)?.state == .on},set:{_ in
            let i=c.menu.indexOfItem(withTitle:name)
            if i>=0 {c.menu.performActionForItem(at:i)}
            refresh()
        })).toggleStyle(.switch).controlSize(.small)
    }
    func prefToggle(_ title:String,_ key:String,_ inv:Bool=false)->some View {
        Toggle(title,isOn:Binding(get:{prefs.bool(forKey:key) != inv},set:{value in
            prefs.set(value != inv,forKey:key);c.runtime.nextCheck=0
            if key=="noLocalAI" || key=="noRecap" {
                c.tasks.listenLocal()
                if !value {
                    for p in c.pets {
                        for i in p.tasks.pending.indices where p.tasks.pending[i].done {
                            p.tasks.pending[i].waiting=nil
                            p.tasks.pending[i].recap=""
                        }
                    }
                }
            }
            if ["aiChatter","noLocalAI","localNotes","noWorkLog"].contains(key) {
                for p in c.pets {p.aiRequest=nil;p.aiLine=nil;p.aiStatus=""}
            }
            refresh()
        })).toggleStyle(.switch).controlSize(.small)
    }
    var briefOptions:some View {
        Group {
            Text("簡報與陪伴").font(.headline)
            prefToggle("本機 AI · "+(LocalAI.engine ?? "未安裝，使用內建台詞"),"noLocalAI",true)
            Text("本機模型會讀取回覆開頭，摘要只顯示在桌面氣泡。分享螢幕時可開啟簡報勿擾。").font(.caption).foregroundStyle(muted)
            prefToggle("智慧關心 · 行程、工作負荷與等待授權","noSmartCare",true)
            prefToggle("完成通知顯示本機摘要","noRecap",true)
            HStack {
                prefToggle("晨間簡報（每天 8 至 12 時一次）","noMorning",true)
                Button("現在查看"){c.showBrief()}
            }
            Toggle("加入今天到期與逾期的 Apple 提醒事項",isOn:Binding(get:{prefs.bool(forKey:"morningTodos")},set:{on in
                c.enableTodos(on);refresh()
            })).toggleStyle(.switch).controlSize(.small).disabled(preview)
            HStack {
                Button("天氣城市…"){
                    if let item=c.menu.item(withTitle:"桌面互動與提醒")?.submenu?.item(withTag:7){c.extra(item)}
                }
                Button("選擇行事曆…"){c.chooseCalendar()}
                Text("簡報標題會在桌面顯示").font(.caption).foregroundStyle(muted)
            }
            Divider()
            prefToggle("本機模型未啟用時使用 OpenAI 碎念（可能產生費用）","aiChatter")
            Text("每隻角色使用自己助理中的金鑰。只傳角色、時段、心情和工作數量。缺少金鑰或連線失敗時使用本機台詞。").font(.caption).foregroundStyle(muted).fixedSize(horizontal:false,vertical:true)
            ForEach(c.pets,id:\.role){p in
                HStack {
                    Button("開啟"+p.bot.friend.name+"助理"){p.show()}
                    Text(p.localChatter ? (p.aiStatus.isEmpty ? "本機模型已就緒":p.aiStatus):p.chatterKey.isEmpty ? "未填金鑰":prefs.bool(forKey:"aiChatter") ? (p.aiStatus.isEmpty ? "已就緒":p.aiStatus):"使用本機台詞").font(.caption).foregroundStyle(muted)
                }
            }
        }
    }
    var options:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:15){
                HStack {
                    Text("桌面與電池").font(.headline)
                    Spacer()
                    Button(c.recallEnabled ? "召回全部  ⌃⌥⌘M":"召回全部"){c.recallPets()}
                }
                prefToggle("省電模式（使用電池時自動啟用）","eco")
                prefToggle("前景視窗佔滿螢幕時隱藏","hideFullscreen")
                HStack {
                    Menu(c.quietTitle){
                        ForEach(Controller.quietChoices,id: \.1){choice in
                            Button(choice.0){c.setQuiet(choice.1);refresh()}
                        }
                    }.frame(width:205)
                    Text("暫停氣泡、工作動畫和音效，保留紀錄").font(.caption).foregroundStyle(muted)
                }
                Toggle("登入 Mac 時啟動 M-01",isOn:Binding(get:{SMAppService.mainApp.status == .enabled},set:{on in
                    do {
                        if on {try SMAppService.mainApp.register()}else{try SMAppService.mainApp.unregister()}
                        notice=""
                    }catch{notice=error.localizedDescription}
                    refresh()
                })).toggleStyle(.switch).controlSize(.small).disabled(preview)
                if !notice.isEmpty {Text(notice).foregroundStyle(.red).font(.caption)}
                if SMAppService.mainApp.status != .enabled {Button("開啟系統登入項目設定"){SMAppService.openSystemSettingsLoginItems()}}
                Text("主角更新頻率  "+String(c.runtime.fps)+" FPS  ·  "+(c.runtime.battery ? "電池":"外接電源")).font(.caption).foregroundStyle(muted)
                Divider()
                briefOptions
                Divider()
                Text("通知與聲音").font(.headline)
                menuToggle("任務完成通知")
                Picker("長任務關心",selection:Binding(get:{prefs.object(forKey:"careMinutes") as? Int ?? 15},set:{v in
                    prefs.set(v,forKey:"careMinutes");refresh()
                })){
                    Text("關閉").tag(0)
                    ForEach([15,30,45],id: \.self){n in Text("執行滿 "+String(n)+" 分鐘").tag(n)}
                }.frame(width:300)
                menuToggle("偶爾碎念")
                menuToggle("碎念音效")
                HStack {
                    Text("音量")
                    Slider(value:Binding(get:{prefs.object(forKey:"voiceLevel") as? Double ?? 0.29},set:{prefs.set($0,forKey:"voiceLevel");refresh()}),in:0...1)
                    Button("試聽"){c.murmur(uptime(),manual:true)}
                }
                Picker("碎念間隔",selection:Binding(get:{prefs.integer(forKey:"chatterSpeed")},set:{v in
                    prefs.set(v,forKey:"chatterSpeed"); for p in c.pets {p.nextHum=uptime()+p.runtime.interval};refresh()
                })){Text("約 3 分鐘").tag(0);Text("約 5 分鐘").tag(1);Text("約 10 分鐘").tag(2)}.pickerStyle(.segmented)
            }.padding(18).frame(maxWidth:.infinity,alignment:.leading).background(.white,in:RoundedRectangle(cornerRadius:18))
        }
    }
}

extension Board {
    var growthPage:some View {
        let g=c.growth
        let today=g.diary.first
        return ScrollView {
            VStack(alignment:.leading,spacing:13) {
                HStack {
                    portrait(c.bot.friend,82)
                    VStack(alignment:.leading,spacing:6){
                        HStack {
                            Text("Lv. "+String(g.level)).font(.title.bold())
                            Spacer()
                            Text(String(g.xp%100)+" / 100 XP").monospacedDigit()
                        }
                        ProgressView(value:Double(g.xp%100),total:100)
                        Text("一起度過 "+String(g.days)+" 天   ·   今天 +"+String(today?.xp ?? 0)+" XP").font(.caption)
                    }
                }.padding(.horizontal,16).padding(.vertical,6).foregroundStyle(.white).tint(.cyan).background(navy,in:RoundedRectangle(cornerRadius:18))
                Text("每日任務").font(.headline)
                HStack(spacing:10){
                    Button(today?.water==true ? "✓ 已喝水":"喝水打卡  +10"){c.earn(.water);refresh()}.disabled(today?.water==true)
                    Button(today?.rest==true ? "✓ 已休息":"休息打卡  +10"){c.earn(.rest);refresh()}.disabled(today?.rest==true)
                    Label((today?.replies ?? 0)>0 ? "已收到今日首則回覆":"首次工作回覆  +20",systemImage:(today?.replies ?? 0)>0 ? "checkmark.circle.fill":"circle").foregroundStyle(accent)
                }
                Text("之後每則回覆 +10 XP，摸頭 +2，完成雙寵互動 +5。每 100 XP 升一級。").font(.caption).foregroundStyle(muted)
                HStack {
                    Text("成就與獎勵").font(.headline)
                    Spacer()
                    Button("前往小屋換裝"){page=7}
                }
                VStack(spacing:12){
                    ForEach(g.badges,id:\.title){b in
                        HStack(spacing:10){
                            Image(systemName:b.count>=b.target ? "medal.fill":"lock.fill").foregroundStyle(b.count>=b.target ? Color.orange:muted)
                            Text(b.title).fontWeight(.semibold)
                            Text(b.unit).foregroundStyle(muted)
                            Spacer()
                            Text(String(min(b.count,b.target))+" / "+String(b.target)).monospacedDigit()
                            Text(b.reward).frame(width:100,alignment:.trailing).foregroundStyle(accent)
                        }
                    }
                }.padding(16).background(.white,in:RoundedRectangle(cornerRadius:16))
            }
        }
    }
    var diary:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:12){
                Text("寵物日記 · 最近 30 個陪伴日").font(.headline)
                ForEach(c.growth.diary,id:\.date){d in
                    VStack(alignment:.leading,spacing:8){
                        HStack{
                            Text(d.date.formatted(date:.abbreviated,time:.omitted)).fontWeight(.bold)
                            Text(d.names.joined(separator:"、")).foregroundStyle(muted)
                            Spacer()
                            Text("+\(d.xp) XP").foregroundStyle(accent)
                        }
                        Text(d.story).fixedSize(horizontal:false,vertical:true)
                    }.padding(16).background(.white,in:RoundedRectangle(cornerRadius:16))
                }
                Text("只記陪伴和活動次數，未收錄任務原文、摘要或行事曆標題。").font(.caption).foregroundStyle(muted)
            }
        }
    }
    func shelf(_ p:Controller,_ gear:[Gear])->some View {
        HStack {
            ForEach(gear,id:\.rawValue){item in
                let open=c.growth.unlocked(item)
                let worn=p.bot.friend.clothes.contains(item)
                let prefix=open ? (worn ? "✓ ":""):"🔒 "
                Button(prefix+item.rawValue){p.wear(item);refresh()}.disabled(!open)
            }
        }
    }
    func roomCard(_ p:Controller)->some View {
        HStack(spacing:15){
            VStack {
                portrait(p.bot.friend,95)
                Button(p.mode=="小屋" ? "出門漫遊":"回小屋休息"){p.goHome();refresh()}
            }
            VStack(alignment:.leading,spacing:9){
                Text(p.bot.friend.name+"  ·  "+p.mood).font(.headline)
                Text(p.role).font(.caption).foregroundStyle(muted)
                shelf(p,[.glasses,.scarf,.hat])
                shelf(p,[.pack,.crown])
            }
            Spacer()
        }.padding(16).background(.white,in:RoundedRectangle(cornerRadius:16))
    }
    var cottage:some View {
        let count=Gear.allCases.filter{c.growth.unlocked($0)}.count
        return ScrollView {
            VStack(alignment:.leading,spacing:14){
                HStack {
                    Text("收藏櫃 · "+String(count)+" / "+String(Gear.allCases.count)).font(.headline)
                    Spacer()
                    Button("查看解鎖條件"){journalPage=false;page=6}
                }
                ForEach(c.pets,id:\.role){p in
                    roomCard(p)
                }
                Text("點選配件立即穿戴，再點一次卸下。每隻角色記住自己的穿搭。工作時暫時收起配件和小屋。").font(.caption).foregroundStyle(muted).fixedSize(horizontal:false,vertical:true)
            }
        }
    }
}
