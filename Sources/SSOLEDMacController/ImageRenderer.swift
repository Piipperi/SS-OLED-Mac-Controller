import AppKit
import CoreGraphics
import Foundation
import ImageIO

enum ImageRenderer {
    static let width = 128
    static let height = 52
    static let bitmapLength = (width * height + 7) / 8

    static func blankBitmap() -> [UInt8] {
        Array(repeating: 0, count: bitmapLength)
    }

    static func blankCGImage() -> CGImage {
        render { _, _ in }
    }

    static func clockImage(date: Date, showsDate: Bool, usesPixelFont: Bool) -> CGImage {
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm"

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "EEE d MMM"

        let timeString = timeFormatter.string(from: date)
        let dateString = dateFormatter.string(from: date).uppercased()

        return render { context, _ in
            let background = NSRect(x: 0, y: 0, width: width, height: height)
            NSColor.black.setFill()
            background.fill()

            if usesPixelFont {
                let timeScale = showsDate ? 5 : 6
                let timeWidth = pixelTextWidth(timeString, scale: timeScale, spacing: timeScale)
                let timeY = showsDate ? 15 : 5
                drawPixelText(timeString, in: context, x: (width - timeWidth) / 2, y: timeY, scale: timeScale, spacing: timeScale)
            } else {
                let timeAttributes: [NSAttributedString.Key: Any] = [
                    .font: NSFont.monospacedDigitSystemFont(ofSize: showsDate ? 25 : 30, weight: .bold),
                    .foregroundColor: NSColor.white
                ]
                let timeSize = timeString.size(withAttributes: timeAttributes)
                let timeY: CGFloat = showsDate ? 10 : 13
                let timeOrigin = NSPoint(x: (CGFloat(width) - timeSize.width) / 2, y: timeY)
                timeString.draw(at: timeOrigin, withAttributes: timeAttributes)
            }

            if showsDate {
                if usesPixelFont {
                    let dateWidth = pixelTextWidth(dateString, scale: 1, spacing: 1)
                    drawPixelText(dateString, in: context, x: (width - dateWidth) / 2, y: 4, scale: 1, spacing: 1)
                } else {
                    let dateAttributes: [NSAttributedString.Key: Any] = [
                        .font: NSFont.monospacedSystemFont(ofSize: 9, weight: .medium),
                        .foregroundColor: NSColor.white
                    ]
                    let dateSize = dateString.size(withAttributes: dateAttributes)
                    let dateOrigin = NSPoint(x: (CGFloat(width) - dateSize.width) / 2, y: 37)
                    dateString.draw(at: dateOrigin, withAttributes: dateAttributes)
                }
            }
        }
    }

