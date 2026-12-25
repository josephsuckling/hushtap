import SwiftData
import SwiftUI

/// App Store screenshot mode (Debug builds only). Launch with `-HushtapShot <screen>`
/// (see scripts/shoot.sh): seeds demo profiles and a month of focus sessions, then
/// opens straight onto one screen. Screens: home, strategy, insights, edit, domains.
enum ShotMode {
  static var screen: String? {
    #if DEBUG
      UserDefaults.standard.string(forKey: "HushtapShot")
    #else
      nil
    #endif
  }

  @MainActor
  static func seedIfNeeded(_ context: ModelContext) {
    let existing = (try? context.fetchCount(FetchDescriptor<BlockedProfiles>())) ?? 0
    guard existing == 0 else { return }

    let profiles = [
      BlockedProfiles(
        name: "Deep Work", blockingStrategyId: NFCManualBlockingStrategy.id,
        enableBreaks: true, breakTimeInMinutes: 10, allowMultipleBreaks: true, order: 0,
        domains: ["instagram.com", "tiktok.com", "youtube.com"]),
      BlockedProfiles(
        name: "Study Time", blockingStrategyId: QRTimerBlockingStrategy.id, order: 1,
        domains: ["reddit.com", "x.com", "netflix.com"]),
      BlockedProfiles(
        name: "Evening Reset", blockingStrategyId: NFCBlockingStrategy.id, order: 2,
        domains: ["news.ycombinator.com", "youtube.com"]),
    ]
    profiles.forEach(context.insert)

    // A month of sessions with a believable rhythm: long weekday deep work,
    // shorter study blocks, and an evening wind-down most days.
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: Date())
    var generator = SeededGenerator(seed: 42)
    for dayOffset in 1...34 {
      guard let day = calendar.date(byAdding: .day, value: -dayOffset, to: today) else { continue }
      let weekday = calendar.component(.weekday, from: day)
      let isWeekend = weekday == 1 || weekday == 7
      let plan: [(BlockedProfiles, Double, ClosedRange<Double>)] = [
        (profiles[0], 9, isWeekend ? 0.5...1.5 : 2.5...5.5),
        (profiles[1], 14, 0.5...2.0),
        (profiles[2], 20, 0.5...1.5),
      ]
      for (profile, startHour, hours) in plan where Double.random(in: 0...1, using: &generator) < 0.8 {
        let session = BlockedProfileSession(
          tag: profile.blockingStrategyId ?? ManualBlockingStrategy.id, blockedProfile: profile)
        session.startTime = day.addingTimeInterval(startHour * 3600)
        session.endTime = session.startTime.addingTimeInterval(
          Double.random(in: hours, using: &generator) * 3600)
        context.insert(session)
      }
    }
    try? context.save()
  }
}

/// Deterministic randomness, so every run of the shots looks the same.
struct SeededGenerator: RandomNumberGenerator {
  private var state: UInt64
  init(seed: UInt64) { state = seed }
  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var z = state
    z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
    z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
    return z ^ (z >> 31)
  }
}

/// The app's root: the normal home screen, or one screen for a screenshot.
struct RootView: View {
  @Environment(\.modelContext) private var context
  @Query(sort: \BlockedProfiles.order) private var profiles: [BlockedProfiles]
  @State private var isSeeded = ShotMode.screen == nil
  @State private var strategy: BlockingStrategy? = NFCManualBlockingStrategy()
  @State private var domains = ["instagram.com", "tiktok.com", "youtube.com"]
  @State private var isPresented = true

  var body: some View {
    Group {
      if let screen = ShotMode.screen {
        if isSeeded { shot(screen) } else { Color(.systemBackground) }
      } else {
        HomeView()
      }
    }
    .task {
      guard ShotMode.screen != nil, !isSeeded else { return }
      ShotMode.seedIfNeeded(context)
      isSeeded = true
    }
  }

  @ViewBuilder
  private func shot(_ screen: String) -> some View {
    switch screen {
    case "strategy":
      StrategyPicker(
        strategies: StrategyManager.availableStrategies, selectedStrategy: $strategy,
        isPresented: $isPresented)
    case "insights":
      if let profile = profiles.first { ProfileInsightsView(profile: profile) }
    case "edit":
      if let profile = profiles.first { BlockedProfileView(profile: profile) }
    case "domains":
      DomainPicker(domains: $domains, isPresented: $isPresented)
    default:
      HomeView()
    }
  }
}
