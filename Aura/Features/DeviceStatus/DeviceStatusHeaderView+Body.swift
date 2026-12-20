import AirliftFFI
import Darwin
import SwiftUI

extension DeviceStatusHeaderView {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button { folded.toggle() } label: {
                HStack {
                    Label(folded ? currentDisplayName() : L("Моё устройство"), systemImage: "iphone")
                        .font(.subheadline.bold())
                    Spacer()
                    Image(systemName: folded ? "chevron.down" : "chevron.up")
                }.foregroundColor(WinterGlass.gold).padding(.vertical, 6).contentShape(Rectangle())
            }.buttonStyle(.plain)
            if !folded {
            HStack(spacing: 12) {
                AuraPhoneMiniature(title: currentDisplayName(), asset: resolvedDeviceAsset ?? "", wallpaperData: previewData,
                                   defaultWallpaper: wallpaperAssetName)
                    .frame(width: 112, height: 184)
                    .background(RadialGradient(colors: [.mint.opacity(0.32), .clear],
                                               center: .center, startRadius: 4, endRadius: 87))
                    .overlay(alignment: .bottom) {
                        Image(systemName: "arrow.left.and.right")
                            .font(.caption2).foregroundColor(WinterGlass.gold).allowsHitTesting(false)
                    }
                    .shadow(color: .black.opacity(0.38), radius: 7, x: 4, y: 7)

                VStack(alignment: .leading, spacing: 6) {
                    if isDetecting {
                        Text(L("Определение айфона..."))
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.secondary)
                    } else {
                        Text(currentDisplayName())
                            .font(.system(.title3, design: .rounded).bold())
                            .foregroundColor(.white)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Label(iosVersionString, systemImage: "applelogo")
                        .font(.caption.bold())
                        .foregroundColor(WinterGlass.gold)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(WinterGlass.gold.opacity(0.12), in: Capsule())

                    if !isDetecting, let color = detectedColorName, !color.isEmpty {
                        Text(L("Цвет: %@", color))
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    } else if !isDetecting && resolvedDeviceAsset == nil {
                        Text(L("Цвет не определён"))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(exploitTitleText)
                            .font(.system(size: 11, weight: .semibold, design: .rounded))

                        Text(exploitVersionText)
                            .font(.system(size: 10, weight: .medium, design: .rounded))
                    }
                    .foregroundColor(exploitBadgeColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(exploitBadgeColor.opacity(0.15))
                    )
                }

                Spacer(minLength: 0)
            }


            Button { showingStudio = true } label: {
                Label(L("Открыть 3D-модель"), systemImage: "cube.fill")
                    .font(.subheadline.bold()).frame(maxWidth: .infinity).padding(.vertical, 12)
                    .foregroundColor(.black).background(WinterGlass.gold, in: Capsule())
            }
            .buttonStyle(.plain)
            .fullScreenCover(isPresented: $showingStudio) {
                AuraPhoneStudio(customWallpaper: !previewData.isEmpty, title: currentDisplayName(), asset: resolvedDeviceAsset ?? "",
                                wallpaper: UIImage(data: previewData) ?? wallpaperAssetName.flatMap { UIImage(named: $0) })
            }
            AuraDeviceMetrics()
            if !previewData.isEmpty {
                Button(L("Вернуть стандартное превью")) { previewData = Data() }
                    .buttonStyle(.borderless).font(.caption)
            }
            Button {
                showDevicePickerSheet = true
            } label: {
                HStack {
                    Label(L("Сменить цвет и модель"), systemImage: "paintpalette.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(WinterGlass.gold)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(.ultraThinMaterial, in: Capsule())
                .contentShape(Capsule())
            }
            .buttonStyle(FluidPressButtonStyle())


            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                showLanguagePickerSheet = true
            } label: {
                HStack {
                    Label(L("Сменить язык"), systemImage: "globe")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(WinterGlass.gold)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(.ultraThinMaterial, in: Capsule())
                .contentShape(Capsule())
            }
            .buttonStyle(FluidPressButtonStyle())
            }
        }
        .padding(.vertical, 10)
        .hideRowSeparatorCompat()
        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
        .onAppear {
            loadSavedOrDetectDevice()
        }
        .onChange(of: savedDeviceIndex) { _ in
            if isManualDeviceOverride, savedDeviceIndex >= 0 && savedDeviceIndex < catalog.count {
                resolvedDeviceAsset = catalog[savedDeviceIndex].asset
            }
        }
        .onChange(of: debugDeviceIdentifier) { newVal in
            if isManualDeviceOverride, !newVal.isEmpty {
                resolvedDeviceAsset = newVal
            }
        }
        .onChange(of: selectedExploitRaw) { _ in
            if !isManualDeviceOverride {
                refreshDeviceDetection(force: true)
            }
        }
        .compatibleOnChange(of: mgr.sbxready) { _, ready in
            if ready && !isManualDeviceOverride {
                refreshDeviceDetection(force: true)
            }
        }
        .compatibleOnChange(of: mgr.vfsready) { _, ready in
            if ready && !isManualDeviceOverride {
                refreshDeviceDetection(force: true)
            }
        }
        .sheet(isPresented: $showDevicePickerSheet) {
            ManualDevicePickerSheet(
                savedDeviceIndex: $savedDeviceIndex,
                debugDeviceIdentifier: $debugDeviceIdentifier,
                isManualDeviceOverride: $isManualDeviceOverride,
                currentDetectedIndex: detectedCatalogIndex,
                catalog: catalog,
                onResetToAuto: {
                    refreshDeviceDetection(force: true)
                }
            )
            .sheetDetentsMediumLarge()
        }
        .sheet(isPresented: $showLanguagePickerSheet) {
            AppLanguagePickerView()
        }
    }
}
