import Foundation

enum Gear:String,CaseIterable {
    case glasses="圓框眼鏡", scarf="莓果圍巾", hat="新手帽", pack="閃電背包", crown="金色皇冠"
}

struct Growth:Codable {
    enum Event {case visit,reply,pat,duo(Duo,Friend),water,rest,home}
    struct Day:Codable {
        let date:Date
        var replies=0,pats=0,games=0,xp=0
        var water=false,rest=false
        var names=[String](),moments=[String](),activities=[String]()
        var story:String {
            var lines=[String]()
            if replies>0 {lines.append(localized("我陪你等到了 %@ 則工作回覆。",String(replies)))}
            if pats>0 {lines.append(localized("被摸了 %@ 次頭，今天很幸福！",String(pats)))}
            if games>0 {lines.append(localized("今天和夥伴玩了 %@ 回，一起%@。",String(games),activities.map(L).joined(separator:", ")))}
            if water && rest {lines.append(L("你記得喝水，也給自己留了休息時間。"))}
            else if water {lines.append(L("一起補充了水分。"))}
            else if rest {lines.append(L("今天有好好休息。"))}
            if lines.isEmpty {lines.append(L("今天又見面了，陪你慢慢開始。"))}
            let events=moments.map{event -> String in
                if event.hasPrefix("升到 ") {return L("升到 ")+event.dropFirst(3)}
                if event.hasSuffix(" 回小屋歇了一會兒。") {
                    return localized("%@ 回小屋歇了一會兒。",L(String(event.prefix(while:{$0 != " "}))))
                }
                if event.hasPrefix("獲得「"),event.hasSuffix("。") {
                    let parts=event.dropFirst(3).dropLast().components(separatedBy:"」，解鎖")
                    if parts.count==2 {return localized("獲得「%@」，解鎖%@。",L(parts[0]),L(parts[1]))}
                }
                return event
            }
            return (lines+events).joined(separator:" ")
        }
    }
    var xp=0,replies=0,games=0,days=0
    var diary=[Day]()
    var level:Int {1+xp/100}
    var badges:[(title:String,unit:String,count:Int,target:Int,reward:String)] {
        [("初次見面","回覆",replies,1,Gear.hat.rawValue),("效率達人","回覆",replies,100,Gear.pack.rawValue),
         ("最佳拍檔","雙寵互動",games,50,"雙人歡呼"),("朝夕相伴","陪伴天數",days,30,"摸頭愛心"),("傳奇夥伴","等級",level,30,Gear.crown.rawValue)]
    }
    func unlocked(_ gear:Gear)->Bool {
        guard let badge=badges.first(where:{$0.reward==gear.rawValue}) else{return true}
        return badge.count>=badge.target
    }
    static func load()->Growth {
        prefs.data(forKey:"growth33").flatMap{try? JSONDecoder().decode(Growth.self,from:$0)} ?? Growth()
    }
    mutating func earn(_ event:Event,_ friend:Friend,now:Date=Date()){
        let date=Calendar.current.startOfDay(for:now)
        let old=badges,previous=level
        if diary.first?.date != date {
            if let i=diary.firstIndex(where:{$0.date==date}) {let d=diary.remove(at:i);diary.insert(d,at:0)}
            else {
                diary.insert(Day(date:date),at:0)
                days+=1
                if diary.count>30 {diary.removeLast()}
            }
        }
        var d=diary[0]
        if !d.names.contains(friend.name) {d.names.append(friend.name)}
        let points:Int
        switch event {
        case .visit:points=0
        case .reply:
            replies+=1;d.replies+=1
            points=d.replies==1 ? 20:10
        case .pat:d.pats+=1;points=2
        case .duo(let game,let other):
            games+=1;d.games+=1;points=5
            if !d.names.contains(other.name) {d.names.append(other.name)}
            let action=game == .rest ? "睡覺":game.rawValue
            if !d.activities.contains(action) {d.activities.append(action)}
        case .water:points=d.water ? 0:10;d.water=true
        case .rest:points=d.rest ? 0:10;d.rest=true
        case .home:
            points=0
            let line=friend.name+" 回小屋歇了一會兒。"
            if !d.moments.contains(line) {d.moments.append(line)}
        }
        xp+=points;d.xp+=points
        if level>previous {d.moments.append("升到 Lv.\(level)！")}
        for (before,after) in zip(old,badges) where before.count<after.target && after.count>=after.target {
            d.moments.append("獲得「"+after.title+"」，解鎖"+after.reward+"。")
        }
        diary[0]=d
    }
}

extension Controller {
    func earn(_ event:Growth.Event) {
        let root=primary
        switch event {
        case .visit,.water,.rest:feel(.visit)
        case .pat:feel(.pat)
        case .reply:feel(.reply)
        case .duo(let game,_):for p in root.pets {p.feel(game == .rest ? .nap:.duo)}
        case .home:break
        }
        let old=root.growth.level
        root.growth.earn(event,bot.friend)
        prefs.set(try? JSONEncoder().encode(root.growth),forKey:"growth33")
        if old<root.growth.level && !runtime.quiet && tasks.active.isEmpty {cheer=uptime()+0.8}
    }
    func wear(_ gear:Gear){
        guard primary.growth.unlocked(gear) else{return}
        let f=bot.friend
        var clothes=f.clothes
        if clothes.contains(gear) {clothes.remove(gear)}
        else {
            if gear == .hat {clothes.remove(.crown)}
            if gear == .crown {clothes.remove(.hat)}
            clothes.insert(gear)
        }
        prefs.set(clothes.map{$0.rawValue},forKey:"wear."+f.name)
        for c in primary.pets where c.bot.friend==f {c.bot.outfit(clothes)}
    }
    @objc func goHome(){
        if mode == .home {mode = .roam;nextWalk=0;return}
        if runtime.meetSide != 0 {primary.endMeeting(uptime())}
        motion.reset();play.action=nil
        mode = .home
        earn(.home)
    }
}
extension Friend {
    var clothes:Set<Gear> {Set((prefs.stringArray(forKey:"wear."+name) ?? []).compactMap(Gear.init(rawValue:)))}
}
