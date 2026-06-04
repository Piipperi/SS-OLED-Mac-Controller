import Foundation
import IOKit.hid

final class SteelSeriesOLEDClient {
    struct ConnectedDevice {
        let name: String
        let displayWidth: Int
        let displayHeight: Int
        let path: String
        let interfaceNumber: Int?
        let maxFeatureReportSize: Int?
        let maxOutputReportSize: Int?

        var displayDescription: String {
            let interfaceText = interfaceNumber.map { "mi_\(String(format: "%02d", $0))" } ?? "unknown interface"
            let featureText = maxFeatureReportSize.map { "feature \($0) bytes" } ?? "feature size unknown"
            let outputText = maxOutputReportSize.map { "output \($0) bytes" } ?? "output size unknown"
            return "\(name) (\(displayWidth)x\(displayHeight), \(interfaceText), \(featureText), \(outputText), \(path))"
        }
    }

    private enum ProtocolKind {
        case apex
        case nova
    }

    private struct KnownDevice {
        let pid: Int
        let name: String
        let width: Int
        let height: Int
        let interfaceNumber: Int?
        let protocolKind: ProtocolKind
    }

    private static let steelSeriesVendorID = 0x1038
    private static let knownDevices: [KnownDevice] = [
        KnownDevice(pid: 0x1612, name: "Apex 7", width: 128, height: 40, interfaceNumber: 1, protocolKind: .apex),
        KnownDevice(pid: 0x1618, name: "Apex 7 TKL", width: 128, height: 40, interfaceNumber: 1, protocolKind: .apex),
        KnownDevice(pid: 0x1610, name: "Apex Pro", width: 128, height: 40, interfaceNumber: 1, protocolKind: .apex),
        KnownDevice(pid: 0x1614, name: "Apex Pro TKL", width: 128, height: 40, interfaceNumber: 1, protocolKind: .apex),
        KnownDevice(pid: 0x161c, name: "Apex 5", width: 128, height: 40, interfaceNumber: 1, protocolKind: .apex),
        KnownDevice(pid: 0x1630, name: "Apex Pro (2023)", width: 128, height: 40, interfaceNumber: 1, protocolKind: .apex),
        KnownDevice(pid: 0x1632, name: "Apex Pro TKL (2023)", width: 128, height: 40, interfaceNumber: 1, protocolKind: .apex),
        KnownDevice(pid: 0x1280, name: "GameDAC / Arctis Pro + GameDAC", width: 128, height: 52, interfaceNumber: nil, protocolKind: .apex),
        KnownDevice(pid: 0x12cb, name: "Arctis Nova Pro (Wired)", width: 128, height: 64, interfaceNumber: 4, protocolKind: .nova),
        KnownDevice(pid: 0x12cd, name: "Arctis Nova Pro Wireless Base Station", width: 128, height: 64, interfaceNumber: 4, protocolKind: .nova),
        KnownDevice(pid: 0x12e0, name: "Arctis Nova Pro Wireless USB-C Dongle", width: 128, height: 64, interfaceNumber: 4, protocolKind: .nova),
        KnownDevice(pid: 0x12e5, name: "Arctis Nova Pro Wireless Xbox", width: 128, height: 64, interfaceNumber: 4, protocolKind: .nova),
        KnownDevice(pid: 0x225d, name: "Arctis Nova 5P USB-C Dongle", width: 128, height: 64, interfaceNumber: 4, protocolKind: .nova)
    ]

    private var manager: IOHIDManager?
    private var device: IOHIDDevice?
    private var knownDevice: KnownDevice?
    private var selectedProductName: String?
    private var selectedMaxFeatureReportSize: Int?
    private let hidQueue = DispatchQueue(label: "SSOLEDMacController.HID")
    private let novaInterPacketDelay: TimeInterval = 0.002

    func initialize() async throws -> ConnectedDevice {
        try await performOnHIDQueue {
            try self.initializeSync()
        }
    }

    func reconnectIfNeeded() async throws {
        try await performOnHIDQueue {
            guard self.device == nil else { return }
            _ = try self.initializeSync()
        }
    }

    func send(bitmap: [UInt8], sourceWidth: Int, sourceHeight: Int) async throws {
        try await performOnHIDQueue {
            try self.sendSync(bitmap: bitmap, sourceWidth: sourceWidth, sourceHeight: sourceHeight)
        }
    }

    func close() async {
        await performOnHIDQueue {
            self.closeSync()
        }
    }

