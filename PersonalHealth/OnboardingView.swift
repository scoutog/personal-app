import SwiftUI

struct OnboardingView: View {
    let connectAction: () async -> Void

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.95, green: 0.98, blue: 0.96),
                    Color(red: 0.88, green: 0.94, blue: 0.99)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Personal Health")
                            .font(.system(size: 38, weight: .bold, design: .rounded))

                        Text("Your Apple Health data, organized into one private dashboard for body trends, fitness, and recovery.")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }

                    VStack(spacing: 14) {
                        OnboardingCallout(
                            icon: "heart.text.square.fill",
                            title: "Read from Apple Health",
                            detail: "Weight, steps, resting heart rate, VO2 max, exercise minutes, active energy, and workouts."
                        )

                        OnboardingCallout(
                            icon: "scalemass.fill",
                            title: "Bring in Renpho weigh-ins",
                            detail: "Turn on Apple Health sync inside Renpho so your scale measurements flow into this app automatically."
                        )

                        OnboardingCallout(
                            icon: "lock.fill",
                            title: "Keep health data on-device",
                            detail: "This version has no backend, no analytics, and no iCloud health sync."
                        )
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Before you connect")
                            .font(.headline)

                        Text("Open the Renpho app and enable Apple Health syncing for weight and body composition. Once that's on, this app reads everything from Apple Health.")
                            .foregroundStyle(.secondary)
                    }

                    Button {
                        Task {
                            await connectAction()
                        }
                    } label: {
                        HStack {
                            Image(systemName: "waveform.path.ecg")
                            Text("Connect Apple Health")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(red: 0.10, green: 0.46, blue: 0.37))
                }
                .padding(24)
            }
        }
    }
}

private struct OnboardingCallout: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(Color.accentColor)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
