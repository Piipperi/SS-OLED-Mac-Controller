import Foundation

struct AppSettings {
    var modeRawValue: String = AppModel.DisplayMode.clock.rawValue
    var showsDate = true
    var statsUpdateInterval: Double = 2
    var usesUnixCPUPercent = false
    var hidesMetricPercentSymbols = false
    var usesPixelFont = false
    var visualizerHidesMetricPercentSymbols = false
    var visualizerSourceRawValue = AppModel.VisualizerSource.systemAudio.rawValue
    var visualizerGain: Double = 0.05
    var visualizerAttackMilliseconds: Double = 45
    var visualizerReleaseMilliseconds: Double = 160
    var selectedMicrophoneID: String?
    var visualizerAirPlayDelay = false
    var visualizerShowsMetrics = false
    var mediaDitheringEnabled = true
    var mediaContrast: Double = 1
    var mediaZoom: Double = 1
    var mediaInverted = false
    var selectedMediaPath: String?
    var selectedImagePath: String?
    var selectedGIFPath: String?
}

@MainActor
enum AppSettingsStore {
    private static let key = "SSOLEDMacController.settings.v1"

    static func load() -> AppSettings {
        guard let data = UserDefaults.standard.data(forKey: key) else {
            return AppSettings()
        }

        do {
            return try JSONDecoder().decode(AppSettings.self, from: data)
        } catch {
            return AppSettings()
        }
    }

    static func save(_ settings: AppSettings) {
        guard let data = try? JSONEncoder().encode(settings) else {
            return
        }

        UserDefaults.standard.set(data, forKey: key)
    }
}

extension AppSettings: Codable {
    private enum CodingKeys: String, CodingKey {
        case modeRawValue
        case showsDate
        case statsUpdateInterval
        case usesUnixCPUPercent
        case hidesMetricPercentSymbols
        case usesPixelFont
        case visualizerHidesMetricPercentSymbols
        case visualizerSourceRawValue
        case visualizerGain
        case visualizerAttackMilliseconds
        case visualizerReleaseMilliseconds
        case selectedMicrophoneID
        case visualizerAirPlayDelay
        case visualizerShowsMetrics
        case mediaDitheringEnabled
        case mediaContrast
        case mediaZoom
        case mediaInverted
        case selectedMediaPath
        case selectedImagePath
        case selectedGIFPath
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init()

        modeRawValue = try container.decodeIfPresent(String.self, forKey: .modeRawValue) ?? modeRawValue
        showsDate = try container.decodeIfPresent(Bool.self, forKey: .showsDate) ?? showsDate
        statsUpdateInterval = try container.decodeIfPresent(Double.self, forKey: .statsUpdateInterval) ?? statsUpdateInterval
        usesUnixCPUPercent = try container.decodeIfPresent(Bool.self, forKey: .usesUnixCPUPercent) ?? usesUnixCPUPercent
        hidesMetricPercentSymbols = try container.decodeIfPresent(Bool.self, forKey: .hidesMetricPercentSymbols) ?? hidesMetricPercentSymbols
        usesPixelFont = try container.decodeIfPresent(Bool.self, forKey: .usesPixelFont) ?? usesPixelFont
        visualizerHidesMetricPercentSymbols = try container.decodeIfPresent(Bool.self, forKey: .visualizerHidesMetricPercentSymbols) ?? visualizerHidesMetricPercentSymbols
        visualizerSourceRawValue = try container.decodeIfPresent(String.self, forKey: .visualizerSourceRawValue) ?? visualizerSourceRawValue
        visualizerGain = try container.decodeIfPresent(Double.self, forKey: .visualizerGain) ?? visualizerGain
        visualizerAttackMilliseconds = try container.decodeIfPresent(Double.self, forKey: .visualizerAttackMilliseconds) ?? visualizerAttackMilliseconds
        visualizerReleaseMilliseconds = try container.decodeIfPresent(Double.self, forKey: .visualizerReleaseMilliseconds) ?? visualizerReleaseMilliseconds
        selectedMicrophoneID = try container.decodeIfPresent(String.self, forKey: .selectedMicrophoneID)
        visualizerAirPlayDelay = try container.decodeIfPresent(Bool.self, forKey: .visualizerAirPlayDelay) ?? visualizerAirPlayDelay
        visualizerShowsMetrics = try container.decodeIfPresent(Bool.self, forKey: .visualizerShowsMetrics) ?? visualizerShowsMetrics
        mediaDitheringEnabled = try container.decodeIfPresent(Bool.self, forKey: .mediaDitheringEnabled) ?? mediaDitheringEnabled
        mediaContrast = try container.decodeIfPresent(Double.self, forKey: .mediaContrast) ?? mediaContrast
        mediaZoom = try container.decodeIfPresent(Double.self, forKey: .mediaZoom) ?? mediaZoom
        mediaInverted = try container.decodeIfPresent(Bool.self, forKey: .mediaInverted) ?? mediaInverted
        selectedMediaPath = try container.decodeIfPresent(String.self, forKey: .selectedMediaPath)
        selectedImagePath = try container.decodeIfPresent(String.self, forKey: .selectedImagePath)
        selectedGIFPath = try container.decodeIfPresent(String.self, forKey: .selectedGIFPath)
    }
}
