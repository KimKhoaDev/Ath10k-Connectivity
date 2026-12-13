import SwiftUI
import AppKit

@MainActor
struct CompactNetworkPanel: View {
    @ObservedObject var model: NetworkModel
    let open: (AppPanel) -> Void
    let showAbout: () -> Void
    @AppStorage("Ath10kUI.otherNetworksExpanded") private var expanded = true
    @State private var hoveredID: String?

    private var sections: NetworkSections {
        NetworkSections(networks: model.networks, profiles: model.profiles,
                        connectedBSSID: model.linkUp ? model.connectedBSSID : "")
    }
    private func rowsHeight(_ sections: NetworkSections) -> CGFloat {
        let count = sections.known.count + (expanded ? sections.other.count : 0)
        return min(330, max(76, CGFloat(count) * 38 + (sections.known.isEmpty ? 30 : 62)))
    }
    var body: some View {
        let sections = self.sections
        return VStack(spacing: 0) {
            WiFiTile(on: model.wifiEnabled,
                     detail: model.wifiEnabled && model.linkUp ? model.connectedSSID : model.status) {
                model.setWiFiEnabled(!model.wifiEnabled)
            }
            .disabled(!model.available)
            .help(L10n.text("Pausa a conexão e as buscas do app. O rádio não é desligado fisicamente."))
            .padding(10)

            if !model.available {
                VStack(alignment: .leading, spacing: 8) {
                    Label(model.status, systemImage: "exclamationmark.circle")
                        .font(.system(size: 12)).foregroundStyle(.secondary)
                    Button(L10n.text("Abrir diagnóstico…")) { open(.diagnostics) }.modifier(GlassButton())
                }.frame(maxWidth: .infinity, alignment: .leading).padding(14)
            } else if !model.wifiEnabled {
                Label(L10n.text("Conexões Wi-Fi pausadas"), systemImage: "wifi.slash")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(16)
                if model.linkUp || model.canCancel {
                    HStack {
                        Text(model.status).font(.caption)
                        Spacer()
                        Button(L10n.text("Desconectar")) { model.disconnect() }.modifier(GlassButton())
                    }.padding(.horizontal, 14).padding(.bottom, 10)
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 3) {
                        if !sections.known.isEmpty {
                            HStack {
                                sectionTitle(L10n.text("Redes conhecidas"))
                                Spacer()
                                Button { open(.knownNetworks) } label: { Image(systemName: "ellipsis") }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(L10n.text("Gerenciar redes conhecidas"))
                            }.padding(.horizontal, 8).padding(.top, 5)
                            ForEach(sections.known) { group in networkRow(group) }
                            Divider().padding(.horizontal, 8).padding(.vertical, 4)
                        }
                        if model.linkUp && !sections.known.contains(where: { $0.isConnected }) {
                            Button {
                                model.selection = nil; open(.connection)
                            } label: {
                                HStack(spacing: 9) {
                                    NetworkSignalIcon(signal: model.signal, connected: true)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(model.connectedSSID).lineLimit(1)
                                        Text(model.activeRadio.summary).font(.system(size: 10)).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "info.circle").foregroundStyle(.secondary)
                                }.padding(.horizontal, 8).padding(.vertical, 5)
                            }.buttonStyle(NetworkRowStyle())
                        }
                        Button { withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) { expanded.toggle() } } label: {
                            HStack {
                                sectionTitle(L10n.text("Outras redes"))
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .rotationEffect(.degrees(expanded ? 90 : 0))
                                    .font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                            }.padding(.horizontal, 8).padding(.vertical, 5).contentShape(Rectangle())
                        }.buttonStyle(.plain)
                            .accessibilityValue(expanded ? L10n.text("Expandido") : L10n.text("Recolhido"))
                        if expanded {
                            ForEach(sections.other) { group in networkRow(group).transition(.opacity.combined(with: .move(edge: .top))) }
                            if sections.other.isEmpty {
                                Text(model.scanning ? L10n.text("Pesquisando redes…") : L10n.text("Nenhuma rede disponível"))
                                    .font(.system(size: 12)).foregroundStyle(.secondary)
                                    .padding(.horizontal, 8).padding(.vertical, 10)
                            }
                        }
                    }.padding(.horizontal, 6).padding(.vertical, 5)
                    .animation(.spring(response: 0.35, dampingFraction: 0.85), value: sections.other.map(\.id))
                    .animation(.spring(response: 0.35, dampingFraction: 0.85), value: sections.known.map(\.id))
                }.frame(height: rowsHeight(sections))

