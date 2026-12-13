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

    private var isFloatingCapsule: Bool {
        viewModel.geometry.isFloatingCapsule
    }

    private var currentSize: CGSize {
        viewModel.geometry.contentSize(
            for: viewModel.displayMode,
            hasActiveAlert: viewModel.hasActiveAlert
        )
    }

    private var notchShape: NotchShape {
        NotchShape(
            topCornerRadius: isExpanded ? 14 : 10,
            bottomCornerRadius: isExpanded ? 20 : 14
        )
    }

    private var floatingCornerRadius: CGFloat {
        if isExpanded {
            return 20
        }
        return viewModel.hasActiveAlert ? 16 : (currentSize.height / 2)
    }

    private var floatingShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: floatingCornerRadius, style: .continuous)
    }

    private var notchSpring: Animation {
        .spring(duration: 0.3, bounce: 0.15)
    }

    private var compactAlertHorizontalInset: CGFloat {
        isFloatingCapsule ? ThemeSpacing.xs : 18
    }

    public var body: some View {
        notchSurface
            .frame(
                width: viewModel.isVisible ? currentSize.width : 0,
                height: viewModel.isVisible ? currentSize.height : 0,
                alignment: .top
            )
            .padding(.top, viewModel.geometry.topContentPadding)
            .onHover { hovering in
                viewModel.setHovered(hovering)
            }
            .onTapGesture {
                viewModel.togglePinnedExpanded()
            }
            .animation(reduceMotion ? .easeOut(duration: 0.12) : notchSpring, value: viewModel.displayMode)
            .animation(reduceMotion ? .easeOut(duration: 0.12) : notchSpring, value: viewModel.isVisible)
            .animation(reduceMotion ? .easeOut(duration: 0.12) : notchSpring, value: viewModel.hasActiveAlert)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var notchSurface: some View {
        if isFloatingCapsule {
            contentStack
                .background(Color(hex: 0x0B0D14).opacity(0.94))
                .clipShape(floatingShape)
                .overlay {
                    floatingShape
                        .strokeBorder(borderColor, lineWidth: 1)
                }
                .shadow(
                    color: glowColor,
                    radius: shadowRadius,
                    x: 0,
                    y: isExpanded ? 6 : 4
                )
                .contentShape(floatingShape)
        } else {
            contentStack
                .background(Color.black)
                .clipShape(notchShape)
                .overlay {
                    notchShape
                        .stroke(borderColor, lineWidth: 1)
                }
                .shadow(
                    color: glowColor,
                    radius: shadowRadius,
                    x: 0,
                    y: isExpanded ? 6 : 2
                )
                .contentShape(notchShape)
        }
    }

    private var contentStack: some View {
        ZStack(alignment: .top) {
            if isExpanded {
                NotchExpandedView(viewModel: viewModel)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
            } else {
                VStack(spacing: ThemeSpacing.xxs) {
                    NotchCompactView(
                        snapshot: viewModel.snapshot,
                        cpuLoadLevel: viewModel.cpuLoadLevel,
                        memoryLoadLevel: viewModel.memoryLoadLevel,
                        centerGapWidth: viewModel.geometry.centerGapWidth
                    )
                    .frame(height: viewModel.geometry.compactSize.height)

                    if let primaryAlert = viewModel.primaryAlert {
                        NotchAlertBannerView(
                            alert: primaryAlert,
                            additionalCount: max(0, viewModel.activeAlerts.count - 1),
                            isCompact: true
                        ) {
                            viewModel.dismissAlert(primaryAlert)
                        }
                        .padding(.horizontal, compactAlertHorizontalInset)
                        .padding(.bottom, ThemeSpacing.xs)
                        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                    }
                }
                .transition(.opacity)
            }
        }
    }

    private var shadowRadius: CGFloat {
        if isExpanded {
            return 14
        }
        if viewModel.hasActiveAlert || viewModel.hasCriticalAlert {
            return 12
        }
        return isFloatingCapsule ? 10 : 0
    }

    private var borderColor: Color {
        if let alert = viewModel.primaryAlert {
            let color = alert.severity == .critical ? Color(hex: 0xF43F5E) : Color(hex: 0xF59E0B)
            return color.opacity(0.45)
        }
        if viewModel.hasCriticalAlert {
            return Color(hex: 0xF43F5E).opacity(0.45)
        }
        return isExpanded ? Color(hex: 0x8B5CF6).opacity(0.35) : Color.white.opacity(0.08)
    }

    private var glowColor: Color {
        if let alert = viewModel.primaryAlert {
            let color = alert.severity == .critical ? Color(hex: 0xF43F5E) : Color(hex: 0xF59E0B)
            return color.opacity(0.30)
        }
        if viewModel.hasCriticalAlert {
            return Color(hex: 0xF43F5E).opacity(0.30)
        }
        if isExpanded {
            return Color(hex: 0x7C3AED).opacity(0.30)
        }
        return isFloatingCapsule ? Color.black.opacity(0.45) : .clear
    }
}
