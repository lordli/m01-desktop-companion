import Foundation

// Only fixed labels cross the distributed notification boundary.
enum Topic:String,CaseIterable {
    case blocked="遇到阻礙",fix="修正問題",update="功能調整"
    case size="顯示尺寸",timing="任務計時",alert="通知",brief="晨間簡報",chatter="碎念",hook="掛鉤",animation="動畫"
    case test="測試",push="推送",build="建置",review="程式碼審查",docs="文件",design="介面設計",analysis="分析"
    var keywords:[String] {
        switch self {
        case .blocked:return ["失敗","尚未完成","無法完成","未通過","未能","受阻","failed","blocked","could not","unable to"]
        case .fix:return ["修正","修復","修好","fixed","bug fix"]
        case .size:return ["尺寸","大小","resize","window size"]
        case .timing:return ["計時","timer","elapsed"]
        case .alert:return ["通知","氣泡","notification"]
        case .brief:return ["晨間簡報","morning brief"]
        case .chatter:return ["碎念","murmur","chatter"]
        case .hook:return ["掛鉤","hook"]
        case .animation:return ["動畫","animation"]
        case .build:return ["建置","編譯","built","build"]
        case .test:return ["測試","驗證"," test","verified"]
        case .push:return ["推送","推到","push"]
        case .review:return ["審查","review"]
        case .docs:return ["文件","說明書","readme","documentation"]
        case .design:return ["介面","版面","排版","layout"," UI "]
        case .update:return ["更新","新增","調整","修改","updated","added","implemented"]
        case .analysis:return ["分析","調查","原因","analysis","investigated"]
        }
    }
    static func labels(_ reply:String)->[String] {
        let text=" "+String(reply.prefix(2500)).lowercased()+" "
        return allCases.filter{topic in topic.keywords.contains{ text.contains($0) }}.prefix(3).map{$0.rawValue}
    }
    static func validated(_ input:Any?)->[String] {
        guard let labels=input as? [String],labels.count<=3 else{return []}
        return labels.compactMap{Topic(rawValue:$0)?.rawValue}
    }
}