    private func initializeSync() throws -> ConnectedDevice {
        closeSync()

        let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let matchers = Self.knownDevices.map { known in
            [
                kIOHIDVendorIDKey as String: Self.steelSeriesVendorID,
                kIOHIDProductIDKey as String: known.pid
            ] as CFDictionary
        } as CFArray
        IOHIDManagerSetDeviceMatchingMultiple(manager, matchers)

        let openResult = IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        guard openResult == kIOReturnSuccess else {
            throw AppError("Unable to open the macOS HID manager: \(Self.iokitError(openResult)).")
        }

        let devices = (IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice>) ?? []
        let candidates = devices.compactMap(Self.candidate(from:))
        guard let match = Self.bestMatch(in: candidates) else {
            throw AppError("No supported SteelSeries OLED HID interface was found.")
        }

        let openOptions = match.known.protocolKind == .nova ? kIOHIDOptionsTypeSeizeDevice : kIOHIDOptionsTypeNone
        let deviceOpenResult = IOHIDDeviceOpen(match.device, IOOptionBits(openOptions))
        guard deviceOpenResult == kIOReturnSuccess else {
            IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
            throw AppError("Unable to open \(match.known.name): \(Self.iokitError(deviceOpenResult)). Close SteelSeries GG if it is still running.")
        }

        self.manager = manager
        self.device = match.device
        knownDevice = match.known
        selectedProductName = match.productName
        selectedMaxFeatureReportSize = match.maxFeatureReportSize

        return ConnectedDevice(
            name: match.productName ?? match.known.name,
            displayWidth: match.known.width,
            displayHeight: match.known.height,
            path: match.path,
            interfaceNumber: match.interface,
            maxFeatureReportSize: match.maxFeatureReportSize,
            maxOutputReportSize: match.maxOutputReportSize
        )
    }

    private func sendSync(bitmap: [UInt8], sourceWidth: Int, sourceHeight: Int) throws {
        guard let device, let knownDevice else {
            throw AppError("No SteelSeries OLED HID device is connected.")
        }

        let displayBitmap = Self.repack(
            bitmap,
            sourceWidth: sourceWidth,
            sourceHeight: sourceHeight,
            destinationWidth: knownDevice.width,
            destinationHeight: knownDevice.height
        )

        let packets: [[UInt8]]
        switch knownDevice.protocolKind {
        case .apex:
            packets = [Self.apexPacket(displayBitmap, width: knownDevice.width, height: knownDevice.height)]
        case .nova:
            packets = Self.novaPackets(
                displayBitmap,
                width: knownDevice.width,
                height: knownDevice.height,
                packetSize: novaFeatureReportSize()
            )
        }

        for (index, packet) in packets.enumerated() {
            if knownDevice.protocolKind == .nova, index > 0 {
                Thread.sleep(forTimeInterval: novaInterPacketDelay)
            }
            try sendFeatureReport(packet, to: device, protocolKind: knownDevice.protocolKind)
        }
    }

    private func closeSync() {
        if let device {
            if knownDevice?.protocolKind == .nova {
                try? sendFeatureReport(Self.novaReturnToUIPacket(), to: device, protocolKind: .nova)
            }
            IOHIDDeviceClose(device, IOOptionBits(kIOHIDOptionsTypeNone))
        }
        if let manager {
            IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        }
        device = nil
        manager = nil
        knownDevice = nil
        selectedProductName = nil
        selectedMaxFeatureReportSize = nil
    }

    private func novaFeatureReportSize() -> Int {
        let minimumPacketSize = 6 + 64 * 8
        guard let selectedMaxFeatureReportSize, selectedMaxFeatureReportSize >= minimumPacketSize else {
            return 1024
        }
        return selectedMaxFeatureReportSize
    }

    deinit {
        closeSync()
    }

