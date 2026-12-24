import AVFoundation

// Akane's own voice: a model on this Mac, in a helper that quits by itself when she has been silent for a while.
final class Speech {
    static let folder=LocalAI.folder+"/voice",python=folder+"/env/bin/python"
    static let languages=["Chinese","English","Japanese","Chinese","Korean"]
    static var ready:Bool {
        FileManager.default.isExecutableFile(atPath:python) && FileManager.default.fileExists(atPath:folder+"/Qwen3-TTS-VoiceDesign-4bit/model.safetensors")
    }
    var volume:Float=0.8
    private(set) var pending=false
    private var proc:Process?,input:FileHandle?,player:AVAudioPlayer?,id:UInt32=0,done:((Double?)->Void)?
    var busy:Bool {pending || player?.isPlaying==true}

    // Calls back once: with the length when she starts to speak, or nil if this voice could not say it.
    func say(_ text:String,_ language:Int,_ began:@escaping(Double?)->Void){
        stop()
        done=began;pending=true
        let ask=id
        // ponytail: the whole line is made before it plays, about a quarter of its length; stream it if long answers feel slow.
        guard let row=try? JSONSerialization.data(withJSONObject:["id":Int(ask),"text":text,"language":Speech.languages[language]]),
              send(row+Data([10])) else{finish(ask,nil);return}
        DispatchQueue.main.asyncAfter(deadline:.now()+20){[weak self] in
            guard let self,self.id==ask,self.pending else{return}
            self.proc?.terminate();self.finish(ask,nil)
        }
    }
    func stop(){id &+= 1;pending=false;done=nil;player?.stop();player=nil}

    private func send(_ row:Data)->Bool {
        for _ in 0..<2 {
            if proc?.isRunning != true,!launch() {return false}
            if (try? input?.write(contentsOf:row)) != nil {return true}
            proc=nil
        }
        return false
    }
    private func launch()->Bool {
        guard Speech.ready,let script=Bundle.main.path(forResource:"akane_voice",ofType:"py") else{return false}
        let p=Process(),stdin=Pipe(),stdout=Pipe()
        p.executableURL=URL(fileURLWithPath:Speech.python);p.arguments=["-I",script]
        p.standardInput=stdin;p.standardOutput=stdout;p.standardError=FileHandle.nullDevice
        // The helper may quit just as we write; that must be an error here, not a signal that ends the app.
        _=fcntl(stdin.fileHandleForWriting.fileDescriptor,F_SETNOSIGPIPE,1)
        guard (try? p.run()) != nil else{return false}
        proc=p;input=stdin.fileHandleForWriting
        let from=stdout.fileHandleForReading
        DispatchQueue.global(qos:.userInitiated).async {
            func read(_ n:Int)->Data? {
                var data=Data()
                while data.count<n {guard let more=try? from.read(upToCount:n-data.count),!more.isEmpty else{return nil};data+=more}
                return data
            }
            while let head=read(8) {
                let n=[0,4].map{at in head.withUnsafeBytes{$0.loadUnaligned(fromByteOffset:at,as:UInt32.self)}}
                guard n[1]<50_000_000,let sound=n[1]==0 ? Data():read(Int(n[1])) else{break}
                DispatchQueue.main.async {[weak self] in self?.finish(n[0],sound.isEmpty ? nil:sound)}
            }
            DispatchQueue.main.async {[weak self] in
                guard let self,self.proc===p else{return}
                self.proc=nil;self.finish(self.id,nil)
            }
        }
        return true
    }
    private func finish(_ which:UInt32,_ sound:Data?){
        guard which==id,pending,let tell=done else{return}
        pending=false;done=nil
        guard let sound,let p=try? AVAudioPlayer(data:sound) else{tell(nil);return}
        p.volume=volume;player=p
        tell(p.play() ? p.duration:nil)
    }
}
