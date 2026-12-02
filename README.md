# <h1>BIG HEADS-UP: Submission file for AppDev Individual Application. For instructor.</h1>


# Weekly Budget Tracker (Flutter + Android)

A Flutter/Dart Android starter app for weekly allowance tracking. It includes:
- Current-week budget, spending and remaining balance
- Add-money and record-expense forms with category and note
- Local transaction history
- Configurable low-budget notification threshold
- Android home-screen widget with remaining balance and Add/Deduct shortcuts

## Requirements
- Flutter SDK (stable)
- Android Studio / Android SDK
- Android SDK platform tools (`adb`)
- Vysor (optional, for viewing the phone screen on the computer)

## Run in VS Code
1. Extract this folder.
2. Open the `weekly_budget_tracker` folder in VS Code.
3. Run `flutter doctor` and fix any Android toolchain issues.
4. Run `flutter create .` in this folder if you need Flutter to regenerate missing platform scaffolding. Keep the custom Kotlin and XML files.
5. Run `flutter pub get`.
6. Connect your Android phone by USB, enable Developer options > USB debugging, and accept the computer authorization prompt.
7. Check connection with `flutter devices` or `adb devices`.
8. Run `flutter run`.

## Android widget setup
Register the provider in `android/app/src/main/AndroidManifest.xml` inside the `<application>` element:

```xml
<receiver
    android:name=".BudgetWidgetProvider"
    android:exported="true">
    <intent-filter>
        <action android:name="android.appwidget.action.APPWIDGET_UPDATE" />
        <action android:name="com.example.weekly_budget_tracker.WIDGET_ADD" />
        <action android:name="com.example.weekly_budget_tracker.WIDGET_DEDUCT" />
    </intent-filter>
    <meta-data
        android:name="android.appwidget.provider"
        android:resource="@xml/budget_widget_info" />
</receiver>
```

Ensure your Android package/namespace is `com.example.weekly_budget_tracker`, or change the Kotlin package and manifest registration to match your generated app.

The HomeWidget plugin stores widget values in `HomeWidgetPreferences`. If your installed plugin version uses a different preference-file name, align the Kotlin widget provider with the plugin version's documented Android storage name.

## Notifications
On Android 13+, notifications require runtime permission. If notifications do not appear, ensure the app has notification permission enabled in Android settings. Depending on the target SDK and plugin version, you may need to add `POST_NOTIFICATIONS` to the manifest and request it at runtime.

## Notes / next improvements
- This is a starter source project, not a prebuilt APK. Build the APK on your machine with `flutter build apk --debug`.
- The widget Add/Deduct buttons open the app's transaction workflow so changes are confirmed and recorded in history rather than changing the balance silently.
- Current-week totals reset on Monday; the transaction list is retained so earlier transactions remain saved, though this starter UI displays only current-week entries.
- Before using this for important financial records, test weekly rollover, notification permission, and widget refresh behavior on your specific Android version.
