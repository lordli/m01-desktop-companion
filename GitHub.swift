import Cocoa
import SceneKit

// Opt-in pull request notices through the user's own signed-in gh. Tokens are read for each check and never stored.
enum GitHub {
    struct Pull:Identifiable {
        var id="",repo="",number=0,url="",check="",oid="",reviews=[(id:String,state:String)]()
        var ready=false,conflict=false,comments=0,asked=false
        enum Turn:Int {case waiting,yours,trouble}
        var turn:Turn {
            if asked {return .yours}
            if conflict || ["FAILURE","ERROR"].contains(check) || reviews.contains(where:{$0.state=="CHANGES_REQUESTED"}) {return .trouble}
            return ready ? .yours:.waiting
        }
        var name:String {repo+" #"+String(number)}
        // Only ever opens github.com, whatever the reply says.
        var link:URL? {URL(string:url).flatMap{$0.scheme=="https" && $0.host=="github.com" ? $0:nil}}
        init(_ row:[String:Any]){
            id=row["id"] as? String ?? "";number=row["number"] as? Int ?? 0;url=row["url"] as? String ?? ""
            repo=String(((row["repository"] as? [String:Any])?["name"] as? String ?? "").prefix(40))
            ready=row["mergeStateStatus"] as? String=="CLEAN"
            conflict=row["mergeable"] as? String=="CONFLICTING"
            comments=(row["comments"] as? [String:Any])?["totalCount"] as? Int ?? 0
            let commit=(GitHub.nodes(row["commits"]).first?["commit"]) as? [String:Any]
            oid=commit?["oid"] as? String ?? ""
            check=(commit?["statusCheckRollup"] as? [String:Any])?["state"] as? String ?? ""
            reviews=GitHub.nodes(row["latestOpinionatedReviews"]).compactMap{
                guard let id=$0["id"] as? String,let state=$0["state"] as? String,["APPROVED","CHANGES_REQUESTED"].contains(state) else{return nil}
                return (id,state)
            }
        }
    }
    enum Kind:CaseIterable {case passed,failed,review,approved,changes,merged}
    struct News {var kind:Kind,text:String,url:URL?,pull:Pull?=nil}
    // What each account has already been told. Memory only: a restart starts quietly from the current state.
    final class Account {
        var open=[Pull](),wanted=[Pull](),asked=Set<String>(),gone=Set<String>(),first=true
        var checks=[String:String](),reviews=[String:Set<String>](),since=[String:Double]()
        var busy=false
        func digest(_ data:[String:Any],_ t:Double)->[News] {
            guard ["mine","review","merged"].allSatisfy({(data[$0] as? [String:Any])?["nodes"] != nil}) else{return []}
            let now=GitHub.nodes(data["mine"]).map(Pull.init).filter{!$0.id.isEmpty}
            var news=[News]()
            for p in now {
                let settled=["SUCCESS","FAILURE","ERROR"].contains(p.check) ? p.oid+p.check:nil
                if let settled,settled != checks[p.id],!first {
                    if p.check=="SUCCESS" {news.append(News(kind:.passed,text:localized(p.ready ? "%@ 檢查通過了，可以合併。":"%@ 檢查通過了。",p.name),url:p.link))}
                    else {news.append(News(kind:.failed,text:localized("%@ 的檢查沒過。",p.name),url:p.link,pull:p))}
                }
                if let settled {checks[p.id]=settled}
                let fresh=p.reviews.filter{!(reviews[p.id] ?? []).contains($0.id)}
                if !first,!fresh.isEmpty {
                    let changes=fresh.contains{$0.state=="CHANGES_REQUESTED"}
                    news.append(News(kind:changes ? .changes:.approved,text:localized(changes ? "%@ 有人要求修改。":"%@ 被核准了！",p.name),url:p.link))
                }
                reviews[p.id,default:[]].formUnion(p.reviews.map{$0.id})
            }
            let ids=Set(now.map{$0.id})
            gone.formUnion(Set(open.map{$0.id}).subtracting(ids));gone.subtract(ids)
            for row in GitHub.nodes(data["merged"]) {
                let p=Pull(row),at=(row["mergedAt"] as? String).flatMap{ISO8601DateFormatter().date(from:$0)}
                // Merged after the switch was turned on but before the first look still counts.
                guard gone.remove(p.id) != nil || (first && at.map{$0>GitHub.began} == true) else{continue}
                news.append(News(kind:.merged,text:localized("%@ 合併了，辛苦啦！",p.name),url:p.link))
            }
            wanted=GitHub.nodes(data["review"]).map{var p=Pull($0);p.asked=true;return p}
            let new=wanted.filter{!asked.contains($0.id)}
            if !first,let p=new.first {
                news.append(new.count==1 ? News(kind:.review,text:localized("%@ 在等你審查。",p.name),url:p.link):
                    News(kind:.review,text:localized("有 %@ 個 PR 在等你審查。",String(new.count)),url:URL(string:"https://github.com/pulls/review-requested")))
            }
            asked=Set(wanted.map{$0.id})
            // Look every minute while checks run, but not forever for one that is stuck.
            let running=now.filter{["PENDING","EXPECTED"].contains($0.check)}
            since=Dictionary(running.map{($0.oid,since[$0.oid] ?? t)},uniquingKeysWith:{a,_ in a})
            busy=since.values.contains{t-$0<1800}
            open=now;first=false
            return news
        }
    }
    static var live=false,began=Date()
    static var accounts=[String:Account](),queue=[News](),problem="",next=0.0,updated:Date?
    private static var round=0,left=0
    static var on:Bool {prefs.bool(forKey:"github") && (!preview || live)}
    // Both accounts may see the same pull request: one wrote it, the other reviews it.
    static var pulls:[Pull] {
        var seen=Set<String>()
        return accounts.keys.sorted().flatMap{accounts[$0]!.wanted+accounts[$0]!.open}.filter{seen.insert($0.id).inserted}
    }
    static var path:String? {["/opt/homebrew/bin/gh","/usr/local/bin/gh"].first{FileManager.default.isExecutableFile(atPath:$0)}}
    static func reset(){began=Date();round+=1;left=0;next=0;accounts=[:];queue=[];problem="";updated=nil}
    static var status:String {
        if !prefs.bool(forKey:"github") {return L("未啟用")}
        if !problem.isEmpty {return L(problem)}
        guard let updated else{return L("等待第一次查詢")}
        return localized("%@ 個帳號 · %@ 個開啟中的 PR · %@ 更新",String(accounts.count),String(pulls.count),updated.formatted(date:.omitted,time:.shortened))
    }
    static func nodes(_ value:Any?)->[[String:Any]] {((value as? [String:Any])?["nodes"] as? [Any] ?? []).compactMap{$0 as? [String:Any]}}
    static let query="""
    query{
     mine:search(query:"is:pr is:open author:@me archived:false sort:updated-desc",type:ISSUE,first:50){nodes{...on PullRequest{id number url mergeable mergeStateStatus repository{name} comments{totalCount}
      latestOpinionatedReviews(first:20){nodes{id state}} commits(last:1){nodes{commit{oid statusCheckRollup{state}}}}}}}
     review:search(query:"is:pr is:open user-review-requested:@me archived:false",type:ISSUE,first:50){nodes{...on PullRequest{id number url repository{name}}}}
     merged:search(query:"is:pr is:merged author:@me sort:updated-desc",type:ISSUE,first:20){nodes{...on PullRequest{id number url mergedAt repository{name}}}}
    }
    """
    static let reason="query($id:ID!){node(id:$id){...on PullRequest{commits(last:1){nodes{commit{statusCheckRollup{contexts(first:100){nodes{...on CheckRun{conclusion annotations(first:10){nodes{message}}} ...on StatusContext{state}}}}}}}}}}"
    // A job GitHub never found a machine for counts as failed, although nothing ran.
    static func starved(_ data:[String:Any])->Bool {
        let commit=(nodes((data["node"] as? [String:Any])?["commits"]).first?["commit"]) as? [String:Any]
        let failed=nodes((commit?["statusCheckRollup"] as? [String:Any])?["contexts"]).filter{
            ["FAILURE","CANCELLED","TIMED_OUT","STARTUP_FAILURE","ACTION_REQUIRED","ERROR"].contains(($0["conclusion"] ?? $0["state"]) as? String ?? "")
        }
        return !failed.isEmpty && failed.allSatisfy{nodes($0["annotations"]).contains{($0["message"] as? String ?? "").contains("not acquired by Runner")}}
    }
    static func tick(_ t:Double){
        guard on,t>=next,left==0 else{return}
        next=t+120;left=1
        let mine=round
        DispatchQueue.global(qos:.utility).async {
            let (tokens,failure)=signedIn()
            DispatchQueue.main.async {
                guard mine==round,on else{return}
                problem=failure
                left=tokens.count
                accounts=accounts.filter{tokens[$0.key] != nil}
                for (login,token) in tokens {
                    ask(token,query,[:]){data in
                        guard mine==round,on else{return}
                        left-=1
                        guard let data else{problem="暫時連不到 GitHub，稍後再試";return}
                        let account=accounts[login] ?? Account()
                        accounts[login]=account
                        for n in account.digest(data,uptime()) {tell(n,token,mine)}
                        updated=Date()
                        if account.busy {next=min(next,uptime()+60)}
                    }
                }
            }
        }
    }
    private static func tell(_ news:News,_ token:String,_ mine:Int){
        guard news.kind == .failed,let p=news.pull else{queue.append(news);return}
        ask(token,reason,["id":p.id]){data in
            guard mine==round,on else{return}
            var news=news
            if let data,starved(data) {news.text=localized("%@ 沒分到 GitHub 的機器，檢查沒有跑，重跑就好。",p.name)}
            queue.append(news)
        }
    }
    private static func ask(_ token:String,_ query:String,_ variables:[String:Any],_ receive:@escaping([String:Any]?)->Void){
        var request=URLRequest(url:URL(string:"https://api.github.com/graphql")!,timeoutInterval:25)
        request.httpMethod="POST"
        request.setValue("Bearer "+token,forHTTPHeaderField:"Authorization")
        request.setValue("M-01",forHTTPHeaderField:"User-Agent")
        request.httpBody=try? JSONSerialization.data(withJSONObject:["query":query,"variables":variables])
        URLSession(configuration:.ephemeral).dataTask(with:request){data,_,_ in
            let json=(try? JSONSerialization.jsonObject(with:data ?? Data())) as? [String:Any]
            DispatchQueue.main.async {receive(json?["data"] as? [String:Any])}
        }.resume()
    }
    private static func signedIn()->([String:String],String) {
        guard let path else{return ([:],"找不到 gh，請先安裝 GitHub CLI")}
        func run(_ arguments:[String])->Data {
            let proc=Process(),pipe=Pipe()
            proc.executableURL=URL(fileURLWithPath:path)
            proc.arguments=arguments
            // A token in the environment would hide the accounts the user signed in with.
            proc.environment=ProcessInfo.processInfo.environment.filter{!["GH_TOKEN","GITHUB_TOKEN","GH_HOST"].contains($0.key)}
            proc.standardInput=FileHandle.nullDevice
            proc.standardOutput=pipe
            proc.standardError=FileHandle.nullDevice
            guard (try? proc.run()) != nil else{return Data()}
            DispatchQueue.global().asyncAfter(deadline:.now()+20){if proc.isRunning {proc.terminate()}}
            let data=pipe.fileHandleForReading.readDataToEndOfFile()
            proc.waitUntilExit()
            return data
        }
        let hosts=((try? JSONSerialization.jsonObject(with:run(["auth","status","--json","hosts"]))) as? [String:Any])?["hosts"] as? [String:Any]
        var tokens=[String:String]()
        for row in hosts?["github.com"] as? [[String:Any]] ?? [] {
            guard let login=row["login"] as? String else{continue}
            let token=String(decoding:run(["auth","token","--hostname","github.com","--user",login]),as:UTF8.self).trimmingCharacters(in:.whitespacesAndNewlines)
            if !token.isEmpty {tokens[login]=token}
        }
        return (tokens,tokens.isEmpty ? "請在終端機執行 gh auth login":"")
    }
}

