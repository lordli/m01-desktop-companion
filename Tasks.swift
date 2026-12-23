import Cocoa
import Darwin

enum Phase:String {
    case start = "處理中", edit = "編輯中", ask = "等你確認", error = "出錯", interrupt = "已中斷"
}
struct Job: Identifiable {
    var id:String
    var source:String
    var phase:Phase
    var start:Double
    var expiry:Double
    var host:String?
    var started=false
    var warned = false
    var awaitingSince:Double?
    var edits=0
    var recap=""
    var label:String {
        guard id != source else{return source}
        let code=id.suffix(5).uppercased()
        guard let name=Tasks.projects[id] else{return source+" · "+code}
        // Two sessions in the same folder still need the code to tell them apart.
        return source+" · "+name+(Tasks.projects.values.filter{$0==name}.count>1 ? " "+code:"")
    }
    var running:Bool { phase != .interrupt && phase != .error }
    func elapsed(_ t:Double)->String {
        // A hair of slack, or rounding turns an exact 7 seconds into 6.
        let n = max(0,Int(t-start+0.001))
        return String(format:"%02d:%02d",n/60,n%60)
    }
}
struct Entry:Identifiable,Codable {
    var id = UUID()
    var date = Date()
    var title:String
    var kind:String
}
final class Journal {
    var rows:[Entry] = (prefs.data(forKey:"journal").flatMap {try? JSONDecoder().decode([Entry].self,from:$0)}) ?? []
    func append(_ title:String, _ kind:String) {
        rows.insert(Entry(title:title,kind:kind),at:0)
        if rows.count>100 {rows.removeLast()}
        prefs.set(try? JSONEncoder().encode(rows),forKey:"journal")
    }
    func clear(){rows=[];prefs.removeObject(forKey:"journal")}
    func count(_ kind:String)->Int {
        let k="daily."+kind
        return prefs.string(forKey:k+".date") == dateKey ? prefs.integer(forKey:k):0
    }
    var dateKey:String {String(Int(Calendar.current.startOfDay(for:Date()).timeIntervalSince1970))}
    func add(_ kind:String) {
        let n = count(kind)+1, k="daily."+kind
        prefs.set(n,forKey:k);prefs.set(dateKey,forKey:k+".date")
    }
}
final class Tasks {
    static var projects=[String:String]()
    let names = ["Codex","Claude Code"]
    struct Notice {
        let text:String
        var source:String? = nil
        var done=false
        var recap=""
        var waiting:UUID?
        var fallbackAt=0.0
        var job:Job?
    }
    var spoke:Job?   // The job behind the line just returned by take or care.
    var pending = [Notice]()
    func message(_ text:String){pending.append(Notice(text:text))}
    var tokens = [Int32]()
    var enabled = !prefs.bool(forKey:"tasksMuted")
    var active = [String:Job]()
    var route:((String,String,String?,Int32,[String],String?)->Void)?
    var lastDone = false
    var sessionSeen = false
    var lastJob:Job?
    private var observer:NSObjectProtocol?
    private var legacy = [String:[UUID]]()
    private var richer = [String:[Double]]()
    // Match a pair of legacy and session-aware messages in either arrival order.
    func ingest(_ source:String,_ suffix:String,id:String?=nil,parent:Int32=0,child:Bool=false,topics:[String]=[],reply:String?=nil){
        guard enabled else{return}
        let key=source+suffix
        richer[key] = richer[key,default:[]].filter{$0>uptime()}
        if let id {
            sessionSeen = true
            if legacy[key,default:[]].isEmpty { richer[key,default:[]].append(uptime()+2) }
            else {legacy[key]?.removeFirst()}
            if !child {route?(source,suffix,id,parent,topics,reply)}
        } else if !richer[key,default:[]].isEmpty { richer[key]?.removeFirst() }
        else {
            let id=UUID()
            legacy[key,default:[]].append(id)
            DispatchQueue.main.asyncAfter(deadline:.now()+0.45){[weak self] in
                guard let self,let i=self.legacy[key]?.firstIndex(of:id) else{return}
                self.legacy[key]?.remove(at:i)
                if self.enabled {self.route?(source,suffix,nil,0,[],nil)}
            }
        }
    }
    private var localListeners=[DispatchSourceRead]()
    func listenLocal(){
        localListeners.forEach{$0.cancel()}
        localListeners=[]
        guard enabled,!preview else{return}
        listen(on:"project.sock"){[weak self] in self?.readProject($0)}
        guard !prefs.bool(forKey:"noRecap"),!prefs.bool(forKey:"noLocalAI"),LocalAI.engine != nil else{return}
        listen(on:"recap.sock"){[weak self] in self?.readPacket($0)}
    }
    private func listen(on name:String,_ receive:@escaping(String)->Void){
        let fd=m01Recap(LocalAI.folder,name,nil)
        guard fd>=0 else{return}
        let source=DispatchSource.makeReadSource(fileDescriptor:fd,queue:.main)
        source.setEventHandler{
            var bytes=[UInt8](repeating:0,count:2048)
            let n=recv(fd,&bytes,2048,MSG_DONTWAIT)
            guard n>0,n<2048 else{return}
            receive(String(decoding:bytes.prefix(n),as:UTF8.self))
        }
        source.setCancelHandler{close(fd)}
        source.resume()
        localListeners.append(source)
    }
    func readProject(_ packet:String){
        let parts=packet.split(separator:"\n",omittingEmptySubsequences:false).map(String.init)
        guard parts.count==3,["codex","claude"].contains(parts[0]),parts[1].count==16,parts[1].allSatisfy({$0.isHexDigit}),
              (1...24).contains(parts[2].count) else{return}
        Self.projects[(parts[0]=="codex" ? "Codex-":"Claude Code-")+parts[1]]=parts[2]
    }
    func readPacket(_ packet:String){
        let parts=packet.split(separator:"\n",maxSplits:3,omittingEmptySubsequences:false).map(String.init)
        guard parts.count==4,["codex","claude"].contains(parts[0]),parts[1].count==16,parts[1].allSatisfy({$0.isHexDigit}),
              let pid=Int32(parts[2]),pid>0 else{return}
        ingest(parts[0]=="codex" ? "Codex":"Claude Code","",id:parts[1],parent:pid,topics:Topic.labels(parts[3]),reply:parts[3])
    }
    func listen(test:Bool){
        if !test {listenLocal()}
        let channel=test ? "local.desktop.m01.sessions.test":"local.desktop.m01.sessions"
        observer=DistributedNotificationCenter.default().addObserver(forName:Notification.Name(channel),object:nil,queue:.main){[weak self] msg in
            guard let self,let s=msg.object as? String,["claude","codex"].contains(s),
                let data=msg.userInfo,let id=data["session"] as? String,id.count==16,id.allSatisfy({$0.isHexDigit}),
                let e=data["event"] as? String,["done","start","edit","ask","resume","error","interrupt"].contains(e) else{return}
            self.ingest(s=="codex" ? "Codex":"Claude Code",e=="done" ? "":"."+e,id:id,parent:(data["parent"] as? NSNumber)?.int32Value ?? 0,child:data["child"] as? Bool ?? false,topics:Topic.validated(data["topics"]))
        }
        for (i,source) in ["codex","claude"].enumerated(){
            for suffix in ["",".start",".ask",".resume",".interrupt",".error",".edit"] {
                var token:Int32 = 0
                let key = "local.desktop.m01."+(test ? "test." : "")+source+suffix
                let result = notify_register_dispatch(key,&token,.main){[weak self] _ in
                    guard let self else{return}
                    self.ingest(self.names[i],suffix)
                }
                if result == 0 {tokens.append(token)}
            }
        }
    }
    var running:[Job] {active.values.filter{$0.running}.sorted{$0.start<$1.start}}
    @discardableResult func receive(_ source:String,_ suffix:String,_ time:Double,id:String?=nil,host:String?=nil,topics:[String]=[])->Job {
        var key = id.map{source+"-"+$0} ?? source
        // During gradual migration, bridge an anonymous legacy turn only if unambiguous.
        let same = running.filter{$0.source==source}
        if same.count==1 && suffix != ".start" {
            if id==nil {key=same[0].id}
            else if same[0].id==source && active[key]==nil {
                var migrated=active.removeValue(forKey:source)!
                migrated.id=key
                active[key]=migrated
            }
        }
        var job = active[key] ?? Job(id:key,source:source,phase:.start,start:time,expiry:time+3600,host:host)
        job.expiry=time+3600
        if let host {job.host=host}
        if suffix != ".ask" {job.awaitingSince=nil}
        switch suffix {
        case ".start": job.phase = .start; job.start=time;job.started=true;job.warned=false;job.edits=0
        case ".edit": job.phase = .edit;job.edits+=1
        case ".resume":
            guard active[key] != nil else{return job}
            job.phase = .start
        case ".ask": job.phase = .ask;job.awaitingSince=time
        case ".error",".interrupt":
            let failed = suffix == ".error"
            job.phase = failed ? .error : .interrupt
            job.expiry=time+8
            pending.append(Notice(text:job.label+" "+L(failed ? "發生錯誤，請查看。" : "已中斷。"),source:source,job:job))
        default:
            if !prefs.bool(forKey:"noRecap") {
                var parts=[String]()
                if !topics.isEmpty {parts.append(L("提到")+topics.map(L).joined(separator:", "))}
                if job.edits>0 {parts.append(localized("編輯請求 %@ 次",String(job.edits)))}
                if active[key] != nil {parts.append(job.elapsed(time))}
                job.recap=parts.joined(separator:" · ")
            }
            active[key]=nil
            pending.append(Notice(text:job.label,source:source,done:true,recap:job.recap,job:job))
            lastJob=job
            return job
        }
        active[key]=job
        lastJob=job
        return job
    }
    func focus(_ t:Double)->Job? {
        for id in active.keys where active[id]!.expiry<=t {active[id]=nil;Self.projects[id]=nil}
        for p in [Phase.ask,.error,.interrupt,.edit,.start] {
            if let j=active.values.filter({$0.phase==p}).min(by:{$0.start<$1.start}) {return j}
        }
        return nil
    }
    func phase(_ t:Double)->(String,Phase)? {focus(t).map{($0.source,$0.phase)}}
    func care(_ t:Double,minutes:Int,friend:Friend)->String? {
        if !prefs.bool(forKey:"noSmartCare"),let job=running.first(where:{
            $0.phase == .ask && $0.expiry>t && t-($0.awaitingSince ?? t)>=120
        }){
            active[job.id]?.awaitingSince=nil
            spoke=job
            return job.label+L(" 兩分鐘前要求授權。若已允許可以忽略，否則請看一下。")
        }
        guard minutes>0,let job=running.first(where:{
            !$0.warned && $0.phase != .ask && t-$0.start>=Double(minutes*60) && $0.expiry>t
        }) else{return nil}
        active[job.id]?.warned=true
        spoke=job
        let prompt=["要看看進度嗎？","伸個懶腰再看看喵？","先喝口水，好嗎？","休息一首歌的時間吧！","要不要散個步？","歇一會兒吧。","看看探險進度嗎？"][friend.rawValue]
        return job.label+localized(" 已跑 %@ 分鐘，",String(Int((t-job.start)/60)))+L(prompt)
    }
    func take(_ f:Friend = .robot)->String? {
        guard enabled,!pending.isEmpty else{return nil}
        if pending[0].waiting != nil && uptime()<pending[0].fallbackAt {return nil}
        let first = pending.removeFirst()
        lastDone = first.done
        spoke=first.job
        if !lastDone {return first.text}
        let voice = [" 回覆好了，請查收！"," 回好了喵，換你啦。"," 有回覆囉，慢慢看。"," 回覆到站，輪到你了！"," 汪！回覆送到。"," 有新回覆，慢慢看。"," 吼！帶回新消息了！"][f.rawValue]
        return first.text + " " + L(String(voice.dropFirst())) + (first.recap.isEmpty ? "":"\n"+first.recap)
    }
    deinit { if let observer {DistributedNotificationCenter.default().removeObserver(observer)}; for token in tokens {notify_cancel(token)} }
}
extension Controller {
    func setupFriends(){
        let choices = menu.addItem(withTitle:"切換角色",action:nil,keyEquivalent:"")
        choices.submenu = friends
        for f in Friend.allCases {
            let item = friends.addItem(withTitle:f.label,action:#selector(selectFriend(_:)),keyEquivalent:"")
            item.target = self
            item.tag = f.rawValue
        }
        changeFriend(Friend(rawValue:prefs.object(forKey:friendKey) as? Int ?? (secondary ? 1 : 0)) ?? .robot)
        if secondary {return}
        setupExtras()
        let toggle = menu.addItem(withTitle:"任務完成通知",action:#selector(toggleTasks(_:)),keyEquivalent:"")
        toggle.target = self
        toggle.state = tasks.enabled ? .on : .off
        menu.addItem(withTitle:"測試任務通知",action:#selector(testTasks),keyEquivalent:"").target = self
        menu.addItem(.separator())
    }
    @objc func selectFriend(_ item:NSMenuItem){
        guard let f = Friend(rawValue:item.tag) else{return}
        changeFriend(f)
        earn(.visit)
        greet()
        prefs.set(f.rawValue,forKey:friendKey)
    }
    func changeFriend(_ f:Friend){
        if runtime.meetSide != 0 {primary.endMeeting(uptime())}
        bot.dress(f)
        bot.outfit(f.clothes)
        for item in friends.items {item.state = item.tag == f.rawValue ? .on : .off}
        panel.title = L(f.name)+"  ·  "+L("桌面夥伴")
    }
    @objc func toggleTasks(_ item:NSMenuItem){
        tasks.enabled.toggle()
        for c in [self,partner].compactMap({$0}) {
            c.tasks.enabled = tasks.enabled
            c.tasks.pending.removeAll()
            c.tasks.active.removeAll()
        }
        tasks.listenLocal()
        item.state = tasks.enabled ? .on : .off
        prefs.set(!tasks.enabled,forKey:"tasksMuted")
    }
    @objc func testTasks(){
        guard tasks.enabled else {NSSound.beep();return}
        pet.orderFrontRegardless()
        if mode == .sleep {mode = .stay}
        tasks.pending.append(Tasks.Notice(text:L("測試任務"),done:true))
    }
}
