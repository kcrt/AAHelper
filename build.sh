#!/bin/sh

xcodebuild archive -project AAHelper.xcodeproj -scheme AAHelper -destination "generic/platform=iOS" -archivePath "build/AAHelper_iOS" -configuration Release
xcodebuild archive -project AAHelper.xcodeproj -scheme AAHelper -destination "generic/platform=macOS" -archivePath "build/AAHelper_macOS" -configuration Release

xcodebuild -create-xcframework -framework "build/AAHelper_iOS.xcarchive/Products/Library/Frameworks/AAHelper.framework" -framework "build/AAHelper_macOS.xcarchive/Products/Library/Frameworks/AAHelper.framework" -output "build/AAHelper.xcframework"

xcodebuild clean build
