import SwiftUI

struct StepTrackerView: View {
    @StateObject private var vm = StepViewModel()

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {

                // Availability / Authorization badges
                HStack(spacing: 12) {
                    Label(vm.isAvailable ? "Pedometer Available" : "Not Available",
                          systemImage: vm.isAvailable ? "checkmark.circle.fill" : "xmark.octagon.fill")
                        .foregroundStyle(vm.isAvailable ? .green : .red)
                    Label("Auth: \(vm.authorizationLabel)", systemImage: "person.badge.key.fill")
                        .foregroundStyle(vm.isAuthorized ? .green : .orange)
                }
                .font(.footnote)

                // Big number display
                VStack(spacing: 8) {
                    Text("\(vm.combinedTodayTotal)")
                        .font(.system(size: 64, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text("steps today")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 8)

                // Live section
                GroupBox {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Live session")
                                .font(.headline)
                            Spacer()
                            Text("Last update: \(vm.lastUpdateString)")
                                .foregroundStyle(.secondary)
                                .font(.footnote)
                        }

                        HStack {
                            Text("Live steps:")
                            Spacer()
                            Text("\(vm.stepsLive)")
                                .font(.title2.monospacedDigit())
                        }

                        HStack {
                            Text("Queried since midnight:")
                            Spacer()
                            Text("\(vm.stepsToday)")
                                .font(.title3.monospacedDigit())
                        }

                        HStack(spacing: 12) {
                            Button {
                                vm.startLiveUpdates()
                            } label: {
                                Label("Start", systemImage: "play.fill")
                            }
                            .buttonStyle(.borderedProminent)

                            Button {
                                vm.stopLiveUpdates()
                            } label: {
                                Label("Stop", systemImage: "stop.fill")
                            }
                            .buttonStyle(.bordered)

                            Button {
                                Task { await vm.refreshTodayTotal() }
                            } label: {
                                Label("Refresh Today", systemImage: "arrow.clockwise")
                            }
                            .buttonStyle(.bordered)
                        }
                        .padding(.top, 4)
                    }
                }

                // Status
                Text(vm.statusMessage)
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Spacer()
            }
            .padding()
            .navigationTitle("Step Tracker")
        }
        .onAppear { vm.onAppear() }
        .onDisappear { vm.onDisappear() }
        .alert("Motion Access or Pedometer Error", isPresented: $vm.showErrorAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(vm.errorText)
        }
    }
}

struct StepTrackerView_Previews: PreviewProvider {
    static var previews: some View {
        StepTrackerView()
    }
}
