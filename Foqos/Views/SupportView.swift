import SwiftUI

struct SupportView: View {
  let isAppInstallationBlocked: Bool

  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @EnvironmentObject var themeManager: ThemeManager

  @State private var stampScale: CGFloat = 0.1
  @State private var stampRotation: Double = 0
  @State private var stampOpacity: Double = 0.0

  var body: some View {
    NavigationStack {
      GeometryReader { geometry in
        ScrollView {
          supportContent
            .frame(maxWidth: 600)
            .frame(minHeight: max(0, geometry.size.height - 40))
            .frame(maxWidth: .infinity)
            .padding(20)
        }
      }
      .navigationTitle("Support")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button("Close", systemImage: "xmark") { dismiss() }
        }
      }
    }
  }

  private var supportContent: some View {
    VStack(alignment: .leading, spacing: 24) {
      Spacer()

      Image("ThankYouStamp")
        .resizable()
        .aspectRatio(contentMode: .fit)
        .frame(width: 140, height: 140)
        .frame(maxWidth: .infinity, alignment: .center)
        .scaleEffect(stampScale)
        .rotationEffect(.degrees(stampRotation))
        .opacity(stampOpacity)
        .onAppear {
          withAnimation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.6)) {
            stampScale = 1
            stampRotation = 8
            stampOpacity = 1
          }
        }
        .padding(.bottom, 12)

      Text("Thank you for being here ♥")
        .fontWeight(.bold)
        .frame(maxWidth: .infinity, alignment: .leading)
        .font(.callout)
        .foregroundColor(.secondary)
        .fadeInSlide(delay: 0.3)

      VStack(alignment: .leading, spacing: 16) {
        Text(
          "Hushtap is free, has no ads and no tracking. If it has helped you, consider leaving a review or telling a friend."
        )

        Text(
          "For setup questions and common problems, visit the [Help Center](https://themealbuddyapp.com/hushtap/support/). Found a bug or have an idea? [Open an issue on GitHub](https://github.com/josephsuckling/hushtap/issues)."
        )
        .tint(themeManager.themeColor)

        Text(
          "Read our [Privacy Policy](https://themealbuddyapp.com/hushtap/privacy/)."
        )
        .tint(themeManager.themeColor)
      }
      .font(.callout)
      .multilineTextAlignment(.leading)
      .foregroundColor(.secondary)
      .frame(maxWidth: .infinity, alignment: .leading)
      .fadeInSlide(delay: 0.4)

      Spacer()
    }
  }
}

#Preview("Support") {
  SupportView(isAppInstallationBlocked: false)
    .environmentObject(ThemeManager.shared)
}

#Preview("Dark") {
  SupportView(isAppInstallationBlocked: false)
    .environmentObject(ThemeManager.shared)
    .preferredColorScheme(.dark)
}
