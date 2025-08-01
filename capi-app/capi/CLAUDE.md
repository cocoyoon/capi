# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is an iOS SwiftUI project called "capi" - a portfolio tracking app for asset growth. The app follows MVVM architecture and is designed to integrate with a backend API for real-time portfolio management.

## Build and Development Commands

### Build
- Open `capi.xcodeproj` in Xcode
- Build with: Cmd+B (or Product → Build)
- Run with: Cmd+R (or Product → Run)

### Testing
- Run all tests: Cmd+U (or Product → Test)  
- The project uses Swift Testing framework (not XCTest)
- Unit tests are in `capiTests/capiTests.swift`
- UI tests are in `capiUITests/`

### Supported Platforms
- iOS 18.5+
- macOS 15.5+
- visionOS 2.5+
- Multi-platform support (iPhone, iPad, Mac, Vision Pro)

## Architecture

### Project Structure
- `capi/` - Main app source code
  - `capiApp.swift` - App entry point
  - `ContentView.swift` - Main view (currently placeholder)
  - `Assets.xcassets/` - App icons and assets
  - `capi.entitlements` - App capabilities
- `capiTests/` - Unit tests using Swift Testing
- `capiUITests/` - UI automation tests

### Technical Stack
- **UI Framework**: SwiftUI with MVVM architecture
- **State Management**: @StateObject, @ObservedObject, @EnvironmentObject
- **Networking**: URLSession with async/await through APIService singleton
- **Authentication**: JWT tokens stored in Keychain
- **Data**: Codable for JSON serialization
- **Charts**: Swift Charts for portfolio visualization
- **Payments**: StoreKit 2 for in-app purchases

### Key Features (Planned)
- Portfolio tracking with real-time pricing
- Asset management (add/edit/delete)
- PRO features (DCA simulation, asset recommendations)
- Multi-platform native iOS/macOS/visionOS app

## Development Notes

- Bundle identifier: `growthai.capi`
- Development team: GJZU5NTF98
- Swift version: 5.0
- The project is currently in initial setup phase with placeholder content
- README.md contains detailed Korean specifications for the full app implementation