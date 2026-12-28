import Cocoa

enum Language {
    static let names=["繁體中文","English","日本語","简体中文","한국어"]
    static let codes=["zh_TW","en","ja","zh_CN","ko"]
    static var index:Int = {
        let n=prefs.integer(forKey:"language")
        return names.indices.contains(n) ? n:0
    }()
    static var name:String {names[index]}
    static let table:[String:[String]] = {
        guard let file=Bundle.main.url(forResource:"Languages",withExtension:"txt"),
              let text=try? String(contentsOf:file,encoding:.utf8) else{return [:]}
        var result=[String:[String]]()
        for row in text.split(whereSeparator:{$0.isNewline}){
            let cells=String(row).replacingOccurrences(of:"␠",with:" ").replacingOccurrences(of:"\\n",with:"\n").components(separatedBy:"|")
            guard cells.count==4 else{continue}
            let key=cells[0]
            result[key]=[key,cells[1],cells[2],key.applyingTransform(StringTransform("Hans-Hant"),reverse:true) ?? key,cells[3]]
        }
        return result
    }()
    static func output(_ text:String)->String {
        guard index==0 || index==3 else{return text}
        // Akane's lines may carry what she says aloud in Japanese after a bar; its characters must stay as they are.
        return text.split(separator:"｜",omittingEmptySubsequences:false).map{part in
            kana(part) ? String(part):String(part).applyingTransform(StringTransform("Hans-Hant"),reverse:index==3) ?? String(part)
        }.joined(separator:"｜")
    }
    static func kana<S:StringProtocol>(_ text:S)->Bool {text.unicodeScalars.contains{(0x3041...0x30FA).contains($0.value)}}
    // The Japanese for text already on screen, if every line of it is one of ours.
    static func japanese(_ text:String)->String? {
        if index==2 {return text}
        if let said=heard[text] {return said}
        if let row=table.values.first(where:{$0[index]==text}) {return row[2]}
        let lines=text.components(separatedBy:"\n")
        guard lines.count>1 else{return nil}
        let said=lines.map{line in table.values.first{$0[index]==line}?[2]}
        return said.contains(where:{$0==nil}) ? nil:said.compactMap{$0}.joined(separator:"\n")
    }
    // For lines put together from names, times and counts: builds the one shown and remembers its Japanese.
    static var heard=[String:String]()
    static func both(_ build:()->String)->String {
        let text=build()
        if Akane.japanese && index != 2 {
            if heard.count>40 {heard=[:]}
            heard[text]=inJapanese(build)
        }
        return text
    }
    static func inJapanese(_ build:()->String)->String {
        let shown=index;index=2
        defer {index=shown}
        return build()
    }
}
extension Language {
    // Typed commands work in every language regardless of the one shown. Only the verb is rewritten, never the content.
    static let verbs:[(String,[String])]=[
        ("長期記住",["长期记住","always remember ","ずっと覚えて","계속 기억해"]),
        ("記住",["记住","remember ","覚えて","기억해"]),
        ("忘記 ",["忘记 ","forget ","忘れて ","잊어줘 "]),
        ("叫我",["call me","呼んで","불러줘"])]
    static let phrases=["我的記憶":["我的记忆","my memories","記憶一覧","내 기억"],"清除記憶":["清除记忆","clear memories","記憶を消去","기억 삭제"]]
    static func command(_ text:String)->String {
        let lower=text.lowercased().replacingOccurrences(of:"\u{3000}",with:" ")
        if let hit=phrases.first(where:{$0.value.contains(lower)}) {return hit.key}
        for (verb,words) in verbs {
            // "call me" may stand alone, but must not swallow a longer word.
            if let word=words.first(where:{w in lower.hasPrefix(w) && (w != "call me" || lower.count==w.count || lower.dropFirst(w.count).first==" ")}) {
                return verb+text.dropFirst(word.count)
            }
        }
        return text
    }
}
func L(_ key:String)->String {Language.table[key]?[Language.index] ?? key}

func localized(_ key:String,_ values:String...)->String {
    String(format:L(key),arguments:values)
}

extension NSMenuItem {
    var command:String {(representedObject as? String) ?? title}
}
extension NSMenu {
    // Looks inside groups too, except the partner's own menu, which repeats the same titles.
    func find(_ title:String)->NSMenuItem? {
        if let hit=items.first(where:{$0.title==title}) {return hit}
        for item in items where item.command != "Claude 夥伴" {if let hit=item.submenu?.find(title) {return hit}}
        return nil
    }
    func translate(){
        for item in items where !item.title.isEmpty {
            if item.representedObject==nil {item.representedObject=item.title}
            item.title=L(item.command)
            item.submenu?.translate()
        }
    }
}
extension Controller {
    func language(_ index:Int){
        let old=Language.index
        Language.index=index
        prefs.set(index,forKey:"language")
        endMeeting(uptime())
        menu.translate()
        updateQuiet(Date())
        for p in pets {
            p.aiRequest=nil;p.aiLine=nil;p.aiStatus=""
            if let welcome=Language.table.values.first(where:{$0[old]==p.answer.string}) {p.answer.string=welcome[index]}
            for case let field as NSTextField in p.panel.contentView?.subviews ?? [] where field != p.input && field != p.state {
                if let key=field.identifier?.rawValue {field.stringValue=L(key)}
            }
            p.panel.title=L(p.bot.friend.name)+" · "+L("桌面夥伴")
            for case let button as NSButton in p.panel.contentView?.subviews ?? [] {
                if let key=button.identifier?.rawValue {button.title=L(key)}
            }
            p.input.placeholderString=L("輸入指令或單次提問")
        }
    }
}
