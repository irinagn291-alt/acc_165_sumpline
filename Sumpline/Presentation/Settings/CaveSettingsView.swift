import SwiftUI

struct CaveSettingsView: View {
    let container: SumContainer
    let onSaved: () -> Void

    @State private var preferences = SurveyPreferences()
    @State private var exportText = ""
    @State private var showExport = false
    @State private var status: String?

    var body: some View {
        Form {
            Section {
                HStack {
                    Text("Declination")
                        .font(SumplineFace.banner(13))
                        .foregroundStyle(SumplineInk.chalk)
                    TextField("degrees", value: $preferences.declinationDegrees, format: .number)
                        .keyboardType(.numbersAndPunctuation)
                        .multilineTextAlignment(.trailing)
                        .font(SumplineFace.figure(13))
                        .foregroundStyle(SumplineInk.limestone)
                }
                HStack {
                    Text("Length unit")
                        .font(SumplineFace.banner(13))
                        .foregroundStyle(SumplineInk.chalk)
                    TextField("m", text: $preferences.lengthUnit)
                        .multilineTextAlignment(.trailing)
                        .font(SumplineFace.figure(13))
                        .foregroundStyle(SumplineInk.limestone)
                }
                Toggle(isOn: $preferences.showBacksights) {
                    Text("Read backsights")
                        .font(SumplineFace.banner(13))
                        .foregroundStyle(SumplineInk.chalk)
                }
                .tint(SumplineInk.limestone)
                Button("Save to the survey store") {
                    Task {
                        do {
                            try await container.preferencesRepository.save(preferences)
                            status = "Saved. Legs reduce with the new declination."
                            onSaved()
                        } catch {
                            status = error.localizedDescription
                        }
                    }
                }
                .font(SumplineFace.banner(13))
                .foregroundStyle(SumplineInk.limestone)
            } header: {
                sectionTitle("Instrument")
            }
            .listRowBackground(SumplineInk.segmentEdge.opacity(0.4))

            Section {
                Button("Export Survex .svx") {
                    Task {
                        exportText = (try? await container.exporter.exportSVX()) ?? ""
                        showExport = true
                    }
                }
                .font(SumplineFace.banner(13))
                .foregroundStyle(SumplineInk.limestone)
            } header: {
                sectionTitle("Data")
            }
            .listRowBackground(SumplineInk.segmentEdge.opacity(0.4))

            Section {
                Link(destination: URL(string: "https://sumpline-clinoplot.pro/contact-us")!) {
                    Text("Contact Us")
                        .font(SumplineFace.banner(13))
                        .foregroundStyle(SumplineInk.limestone)
                }
            } header: {
                sectionTitle("Support")
            }
            .listRowBackground(SumplineInk.segmentEdge.opacity(0.4))

            if let status {
                Section {
                    Text(status)
                        .font(SumplineFace.banner(12))
                        .foregroundStyle(SumplineInk.chalk.opacity(0.6))
                }
                .listRowBackground(Color.clear)
            }
        }
        .scrollContentBackground(.hidden)
        .background(SumplineInk.wetDark)
        .task { preferences = (try? await container.preferencesRepository.load()) ?? SurveyPreferences() }
        .sheet(isPresented: $showExport) {
            exportSheet
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text.uppercased())
            .font(SumplineFace.banner(10))
            .tracking(0.6)
            .foregroundStyle(SumplineInk.chalk.opacity(0.45))
    }

    private var exportSheet: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Survex export")
                    .font(SumplineFace.caveName(20))
                    .foregroundStyle(SumplineInk.chalk)
                Spacer()
                Button {
                    showExport = false
                } label: {
                    Text("CLOSE")
                        .font(SumplineFace.banner())
                        .tracking(0.66)
                        .foregroundStyle(SumplineInk.limestone)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
            ScrollView {
                Text(exportText)
                    .font(SumplineFace.figure(11))
                    .foregroundStyle(SumplineInk.chalk.opacity(0.8))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
            }
        }
        .background(SumplineInk.wetDark.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }
}

#if DEBUG
#Preview {
    CaveSettingsView(container: .preview(), onSaved: {})
        .background(SumplineInk.wetDark)
}
#endif
