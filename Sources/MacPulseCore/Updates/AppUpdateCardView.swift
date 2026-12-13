import SwiftUI

public struct AppUpdateCardView: View {
    private let viewModel: AppUpdateViewModel

    public init(viewModel: AppUpdateViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        GlassCard(isHighlighted: viewModel.state.isUpdateAvailable) {
            VStack(alignment: .leading, spacing: ThemeSpacing.md) {
                headerRow

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                statusContent
            }
        }
    }

    private var headerRow: some View {
        HStack(alignment: .center, spacing: ThemeSpacing.md) {
            Image(systemName: "arrow.down.circle.fill")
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
                Text(L10n.text("AKTUALIZACJE Z GITHUBA", en: "GITHUB UPDATES"))
                    .font(ThemeTypography.cardHeader)
                    .tracking(0.5)
                    .foregroundStyle(ThemeColors.textSecondary)

                Text(L10n.text(
                    "Sprawdź najnowsze wydanie MacPulse i pobierz instalator .dmg bezpośrednio z GitHuba",
                    en: "Check for the latest MacPulse release and download the .dmg installer directly from GitHub"
                ))
                .font(ThemeTypography.caption)
                .foregroundStyle(ThemeColors.textSecondary)
            }

            Spacer()

            Text("v\(viewModel.currentVersion.description)")
                .font(ThemeTypography.micro)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textPrimary)
                .padding(.horizontal, ThemeSpacing.sm)
                .padding(.vertical, ThemeSpacing.xxs)
                .background(ThemeColors.bgSurfaceHover, in: Capsule())
        }
    }

    @ViewBuilder
    private var statusContent: some View {
        switch viewModel.state {
        case .idle:
            HStack(spacing: ThemeSpacing.md) {
                Text(L10n.text(
                    "Kliknij, aby sprawdzić czy na GitHubie jest dostępna nowsza wersja.",
                    en: "Click to check if a newer release is available on GitHub."
                ))
                .font(ThemeTypography.caption)
                .foregroundStyle(ThemeColors.textSecondary)

                Spacer()

                Button {
                    Task { await viewModel.checkForUpdates() }
                } label: {
                    Label(
                        L10n.text("Sprawdź aktualizacje", en: "Check for Updates"),
                        systemImage: "arrow.clockwise"
                    )
                }
                .buttonStyle(GamingButtonStyle(variant: .primary))
            }

        case .checking:
            HStack(spacing: ThemeSpacing.sm) {
                ProgressView()
                    .controlSize(.small)

                Text(L10n.text("Sprawdzanie wydań na GitHubie…", en: "Checking GitHub Releases…"))
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(ThemeColors.textSecondary)

                Spacer()
            }

        case .upToDate(let current, _):
            HStack(spacing: ThemeSpacing.md) {
                HStack(spacing: ThemeSpacing.xs) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ThemeColors.statusOptimal)

                    Text(L10n.text(
                        "Masz najnowszą wersję MacPulse (v\(current.description)).",
                        en: "You are running the latest MacPulse version (v\(current.description))."
                    ))
                    .font(ThemeTypography.rowPrimary)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textPrimary)
                }

                Spacer()

                Button {
                    Task { await viewModel.checkForUpdates() }
                } label: {
                    Label(
                        L10n.text("Sprawdź ponownie", en: "Check Again"),
                        systemImage: "arrow.clockwise"
                    )
                }
                .buttonStyle(GamingButtonStyle(variant: .secondary))
            }

        case .updateAvailable(let release):
            VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                HStack(spacing: ThemeSpacing.sm) {
                    Text(L10n.text("Dostępna nowa wersja \(release.tagName)", en: "New version \(release.tagName) available"))
                        .font(ThemeTypography.rowPrimary)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)

                    if let size = release.dmgSizeBytes, size > 0 {
                        Text(ByteFormatter.formatBytes(UInt64(size)))
                            .font(ThemeTypography.micro)
                            .monospacedDigit()
                            .foregroundStyle(ThemeColors.textSecondary)
                            .padding(.horizontal, ThemeSpacing.xs)
                            .padding(.vertical, ThemeSpacing.xxs)
                            .background(ThemeColors.bgSurfaceHover, in: Capsule())
                    }

                    Spacer()
                }

                if !release.releaseNotes.isEmpty {
                    Text(release.releaseNotes)
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textSecondary)
                        .lineLimit(3)
                }

                HStack(spacing: ThemeSpacing.xs) {
                    Button {
                        viewModel.downloadUpdate(autoOpen: true)
                    } label: {
                        Label(
                            release.hasDirectDownload
                                ? L10n.text("Pobierz i zainstaluj z GitHuba", en: "Download & Install from GitHub")
                                : L10n.text("Otwórz wydanie na GitHubie", en: "Open GitHub Release"),
                            systemImage: "arrow.down.circle.fill"
                        )
                    }
                    .buttonStyle(GamingButtonStyle(variant: .primary))

                    Button {
                        viewModel.openReleasePageOnGitHub()
                    } label: {
                        Label(
                            L10n.text("Zobacz na GitHubie", en: "View on GitHub"),
                            systemImage: "safari"
                        )
                    }
                    .buttonStyle(GamingButtonStyle(variant: .secondary))
                }
            }

        case .downloading(let release, let progress, let downloadedBytes, let totalBytes):
            VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                HStack {
                    Text(L10n.text("Pobieranie \(release.tagName) z GitHuba…", en: "Downloading \(release.tagName) from GitHub…"))
                        .font(ThemeTypography.rowPrimary)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)

                    Spacer()

                    let downloadedText = ByteFormatter.formatBytes(UInt64(max(0, downloadedBytes)))
                    let totalText = totalBytes > 0 ? " / \(ByteFormatter.formatBytes(UInt64(totalBytes)))" : ""
                    let percentText = ByteFormatter.formatPercent(progress * 100, decimals: 0)
                    Text("\(downloadedText)\(totalText) (\(percentText))")
                        .font(ThemeTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textSecondary)
                }

                GradientProgressBar(progress: progress, height: 8)

                HStack {
                    Spacer()
                    Button {
                        viewModel.cancelDownload()
                    } label: {
                        Text(L10n.text("Anuluj", en: "Cancel"))
                    }
                    .buttonStyle(GamingButtonStyle(variant: .secondary))
                }
            }

        case .readyToInstall(let release, let localFileURL):
            VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                HStack(spacing: ThemeSpacing.xs) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ThemeColors.statusOptimal)

                    Text(L10n.text(
                        "Pobrano \(release.tagName) (\(localFileURL.lastPathComponent))",
                        en: "Downloaded \(release.tagName) (\(localFileURL.lastPathComponent))"
                    ))
                    .font(ThemeTypography.rowPrimary)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                }

                HStack(spacing: ThemeSpacing.xs) {
                    Button {
                        viewModel.openDownloadedInstaller()
                    } label: {
                        Label(
                            L10n.text("Otwórz instalator (.dmg)", en: "Open Installer (.dmg)"),
                            systemImage: "shippingbox.fill"
                        )
                    }
                    .buttonStyle(GamingButtonStyle(variant: .primary))

                    Button {
                        viewModel.revealDownloadedInstaller()
                    } label: {
                        Label(
                            L10n.text("Pokaż w Finderze", en: "Reveal in Finder"),
                            systemImage: "folder"
                        )
                    }
                    .buttonStyle(GamingButtonStyle(variant: .secondary))
                }
            }

        case .failed(let message):
            HStack(spacing: ThemeSpacing.md) {
                HStack(spacing: ThemeSpacing.xs) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ThemeColors.statusCritical)

                    Text(message)
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textPrimary)
                }

                Spacer()

                HStack(spacing: ThemeSpacing.xs) {
                    Button {
                        Task { await viewModel.checkForUpdates() }
                    } label: {
                        Label(
                            L10n.text("Spróbuj ponownie", en: "Retry"),
                            systemImage: "arrow.clockwise"
                        )
                    }
                    .buttonStyle(GamingButtonStyle(variant: .primary))

                    Button {
                        viewModel.openReleasePageOnGitHub()
                    } label: {
                        Text("GitHub")
                    }
                    .buttonStyle(GamingButtonStyle(variant: .secondary))
                }
            }
        }
    }
}
