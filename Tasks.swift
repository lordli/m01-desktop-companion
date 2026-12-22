import Cocoa
import Darwin

enum Phase:String {
    case start = "處理中", edit = "編輯中", ask = "等你確認", error = "出錯", interrupt = "已中斷"
}
final class Tasks {
    let names = ["Codex","Claude Code"]
    var pending = [String]()
    var tokens = [Int32]()
    var enabled = !UserDefaults.standard.bool(forKey:"tasksMuted")
    var active = [String:(Phase,Double)]()
    var route:((String,String)->Void)?
    var lastDone = false
    func listen(test:Bool){
        for (i,source) in ["codex","claude"].enumerated(){
            for suffix in ["",".start",".ask",".resume",".interrupt",".error",".edit"] {
                var token:Int32 = 0
                let key = "local.desktop.m01."+(test ? "test." : "")+source+suffix
                let result = notify_register_dispatch(key,&token,.main){[weak self] _ in
                    guard let self,self.enabled else{return}
                    self.route?(self.names[i],suffix)
                }
                if result == 0 {tokens.append(token)}
            }
        }
    }
    func receive(_ source:String,_ suffix:String,_ time:Double) {
        let prev = active[source]?.0
        switch suffix {
        case ".start": active[source] = (.start,time+3600)
        case ".edit": active[source] = (.edit,time+3600)
        case ".resume":
            if let prev { active[source] = (prev == .ask ? .start : prev,time+3600) }
        case ".ask": active[source] = (.ask,time+900)
        case ".error",".interrupt":
            let failed = suffix == ".error"
            active[source] = (failed ? .error : .interrupt,time+8)
            pending.append(source+(failed ? " 發生錯誤，請查看。" : " 已中斷。"))
        default:
            active[source] = nil
            pending.append(source)
        }
    }
    func phase(_ t:Double)->(String,Phase)? {
        active = active.filter{$0.value.1>t}
        for p in [Phase.ask,.error,.interrupt,.edit,.start] {
            if let n = names.first(where:{active[$0]?.0 == p}) {return (n,p)}
        }
        return nil
    }
    func take(_ f:Friend = .robot)->String? {
        guard enabled,!pending.isEmpty else{return nil}
        let first = pending.removeFirst()
        lastDone = names.contains(first) || first == "測試任務"
        if !lastDone {return first}
        let count = pending.filter{$0 == first}.count + 1
        pending.removeAll{$0 == first}
        let voice = [" 回覆好了，請查收！"," 回好了喵，換你啦。"," 有回覆囉，慢慢看。"," 回覆到站，輪到你了！"][f.rawValue]
        return first + (count == 1 ? voice : " 有 "+String(count)+" 則新回覆！")
    }
    deinit { for token in tokens {notify_cancel(token)} }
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
        changeFriend(Friend(rawValue:UserDefaults.standard.object(forKey:friendKey) as? Int ?? (secondary ? 1 : 0)) ?? .robot)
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
        UserDefaults.standard.set(f.rawValue,forKey:friendKey)
    }
    func changeFriend(_ f:Friend){
        bot.dress(f)
        for item in friends.items {item.state = item.tag == f.rawValue ? .on : .off}
        panel.title = f.name+"  ·  桌面夥伴"
    }
    @objc func toggleTasks(_ item:NSMenuItem){
        tasks.enabled.toggle()
        for c in [self,partner].compactMap({$0}) {
            c.tasks.enabled = tasks.enabled
            c.tasks.pending.removeAll()
            c.tasks.active.removeAll()
        }
        item.state = tasks.enabled ? .on : .off
        UserDefaults.standard.set(!tasks.enabled,forKey:"tasksMuted")
    }
    @objc func testTasks(){
        guard tasks.enabled else {NSSound.beep();return}
        pet.orderFrontRegardless()
        if mode == "睡覺" {mode = "停留"}
        tasks.pending.append("測試任務")
        until = 0
    }
}
