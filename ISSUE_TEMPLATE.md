# JSON Decoding Error in AI Summary Generation

## Description

AI summary generation fails with a decoding error when attempting to parse the OpenAI GPT API response.

## Error Message

```
Failed to generate summary: Failed to decode response: The data couldn't be read because it is missing.
```

## Steps to Reproduce

1. Record an audio sample (any length)
2. Transcribe the recording using OpenAI Whisper API (this works correctly)
3. Click on the recording in the sidebar
4. Navigate to the "AI Analysis" tab
5. Click "Generate Summary"
6. Error appears consistently

## Expected Behavior

The GPT-4o-mini API should return a summary of the transcript, which should be successfully decoded and displayed in the UI.

## Actual Behavior

The request to OpenAI API appears to succeed (no network errors), but the response cannot be decoded, resulting in a "data is missing" error.

## Technical Details

### Affected Code

**File:** `TiqTac/Infrastructure/Network/NetworkClient.swift`
- Lines 131-141: Response decoding with error handling

**File:** `TiqTac/Infrastructure/Network/OpenAI/GPTModels.swift`
- Lines 44-86: `GPTResponse` model definition

**File:** `TiqTac/Infrastructure/Network/OpenAI/GPTService.swift`
- Lines 36-75: `generateCompletion()` method

### Recent Changes

1. Added `encoder.keyEncodingStrategy = .convertToSnakeCase` to NetworkClient (line 51)
2. Added `decoder.keyDecodingStrategy = .convertFromSnakeCase` to NetworkClient (line 133)
3. Ensured `GPTRequest` uses proper field naming (removed manual CodingKeys)

### Debug Information

Enhanced error logging has been added to NetworkClient.swift (lines 134-154) which will print:
- Missing JSON keys
- Type mismatches
- The full API response

To view detailed error information:
1. Run the app from Xcode
2. Attempt to generate a summary
3. Check the Xcode console for detailed decoding errors

## Possible Causes

1. **API Response Format Change**: OpenAI may have changed the response format
2. **Optional Fields**: Some fields in `GPTResponse` might be optional but are defined as required
3. **Snake Case Conversion**: The `.convertFromSnakeCase` strategy might not handle all field names correctly
4. **Missing Fields**: OpenAI might not always return all expected fields

## Investigation Needed

1. Capture and inspect the actual JSON response from OpenAI API
2. Compare response structure with `GPTResponse` model
3. Check if any fields should be optional
4. Verify that all CodingKeys are correctly mapped

## Workaround

None currently available. AI summary generation is completely broken.

## Environment

- **macOS Version**: 14.0+ (Sonoma)
- **Xcode Version**: 15.0+
- **OpenAI API**: Whisper API (working), GPT-4o-mini (failing)
- **Model Used**: `gpt-4o-mini`

## Priority

**High** - This affects a core feature of the application.

## Additional Notes

- Transcription using Whisper API works perfectly
- The issue is specifically with GPT API response decoding
- Enhanced debug logging has been added to help diagnose the issue
- The error suggests a structural mismatch between expected and actual response format

## Related Files

- `TiqTac/Infrastructure/Network/NetworkClient.swift`
- `TiqTac/Infrastructure/Network/OpenAI/GPTModels.swift`
- `TiqTac/Infrastructure/Network/OpenAI/GPTService.swift`
- `TiqTac/Domain/UseCases/GenerateSummaryUseCase.swift`
