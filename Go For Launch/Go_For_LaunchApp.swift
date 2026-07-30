//
//  Go_For_LaunchApp.swift
//  Go For Launch
//
//  Created by Steve Dika on 2026-07-29.
//

import SwiftUI
import OSLog

@main
struct Go_For_LaunchApp: App {
    private static let marketLogger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "GoForLaunch",
        category: "MarketData"
    )

    private let dataService: SampleDataService
    private let marketDataService: any MarketDataService
    private let launchService: LiveLaunchService
    private let spaceXFeedService: MockSpaceXFeedService
    private let redditAPIClient: any RedditAPIClient

    init() {
        let sampleData = SampleDataService()
        dataService = sampleData

        let environment = ProcessInfo.processInfo.environment
        let isPreview = environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
        let environmentKey = Self.validKey(environment["MASSIVE_API_KEY"])
        let configurationKey = Self.validKey(
            Bundle.main.object(forInfoDictionaryKey: "MassiveAPIKey") as? String
        )
        let configuredKey = environmentKey ?? configurationKey

        if isPreview {
            marketDataService = MockMarketDataService()
            Self.marketLogger.notice(
                "Selected MockMarketDataService. Key detected: \(configuredKey != nil, privacy: .public). Reason: SwiftUI preview."
            )
        } else if let configuredKey {
            marketDataService = MassiveMarketDataService(apiKey: configuredKey)
            let source = environmentKey == nil ? "Debug configuration" : "runtime environment"
            Self.marketLogger.notice(
                "Selected MassiveMarketDataService. Key detected: true. Configuration source: \(source, privacy: .public)."
            )
        } else {
            marketDataService = MockMarketDataService()
            Self.marketLogger.error(
                "Selected MockMarketDataService. Key detected: false. Reason: MASSIVE_API_KEY is missing from both the runtime environment and Debug configuration."
            )
        }
        launchService = LiveLaunchService(fallback: sampleData)
        // Replace this with BackendSpaceXFeedService(endpoint:) only after an
        // app-owned HTTPS backend is deployed. X credentials must stay server-side.
        spaceXFeedService = MockSpaceXFeedService()
        let isTesting = environment["XCTestConfigurationFilePath"] != nil
        #if DEBUG
        if isPreview || isTesting {
            redditAPIClient = MockRedditAPIClient()
        } else if environment["REDDIT_API_APPROVED"] == "YES",
                  let redditBackend = environment["REDDIT_API_BACKEND_URL"]
                    .flatMap(URL.init(string:)),
                  redditBackend.scheme == "https" {
            redditAPIClient = BackendRedditAPIClient(endpoint: redditBackend)
        } else {
            redditAPIClient = UnconfiguredRedditAPIClient()
        }
        #else
        if environment["REDDIT_API_APPROVED"] == "YES",
           let redditBackend = environment["REDDIT_API_BACKEND_URL"]
            .flatMap(URL.init(string:)),
           redditBackend.scheme == "https" {
            redditAPIClient = BackendRedditAPIClient(endpoint: redditBackend)
        } else {
            redditAPIClient = UnconfiguredRedditAPIClient()
        }
        #endif
    }

    private static func validKey(_ candidate: String?) -> String? {
        guard let value = candidate?.trimmingCharacters(in: .whitespacesAndNewlines),
              !value.isEmpty,
              !value.contains("$("),
              value != "paste_your_massive_api_key_here" else {
            return nil
        }
        return value
    }

    var body: some Scene {
        WindowGroup {
            ContentView(
                dataService: dataService,
                marketDataService: marketDataService,
                launchService: launchService,
                spaceXFeedService: spaceXFeedService,
                redditAPIClient: redditAPIClient
            )
        }
    }
}
