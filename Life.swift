import EventKit
import Cocoa
import IOKit.ps

extension Friend {
    var tone:String {["有禮而精準的維修機器人","傲嬌又貪吃的小貓","溫柔體貼的垂耳兔","聽音樂、說冷笑話的企鵝","熱情愛散步的柴犬","悠閒愛吃竹子的熊貓","勇敢好奇的小恐龍"][rawValue]}
    var noteKey:String {"notes."+name}
    var notes:[String] {prefs.stringArray(forKey:noteKey) ?? []}
    var persona:String {name+"，你是"+tone}
    func memory(_ text:String)->String? {
        if text == "我的記憶" {return notes.isEmpty ? L("還沒記下事情。試試「記住 我喜歡咖啡」。") : notes.joined(separator:"\n")}
        if text == "清除記憶" {prefs.removeObject(forKey:noteKey);return localized("%@ 的筆記已清除。",L(name))}
        guard text.hasPrefix("記住") else{return nil}
        let v = text.dropFirst(2).trimmingCharacters(in:.whitespacesAndNewlines)
        guard !v.isEmpty && v.count<=150 else{return L("請在「記住」後輸入 1～150 字。")}
        prefs.set(Array((notes.filter{$0 != v}+[v]).suffix(12)),forKey:noteKey)
        return localized("%@ 記住了「%@」。只存在這台 Mac。",L(name),v)
    }
}

