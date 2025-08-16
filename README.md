# GrandparentAI

An elderly-friendly, offline-first iOS app that helps grandparents with tech support, work order submissions, and secure password management.

## Features

- **Request Help**: Submit work orders with title, details, and optional photos
- **Tech Helper**: Get step-by-step technical guidance using on-device AI when available
- **Password Vault**: Securely store and manage passwords with biometric authentication
- **Past Requests**: View and manage submitted work orders
- **Voice & OCR**: Type or speak inputs, scan text with camera, read answers aloud

## Architecture

- **Language**: Swift
- **UI**: SwiftUI
- **Min iOS**: 16.0
- **AI**: Apple on-device Foundation Models with fallback to rule-based responses
- **Security**: Keychain + CryptoKit (AES-GCM) + Secure Enclave + Biometric authentication
- **Storage**: Local JSON files and JPEG photos in app container

## Setup Instructions

### 1. Create Xcode Project

1. Open Xcode
2. Choose "Create a new Xcode project"
3. Select "iOS" > "App"
4. Configure project:
   - **Product Name**: `GrandparentAI`
   - **Team**: (Your team)
   - **Organization Identifier**: `com.futureclarity`
   - **Bundle Identifier**: `com.futureclarity.grandparentai`
   - **Language**: Swift
   - **Interface**: SwiftUI
   - **Use Core Data**: Unchecked
   - **Include Tests**: Checked
5. Choose save location: This directory (`GRANDPARENT APP OFficial`)
6. Click "Create"

### 2. Add Source Files to Project

1. In Xcode, right-click on the project navigator
2. Choose "Add Files to 'GrandparentAI'"
3. Select all the source files and folders:
   - `App/` folder
   - `Models/` folder  
   - `Services/` folder
   - `Views/` folder
   - `Tests/` folder
   - `Configurations/` folder
4. **Important**: Ensure "Add to target" is checked for `GrandparentAI` target
5. Click "Add"

### 3. Configure Build Settings

1. Select the project in navigator
2. Select `GrandparentAI` target
3. Go to "Build Settings" tab
4. Set "iOS Deployment Target" to `16.0`

### 4. Create Development Target (Optional)

1. Right-click `GrandparentAI` target > "Duplicate"
2. Rename to `GrandparentAIDev`
3. Update bundle identifier to `com.futureclarity.grandparentai.dev`
4. Apply xcconfig files:
   - Debug: `Configurations/GrandparentAIDev-Debug.xcconfig`
   - Release: `Configurations/GrandparentAIDev-Release.xcconfig`

### 5. Configure Capabilities

The app requires these capabilities (add in Xcode):
- **Speech Recognition**: For voice input
- **Camera**: For photo capture and OCR
- **Keychain Sharing**: For secure password storage

### 6. Add Privacy Descriptions

Add these to Info.plist:
```xml
<key>NSCameraUsageDescription</key>
<string>Take photos for work orders and scan text for tech help</string>
<key>NSMicrophoneUsageDescription</key>
<string>Voice input for work orders and tech questions</string>
<key>NSSpeechRecognitionUsageDescription</key>
<string>Convert your speech to text for easier input</string>
<key>NSFaceIDUsageDescription</key>
<string>Secure access to your password vault</string>
```

### 7. Run the App

1. Select simulator or connected device
2. Press Cmd+R to build and run
3. Grant permissions when prompted

## Technical Details

### On-Device AI
- Uses Apple's Foundation Models when available (iOS 18.1+ on compatible devices)
- Gracefully falls back to rule-based responses on older devices
- Banner indicates whether using on-device AI or fallback

### Security
- Passwords encrypted with AES-GCM using device-unique keys
- Keys stored in Secure Enclave requiring biometric authentication
- Auto-lock after 60 seconds of inactivity
- No cloud sync - all data stays on device

### Accessibility
- Dynamic Type support for all text
- VoiceOver labels and hints
- High contrast colors
- Minimum 48pt touch targets
- Voice input and text-to-speech throughout

### App Intents
The app exposes these Siri Shortcuts:
- "Ask Tech Helper" - Voice-activated tech support
- "Create Work Order" - Quick work order creation

## Git Setup

To push this project to GitHub:

```bash
git init
git add .
git commit -m "Initial GrandparentAI project setup"
git branch -M main
git remote add origin https://github.com/yourusername/grandparent-ai.git
git push -u origin main
```

## Development Notes

- All ObservableObject stores use `@MainActor`
- No third-party dependencies
- Graceful permission handling throughout
- Unit tests included for core functionality
- Follow Swift coding standards with dependency injection

## File Structure

```
App/
├── GrandparentAIApp.swift          # Main app entry point
├── Availability.swift              # Feature availability checks
└── Intents/
    ├── AskTechHelperIntent.swift    # Siri shortcut for tech help
    └── CreateWorkOrderIntent.swift  # Siri shortcut for work orders

Models/
├── WorkOrder.swift                 # Work order data model
└── VaultItem.swift                # Password vault item model

Services/
├── WorkOrderStore.swift           # Work order persistence
├── PhotoStore.swift               # Photo storage management
├── EmailSender.swift              # Email composition
├── TechHelperService.swift        # AI-powered tech support
├── VaultManager.swift             # Secure password management
├── SpeechService.swift            # Speech-to-text
├── TTSService.swift               # Text-to-speech
└── OCRService.swift               # Optical character recognition

Views/
├── ContentView.swift              # Main navigation hub
├── RequestHelpView.swift          # Work order creation
├── OrdersListView.swift           # Work order history
├── OrderDetailView.swift          # Work order details
├── TechHelperView.swift           # AI tech support interface
├── SettingsView.swift             # App settings
├── Vault/
│   ├── VaultListView.swift        # Password list
│   ├── VaultDetailView.swift      # Password details
│   └── VaultEditView.swift        # Password editing
└── Components/
    ├── LargeButton.swift           # Accessibility-focused buttons
    ├── ConfirmDialog.swift         # Confirmation dialogs
    ├── MailView.swift              # Email composition wrapper
    ├── BannerView.swift            # Status banners
    └── SpeechControls.swift        # Voice input controls

Tests/
├── WorkOrderStoreTests.swift      # Work order storage tests
└── VaultManagerTests.swift        # Vault security tests

Configurations/
├── GrandparentAI-Debug.xcconfig   # Production debug config
├── GrandparentAI-Release.xcconfig # Production release config
├── GrandparentAIDev-Debug.xcconfig # Development debug config
└── GrandparentAIDev-Release.xcconfig # Development release config
```