                if model.switching || model.scanning || (model.canCancel && !model.linkUp) {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.mini)
                        Text(model.switching ? model.status : (model.scanning ? L10n.text("Pesquisando redes…") : model.status))
                            .font(.caption).foregroundStyle(.secondary).lineLimit(2)
                        Spacer(minLength: 4)
                        Button {
                            if model.switching { model.cancel() } else if model.scanning { model.refresh() } else { model.cancel() }
                        } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                            .buttonStyle(.plain)
                            .accessibilityLabel(model.scanning && !model.switching ? L10n.text("Cancelar busca") : L10n.text("Cancelar conexão"))
                    }.padding(.horizontal, 14).padding(.vertical, 7)
                }
                if model.autoJoinPaused {
                    HStack {
                        Text(L10n.text("Conexão automática pausada")).font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Button(L10n.text("Retomar")) { model.resumeAutoJoin() }.modifier(GlassButton())
                    }.padding(.horizontal, 14).padding(.vertical, 7)
                }
                Button(L10n.text("Outra rede…")) { model.selection = nil; open(.connection) }
                    .buttonStyle(FooterRowStyle()).disabled(!model.available)
                    .padding(.horizontal, 6)
            }

            Divider().padding(.horizontal, 12)
            HStack(spacing: 4) {
                Button(L10n.text("Ajustes de Wi-Fi…")) { open(.preferences) }.buttonStyle(FooterRowStyle())
                Button {
                    if model.scanning { model.refresh() } else if model.wifiEnabled { model.refresh() }
                } label: { Image(systemName: model.scanning ? "xmark" : "arrow.clockwise").frame(width: 24, height: 28) }
                    .buttonStyle(.plain).disabled(!model.available || !model.wifiEnabled || model.switching)
                    .help(model.scanning ? L10n.text("Cancelar busca") : L10n.text("Pesquisar redes"))
                    .accessibilityLabel(model.scanning ? L10n.text("Cancelar busca") : L10n.text("Pesquisar redes"))
                Menu {
                    Button(L10n.text("Redes conhecidas…")) { open(.knownNetworks) }
                    Button(L10n.text("Diagnóstico…")) { open(.diagnostics) }
                    Divider()
                    Button(L10n.text("Sobre Ath10k Connectivity")) {
                        showAbout()
                    }
                    Button(L10n.text("Sair do Ath10k Connectivity")) { NSApp.terminate(nil) }
                } label: { Image(systemName: "ellipsis").frame(width: 20, height: 26) }
                    .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                    .accessibilityLabel(L10n.text("Mais opções"))
            }.padding(.horizontal, 6).padding(.vertical, 5)
        }
        .frame(width: 320)
        .fixedSize(horizontal: false, vertical: true)
        .modifier(GlassPanel())
    }
    private func sectionTitle(_ title: String) -> some View {
        Text(title).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
    }
    private func networkRow(_ group: NetworkGroup) -> some View {
        HStack(spacing: 0) {
            Button {
                if group.isConnected {
                    model.selection = group.preferred.id; open(.connection)
                } else if !model.connectFromMenu(group.preferred) { open(.connection) }
            } label: {
                HStack(spacing: 9) {
                    NetworkSignalIcon(signal: group.preferred.signal, connected: group.isConnected)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(group.preferred.name).font(.system(size: 13, weight: .medium))
                            .lineLimit(1).truncationMode(.middle)
                        if group.isConnected {
                            Text(model.signal == Int(Int32.min) ? model.activeRadio.summary
                                 : "\(model.activeRadio.summary) · \(model.signal) dBm").font(.system(size: 10)).foregroundStyle(.secondary)
                        } else if !group.preferred.supported {
                            Text(L10n.text("Conexão não disponível")).font(.system(size: 10)).foregroundStyle(.secondary)
                        } else if group.has2GHz && group.has5GHz {
                            Text(L10n.text("2,4 GHz e 5 GHz")).font(.system(size: 10)).foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 3)
                    if group.preferred.secure {
                        Image(systemName: "lock.fill").font(.system(size: 10)).foregroundStyle(.secondary)
                    }
                }.padding(.leading, 8).padding(.trailing, 5).frame(minHeight: 36).contentShape(Rectangle())
            }.buttonStyle(NetworkRowStyle())
                .accessibilityValue(group.isConnected ? L10n.text("Conectada") : "")
            Button {
                model.selection = group.preferred.id; open(.connection)
            } label: {
                Image(systemName: "info.circle").font(.system(size: 12))
                    .foregroundStyle(.secondary).frame(width: 25, height: 30).contentShape(Rectangle())
            }.buttonStyle(.plain).help(L10n.text("Detalhes e escolha de banda"))
                .accessibilityLabel(L10n.format("Detalhes de %@", group.preferred.name))
        }
        .background(hoveredID == group.id ? Color.primary.opacity(0.065) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .animation(.easeOut(duration: 0.15), value: hoveredID)
        .onHover { hovering in hoveredID = hovering ? group.id : nil }
    }
}

