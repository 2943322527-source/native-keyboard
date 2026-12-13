import Foundation

struct PinyinEngine {
    struct Word: Equatable { let text: String; let weight: Int }
    private let index: [String: [Word]]
    private let keys: [String]
    init(tsv: String) {
        var data: [String: [Word]] = [:]
        for line in tsv.split(whereSeparator: \.isNewline) {
            let f = line.split(separator: "\t", omittingEmptySubsequences: false)
            guard f.count == 3, let w = Int(f[2]), !f[1].isEmpty else { continue }
            data[String(f[0]), default: []].append(Word(text: String(f[1]), weight: w))
        }
        index = data.mapValues { words in
            var seen = Set<String>()
            return Array(words.sorted { $0.weight == $1.weight ? $0.text < $1.text : $0.weight > $1.weight }.filter { seen.insert($0.text).inserted }.prefix(80))
        }
        keys = index.keys.sorted()
    }
    var ready: Bool { !keys.isEmpty }
    func candidates(_ raw: String, limit: Int = 30) -> [String] {
        let q = raw.lowercased().replacingOccurrences(of: "'", with: "")
        guard !q.isEmpty, q.count <= 48 else { return [] }
        var result: [String] = [], seen = Set<String>()
        func add(_ s: String) { if result.count < limit && seen.insert(s).inserted { result.append(s) } }
        for w in (index[q] ?? []).prefix(12) { add(w.text) }
        // Weighted segmentation: best complete sentence composed of dictionary words.
        let chars = Array(q)
        var best: [(score: Double, text: String)?] = Array(repeating: nil, count: chars.count + 1)
        best[0] = (0, "")
        for i in 0..<chars.count {
            guard let prev = best[i] else { continue }
            for j in (i+1)...min(chars.count, i+24) {
                guard let w = index[String(chars[i..<j])]?.first else { continue }
                let score = prev.score + log(Double(max(0, w.weight)) + 1) - 18
                if best[j] == nil || score > best[j]!.score { best[j] = (score, prev.text + w.text) }
            }
        }
        if let sentence = best[chars.count] { add(sentence.text) }
        for w in index[q] ?? [] { add(w.text) }
        var low = 0, high = keys.count
        while low < high { let mid = (low + high) / 2; if keys[mid] < q { low = mid + 1 } else { high = mid } }
        var matches: [Word] = []
        for k in keys.dropFirst(low).prefix(300) {
            guard k.hasPrefix(q) else { break }
            if k != q { matches.append(contentsOf: (index[k] ?? []).prefix(2)) }
        }
        for w in matches.sorted(by: { $0.weight > $1.weight }) { add(w.text) }
        return result
    }
}