extension Playground {
    func buildSigns(_ bot:Bot){
        let green=rgb(0x2eb872),gold=rgb(0xffb826),wood=rgb(0x9a5236),paper=rgb(0xfff6df),red=rgb(0xe0456e)
        func sign(_ kind:GitHub.Kind)->SCNNode {
            let n=SCNNode();n.isHidden=true
            bot.stage.rootNode.addChildNode(n);signs[kind]=n
            return n
        }
        let flag=sign(.passed)
        part(flag,SCNCylinder(radius:0.045,height:1.5),V(),wood)
        part(flag,box(0.8,0.5,0.05,0.02),V(0.42,0.48,0),green)
        for (x,y,h,a) in [(0.32,0.43,0.2,0.75),(0.49,0.5,0.36,-0.65)] as [(CGFloat,CGFloat,CGFloat,CGFloat)] {
            part(flag,SCNCapsule(capRadius:0.035,height:h),V(x,y,0.05)).eulerAngles.z=a
        }
        let glass=sign(.failed)
        part(glass,SCNTorus(ringRadius:0.36,pipeRadius:0.07),V(0,0.35,0),gold).eulerAngles.x = .pi/2
        part(glass,SCNCylinder(radius:0.33,height:0.03),V(0,0.35,0),NSColor(srgbRed:0.75,green:0.92,blue:1,alpha:0.55)).eulerAngles.x = .pi/2
        part(glass,SCNCapsule(capRadius:0.075,height:0.65),V(0,-0.36,0),wood)
        let letter=sign(.review)
        part(letter,box(0.95,0.65,0.08,0.04),V(),paper)
        for x:CGFloat in [-1,1] {part(letter,SCNCapsule(capRadius:0.02,height:0.56),V(x*0.22,0.14,0.05),wood).eulerAngles.z = -x*0.98}
        part(letter,SCNSphere(radius:0.09),V(0,0,0.06),red)
        let stamp=sign(.approved)
        part(stamp,SCNCylinder(radius:0.42,height:0.09),V(),gold).eulerAngles.x = .pi/2
        part(stamp,SCNCapsule(capRadius:0.05,height:0.28),V(-0.13,-0.05,0.07)).eulerAngles.z=0.75
        part(stamp,SCNCapsule(capRadius:0.05,height:0.5),V(0.1,0.03,0.07)).eulerAngles.z = -0.65
        for x:CGFloat in [-1,1] {part(stamp,box(0.17,0.45,0.04,0.02),V(x*0.15,-0.5,-0.03),red).eulerAngles.z=x*0.25}
        let note=sign(.changes)
        part(note,box(0.72,0.85,0.05,0.03),V(),rgb(0xffe37a))
        for i in 0..<3 {part(note,box(i==2 ? 0.28:0.48,0.05,0.02,0.01),V(i==2 ? -0.1:0,0.2-CGFloat(i)*0.19,0.04),wood)}
    }
}