    static func systemStatsImage(
        snapshot: SystemSnapshot,
        showsDate: Bool,
        usesUnixCPUPercent: Bool,
        hidesMetricPercentSymbols: Bool,
        usesPixelFont: Bool
    ) -> CGImage {
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm"

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "EEE d MMM"

        let timeString = timeFormatter.string(from: snapshot.timestamp)
        let dateString = dateFormatter.string(from: snapshot.timestamp).uppercased()
        let rows = [
            ("CPU", hidesMetricPercentSymbols ? "\(snapshot.cpuPercent)" : "\(snapshot.cpuPercent)%"),
            ("GPU", snapshot.gpuPercent.map { hidesMetricPercentSymbols ? "\($0)" : "\($0)%" } ?? "--"),
            ("RAM", hidesMetricPercentSymbols ? "\(snapshot.ramPercent)" : "\(snapshot.ramPercent)%")
        ]

        return render { context, _ in
            NSColor.black.setFill()
            NSRect(x: 0, y: 0, width: width, height: height).fill()

            let dividerX: CGFloat = 62
            let leftWidth = dividerX - 4

            if usesPixelFont {
                let timeScale = 3
                let timeWidth = pixelTextWidth(timeString, scale: timeScale, spacing: timeScale)
                drawPixelText(
                    timeString,
                    in: context,
                    x: max(1, (Int(leftWidth) - timeWidth) / 2),
                    y: showsDate ? 10 : 11,
                    scale: timeScale,
                    spacing: timeScale
                )
            } else {
                let timeAttributes: [NSAttributedString.Key: Any] = [
                    .font: NSFont.monospacedDigitSystemFont(ofSize: showsDate ? 23 : 25, weight: .bold),
                    .foregroundColor: NSColor.white
                ]
                let timeSize = timeString.size(withAttributes: timeAttributes)
                let timeOrigin = NSPoint(x: max(1, (leftWidth - timeSize.width) / 2), y: showsDate ? 18 : 13)
                timeString.draw(at: timeOrigin, withAttributes: timeAttributes)
            }

            if showsDate {
                if usesPixelFont {
                    let dateWidth = pixelTextWidth(dateString, scale: 1, spacing: 1)
                    drawPixelText(dateString, in: context, x: max(1, (Int(leftWidth) - dateWidth) / 2), y: 38, scale: 1, spacing: 1)
                } else {
                    let dateAttributes: [NSAttributedString.Key: Any] = [
                        .font: NSFont.monospacedSystemFont(ofSize: 8, weight: .semibold),
                        .foregroundColor: NSColor.white
                    ]
                    let dateSize = dateString.size(withAttributes: dateAttributes)
                    let timeAttributes: [NSAttributedString.Key: Any] = [
                        .font: NSFont.monospacedDigitSystemFont(ofSize: showsDate ? 23 : 25, weight: .bold),
                        .foregroundColor: NSColor.white
                    ]
                    let timeSize = timeString.size(withAttributes: timeAttributes)
                    let timeX = max(1, (leftWidth - timeSize.width) / 2)
                    let dateX = max(1, timeX + (timeSize.width - dateSize.width) / 2)
                    let dateOrigin = NSPoint(x: dateX, y: 7)
                    dateString.draw(at: dateOrigin, withAttributes: dateAttributes)
                }
            }

            let labelX = 66
            let valueRightX = 126
            let rowY = [9, 24, 39]

            for (index, row) in rows.enumerated() {
                if usesPixelFont {
                    let valueWidth = pixelTextWidth(row.1, scale: 1, spacing: 1)
                    drawPixelText(row.0, in: context, x: labelX, y: rowY[index], scale: 1, spacing: 1)
                    drawPixelText(row.1, in: context, x: valueRightX - valueWidth, y: rowY[index], scale: 1, spacing: 1)
                } else {
                    let labelAttributes: [NSAttributedString.Key: Any] = [
                        .font: NSFont.monospacedSystemFont(ofSize: 7, weight: .semibold),
                        .foregroundColor: NSColor.white
                    ]
                    let valueAttributes: [NSAttributedString.Key: Any] = [
                        .font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .bold),
                        .foregroundColor: NSColor.white
                    ]
                    let compactValueAttributes: [NSAttributedString.Key: Any] = [
                        .font: NSFont.monospacedDigitSystemFont(ofSize: 9, weight: .bold),
                        .foregroundColor: NSColor.white
                    ]
                    let y = CGFloat(36 - index * 13)
                    row.0.draw(at: NSPoint(x: 78, y: y), withAttributes: labelAttributes)
                    let chosenAttributes = row.1.count >= 5 ? compactValueAttributes : valueAttributes
                    let valueSize = row.1.size(withAttributes: chosenAttributes)
                    row.1.draw(
                        at: NSPoint(x: CGFloat(width) - valueSize.width - 3, y: y - 1),
                        withAttributes: chosenAttributes
                    )
                }
            }
        }
    }

    static func audioVisualizerImage(
        levels: [Float],
        metrics: SystemSnapshot?,
        hidesPercentSymbols: Bool,
        usesUnixCPUPercent: Bool,
        usesPixelFont: Bool
    ) -> CGImage {
        render { context, _ in
            NSColor.black.setFill()
            NSRect(x: 0, y: 0, width: width, height: height).fill()

            let barCount = max(levels.count, 1)
            let spacing: CGFloat = 2
            let totalSpacing = CGFloat(barCount - 1) * spacing
            let availableWidth = CGFloat(width) - 8 - totalSpacing
            let barWidth = max(2, floor(availableWidth / CGFloat(barCount)))
            let metricsHeight: CGFloat = metrics == nil ? 0 : 9
            let baseline: CGFloat = metrics == nil ? 1 : 2
            let topPadding: CGFloat = metrics == nil ? 1 : 2
            let maxBarHeight = CGFloat(height) - baseline - topPadding - metricsHeight

            if let metrics {
                let values = [
                    formatMetric(metrics.cpuPercent, hidesPercentSymbols: hidesPercentSymbols, forcePercentSymbol: !hidesPercentSymbols),
                    formatMetric(metrics.gpuPercent ?? 0, hidesPercentSymbols: hidesPercentSymbols),
                    formatMetric(metrics.ramPercent, hidesPercentSymbols: hidesPercentSymbols)
                ]
                let topY = 2
                let cellWidth = width / 3

                for (index, value) in values.enumerated() {
                    if usesPixelFont {
                        let valueWidth = pixelTextWidth(value, scale: 1, spacing: 1)
                        let originX = index * cellWidth + (cellWidth - valueWidth) / 2
                        drawPixelText(value, in: context, x: originX, y: topY, scale: 1, spacing: 1)
                    } else {
                        let attributes: [NSAttributedString.Key: Any] = [
                            .font: NSFont.monospacedDigitSystemFont(ofSize: 7, weight: .semibold),
                            .foregroundColor: NSColor.white
                        ]
                        let valueSize = value.size(withAttributes: attributes)
                        let originX = CGFloat(index) * CGFloat(cellWidth) + (CGFloat(cellWidth) - valueSize.width) / 2
                        value.draw(at: NSPoint(x: originX, y: CGFloat(height) - 9), withAttributes: attributes)
                    }
                }
            }

            for (index, level) in levels.enumerated() {
                let clamped = CGFloat(max(0, min(level, 1)))
                let barHeight = max(2, round(clamped * maxBarHeight))
                let x = 4 + CGFloat(index) * (barWidth + spacing)
                let rect = NSRect(x: x, y: baseline, width: barWidth, height: barHeight)

                let path = NSBezierPath(roundedRect: rect, xRadius: 1, yRadius: 1)
                NSColor.white.setFill()
                path.fill()
            }
        }
    }

    private static func formatMetric(_ value: Int, hidesPercentSymbols: Bool, forcePercentSymbol: Bool = false) -> String {
        if forcePercentSymbol {
            return "\(value)%"
        }
        return hidesPercentSymbols ? "\(value)" : "\(value)%"
    }

    private static func pixelTextWidth(_ text: String, scale: Int, spacing: Int) -> Int {
        let characters = Array(text.uppercased())
        guard !characters.isEmpty else { return 0 }

        return characters.enumerated().reduce(0) { width, item in
            let glyphWidth = pixelGlyph(for: item.element).first?.count ?? 3
            let trailingSpacing = item.offset == characters.count - 1 ? 0 : spacing
            return width + glyphWidth * scale + trailingSpacing
        }
    }

    private static func drawPixelText(_ text: String, in context: CGContext, x: Int, y: Int, scale: Int, spacing: Int) {
        guard let data = context.data else { return }

        let bytes = data.assumingMemoryBound(to: UInt8.self.self)
        var cursorX = x

        for character in text.uppercased() {
            let glyph = pixelGlyph(for: character)
            for (rowIndex, row) in glyph.enumerated() {
                for (columnIndex, pixel) in row.enumerated() where pixel == "1" {
                    fillPixelBlock(
                        bytes,
                        x: cursorX + columnIndex * scale,
                        y: y + rowIndex * scale,
                        scale: scale
                    )
                }
            }

            cursorX += (glyph.first?.count ?? 3) * scale + spacing
        }
    }

    private static func fillPixelBlock(_ bytes: UnsafeMutablePointer<UInt8>, x: Int, y: Int, scale: Int) {
        for offsetY in 0 ..< scale {
            let pixelY = y + offsetY
            guard pixelY >= 0, pixelY < height else { continue }

            for offsetX in 0 ..< scale {
                let pixelX = x + offsetX
                guard pixelX >= 0, pixelX < width else { continue }

                let pixelOffset = (pixelY * width + pixelX) * 4
                bytes[pixelOffset] = 255
                bytes[pixelOffset + 1] = 255
                bytes[pixelOffset + 2] = 255
                bytes[pixelOffset + 3] = 255
            }
        }
    }

    private static func pixelGlyph(for character: Character) -> [String] {
        switch character {
        case "0": ["111", "101", "101", "101", "101", "101", "111"]
        case "1": ["010", "110", "010", "010", "010", "010", "111"]
        case "2": ["111", "001", "001", "111", "100", "100", "111"]
        case "3": ["111", "001", "001", "111", "001", "001", "111"]
        case "4": ["101", "101", "101", "111", "001", "001", "001"]
        case "5": ["111", "100", "100", "111", "001", "001", "111"]
        case "6": ["111", "100", "100", "111", "101", "101", "111"]
        case "7": ["111", "001", "001", "010", "010", "100", "100"]
        case "8": ["111", "101", "101", "111", "101", "101", "111"]
        case "9": ["111", "101", "101", "111", "001", "001", "111"]
        case "A": ["111", "101", "101", "111", "101", "101", "101"]
        case "B": ["110", "101", "101", "110", "101", "101", "110"]
        case "C": ["111", "100", "100", "100", "100", "100", "111"]
        case "D": ["110", "101", "101", "101", "101", "101", "110"]
        case "E": ["111", "100", "100", "110", "100", "100", "111"]
        case "F": ["111", "100", "100", "110", "100", "100", "100"]
        case "G": ["111", "100", "100", "101", "101", "101", "111"]
        case "H": ["101", "101", "101", "111", "101", "101", "101"]
        case "I": ["111", "010", "010", "010", "010", "010", "111"]
        case "J": ["001", "001", "001", "001", "001", "101", "111"]
        case "K": ["101", "101", "110", "100", "110", "101", "101"]
        case "L": ["100", "100", "100", "100", "100", "100", "111"]
        case "M": ["101", "111", "111", "101", "101", "101", "101"]
        case "N": ["101", "111", "111", "111", "101", "101", "101"]
        case "O": ["111", "101", "101", "101", "101", "101", "111"]
        case "P": ["111", "101", "101", "111", "100", "100", "100"]
        case "Q": ["111", "101", "101", "101", "101", "111", "001"]
        case "R": ["110", "101", "101", "110", "110", "101", "101"]
        case "S": ["111", "100", "100", "111", "001", "001", "111"]
        case "T": ["111", "010", "010", "010", "010", "010", "010"]
        case "U": ["101", "101", "101", "101", "101", "101", "111"]
        case "V": ["101", "101", "101", "101", "101", "101", "010"]
        case "W": ["101", "101", "101", "101", "111", "111", "101"]
        case "X": ["101", "101", "101", "010", "101", "101", "101"]
        case "Y": ["101", "101", "101", "010", "010", "010", "010"]
        case "Z": ["111", "001", "001", "010", "100", "100", "111"]
        case ":": ["0", "1", "1", "0", "1", "1", "0"]
        case "%": ["101", "001", "010", "010", "010", "100", "101"]
        case "-": ["000", "000", "000", "111", "000", "000", "000"]
        case "/": ["001", "001", "010", "010", "010", "100", "100"]
        case ".": ["0", "0", "0", "0", "0", "1", "1"]
        case " ": ["000", "000", "000", "000", "000", "000", "000"]
        default: ["111", "001", "010", "010", "000", "010", "000"]
        }
    }

    static func loadFirstFrame(from url: URL) throws -> CGImage {
        guard
            let source = CGImageSourceCreateWithURL(url as CFURL, nil),
            let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else {
            throw AppError("Unable to decode image at \(url.path).")
        }

        return image
    }

    static func renderToScreen(
        _ image: CGImage,
        contrast: Double = 1,
        zoom: Double = 1,
        inverted: Bool = false
    ) throws -> CGImage {
        renderScaled(image, contrast: contrast, zoom: zoom, inverted: inverted)
    }

    static func previewImage(from image: CGImage) -> NSImage {
        let monochromeImage = monochromeImage(from: packBitmap(fromRendered: image))
        return NSImage(cgImage: monochromeImage, size: NSSize(width: width * 4, height: height * 4))
    }

    static func packBitmap(
        from image: CGImage,
        ditheringEnabled: Bool = false,
        contrast: Double = 1,
        zoom: Double = 1,
        inverted: Bool = false
    ) -> [UInt8] {
        let rendered = renderScaled(image, contrast: contrast, zoom: zoom, inverted: inverted)
        return packBitmap(fromRendered: rendered, ditheringEnabled: ditheringEnabled)
    }

    static func packBitmap(fromRendered rendered: CGImage, ditheringEnabled: Bool = false) -> [UInt8] {
        guard let pixelData = rendered.dataProvider?.data else {
            return blankBitmap()
        }

        let bytes = CFDataGetBytePtr(pixelData)!
        var packed = blankBitmap()
        let bayer4x4: [Int] = [
            0, 8, 2, 10,
            12, 4, 14, 6,
            3, 11, 1, 9,
            15, 7, 13, 5
        ]

        for y in 0 ..< height {
            for x in 0 ..< width {
                let pixelIndex = (y * width + x) * 4
                let red = bytes[pixelIndex]
                let green = bytes[pixelIndex + 1]
                let blue = bytes[pixelIndex + 2]
                let luminance = Int(red) + Int(green) + Int(blue)
                let threshold: Int
                if ditheringEnabled {
                    let matrixIndex = (y % 4) * 4 + (x % 4)
                    threshold = 192 + bayer4x4[matrixIndex] * 12
                } else {
                    threshold = 320
                }

                if luminance >= threshold {
                    let bitIndex = y * width + x
                    packed[bitIndex / 8] |= 1 << (7 - (bitIndex % 8))
                }
            }
        }

        return packed
    }

    private static func monochromeImage(from bitmap: [UInt8]) -> CGImage {
        render { _, _ in
            NSColor.black.setFill()
            NSRect(x: 0, y: 0, width: width, height: height).fill()
            NSColor.white.setFill()

            for y in 0 ..< height {
                for x in 0 ..< width {
                    let bitIndex = y * width + x
                    let byteIndex = bitIndex / 8
                    guard byteIndex < bitmap.count else { continue }
                    let bitMask = UInt8(1 << UInt8(7 - bitIndex % 8))
                    if bitmap[byteIndex] & bitMask != 0 {
                        NSRect(x: x, y: height - y - 1, width: 1, height: 1).fill()
                    }
                }
            }
        }
    }

    private static func renderScaled(
        _ image: CGImage,
        contrast: Double = 1,
        zoom: Double = 1,
        inverted: Bool = false
    ) -> CGImage {
        render { cgContext, size in
            cgContext.interpolationQuality = .high
            cgContext.setFillColor(NSColor.clear.cgColor)
            cgContext.fill(CGRect(origin: .zero, size: size))

            let imageRect = CGRect(origin: .zero, size: CGSize(width: image.width, height: image.height))
            let targetRect = aspectFit(source: imageRect.size, target: size, zoom: zoom)
            cgContext.draw(image, in: targetRect)
            applyPostProcessing(to: cgContext, contrast: contrast, inverted: inverted)
        }
    }

    private static func aspectFit(source: CGSize, target: CGSize, zoom: Double = 1) -> CGRect {
        let scale = min(target.width / source.width, target.height / source.height) * max(zoom, 0.05)
        let scaledSize = CGSize(width: source.width * scale, height: source.height * scale)
        let origin = CGPoint(
            x: (target.width - scaledSize.width) / 2,
            y: (target.height - scaledSize.height) / 2
        )
        return CGRect(origin: origin, size: scaledSize)
    }

    private static func render(draw: (CGContext, CGSize) -> Void) -> CGImage {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bytesPerRow = width * 4
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue

        let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        )!

        context.setFillColor(NSColor.black.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))

        let graphicsContext = NSGraphicsContext(cgContext: context, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = graphicsContext
        draw(context, CGSize(width: width, height: height))
        NSGraphicsContext.restoreGraphicsState()

        return context.makeImage()!
    }

    private static func applyPostProcessing(to context: CGContext, contrast: Double, inverted: Bool) {
        guard let data = context.data else {
            return
        }

        let clampedContrast = max(0, contrast)
        let bytes = data.assumingMemoryBound(to: UInt8.self.self)
        let pixelCount = width * height

        for index in 0 ..< pixelCount {
            let pixelOffset = index * 4
            let alpha = Double(bytes[pixelOffset + 3]) / 255
            if alpha <= 0.001 {
                bytes[pixelOffset] = 0
                bytes[pixelOffset + 1] = 0
                bytes[pixelOffset + 2] = 0
                continue
            }
            let red = Double(bytes[pixelOffset]) / 255
            let green = Double(bytes[pixelOffset + 1]) / 255
            let blue = Double(bytes[pixelOffset + 2]) / 255
            let luminance = max(0, min(1, 0.299 * red + 0.587 * green + 0.114 * blue))
            var adjusted = max(0, min(1, (luminance - 0.5) * clampedContrast + 0.5))
            if inverted {
                adjusted = 1 - adjusted
            }
            let value = UInt8((adjusted * 255).rounded())
            bytes[pixelOffset] = value
            bytes[pixelOffset + 1] = value
            bytes[pixelOffset + 2] = value
        }
    }
}
