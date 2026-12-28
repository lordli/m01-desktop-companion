import Cocoa
import EventKit

extension Controller {
    func agenda(_ now:Date)->[String]? {
        guard calendarOn,EKEventStore.authorizationStatus(for:.event) == .fullAccess else{return nil}
        let selected=events.calendars(for:.event).filter{matches(selection,$0.source.sourceIdentifier,$0.calendarIdentifier)}
        guard !selected.isEmpty,let end=Calendar.current.dateInterval(of:.day,for:now)?.end else{return nil}
        let query=events.predicateForEvents(withStart:now,end:end,calendars:selected)
        return events.events(matching:query).filter{
            ($0.isAllDay || $0.startDate>=now) && $0.status != .canceled &&
            $0.attendees?.contains(where:{$0.isCurrentUser && $0.participantStatus == .declined}) != true
        }.sorted{$0.startDate<$1.startDate}.map{
            ($0.isAllDay ? L("全天"):$0.startDate.formatted(Date.FormatStyle(date:.omitted,time:.shortened,locale:Language.index==2 ? Locale(identifier:"ja_JP"):.autoupdatingCurrent)))+"  "+($0.title ?? L("行程"))
        }
    }
    func enableTodos(_ enabled:Bool){
        prefs.set(false,forKey:"morningTodos")
        if enabled {
            events.requestFullAccessToReminders {ok,_ in
                DispatchQueue.main.async {
                    prefs.set(ok,forKey:"morningTodos")
                    if !ok {
                        let alert=NSAlert()
                        alert.messageText=L("無法讀取提醒事項")
                        alert.informativeText=L("請在系統設定 → 隱私權與安全性 → 提醒事項允許 M-01。")
                        alert.runModal()
                    }
                }
            }
        }
    }
    func todayTodos(_ receive:@escaping ([String]?)->Void){
        guard prefs.bool(forKey:"morningTodos"),EKEventStore.authorizationStatus(for:.reminder) == .fullAccess,
              let day=Calendar.current.dateInterval(of:.day,for:Date()) else{receive(nil);return}
        let query=events.predicateForIncompleteReminders(withDueDateStarting:nil,ending:day.end,calendars:nil)
        events.fetchReminders(matching:query){items in
            let rows=items?.compactMap{item->(Date,String)? in
                guard let due=item.dueDateComponents.flatMap({Calendar.current.date(from:$0)}),due<day.end else{return nil}
                return (due,(due<day.start ? L("逾期 · "):"")+(item.title ?? L("待辦")))
            }.sorted{$0.0<$1.0}.map{$0.1}
            DispatchQueue.main.async {receive(prefs.bool(forKey:"morningTodos") ? rows:nil)}
        }
    }
    static func brief(weather:String,agenda:[String]?,todos:[String]?,compact:Bool)->String {
        var lines=[compact ? L("早安！今天的安排"):L("今日簡報")]
        lines.append(weather.isEmpty ? L("天氣 · 尚無資料"):String(weather.prefix(42)))
        for (name,items) in [(L("行程"),agenda),(L("待辦"),todos)] {
            guard let items else {lines.append(name+L(" · 未啟用或無法讀取"));continue}
            let count=name+" "+String(items.count)+L(" 項")
            if compact {
                let first=items.first?.split(whereSeparator:{$0.isWhitespace}).joined(separator:" ") ?? ""
                lines.append(count+(first.isEmpty ? "":" · "+String(first.prefix(24))+(first.count>24 ? "…":"")))
            }else{
                lines.append("\n"+count)
                lines+=items
            }
        }
        return lines.joined(separator:"\n")
    }
    func showBrief(){
        guard !busy else{show();return}
        show()
        busy=true
        answer.string=L("正在整理今日簡報…")
        todayTodos{[weak self] todos in
            guard let self else{return}
            self.busy=false
            self.answer.string=Controller.brief(weather:self.life.freshWeather,agenda:self.agenda(Date()),todos:todos,compact:false)
            self.answer.scrollToBeginningOfDocument(nil)
        }
    }
    static func morningDue(hour:Int,alreadyShown:Bool)->Bool {
        (8..<12).contains(hour) && !alreadyShown && !prefs.bool(forKey:"noMorning")
    }
    func morning(_ t:Double)->String? {
        guard !preview,t>=life.nextBrief else{return nil}
        let today=life.day
        guard Controller.morningDue(hour:Calendar.current.component(.hour,from:Date()),alreadyShown:prefs.string(forKey:"briefDay")==today) else{
            life.nextBrief=t+30
            life.prepared=nil
            return nil
        }
        if let ready=life.prepared,ready.day==today,t-ready.time<60 {
            life.prepared=nil
            prefs.set(today,forKey:"briefDay")
            let todos=prefs.bool(forKey:"morningTodos") ? ready.todos:nil,late=L("逾期 · ")
            return Language.both{
                Controller.brief(weather:life.freshWeather,agenda:agenda(Date()),todos:todos?.map{$0.hasPrefix(late) ? L("逾期 · ")+$0.dropFirst(late.count):$0},compact:true)
            }
        }
        life.nextBrief=t+60
        todayTodos{[weak self] todos in
            self?.life.prepared=(today,uptime(),todos)
            self?.life.nextBrief=0
        }
        return nil
    }
}
