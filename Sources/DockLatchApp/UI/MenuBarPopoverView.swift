import DockLatchCore
import SwiftUI

struct MenuBarPopoverView: View {
    @Bindable var controller: DockLatchController

    private var strings: AppStrings { controller.strings }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerSection

            if !controller.isAccessibilityTrusted {
                permissionBanner
            } else if controller.isEventTapBlocked {
                eventTapBlockedBanner
            }

            if !controller.displaysHaveSeparateSpaces {
                warningBanner(
                    title: strings.separateSpacesWarningTitle,
                    message: strings.separateSpacesWarningBody,
                    icon: "rectangle.split.2x1"
                )
            }

            if controller.isSavedDisplayDisconnected, let saved = controller.savedLockedIdentifier {
                infoBanner(
                    text: strings.waitingForDisplay(saved.lastKnownName),
                    icon: "cable.connector.horizontal"
                )
            }

            if controller.isTargetEdgeObstructed {
                infoBanner(
                    text: strings.obstructedEdgeWarning,
                    icon: "exclamationmark.circle"
                )
            }

            displaysSection

            Divider()

            settingsSection

            Divider()

            footerSection
        }
        .padding(14)
        .frame(width: 348)
    }

    // MARK: - Sections

    private var headerSection: some View {
        HStack(spacing: 10) {
            Image(systemName: controller.menuBarSymbolName)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(controller.isAccessibilityTrusted && controller.isEnabled ? Color.accentColor : .secondary)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(strings.appName)
                        .font(.headline)
                    Text(strings.orientationLabel(controller.dockOrientation))
                        .font(.caption2.weight(.medium))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.primary.opacity(0.08)))
                        .foregroundStyle(.secondary)
                }

                Text(controller.statusSummaryText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Toggle("", isOn: $controller.isEnabled)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        }
    }

    private var permissionBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "hand.raised.fill")
                    .foregroundStyle(.orange)
                Text(strings.permissionTitle)
                    .font(.subheadline.weight(.semibold))
            }

            Text(strings.permissionBody)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Button(strings.grantPermissionButton) {
                    controller.requestAccessibilityPermission()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button(strings.openSettingsButton) {
                    controller.openAccessibilitySettings()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.orange.opacity(0.12))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.orange.opacity(0.35), lineWidth: 1)
        )
    }

    private var eventTapBlockedBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text(strings.eventTapBlockedTitle)
                    .font(.subheadline.weight(.semibold))
            }

            Text(strings.eventTapBlockedBody)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Button(strings.openSettingsButton) {
                    controller.openAccessibilitySettings()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button(strings.retryButton) {
                    controller.retryEventTap()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.orange.opacity(0.12))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.orange.opacity(0.35), lineWidth: 1)
        )
    }

    private var displaysSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(strings.displaysSectionTitle)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(strings.displayMapHint)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if !controller.displays.isEmpty {
                DisplayArrangementView(
                    displays: controller.displays,
                    lockedDisplayID: controller.resolvedLockedDisplay?.id,
                    currentDockDisplayID: controller.currentDockDisplayID,
                    dockOrientation: controller.dockOrientation
                ) { display in
                    controller.lockToDisplay(display)
                }
            }

            VStack(spacing: 4) {
                ForEach(controller.displays) { display in
                    displayRow(display)
                }
            }

            if controller.displays.count > 1 && controller.isAccessibilityTrusted {
                Button {
                    controller.bringDockToLockedDisplay()
                } label: {
                    Label(strings.bringDockNowButton, systemImage: "arrow.uturn.down.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .padding(.top, 2)
            }
        }
    }

    private func displayRow(_ display: DisplayDescriptor) -> some View {
        let isLocked = controller.resolvedLockedDisplay?.id == display.id
        let hasDock = controller.currentDockDisplayID == display.id

        return Button {
            controller.lockToDisplay(display)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: isLocked ? "lock.fill" : "display")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isLocked ? Color.accentColor : .secondary)
                    .frame(width: 16)

                VStack(alignment: .leading, spacing: 1) {
                    Text(display.name)
                        .font(.system(size: 12, weight: isLocked ? .semibold : .regular))
                        .lineLimit(1)
                    Text(display.resolutionLabel)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                HStack(spacing: 4) {
                    if display.isMain {
                        badge(strings.mainBadge, color: .secondary)
                    }
                    if hasDock {
                        badge(strings.dockHereBadge, color: .green)
                    }
                    if isLocked {
                        badge(strings.lockedBadge, color: .accentColor)
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(isLocked ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .stroke(isLocked ? Color.accentColor.opacity(0.45) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(strings.settingsSectionTitle)
                .font(.subheadline.weight(.semibold))

            HStack {
                Text(strings.protectionModeLabel)
                    .font(.caption)
                Spacer()
                Picker("", selection: $controller.lockMode) {
                    Text(strings.modeHybrid).tag(LockMode.hybrid)
                    Text(strings.modeReactive).tag(LockMode.reactiveOnly)
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .controlSize(.small)
                .frame(width: 165)
            }

            if controller.lockMode == .hybrid {
                HStack(spacing: 8) {
                    Text(strings.guardThicknessLabel)
                        .font(.caption)
                    Spacer()
                    Slider(value: $controller.guardThickness, in: 1.0...5.0, step: 0.5)
                        .controlSize(.mini)
                        .frame(width: 115)
                    Text(String(format: "%.1f pt", controller.guardThickness))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 38, alignment: .trailing)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(strings.bypassKeyLabel)
                        .font(.caption)
                    Spacer()
                    Picker("", selection: $controller.bypassModifier) {
                        ForEach(BypassModifier.allCases) { modifier in
                            Text(strings.bypassModifierLabel(modifier)).tag(modifier)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .controlSize(.small)
                    .frame(width: 165)
                }

                if controller.bypassModifier != .none {
                    Text(strings.bypassKeyHint)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            HStack {
                Text(strings.languageLabel)
                    .font(.caption)
                Spacer()
                Picker("", selection: $controller.language) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(strings.languageOptionLabel(lang)).tag(lang)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .controlSize(.small)
                .frame(width: 165)
            }

            Toggle(strings.globalHotKeyLabel, isOn: $controller.isGlobalHotKeyEnabled)
                .font(.caption)
                .toggleStyle(.checkbox)

            if controller.loginItemStatus != .unavailable {
                VStack(alignment: .leading, spacing: 2) {
                    Toggle(
                        strings.launchAtLoginLabel,
                        isOn: Binding(
                            get: { controller.loginItemStatus == .enabled },
                            set: { controller.setLaunchAtLogin($0) }
                        )
                    )
                    .font(.caption)
                    .toggleStyle(.checkbox)

                    if controller.loginItemStatus == .requiresApproval {
                        Button(strings.loginApprovalNeeded) {
                            controller.openLoginItemsSettings()
                        }
                        .buttonStyle(.link)
                        .font(.caption2)
                    }
                }
            }
        }
    }

    private var footerSection: some View {
        HStack(spacing: 6) {
            Text(controller.appVersionLabel)
                .font(.caption2)
                .foregroundStyle(.tertiary)

            Text("·")
                .font(.caption2)
                .foregroundStyle(.tertiary)

            Button {
                controller.openReleasesPage()
            } label: {
                HStack(spacing: 2) {
                    Text(strings.checkForUpdatesButton)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 8, weight: .semibold))
                }
            }
            .buttonStyle(.plain)
            .font(.caption2.weight(.medium))
            .foregroundStyle(.secondary)
            .help(strings.checkForUpdatesTooltip)

            Spacer()

            Button(strings.quitButton) {
                controller.quitApp()
            }
            .buttonStyle(.plain)
            .font(.caption.weight(.medium))
            .foregroundStyle(.secondary)
            .keyboardShortcut("q")
        }
    }

    // MARK: - Helpers

    private func badge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .semibold))
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(Capsule().fill(color.opacity(0.16)))
            .foregroundStyle(color)
    }

    private func warningBanner(title: String, message: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .foregroundStyle(.yellow)
                Text(title)
                    .font(.caption.weight(.semibold))
            }
            Text(message)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.yellow.opacity(0.10))
        )
    }

    private func infoBanner(text: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(text)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.primary.opacity(0.05))
        )
    }
}
