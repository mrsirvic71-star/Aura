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
                ZStack(alignment: .leading) {
                    if let asset = resolvedDeviceAsset,
                       let baseAsset = mappedAssetKey(for: asset),
                       let croppedImage = UIImage.smartCroppedImage(named: baseAsset) {
                        let aspect = croppedImage.size.width / max(croppedImage.size.height, 1)
                        let targetHeight: CGFloat = 110
                        let targetWidth = targetHeight * aspect

                        let screenWidth = targetWidth * 0.72
                        let screenHeight = targetHeight - 4
                        let screenOffsetX = targetWidth * 0.28
                        let notchOffsetX = screenOffsetX

                        Group {
                            if let selected = UIImage(data: previewData) {
                                Image(uiImage: selected).resizable().scaledToFill()
                            } else if let wallpaperName = wallpaperAssetName,
                               let wallpaperImage = UIImage(named: wallpaperName) {
                                Image(uiImage: wallpaperImage)
                                    .resizable()
                                    .scaledToFill()
                            } else {
                                LinearGradient(colors: [.mint, .indigo, .black],
                                               startPoint: .topLeading, endPoint: .bottomTrailing)
                                    .overlay(Image(systemName: "snowflake").foregroundColor(.white))
                            }
                        }
                        .frame(width: screenWidth, height: screenHeight)
                        .clipShape(RoundedRectangle(cornerRadius: screenCornerRadius, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: screenCornerRadius, style: .continuous)
                                .stroke(Color.black, lineWidth: bezelLineWidth)
                        )
                        .shadow(color: Color.black.opacity(0.4), radius: 1.5, x: 2, y: 2)
                        .offset(x: screenOffsetX, y: 0)

                        ZStack(alignment: .top) {
                            if hasDynamicIsland {
                                Capsule()
                                    .fill(Color.black)
                                    .frame(width: 17, height: 5.5)
                                    .padding(.top, 3.2)
                            } else if hasNotch {
                                BottomRoundedShape(radius: 2)
                                    .fill(Color.black)
                                    .frame(width: 18, height: 5)
                                    .padding(.top, 0)
                            }
                        }
                        .frame(width: screenWidth, height: screenHeight, alignment: .top)
                        .offset(x: notchOffsetX, y: 0)

                        Image(uiImage: croppedImage)
                            .resizable()
                            .scaledToFit()
                            .frame(height: targetHeight)
                            .shadow(color: Color.black.opacity(0.4), radius: 1.5, x: 2, y: 2)
                    } else {
                        ZStack {
                            WinterGlass(radius: 16)
                            if let selected = UIImage(data: previewData) {
                                Image(uiImage: selected).resizable().scaledToFill().frame(width: 60, height: 105)
                                    .clipShape(RoundedRectangle(cornerRadius: 13))
                            } else if isDetecting {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle())
                            } else {
                                Image(systemName: "iphone")
                                    .font(.system(size: 44, weight: .light))
                                    .foregroundColor(WinterGlass.gold)
                            }
                        }
                        .frame(width: 65, height: 110)
                    }
                }
                 .frame(width: 106, height: 138)
                .background(
                    RadialGradient(colors: [.mint.opacity(0.36), .clear],
                                   center: .center, startRadius: 2, endRadius: 72)
                )
                .overlay(alignment: .topTrailing) {
                    Image(systemName: "sparkles").foregroundColor(WinterGlass.gold)
                        .font(.caption).padding(5)
                }
                .rotation3DEffect(.degrees(-16), axis: (x: 0.15, y: 1, z: 0), perspective: 0.6)
                .shadow(color: .black.opacity(0.45), radius: 8, x: 7, y: 9)
                .accessibilityHidden(true)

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
                AuraPhoneStudio(title: currentDisplayName(), asset: resolvedDeviceAsset ?? "",
                                wallpaper: UIImage(data: previewData) ?? wallpaperAssetName.flatMap { UIImage(named: $0) },
                                island: hasDynamicIsland, notch: hasNotch)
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
