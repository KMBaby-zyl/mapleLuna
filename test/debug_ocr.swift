import Foundation
import Vision
import AppKit
let path = CommandLine.arguments[1]
guard let image = NSImage(contentsOfFile: path),
      let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { exit(0) }
let request = VNRecognizeTextRequest()
request.recognitionLevel = .fast
request.usesLanguageCorrection = false
request.recognitionLanguages = ["en-US"]
try? VNImageRequestHandler(cgImage: cgImage, options: [:]).perform([request])
for obs in request.results ?? [] {
    if let cand = obs.topCandidates(1).first {
        print("[\(cand.string)] conf=\(cand.confidence)")
    }
}
