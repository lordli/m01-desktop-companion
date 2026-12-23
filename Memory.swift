import SwiftUI

// Per-pet memories. Recent notes roll over after twelve; kept ones stay until the user removes them.
extension Friend {
    static let keepLimit=30
    var noteKey:String {"notes."+name}
    var keepKey:String {"keep."+name}
    var notes:[String] {prefs.stringArray(forKey:noteKey) ?? []}
    var kept:[String] {prefs.stringArray(forKey:keepKey) ?? []}
    static func tidy(_ text:String)->String? {
        let v=text.split(whereSeparator:{$0.isNewline}).joined(separator:" ").trimmingCharacters(in:.whitespaces)
        return (1...150).contains(v.count) ? v:nil
    }
    func note(_ v:String){
        guard !kept.contains(v) else{return}
        prefs.set(Array((notes.filter{$0 != v}+[v]).suffix(12)),forKey:noteKey)
    }
    // A full list refuses instead of silently dropping something the user chose to keep.
    func keep(_ v:String)->Bool {
        guard !kept.contains(v) else{return true}
        guard kept.count<Friend.keepLimit else{return false}
        prefs.set(kept+[v],forKey:keepKey)
        prefs.set(notes.filter{$0 != v},forKey:noteKey)
        return true
    }
    func forget(_ v:String){
        prefs.set(kept.filter{$0 != v},forKey:keepKey)
        prefs.set(notes.filter{$0 != v},forKey:noteKey)
    }
    func revise(_ old:String,_ new:String)->Bool {
        guard !(kept+notes).contains(new) else{return false}
        prefs.set(kept.map{$0==old ? new:$0},forKey:keepKey)
        prefs.set(notes.map{$0==old ? new:$0},forKey:noteKey)
        return true
    }
    // The only way memories reach a prompt: the master switch and that engine's own consent must both be on.
    func recall(_ consent:String)->[String] {
        prefs.bool(forKey:"noMemory") || !prefs.bool(forKey:consent) ? []:kept+notes
    }
    // The small local model copes with a few lines, so pick those sharing the most letter pairs with the question.
    func related(_ q:String,_ limit:Int)->[String] {
        func pairs(_ s:String)->Set<String> {let a=Array(s.lowercased());return Set(zip(a,a.dropFirst()).map{String([$0,$1])})}
        let asked=pairs(q)
        return Array(recall("localNotes").enumerated().map{(score:pairs($1).intersection(asked).count,at:$0,text:$1)}
            .sorted{($0.score,$0.at)>($1.score,$1.at)}.prefix(limit).map{$0.text})
    }
    func memory(_ text:String)->String? {
        if text == "我的記憶" {
            return kept.isEmpty && notes.isEmpty ? L("還沒記下事情。試試「記住 我喜歡咖啡」。"):(kept.map{"★ "+$0}+notes).joined(separator:"\n")
        }
        if text == "清除記憶" {
            prefs.removeObject(forKey:noteKey);prefs.removeObject(forKey:keepKey)
            return localized("%@ 的筆記已清除。",L(name))
        }
        if text.hasPrefix("忘記 ") {
            let word=text.dropFirst(3).trimmingCharacters(in:.whitespaces)
            let all=kept+notes
            let hits=all.contains(word) ? [word]:all.filter{!word.isEmpty && $0.localizedCaseInsensitiveContains(word)}
            guard hits.count==1 else{return hits.isEmpty ? L("沒有找到這筆記憶。"):L("找到好幾筆，請說得更完整：")+"\n"+hits.joined(separator:"\n")}
            forget(hits[0])
            return localized("%@ 已忘記「%@」。",L(name),hits[0])
        }
        let long=text.hasPrefix("長期記住")
        guard long || text.hasPrefix("記住") else{return nil}
        guard let v=Friend.tidy(String(text.dropFirst(long ? 4:2))) else{return L("請在「記住」後輸入 1～150 字。")}
        if long {guard keep(v) else{return L("長期記憶已滿 30 筆，請先刪除不需要的。")}} else {note(v)}
        return localized("%@ 記住了「%@」。只存在這台 Mac。",L(name),v)
    }
}

extension Controller {
    // Drop lines already prepared from a memory that may have just been changed or removed.
    func memoryChanged(){
        for p in primary.pets {p.aiRequest=nil;p.aiLine=nil;p.aiStatus=""}
    }
}

struct MemoryRow:View {
    let text:String,kept:Bool
    let save:(String)->Bool,keep:()->Void,remove:()->Void
    @State private var draft:String
    init(_ text:String,kept:Bool,save:@escaping(String)->Bool,keep:@escaping()->Void,remove:@escaping()->Void){
        self.text=text;self.kept=kept;self.save=save;self.keep=keep;self.remove=remove
        _draft=State(initialValue:text)
    }
    var body:some View {
        HStack {
            Image(systemName:kept ? "star.fill":"clock").foregroundStyle(kept ? .orange:.secondary).accessibilityLabel(L(kept ? "長期記憶":"最近筆記"))
            TextField(L("記憶內容"),text:$draft).textFieldStyle(.plain).onSubmit{commit()}.help(text)
            if draft != text {
                Button(L("儲存")){commit()}
                Button(L("取消")){draft=text}
            }else if !kept {Button(L("長期保留")){keep()}}
            Button{remove()}label:{Image(systemName:"trash")}.buttonStyle(.plain).foregroundStyle(.red).help(L("刪除")).accessibilityLabel(L("刪除"))
        }.padding(.horizontal,14).padding(.vertical,9).background(.white,in:RoundedRectangle(cornerRadius:12))
    }
    func commit(){if draft != text && !save(draft) {draft=text}}
}
