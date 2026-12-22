// Small standalone hook. Never persist or forward prompt, cwd, tool input, or reply.
import Foundation
import CryptoKit

struct Envelope: Decodable {
    let session_id: String
    let agent_id: String?
}
func relay() {
    let args = CommandLine.arguments
    guard args.count >= 3, ["claude","codex"].contains(args[1]),
          let event = try? JSONDecoder().decode(Envelope.self, from: FileHandle.standardInput.readDataToEndOfFile()),
          !event.session_id.isEmpty else { return }
    let id = SHA256.hash(data: Data(event.session_id.utf8)).prefix(8).map { String(format:"%02x",$0) }.joined()
    let channel = args.contains("--test") ? "local.desktop.m01.sessions.test" : "local.desktop.m01.sessions"
    DistributedNotificationCenter.default().postNotificationName(Notification.Name(channel),object:args[1],
        userInfo:["session":id,"event":args[2],"child":event.agent_id != nil,"parent":Int(getppid())], deliverImmediately:true)
}
relay()
print("{}")