extension Controller {
    // A small tag the pet wears for as long as any pull request is open.
    func setupChip(){
        chip.isOpaque=false;chip.backgroundColor = .clear
        chip.hidesOnDeactivate=false;chip.level = .floating
        chip.collectionBehavior=[.canJoinAllSpaces,.ignoresCycle]
        let card=Card()
        card.wantsLayer=true;card.layer?.cornerRadius=11
        card.layer?.borderWidth=1.5;card.layer?.borderColor=NSColor.white.cgColor
        card.tap={[weak self] in self?.openPulls()}
        chipLabel.font = .monospacedDigitSystemFont(ofSize:12,weight:.bold)
        chipLabel.textColor = .white
        card.addSubview(chipLabel)
        chip.contentView=card
    }
    func openPulls(){
        let list=GitHub.pulls
        if list.count==1,let url=list[0].link {NSWorkspace.shared.open(url)}
        else {openDashboard();runtime.dashboard?.show(self,page:2)}
    }
    func wearChip(){
        let list=GitHub.pulls
        guard !secondary,prefs.bool(forKey:"github"),!list.isEmpty,pet.isVisible,!runtime.quiet else{
            if chip.isVisible {chip.orderOut(nil)}
            return
        }
        let text="PR "+String(list.count)
        if chipLabel.stringValue != text || chip.frame.width<10 {
            chipLabel.stringValue=text
            chipLabel.sizeToFit()
            chipLabel.setFrameOrigin(NSPoint(x:8,y:3.5))
            chip.setContentSize(NSSize(width:chipLabel.frame.width+16,height:22))
        }
        let turn=list.map{$0.turn.rawValue}.max()!
        chip.contentView?.layer?.backgroundColor=[rgb(0x64708a),rgb(0x1f9d5f),rgb(0xd63c4f)][turn].cgColor
        let a=area,f=pet.frame,size=chip.frame.size
        chip.setFrameOrigin(CGPoint(x:min(a.maxX-size.width,max(a.minX,f.midX+f.width*0.2)),y:max(a.minY,f.minY+f.height*0.1)))
        if !chip.isVisible {chip.orderFrontRegardless()}
    }
    // The bubble or the pet leads to whatever the current notice is about.
    func waitingTap()->(()->Void)? {
        if let onTap,until>uptime() {return onTap}
        guard let job=tasks.running.first(where:{$0.phase == .ask}) else{return nil}
        return {[weak self] in self?.jump(job)}
    }
    @discardableResult func tap()->Bool {
        guard let go=waitingTap() else{return false}
        runtime.tapped=uptime()
        until=0;onTap=nil
        go()
        return true
    }
    func announce(_ news:GitHub.News,_ t:Double){
        runtime.sign=news.kind
        guard news.kind == .merged,primary.jobs.isEmpty else{return}
        for c in pets where c.mode != .sleep {c.cheer=t+1.6}
        // Pets already strolling meet for a high five; nobody is called away from where the user put them.
        if partner != nil,!prefs.bool(forKey:"noSocial"),pets.allSatisfy({$0.mode == .roam}) {play.requested = .five;runtime.nextMeeting=t}
    }
    func holdSign(_ t:Double){
        guard let sign=runtime.holding ? play.card:runtime.sign.flatMap({play.signs[$0]}) else{return}
        guard until>t,showingAlert,tasks.active.isEmpty,!motion.active,bot.grab==nil,mode != .home,runtime.meetSide==0,play.action==nil else{return}
        let rise=min(1,max(0,(until-t)*3))
        if let arm=bot.arms.last {arm.isHidden=false;arm.eulerAngles.z=1.75+0.08*sin(t*4)}
        sign.isHidden=false
        sign.scale=V(rise,rise,rise)
        sign.position=V(1.55,0.15+0.05*sin(t*4),1.05)
        sign.eulerAngles=V(0,-0.15,0.08*sin(t*4)-0.1)
    }
}
