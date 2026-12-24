import Cocoa
import SwiftUI
import ServiceManagement

final class Dashboard: NSObject,NSWindowDelegate {
    let win = NSWindow(contentRect:NSRect(x:0,y:0,width:856,height:594),styleMask:[.titled,.closable,.miniaturizable,.fullSizeContentView],backing:.buffered,defer:false)
    init(_ c:Controller){
        super.init()
        win.title = "M-01  ·  "+L("控制中心")
        win.titleVisibility = .hidden
        win.titlebarAppearsTransparent = true
        win.isReleasedWhenClosed=false
        win.isMovableByWindowBackground=true
        win.contentView=NSHostingView(rootView:Board(c:c))
        win.center()
    }
    func show(_ c:Controller,page:Int){win.contentView=NSHostingView(rootView:Board(c:c,page:page))}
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
    @State private var claudeReply=""
    @State private var confirmClear=false
    @State private var clearWork=false
    @State private var journalPage=false
    @State private var chosen:Friend?
    @State private var fresh=""
    @State private var doomed:String?
    let sections=["總覽","夥伴","工作","通知","設定","工作週報","養成","寵物小屋","記憶","緋音"]
    let glyph=["square.grid.2x2.fill","pawprint.fill","laptopcomputer","bell.fill","slider.horizontal.3","chart.bar.fill","medal.fill","house.fill","brain.head.profile","heart.fill"]
    // Akane sits next to the pets; page numbers stay as they are.
    let order=[0,1,9,2,3,4,5,6,7,8]
    func refresh(){revision+=1}
    var body:some View {
        HStack(spacing:0){
            VStack(alignment:.leading,spacing:5){
                HStack(spacing:10){
                    HStack(spacing:5){ForEach(0..<2,id:\.self){_ in Capsule().fill(Color.cyan).frame(width:5,height:15)}}
                        .frame(width:39,height:30).background(.white.opacity(0.14),in:RoundedRectangle(cornerRadius:12))
                    Text("M-01").font(.system(size:23,weight:.heavy,design:.rounded))
                }.padding(.horizontal,12).padding(.bottom,28)
                ForEach(order,id:\.self){i in
                    Button{page=i;notice=""} label:{
                        HStack(spacing:13){
                            Image(systemName:glyph[i]).frame(width:21)
                            Text(L(sections[i])).lineLimit(1).minimumScaleFactor(0.8).fontWeight(.semibold)
                            Spacer()
                        }.padding(.horizontal,14).frame(height:37).contentShape(Rectangle())
                    }.buttonStyle(.plain).background(page==i ? Color.white.opacity(0.16):Color.clear,in:RoundedRectangle(cornerRadius:11))
                    .foregroundStyle(page==i ? .white:.white.opacity(0.72))
                }
                Spacer()
                Label(L("桌面夥伴  4.1"),systemImage:"sparkles").font(.system(size:12,weight:.medium)).foregroundColor(.white.opacity(0.75)).padding(.leading,10)
            }.padding(.top,55).padding(.bottom,25).padding(.horizontal,16).frame(width:174).background(navy).foregroundStyle(.white)
            TimelineView(.periodic(from:.now,by:1)){context in
                let _=revision
                VStack(alignment:.leading,spacing:17){
                    HStack {
                        Text(L(page==0 ? "今天的工作":(page==6 && journalPage ? "寵物日記":sections[page]))).font(.system(size:26,weight:.bold))
                        Spacer()
                        if page==0 {
                            Text(context.date.formatted(.dateTime.month().day().weekday().locale(Locale(identifier:Language.codes[Language.index])))).foregroundStyle(muted)
                        }else if page==6 {
                            Button(L(journalPage ? "返回成就":"寵物日記")){journalPage.toggle()}
                        }else if page==3 {
                            Button(L("清除紀錄")){confirmClear=true}.disabled(c.journal.rows.isEmpty)
                        }
                    }
                    if page==0 {overview}
                    else if page==1 {friends}
                    else if page==2 {jobList}
                    else if page==3 {history(false)}
                    else if page==5 {week(context.date)}
                    else if page==6 {if journalPage {diary}else{growthPage}}
                    else if page==7 {cottage}
                    else if page==8 {memories}
                    else if page==9 {akanePage}
                    else {options}
                    Spacer(minLength:0)
                }.padding(.horizontal,28).padding(.top,37).padding(.bottom,17)
                    .frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topLeading).background(canvas)
            }
        }.font(.system(size:14)).foregroundStyle(navy).tint(accent).frame(width:856,height:594).preferredColorScheme(.light)
        .alert(L("清除工作週報與習慣紀錄？"),isPresented:$clearWork){Button(L("清除"),role:.destructive){c.workLog.rows=[];c.workLog.save();refresh()};Button(L("取消"),role:.cancel){}}
        .alert(L("清除最近通知？"),isPresented:$confirmClear){Button(L("清除"),role:.destructive){c.journal.clear();refresh()};Button(L("取消"),role:.cancel){}}
    }
    func week(_ now:Date)->some View {
        let runs=c.workLog.recent(now)
        let start=WorkLog.since(now,7)
        let totals=WorkLog.totals(runs,from:start)
        return ScrollView {
            VStack(alignment:.leading,spacing:15){
                HStack {
                    Text(L("近七天 · ")+start.formatted(.dateTime.year().month().day().locale(Locale(identifier:Language.codes[Language.index])))+L(" 至今天")).font(.headline)
                    Spacer()
                    Button(L("清除工作紀錄")){clearWork=true}.disabled(c.workLog.rows.isEmpty)
                }
                HStack(spacing:12){
                    ForEach(c.tasks.names,id:\.self){name in
                        let list=runs.filter{$0.source==name}
                        VStack(alignment:.leading,spacing:8){
                            Text(name+" · "+String(list.count)+L(" 件")).font(.headline)
                            Text(WorkLog.duration(WorkLog.totals(list,from:start).sum)).font(.title).monospacedDigit()
                            Text(["回覆","中斷","錯誤"].map{kind in L(kind)+" "+String(list.filter{$0.result==kind}.count)}.joined(separator:"   ")).foregroundStyle(muted)
                        }.frame(maxWidth:.infinity,alignment:.leading).padding().background(.white,in:RoundedRectangle(cornerRadius:14))
                    }
                }
                Text(L("累計 ")+WorkLog.duration(totals.sum)+L("     扣除重疊後 ")+WorkLog.duration(totals.union)).monospacedDigit().font(.headline)
                Text(L("只統計已結束的任務。缺少開始訊號的 ")+String(runs.filter{$0.seconds==nil}.count)+L(" 件只計件數。")).font(.caption).foregroundStyle(muted)
                Divider()
                Text(L("跨日記憶")).font(.headline)
                Text(c.workLog.habit(now) ?? L("累積兩個工作日後，這裡會顯示常用工具和工作時段。")).foregroundStyle(muted)
                prefToggle("在本機保留近 28 天的任務時間與結果","noWorkLog",true)
            }
        }
    }
    func countCard(_ n:Int,_ title:String,_ icon:String,_ color:Color)->some View {
        VStack(alignment:.leading,spacing:5){
            Label(L(title),systemImage:icon).font(.system(size:13,weight:.medium)).foregroundStyle(color)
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
                Text(L(p.bot.friend.name)+"  ·  "+L(focus?.phase.rawValue ?? (p.mode == .sleep ? "睡覺":"待機"))).foregroundStyle(muted)
                Button {if let focus {p.jump(focus)}else{p.jump(source:name)}} label:{
                    Label(L("切換視窗"),systemImage:"arrow.up.forward.app").font(.system(size:13,weight:.semibold)).foregroundStyle(accent)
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
            HStack{Text(L("最近通知")).font(.headline);Spacer();Button(L("查看全部  ›")){page=3}.buttonStyle(.plain).foregroundStyle(accent)}
            history(true)
        }
    }
    func history(_ short:Bool)->some View {
        let rows=Array(c.journal.rows.prefix(short ? 4:100))
        return ScrollView {
            if rows.isEmpty {Label(L("收到工作或生活提醒後，會顯示在這裡。"),systemImage:"bell").foregroundStyle(muted).padding(.vertical,36)}
            LazyVStack(spacing:0){
                ForEach(rows){r in
                    HStack{
                        Text(r.date.formatted(date:Calendar.current.isDateInToday(r.date) ? .omitted:.numeric,time:.shortened)).monospacedDigit().font(.system(size:12)).foregroundStyle(muted)
                        Text(L(r.title)).fontWeight(.medium).lineLimit(2).help(r.title)
                        Spacer()
                        Text(L(r.kind)).foregroundStyle(r.kind=="錯誤" ? Color.red:accent)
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
                    Button("Lv. "+String(c.growth.level)+L(" · 養成")){page=6}
                    Button(L("小屋與穿搭")){page=7}
                }
                ForEach(c.pets,id:\.role){p in
                    HStack{
                        VStack(alignment:.leading,spacing:8){
                            Text(p.role+"  ·  "+L(p.bot.friend.name)).font(.headline).lineLimit(1).minimumScaleFactor(0.78)
                            Text(L(p.mood.rawValue)+L("    親密度 ")+String(p.affinity)+" / 100").font(.system(size:13)).foregroundColor(muted).lineLimit(1).help(p.feelings)
                            ProgressView(value:Double(p.affinity),total:100).frame(width:146)
                            Text(L(p.bot.friend.trait)+L(" · 喜歡")+L(p.bot.friend.favorite.rawValue)).font(.caption).foregroundColor(muted)
                            Text(p.wellbeing).font(.caption).foregroundColor(muted)
                            HStack {
                                Button(L("摸摸頭")){p.pat();refresh()}
                                Menu(L("動作與道具")){
                                    ForEach(Pastime.allCases,id: \.rawValue){a in
                                        Button(L(a.rawValue)){p.performPlay(a);refresh()}
                                    }
                                }.disabled(!p.freeToPlay)
                            }
                        }.frame(width:182,alignment:.leading)
                        Spacer()
                        ForEach(Friend.allCases,id:\.rawValue){f in
                            Button{
                                if let item=p.friends.item(withTag:f.rawValue){p.selectFriend(item);refresh()}
                            }label:{
                                VStack(spacing:1){portrait(f,51);Text(L(f.name)).font(.caption).padding(.bottom,10)}
                            }.buttonStyle(.plain).background(f==p.bot.friend ? accent.opacity(0.12):.clear,in:RoundedRectangle(cornerRadius:12))
                        }
                    }.padding(14).background(.white,in:RoundedRectangle(cornerRadius:17))
                }
                if let mate=c.partner {
                    let n=Friendship.points(c.bot.friend,mate.bot.friend)
                    HStack {
                        Label(L(c.bot.friend.name)+" × "+L(mate.bot.friend.name),systemImage:"heart.fill").font(.headline)
                        Text(L(Friendship.stage(n))).foregroundStyle(accent)
                        ProgressView(value:Double(n),total:100).frame(width:146)
                        Text(String(n)+" / 100").font(.caption).monospacedDigit().foregroundStyle(muted)
                    }
                }
                HStack {
                    ForEach(["爬上視窗","跳上 Dock","下一個螢幕","探頭"],id:\.self){title in
                        Button(L(title)){c.adventure(title)}.disabled(!c.jobs.isEmpty || c.runtime.quiet)
                    }
                    if let item=c.menu.find(L("桌面互動與提醒"))?.submenu?.item(withTag:2){
                        Toggle(L("游標追逐"),isOn:Binding(get:{c.motion.chase},set:{_ in c.extra(item);refresh()})).toggleStyle(.switch).controlSize(.small)
                    }
                }
                prefToggle("自動待機動作與道具","noIdlePlay",true)
                prefToggle("空閒時雙寵互動","noSocial",true)
                prefToggle("依天氣撐傘、圍圍巾，晚上點夜燈","noAmbience",true)
                surprises
                Menu(L("雙寵互動")){
                    ForEach(Duo.allCases,id: \.rawValue){game in
                        Button(L(game.rawValue)){c.playTogether(game);refresh()}
                    }
                }.frame(width:182).disabled(c.partner==nil || prefs.bool(forKey:"noSocial") || !c.pets.allSatisfy{$0.freeToPlay})
                HStack{Button(L("一起玩")){c.meetNow()}.disabled(c.partner==nil || prefs.bool(forKey:"noSocial"));Button(L("測試工作動畫")){if let item=c.menu.find(L("測試工作動畫")){c.extra(item)}}}
                Text(L("工作、提醒與勿擾期間暫停玩耍。單擊開助理，雙擊切換工作視窗。提醒顯示時，點一下直接前往。")).font(.caption).foregroundStyle(muted)
            }.padding(3)
        }
    }
    var jobList:some View {
        VStack(alignment:.leading,spacing:14){
            Text(L("按工作階段分開計時。短代號用來分辨同一工具的不同對話。")).foregroundStyle(muted)
            ScrollView {
                if c.jobs.isEmpty {Label(L("目前沒有進行中的工作"),systemImage:"moon.zzz").padding(36).foregroundStyle(muted)}
                ForEach(c.jobs){j in
                    HStack{
                        Circle().fill(j.phase == .ask ? .orange:accent).frame(width:9)
                        Text(j.label).fontWeight(.semibold);Spacer()
                        Text(L(j.phase.rawValue)).foregroundStyle(muted)
                        Text(j.elapsed(uptime())).monospacedDigit()
                        Button(L("切換")){c.jump(j)}
                    }.padding(15).background(.white,in:RoundedRectangle(cornerRadius:14))
                }
                ForEach(GitHub.pulls){pullRow($0)}
            }.frame(maxHeight:265)
            Text(L("雙擊時開啟")).font(.headline)
            ForEach(c.tasks.names,id:\.self){name in
                Picker(name,selection:Binding(get:{prefs.string(forKey:"jump."+name) ?? ""},set:{s in prefs.set(s.isEmpty ? nil:s,forKey:"jump."+name);refresh()})){
                    Text(L("自動辨識來源")).tag("")
                    ForEach(apps.keys.sorted(),id:\.self){key in
                        if NSWorkspace.shared.urlForApplication(withBundleIdentifier:key) != nil {Text(L(apps[key]!)).tag(key)}
                    }
                }.frame(width:350)
            }
            Text(L("切換到應用程式，不指定分頁。沒有短代號時，請檢查 /hooks 是否已信任 m01-event。")).font(.caption).foregroundStyle(muted)
        }
    }
    func pullRow(_ p:GitHub.Pull)->some View {
        let (icon,tint)=["SUCCESS":("checkmark.circle.fill",Color.green),"FAILURE":("xmark.circle.fill",.red),"ERROR":("xmark.circle.fill",.red)][p.check] ?? (p.check.isEmpty ? "circle":"clock",muted)
        return HStack{
            Image(systemName:icon).foregroundStyle(tint)
            Text(p.name).fontWeight(.semibold).lineLimit(1)
            Spacer()
            if p.asked {Text(L("等你審查")).foregroundStyle(accent)}
            if p.conflict {Text(L("有衝突")).foregroundStyle(.orange)}
            if p.reviews.contains(where:{$0.state=="CHANGES_REQUESTED"}) {Text(L("要求修改")).foregroundStyle(.orange)}
            else if !p.reviews.isEmpty {Text(L("已核准")).foregroundStyle(.green)}
            if p.comments>0 {Label(String(p.comments),systemImage:"bubble.left").foregroundStyle(muted)}
            if let url=p.link {Button(L("開啟")){NSWorkspace.shared.open(url)}}
        }.padding(15).background(.white,in:RoundedRectangle(cornerRadius:14))
    }
    func menuToggle(_ name:String)->some View {
        Toggle(L(name),isOn:Binding(get:{c.menu.find(L(name))?.state == .on},set:{_ in
            if let item=c.menu.find(L(name)),let home=item.menu {home.performActionForItem(at:home.index(of:item))}
            refresh()
        })).toggleStyle(.switch).controlSize(.small)
    }
    func prefToggle(_ title:String,_ key:String,_ inv:Bool=false)->some View {
        Toggle(L(title),isOn:Binding(get:{prefs.bool(forKey:key) != inv},set:{value in
            prefs.set(value != inv,forKey:key);c.runtime.nextCheck=0
            if key=="noLocalAI" {c.endMeeting(uptime())}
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
            if key=="github" {GitHub.reset()}
            if key=="claude" {
                Claude.retryAt=0;Claude.problem=""
                c.endMeeting(uptime())
                for p in c.pets {p.runtime.pool=[]}
            }
            if ["claude","noLocalAI","localNotes","noWorkLog","noMemory"].contains(key) {
                for p in c.pets {p.aiRequest=nil;p.aiLine=nil;p.aiStatus=""}
            }
            refresh()
        })).toggleStyle(.switch).controlSize(.small)
    }
    var briefOptions:some View {
        Group {
            Text(L("簡報與陪伴")).font(.headline)
            prefToggle(L("本機 AI · ")+(LocalAI.engine ?? L("未安裝，使用內建台詞")),"noLocalAI",true)
            Text(L("本機模型會讀取回覆開頭，摘要只顯示在桌面氣泡。分享螢幕時可開啟簡報勿擾。")).font(.caption).foregroundStyle(muted)
            prefToggle("智慧關心 · 行程、工作負荷與等待授權","noSmartCare",true)
            prefToggle("完成通知顯示本機摘要","noRecap",true)
            HStack {
                prefToggle("晨間簡報（每天 8 至 12 時一次）","noMorning",true)
                Button(L("現在查看")){c.showBrief()}
            }
            Toggle(L("加入今天到期與逾期的 Apple 提醒事項"),isOn:Binding(get:{prefs.bool(forKey:"morningTodos")},set:{on in
                c.enableTodos(on);refresh()
            })).toggleStyle(.switch).controlSize(.small).disabled(preview)
            HStack {
                Button(L("天氣城市…")){
                    if let item=c.menu.find(L("桌面互動與提醒"))?.submenu?.item(withTag:7){c.extra(item)}
                }
                Button(L("選擇行事曆…")){c.chooseCalendar()}
                Text(L("簡報標題會在桌面顯示")).font(.caption).foregroundStyle(muted)
            }
            Divider()
            prefToggle("GitHub PR 通知","github")
            Text(L("透過這台 Mac 已登入的 gh 查詢你的 PR，所有帳號一起看。不儲存權杖，不讀取標題與內容。")).font(.caption).foregroundStyle(muted).fixedSize(horizontal:false,vertical:true)
            HStack {
                Text(GitHub.status).font(.caption).foregroundStyle(muted)
                Button(L("立即查詢")){GitHub.next=0;refresh()}.disabled(!GitHub.on)
            }
            Divider()
            prefToggle("使用 Claude 聊天、碎念與問答（Haiku 5.5）","claude")
            Text(L("透過這台 Mac 已登入的 Claude Code，會使用你的帳號額度。聊天與碎念只傳角色、時段、心情和是否忙碌，問答會傳你輸入的文字，跟緋音聊天會多傳最近五輪對話。任務回覆與摘要留在本機。")).font(.caption).foregroundStyle(muted).fixedSize(horizontal:false,vertical:true)
            HStack {
                Text(Claude.status).font(.caption).foregroundStyle(muted)
                Button(L("測試連線")){
                    Claude.retryAt=0
                    Claude.generate("用"+Language.name+"說一句簡短問候。","你好"){text in claudeReply=text;refresh()}
                }.disabled(!Claude.on)
                Text(claudeReply).font(.caption).lineLimit(1)
            }
            ForEach(c.pets,id:\.role){p in
                HStack {
                    Button(L(p.bot.friend.name)+" · "+L("開啟助理")){p.show()}
                    Text(Claude.on ? "Claude":L(p.localChatter ? (p.aiStatus.isEmpty ? "本機模型已就緒":p.aiStatus):"使用本機台詞")).font(.caption).foregroundStyle(muted)
                }
            }
        }
    }
    var akanePage:some View {
        ScrollView {
            HStack(alignment:.top,spacing:20){
                VStack(spacing:9){
                    if let image=Stance.image("stand") {Image(nsImage:image).resizable().scaledToFit().frame(width:170,height:255).opacity(Akane.on ? 1:0.4)}
                    Toggle(L("在桌面顯示"),isOn:Binding(get:{Akane.on},set:{on in if on != Akane.on {c.toggleAkane()};refresh()})).toggleStyle(.switch).controlSize(.small)
                    Group {
                        Button(L("跟緋音聊天")){c.akane.openChat()}
                        Button(L("今天的安排")){c.akane.sayDay(uptime())}
                        Button(L("去找寵物")){c.akane.seek()}
                    }.disabled(!Akane.on)
                }.frame(width:180)
                VStack(alignment:.leading,spacing:12){
                    Text(L("聊天、天氣與行事曆")).font(.headline)
                    Text(L("點她可以聊天，摸頭、連續戳她會有反應，拖曳可移動，右鍵有更多選項。她在的時候，寵物只回報工作。")).font(.caption).foregroundStyle(muted).fixedSize(horizontal:false,vertical:true)
                    akanePicker("服裝",Stance.outfits,Stance.outfit){c.akane.wear($0)}
                    akanePicker("主動說話",["約 1 分鐘","約 2 分鐘","約 5 分鐘","只回應我"],prefs.object(forKey:"akaneTalk") as? Int ?? 1){prefs.set($0,forKey:"akaneTalk");c.akane.nextTalk=uptime()+Akane.pauses[$0]}
                    akanePicker("大小",["小","中","大"],prefs.object(forKey:"akaneSize") as? Int ?? 1){prefs.set($0,forKey:"akaneSize");c.akane.resize()}
                    prefToggle("在桌面走動","akaneStay",true)
                    prefToggle("空閒時去找寵物互動","akaneAlone",true)
                    prefToggle("用語音說話","akaneVoice")
                    if prefs.bool(forKey:"akaneVoice") {
                        if Language.index != 2 {akanePicker("說話的語言",[Language.name,"日本語"],prefs.bool(forKey:"akaneJapanese") ? 1:0){prefs.set($0==1,forKey:"akaneJapanese");c.akane.hush()}}
                        Text(L(Speech.ready ? "使用緋音自己的聲音，在這台 Mac 上產生。":"尚未安裝緋音的聲音，先用 Mac 內建語音。")).font(.caption).foregroundStyle(muted)
                    }
                    Divider()
                    Text(L("聊天方式")+"： "+(Claude.on ? "Claude":L(c.localChatter ? "本機模型已就緒":"使用本機台詞"))).font(.caption).foregroundStyle(muted)
                    HStack {
                        Button(L("天氣城市…")){if let item=c.menu.find(L("桌面互動與提醒"))?.submenu?.item(withTag:7){c.extra(item)}}
                        Button(L("選擇行事曆…")){c.chooseCalendar()}
                    }
                }.frame(maxWidth:.infinity,alignment:.leading)
            }.padding(18).background(.white,in:RoundedRectangle(cornerRadius:18))
        }
    }
    func akanePicker(_ title:String,_ names:[String],_ value:Int,_ set:@escaping(Int)->Void)->some View {
        VStack(alignment:.leading,spacing:4){
            Text(L(title)).font(.system(size:13,weight:.medium))
            Picker("",selection:Binding(get:{value},set:{set($0);refresh()})){ForEach(names.indices,id:\.self){Text(L(names[$0])).tag($0)}}.pickerStyle(.segmented).labelsHidden()
        }
    }
    var options:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:15){
                Picker(L("語言"),selection:Binding(get:{Language.index},set:{c.language($0);refresh()})){
                    ForEach(Language.names.indices,id: \.self){i in Text(Language.names[i]).tag(i)}
                }.pickerStyle(.segmented)
                HStack {
                    Text(L("桌面與電池")).font(.headline)
                    Spacer()
                    Button(c.recallEnabled ? L("召回全部  ⌃⌥⌘M"):L("召回全部")){c.recallPets()}
                }
                prefToggle("省電模式（使用電池時自動啟用）","eco")
                prefToggle("前景視窗佔滿螢幕時隱藏","hideFullscreen")
                HStack {
                    Menu(c.quietTitle){
                        ForEach(Controller.quietChoices,id: \.1){choice in
                            Button(L(choice.0)){c.setQuiet(choice.1);refresh()}
                        }
                    }.frame(width:205)
                    Text(L("暫停氣泡、工作動畫和音效，保留紀錄")).font(.caption).foregroundStyle(muted)
                }
                Toggle(L("登入 Mac 時啟動 M-01"),isOn:Binding(get:{SMAppService.mainApp.status == .enabled},set:{on in
                    do {
                        if on {try SMAppService.mainApp.register()}else{try SMAppService.mainApp.unregister()}
                        notice=""
                    }catch{notice=error.localizedDescription}
                    refresh()
                })).toggleStyle(.switch).controlSize(.small).disabled(preview)
                if !notice.isEmpty {Text(notice).foregroundStyle(.red).font(.caption)}
                if SMAppService.mainApp.status != .enabled {Button(L("開啟系統登入項目設定")){SMAppService.openSystemSettingsLoginItems()}}
                Text(verbatim:"\(L("主角更新頻率  "))\(c.runtime.fps) FPS  ·  \(L(c.runtime.battery ? "電池":"外接電源"))").font(.caption).foregroundStyle(muted)
                Divider()
                briefOptions
                Divider()
                Text(L("通知與聲音")).font(.headline)
                menuToggle("任務完成通知")
                Picker(L("長任務關心"),selection:Binding(get:{prefs.object(forKey:"careMinutes") as? Int ?? 15},set:{v in
                    prefs.set(v,forKey:"careMinutes");refresh()
                })){
                    Text(L("關閉")).tag(0)
                    ForEach([15,30,45],id: \.self){n in Text(L("執行滿 ")+String(n)+L(" 分鐘")).tag(n)}
                }.frame(width:300)
                menuToggle("偶爾碎念")
                menuToggle("碎念音效")
                HStack {
                    Text(L("音量"))
                    Slider(value:Binding(get:{prefs.object(forKey:"voiceLevel") as? Double ?? 0.29},set:{prefs.set($0,forKey:"voiceLevel");refresh()}),in:0...1)
                    Button(L("試聽")){c.murmur(uptime(),manual:true)}
                }
                Picker(L("碎念間隔"),selection:Binding(get:{prefs.integer(forKey:"chatterSpeed")},set:{v in
                    prefs.set(v,forKey:"chatterSpeed"); for p in c.pets {p.nextHum=uptime()+p.runtime.interval};refresh()
                })){Text(L("約 3 分鐘")).tag(0);Text(L("約 5 分鐘")).tag(1);Text(L("約 10 分鐘")).tag(2)}.pickerStyle(.segmented)
            }.padding(18).frame(maxWidth:.infinity,alignment:.leading).background(.white,in:RoundedRectangle(cornerRadius:18))
        }
    }
}

