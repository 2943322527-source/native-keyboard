import UIKit

final class KeyboardController: UIInputViewController {
    private let stack = UIStackView()
    private let candidateScroll = UIScrollView()
    private let candidatesStack = UIStackView()
    private var engine: PinyinEngine?
    private var composing = ""
    private var choices: [String] = []
    private var chinese = true, shifted = false, caps = false, numeric = false, emoji = false
    private var expanded = false
    private var heightRule: NSLayoutConstraint?
    private var candidateWidth: NSLayoutConstraint?
    private var candidateHeight: NSLayoutConstraint?
    private var repeatTimer: Timer?
    private var lastShift = Date.distantPast
    private var spaceOrigin: CGFloat = 0
    private var spaceTracking = false
    private weak var spaceButton: UIButton?
    private var generation = 0
    private var dark: Bool { textDocumentProxy.keyboardAppearance == .dark || (textDocumentProxy.keyboardAppearance == .default && traitCollection.userInterfaceStyle == .dark) }
    private var ink: UIColor { dark ? .white : .black }
    private var bg: UIColor { dark ? UIColor(white: 0.13, alpha: 1) : UIColor(red: 0.88, green: 0.89, blue: 0.90, alpha: 1) }
    private var keyColor: UIColor { dark ? UIColor(white: 0.27, alpha: 1) : UIColor(white: 0.99, alpha: 1) }
    override func viewDidLoad() {
        super.viewDidLoad()
        stack.axis = .vertical; stack.spacing = 8; stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 6), stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -6), stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 4), stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -4)])
        let h = view.heightAnchor.constraint(equalToConstant: 264); h.priority = .init(999); h.isActive = true; heightRule = h
        candidateScroll.showsHorizontalScrollIndicator = false
        candidatesStack.axis = .horizontal; candidatesStack.spacing = 8; candidatesStack.alignment = .fill; candidatesStack.translatesAutoresizingMaskIntoConstraints = false
        candidateScroll.addSubview(candidatesStack)
        NSLayoutConstraint.activate([candidatesStack.leadingAnchor.constraint(equalTo: candidateScroll.contentLayoutGuide.leadingAnchor), candidatesStack.trailingAnchor.constraint(equalTo: candidateScroll.contentLayoutGuide.trailingAnchor), candidatesStack.topAnchor.constraint(equalTo: candidateScroll.contentLayoutGuide.topAnchor), candidatesStack.bottomAnchor.constraint(equalTo: candidateScroll.contentLayoutGuide.bottomAnchor)])
        candidateHeight = candidatesStack.heightAnchor.constraint(equalTo: candidateScroll.frameLayoutGuide.heightAnchor); candidateHeight?.isActive = true
        candidateWidth = candidatesStack.widthAnchor.constraint(equalTo: candidateScroll.frameLayoutGuide.widthAnchor)
        rebuild()
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let url = Bundle.main.url(forResource: "Pinyin", withExtension: "tsv"), let content = try? String(contentsOf: url, encoding: .utf8) else { DispatchQueue.main.async { self?.refreshCandidates() }; return }
            let loaded = PinyinEngine(tsv: content)
            DispatchQueue.main.async { self?.engine = loaded; self?.refreshCandidates() }
        }
    }
    override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); rebuild() }
    override func viewWillDisappear(_ animated: Bool) { super.viewWillDisappear(animated); stopDelete(); composing = ""; generation += 1 }
    override func textDidChange(_ textInput: UITextInput?) { super.textDidChange(textInput); if composing.isEmpty { refreshCandidates() } }
    override func selectionDidChange(_ textInput: UITextInput?) { super.selectionDidChange(textInput); if !composing.isEmpty { composing = ""; refreshCandidates() } }
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) { super.traitCollectionDidChange(previousTraitCollection); if isViewLoaded { rebuild() } }
    private func clear(_ s: UIStackView) { for v in s.arrangedSubviews { s.removeArrangedSubview(v); v.removeFromSuperview() } }
    private func key(_ title: String, symbol: String? = nil, size: CGFloat = 23, blue: Bool = false, action: @escaping () -> Void) -> UIButton {
        let b = UIButton(type: .system)
        b.backgroundColor = blue ? .systemBlue : keyColor; b.tintColor = blue ? .white : ink
        b.setTitleColor(blue ? .white : ink, for: .normal); b.titleLabel?.font = .systemFont(ofSize: size); b.layer.cornerRadius = 9; b.layer.cornerCurve = .continuous
        if let symbol { b.setImage(UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: size, weight: .regular)), for: .normal); b.accessibilityLabel = title } else { b.setTitle(title, for: .normal) }
        b.addAction(UIAction { _ in action() }, for: .touchUpInside)
        b.addAction(UIAction { [weak b] _ in b?.alpha = 0.62 }, for: .touchDown)
        b.addAction(UIAction { [weak b] _ in b?.alpha = 1 }, for: [.touchUpInside, .touchUpOutside, .touchCancel, .touchDragExit])
        return b
    }
    private func row(_ items: [(UIButton, CGFloat)], inset: CGFloat = 0) {
        let wrap = UIView(); let r = UIStackView(); r.axis = .horizontal; r.spacing = 5; r.distribution = .fill; r.translatesAutoresizingMaskIntoConstraints = false
        wrap.addSubview(r); NSLayoutConstraint.activate([r.leadingAnchor.constraint(equalTo: wrap.leadingAnchor, constant: inset), r.trailingAnchor.constraint(equalTo: wrap.trailingAnchor, constant: -inset), r.topAnchor.constraint(equalTo: wrap.topAnchor), r.bottomAnchor.constraint(equalTo: wrap.bottomAnchor)])
        for (b, _) in items { r.addArrangedSubview(b) }
        if let first = items.first { for (b, w) in items.dropFirst() { b.widthAnchor.constraint(equalTo: first.0.widthAnchor, multiplier: w / first.1).isActive = true } }
        stack.addArrangedSubview(wrap)
    }
    private func rebuild() {
        guard isViewLoaded else { return }; view.backgroundColor = bg; clear(stack)
        let top = UIStackView(); top.axis = .horizontal; top.spacing = 6
        top.addArrangedSubview(candidateScroll)
        let toggle = key("候选", symbol: expanded ? "chevron.up" : "chevron.down", size: 17) { [weak self] in self?.expanded.toggle(); self?.rebuild() }
        toggle.backgroundColor = .clear; toggle.widthAnchor.constraint(equalToConstant: 32).isActive = true; top.addArrangedSubview(toggle)
        candidateHeight?.isActive = !expanded; candidateWidth?.isActive = expanded; candidatesStack.axis = expanded ? .vertical : .horizontal; candidateScroll.showsVerticalScrollIndicator = expanded
        top.heightAnchor.constraint(equalToConstant: expanded ? 136 : 40).isActive = true; stack.addArrangedSubview(top)
        heightRule?.constant = expanded ? 360 : 264
        let rows: [String] = emoji ? ["😀😃😄😁😆😅😂🙂🙃😉", "😊😍🥰😘😎🤔😭😅😴", "👍❤️🙏🎉🔥✨🥹"] : numeric ? ["1234567890", "@#$%&*()-", "!?.,:;'"] : ["qwertyuiop", "asdfghjkl", "zxcvbnm"]
        for (i, letters) in rows.enumerated() {
            var buttons: [(UIButton, CGFloat)] = []
            if i == 2 { buttons.append((key("Shift", symbol: caps ? "capslock.fill" : shifted ? "shift.fill" : "shift", size: 21) { [weak self] in self?.shift() }, 1.35)) }
            for c in letters { let value = (shifted && !numeric && !emoji) ? String(c).uppercased() : String(c); buttons.append((key(value) { [weak self] in self?.type(value) }, 1)) }
            if i == 2 {
                let del = key("删除", symbol: "delete.left", size: 21) { [weak self] in self?.delete() }
                let hold = UILongPressGestureRecognizer(target: self, action: #selector(holdDelete(_:))); hold.minimumPressDuration = 0.35; del.addGestureRecognizer(hold); buttons.append((del, 1.35))
            }
            row(buttons, inset: i == 1 ? 21 : 0)
        }
        let mode = key(numeric || emoji ? "ABC" : "123", size: 18) { [weak self] in guard let self else { return }; self.commit(); if self.numeric || self.emoji { self.numeric = false; self.emoji = false } else { self.numeric = true }; self.rebuild() }
        let face = key("表情", symbol: "face.smiling", size: 21) { [weak self] in guard let self else { return }; self.commit(); self.emoji.toggle(); self.numeric = false; self.rebuild() }
        let space = key("", size: 17) { [weak self] in self?.space() }; space.accessibilityLabel = "空格"; spaceButton = space
        let hold = UILongPressGestureRecognizer(target: self, action: #selector(moveCaret(_:))); hold.minimumPressDuration = 0.25; space.addGestureRecognizer(hold)
        let rt = textDocumentProxy.returnKeyType ?? .default
        let symbol: String = rt == .search ? "magnifyingglass" : (rt == .send || rt == .go || rt == .done ? "arrow.up" : "return")
        let enter = key("回车", symbol: symbol, size: 22, blue: rt != .default) { [weak self] in guard let self else { return }; if !self.composing.isEmpty { self.commit() } else { self.textDocumentProxy.insertText("\n") } }
        var bottom: [(UIButton, CGFloat)] = [(mode,1.25),(face,1.25),(space,5.45),(enter,2.65)]
        // iOS requires a switch-key affordance if needsInputModeSwitchKey is true.
        if needsInputModeSwitchKey {
            let globe = key("切换键盘", symbol: "globe", size: 17) { }
            globe.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
            bottom.insert((globe,0.85), at: 0)
        }
        let lang = UILongPressGestureRecognizer(target: self, action: #selector(switchLanguage(_:))); lang.minimumPressDuration = 0.45; mode.addGestureRecognizer(lang)
        row(bottom)
        let keyRows = Array(stack.arrangedSubviews.dropFirst()); if let first = keyRows.first { for other in keyRows.dropFirst() { other.heightAnchor.constraint(equalTo: first.heightAnchor).isActive = true } }
        refreshCandidates()
    }
    private func refreshCandidates() {
        generation += 1; let id = generation; let raw = composing
        clear(candidatesStack); choices = []
        if raw.isEmpty { return }
        let p = UILabel(); p.text = raw; p.textColor = ink.withAlphaComponent(0.7); p.font = .systemFont(ofSize: 14); candidatesStack.addArrangedSubview(p)
        guard let engine else { return }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let words = engine.candidates(raw, limit: 45)
            DispatchQueue.main.async {
                guard let self, self.generation == id else { return }; self.choices = words
                func wordButton(_ w: String) -> UIButton { let b = self.key(w, size: 19) { [weak self] in self?.commit(w) }; b.backgroundColor = .clear; b.contentEdgeInsets = .init(top: 0,left: 6,bottom: 0,right: 6); return b }
                if self.expanded {
                    for start in stride(from: 0, to: words.count, by: 4) {
                        let line = UIStackView(); line.axis = .horizontal; line.distribution = .fillEqually; line.spacing = 4
                        for w in words[start..<min(start+4, words.count)] { line.addArrangedSubview(wordButton(w)) }
                        line.heightAnchor.constraint(equalToConstant: 36).isActive = true; self.candidatesStack.addArrangedSubview(line)
                    }
                } else { for w in words { self.candidatesStack.addArrangedSubview(wordButton(w)) } }
                self.candidateScroll.setContentOffset(.zero, animated: false)
            }
        }
    }
    private func type(_ value: String) {
        if chinese && !numeric && !emoji && value.count == 1 && value.lowercased().range(of: "^[a-z]$", options: .regularExpression) != nil && composing.count < 48 { composing += value.lowercased(); refreshCandidates() }
        else { commit(); textDocumentProxy.insertText(value) }
        if shifted && !caps { shifted = false; rebuild() }
    }
    private func commit(_ selected: String? = nil) { guard !composing.isEmpty else { return }; let text = selected ?? (choices.first ?? engine?.candidates(composing,limit:1).first ?? composing); composing = ""; refreshCandidates(); textDocumentProxy.insertText(text) }
    private func space() { if composing.isEmpty { textDocumentProxy.insertText(" ") } else { commit() } }
    private func delete() { if composing.isEmpty { textDocumentProxy.deleteBackward() } else { composing.removeLast(); refreshCandidates() } }
    private func shift() { if chinese && !numeric && !emoji { chinese = false; commit(); shifted = true } else if Date().timeIntervalSince(lastShift) < 0.3 && !numeric && !emoji { caps = true; shifted = true } else { shifted.toggle(); caps = false }; lastShift = Date(); rebuild() }
    @objc private func switchLanguage(_ g: UILongPressGestureRecognizer) { if g.state == .began { commit(); chinese.toggle(); numeric = false; emoji = false; shifted = false; caps = false; rebuild() } }
    @objc private func holdDelete(_ g: UILongPressGestureRecognizer) { if g.state == .began { delete(); stopDelete(); repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.10, repeats: true) { [weak self] _ in self?.delete() } } else if [.ended,.cancelled,.failed].contains(g.state) { stopDelete() } }
    private func stopDelete() { repeatTimer?.invalidate(); repeatTimer = nil }
    @objc private func moveCaret(_ g: UILongPressGestureRecognizer) {
        let x = g.location(in: view).x
        if g.state == .began { commit(); spaceOrigin = x; spaceTracking = true; spaceButton?.alpha = 0.6 }
        else if g.state == .changed && spaceTracking { let steps = Int((x-spaceOrigin)/13); if steps != 0 { textDocumentProxy.adjustTextPosition(byCharacterOffset: steps); spaceOrigin += CGFloat(steps)*13 } }
        else { spaceTracking = false; spaceButton?.alpha = 1 }
    }
}
