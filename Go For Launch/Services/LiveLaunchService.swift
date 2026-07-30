import Foundation
import OSLog

struct LiveLaunchService: LaunchService {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "GoForLaunch",
        category: "LaunchData"
    )

    private let session: URLSession
    private let fallback: SampleDataService
    private let cacheURL: URL

    init(
        session: URLSession = .shared,
        fallback: SampleDataService = SampleDataService(),
        cacheURL: URL? = nil
    ) {
        self.session = session
        self.fallback = fallback
        self.cacheURL = cacheURL ?? Self.defaultCacheURL
    }

    func fetchLaunches() async throws -> LaunchFeed {
        do {
            async let upcoming = fetch(endpoint: .upcoming)
            async let previous = fetch(endpoint: .previous)
            let (upcomingCandidates, previousCandidates) = try await (upcoming, previous)
            let launches = Self.addFamilyLaunchNumbers(
                to: upcomingCandidates + previousCandidates
            )
            let feed = LaunchFeed(launches: launches, source: .live, updatedAt: .now)
            try? save(feed)
            Self.logger.notice("Loaded and cached \(launches.count, privacy: .public) enriched LL2 launches.")
            return feed
        } catch {
            Self.logger.error("LL2 launch refresh failed: \(error.localizedDescription, privacy: .public)")
            if let cached = try? loadCache() {
                Self.logger.warning("Using the previously cached LL2 launch feed.")
                return LaunchFeed(
                    launches: cached.launches.map { launch in
                        var launch = launch
                        launch.dataSource = .cache
                        return launch
                    },
                    source: .cache,
                    updatedAt: cached.updatedAt
                )
            }

            let sample = try await fallback.fetchLaunches()
            return sample
        }
    }

    private func fetch(endpoint: Endpoint) async throws -> [LaunchCandidate] {
        var components = URLComponents(url: endpoint.url, resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "limit", value: endpoint == .upcoming ? "12" : "8"),
            URLQueryItem(name: "lsp__name", value: "SpaceX"),
            URLQueryItem(name: "mode", value: "detailed")
        ]
        guard let url = components?.url else {
            throw LaunchServiceError.unavailable
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw LaunchServiceError.invalidResponse
        }
        Self.logger.notice(
            "LL2 \(String(describing: endpoint), privacy: .public) response: HTTP \(httpResponse.statusCode, privacy: .public)."
        )
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw LaunchServiceError.invalidResponse
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let page: LaunchPageDTO
        do {
            page = try decoder.decode(LaunchPageDTO.self, from: data)
        } catch {
            Self.logger.error(
                "LL2 \(String(describing: endpoint), privacy: .public) decoding failed: \(error.localizedDescription, privacy: .public)"
            )
            throw error
        }
        return page.results.compactMap { $0.launchCandidate(isUpcoming: endpoint == .upcoming) }
    }

    /// LL2 supplies the current completed total for a rocket family. Numbering
    /// nearby fetched missions relative to that trusted total avoids hard-coded
    /// launch ordinals while retaining the correct historical order.
    private static func addFamilyLaunchNumbers(to candidates: [LaunchCandidate]) -> [Launch] {
        var enriched = candidates
        let groups = Dictionary(grouping: enriched.indices) { index in
            enriched[index].familyKey
        }

        for (_, indices) in groups {
            guard let total = indices.compactMap({ enriched[$0].familyTotalLaunchCount }).max() else {
                continue
            }

            let previous = indices
                .filter { !enriched[$0].launch.isUpcoming }
                .sorted { enriched[$0].launch.scheduledAt > enriched[$1].launch.scheduledAt }
            for (offset, index) in previous.enumerated() where enriched[index].launch.historicalContext == nil {
                enriched[index].launch.familyLaunchNumber = max(total - offset, 1)
            }

            let upcoming = indices
                .filter { enriched[$0].launch.isUpcoming }
                .sorted { enriched[$0].launch.scheduledAt < enriched[$1].launch.scheduledAt }
            for (offset, index) in upcoming.enumerated() where enriched[index].launch.historicalContext == nil {
                enriched[index].launch.familyLaunchNumber = total + offset + 1
            }
        }

        return enriched.map(\.launch)
    }

    private func save(_ feed: LaunchFeed) throws {
        let directory = cacheURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(feed).write(to: cacheURL, options: .atomic)
    }

    private func loadCache() throws -> LaunchFeed {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(LaunchFeed.self, from: Data(contentsOf: cacheURL))
    }

    private static var defaultCacheURL: URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appending(path: "GoForLaunch/launch-feed.json")
    }

    private enum Endpoint {
        case upcoming
        case previous

        var url: URL {
            switch self {
            case .upcoming:
                URL(string: "https://ll.thespacedevs.com/2.3.0/launches/upcoming/")!
            case .previous:
                URL(string: "https://ll.thespacedevs.com/2.3.0/launches/previous/")!
            }
        }
    }
}

