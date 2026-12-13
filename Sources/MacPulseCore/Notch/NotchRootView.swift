import SwiftUI

public struct NotchRootView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let viewModel: NotchViewModel

    public init(viewModel: NotchViewModel) {
        self.viewModel = viewModel
    }

    private var isExpanded: Bool {
        viewModel.displayMode == .expanded
    }

    private var currentSize: CGSize {
        viewModel.geometry.contentSize(for: viewModel.displayMode)
    }

    private var notchShape: NotchShape {
        NotchShape(
            topCornerRadius: isExpanded ? 14 : 10,
            bottomCornerRadius: isExpanded ? 20 : 14
        )
    }

    private var notchSpring: Animation {
        .spring(duration: 0.3, bounce: 0.15)
    }

    public var body: some View {
        ZStack(alignment: .top) {
            if isExpanded {
                NotchExpandedView(viewModel: viewModel)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
            } else {
                NotchCompactView(
                    snapshot: viewModel.snapshot,
                    cpuLoadLevel: viewModel.cpuLoadLevel,
                    memoryLoadLevel: viewModel.memoryLoadLevel,
                    centerGapWidth: viewModel.geometry.centerGapWidth
                )
                .frame(height: viewModel.geometry.compactSize.height)
                .transition(.opacity)
            }
        }
        .frame(
            width: viewModel.isVisible ? currentSize.width : 0,
            height: viewModel.isVisible ? currentSize.height : 0,
            alignment: .top
        )
        .background(Color.black)
        .clipShape(notchShape)
        .overlay {
            notchShape
                .stroke(borderColor, lineWidth: 1)
        }
        .shadow(
            color: glowColor,
            radius: isExpanded ? 14 : (viewModel.hasCriticalAlert ? 10 : 0),
            x: 0,
            y: isExpanded ? 6 : 2
        )
        .contentShape(notchShape)
        .onHover { hovering in
            viewModel.setHovered(hovering)
        }
        .onTapGesture {
            viewModel.togglePinnedExpanded()
        }
        .animation(reduceMotion ? .easeOut(duration: 0.12) : notchSpring, value: viewModel.displayMode)
        .animation(reduceMotion ? .easeOut(duration: 0.12) : notchSpring, value: viewModel.isVisible)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .preferredColorScheme(.dark)
    }

    private var borderColor: Color {
        if viewModel.hasCriticalAlert {
            return Color(hex: 0xF43F5E).opacity(0.45)
        }
        return isExpanded ? Color(hex: 0x8B5CF6).opacity(0.35) : Color.white.opacity(0.08)
    }

    private var glowColor: Color {
        if viewModel.hasCriticalAlert {
            return Color(hex: 0xF43F5E).opacity(0.30)
        }
        return isExpanded ? Color(hex: 0x7C3AED).opacity(0.30) : .clear
    }
}
