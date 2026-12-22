// Never broadcast or persist reply text.
import Foundation
import CryptoKit

struct Envelope: Decodable {
    let session_id: String
    let agent_id: String?
    let last_assistant_message:String?
}
func relay() {
    let args = CommandLine.arguments
    guard args.count >= 3, ["claude","codex"].contains(args[1]),
          let event = try? JSONDecoder().decode(Envelope.self, from: FileHandle.standardInput.readDataToEndOfFile()),
          !event.session_id.isEmpty else { return }
    let id = SHA256.hash(data: Data(event.session_id.utf8)).prefix(8).map { String(format:"%02x",$0) }.joined()
    let channel = args.contains("--test") ? "local.desktop.m01.sessions.test" : "local.desktop.m01.sessions"
    let labels=args[2]=="done" && event.agent_id==nil ? Topic.labels(event.last_assistant_message ?? ""):[]
    if args[2]=="done",event.agent_id==nil,!args.contains("--test"),
       let reply=event.last_assistant_message,!reply.isEmpty {
        let snippet=String(decoding:reply.utf8.prefix(1250),as:UTF8.self)
        let packet=args[1]+"\n"+id+"\n"+String(getppid())+"\n"+snippet
        if m01Recap(NSHomeDirectory()+"/Library/Application Support/M-01",packet)==0 {return}
    }
    DistributedNotificationCenter.default().postNotificationName(Notification.Name(channel),object:args[1],
        userInfo:["topics":labels,"session":id,"event":args[2],"child":event.agent_id != nil,"parent":Int(getppid())], deliverImmediately:true)
}
@main struct Relay {static func main(){relay();print("{}")}}