private struct NetworkSignalIcon: View {
    let signal: Int
    let connected: Bool
    private var level: Double {
        if signal == Int(Int32.min) { return 0.25 }
        if signal < -80 { return 0.25 }
        if signal < -70 { return 0.5 }
        if signal < -60 { return 0.75 }
        return 1
    }
    var body: some View {
        ZStack {
            Circle().fill(connected ? Color.accentColor : Color.primary.opacity(0.10))
            Image(systemName: "wifi", variableValue: level)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(connected ? Color.white : level <= 0.25 ? Color.orange : Color.primary)
        }.frame(width: 26, height: 26).accessibilityHidden(true)
            .scaleEffect(connected ? 1.06 : 1)
            .animation(.spring(response: 0.4, dampingFraction: 0.6), value: connected)
            .animation(.easeInOut(duration: 0.5), value: level)
    }
}
private struct NetworkRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.background(configuration.isPressed ? Color.primary.opacity(0.10) : Color.clear)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
private struct FooterRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 12))
            .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
            .padding(.horizontal, 8).contentShape(Rectangle())
            .background(configuration.isPressed ? Color.primary.opacity(0.09) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}


// Liquid Glass needs the macOS 26 SDK to build and macOS 26 to show.
private struct GlassPanel: ViewModifier {
    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            content.glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        } else {
            content.background(.regularMaterial)
        }
        #else
        content.background(.regularMaterial)
        #endif
    }
}
private struct GlassButton: ViewModifier {
    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            content.buttonStyle(.glass)
        } else {
            content.buttonStyle(.bordered)
        }
        #else
        content.buttonStyle(.bordered)
        #endif
    }
}

// Control Center-style Wi-Fi tile: tap to switch on or off.
private struct WiFiTile: View {
    let on: Bool
    let detail: String
    let toggle: () -> Void
    @State private var hovering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: 10) {
                ZStack {
                    Circle().fill(on ? Color.accentColor : Color.primary.opacity(0.14))
                    Image(systemName: on ? "wifi" : "wifi.slash")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(on ? Color.white : Color.primary)
                }
                .frame(width: 36, height: 36)
                .scaleEffect(on || reduceMotion ? 1 : 0.9)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L10n.text("Wi-Fi")).font(.system(size: 13, weight: .semibold))
                    Text(detail).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(8)
            .contentShape(Capsule())
        }
        .buttonStyle(TileStyle())
        .background(Capsule().fill(Color.primary.opacity(hovering ? 0.12 : 0.07)))
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.18), lineWidth: 1))
        .onHover { hovering = $0 }
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.65), value: on)
        .animation(.easeOut(duration: 0.15), value: hovering)
        .accessibilityValue(on ? "1" : "0")
    }
}
private struct TileStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}
