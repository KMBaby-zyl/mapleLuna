import Foundation
import Vision
import AppKit

// Usage: swift ocr_guard.swift <image.png>
// Prints 1.000 if GUARD text found, else best partial score 0.xxx
let path = CommandLine.arguments[1]
guard let image = NSImage(contentsOfFile: path),
      let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    print("0.000")
    exit(0)
}

let request = VNRecognizeTextRequest()
request.recognitionLevel = .fast
request.usesLanguageCorrection = false
request.recognitionLanguages = ["en-US"]

let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
try? handler.perform([request])
// 第二遍：分块放大识别，boss 不一定在中间，覆盖全图
if (request.results ?? []).allSatisfy({ !($0.topCandidates(1).first?.string.contains("GUARD") ?? false) }) {
    let tileW = cgImage.width / 2, tileH = cgImage.height / 2
    for ty in [0, tileH / 2, tileH] {
        for tx in [0, tileW / 2, tileW] {
            let rect = CGRect(x: tx, y: ty, width: tileW, height: tileH)
            guard let cropped = cgImage.cropping(to: rect) else { continue }
            let req2 = VNRecognizeTextRequest()
            req2.recognitionLevel = .accurate
            req2.usesLanguageCorrection = false
            req2.recognitionLanguages = ["en-US"]
            try? VNImageRequestHandler(cgImage: cropped, options: [:]).perform([req2])
            for obs in req2.results ?? [] {
                guard let cand = obs.topCandidates(1).first else { continue }
                let raw = cand.string
                if raw.contains(".png") || raw.contains(".lua") || raw.contains("SCORE") || raw.contains("攻击") || raw.contains("暂停") || raw.contains("监测") { continue }
                if raw.contains("GUARD") && !raw.contains("GUARD_") && !raw.contains("GUARD.") {
                    print("1.000")
                    exit(0)
                }
            }
        }
    }
}
var best = 0.0
for obs in request.results ?? [] {
    guard let cand = obs.topCandidates(1).first else { continue }
    let raw = cand.string
    if raw.contains(".png") || raw.contains(".lua") || raw.contains("SCORE") || raw.contains("攻击") || raw.contains("暂停") || raw.contains("监测") { continue }
    let text = raw  // 只认大写 GUARD，避开文件名 guard
    if text.contains("GUARD") && !text.contains("GUARD_") && !text.contains("GUARD.") {
        best = 1.0
    }
}
print(String(format: "%.3f", best))
