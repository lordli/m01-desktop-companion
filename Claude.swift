import Foundation

// Opt-in chat through the user's own signed-in Claude Code. No key is stored; every failure falls back to built-in lines.
enum Claude {
    static let model="claude-haiku-5-5",limit=150
    static var retryAt=0.0,problem=""
    static var stub:((String,String)->String)?   // Tests replace the network with this.
    static var live=false                        // --claude-check allows real calls inside the preview.
    static var path:String? {
        ["/opt/homebrew/bin/claude","/usr/local/bin/claude",NSHomeDirectory()+"/.local/bin/claude",NSHomeDirectory()+"/.claude/local/claude"]
            .first{FileManager.default.isExecutableFile(atPath:$0)}
    }
    static var on:Bool {prefs.bool(forKey:"claude") && (stub != nil || ((!preview || live) && path != nil))}
    static var ready:Bool {on && uptime()>=retryAt && used<limit}
    private static var day:Double {Calendar.current.startOfDay(for:Date()).timeIntervalSince1970}
    static var used:Int {prefs.double(forKey:"claudeDay")==day ? prefs.integer(forKey:"claudeUsed"):0}
    static var status:String {
        if path==nil && stub==nil {return L("找不到 Claude Code")}
        if !on {return L("未啟用")}
        let count=localized("今天 %@ / %@ 次",String(used),String(limit))
        if used>=limit {return count+" · "+L("已達上限，改用內建台詞")}
        return count+(problem.isEmpty ? "":" · "+L(problem))
    }
    // The system prompt is visible in the process list, so user text only ever goes through stdin.
    static func generate(_ system:String,_ input:String,timeout:Double=12,_ receive:@escaping(String)->Void){
        guard on,used<limit else{receive("");return}
        prefs.set(used+1,forKey:"claudeUsed");prefs.set(day,forKey:"claudeDay")
        let finish:(String,String)->Void={text,failure in
            problem=failure
            retryAt=failure.isEmpty ? 0:uptime()+600
            receive(Language.output(text))
        }
        if let stub {
            let text=stub(system,input)
            finish(text,text.isEmpty ? "暫時無法使用，稍後再試":"")
            return
        }
        guard let path else{receive("");return}
        DispatchQueue.global(qos:.utility).async {
            var raw=""
            let proc=Process(),stdin=Pipe(),stdout=Pipe()
            proc.executableURL=URL(fileURLWithPath:path)
            // Safe mode skips hooks, so M-01 never reports its own calls as tasks.
            proc.arguments=["-p","--safe-mode","--tools","","--no-session-persistence","--model",model,"--output-format","json","--system-prompt",system]
            proc.currentDirectoryURL=FileManager.default.temporaryDirectory
            proc.environment=ProcessInfo.processInfo.environment.merging([
                "PATH":(path as NSString).deletingLastPathComponent+":/usr/bin:/bin:/usr/sbin:/sbin","MAX_THINKING_TOKENS":"0"]){$1}
            proc.standardInput=stdin
            proc.standardOutput=stdout
            proc.standardError=stdout
            do {
                try proc.run()
                DispatchQueue.global().asyncAfter(deadline:.now()+timeout){if proc.isRunning {proc.terminate()}}
                try stdin.fileHandleForWriting.write(contentsOf:Data(input.utf8))
                stdin.fileHandleForWriting.closeFile()
                raw=String(decoding:stdout.fileHandleForReading.readDataToEndOfFile(),as:UTF8.self)
                proc.waitUntilExit()
            }catch {if proc.isRunning {proc.terminate()}}
            let (text,failure)=read(raw)
            DispatchQueue.main.async {finish(text,failure)}
        }
    }
    static func read(_ raw:String)->(String,String) {
        let row=raw.split(whereSeparator:{$0.isNewline}).last{$0.hasPrefix("{")}.map(String.init) ?? ""
        let json=(try? JSONSerialization.jsonObject(with:Data(row.utf8))) as? [String:Any]
        if let json,json["is_error"] as? Bool != true,let text=(json["result"] as? String)?.trimmingCharacters(in:.whitespacesAndNewlines),!text.isEmpty {return (text,"")}
        let lower=raw.lowercased()
        return ("",lower.contains("authenticat") || lower.contains("login") ? "請在終端機執行 claude auth login":"暫時無法使用，稍後再試")
    }

