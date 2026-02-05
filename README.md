# NumFlow iOS (Native)

SwiftUI native iPhone app version of NumFlow.

## Requirements
- Xcode installed

## Generate the Xcode project
This repo uses **xcodegen**.

```bash
brew install xcodegen
cd NumFlow-iOS
xcodegen generate
```

## Build + run in Simulator

```bash
cd NumFlow-iOS
xcodebuild -scheme NumFlow -destination 'platform=iOS Simulator,name=iPhone 17' -configuration Debug build
```

Or open in Xcode and hit Run:

```bash
open NumFlow.xcodeproj
```

Then select an iPhone simulator and press **▶ Run**.

## Notes
- Implements v3 gameplay: 100 generated levels, 5:00 countdown, hint costs 1 minute.
- Drag/drop is not implemented yet on iOS (tap-to-select digit, then tap-to-place).
