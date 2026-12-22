import Cocoa
import SwiftUI
extension Controller {
    func testCompanion(){
        precondition(preview)
        let t=uptime()
        let a=Tasks()
        a.receive("Codex",".start",t,id:"first")
        a.receive("Codex",".start",t+1,id:"second")
        a.receive("Codex",".ask",t+2,id:"first")
        precondition(a.running.count==2 && a.phase(t+3)?.1 == .ask)
        a.receive("Codex",".resume",t+4,id:"first")
        a.receive("Codex","",t+5,id:"first")
        precondition(a.running.count==1 && a.running.first?.elapsed(t+6)=="00:05")
        a.receive("Codex",".interrupt",t+7,id:"second")
        precondition(a.running.isEmpty && a.phase(t+18)==nil)
        var seen=0
        a.enabled=true
        a.route={_,_,_,_ in seen+=1}
        a.ingest("Codex",".start")
        a.ingest("Codex",".start",id:"test")
        a.ingest("Codex","",id:"test")
        a.ingest("Codex","")
        precondition(seen==2)
        print("PASS concurrent jobs, timing, permission priority, cancellation, old + new deduplication")
        tasks.active=[:];tasks.pending=[]
        mode="睡覺";precondition(frameRate(t)==2)
        mode="停留";runtime.motion=false;runtime.battery=false;runtime.delighted=0;runtime.meetSide=0
        precondition(frameRate(t)<=10)
        pair(true)
        let b=partner!
        b.mode="漫遊";mode="漫遊"
        runtime.nextMeeting=0
        meeting(t)
        precondition(runtime.meetSide != 0)
        place(target);b.place(b.target);meeting(t+1)
        precondition(runtime.dialogStep==1 && runtime.delighted>t)
        meeting(t+5)
        precondition(runtime.dialogStep==2)
        endMeeting(t+10)
        print("PASS sleep/idle, two-pet meeting, bond and dialogue")
        changeFriend(.robot);b.changeFriend(.cat)
        route("Claude Code",".start",id:"52ff9")
        route("Codex",".start",id:"41e32")
        pair(false)
        precondition(tasks.running.count==2)
        pair(true)
        precondition(partner?.tasks.running.count==1 && tasks.running.count==1)
        journal.clear()
        for (name,kind) in [("Codex · 41E32","開始"),("Claude Code · 52FF9","開始")] {journal.append(name,kind)}
        openDashboard()
        guard let view=runtime.dashboard?.win.contentView else{fatalError("Dashboard missing")}
        view.layoutSubtreeIfNeeded()
        view.displayIfNeeded()
        guard let bitmap=view.bitmapImageRepForCachingDisplay(in:view.bounds) else{fatalError("No bitmap")}
        view.cacheDisplay(in:view.bounds,to:bitmap)
        try! bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:FileManager.default.currentDirectoryPath+"/Dashboard.png"))
        for page in 1...4 {
            let v=NSHostingView(rootView:Board(c:self,page:page))
            runtime.dashboard!.win.contentView=v
            v.layoutSubtreeIfNeeded()
            v.displayIfNeeded()
            let bitmap=v.bitmapImageRepForCachingDisplay(in:v.bounds)!
            v.cacheDisplay(in:v.bounds,to:bitmap)
            let file="Page"+String(page)+".png"
            try! bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:FileManager.default.currentDirectoryPath+"/"+file))
        }
        print("PASS route handoff and dashboard render")
    }
}
