import SwiftUI

@main struct NativeKeysApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}
struct ContentView: View {
    @State private var sample = ""
    var body: some View {
        NavigationStack {
            Form {
                Section("安装与启用") {
                    Text("使用 SideStore 独立安装，保留键盘扩展。设置 → 通用 → 键盘 → 键盘 → 添加新键盘 → NativeKeys。无需完全访问。")
                    Text("不能作为 LiveContainer 内的普通客体应用安装。")
                    Button("打开设置") { if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) } }
                }
                Section("输入测试") { TextEditor(text: $sample).frame(minHeight: 120) }
                Section("操作") {
                    Text("长按 123 切换中英文；长按空格左右滑动移动光标；长按删除连续删除。候选词横向滑动。")
                    Text("本版没有语音、网络权限请求或后台服务。系统底栏可能保留；需要切换键盘时仍会提供地球键。")
                }
                Section("词库与限制") {
                    Text("Rime pinyin_simp（Apache-2.0），构建时打包离线词典。第一版并非苹果原生输入引擎。")
                    Link("词库来源及许可证", destination: URL(string: "https://github.com/rime/rime-pinyin-simp")!)
                }
            }.navigationTitle("NativeKeys 0.1")
        }
    }
}
