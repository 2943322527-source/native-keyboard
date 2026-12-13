import Foundation
@main struct EngineTests {
    static func main() throws {
        for width: CGFloat in [320, 390, 430, 480] {
            for (r,n) in [10,9,9,4].enumerated() {
                let f = KeyboardLayout.frames(row:r,width:width,height:45)
                precondition(f.count == n && f.first!.minX >= 0 && f.last!.maxX <= width)
                for i in 1..<f.count { precondition(f[i-1].maxX < f[i].minX) }
            }
        }
        precondition(KeyboardLayout.height(430) == 271)
        let e = PinyinEngine(tsv: "ni\t你\t100\nni\t尼\t10\nhao\t好\t90\nnihao\t你好\t200\nwo\t我\t500\nshi\t是\t600\n")
        precondition(e.candidates("nihao").first == "你好")
        precondition(e.candidates("woshi").contains("我是"))
        precondition(e.candidates("ni").first == "你")
        precondition(e.candidates("nih").contains("你好"))
        precondition(e.candidates("").isEmpty)
        precondition(e.candidates("xxxxxx").isEmpty)
        if CommandLine.arguments.count > 1 {
            let real = PinyinEngine(tsv: try String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8))
            precondition(real.ready)
            precondition(real.candidates("ni").contains("你"))
            precondition(real.candidates("hao").contains("好"))
            print("Real dictionary loaded; nihao: \(real.candidates("nihao").prefix(8))")
        }
        print("Engine tests passed")
    }
}