final class Life {
    var messages = [String]()
    var next = 0.0, active = 0.0, last = 0.0, online = 0.0
    var low = false, checkingMail = false, unread = 0
    var mailAt = 0.0
    var hevy = "", lastWorkout = "", weather = ""
    var day:String {String(Int(Calendar.current.startOfDay(for:Date()).timeIntervalSince1970))}
    func record(_ name:String){
        if prefs.string(forKey:"day") != day {
            prefs.set(day,forKey:"day")
            for k in ["Codex","Claude Code"] {prefs.set(0,forKey:"count."+k)}
        }
        let k = "count."+name
        prefs.set(prefs.integer(forKey:k)+1,forKey:k)
    }
    var summary:String {
        let today = prefs.string(forKey:"day") == day
        let a = today ? prefs.integer(forKey:"count.Codex"):0
        let b = today ? prefs.integer(forKey:"count.Claude Code"):0
        return localized("今天收到 Codex %@ 則、Claude Code %@ 則回覆。",String(a),String(b))
    }
    var nextBrief=uptime()+15
    var prepared:(day:String,time:Double,todos:[String]?)?
    var freshWeather:String {Date().timeIntervalSince(weatherAt)<5400 ? weather:""}
    var weatherAt=Date.distantPast
    func contextLines(hour:Int,jobs:[Job],replies:Int)->[String] {
        var lines=[String]()
        if let waiting=jobs.first(where:{$0.phase == .ask}) {
            lines.append(waiting.label+" 在等你確認喔。")
        }else if jobs.count>1 {
            lines.append("有 "+String(jobs.count)+" 個任務在跑，我幫你盯著。")
        }else if let job=jobs.first {
            lines.append(job.source+" 還在忙，我在這裡陪你。")
        }else if replies>0 {
            lines.append("今天收到 "+String(replies)+" 則回覆了，辛苦啦！")
        }
        switch hour {
        case 5..<10:lines.append("早安！今天想先做哪件事？")
        case 10..<12:lines.append("上午過得好快，讓眼睛看看遠方吧。")
        case 12..<14:lines.append("午餐時間到了，今天想吃什麼？")
        case 14..<18:lines.append("下午了，陪我伸個懶腰吧。")
        case 18..<22:lines.append("晚上好，記得留點時間給自己。")
        default:lines.append("夜深了，我陪你把手邊的事收個尾吧。")
        }
        if !freshWeather.isEmpty {lines.append(freshWeather)}
        return lines
    }
    static func breakLine(_ f:Friend,count:Int,hour:Int)->String {
        if !prefs.bool(forKey:"noSmartCare"){
            if count>0 {return localized("已經忙了 50 分鐘，還有 %@ 件任務在跑。我來盯著，先起來走走吧。",String(count))}
            if hour>=22 || hour<6 {return "夜深了，已經連續工作 50 分鐘，考慮收工休息嗎？"}
        }
        if Language.index != 0 {return L("工作一段時間了，喝水、活動一下吧。")}
        return ["工作一段時間了，喝水、活動一下吧。","陪我伸個懶腰，再喝口水喵。","先休息一下，喝口水吧。","中場休息！補水，動一動。","汪！喝水再去散個步。","放下竹子，一起休息。","補充水分，繼續探險！"][f.rawValue]
    }
    func check(_ t:Double,_ f:Friend,_ count:@autoclosure ()->Int)->String? {
        if preview {return nil}
        if t>=next {
            next = t+30
            let idle = m01IdleSeconds()
            if idle>300 || t-last>300 {active = 0}
            else if last>0 {active += t-last}
            last = t
            if active>=3000 && !prefs.bool(forKey:"noBreak") {
                messages.append(Self.breakLine(f,count:count(),hour:Calendar.current.component(.hour,from:Date())))
                active = 0
            }
            if let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
               let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [Any] {
                for item in sources {
                    guard let d = IOPSGetPowerSourceDescription(info,item as CFTypeRef)?.takeUnretainedValue() as? [String:Any],
                          let n = d["Current Capacity"] as? Int,let maxCap = d["Max Capacity"] as? Int,maxCap>0 else{continue}
                    let pct = n*100/maxCap
                    let wasLow = low
                    low = pct<=20 && (d["Power Source State"] as? String) == "Battery Power"
                    if low && !wasLow && !prefs.bool(forKey:"noBattery"){messages.append(localized("Mac 剩下 %@%% 電量，找個插座吧。",String(pct)))}
                }
            }
            if Calendar.current.component(.hour,from:Date())>=18 && prefs.string(forKey:"summaryDate") != day && !prefs.bool(forKey:"noSummary") {
                messages.append(summary);prefs.set(day,forKey:"summaryDate")
            }
            if t>mailAt && prefs.bool(forKey:"flaggedMail") && !checkingMail &&
                !NSRunningApplication.runningApplications(withBundleIdentifier:"com.apple.mail").isEmpty {
                checkingMail = true
                mailAt = t+300
                DispatchQueue.global(qos:.utility).async {
                    let proc = Process(), pipe = Pipe()
                    proc.executableURL = URL(fileURLWithPath:"/usr/bin/osascript")
                    proc.arguments = ["-e","tell application \"Mail\" to count (messages of inbox whose flagged status is true and read status is false)"]
                    proc.standardOutput = pipe
                    proc.standardError = FileHandle.nullDevice
                    let started = (try? proc.run()) != nil
                    if started {proc.waitUntilExit()}
                    let data = started ? pipe.fileHandleForReading.readDataToEndOfFile():Data()
                    let count = Int(String(decoding:data,as:UTF8.self).trimmingCharacters(in:.whitespacesAndNewlines)) ?? -1
                    let failed = count<0
                    DispatchQueue.main.async {
                        self.checkingMail = false
                        guard prefs.bool(forKey:"flaggedMail") else{return}
                        if failed {
                            self.messages.append("無法讀取郵件數量，請檢查自動化權限。")
                            self.checkingMail = true
                        }else if count>self.unread {self.messages.append(localized("郵件有 %@ 封未讀的旗標信件。",String(count)))}
                        self.unread = count
                    }
                }
            }
            if t>=online {online = t+3600;refresh()}
        }
        return messages.isEmpty ? nil:messages.removeFirst()
    }
    func get(_ req:URLRequest,_ receive:@escaping ([String:Any])->Void){
        URLSession.shared.dataTask(with:req){data,_,_ in
            let json = (try? JSONSerialization.jsonObject(with:data ?? Data())) as? [String:Any] ?? [:]
            DispatchQueue.main.async {receive(json)}
        }.resume()
    }
    // One notice per outage; the hourly retry stays quiet until weather comes back.
    var weatherDown=false
    func weatherFailed(_ text:String){
        if !weatherDown {messages.append(text)}
        weatherDown=true
    }
    func refresh(){
        let city = prefs.string(forKey:"city") ?? ""
        if !city.isEmpty {
            var geo = URLComponents(string:"https://geocoding-api.open-meteo.com/v1/search")!
            geo.queryItems = [.init(name:"name",value:city),.init(name:"count",value:"1"),.init(name:"language",value:["zh","en","ja","zh","ko"][Language.index])]
            get(URLRequest(url:geo.url!)){data in
                guard prefs.string(forKey:"city")==city else{return}
                guard let result = (data["results"] as? [[String:Any]])?.first,let lat = result["latitude"] as? Double,let lon = result["longitude"] as? Double else{self.weatherFailed("找不到城市或無法連線，請檢查天氣設定。");return}
                let url = "https://api.open-meteo.com/v1/forecast?latitude=\(lat)&longitude=\(lon)&current=temperature_2m&hourly=precipitation_probability&forecast_hours=3"
                self.get(URLRequest(url:URL(string:url)!)){data in
                    guard prefs.string(forKey:"city")==city else{return}
                    guard let deg = (data["current"] as? [String:Any])?["temperature_2m"] as? Double else{self.weatherFailed("暫時讀不到天氣。");return}
                    let rain = ((data["hourly"] as? [String:Any])?["precipitation_probability"] as? [Int])?.max()
                    let msg = (result["name"] as? String ?? city)+" \(Int(deg.rounded()))°C"+(rain.map{localized("，近 3 小時降雨機率最高 %@%%",String($0))} ?? "")
                    if self.weather.isEmpty || (rain ?? 0)>=60 {self.messages.append(msg)}
                    self.weather = msg
                    self.weatherAt=Date();self.weatherDown=false
                }
            }
        }
        let key = hevy
        if !key.isEmpty {
            var request = URLRequest(url:URL(string:"https://api.hevyapp.com/v1/workouts?page=1&pageSize=1")!)
            request.setValue(key,forHTTPHeaderField:"api-key")
            get(request){json in
                guard self.hevy==key else{return}
                guard let list = json["workouts"] as? [[String:Any]] else{self.messages.append("Hevy 連線失敗，請檢查金鑰。");self.hevy="";return}
                let raw = list.first?["start_time"] as? String ?? ""
                let iso = ISO8601DateFormatter()
                iso.formatOptions = [.withInternetDateTime,.withFractionalSeconds]
                let date = iso.date(from:raw) ?? ISO8601DateFormatter().date(from:raw)
                let days = date.map{Calendar.current.dateComponents([.day],from:Calendar.current.startOfDay(for:$0),to:Date()).day ?? 0}
                let msg = days.map{$0 == 0 ? "今天已記錄訓練，做得好！":localized("上次訓練是 %@ 天前，看看下一次計畫吧。",String($0))} ?? "Hevy 暫無可讀訓練。"
                if msg != self.lastWorkout {self.messages.append(msg)}
                self.lastWorkout = msg
            }
        }
    }
}
extension Controller {
    func setupExtras(){
        for title in ["雙寵物模式","Claude 夥伴","桌面互動與提醒","今日摘要","晨間簡報","測試工作動畫"] {
            menu.addItem(withTitle:title,action:#selector(extra(_:)),keyEquivalent:"").target = self
        }
        let sub = NSMenu()
        menu.item(withTitle:"桌面互動與提醒")?.submenu = sub
        for (i,title) in ["放手掉落與視窗停靠","游標追逐","休息與喝水","低電量提醒","傍晚工作摘要","未讀旗標郵件（Apple Mail）","天氣城市…","Hevy 金鑰…","允許 AI 使用角色筆記"].enumerated() {
            let item = sub.addItem(withTitle:title,action:#selector(extra(_:)),keyEquivalent:"")
            item.target = self;item.tag = i+1
            let on = [motion.gravity,motion.chase,!prefs.bool(forKey:"noBreak"),!prefs.bool(forKey:"noBattery"),!prefs.bool(forKey:"noSummary"),prefs.bool(forKey:"flaggedMail"),!(prefs.string(forKey:"city") ?? "").isEmpty,false,prefs.bool(forKey:"shareNotes")][i]
            item.state = on ? .on:.off
        }
    }
    @objc func extra(_ item:NSMenuItem){
        let on = item.state != .on
        switch item.command {
        case "雙寵物模式":pair(on);prefs.set(!on,forKey:"solo");return
        case "晨間簡報":showBrief();return
        case "今日摘要":
            show()
            var lines = [localized("已陪伴你 %@ 個啟動日",String(prefs.integer(forKey:"together"))),life.summary,life.weather,L(life.lastWorkout)].filter{!$0.isEmpty}
            if let rows=agenda(Date()) {
                lines.append(rows.isEmpty ? L("今天沒有接下來的行程。"):L("接下來的行程"))
                lines+=rows.prefix(8)
            }
            answer.string = lines.joined(separator:"\n");return
        case "測試工作動畫":
            guard tasks.enabled else{return}
            for n in tasks.names {
                let c = n == "Claude Code" ? partner ?? self:self
                if c.tasks.running.contains(where:{$0.source==n}) {continue}
                c.pet.orderFrontRegardless()
                if c.mode == "睡覺" {c.mode = "停留"}
                c.tasks.active[n] = Job(id:n,source:n,phase:.edit,start:uptime(),expiry:uptime()+5)
                DispatchQueue.main.asyncAfter(deadline:.now()+4){[weak c] in
                    guard let c,let x = c.tasks.active[n],x.expiry <= uptime()+2,x.phase == .edit else{return}
                    c.tasks.receive(n,"",uptime())
                }
            }
            return
        default:break
        }
        switch item.tag {
        case 1:
            for c in [self,partner].compactMap({$0}) {c.motion.gravity = on;c.motion.falling = false}
            prefs.set(!on,forKey:"noGravity")
        case 2:motion.chase = on;partner?.motion.chase = on;prefs.set(on,forKey:"chase")
        case 3...5:prefs.set(!on,forKey:["noBreak","noBattery","noSummary"][item.tag-3])
        case 6:prefs.set(on,forKey:"flaggedMail");life.checkingMail = false;life.mailAt = 0;life.next = 0
        case 7,8:
            let city = item.tag == 7
            let a = NSAlert()
            a.messageText = item.title
            a.informativeText = city ? L("輸入城市，例如 Taipei。每小時向 Open-Meteo 查詢天氣，留空關閉。"):L("只向 Hevy 查詢最近一次訓練。金鑰只留在記憶體，留空關閉。")
            let field:NSTextField = city ? NSTextField():NSSecureTextField()
            field.frame = NSRect(x:0,y:0,width:290,height:26)
            if city {field.stringValue = prefs.string(forKey:"city") ?? ""}
            a.accessoryView = field;a.addButton(withTitle:L("套用"));a.addButton(withTitle:L("取消"))
            NSApp.activate(ignoringOtherApps:true)
            guard a.runModal() == .alertFirstButtonReturn else{return}
            let value = field.stringValue.trimmingCharacters(in:.whitespacesAndNewlines)
            if city {prefs.set(value,forKey:"city");life.weather = "";life.weatherDown = false} else {life.hevy = value;life.lastWorkout = ""}
            item.state = value.isEmpty ? .off:.on
            life.online = 0;life.next = 0;return
        case 9:
            if on {
                let a = NSAlert()
                a.messageText = L("將目前角色的筆記隨提問送給 OpenAI？")
                a.informativeText = L("此設定適用所有角色。每次 AI 問答會附上當前角色最近 12 筆筆記。")
                a.addButton(withTitle:L("允許"));a.addButton(withTitle:L("取消"))
                guard a.runModal() == .alertFirstButtonReturn else{return}
            }
            prefs.set(on,forKey:"shareNotes")
        default:return
        }
        item.state = on ? .on:.off
    }
}
