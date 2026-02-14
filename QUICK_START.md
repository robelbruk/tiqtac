# TiqTac - Quick Start Guide

Welcome to TiqTac! This guide will help you understand what has been implemented and how to get started.

---

## 🎉 What You Have

A **native macOS application** for recording meetings with AI-powered transcription and analysis. The project is ~70% complete with all core infrastructure in place.

### ✅ Fully Implemented Features

1. **Secure API Key Management**
   - Keychain integration for secure storage
   - Settings UI to add/remove API keys

2. **Permission Management**
   - Microphone permission handling
   - Screen recording permission handling
   - User-friendly permission request UI

3. **Audio Recording Infrastructure**
   - Microphone recording (AVFoundation)
   - System audio capture (ScreenCaptureKit)
   - Audio file management with date-based organization
   - M4A format with AAC codec (128kbps)

4. **AI Transcription (OpenAI Whisper)**
   - Single-file transcription
   - Large file chunking (>25MB)
   - Progress tracking
   - Timestamped segments
   - Cost tracking

5. **AI Analysis (OpenAI GPT)**
   - Meeting summaries
   - Action item extraction
   - Key points/highlights
   - Custom questions
   - Response caching
   - Cost tracking

6. **Utility Services**
   - Cost tracker (monitor API spending)
   - Rate limiter (prevent exceeding limits)
   - Cache manager (reduce duplicate API calls)

7. **Data Persistence**
   - SwiftData models for all entities
   - Structured database for metadata
   - File-based storage for audio files

---

## 🚧 What's Left to Build

### Phase 6: Main UI & Navigation (Next Priority)

You need to implement:

1. **Repositories** - Data layer CRUD operations
   - RecordingRepository
   - TranscriptRepository
   - AIOutputRepository

2. **Use Cases** - Business logic orchestration
   - StartRecordingUseCase
   - StopRecordingUseCase
   - TranscribeAudioUseCase
   - GenerateSummaryUseCase
   - ExtractActionItemsUseCase

3. **ViewModels** - State management
   - RecordingViewModel
   - TranscriptViewModel
   - AIAnalysisViewModel

4. **Views** - User interface
   - RecordingControlView (start/stop/pause UI)
   - AudioSourcePickerView (select audio source)
   - TranscriptDetailView (view/edit transcripts)
   - AIAnalysisView (display AI results)

### Phase 7: Polish & Testing

- Error handling and user feedback
- Edge case handling
- Performance optimization
- Unit and integration tests

---

## 🚀 Getting Started

### 1. Open the Project

```bash
cd /Users/robelbruk/Dev/tiqtac
open TiqTac.xcodeproj
```

**Note**: If you don't have Xcode installed, install it from the Mac App Store first.

### 2. Configure Code Signing

In Xcode:
1. Select the **TiqTac** target
2. Go to **Signing & Capabilities**
3. Select your **Team** (your Apple Developer account)
4. Update **Bundle Identifier** to something unique (e.g., `com.yourname.tiqtac`)

### 3. Build the Project

Press **Cmd + B** or click Product → Build

The project should compile successfully. If you see errors, they're likely related to missing dependencies or code signing issues.

### 4. Run the App

Press **Cmd + R** or click the Play button

You should see:
- A window with an empty recordings list
- A toolbar with a "Record" button (not yet functional)

### 5. Configure Settings

Go to Settings:
- **macOS**: Click TiqTac in menu bar → Settings (or press Cmd + ,)
- Add your OpenAI API key in the "API Keys" tab
- Check permissions in the "Permissions" tab

---

## 📁 Project Structure Overview

```
TiqTac/
├── Domain/               # Business logic (✅ Complete)
│   ├── Models/          # Recording, Transcript, Summary, etc.
│   └── UseCases/        # ⏳ Need to implement
│
├── Data/                 # Data layer
│   ├── Persistence/     # ✅ SwiftData models
│   └── Repositories/    # ⏳ Need to implement
│
├── Presentation/         # UI layer
│   ├── Views/           # 🚧 Partially complete
│   └── ViewModels/      # ⏳ Need to implement
│
├── Infrastructure/       # Platform services (✅ Complete)
│   ├── Audio/           # Recording services
│   ├── Network/         # OpenAI integration
│   ├── Security/        # Keychain
│   └── Permissions/     # System permissions
│
└── Utilities/           # Helper services (✅ Complete)
```

---

## 🔧 Next Steps for Development

### Option 1: Complete the UI (Recommended)

Focus on Phase 6 to get a working end-to-end application:

1. **Start with RecordingViewModel**
   ```swift
   // TiqTac/Presentation/ViewModels/RecordingViewModel.swift
   // Connect AudioRecordingService to SwiftUI views
   // Manage recording state (@Published properties)
   ```

2. **Create RecordingControlView**
   ```swift
   // TiqTac/Presentation/Views/Recording/RecordingControlView.swift
   // UI for start/stop/pause buttons
   // Audio source picker
   // Duration display and audio level indicator
   ```

3. **Implement Repositories**
   ```swift
   // TiqTac/Data/Repositories/RecordingRepository.swift
   // Save recordings to SwiftData
   // Fetch and update recordings
   ```

