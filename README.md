# NativeKeys 0.2 — 原生风格输入法实验工程

目标：iPhone 14 Pro Max，iOS 27，SideStore 独立安装（不是 LiveContainer 客体）。

## 当前实现
- UIKit 键盘扩展，浅色/深色布局参考用户提供的截图；26键、空白空格、搜索/回车、数字符号页、基础表情页、长按删除、Shift、长按空格横向移动光标、长按 123 切换中英文。
- 不自行绘制底部地球/麦克风空白栏，也不显示“拼”。系统如果要求提供切换键，会在按键行内提供地球键；系统自己绘制的底栏不可强制去掉。无语音、无网络请求、无后台保活、无完全访问。
- 候选栏保存未提交拼音；点击候选或空格提交，支持词频排序、完整匹配、基础分词组合、前缀补全、展开候选。尚无真正的苹果式宿主内 marked-text 编辑、智能联想、简拼、模糊音、自动纠错、个人学习、双拼、九键、完整符号与表情、按键弹出、滑行输入、原生震动/音效及边缘触控纠错。不是完整 Rime 引擎；不使用苹果私有词库。Shift 在中文状态下切入英文大写模式，长按 123 切回中文。
- 词库：Apache-2.0 Rime pinyin_simp（上游源文件约 65k 行，实际有效词条由构建日志给出）。编译时下载，转换为 TSV，保留许可证和 Git 修订号；手机离线查询。此版本构建时取 master 最新提交，尚未锁定，后续稳定版应固定版本。
- 长按空格只移动真实插入点，不能更改宿主应用光标的渲染或动画。

## 编译
1. 新建独立 GitHub 仓库（不要覆盖 Motion120）。解压并上传 App、Keyboard、Shared、Scripts、Tests、project.yml 以及隐藏目录 .github/workflows/build.yml。
2. Actions → Build NativeKeys unsigned IPA → Run workflow。使用已验证过的 macos-26-intel runner。构建会下载词库并运行 Swift 测试，检查 IPA 内键盘扩展和词库。
3. 下载 Actions artifact 并解压 NativeKeys-v0.2-unsigned.ipa。用 SideStore 独立安装，保留所有扩展；不要作为 LiveContainer 的普通应用导入。主 App 和扩展需要相应 App ID；续签与名额受账户限制。
4. 设置 → 通用 → 键盘 → 键盘 → 添加新键盘 → NativeKeys（无需完全访问）。密码等系统限制输入框仍使用系统键盘；一些 App 可禁止第三方键盘。

## 验收
先检查安装后是否出现 NativeKeys 键盘；备忘录测试 nihao、woshi、jintian、长按删除、长按空格移动、长按123切换英文、搜索与换行、亮暗模式和截图中底部区域。若候选排序不好或按键手感不同属于本版待优化项。请勿输入敏感内容进行测试。

## 验证边界
本地 Linux Swift 对引擎小样本执行了断言测试，Swift 源码通过语法解析；未运行 Xcode、未签名、未验证 SideStore 注册及真实 UI，当前环境无法联网获取完整词库，实际词库测试在 Actions 中运行。本工程为首版可编译候选，不是已验证 IPA。

## V0.2 更新与安装排查（优先阅读）
- 新版按两张1290像素参考图的按键横向位置、行距、高度、颜色重做，空格无字，不绘制底部栏。无拼音时保留参考图的空候选栏，不显示展开箭头。若系统要求切换入口，在候选栏放置地球键，不挤压底排。系统保留的底栏无法保证移除。
- 主程序新增明暗预览与安装包检查。检查扩展、可执行文件、词库和 Bundle ID 前缀；不代表签名或注册成功。词库引擎保持旧版。
- 构建输出 NativeKeys-v0.2-unsigned.ipa 及 NativeKeys-package-check.txt。CI 校验 ZIP 内部扩展、主从 ID、主类、版本、词库和可执行文件。
- 使用 SideStore My Apps 的 + 安装，不能导入 LiveContainer。遇到 App Contains Extensions，保留 NativeKeysKeyboard，优先选择为扩展注册独立 App ID（若界面提供）。不要选 Remove App Extensions。旧版本可先卸载再装（会清空该测试 App 数据），安装后打开 App 看检查结果，再查设置中的第三方键盘。没有注册成功时不要反复消耗 App ID，先反馈诊断、安装时所选扩展选项及是否在桌面有独立图标。
- 如扩展存在但仍不显示，可能是 SideStore 签名/配置文件或 iOS 注册兼容性；仅修改源代码不能保证修复。不要删除 LiveContainer 或 SideStore 本身。
- 本地仅测试引擎、布局数学和 Swift 语法，不具备 iOS SDK，尚未实测 Xcode、签名、注册、UI。
