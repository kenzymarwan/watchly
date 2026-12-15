# Bonus setup (one time)

## 1. Packages
    flutter pub get

## 2. Android manifest (android/app/src/main/AndroidManifest.xml), inside <manifest>
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.CAMERA"/>
    <uses-permission android:name="android.permission.RECORD_AUDIO"/>
    <uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS"/>
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>

## 3. R8 rules (android/app/proguard-rules.pro)
    -dontwarn com.google.mlkit.vision.text.chinese.**
    -dontwarn com.google.mlkit.vision.text.devanagari.**
    -dontwarn com.google.mlkit.vision.text.japanese.**
    -dontwarn com.google.mlkit.vision.text.korean.**
    -keep class io.agora.** { *; }
    -dontwarn io.agora.**

## 4. Firestore rules (adds the chats collection)
    firebase deploy --only firestore:rules --project fashar-78140

## 5. Cloud Function (needs the Blaze plan)
    cd functions
    npm install
    cd ..
    firebase deploy --only functions --project fashar-78140

## 6. Video calls
Create a free project at console.agora.io, choose "Testing mode: App ID" (no
token), copy the App ID and run with:
    flutter run --release --dart-define=TMDB_API_KEY=... --dart-define=AGORA_APP_ID=...
