import SwiftUI

public struct SettingsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable private var settings: WidgetSettingsStore
    private let dashboardViewModel: DashboardViewModel
    private let sharedWidgetStore = SharedWidgetSnapshotStore()

    @State private var widgetsRefreshedFeedback = false

    public init(
        settings: WidgetSettingsStore,
        dashboardViewModel: DashboardViewModel
    ) {
        self.settings = settings
        self.dashboardViewModel = dashboardViewModel
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: ThemeSpacing.lg) {
                headerSection

                languageCard

                appearanceCard

                notchOverlayCard

                menuBarItemsCard

                menuBarAppearanceCard

                desktopWidgetKitCard
            }
            .padding(ThemeSpacing.xl)
        }
        .background(ThemeColors.bgCanvas)
        .preferredColorScheme(AppearanceMode.current.preferredColorScheme)
    }

    private var headerSection: some View {
        HStack(alignment: .center, spacing: ThemeSpacing.md) {
            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                Text(L10n.text("Ustawienia", en: "Settings"))
                    .font(ThemeTypography.sectionTitle)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text(L10n.text(
                    "Konfiguracja języka, wyglądu, wskaźników w górnym pasku Menu Bar oraz widgetów pulpitu macOS",
                    en: "Configure language, appearance, Menu Bar indicators, and native macOS desktop widgets"
                ))
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
            }

            Spacer()

            HStack(spacing: ThemeSpacing.xs) {
                Button {
                    settings.enableAllMenuBarWidgets()
                } label: {
                    Label(L10n.text("Włącz wszystkie w pasku", en: "Enable All in Menu Bar"), systemImage: "menubar.rectangle")
                }
                .buttonStyle(GamingButtonStyle(variant: .primary))
                .disabled(settings.enabledMenuBarWidgets.count == WidgetMetricKind.allCases.count)

                Button {
                    settings.disableAllMenuBarWidgets()
                } label: {
                    Text(L10n.text("Wyłącz wszystkie", en: "Disable All"))
                }
                .buttonStyle(GamingButtonStyle(variant: .secondary))
                .disabled(settings.enabledMenuBarWidgets.isEmpty)
            }
        }
    }

    private var notchOverlayCard: some View {
        GlassCard {
            HStack(alignment: .center, spacing: ThemeSpacing.md) {
                Image(systemName: "menubar.dock.rectangle")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(ThemeColors.brandGradient)
                    .frame(width: 36, height: 36)
                    .background(ThemeColors.bgElevated)
                    .clipShape(.rect(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
                            .strokeBorder(ThemeColors.borderSubtle, lineWidth: 1)
                    }

                VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                    Text(L10n.text("Nakładka Notch (Dynamic Island)", en: "Notch Overlay (Dynamic Island)"))
                        .font(ThemeTypography.cardHeader)
                        .foregroundStyle(ThemeColors.textPrimary)

                    Text(L10n.text(
                        "Dyskretny pasek CPU/RAM przy notchu, który po najechaniu rozwija się w kartę z CPU, RAM, Dyskiem i Siecią",
                        en: "Discreet CPU/RAM bar around the notch that expands on hover into a live CPU, RAM, Disk, and Network card"
                    ))
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
                }

                Spacer()

                Toggle(
                    L10n.text("Włącz nakładkę Notch", en: "Enable Notch Overlay"),
                    isOn: $settings.isNotchEnabled
                )
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(ThemeColors.accentPurple)
            }
        }
    }

    private var languageCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.md) {
                VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                    Text(L10n.text("JĘZYK APLIKACJI", en: "APP LANGUAGE"))
                        .font(ThemeTypography.cardHeader)
                        .tracking(0.5)
                        .foregroundStyle(ThemeColors.textSecondary)

                    Text(L10n.text(
                        "Wybierz język interfejsu aplikacji (zmiana działa natychmiast)",
                        en: "Choose the interface language (applies immediately)"
                    ))
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textSecondary)
                }

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                HStack(spacing: ThemeSpacing.sm) {
                    ForEach(AppLanguage.allCases) { language in
                        selectableOptionCard(
                            title: language.title,
                            subtitle: language.description,
                            systemImage: language.systemImage,
                            isSelected: settings.appLanguage == language
                        ) {
                            settings.appLanguage = language
                        }
                    }
                }
            }
        }
    }

    private var appearanceCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.md) {
                VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                    Text(L10n.text("WYGLĄD APLIKACJI", en: "APPEARANCE"))
                        .font(ThemeTypography.cardHeader)
                        .tracking(0.5)
                        .foregroundStyle(ThemeColors.textSecondary)

                    Text(L10n.text(
                        "Przełącz między gamingowym stylem a przezroczystym, minimalistycznym oknem w duchu macOS",
                        en: "Switch between the dark gaming theme and a translucent macOS glass window"
                    ))
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textSecondary)
                }

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                HStack(spacing: ThemeSpacing.sm) {
                    ForEach(AppearanceMode.allCases) { mode in
                        selectableOptionCard(
                            title: mode.title,
                            subtitle: mode.description,
                            systemImage: mode.systemImage,
                            isSelected: settings.appearanceMode == mode
                        ) {
                            settings.appearanceMode = mode
                        }
                    }
                }
            }
        }
    }

    private var menuBarItemsCard: some View {
        GlassCard(isHighlighted: settings.hasAnyMenuBarWidget) {
            VStack(alignment: .leading, spacing: ThemeSpacing.md) {
                HStack {
                    VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                        Text(L10n.text("GÓRNY PASEK MENU BAR", en: "MENU BAR INDICATORS"))
                            .font(ThemeTypography.cardHeader)
                            .tracking(0.5)
                            .foregroundStyle(ThemeColors.textSecondary)

                        Text(L10n.text(
                            "Osobne wskaźniki widoczne bezpośrednio w pasku. Lewy klik otwiera MacPulse, prawy otwiera szybkie menu.",
                            en: "Individual live indicators in the top Menu Bar. Left-click opens MacPulse, right-click opens quick actions."
                        ))
                            .font(ThemeTypography.caption)
                            .foregroundStyle(ThemeColors.textSecondary)
                    }

                    Spacer()

                    Text(L10n.text(
                        "\(settings.enabledMenuBarWidgets.count) / \(WidgetMetricKind.allCases.count) aktywne",
                        en: "\(settings.enabledMenuBarWidgets.count) / \(WidgetMetricKind.allCases.count) active"
                    ))
                        .font(ThemeTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(
                            settings.hasAnyMenuBarWidget
                                ? ThemeColors.statusOptimal
                                : ThemeColors.textTertiary
                        )
                        .padding(.horizontal, ThemeSpacing.xs)
                        .padding(.vertical, ThemeSpacing.xxs)
                        .background(
                            Capsule()
                                .fill(ThemeColors.bgSurfaceHover)
                        )
                }

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                VStack(spacing: ThemeSpacing.xs) {
                    ForEach(WidgetMetricKind.allCases) { kind in
                        menuBarToggleRow(for: kind)
                    }
                }
            }
        }
    }

    private var menuBarAppearanceCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.md) {
                VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                    Text(L10n.text("FORMAT I POZYCJA W MENU BAR", en: "MENU BAR FORMAT & POSITION"))
                        .font(ThemeTypography.cardHeader)
                        .tracking(0.5)
                        .foregroundStyle(ThemeColors.textSecondary)

                    Text(L10n.text(
                        "Wybierz, czy wyświetlać procenty czy zużyte GB oraz po której stronie ikony umieścić wartość",
                        en: "Choose whether to display percentages or GB used, and which side of the icon to place values"
                    ))
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textSecondary)
                }

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                    Text(L10n.text("Jednostka dla RAM i Dysku", en: "Unit for RAM and Disk"))
                        .font(ThemeTypography.rowPrimary)
                        .foregroundStyle(ThemeColors.textPrimary)

                    HStack(spacing: ThemeSpacing.sm) {
                        ForEach(MenuBarValueFormat.allCases) { format in
                            selectableOptionCard(
                                title: format.title,
                                subtitle: format.description,
                                systemImage: format == .percentage ? "percent" : "externaldrive.fill",
                                isSelected: settings.menuBarValueFormat == format
                            ) {
                                selectWithMotion {
                                    settings.menuBarValueFormat = format
                                }
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                    Text(L10n.text("Pozycja wartości względem ikony", en: "Value Position Relative to Icon"))
                        .font(ThemeTypography.rowPrimary)
                        .foregroundStyle(ThemeColors.textPrimary)

                    HStack(spacing: ThemeSpacing.sm) {
                        ForEach(MenuBarTextPosition.allCases) { position in
                            selectableOptionCard(
                                title: position.title,
                                subtitle: position.description,
                                systemImage: position == .leading ? "text.alignleft" : "text.alignright",
                                isSelected: settings.menuBarTextPosition == position
                            ) {
                                selectWithMotion {
                                    settings.menuBarTextPosition = position
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var desktopWidgetKitCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.md) {
                HStack(alignment: .center, spacing: ThemeSpacing.md) {
                    VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                        Text(L10n.text("NATYWNE WIDGETY PULPITU MACOS (WIDGETKIT)", en: "NATIVE MACOS DESKTOP WIDGETS (WIDGETKIT)"))
                            .font(ThemeTypography.cardHeader)
                            .tracking(0.5)
                            .foregroundStyle(ThemeColors.textSecondary)

                        Text(L10n.text(
                            "Osobne widgety CPU, RAM, Dysk, Sieć oraz widget zbiorczy integrują się bezpośrednio z pulpitem macOS",
                            en: "Dedicated CPU, RAM, Disk, Network, and overview widgets integrate directly with the macOS desktop"
                        ))
                            .font(ThemeTypography.caption)
                            .foregroundStyle(ThemeColors.textSecondary)
                    }

                    Spacer()

                    Button {
                        refreshDesktopWidgetsNow()
                    } label: {
                        Label(
                            widgetsRefreshedFeedback
                                ? L10n.text("Odświeżono", en: "Refreshed")
                                : L10n.text("Odśwież widgety", en: "Refresh Widgets"),
                            systemImage: widgetsRefreshedFeedback ? "checkmark.circle.fill" : "arrow.clockwise"
                        )
                    }
                    .buttonStyle(GamingButtonStyle(variant: .primary))
                }

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                HStack(spacing: ThemeSpacing.sm) {
                    ForEach(WidgetMetricKind.allCases) { kind in
                        widgetPreviewTile(for: kind)
                    }
                }

                VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
                    Text(L10n.text("Jak dodać widgety na pulpit?", en: "How to add desktop widgets?"))
                        .font(ThemeTypography.rowPrimary)
                        .foregroundStyle(ThemeColors.textPrimary)

                    instructionRow(
                        step: "1",
                        text: L10n.text(
                            "Uruchom aplikację MacPulse.app (zbudowaną z projektu Xcode MacPulse.xcodeproj), aby macOS zarejestrował rozszerzenie widgetów.",
                            en: "Launch MacPulse.app (built from MacPulse.xcodeproj) so macOS registers the widget extension."
                        )
                    )
                    instructionRow(
                        step: "2",
                        text: L10n.text(
                            "Kliknij prawym przyciskiem myszy na pulpicie macOS i wybierz „Edytuj widżety…”.",
                            en: "Right-click on the macOS desktop and choose “Edit Widgets…”."
                        )
                    )
                    instructionRow(
                        step: "3",
                        text: L10n.text(
                            "Wyszukaj „MacPulse” i przeciągnij wybrane osobne widgety (CPU, RAM, Dysk, Sieć lub Wszystkie zasoby) na pulpit.",
                            en: "Search for “MacPulse” and drag any metric widget (CPU, RAM, Disk, Network, or Overview) onto your desktop."
                        )
                    )
                }
                .padding(ThemeSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
                        .fill(ThemeColors.bgCanvas.opacity(0.45))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
                        .strokeBorder(ThemeColors.borderSubtle, lineWidth: 1)
                )
            }
        }
    }

    private func menuBarToggleRow(for kind: WidgetMetricKind) -> some View {
        let isOn = Binding(
            get: { settings.isMenuBarWidgetEnabled(kind) },
            set: { settings.setMenuBarWidget(kind, enabled: $0) }
        )
        let shape = RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
        let formattedValue = MenuBarMetricFormatter.label(
            for: kind,
            snapshot: dashboardViewModel.latestSnapshot,
            format: settings.menuBarValueFormat
        )

        return HStack(spacing: ThemeSpacing.sm) {
            ZStack {
                RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                    .fill(
                        isOn.wrappedValue
                            ? AnyShapeStyle(ThemeColors.brandGradient.opacity(0.24))
                            : AnyShapeStyle(ThemeColors.bgSurfaceHover)
                    )
                    .frame(width: 32, height: 32)

                Image(systemName: kind.systemImage)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(
                        isOn.wrappedValue
                            ? AnyShapeStyle(ThemeColors.textPrimary)
                            : AnyShapeStyle(ThemeColors.textSecondary)
                    )
            }

            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                Text(kind.title)
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text(kind.subtitle)
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textTertiary)
            }

            Spacer()

            // Live Menu Bar pill preview matching selected text position and format
            HStack(spacing: ThemeSpacing.xxs) {
                if settings.menuBarTextPosition == .leading {
                    Text(formattedValue)
                        .font(ThemeTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)
                    Image(systemName: kind.systemImage)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(ThemeColors.textSecondary)
                } else {
                    Image(systemName: kind.systemImage)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(ThemeColors.textSecondary)
                    Text(formattedValue)
                        .font(ThemeTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)
                }
            }
            .padding(.horizontal, ThemeSpacing.xs)
            .padding(.vertical, ThemeSpacing.xxs)
            .background(
                Capsule()
                    .fill(ThemeColors.bgCanvas.opacity(0.75))
                    .overlay(Capsule().strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
            )

            Toggle(kind.title, isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(ThemeColors.accentPurple)
        }
        .padding(.horizontal, ThemeSpacing.sm)
        .padding(.vertical, ThemeSpacing.xs)
        .background(
            shape.fill(ThemeColors.bgCanvas.opacity(0.35))
        )
        .overlay(
            shape.strokeBorder(
                isOn.wrappedValue ? ThemeColors.borderAccent : ThemeColors.borderSubtle,
                lineWidth: 1
            )
        )
    }

    private func widgetPreviewTile(for kind: WidgetMetricKind) -> some View {
        let shape = RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
        let formattedValue = MenuBarMetricFormatter.label(
            for: kind,
            snapshot: dashboardViewModel.latestSnapshot,
            format: settings.menuBarValueFormat
        )

        return VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
            HStack(spacing: ThemeSpacing.xs) {
                Image(systemName: kind.systemImage)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ThemeColors.brandGradient)
                Text(kind.title.uppercased())
                    .font(ThemeTypography.micro)
                    .tracking(0.5)
                    .foregroundStyle(ThemeColors.textSecondary)
                Spacer(minLength: 0)
            }

            Text(formattedValue)
                .font(.system(size: 18, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(L10n.text("Mały i średni", en: "Small & Medium"))
                .font(ThemeTypography.micro)
                .foregroundStyle(ThemeColors.textSecondary)
        }
        .padding(ThemeSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(shape.fill(ThemeColors.bgCanvas.opacity(0.45)))
        .overlay(shape.strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
    }

    private func instructionRow(step: String, text: String) -> some View {
        HStack(alignment: .top, spacing: ThemeSpacing.xs) {
            Text(step)
                .font(ThemeTypography.micro)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textPrimary)
                .frame(width: 20, height: 20)
                .background(
                    Circle()
                        .fill(ThemeColors.brandGradient.opacity(0.35))
                )

            Text(text)
                .font(ThemeTypography.caption)
                .foregroundStyle(ThemeColors.textSecondary)
        }
    }

    private func selectableOptionCard(
        title: String,
        subtitle: String,
        systemImage: String,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: ThemeSpacing.sm) {
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(
                        isSelected
                            ? AnyShapeStyle(ThemeColors.brandGradient)
                            : AnyShapeStyle(ThemeColors.textSecondary)
                    )
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                    Text(title)
                        .font(ThemeTypography.rowPrimary)
                        .foregroundStyle(ThemeColors.textPrimary)

                    Text(subtitle)
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textSecondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 0)
            }
            .padding(ThemeSpacing.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(
            SelectableCardButtonStyle(
                isSelected: isSelected,
                cornerRadius: ThemeSpacing.controlCornerRadius,
                unselectedBackground: ThemeColors.bgCanvas.opacity(0.4)
            )
        )
    }

    private func refreshDesktopWidgetsNow() {
        if let snapshot = dashboardViewModel.latestSnapshot {
            sharedWidgetStore.save(snapshot)
        }
        sharedWidgetStore.reloadWidgets()

        selectWithMotion {
            widgetsRefreshedFeedback = true
        }
        Task {
            try? await Task.sleep(for: .seconds(2))
            selectWithMotion {
                widgetsRefreshedFeedback = false
            }
        }
    }

    private func selectWithMotion(_ update: () -> Void) {
        if reduceMotion {
            update()
        } else {
            withAnimation(.easeOut(duration: 0.15)) {
                update()
            }
        }
    }
}