private struct LaunchPageDTO: Decodable {
    let results: [LaunchDTO]
}

private struct LaunchDTO: Decodable {
    let id: String
    let name: String
    let status: StatusDTO
    let net: Date
    let mission: MissionDTO?
    let launchServiceProvider: NamedDTO?
    let rocket: RocketDTO?
    let pad: PadDTO?
    let vidURLs: [VideoDTO]?
    let missionPatches: [MissionPatchDTO]?
    let timeline: [TimelineDTO]?

    enum CodingKeys: String, CodingKey {
        case id, name, status, net, mission, rocket, pad, timeline
        case launchServiceProvider = "launch_service_provider"
        case vidURLs = "vid_urls"
        case missionPatches = "mission_patches"
    }

    func launchCandidate(isUpcoming: Bool) -> LaunchCandidate? {
        guard let uuid = UUID(uuidString: id) else { return nil }
        let missionName = mission?.name ?? name.components(separatedBy: " | ").last ?? name
        let configuration = rocket?.configuration
        let rocketFamily = configuration?.rocketFamily
        let vehicle = rocket?.configuration?.fullName
            ?? rocket?.configuration?.name
            ?? "Vehicle not supplied"
        let payloads = rocket?.payloads?
            .compactMap(\.payload)
            .filter { $0.name?.isEmpty == false }
            ?? []
        let payloadName = Self.summary(payloads.compactMap(\.name))
        let payloadType = Self.summary(payloads.compactMap { $0.type?.name })
        let booster = rocket?.launcherStage?
            .first { stage in
                stage.type?.localizedCaseInsensitiveContains("core") == true
                    && stage.launcher?.isPlaceholder != true
                    && Self.validBoosterSerial(stage.launcher?.serialNumber) != nil
            }
        let location = [pad?.name, pad?.location?.name]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " · ")

        return LaunchCandidate(
            launch: Launch(
                id: uuid,
                name: missionName,
                mission: mission?.description ?? "No mission description was supplied by Launch Library 2.",
                vehicle: vehicle,
                payload: payloadName ?? "Not available",
                provider: launchServiceProvider?.name ?? "SpaceX",
                site: location.isEmpty ? "Launch site not supplied" : location,
                scheduledAt: net,
                status: status.missionStatus,
                isUpcoming: isUpcoming,
                missionPatchURL: missionPatches?
                    .sorted { ($0.priority ?? 999) < ($1.priority ?? 999) }
                    .compactMap(\.imageURL)
                    .first,
                officialStreamURL: vidURLs?
                    .sorted { ($0.priority ?? 999) < ($1.priority ?? 999) }
                    .compactMap(\.url)
                    .first,
                timeline: timeline?.compactMap(\.missionEvent) ?? [],
                rocketFamily: rocketFamily,
                payloadName: payloadName,
                payloadType: payloadType,
                boosterSerial: Self.validBoosterSerial(booster?.launcher?.serialNumber),
                boosterFlightNumber: booster?.launcherFlightNumber,
                dataSource: .live
            ),
            familyKey: rocketFamily?.lowercased() ?? vehicle.lowercased(),
            familyTotalLaunchCount: configuration?.familyTotalLaunchCount
        )
    }

    private static func summary(_ values: [String]) -> String? {
        let unique = values.reduce(into: [String]()) { result, value in
            if !result.contains(value) {
                result.append(value)
            }
        }
        guard let first = unique.first else { return nil }
        return unique.count == 1 ? first : "\(first) +\(unique.count - 1)"
    }

    private static func validBoosterSerial(_ serial: String?) -> String? {
        guard let serial, !serial.isEmpty,
              !serial.localizedCaseInsensitiveContains("unknown") else {
            return nil
        }
        return serial
    }
}

