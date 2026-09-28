import SwiftUI
import IOKit.pwr_mgt

struct ContentView: View {
    @State private var isPreventingSleep = false
    @State private var systemAssertionID: IOPMAssertionID = 0
    @State private var displayAssertionID: IOPMAssertionID = 0
    @State private var pulseAnimation = false

    var body: some View {
        VStack(spacing: 20) {
            Button(action: toggleSleep) {
                ZStack {
                    if isPreventingSleep {
                        Circle()
                            .fill(Color.orange.opacity(0.15))
                            .frame(width: 120, height: 120)
                            .scaleEffect(pulseAnimation ? 1.15 : 1.0)
                            .animation(
                                .easeInOut(duration: 1.5).repeatForever(autoreverses: true),
                                value: pulseAnimation
                            )
                    }

                    Image(systemName: isPreventingSleep ? "cup.and.saucer.fill" : "cup.and.saucer")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 80, height: 80)
                        .foregroundStyle(isPreventingSleep ? .orange : .secondary)
                        .symbolEffect(.bounce, value: isPreventingSleep)
                }
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                if hovering {
                    NSCursor.pointingHand.push()
                } else {
                    NSCursor.pop()
                }
            }

            Text(isPreventingSleep ? "Awake" : "Sleep")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(isPreventingSleep ? .orange : .secondary)
        }
        .frame(width: 200, height: 200)
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            if isPreventingSleep {
                pulseAnimation = true
            }
        }
    }

    private func toggleSleep() {
        if isPreventingSleep {
            preventSleep(false)
            isPreventingSleep = false
            pulseAnimation = false
        } else {
            preventSleep(true)
            isPreventingSleep = true
            pulseAnimation = true
        }
    }

    private func preventSleep(_ prevent: Bool) {
        if prevent {
            // Assertion 1: Prevent system idle sleep
            var sysID: IOPMAssertionID = 0
            IOPMAssertionCreateWithName(
                kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "PreventSleep: keeping system awake" as CFString,
                &sysID
            )
            systemAssertionID = sysID

            // Assertion 2: Prevent display sleep
            var dispID: IOPMAssertionID = 0
            IOPMAssertionCreateWithName(
                kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "PreventSleep: keeping display awake" as CFString,
                &dispID
            )
            displayAssertionID = dispID
        } else {
            if systemAssertionID != 0 {
                IOPMAssertionRelease(systemAssertionID)
                systemAssertionID = 0
            }
            if displayAssertionID != 0 {
                IOPMAssertionRelease(displayAssertionID)
                displayAssertionID = 0
            }
        }
    }
}
