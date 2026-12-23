import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

enum LocalAI {
    static let folder=NSHomeDirectory()+"/Library/Application Support/M-01"
    static let python=folder+"/mlx-env/bin/python"
    static let queue=DispatchQueue(label:"local.desktop.m01.inference",qos:.utility)
    static var stub:((String,String)->String)?   // Tests replace the model with this.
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
        if let stub {result(stub(instructions,input));return}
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
