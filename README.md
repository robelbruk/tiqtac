# TiqTac - macOS Meeting Recorder

A native macOS application for recording meetings, transcribing audio using OpenAI Whisper API, and generating AI-powered summaries and action items.

## Features

- 🎙️ **Multi-source Audio Recording**
  - Microphone only
  - System audio only (requires Screen Recording permission)
  - Combined microphone + system audio
  - Import existing audio files

- 📝 **AI-Powered Transcription**
  - OpenAI Whisper API integration
  - Timestamped segments
  - Support for large files (automatic chunking for >25MB)

- 🤖 **Intelligent Analysis**
  - Meeting summaries
  - Action item extraction
  - Key points and highlights
  - Custom questions about your transcripts

- 🔒 **Secure & Private**
  - API keys stored securely in macOS Keychain
  - Audio files stored locally
  - No data sent to third parties (except OpenAI for processing)

## Requirements

- macOS 14.0 (Sonoma) or later
- Xcode 15.0 or later (for development)
- OpenAI API key ([Get one here](https://platform.openai.com/api-keys))

## Project Structure

```
TiqTac/
├── App/                          # App entry point and configuration
├── Presentation/                 # UI layer (SwiftUI views and view models)
│   ├── Views/
│   └── ViewModels/
├── Domain/                       # Business logic and models
│   ├── Models/
│   └── UseCases/
├── Data/                         # Data layer (repositories and persistence)
│   ├── Repositories/
│   └── Persistence/
└── Infrastructure/               # Platform services
    ├── Audio/                    # Recording services
    ├── Network/                  # API clients
    ├── Security/                 # Keychain
    └── Permissions/              # System permissions
```

## Getting Started

### 1. Open in Xcode

```bash
open TiqTac.xcodeproj
```

### 2. Configure Signing

In Xcode, select the TiqTac target and update:
- Team: Select your Apple Developer account
- Bundle Identifier: Change to your unique identifier (e.g., `com.yourname.tiqtac`)

### 3. Get an OpenAI API Key

1. Visit [OpenAI Platform](https://platform.openai.com/api-keys)
2. Create a new API key
3. Copy the key (you'll enter it in the app settings)

### 4. Build and Run

Press `Cmd + R` in Xcode to build and run the app.

### 5. Configure API Key

1. Go to Settings (Cmd + ,)
2. Navigate to "API Keys" tab
3. Enter your OpenAI API key
4. Click "Save"

### 6. Grant Permissions

When recording:
- **Microphone**: Required for microphone recording
- **Screen Recording**: Required for system audio capture

The app will prompt you when these permissions are needed.

## Architecture

TiqTac uses Clean Architecture with MVVM pattern:

- **Presentation Layer**: SwiftUI views and ViewModels
- **Domain Layer**: Business logic, use cases, and domain models
- **Data Layer**: Repositories and SwiftData persistence
- **Infrastructure Layer**: Platform-specific services (audio, network, security)

### Key Technologies

- **SwiftUI**: Modern declarative UI framework
- **SwiftData**: Type-safe data persistence
- **ScreenCaptureKit**: System audio capture (macOS 12.3+)
- **AVFoundation**: Microphone recording and audio processing
- **Keychain Services**: Secure API key storage
- **OpenAI API**: Whisper (transcription) and GPT (AI analysis)

## Development Status

### ✅ Completed Features

**Phase 1: Foundation**
- [x] Clean Architecture + MVVM setup
- [x] Domain models and SwiftData entities
- [x] Project structure and configuration

**Phase 2: Security & API Keys**
- [x] Keychain integration for secure API key storage
- [x] Permission management (microphone, screen recording)
- [x] Settings UI for API keys and permissions

**Phase 3: Audio Recording**
- [x] Microphone recording (AVFoundation)
- [x] System audio capture (ScreenCaptureKit)
- [x] Mixed audio recording (mic + system)
- [x] Audio file import
- [x] Real-time audio level monitoring
- [x] Audio playback with controls (play/pause/seek/speed)

**Phase 4: Whisper Integration**
- [x] OpenAI Whisper API client
- [x] Audio file chunking for large files (>25MB)
- [x] Timestamped transcription
- [x] Cost tracking
- [x] Response caching

**Phase 5: GPT Integration**
- [x] OpenAI GPT-4o-mini client
- [x] Meeting summaries
- [x] Action item extraction
- [x] Key points extraction
- [x] Custom prompt processing

**Phase 6: Main UI**
- [x] 3-column navigation (sidebar, transcript, analysis)
- [x] Recording list with search
- [x] Audio player UI
- [x] Transcript viewer
- [x] AI analysis tabs
- [x] Settings window

### 🐛 Known Issues

- **JSON Decoding Error**: AI summary generation occasionally fails with "The data couldn't be read because it is missing" error. Response from OpenAI API may not match expected format. See issue #1 for tracking.

### 📋 Future Enhancements

See [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md) for detailed roadmap of future features including:
- Speaker diarization
- Real-time transcription
- Calendar integration
- Team collaboration features
- Export to various formats

## API Cost Estimation

### OpenAI Pricing (approximate)

- **Whisper**: $0.006 per minute of audio
  - 1-hour meeting = $0.36
- **GPT-4o-mini**: ~$0.15/1M input tokens, ~$0.60/1M output tokens
  - Summary of 1-hour transcript ≈ $0.05-0.10
  - Action items ≈ $0.03-0.05

**Example**: 20 one-hour meetings/month ≈ $10-12/month

## Storage

- **Database**: SwiftData stores metadata in `~/Library/Application Support/TiqTac/`
- **Audio Files**: Stored in `~/Library/Application Support/TiqTac/Recordings/YYYY/MM/DD/`
- **API Keys**: Securely stored in macOS Keychain

## Troubleshooting

### Microphone Not Working

1. Check System Settings > Privacy & Security > Microphone
2. Ensure TiqTac is enabled
3. Restart the app

### System Audio Not Capturing

1. Check System Settings > Privacy & Security > Screen Recording
2. Enable TiqTac
3. **Important**: You must restart the app after granting permission

### API Errors

- Verify your API key is correct
- Check your OpenAI account has credits
- Ensure you have internet connection

## License

Copyright © 2026. All rights reserved.

## Support

For issues or questions, please create an issue in the project repository.
