import Foundation

// Raw values double as menu commands, translation keys and prompt words.
enum Mode:String {case roam="漫遊", follow="跟隨", stay="停留", sleep="睡覺", home="小屋"}
enum Mood:String {
    case dreaming="好夢中", home="在家休息", worried="擔心", focused="專心", tired="疲倦", excited="興奮"
    case happy="開心", bored="無聊", curious="好奇", lonely="孤單", cuddly="撒嬌"
}

// Slow-moving feelings, each 0–100. Pure function of its events and timestamps, so a sequence replays exactly.
struct Emotion:Codable,Equatable {
    enum Event {case visit,pat,play,duo,nap,reply,error}
    var joy=60.0,energy=80.0,company=60.0
    var at=Date()
    static var store=[Friend:Emotion]()
    static func of(_ f:Friend)->Emotion {
        if let known=store[f] {return known}
        let saved=prefs.data(forKey:"emotion."+f.name).flatMap{try? JSONDecoder().decode(Emotion.self,from:$0)} ?? Emotion()
        store[f]=saved
        return saved
    }
    private static func ease(_ value:Double,_ goal:Double,_ hours:Double,_ half:Double)->Double {goal+(value-goal)*pow(0.5,hours/half)}
    // The app checks in every minute, so a long gap means the Mac or the app was asleep: the pet rested too.
    mutating func advance(_ now:Date,resting:Bool){
        let hours=max(0,now.timeIntervalSince(at))/3600
        let rested=resting || hours>0.25
        at=now
        joy=Self.ease(joy,50,hours,3)
        company=Self.ease(company,15,hours,4)
        energy=Self.ease(energy,rested ? 100:25,hours,rested ? 0.75:4)
    }
    mutating func feel(_ event:Event){
        let (j,e,c):(Double,Double,Double)
        switch event {
        case .visit:(j,e,c)=(2,0,15)
        case .pat:(j,e,c)=(8,0,15)
        case .play:(j,e,c)=(8,-6,10)
        case .duo:(j,e,c)=(8,-5,12)
        case .nap:(j,e,c)=(2,20,0)
        case .reply:(j,e,c)=(4,-1,3)
        case .error:(j,e,c)=(-6,-2,0)
        }
        joy=min(100,max(0,joy+j));energy=min(100,max(0,energy+e));company=min(100,max(0,company+c))
    }
    func mood(drowsy:Bool)->Mood? {
        if energy<(drowsy ? 55:30) {return .tired}
        if company<25 {return .lonely}
        if company>75 && joy>65 {return .cuddly}
        return joy>70 ? .happy:nil
    }
}

