//
//  AIAnalysisView.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import SwiftUI

struct AIAnalysisView: View {
    let recording: Recording
    @ObservedObject var viewModel: AIAnalysisViewModel

    @State private var selectedTab: AnalysisTab = .summary

    enum AnalysisTab: String, CaseIterable {
        case summary = "Summary"
        case actionItems = "Action Items"
        case keyPoints = "Key Points"
        case custom = "Ask Question"

        var icon: String {
            switch self {
            case .summary:
                return "doc.text"
            case .actionItems:
                return "checklist"
            case .keyPoints:
                return "star"
            case .custom:
                return "bubble.left.and.bubble.right"
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Tab Selection
            Picker("Analysis Type", selection: $selectedTab) {
                ForEach(AnalysisTab.allCases, id: \.self) { tab in
                    Label(tab.rawValue, systemImage: tab.icon)
                        .tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding()

            Divider()

            // Content
            TabView(selection: $selectedTab) {
                SummaryTabView(
                    recording: recording,
                    summary: viewModel.summary,
                    isGenerating: viewModel.isGeneratingSummary,
                    onGenerate: {
                        viewModel.generateSummary(for: recording.id)
                    }
                )
                .tag(AnalysisTab.summary)

                ActionItemsTabView(
                    recording: recording,
                    actionItems: viewModel.actionItems,
                    isExtracting: viewModel.isExtractingActionItems,
                    onExtract: {
                        viewModel.extractActionItems(for: recording.id)
                    },
                    onToggle: { item in
                        viewModel.toggleActionItemCompletion(item)
                    },
                    onDelete: { item in
                        viewModel.deleteActionItem(item)
                    }
                )
                .tag(AnalysisTab.actionItems)

                KeyPointsTabView(
                    recording: recording,
                    keyPoints: viewModel.keyPoints,
                    isExtracting: viewModel.isExtractingKeyPoints,
                    onExtract: {
                        viewModel.extractKeyPoints(for: recording.id)
                    }
                )
                .tag(AnalysisTab.keyPoints)

                CustomPromptTabView(
                    recording: recording,
                    prompt: $viewModel.customPrompt,
                    response: viewModel.customPromptResponse,
                    isProcessing: viewModel.isProcessingCustomPrompt,
                    onAsk: {
                        viewModel.processCustomPrompt(for: recording.id)
                    }
                )
                .tag(AnalysisTab.custom)
            }
            .tabViewStyle(.automatic)
        }
        .onAppear {
            viewModel.loadExistingData(for: recording.id)
        }
        .alert("Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            if let error = viewModel.errorMessage {
                Text(error)
            }
        }
    }
}

// MARK: - Summary Tab

struct SummaryTabView: View {
    let recording: Recording
    let summary: Summary?
    let isGenerating: Bool
    let onGenerate: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            if isGenerating {
                LoadingView(message: "Generating summary...")
            } else if let summary = summary {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        // Metadata
                        HStack(spacing: 20) {
                            Label(summary.createdAt.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar")
                            Label(summary.model, systemImage: "cpu")
                            Label("$\(summary.apiCost.formatted(.number.precision(.fractionLength(2))))", systemImage: "dollarsign.circle")
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        Divider()

                        // Summary content
                        Text(summary.content)
                            .textSelection(.enabled)
                    }
                    .padding()
                }
            } else {
                EmptyStateView(
                    icon: "doc.text",
                    title: "No Summary Yet",
                    message: "Generate an AI-powered summary of this meeting using GPT-4.",
                    buttonTitle: "Generate Summary",
                    action: onGenerate
                )
            }
        }
    }
}

// MARK: - Action Items Tab

struct ActionItemsTabView: View {
    let recording: Recording
    let actionItems: [ActionItem]
    let isExtracting: Bool
    let onExtract: () -> Void
    let onToggle: (ActionItem) -> Void
    let onDelete: (ActionItem) -> Void

    var body: some View {
        VStack(spacing: 0) {
            if isExtracting {
                LoadingView(message: "Extracting action items...")
            } else if !actionItems.isEmpty {
                List {
                    ForEach(actionItems) { item in
                        ActionItemRow(
                            item: item,
                            onToggle: { onToggle(item) }
                        )
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                onDelete(item)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            } else {
                EmptyStateView(
                    icon: "checklist",
                    title: "No Action Items Yet",
                    message: "Extract action items from this meeting automatically.",
                    buttonTitle: "Extract Action Items",
                    action: onExtract
                )
            }
        }
    }
}

struct ActionItemRow: View {
    let item: ActionItem
    let onToggle: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(item.isCompleted ? .green : .secondary)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 6) {
                Text(item.title)
                    .font(.body)
                    .strikethrough(item.isCompleted)

                if let description = item.description {
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 12) {
                    if let assignee = item.assignee {
                        Label(assignee, systemImage: "person")
                            .font(.caption)
                    }

                    if let dueDate = item.dueDate {
                        Label(
                            dueDate.formatted(date: .abbreviated, time: .omitted),
                            systemImage: "calendar"
                        )
                        .font(.caption)
                        .foregroundStyle(item.isOverdue ? .red : .secondary)
                    }

                    PriorityBadge(priority: item.priority)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct PriorityBadge: View {
    let priority: ActionItem.Priority

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: priority.icon)
            Text(priority.rawValue)
        }
        .font(.caption)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(Color(priority.color).opacity(0.2))
        .foregroundStyle(Color(priority.color))
        .cornerRadius(4)
    }
}

// MARK: - Key Points Tab

struct KeyPointsTabView: View {
    let recording: Recording
    let keyPoints: String
    let isExtracting: Bool
    let onExtract: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            if isExtracting {
                LoadingView(message: "Extracting key points...")
            } else if !keyPoints.isEmpty {
                ScrollView {
                    Text(keyPoints)
                        .textSelection(.enabled)
                        .padding()
                }
            } else {
                EmptyStateView(
                    icon: "star",
                    title: "No Key Points Yet",
                    message: "Extract the most important points and highlights from this meeting.",
                    buttonTitle: "Extract Key Points",
                    action: onExtract
                )
            }
        }
    }
}

// MARK: - Custom Prompt Tab

struct CustomPromptTabView: View {
    let recording: Recording
    @Binding var prompt: String
    let response: String
    let isProcessing: Bool
    let onAsk: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            // Prompt input
            VStack(alignment: .leading, spacing: 8) {
                Text("Ask a question about this meeting:")
                    .font(.headline)

                TextField("e.g., What were the main concerns raised?", text: $prompt, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .lineLimit(3...5)
                    .disabled(isProcessing)

                Button {
                    onAsk()
                } label: {
                    if isProcessing {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Label("Ask", systemImage: "paperplane.fill")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(prompt.isEmpty || isProcessing)
            }
            .padding()
            .background(Color(nsColor: .controlBackgroundColor))
            .cornerRadius(8)

            // Response
            if !response.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Response:")
                            .font(.headline)

                        Text(response)
                            .textSelection(.enabled)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                }
                .background(Color(nsColor: .textBackgroundColor))
                .cornerRadius(8)
            }

            Spacer()
        }
        .padding()
    }
}

// MARK: - Utility Views

struct LoadingView: View {
    let message: String

    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.large)

            Text(message)
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    let buttonTitle: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundStyle(.secondary)

            Text(title)
                .font(.title2)
                .fontWeight(.semibold)

            Text(message)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 400)

            Button {
                action()
            } label: {
                Text(buttonTitle)
                    .font(.headline)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}
