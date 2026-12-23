# Egy Excursions · 1.6.15 (54)

The Flutter app uses com.egyexcursions.app and targets iOS 15+ on iPhone and iPad. Its API client talks to https://egyexcursions.com/wp-json/egy-app/v1 over HTTPS. The files under wordpress contain the custom trip builder supplied with this project, not the complete production site or database.

## macOS build

1. Use Flutter stable 3.47.2 and Xcode 26 or newer with its iOS SDK. Install CocoaPods and check flutter doctor -v.
2. From this folder run bash tool/check_ios.sh. The same unsigned build is configured in the Codemagic ios-test workflow. Do not recreate ios or overwrite the branding. The Podfile limits file_picker to documents and the separate image picker handles photos.
3. Open ios/Runner.xcworkspace in Xcode. Select the Runner target, choose your Developer Team under Signing & Capabilities and verify the identifier against the registered app. Check Keychain access and automatic signing. Verify that version 1.6.15 and build 54 are unused for the intended store record. Increase the build number if needed.
4. With a signed device build, test Face ID acceptance, denial, password fallback, logout, account switching, gallery and Files selection, identity document handling, cash booking receipts. Verify privacy and deletion with a disposable account for every role.
5. Use Product > Archive and Validate App in Organizer. Alternatively run flutter build ipa --release after signing is configured. No upload or publication is automated.

## App Store Connect

Use English (US), Travel and the en-US text files under ios/fastlane/metadata. These are drafts to review before submission. Use release notes only for an update. Provide the verified legal owner, support and review contact details, active demo credentials for each restricted role, age rating, availability, pricing, content rights, export compliance and privacy responses. Do not put passwords into source control. Confirm the public URLs and add the real review account in App Store Connect.

Capture actual screens on clean 6.9-inch iPhone and 13-inch iPad simulators with bash tool/ios_screenshots.sh PHONE_UDID IPAD_UDID. List UDIDs using xcrun simctl list devices available. Inspect the images under build/store-screenshots before upload. Use fully loaded screens without personal details, debug indicators or error messages.

## Review items requiring the service operator

- The app manifest describes account contact and pickup details, purchases, user identifiers, photos, reviews, support and partner documents for app functionality. No advertising tracker was identified in the Flutter source. Confirm all server logs, processors, search retention, analytics and payment flows against the archive privacy report and App Privacy questions. Keychain stores the session. Optional biometric unlock uses OS authentication.
- The public policy needs explicit coverage of guide and vehicle documents, verification, sensitive information, storage, retention, deletion and optional biometric login. Confirm any additional data categories before publishing. The app displays an upload notice.
- Account deletion is a request to the existing authenticated account/delete-request API. Verify actual permanent removal, partner roles, legally required retention, user confirmation and the processing timeline with the backend operator.
- Review reports open email addressed to info@egyexcursions.com. If no mail client is available, the report can be copied. Blocking currently uses source and display name because the API does not expose a reliable author identifier. Confirm server moderation before publication, prompt handling of abuse and permanent enforcement against abusive users. Use stable reviewer IDs when available.
- Verify both checkout routes on staging with WooCommerce cod enabled for tours. The app never opens a checkout URL. Confirm the server retains unpaid cash bookings until collection, including after the pending-order timeout.
- Apple references https://developer.apple.com/app-store/review/guidelines/ and https://developer.apple.com/support/upcoming-requirements/

## Source-only archive

Restore packages using flutter pub get --enforce-lockfile. The Gradle wrapper is part of Android build tooling. The SDK, downloaded packages, Pods, caches, generated files, local settings and signing keys are excluded. Android release signing requires a private android/key.properties and the matching keystore. Keep these outside shared archives.

## Direct booking and iOS verification
Each tour goes straight to review. The existing server checkout contract receives a single selection and payment method cod. A successful server response opens an in-app receipt. The WhatsApp button opens a prefilled draft to +20 10 1250 8034. The traveler chooses whether to send it. The draft excludes email, phone, identity documents and credentials.

Public tour endpoints skip authentication. The app uses the default app Keychain group and the same entitlements for Debug, Profile and Release. If secure storage is unavailable, a fresh login lasts only in memory and biometric setup is disabled. Confirm secure storage and biometric persistence on a signed device with your own team. For a simulator with a stale signed build, rebuild Runner from the workspace using the new project settings.
