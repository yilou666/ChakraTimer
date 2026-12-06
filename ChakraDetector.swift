import CoreVideo
import CoreGraphics
import Foundation

/// 查克拉条检测器（支持多条 ROI：己方 + 对方）
/// 思路：把每个 ROI 横向切成 200 列，每列取纵向平均亮度 → 一维剖面；
/// 与该 ROI 上一帧剖面比较，任一 ROI 变化率超阈值就判定"被扣"。
/// 只看灰度，不认颜色，换皮肤/换版本都稳。
final class ChakraDetector {

    private(set) var lastFrameSize: String = "-"
    private(set) var lastMaxRatio: Double = 0

    private var lastProfiles: [[Double]] = []
    private var lastTriggerAt = Date.distantPast
    private var frameCounter = 0

    var onTrigger: (() -> Void)?

    func reset() {
        lastProfiles = []
        lastTriggerAt = .distantPast
        frameCounter = 0
    }

    func process(_ pixelBuffer: CVPixelBuffer) {
        let cfg = AppConfig.shared
        frameCounter += 1
        if frameCounter % max(1, cfg.frameDivider) != 0 { return }

        lastFrameSize = "\(CVPixelBufferGetWidth(pixelBuffer))x\(CVPixelBufferGetHeight(pixelBuffer))"
        let ready = (lastProfiles.count == cfg.rois.count)
        var newProfiles: [[Double]] = []
        newProfiles.reserveCapacity(cfg.rois.count)
        var maxRatio = 0.0

        for (i, roi) in cfg.rois.enumerated() {
            let current = columnProfile(pixelBuffer, roi: roi)
            let previous: [Double]? = ready ? lastProfiles[i] : nil

            if let cur = current, let prev = previous, cur.count == prev.count, !cur.isEmpty {
                var diff = 0.0
                var base = 0.0
                for k in 0..<cur.count {
                    diff += abs(cur[k] - prev[k])
                    base += abs(prev[k])
                }
                let avg = base / Double(cur.count)
                if avg >= 8 {                       // 全黑（切场景）时不判
                    maxRatio = max(maxRatio, diff / base)
                }
            }
            newProfiles.append(current ?? previous ?? [])
        }
        lastProfiles = newProfiles
        lastMaxRatio = maxRatio

        guard maxRatio > cfg.changeThreshold else { return }
        guard Date().timeIntervalSince(lastTriggerAt) > cfg.cooldown else { return }

        lastTriggerAt = Date()
        onTrigger?()
    }

    // MARK: - 取 ROI 的列亮度剖面
    private func columnProfile(_ pb: CVPixelBuffer, roi: CGRect) -> [Double]? {
        let w = CVPixelBufferGetWidth(pb)
        let h = CVPixelBufferGetHeight(pb)
        guard w > 0, h > 0 else { return nil }

        let x0 = max(0, Int(roi.minX * CGFloat(w)))
        let x1 = min(w, Int(roi.maxX * CGFloat(w)))
        let y0 = max(0, Int(roi.minY * CGFloat(h)))
        let y1 = min(h, Int(roi.maxY * CGFloat(h)))
        guard x1 > x0 + 8, y1 > y0 + 2 else { return nil }

        CVPixelBufferLockBaseAddress(pb, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pb, .readOnly) }

        let fmt = CVPixelBufferGetPixelFormatType(pb)
        let cols = 200
        var sum = [Double](repeating: 0, count: cols)
        var cnt = [Int](repeating: 0, count: cols)
        let spanX = CGFloat(x1 - x0)

        let isYUV = (fmt == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange ||
                     fmt == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange)

        if isYUV, let base = CVPixelBufferGetBaseAddressOfPlane(pb, 0) {
            let stride = CVPixelBufferGetBytesPerRowOfPlane(pb, 0)
            let p = base.assumingMemoryBound(to: UInt8.self)
            var y = y0
            while y < y1 {
                var x = x0
                while x < x1 {
                    let c = min(cols - 1, Int(CGFloat(x - x0) / spanX * CGFloat(cols)))
                    sum[c] += Double(p[y * stride + x])
                    cnt[c] += 1
                    x += 2
                }
                y += 1
            }
        } else if let base = CVPixelBufferGetBaseAddress(pb) {
            let stride = CVPixelBufferGetBytesPerRow(pb)
            let p = base.assumingMemoryBound(to: UInt8.self)
            var y = y0
            while y < y1 {
                var x = x0
                while x < x1 {
                    let idx = y * stride + x * 4
                    let b = Double(p[idx]), g = Double(p[idx + 1]), r = Double(p[idx + 2])
                    let lum = 0.114 * b + 0.587 * g + 0.299 * r
                    let c = min(cols - 1, Int(CGFloat(x - x0) / spanX * CGFloat(cols)))
                    sum[c] += lum
                    cnt[c] += 1
                    x += 2
                }
                y += 1
            }
        } else {
            return nil
        }

        var out = [Double](repeating: 0, count: cols)
        for i in 0..<cols where cnt[i] > 0 {
            out[i] = sum[i] / Double(cnt[i])
        }
        return out
    }
}