// What makes each friend itself without any AI: hours, talkativeness, how readily it comes to you, and its words.
struct Nature {
    let drowsy:Set<Int>
    let calm:Double         // Stretches the pause between murmurs and idle play.
    let initiative:Double   // Chance of walking over when lonely or cuddly.
    let greet:String,wait:String
    let lines:[Mood:String]
    let scripts:[[String]]  // Someone asks, this friend answers, twice.
    static let all=[
        // robot
        Nature(drowsy:[2,3,4],calm:1.0,initiative:0.3,
            greet:"系統啟動完成，今天也請多指教。",
            wait:"正在監看進度，有變化會亮燈。",
            lines:[.tired:"電量偏低，動作放慢中。",.lonely:"今天的對話紀錄有點空。",
                .cuddly:"偵測到溫暖，請再停留一下。",.happy:"所有指標都很好，心情也是。"],
            scripts:[
                ["你的燈一直亮著，不累嗎？","省電模式很舒服，隨時能醒。","那晚上誰來巡邏？","我來。路線已經排好了。"],
                ["你在數什麼？","螺絲。目前一顆都沒少。","也可以幫我數一數嗎？","你沒有螺絲，我數你的笑容。"]]),
        // cat
        Nature(drowsy:[2,3,4,13,14,15],calm:1.2,initiative:0.2,
            greet:"你來啦？我才沒有在等你喵。",
            wait:"還沒好喔？那我先瞇一下…騙你的。",
            lines:[.tired:"眼皮好重…別吵我喵。",.lonely:"不是想你，只是剛好走過來。",
                .cuddly:"允許你再摸三下喵。",.happy:"哼，今天勉強算開心吧。"],
            scripts:[
                ["鍵盤上真的那麼舒服嗎？","很暖，但位子只有一個喵。","那我坐旁邊可以嗎？","…只准靠過來一點點。"],
                ["你剛剛在追什麼？","才沒有追，是巡視。","可是你撞到桌角了。","那是桌角自己靠過來的喵！"]]),
        // rabbit
        Nature(drowsy:[21,22,23,0,1,2,3,4,5],calm:1.3,initiative:0.25,
            greet:"你來了，今天也慢慢來就好。",
            wait:"不急，我陪你一起等。",
            lines:[.tired:"耳朵垂下來了，有點睏。",.lonely:"可以陪我一下下嗎？",
                .cuddly:"靠著你好安心喔。",.happy:"今天的風聽起來好溫柔。"],
            scripts:[
                ["你的耳朵能聽到多遠？","連零食袋打開都聽得到。","那現在有聽到什麼嗎？","有，你的肚子在叫喔。"],
                ["今天要不要跳高一點？","好呀，可是落地要輕輕的。","為什麼要輕輕的？","怕吵到正在專心的人。"]]),
        // penguin
        Nature(drowsy:[3,4,5,6,7,8],calm:0.9,initiative:0.3,
            greet:"嘿，今天的背景音樂選好了嗎？",
            wait:"等待也有節奏，咚、噠、咚。",
            lines:[.tired:"節拍慢下來了…換首搖籃曲。",.lonely:"獨唱有點久了，要合唱嗎？",
                .cuddly:"這首歌想跟你一起聽。",.happy:"副歌來了，跟我一起搖！"],
            scripts:[
                ["你在聽什麼歌？","冰塊樂團的新歌，很酷。","有多酷？","酷到耳機都結霜了。"],
                ["可以教我跳舞嗎？","先左搖，再右搖。","然後呢？","然後滑倒，這是副歌。"]]),
        // shiba
        Nature(drowsy:[22,23,0,1,2,3,4],calm:0.7,initiative:0.6,
            greet:"你來了！你來了！汪！",
            wait:"好了嗎？好了嗎？我去門口看看！",
            lines:[.tired:"跑太多圈了，先趴一下。",.lonely:"我把球準備好了…你有空嗎？",
                .cuddly:"再摸摸！再摸摸！汪！",.happy:"尾巴自己搖起來了！"],
            scripts:[
                ["今天散步了嗎？","散了三圈，還想再一圈！","你都不會累嗎？","看到你就又有力氣了，汪！"],
                ["那顆球去哪裡了？","我埋起來了，很安全。","埋在哪裡？","糟糕，我忘記了，汪…"]]),
        // panda
        Nature(drowsy:[22,23,0,1,2,3,4,5,6,12,13,14],calm:1.5,initiative:0.15,
            greet:"喔…你來啦。要一起坐著嗎？",
            wait:"竹子也要慢慢長，再等一下。",
            lines:[.tired:"我去翻個身…然後不起來了。",.lonely:"旁邊的位子一直留給你。",
                .cuddly:"抱一下，一下就好…再一下。",.happy:"今天的竹子特別脆。"],
            scripts:[
                ["你今天做了什麼？","吃竹子，然後休息。","休息完呢？","再吃一點，這叫規律。"],
                ["要不要一起運動？","我正在運動呀，慢慢翻身。","這樣算運動嗎？","算，做完還要躺下來恢復。"]]),
        // dino
        Nature(drowsy:[21,22,23,0,1,2,3,4,5],calm:0.85,initiative:0.5,
            greet:"隊長報到！今天去哪裡探險？",
            wait:"任務進行中，我守住洞口！",
            lines:[.tired:"小恐龍需要…回洞裡充電。",.lonely:"探險隊只剩我一個了嗎？",
                .cuddly:"你是我最重要的隊員！",.happy:"今天的吼聲特別響亮，吼！"],
            scripts:[
                ["你真的是恐龍嗎？","當然！只是還在長大。","長大想做什麼？","保護大家的小屋，吼！"],
                ["桌面的另一邊有什麼？","有一座圖示堆成的高山。","你爬上去過嗎？","爬到一半，先回來吃點心。"]])
    ]
}
extension Friend {
    var nature:Nature {Nature.all[rawValue]}
}

extension Controller {
    var drowsy:Bool {bot.friend.nature.drowsy.contains(Calendar.current.component(.hour,from:Date()))}
    func feel(_ event:Emotion.Event?=nil){
        let f=bot.friend
        var e=Emotion.of(f)
        e.advance(Date(),resting:mode == .sleep || mode == .home)
        if let event {e.feel(event)}
        var care=Care.of(f)
        care.advance(Date())
        care.save(f)
        Emotion.store[f]=e
        prefs.set(try? JSONEncoder().encode(e),forKey:"emotion."+f.name)
    }
    var feelings:String {
        let e=Emotion.of(bot.friend)
        return localized("心情 %@ · 體力 %@ · 陪伴 %@",String(Int(e.joy)),String(Int(e.energy)),String(Int(e.company)))
    }
    func greet(){
        guard murmurs,!runtime.quiet,tasks.running.isEmpty else{return}
        runtime.socialLine=bot.friend.nature.greet
        if !showingAlert {until=0}
    }
}
