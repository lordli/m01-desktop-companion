// Never broadcast or persist reply text.
import Foundation
import CryptoKit

struct Envelope: Decodable {
    let session_id: String
    let agent_id: String?
    let last_assistant_message:String?
    let cwd:String?
}
let folder=NSHomeDirectory()+"/Library/Application Support/M-01"
// Folder name only, never the path. It travels over the private socket, not the broadcast.
func shareProject(_ source:String,_ id:String,_ cwd:String?) {
    let root=source=="claude" ? ProcessInfo.processInfo.environment["CLAUDE_PROJECT_DIR"]:nil
    guard let path=root ?? cwd else{return}
    let place=URL(fileURLWithPath:path).standardizedFileURL
    guard place.path != "/",place != URL(fileURLWithPath:NSHomeDirectory()).standardizedFileURL else{return}
    let name=place.lastPathComponent.split(whereSeparator:{$0.isNewline}).joined(separator:" ")
    _ = m01Recap(folder,"project.sock",source+"\n"+id+"\n"+name.prefix(24))
}
func relay() {
    let args = CommandLine.arguments
    guard args.count >= 3, ["claude","codex"].contains(args[1]),
          let event = try? JSONDecoder().decode(Envelope.self, from: FileHandle.standardInput.readDataToEndOfFile()),
          !event.session_id.isEmpty else { return }
    // claude-mem runs its own Claude sessions in the background and often kills them mid-turn. They are not your work.
    if event.cwd?.contains("/.claude-mem/") == true {return}
    let id = SHA256.hash(data: Data(event.session_id.utf8)).prefix(8).map { String(format:"%02x",$0) }.joined()
    let channel = args.contains("--test") ? "local.desktop.m01.sessions.test" : "local.desktop.m01.sessions"
    let labels=args[2]=="done" && event.agent_id==nil ? Topic.labels(event.last_assistant_message ?? ""):[]
    if event.agent_id==nil,!args.contains("--test"),["start","edit","ask","resume"].contains(args[2]) {shareProject(args[1],id,event.cwd)}
    if args[2]=="done",event.agent_id==nil,!args.contains("--test"),
       let reply=event.last_assistant_message,!reply.isEmpty {
        let snippet=String(decoding:reply.utf8.prefix(1250),as:UTF8.self)
        let packet=args[1]+"\n"+id+"\n"+String(getppid())+"\n"+snippet
        if m01Recap(folder,"recap.sock",packet)==0 {return}
    }
    DistributedNotificationCenter.default().postNotificationName(Notification.Name(channel),object:args[1],
        userInfo:["topics":labels,"session":id,"event":args[2],"child":event.agent_id != nil,"parent":Int(getppid())], deliverImmediately:true)
}
@main struct Relay {static func main(){relay();print("{}")}}