private struct LaunchCandidate {
    var launch: Launch
    let familyKey: String
    let familyTotalLaunchCount: Int?
}

private struct StatusDTO: Decodable {
    let name: String
    let abbrev: String

    var missionStatus: MissionStatus {
        let value = "\(name) \(abbrev)".lowercased()
        if value.contains("success") {
            return .successful
        } else if value.contains("hold") || value.contains("delay") {
            return .delayed
        } else {
            return .scheduled
        }
    }
}

private struct MissionDTO: Decodable {
    let name: String?
    let description: String?
    let type: String?
}

private struct NamedDTO: Decodable {
    let name: String
}

private struct RocketDTO: Decodable {
    let configuration: ConfigurationDTO?
    let launcherStage: [LauncherStageDTO]?
    let payloads: [PayloadFlightDTO]?

    enum CodingKeys: String, CodingKey {
        case configuration, payloads
        case launcherStage = "launcher_stage"
    }
}

private struct ConfigurationDTO: Decodable {
    let name: String?
    let fullName: String?
    let families: [RocketFamilyDTO]?

    enum CodingKeys: String, CodingKey {
        case name, families
        case fullName = "full_name"
    }

    var rocketFamily: String? {
        guard let name, !name.isEmpty else { return families?.last?.name }
        return families?.first(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame })?.name
            ?? name
    }

    var familyTotalLaunchCount: Int? {
        guard let rocketFamily else { return nil }
        return families?
            .first(where: { $0.name.caseInsensitiveCompare(rocketFamily) == .orderedSame })?
            .totalLaunchCount
    }
}

private struct RocketFamilyDTO: Decodable {
    let name: String
    let totalLaunchCount: Int?

    enum CodingKeys: String, CodingKey {
        case name
        case totalLaunchCount = "total_launch_count"
    }
}

private struct LauncherStageDTO: Decodable {
    let type: String?
    let launcherFlightNumber: Int?
    let launcher: LauncherDTO?

    enum CodingKeys: String, CodingKey {
        case type, launcher
        case launcherFlightNumber = "launcher_flight_number"
    }
}

private struct LauncherDTO: Decodable {
    let serialNumber: String?
    let isPlaceholder: Bool?

    enum CodingKeys: String, CodingKey {
        case serialNumber = "serial_number"
        case isPlaceholder = "is_placeholder"
    }
}

private struct PayloadFlightDTO: Decodable {
    let payload: PayloadDTO?
}

private struct PayloadDTO: Decodable {
    let name: String?
    let type: NamedDTO?
}

private struct PadDTO: Decodable {
    let name: String?
    let location: NamedDTO?
}

private struct VideoDTO: Decodable {
    let url: URL?
    let priority: Int?
}

private struct MissionPatchDTO: Decodable {
    let imageURL: URL?
    let priority: Int?

    enum CodingKeys: String, CodingKey {
        case priority
        case imageURL = "image_url"
    }
}

private struct TimelineDTO: Decodable {
    let type: TimelineTypeDTO?
    let relativeTime: String?

    enum CodingKeys: String, CodingKey {
        case type
        case relativeTime = "relative_time"
    }

    var missionEvent: MissionEvent? {
        guard let title = type?.abbrev else { return nil }
        return MissionEvent(
            id: UUID(),
            title: title,
            detail: type?.description ?? "No event detail supplied.",
            timeFromLaunch: Self.timeInterval(relativeTime)
        )
    }

    private static func timeInterval(_ value: String?) -> TimeInterval {
        guard let value else { return 0 }
        let sign = value.hasPrefix("-") ? -1.0 : 1.0
        let pattern = #"P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?"#
        guard let expression = try? NSRegularExpression(pattern: pattern),
              let match = expression.firstMatch(
                in: value,
                range: NSRange(value.startIndex..., in: value)
              ) else {
            return 0
        }

        func number(at index: Int) -> Double {
            let range = match.range(at: index)
            guard range.location != NSNotFound,
                  let swiftRange = Range(range, in: value) else {
                return 0
            }
            return Double(value[swiftRange]) ?? 0
        }

        return sign * (
            number(at: 1) * 86_400
            + number(at: 2) * 3_600
            + number(at: 3) * 60
            + number(at: 4)
        )
    }
}

private struct TimelineTypeDTO: Decodable {
    let abbrev: String
    let description: String?
}
