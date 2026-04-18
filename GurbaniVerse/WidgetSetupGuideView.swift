//
//  WidgetSetupGuideView.swift
//  GurbaniVerse
//
//  Guide for adding the home and lock screen widgets manually.
//

import SwiftUI

struct WidgetSetupGuideView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedSurface: WidgetSetupSurface = .homeScreen
    @State private var selectedStep = 0

    private let homeSteps: [WidgetSetupStep] = [
        WidgetSetupStep(
            title: "Enter Home Screen edit mode",
            detail: "Press and hold an empty area on your Home Screen until apps start moving.",
            imageName: "WidgetStep1"
        ),
        WidgetSetupStep(
            title: "Open widget gallery",
            detail: "Tap Edit, then tap Add Widget or the plus button.",
            imageName: "WidgetStep2"
        ),
        WidgetSetupStep(
            title: "Find Gurbani Verse",
            detail: "Search for Gurbani Verse in the widget list.",
            imageName: "WidgetStep3"
        ),
        WidgetSetupStep(
            title: "Choose a size",
            detail: "Pick small, medium, or large and tap Add Widget.",
            imageName: "WidgetStep4"
        ),
        WidgetSetupStep(
            title: "Finish",
            detail: "Tap Done to save the layout.",
            imageName: "WidgetStep5"
        )
    ]

    private let lockSteps: [WidgetSetupStep] = [
        WidgetSetupStep(
            title: "Open Lock Screen picker",
            detail: "Wake your phone, then long-press the Lock Screen to open wallpaper options.",
            imageName: "LockWidgetStep1"
        ),
        WidgetSetupStep(
            title: "Tap Customize",
            detail: "Swipe to the Lock Screen you want, then tap Customize.",
            imageName: "LockWidgetStep2"
        ),
        WidgetSetupStep(
            title: "Edit the Lock Screen",
            detail: "Select the Lock Screen preview so the widget areas become editable.",
            imageName: "LockWidgetStep3"
        ),
        WidgetSetupStep(
            title: "Open widget picker",
            detail: "Tap the Add Widgets area below the clock.",
            imageName: "LockWidgetStep4"
        ),
        WidgetSetupStep(
            title: "Find Gurbani Verse",
            detail: "Choose Gurbani Verse from the widget app list.",
            imageName: "LockWidgetStep5"
        ),
        WidgetSetupStep(
            title: "Place the widget",
            detail: "Tap or drag the Gurbani Verse lock screen widget into the slot.",
            imageName: "LockWidgetStep6"
        ),
        WidgetSetupStep(
            title: "Save changes",
            detail: "Tap Done to keep the new lock screen widget.",
            imageName: "LockWidgetStep7"
        )
    ]

    private var activeSteps: [WidgetSetupStep] {
        switch selectedSurface {
        case .homeScreen:
            homeSteps
        case .lockScreen:
            lockSteps
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(uiColor: .systemGroupedBackground),
                        Color(uiColor: .secondarySystemGroupedBackground)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(alignment: .leading, spacing: 14) {
                    Text(selectedSurface.title)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 20)

                    Text(selectedSurface.description)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 20)

                    Picker("Widget Surface", selection: $selectedSurface) {
                        ForEach(WidgetSetupSurface.allCases) { surface in
                            Text(surface.segmentTitle).tag(surface)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 20)
                    .padding(.top, 2)

                    TabView(selection: $selectedStep) {
                        ForEach(Array(activeSteps.enumerated()), id: \.offset) { index, step in
                            WidgetSetupSlideCard(number: index + 1, total: activeSteps.count, step: step)
                                .padding(.horizontal, 12)
                                .padding(.bottom, 8)
                                .tag(index)
                        }
                    }
                    .id(selectedSurface)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .tabViewStyle(.page(indexDisplayMode: .always))
                }
                .padding(.top, 18)
                .padding(.bottom, 10)
            }
            .navigationTitle("Widget Setup")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: selectedSurface) { _, _ in
                selectedStep = 0
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

private enum WidgetSetupSurface: String, CaseIterable, Identifiable {
    case homeScreen
    case lockScreen

    var id: String { rawValue }

    var segmentTitle: String {
        switch self {
        case .homeScreen:
            return "Home Screen"
        case .lockScreen:
            return "Lock Screen"
        }
    }

    var title: String {
        switch self {
        case .homeScreen:
            return "Add the widget to your Home Screen"
        case .lockScreen:
            return "Add the widget to your Lock Screen"
        }
    }

    var description: String {
        switch self {
        case .homeScreen:
            return "Widgets must be added manually in iOS. Swipe through each step."
        case .lockScreen:
            return "Use the Lock Screen editor to place the compact Gurbani Verse widget below the clock."
        }
    }
}

private struct WidgetSetupStep {
    let title: String
    let detail: String
    let imageName: String
}

private struct WidgetSetupSlideCard: View {
    let number: Int
    let total: Int
    let step: WidgetSetupStep

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Step \(number) of \(total)")
                .font(.system(size: 12, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 6) {
                Text(step.title)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.primary)

                Text(step.detail)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Image(step.imageName)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, alignment: .center)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color(uiColor: .separator).opacity(0.35), lineWidth: 1)
                )
                .padding(.top, 2)

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color(uiColor: .separator).opacity(0.3), lineWidth: 1)
        )
    }
}

#if DEBUG
#Preview {
    WidgetSetupGuideView()
}
#endif
