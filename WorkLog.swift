import Foundation

struct WorkLog:Codable {
    struct Run:Codable {
        let source:String
        let end:Date
        let seconds:Double?
        let result:String
        var start:Date {end.addingTimeInterval(-(seconds ?? 0))}
    }
    var rows=[Run]()
    static func since(_ now:Date,_ days:Int)->Date {
        Calendar.current.date(byAdding:.day,value:1-days,to:Calendar.current.startOfDay(for:now))!
    }
    static func load()->WorkLog {
        var log=prefs.data(forKey:"workLog").flatMap{try? JSONDecoder().decode(WorkLog.self,from:$0)} ?? WorkLog()
        log.prune(Date())
        return log
    }
    mutating func prune(_ now:Date){
        let cutoff=Self.since(now,28)
        if rows.contains(where:{$0.end<cutoff}) {
            rows.removeAll{$0.end<cutoff}
            save()
        }
    }
    func save(){prefs.set(try? JSONEncoder().encode(self),forKey:"workLog")}
    mutating func record(_ job:Job,_ kind:String,_ t:Double){
        guard !prefs.bool(forKey:"noWorkLog") else{return}
        let now=Date()
        prune(now)
        rows.append(Run(source:job.source,end:now,seconds:job.started ? max(0,t-job.start):nil,result:kind))
        save()
    }
    func recent(_ now:Date)->[Run] {
        let start=Self.since(now,7)
        return rows.filter{$0.end>=start && $0.end<=now}
    }
    static func duration(_ seconds:Double)->String {
        let s=Int(seconds)
        return String(format:"%02d:%02d:%02d",s/3600,s/60%60,s%60)
    }
    static func totals(_ rows:[Run],from:Date)->(sum:Double,union:Double){
        var sum=0.0,union=0.0,edge=from
        for row in rows.sorted(by:{$0.start<$1.start}){
            let start=max(from,row.start)
            sum+=max(0,row.end.timeIntervalSince(start))
            union+=max(0,row.end.timeIntervalSince(max(start,edge)))
            edge=max(edge,row.end)
        }
        return (sum,union)
    }
    func habit(_ now:Date)->String? {
        let cal=Calendar.current
        let from=Self.since(now,28),today=cal.startOfDay(for:now)
        let history=rows.filter{$0.start>=from && $0.end<today && $0.seconds != nil}
        let days=Set(history.map{cal.startOfDay(for:$0.start)})
        guard days.count>=2 else{return nil}
        let tool=history.filter{$0.source=="Codex"}.count*2 >= history.count ? "Codex":"Claude Code"
        let groups=Dictionary(grouping:history){cal.component(.hour,from:$0.start)/4}
        let h=(groups.keys.sorted().max{groups[$0]!.count<groups[$1]!.count} ?? 0)*4
        return localized("過去 %@ 個工作日常用 %@，最常在 %@ 時開始任務。",String(days.count),tool,String(h)+"–"+String(h+4))
    }
}