    private func performOnHIDQueue<T>(_ work: @escaping @Sendable () throws -> T) async throws -> T {
        try await withCheckedThrowingContinuation { continuation in
            hidQueue.async {
                do {
                    continuation.resume(returning: try work())
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func performOnHIDQueue(_ work: @escaping @Sendable () -> Void) async {
        await withCheckedContinuation { continuation in
            hidQueue.async {
                work()
                continuation.resume()
            }
        }
    }

    private func sendFeatureReport(_ packet: [UInt8], to device: IOHIDDevice, protocolKind: ProtocolKind) throws {
        var mutablePacket = packet
        let reportID = protocolKind == .nova ? CFIndex(0x06) : CFIndex(0)
        var lastResult: IOReturn = kIOReturnSuccess
        for attempt in 0 ..< 3 {
            if attempt > 0 {
                Thread.sleep(forTimeInterval: 0.02 * Double(attempt))
            }

            lastResult = mutablePacket.withUnsafeMutableBufferPointer { buffer in
                IOHIDDeviceSetReport(
                    device,
                    kIOHIDReportTypeFeature,
                    reportID,
                    buffer.baseAddress!,
                    buffer.count
                )
            }

            if lastResult == kIOReturnSuccess {
                return
            }
            if lastResult != kIOReturnTimeout, lastResult != kIOReturnBusy {
                break
            }
        }

        if lastResult != kIOReturnTimeout, lastResult != kIOReturnBusy {
            self.device = nil
        }
        throw AppError("Failed to send OLED HID report: \(Self.iokitError(lastResult)).")
    }

    private static func apexPacket(_ bitmap: [UInt8], width: Int, height: Int) -> [UInt8] {
        let dataSize = (width * height + 7) / 8
        var packet = [UInt8](repeating: 0, count: dataSize + 2)
        packet[0] = 0x61
        packet.replaceSubrange(1 ..< min(packet.count - 1, bitmap.count + 1), with: bitmap.prefix(dataSize))
        return packet
    }

    private static func novaPackets(_ bitmap: [UInt8], width: Int, height: Int, packetSize: Int) -> [[UInt8]] {
        let paddedHeight = (height + 7) & ~7
        let maxStripWidth = 64
        var packets: [[UInt8]] = []

        var sourceX = 0
        while sourceX < width {
            let stripWidth = min(maxStripWidth, width - sourceX)
            let strip = rowMajorMSBToColumnMajorLSB(
                bitmap,
                sourceX: sourceX,
                stripWidth: stripWidth,
                totalWidth: width,
                height: height,
                paddedHeight: paddedHeight
            )
            var packet = [UInt8](repeating: 0, count: packetSize)
            packet[0] = 0x06
            packet[1] = 0x93
            packet[2] = UInt8(sourceX)
            packet[3] = 0
            packet[4] = UInt8(stripWidth)
            packet[5] = UInt8(paddedHeight)
            packet.replaceSubrange(6 ..< 6 + strip.count, with: strip)
            packets.append(packet)
            sourceX += stripWidth
        }

        return packets
    }

    private static func novaReturnToUIPacket() -> [UInt8] {
        var packet = [UInt8](repeating: 0, count: 1024)
        packet[0] = 0x06
        packet[1] = 0x95
        return packet
    }

    private static func rowMajorMSBToColumnMajorLSB(
        _ bitmap: [UInt8],
        sourceX: Int,
        stripWidth: Int,
        totalWidth: Int,
        height: Int,
        paddedHeight: Int
    ) -> [UInt8] {
        let bytesPerInputRow = (totalWidth + 7) / 8
        let pagesPerColumn = paddedHeight / 8
        var output = [UInt8](repeating: 0, count: stripWidth * pagesPerColumn)

        for column in 0 ..< stripWidth {
            let pixelX = sourceX + column
            let inputByteColumn = pixelX / 8
            let inputBitMask = UInt8(1 << UInt8(7 - pixelX % 8))

            for page in 0 ..< pagesPerColumn {
                var outputByte: UInt8 = 0
                for bit in 0 ..< 8 {
                    let pixelY = page * 8 + bit
                    guard pixelY < height else { break }
                    let inputIndex = pixelY * bytesPerInputRow + inputByteColumn
                    if inputIndex < bitmap.count, bitmap[inputIndex] & inputBitMask != 0 {
                        outputByte |= UInt8(1 << UInt8(bit))
                    }
                }
                output[column * pagesPerColumn + page] = outputByte
            }
        }

        return output
    }

    private static func repack(
        _ source: [UInt8],
        sourceWidth: Int,
        sourceHeight: Int,
        destinationWidth: Int,
        destinationHeight: Int
    ) -> [UInt8] {
        guard sourceWidth > 0, sourceHeight > 0, destinationWidth > 0, destinationHeight > 0 else {
            return []
        }

        var destination = [UInt8](repeating: 0, count: (destinationWidth * destinationHeight + 7) / 8)
        let xOffset = (destinationWidth - sourceWidth) / 2
        let yOffset = (destinationHeight - sourceHeight) / 2

        for destinationY in 0 ..< destinationHeight {
            let sourceY = destinationY - yOffset
            guard sourceY >= 0, sourceY < sourceHeight else { continue }

            for destinationX in 0 ..< destinationWidth {
                let sourceX = destinationX - xOffset
                guard sourceX >= 0, sourceX < sourceWidth else { continue }
                if bit(in: source, width: sourceWidth, x: sourceX, y: sourceY) {
                    setBit(in: &destination, width: destinationWidth, x: destinationX, y: destinationY)
                }
            }
        }

        return destination
    }

    private static func bit(in bitmap: [UInt8], width: Int, x: Int, y: Int) -> Bool {
        let index = y * width + x
        let byteIndex = index / 8
        guard byteIndex < bitmap.count else { return false }
        return bitmap[byteIndex] & UInt8(1 << UInt8(7 - index % 8)) != 0
    }

    private static func setBit(in bitmap: inout [UInt8], width: Int, x: Int, y: Int) {
        let index = y * width + x
        bitmap[index / 8] |= UInt8(1 << UInt8(7 - index % 8))
    }

    private static func candidate(from device: IOHIDDevice) -> (
        device: IOHIDDevice,
        known: KnownDevice,
        productName: String?,
        interface: Int?,
        maxFeatureReportSize: Int?,
        maxOutputReportSize: Int?,
        path: String
    )? {
        guard
            let vid = intProperty(kIOHIDVendorIDKey, from: device),
            vid == steelSeriesVendorID,
            let pid = intProperty(kIOHIDProductIDKey, from: device),
            let known = knownDevices.first(where: { $0.pid == pid })
        else {
            return nil
        }

        let interface = intProperty("USB Interface Number", from: device)
        let maxFeatureReportSize = intProperty(kIOHIDMaxFeatureReportSizeKey, from: device)
        let maxOutputReportSize = intProperty(kIOHIDMaxOutputReportSizeKey, from: device)
        let location = intProperty(kIOHIDLocationIDKey, from: device).map { String(format: "loc-%08x", $0) } ?? "hid"
        let product = stringProperty(kIOHIDProductKey, from: device) ?? known.name
        let path = "\(product) \(location)"
        return (device, known, product.isEmpty ? nil : product, interface, maxFeatureReportSize, maxOutputReportSize, path)
    }

    private static func bestMatch(
        in candidates: [(
            device: IOHIDDevice,
            known: KnownDevice,
            productName: String?,
            interface: Int?,
            maxFeatureReportSize: Int?,
            maxOutputReportSize: Int?,
            path: String
        )]
    ) -> (
        device: IOHIDDevice,
        known: KnownDevice,
        productName: String?,
        interface: Int?,
        maxFeatureReportSize: Int?,
        maxOutputReportSize: Int?,
        path: String
    )? {
        let interfaceMatches = candidates.filter { candidate in
            guard let expectedInterface = candidate.known.interfaceNumber else { return true }
            return candidate.interface == nil || candidate.interface == expectedInterface
        }
        let preferred = interfaceMatches.isEmpty ? candidates : interfaceMatches

        return preferred.first { candidate in
            candidate.known.protocolKind == .nova && (candidate.maxFeatureReportSize ?? 0) >= 518
        } ?? preferred.first
    }

    private static func intProperty(_ key: String, from device: IOHIDDevice) -> Int? {
        let value = IOHIDDeviceGetProperty(device, key as CFString)
        if let number = value as? NSNumber {
            return number.intValue
        }
        return nil
    }

    private static func stringProperty(_ key: String, from device: IOHIDDevice) -> String? {
        IOHIDDeviceGetProperty(device, key as CFString) as? String
    }

    private static func iokitError(_ code: IOReturn) -> String {
        switch code {
        case kIOReturnTimeout:
            "kIOReturnTimeout (0x\(String(format: "%08x", code)))"
        case kIOReturnBusy:
            "kIOReturnBusy (0x\(String(format: "%08x", code)))"
        case kIOReturnNotOpen:
            "kIOReturnNotOpen (0x\(String(format: "%08x", code)))"
        case kIOReturnNotResponding:
            "kIOReturnNotResponding (0x\(String(format: "%08x", code)))"
        default:
            String(format: "0x%08x", code)
        }
    }
}

extension SteelSeriesOLEDClient: @unchecked Sendable {}
