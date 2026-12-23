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
        return text.applyingTransform(StringTransform("Hans-Hant"),reverse:index==3) ?? text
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
            for case let field as NSTextField in p.panel.contentView?.subviews ?? [] where field != p.input && field != p.secret && field != p.state {
                if let key=field.identifier?.rawValue {field.stringValue=L(key)}
            }
            p.panel.title=L(p.bot.friend.name)+" · "+L("桌面夥伴")
            for case let button as NSButton in p.panel.contentView?.subviews ?? [] {
                if let key=button.identifier?.rawValue {button.title=L(key)}
            }
            p.input.placeholderString=L("輸入指令或單次提問")
            p.secret.placeholderString=L("選填 OpenAI 金鑰 · 留空優先使用本機模型")
        }
    }
}