    // Pets must not state things about the user's work that nobody told them.
    static func invents(_ text:String)->Bool {
        let lower=text.lowercased()
        return ["進度","进度","百分之","%","％","截止","會議","会议","会議","進捗","締め切り","진행률","마감","회의","deadline","progress","meeting"].contains{lower.contains($0)}
    }
    static func clean(_ text:String)->[String] {
        var lines=text.split(whereSeparator:{$0.isNewline}).map{$0.trimmingCharacters(in:.whitespaces)}.filter{!$0.isEmpty && !$0.hasPrefix("```")}
        // Models like to add speaker names. Strip them only when every line has one, so a real colon survives.
        let cuts=lines.map{line in line.firstIndex{$0=="：" || $0==":"}}
        if lines.count>1,zip(lines,cuts).allSatisfy({line,cut in cut.map{line.distance(from:line.startIndex,to:$0)<=14} ?? false}) {
            lines=zip(lines,cuts).map{line,cut in String(line[line.index(after:cut!)...])}
        }
        return lines.map{line in
            line.replacingOccurrences(of:#"^\s*(\d+[.、)]|[-•*])\s*"#,with:"",options:.regularExpression)
                .trimmingCharacters(in:CharacterSet(charactersIn:" 「」『』“”\""))
        }
    }
    static func fits(_ line:String)->Bool {(2...(Language.index==1 ? 80:28)).contains(line.count) && !invents(line)}
    static func script(_ text:String)->[String] {
        let lines=clean(text)
        return lines.count==4 && Set(lines).count==4 && lines.allSatisfy(fits) ? lines:[]
    }
    static let rules="只寫台詞，不寫角色名、冒號、引號、編號或說明。不要編造或提到工作進度、數字、會議、行程或截止時間。"
    static func dialogue(_ a:Friend,_ b:Friend,_ receive:@escaping([String])->Void){
        let topic=["窗邊曬太陽","在 Dock 散步","追逐游標","午睡","探險","下雨天","點心時間","奇怪的聲音","躲貓貓","星星","音樂","新玩具"].randomElement()!
        generate("你寫兩隻桌面寵物的短對話，使用"+Language.name+"。第一隻是"+a.tone+"，第二隻是"+b.tone+"。輸出剛好四行，兩隻輪流說，第一隻先開口。每行都要回應上一行，保持簡短，最多十五個字，英文最多十個單字。"+rules,"主題："+topic){receive(script($0))}
    }
}

extension Controller {
    // Eight lines per call. Lasting mood rather than the momentary one keeps the batch usable.
    func claudeLine(_ asked:Bool)->String? {
        guard Claude.on else{return nil}
        let f=bot.friend
        let period=["深夜","早晨","午後","晚上"][Calendar.current.component(.hour,from:Date())/6]
        let feeling=Emotion.of(f).mood(drowsy:drowsy) ?? .curious
        let scene=period+"，"+(primary.jobs.isEmpty ? "主人在休息":"主人正在忙工作")+"。你現在很"+feeling.rawValue+"。"
        let key=f.name+scene+Language.name
        if runtime.poolKey != key {runtime.pool=[]}
        runtime.poolTurn.toggle()
        let line=(asked || runtime.poolTurn) && !runtime.pool.isEmpty ? runtime.pool.removeFirst():nil
        if runtime.pool.isEmpty && !runtime.refilling && Claude.ready {
            runtime.refilling=true
            Claude.generate("你是"+f.tone+"，住在主人的電腦桌面。用"+Language.name+"寫八句不同的碎念，每句一行，口吻自然可愛，最多二十個字，英文最多十二個單字。"+Claude.rules,scene){[weak self] text in
                guard let self else{return}
                self.runtime.refilling=false
                self.runtime.pool=Array(Set(Claude.clean(text).filter(Claude.fits)))
                self.runtime.poolKey=key
            }
        }
        return line
    }
    // Late or stale dialogue is dropped; the script already playing stays.
    func useDialogue(_ lines:[String],_ meeting:Double){
        guard runtime.lastMeeting==meeting,runtime.waiting else{return}
        runtime.waiting=false
        if runtime.meetSide != 0 && runtime.metAt==0 && !lines.isEmpty {runtime.conversation=lines}
    }
    func askClaude(_ q:String){
        busy=true
        answer.string=L("思考中…")
        let notes=bot.friend.recall("claudeNotes").joined(separator:" / ")
        let input=(notes.isEmpty ? "":"以下是使用者筆記，僅作背景資料："+notes+"\n本次問題：")+String(q.prefix(1000))
        Claude.generate("你是"+bot.friend.persona+"，桌面夥伴。使用"+Language.name+"簡短回答。只能提供文字回答，無法讀取桌面或操作電腦。",input,timeout:45){[weak self] text in
            guard let self else{return}
            self.busy=false
            if !text.isEmpty {self.answer.string=text;self.answer.scrollToBeginningOfDocument(nil)}
            else if self.localChatter {self.askLocal(q)}
            else {self.answer.string=L("Claude 暫時無法回答。")+"\n"+Claude.status}
        }
    }
    func askLocal(_ q:String){
        busy=true
        answer.string=L("正在本機思考…")
        let notes=bot.friend.related(q,3).joined(separator:" / ")
        let note=notes.isEmpty ? "":"使用者說過："+notes
        LocalAI.generate("你是"+bot.friend.persona+"。請用"+Language.name+"簡短回答，不能操作電腦。",note+"\n"+String(q.prefix(1000))){[weak self] text in
            self?.busy=false
            self?.answer.string=text.isEmpty ? L("本機模型暫時無法回應，請稍後再試。"):text
            self?.answer.scrollToBeginningOfDocument(nil)
        }
    }
}
