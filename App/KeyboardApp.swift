import SwiftUI

@main struct NativeKeysApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}
struct ContentView: View {
    @State private var sample = ""
    @State private var darkPreview = false
    @State private var report = ""
    private func inspect() {
        guard let root = Bundle.main.builtInPlugInsURL,
              let urls = try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil),
              let ext = urls.compactMap({ Bundle(url: $0) }).first(where: {
                  ($0.infoDictionary?["NSExtension"] as? [String: Any])?["NSExtensionPointIdentifier"] as? String == "com.apple.keyboard-service"
              }) else {
            report = "未找到键盘扩展：可能在签名安装时被删除，或作为 LiveContainer 客体导入。"; return
        }
        let executable = ext.executableURL.map { FileManager.default.fileExists(atPath: $0.path) } ?? false
        let dict = ext.url(forResource: "Pinyin", withExtension: "tsv") != nil
        let parent = Bundle.main.bundleIdentifier ?? "?"
        let child = ext.bundleIdentifier ?? "?"
        let prefix = child.hasPrefix(parent + ".")
        let active = UITextInputMode.activeInputModes.contains { $0.primaryLanguage?.hasPrefix("zh") == true }
        report = "键盘扩展：存在\n可执行文件：\(executable ? "存在" : "缺失")\n离线词库：\(dict ? "存在" : "缺失")\n主 App ID：\(parent)\n扩展 ID：\(child)\nID 前缀：\(prefix ? "匹配" : "不匹配")\n已启用中文输入模式：\(active ? "有（不一定是 NativeKeys）" : "未检测到")\n注意：文件存在不代表 iOS 已注册或签名有效。"
    }
    var body: some View {
        NavigationStack {
            Form {
                Section("扩展安装检查") {
                    Text(report.isEmpty ? "点击下方检查安装包。" : report).font(.footnote).textSelection(.enabled)
                    Button("重新检查") { inspect() }
                    Button("复制检查结果") { UIPasteboard.general.string = report }
                    Text("在 SideStore 的 My Apps 独立安装 IPA，保留键盘扩展；优先尝试为扩展单独注册 App ID。设置 → 通用 → 键盘 → 键盘 → 添加新键盘，在第三方键盘中查找 NativeKeys 或中文。无需完全访问。")
                }
                Section("外观预览（不代表已注册）") {
                    Toggle("深色预览", isOn: $darkPreview)
                    ReferencePreview(dark: darkPreview).listRowInsets(EdgeInsets())
                    Text("预览仅绘制键盘自身区域，未包含 iOS 强制的底栏。")
                }
                Section("输入测试") { TextEditor(text: $sample).frame(minHeight: 100) }
                Section("操作") {
                    Text("长按123切换中英文；长按空格左右移动光标；长按删除连续删除。系统要求切换键时仅在候选栏提供入口，不改变底排比例。")
                    Text("完全离线，无后台保活。词库为 Rime pinyin_simp，自研基础引擎，不是苹果原生引擎。")
                }
            }.navigationTitle("NativeKeys 0.2").onAppear { inspect() }
        }
    }
}
private struct ReferencePreview: View {
    let dark: Bool
    private let rows = [Array("qwertyuiop").map(String.init), Array("asdfghjkl").map(String.init), ["shift"] + Array("zxcvbnm").map(String.init) + ["delete.left"], ["123", "face.smiling", "", "magnifyingglass"]]
    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let scale = KeyboardLayout.scale(w)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 24).fill(dark ? Color(white: 34/255) : Color(red: 226/255, green: 227/255, blue: 231/255))
                ForEach(0..<4, id: \.self) { r in
                    let frames = KeyboardLayout.frames(row: r, width: w, height: KeyboardLayout.keyHeight * scale)
                    ForEach(rows[r].indices, id: \.self) { i in
                        let f = frames[i]
                        let label = rows[r][i]
                        let blue = r == 3 && i == 3
                        ZStack {
                            RoundedRectangle(cornerRadius: KeyboardLayout.radius * scale).fill(blue ? Color(red: 0, green: 122/255, blue: 245/255) : (dark ? Color(white: 69/255) : Color(white: 254/255)))
                            if ["shift", "delete.left", "face.smiling", "magnifyingglass"].contains(label) { Image(systemName: label).font(.system(size: 23 * scale)) }
                            else { Text(label).font(.system(size: (label == "123" ? 18 : KeyboardLayout.letterSize) * scale)) }
                        }.foregroundStyle(blue || dark ? Color.white : Color.black)
                            .frame(width: f.width, height: f.height)
                            .position(x: f.midX, y: (KeyboardLayout.candidateHeight + KeyboardLayout.rowGap + CGFloat(r) * (KeyboardLayout.keyHeight + KeyboardLayout.rowGap)) * scale + f.height / 2)
                    }
                }
            }
        }.aspectRatio(430 / 271.0, contentMode: .fit).accessibilityLabel("参考键盘外观预览")
    }
}
