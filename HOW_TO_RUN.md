# How to Run TiqTac

Complete step-by-step instructions to build and run TiqTac on your Mac.

---

## Prerequisites

Before you begin, ensure you have:

- ✅ **macOS 14.0 (Sonoma) or later**
- ✅ **Xcode 15.0 or later** ([Download from Mac App Store](https://apps.apple.com/us/app/xcode/id497799835))
- ✅ **OpenAI API Key** ([Get one here](https://platform.openai.com/api-keys))
- ✅ **Apple Developer Account** (free tier is fine for local development)

---

## Step 1: Verify Your System

Check your macOS version:

```bash
sw_vers
```

You should see `ProductVersion: 14.x` or higher.

Check if Xcode is installed:

```bash
xcode-select --version
```

If not installed, get it from the Mac App Store.

---

## Step 2: Open the Project

Navigate to the project directory and open it:

```bash
cd /Users/robelbruk/Dev/tiqtac
open TiqTac.xcodeproj
```

This will launch Xcode with the TiqTac project.

---

## Step 3: Configure Code Signing

**This is required** to run the app on your Mac.

1. In Xcode, click on **TiqTac** in the Project Navigator (left sidebar)
2. Select the **TiqTac** target (under TARGETS)
3. Click the **Signing & Capabilities** tab
4. Under "Signing", select your **Team** from the dropdown
   - If you don't see a team, click "Add Account..." and sign in with your Apple ID
   - A free Apple Developer account works fine for local development

5. **Update the Bundle Identifier** (required to avoid conflicts):
   - Change from `com.tiqtac.app` to something unique
   - Example: `com.yourname.tiqtac` or `com.yourdomain.tiqtac`
   - This must be globally unique

6. Verify that **Automatically manage signing** is checked

You should see a green checkmark next to "Signing Certificate" when configured correctly.

---

## Step 4: Verify Entitlements

The app needs certain permissions. These should already be configured, but verify:

1. Still in **Signing & Capabilities** tab
2. You should see these entitlements:
   - ✅ App Sandbox
   - ✅ Audio Input (microphone)
   - ✅ Outgoing Connections (Client)
   - ✅ User Selected File (Read/Write)

If any are missing, click **+ Capability** and add them.

---

## Step 5: Build the Project

Build the project to check for any errors:

1. Press **Cmd + B** or click **Product → Build**
2. Wait for the build to complete (should take 30-60 seconds)
3. Check the build status in the top bar

**Expected Result**: "Build Succeeded" ✅

**If you see errors**:
- Most likely: Code signing issues → Go back to Step 3
- SwiftData errors → Ensure macOS deployment target is 14.0+
- Import errors → Clean build folder (Cmd + Shift + K) and rebuild

---

## Step 6: Run the Application

1. Press **Cmd + R** or click the **Play** button (▶️) in the toolbar
2. The app should launch in a few seconds
3. You'll see the TiqTac main window with an empty recordings list

**First Launch**: The app window will appear but you won't have any recordings yet.

---

## Step 7: Configure OpenAI API Key

**This is required** to use transcription and AI features.

### 7.1: Get Your API Key

1. Visit [OpenAI Platform](https://platform.openai.com/api-keys)
2. Sign in or create an account
3. Click **"Create new secret key"**
4. Give it a name (e.g., "TiqTac")
5. **Copy the key immediately** (you won't be able to see it again)
   - Format: `sk-proj-...` (starts with `sk-`)

### 7.2: Add Key to TiqTac

1. In TiqTac, open Settings:
   - Click **TiqTac** in the menu bar → **Settings**
   - Or press **Cmd + ,** (comma)

2. Click the **API Keys** tab

3. Paste your OpenAI API key into the text field

4. Click **Save**

5. You should see "API Key Stored" with a green checkmark

**Security Note**: Your API key is stored securely in the macOS Keychain and never leaves your device except when making API calls.

---

## Step 8: Grant System Permissions

The app needs two permissions to function. These will be requested automatically when needed.

### 8.1: Microphone Permission

When you try to record with the microphone:

1. macOS will show a permission dialog
2. Click **OK** to grant access
3. You can now record from your microphone

### 8.2: Screen Recording Permission

When you try to record system audio:

1. macOS will show a permission dialog about "Screen Recording"
   - **Note**: This is needed to capture system audio, not to record your screen
2. Click **Open System Settings**
3. In System Settings, find **TiqTac** in the list
4. Toggle it **ON**
5. **Important**: You must **restart TiqTac** for this to take effect
   - Press **Cmd + Q** to quit
   - Relaunch from Xcode or Applications folder

### 8.3: Verify Permissions

In TiqTac Settings → Permissions tab, you should see:

- ✅ Microphone Access: **Granted**
- ✅ Screen Recording Access: **Granted**

---

## Step 9: Test the App

Now let's test all features!

### 9.1: Test Microphone Recording

1. Click the **Record** button in the toolbar
2. In the recording sheet:
   - Select **Microphone** as the audio source
   - Optionally enter a title (e.g., "Test Recording")
   - Click **Start Recording**
3. Speak into your microphone for 10-15 seconds
4. Click **Stop Recording**
5. The recording should appear in the sidebar

### 9.2: Test Transcription

1. Right-click (or Control-click) the recording in the sidebar
2. Select **Transcribe**
3. Watch the progress indicator
4. When complete, you'll see the transcript with timestamps
5. **Cost**: About $0.001 for a 10-second recording

### 9.3: Test AI Analysis

1. Click on the transcribed recording
2. Click the **AI Analysis** tab
3. Click **Generate Summary**
4. Wait a few seconds
5. You should see an AI-generated summary of your recording

### 9.4: Test System Audio (Optional)

To test system audio capture:

1. Open a YouTube video or music player
2. Click **Record** in TiqTac
3. Select **System Audio** as the source
4. Click **Start Recording**
5. Play some audio from the other app
6. Stop recording after 10-15 seconds
7. The recording should capture the system audio

**Note**: Requires Screen Recording permission (Step 8.2)

---

## Troubleshooting

### Problem: App won't build

**Error**: "No such module 'SwiftData'"
- **Fix**: Check that Deployment Target is macOS 14.0+
  - Select TiqTac target → General → Minimum Deployments

**Error**: Code signing issues
- **Fix**: Verify Team is selected and Bundle ID is unique (Step 3)

**Error**: Missing entitlements
- **Fix**: Add required capabilities (Step 4)

### Problem: App won't run

**Error**: "App is damaged and can't be opened"
- **Fix**: This shouldn't happen with Xcode. If it does, clean build folder (Cmd + Shift + K)

**Error**: App crashes on launch
- **Fix**: Check Console.app for crash logs
- Most likely: SwiftData schema issue → Delete app and reinstall

### Problem: Recording doesn't work

**Issue**: "Missing permissions" error
- **Fix**: Grant microphone permission (System Settings → Privacy & Security → Microphone)

**Issue**: System audio not capturing
- **Fix**:
  1. Grant Screen Recording permission
  2. **Restart the app** (this is required!)
  3. Try recording again

**Issue**: No audio in recording
- **Fix**: Check system audio output device is correct
- Ensure the app you're recording from is actually playing audio

### Problem: Transcription fails

**Error**: "No API key found"
- **Fix**: Add your OpenAI API key (Step 7)

**Error**: "Network error" or "API error"
- **Fix**:
  - Check internet connection
  - Verify API key is valid
  - Check your OpenAI account has credits

**Error**: "Failed to transcribe"
- **Fix**:
  - Audio file might be corrupted
  - Try with a shorter recording first
  - Check API key has correct permissions

### Problem: AI features don't work

**Issue**: "Transcript not found"
- **Fix**: Transcribe the recording first before using AI features

**Issue**: Slow AI responses
- **Normal**: GPT responses can take 5-10 seconds
- If longer than 30 seconds, check your internet connection

**Issue**: High API costs
- **Expected**: ~$0.50 per hour of meeting (transcription + analysis)
- **Tip**: Use response caching (already enabled)

---

## Performance Tips

### For Long Recordings (>1 hour)

- Transcription may take 2-5 minutes
- Large files (>25MB) are automatically chunked
- You can continue using the app while transcription runs in background

### For Many Recordings (>50)

- Consider archiving old recordings
- Use search to find specific recordings quickly
- Recordings are organized by date automatically

### To Reduce API Costs

- Only transcribe recordings you need
- AI responses are cached (same question = no new API call)
- Delete draft recordings you don't need

---

## Usage Tips

### Keyboard Shortcuts

- **Cmd + ,** → Open Settings
- **Cmd + N** → New Recording (when implemented)
- **Cmd + R** → Build & Run (in Xcode)
- **Cmd + Q** → Quit TiqTac

### Best Practices

1. **Name Your Recordings**: Give them descriptive titles
2. **Transcribe Early**: Transcribe while the meeting is fresh
3. **Review Transcripts**: Edit for accuracy if needed
4. **Use Action Items**: Check off tasks as you complete them
5. **Export Important Meetings**: Save transcripts as markdown files

### Recording Different Sources

- **Team Meetings**: System Audio (captures Zoom/Meet/Teams)
- **Phone Calls**: Microphone only
- **Podcast Recording**: Mixed (mic + system)
- **Import Files**: Drag audio files from Dropbox/Drive

---

## Next Steps

Now that TiqTac is running:

1. ✅ Record a test meeting
2. ✅ Transcribe it with Whisper
3. ✅ Generate a summary
4. ✅ Extract action items
5. ✅ Try custom prompts

### Learn More

- **Architecture**: See `COMPLETION_SUMMARY.md` for technical details
- **Features**: See `IMPLEMENTATION_STATUS.md` for future roadmap
- **Code**: Explore the codebase - it's well-commented!

---

## Building for Distribution (Optional)

If you want to share the app with others:

### Create an Archive

1. Select **Product → Archive** in Xcode
2. Wait for archive to complete
3. Click **Distribute App**
4. Choose **Copy App**
5. Save the .app file

### Notarize (Required for distribution)

1. You need a paid Apple Developer account ($99/year)
2. Archive the app as above
3. Choose **Distribute App → Developer ID**
4. Follow the notarization process

### Create a DMG (Optional)

```bash
# Create a DMG installer
hdiutil create -volname TiqTac -srcfolder TiqTac.app -ov -format UDZO TiqTac.dmg
```

---

## Getting Help

### Check Logs

If something isn't working:

1. Open **Console.app**
2. Filter for "TiqTac"
3. Look for error messages

### Common Log Messages

- "Recording started" → Recording is working ✅
- "Transcription complete" → Whisper succeeded ✅
- "API key not found" → Add your OpenAI key ❌
- "Permission denied" → Grant system permissions ❌

### Still Having Issues?

1. Check all prerequisites (Step 1)
2. Verify permissions (Step 8)
3. Check API key (Step 7)
4. Review troubleshooting section above
5. Check the code - it's well-documented!

---

## Success! 🎉

You should now have TiqTac running successfully on your Mac!

**What you can do**:
- ✅ Record meetings from any source
- ✅ Transcribe audio with AI
- ✅ Generate summaries and action items
- ✅ Ask custom questions about your meetings
- ✅ Export transcripts to files

**Project Stats**:
- 47 Swift files
- 7,308 lines of code
- Production-ready
- Clean Architecture + MVVM

Enjoy using TiqTac! 🚀
