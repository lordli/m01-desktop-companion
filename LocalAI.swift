import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

enum LocalAI {
    static let folder=NSHomeDirectory()+"/Library/Application Support/M-01"
    static let python=folder+"/mlx-env/bin/python"
    static let queue=DispatchQueue(label:"local.desktop.m01.inference",qos:.utility)
    static var engine:String? {
        #if canImport(FoundationModels)
        if #available(macOS 26.0,*),SystemLanguageModel.default.isAvailable {return "Apple Intelligence"}
        #endif
        return FileManager.default.isExecutableFile(atPath:python) &&
            FileManager.default.fileExists(atPath:folder+"/Qwen3-0.6B-4bit/model.safetensors") ? "MLX · Qwen3 0.6B":nil
    }
    static func generate(_ instructions:String,_ input:String,_ receive:@escaping(String)->Void){
        let result:(String)->Void={text in
            receive(Language.output(text))
        }
        #if canImport(FoundationModels)
        if #available(macOS 26.0,*),SystemLanguageModel.default.isAvailable {
            Task {
                let session=LanguageModelSession(instructions:instructions)
                let output=try? await session.respond(to:input).content
                DispatchQueue.main.async {result(output ?? "")}
            }
            return
        }
        #endif
        let deadline=uptime()+14
        queue.async {
            var text=""
            defer {let output=text;DispatchQueue.main.async {result(output)}}
            guard uptime()<deadline,let script=Bundle.main.path(forResource:"local_ai",ofType:"py") else{return}
            let proc=Process(),stdin=Pipe(),stdout=Pipe()
            proc.executableURL=URL(fileURLWithPath:python)
            proc.arguments=["-I",script]
            proc.standardInput=stdin
            proc.standardOutput=stdout
            proc.standardError=FileHandle.nullDevice
            do {
                try proc.run()
                DispatchQueue.global().asyncAfter(deadline:.now()+14){if proc.isRunning {proc.terminate()}}
                try stdin.fileHandleForWriting.write(contentsOf:Data((instructions+"\n"+input).utf8))
                stdin.fileHandleForWriting.closeFile()
                let data=stdout.fileHandleForReading.readDataToEndOfFile()
                proc.waitUntilExit()
                if proc.terminationStatus==0 {text=String(decoding:data,as:UTF8.self).trimmingCharacters(in:.whitespacesAndNewlines)}
            }catch {if proc.isRunning {proc.terminate()}}
        }
    }
}

extension LocalAI {
    static func dialogue(_ a:Friend,_ b:Friend,_ receive:@escaping([String])->Void){
        let prompt=L(a.label)+" ("+L(a.trait)+") + "+L(b.label)+" ("+L(b.trait)+")"
        let topic=["窗邊曬太陽","在 Dock 散步","追逐游標","午睡","探險"].randomElement()!
        generate("用"+Language.name+"寫兩隻寵物的碎念對話，主題是"+topic+"。第一隻提問，第二隻回答。只輸出兩行，每行一句，不加角色名、引號或說明，每句最多十個字。",prompt){text in
            receive(parseDialogue(text))
        }
    }
    static func parseDialogue(_ text:String)->[String] {
        let lines=text.split(whereSeparator:{$0.isNewline}).map{line -> String in
            let words=line.split(whereSeparator:{$0=="：" || $0==":"}).last ?? line
            return String(words).trimmingCharacters(in:CharacterSet(charactersIn:" 「」『』“”\""))
        }
        guard lines.count==2,lines[0] != lines[1],lines.allSatisfy({(2...45).contains($0.count)}) else{return []}
        return lines
    }
}