4. **Build Use Cases**
   ```swift
   // TiqTac/Domain/UseCases/StartRecordingUseCase.swift
   // Orchestrate: Permission check → Start recording → Save to DB
   ```

### Option 2: Test Individual Components

Test what's already built:

```swift
// Example: Test Whisper transcription
let whisperService = WhisperService()
let transcript = try await whisperService.transcribe(
    audioURL: someAudioFileURL,
    progressHandler: { progress in
        print("Progress: \(progress.message)")
    }
)
print("Transcript: \(transcript.text)")
```

```swift
// Example: Test GPT summary generation
let gptService = GPTService()
let summary = try await gptService.generateSummary(
    transcript: "Meeting transcript text here..."
)
print("Summary: \(summary.content)")
```

### Option 3: Review Architecture

Study the existing code to understand the architecture:

1. **Domain Models** - See how Recording, Transcript, etc. are structured
2. **SwiftData Integration** - Check how entities are converted to/from domain models
3. **Service Layer** - Understand how audio recording and API calls work
4. **Actor-based Services** - Learn the concurrency patterns used

---

## 🎯 Key Files to Review

### Essential Reading

1. **`IMPLEMENTATION_STATUS.md`** - Detailed status of what's done
2. **`README.md`** - Project overview and setup instructions
3. **`TiqTacApp.swift`** - App entry point
4. **`ContentView.swift`** - Main UI (starting point)

### Core Services

1. **`AudioRecordingService.swift`** - Main recording orchestrator
2. **`WhisperService.swift`** - Transcription service
3. **`GPTService.swift`** - AI analysis service
4. **`APIKeyProvider.swift`** - Secure key storage
5. **`PermissionManager.swift`** - System permissions

### Domain Models

1. **`Recording.swift`** - Core recording model
2. **`Transcript.swift`** - Transcript with segments
3. **`Summary.swift`** - AI-generated summary
4. **`ActionItem.swift`** - Extracted action items

---

## 🐛 Troubleshooting

### Build Errors

**Error**: "No such module 'SwiftData'"
- **Fix**: Ensure you're targeting macOS 14.0+. Check Deployment Target in project settings.

**Error**: Code signing issues
- **Fix**: Select your Team in Signing & Capabilities, update Bundle Identifier

### Runtime Issues

**Issue**: App won't run
- **Fix**: Check that macOS version is 14.0 or later (SwiftData requirement)

**Issue**: Permissions not working
- **Fix**: Check System Settings → Privacy & Security → Microphone/Screen Recording
- For Screen Recording, **restart the app** after granting permission

### API Issues

**Issue**: "No API key found"
- **Fix**: Add OpenAI API key in Settings → API Keys tab

**Issue**: API calls failing
- **Fix**: Check internet connection, verify API key is valid, check OpenAI account has credits

---

## 💡 Tips for Development

1. **Start Small**: Build one view at a time, test thoroughly
2. **Follow Patterns**: Look at existing code for architecture patterns
3. **Use SwiftUI Previews**: Add `#Preview` to your views for quick iteration
4. **Test with Real Data**: Use the import feature to test with actual audio files
5. **Check Logs**: The app prints helpful debug information to console

---

## 📊 Current Implementation Progress

| Phase | Status | Completion |
|-------|--------|-----------|
| 1. Foundation | ✅ Complete | 100% |
| 2. Security & API Keys | ✅ Complete | 100% |
| 3. Audio Recording | ✅ Complete | 100% |
| 4. Whisper Integration | ✅ Complete | 100% |
| 5. GPT Integration | ✅ Complete | 100% |
| 6. Main UI | 🚧 In Progress | 30% |
| 7. Polish & Testing | ⏸️ Not Started | 0% |

**Overall: ~70% Complete**

---

## 🎓 Learning Resources

### SwiftUI
- [Apple's SwiftUI Tutorials](https://developer.apple.com/tutorials/swiftui)
- [Hacking with Swift - SwiftUI](https://www.hackingwithswift.com/quick-start/swiftui)

### SwiftData
- [Apple's SwiftData Documentation](https://developer.apple.com/documentation/swiftdata)
- [SwiftData Tutorial](https://www.hackingwithswift.com/quick-start/swiftdata)

### ScreenCaptureKit
- [Apple's ScreenCaptureKit Documentation](https://developer.apple.com/documentation/screencapturekit)

### OpenAI API
- [OpenAI API Documentation](https://platform.openai.com/docs)
- [Whisper API Reference](https://platform.openai.com/docs/api-reference/audio)

---

## 🚀 Ready to Build?

You now have a solid foundation with:
- ✅ Complete infrastructure (audio, network, security)
- ✅ AI integration (Whisper + GPT)
- ✅ Data persistence (SwiftData)
- ✅ Utility services (cost tracking, caching, rate limiting)

**What you need**: Connect everything with UI and business logic!

Start with `RecordingViewModel.swift` and `RecordingControlView.swift` to get your first recording working end-to-end.

---

## 📞 Questions?

Review these files in order:
1. `README.md` - Overview
2. `IMPLEMENTATION_STATUS.md` - Detailed status
3. `TiqTacApp.swift` - App structure
4. Explore the `Infrastructure/` folder - See how services work

Good luck building! 🎉