extension Board {
    func keepDay(_ d:Growth.Day){
        let f=c.bot.friend
        let date=d.date.formatted(.dateTime.year().month().day().locale(Locale(identifier:Language.codes[Language.index])))
        guard let v=Friend.tidy(String((date+" "+d.story).prefix(150))) else{return}
        notice=f.keep(v) ? localized("%@ 記住了「%@」。只存在這台 Mac。",L(f.name),v):L("長期記憶已滿 30 筆，請先刪除不需要的。")
        c.memoryChanged()
    }
    func addMemory(_ f:Friend){
        guard let v=Friend.tidy(fresh) else{notice=L("請輸入 1～150 字。");return}
        guard f.keep(v) else{notice=L("長期記憶已滿 30 筆，請先刪除不需要的。");return}
        notice="";fresh="";c.memoryChanged();refresh()
    }
    func memoryRow(_ f:Friend,_ text:String,_ kept:Bool)->some View {
        MemoryRow(text,kept:kept,save:{draft in
            guard let v=Friend.tidy(draft) else{notice=L("請輸入 1～150 字。");return false}
            guard f.revise(text,v) else{notice=L("已經有相同的記憶。");return false}
            notice="";c.memoryChanged();refresh();return true
        },keep:{
            notice=f.keep(text) ? "":L("長期記憶已滿 30 筆，請先刪除不需要的。")
            c.memoryChanged();refresh()
        },remove:{doomed=text})
    }
    var memories:some View {
        let f=chosen ?? c.bot.friend
        let off=prefs.bool(forKey:"noMemory")
        return ScrollView {
            VStack(alignment:.leading,spacing:11){
                Picker(L("角色"),selection:Binding(get:{f},set:{chosen=$0;notice="";fresh=""})){
                    ForEach(Friend.allCases,id:\.rawValue){Text(L($0.name)).tag($0)}
                }.pickerStyle(.segmented).labelsHidden()
                HStack {
                    TextField(L("新增長期記憶，例如：我喜歡黑咖啡"),text:$fresh).textFieldStyle(.roundedBorder).onSubmit{addMemory(f)}
                    Button(L("新增")){addMemory(f)}.disabled(Friend.tidy(fresh)==nil)
                }
                if !notice.isEmpty {Text(notice).font(.caption).foregroundStyle(.red)}
                Text(L("長期記憶")+"  \(f.kept.count) / \(Friend.keepLimit)").font(.headline)
                if f.kept.isEmpty {Text(L("還沒有長期記憶。")).foregroundStyle(muted)}
                ForEach(f.kept,id:\.self){memoryRow(f,$0,true)}
                Text(L("最近筆記")+"  \(f.notes.count) / 12").font(.headline)
                if f.notes.isEmpty {Text(L("在助理輸入「記住 …」會出現在這裡。")).foregroundStyle(muted)}
                ForEach(f.notes.reversed(),id:\.self){memoryRow(f,$0,false)}
                Text(L("最近筆記滿 12 筆會移除最舊的，長期記憶會一直保留。只存在這台 Mac，請勿存密碼。")).font(.caption).foregroundStyle(muted).fixedSize(horizontal:false,vertical:true)
                Divider()
                prefToggle("讓 AI 使用記憶","noMemory",true)
                Text(L("關閉後記憶仍保留，但不會提供給任何 AI。")).font(.caption).foregroundStyle(muted)
                Group {
                    prefToggle("本機問答與碎念參考角色記憶","localNotes")
                    prefToggle("Claude 問答附上角色記憶","claudeNotes")
                }.disabled(off).opacity(off ? 0.5:1)
            }.padding(3)
        }.alert(L("刪除這筆記憶？"),isPresented:Binding(get:{doomed != nil},set:{if !$0 {doomed=nil}}),presenting:doomed){text in
            Button(L("刪除"),role:.destructive){f.forget(text);c.memoryChanged();refresh()}
            Button(L("取消"),role:.cancel){}
        }message:{Text($0)}
    }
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
                        Text(verbatim:"\(L("一起度過 "))\(g.days)\(L(" 天   ·   今天 +"))\(today?.xp ?? 0) XP").font(.caption)
                    }
                }.padding(.horizontal,16).padding(.vertical,6).foregroundStyle(.white).tint(.cyan).background(navy,in:RoundedRectangle(cornerRadius:18))
                Text(L("每日任務")).font(.headline)
                HStack(spacing:10){
                    Button(today?.water==true ? L("✓ 已喝水"):L("喝水打卡  +10")){c.earn(.water);refresh()}.disabled(today?.water==true)
                    Button(today?.rest==true ? L("✓ 已休息"):L("休息打卡  +10")){c.earn(.rest);refresh()}.disabled(today?.rest==true)
                    Label((today?.replies ?? 0)>0 ? L("已收到今日首則回覆"):L("首次工作回覆  +20"),systemImage:(today?.replies ?? 0)>0 ? "checkmark.circle.fill":"circle").foregroundStyle(accent)
                }
                Text(L("之後每則回覆 +10 XP，摸頭 +2，完成雙寵互動 +5。每 100 XP 升一級。")).font(.caption).foregroundStyle(muted)
                HStack {
                    Text(L("成就與獎勵")).font(.headline)
                    Spacer()
                    Button(L("前往小屋換裝")){page=7}
                }
                VStack(spacing:12){
                    ForEach(g.badges,id:\.title){b in
                        HStack(spacing:10){
                            Image(systemName:b.count>=b.target ? "medal.fill":"lock.fill").foregroundStyle(b.count>=b.target ? Color.orange:muted)
                            Text(L(b.title)).fontWeight(.semibold)
                            Text(L(b.unit)).foregroundStyle(muted)
                            Spacer()
                            Text(String(min(b.count,b.target))+" / "+String(b.target)).monospacedDigit()
                            Text(L(b.reward)).frame(width:100,alignment:.trailing).foregroundStyle(accent)
                        }
                    }
                }.padding(16).background(.white,in:RoundedRectangle(cornerRadius:16))
            }
        }
    }
    var diary:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:12){
                Text(L("寵物日記 · 最近 30 個陪伴日")).font(.headline)
                ForEach(c.growth.diary,id:\.date){d in
                    VStack(alignment:.leading,spacing:8){
                        HStack{
                            Text(d.date.formatted(.dateTime.year().month().day().locale(Locale(identifier:Language.codes[Language.index])))).fontWeight(.bold)
                            Text(d.names.map(L).joined(separator:", ")).foregroundStyle(muted)
                            Spacer()
                            Text("+\(d.xp) XP").foregroundStyle(accent)
                            Button(L("記住這天")){keepDay(d)}
                        }
                        Text(d.story).fixedSize(horizontal:false,vertical:true)
                    }.padding(16).background(.white,in:RoundedRectangle(cornerRadius:16))
                }
                if !notice.isEmpty {Text(notice).font(.caption).foregroundStyle(accent)}
                Text(L("只記陪伴和活動次數，未收錄任務原文、摘要或行事曆標題。")).font(.caption).foregroundStyle(muted)
            }
        }
    }
    func shelf(_ p:Controller,_ gear:[Gear])->some View {
        HStack {
            ForEach(gear,id:\.rawValue){item in
                let open=c.growth.unlocked(item)
                let worn=p.bot.friend.clothes.contains(item)
                let prefix=open ? (worn ? "✓ ":""):"🔒 "
                Button(prefix+L(item.rawValue)){p.wear(item);refresh()}.disabled(!open)
            }
        }
    }
    var surprises:some View {
        HStack {
            prefToggle("小驚喜 · 夢境、裝當機、挖寶、明信片與探班","noWhimsy",true)
            Spacer()
            Button(L("邀請夥伴探班")){c.invite();refresh()}.disabled(!c.canHost)
        }
    }
    // Laid out as a flower: one in the middle, six around it, twelve outside.
    func collection(_ f:Friend)->some View {
        let finds=f.finds
        return VStack(spacing:4) {
            ZStack {
                ForEach(finds.indices,id:\.self){i in
                    let ring=i==0 ? 0.0:i<7 ? 1.0:2.0,slots=ring<2 ? 6.0:12.0
                    let a=Double(i-1)*2*Double.pi/slots
                    Image(systemName:f.hobby.symbol).font(.system(size:16)).foregroundStyle(Color(rgb(Hobby.colors[finds[i]%4])))
                        .offset(x:ring*21*sin(a),y:-ring*21*cos(a))
                }
                if finds.isEmpty {Image(systemName:f.hobby.symbol).font(.system(size:26)).foregroundStyle(muted.opacity(0.3))}
            }.frame(width:112,height:104)
            Text(verbatim:L(f.hobby.name)+" · "+String(finds.count)).font(.caption).foregroundStyle(muted)
        }
    }
    func postcard(_ p:Postcard)->some View {
        let place=Postcard.places[min(p.place,Postcard.places.count-1)],night=place.sky<0x500000
        return VStack(alignment:.leading,spacing:5) {
            ZStack(alignment:.bottom) {
                Color(rgb(place.sky))
                Ellipse().fill(Color(rgb(place.ground))).frame(width:270,height:70).offset(y:28)
                Image(systemName:place.symbol).font(.system(size:30)).foregroundStyle(night ? .yellow:.white).offset(x:-52,y:-52)
                portrait(Friend(rawValue:p.friend) ?? .robot,70).offset(x:28,y:-4)
            }.frame(width:190,height:108).clipShape(RoundedRectangle(cornerRadius:8))
            Text(verbatim:L(place.name).prefix(1).uppercased()+L(place.name).dropFirst()).font(.headline)
            Text(L(place.line)).font(.caption).lineLimit(2,reservesSpace:true).fixedSize(horizontal:false,vertical:true)
            Text(p.date.formatted(.dateTime.month().day().locale(Locale(identifier:Language.codes[Language.index])))).font(.caption2).foregroundStyle(muted)
        }.frame(width:190).padding(10).background(.white,in:RoundedRectangle(cornerRadius:12))
    }
    func roomCard(_ p:Controller)->some View {
        HStack(spacing:15){
            VStack {
                portrait(p.bot.friend,95)
                Button(p.mode == .home ? L("出門漫遊"):L("回小屋休息")){p.goHome();refresh()}
            }
            VStack(alignment:.leading,spacing:9){
                Text(L(p.bot.friend.name)+"  ·  "+L(p.mood.rawValue)).font(.headline)
                Text(p.role).font(.caption).foregroundStyle(muted)
                shelf(p,[.glasses,.scarf,.hat])
                shelf(p,[.pack,.crown])
            }
            Spacer()
            collection(p.bot.friend)
        }.padding(16).background(.white,in:RoundedRectangle(cornerRadius:16))
    }
    var cottage:some View {
        let count=Gear.allCases.filter{c.growth.unlocked($0)}.count
        return ScrollView {
            VStack(alignment:.leading,spacing:14){
                HStack {
                    Text(verbatim:"\(L("收藏櫃 · "))\(count) / \(Gear.allCases.count)").font(.headline)
                    Spacer()
                    Button(L("查看解鎖條件")){journalPage=false;page=6}
                }
                ForEach(c.pets,id:\.role){p in
                    roomCard(p)
                }
                Text(L("明信片")).font(.headline)
                let cards=Postcard.album
                if cards.isEmpty {Text(L("離開四小時以上再回來，牠會帶一張明信片給你。")).font(.caption).foregroundStyle(muted)}
                else {
                    ScrollView(.horizontal){HStack(spacing:12){ForEach(cards,id:\.date){card in postcard(card)}}.padding(.bottom,8)}
                }
                Text(L("點選配件立即穿戴，再點一次卸下。每隻角色記住自己的穿搭。工作時暫時收起配件和小屋。")).font(.caption).foregroundStyle(muted).fixedSize(horizontal:false,vertical:true)
            }
        }
    }
}
