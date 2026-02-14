//
//  PromptTemplates.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Templates for different AI analysis tasks
enum PromptTemplate {
    case summary
    case actionItems
    case keyPoints
    case custom(String)

    var systemPrompt: String {
        switch self {
        case .summary:
            return """
            You are an expert meeting summarizer. Your task is to create a concise, well-organized summary of the meeting transcript provided.

            Format your summary as follows:
            1. **Overview**: A brief 2-3 sentence overview of the meeting
            2. **Key Topics Discussed**: Bullet points of main topics
            3. **Decisions Made**: Any decisions or conclusions reached
            4. **Important Points**: Notable mentions, concerns, or insights

            Keep the summary clear, professional, and focused on the most important information.
            """

        case .actionItems:
            return """
            You are an expert at extracting action items from meeting transcripts.

            Analyze the transcript and identify all action items, tasks, and follow-ups mentioned.

            For each action item, provide:
            - **Task**: Clear description of what needs to be done
            - **Assignee**: Person responsible (if mentioned, otherwise "Unassigned")
            - **Due Date**: Deadline (if mentioned, otherwise "No deadline specified")
            - **Priority**: High, Medium, or Low based on context

            Format as a numbered list. If no action items are found, state "No action items identified in this meeting."
            """

        case .keyPoints:
            return """
            You are an expert at identifying key points and highlights from meeting transcripts.

            Extract the most important points, insights, and takeaways from the meeting.

            Organize your response as:
            1. **Main Highlights**: 3-5 most important points
            2. **Key Insights**: Important revelations or realizations
            3. **Notable Quotes**: Any significant statements (if any)

            Focus on information that would be valuable for someone who wasn't present at the meeting.
            """

        case .custom:
            return """
            You are an AI assistant helping to analyze a meeting transcript.

            Provide clear, accurate, and helpful responses based on the transcript content.
            If the question cannot be answered from the transcript, say so clearly.
            """
        }
    }

    func buildUserPrompt(transcript: String, customPrompt: String? = nil) -> String {
        let transcriptSection = """
        Here is the meeting transcript:

        ---
        \(transcript)
        ---
        """

        switch self {
        case .summary:
            return """
            \(transcriptSection)

            Please provide a comprehensive summary of this meeting.
            """

        case .actionItems:
            return """
            \(transcriptSection)

            Please extract all action items from this meeting.
            """

        case .keyPoints:
            return """
            \(transcriptSection)

            Please identify the key points and highlights from this meeting.
            """

        case .custom(let question):
            return """
            \(transcriptSection)

            User question: \(question)

            Please answer based on the transcript above.
            """
        }
    }

    func buildMessages(transcript: String, customPrompt: String? = nil) -> [GPTRequest.Message] {
        return [
            GPTRequest.Message(role: .system, content: systemPrompt),
            GPTRequest.Message(role: .user, content: buildUserPrompt(transcript: transcript, customPrompt: customPrompt))
        ]
    }
}
