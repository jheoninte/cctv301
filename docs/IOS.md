# iOS 빌드 (Godot 4.7.2, macOS)

Xcode 프로젝트를 내보내고 Archive → App Store Connect(TestFlight) 업로드까지의 절차. Xcode의 Apple ID 로그인과 키체인 승인은 jun이 직접 한다.

## 1. 한 번만 하는 준비

1. Xcode, Godot 4.7.2(`brew install --cask godot` 또는 공식 아카이브), 내보내기 템플릿 4.7.2 (`~/Library/Application Support/Godot/export_templates/4.7.2.stable/ios.zip`).
2. Xcode → Settings → Accounts에서 개발자 계정 로그인. 팀은 회사 팀을 쓴다 (개발자 사이트 기본 팀이 다를 수 있음).
3. 내보내기 프리셋: `cp tools/export_presets.ios.cfg export_presets.cfg` 후 `application/app_store_team_id`에 팀 ID를 넣는다 (`export_presets.cfg`는 git 제외). Android 프리셋이 이미 있으면 `[preset.N]` 번호를 맞춰 붙인다.
4. 플러그인
   - `ios/plugins/inappstore` (StoreKit, 싱글턴 `InAppStore`)와 `ios/plugins/att` (App Tracking Transparency, 싱글턴 `ATT`)는 빌드된 xcframework가 저장소에 들어 있다. Godot 버전을 바꾸면 `bash tools/build_ios_plugins.sh`로 다시 빌드한다 (scons 필요: `brew install scons`). ATT 소스는 `tools/ios_plugins/att/`. 결과 공유 시트와 스토어 리뷰 요청 플러그인(싱글턴 `Share`: `share_image`, `request_review`, 소스 `tools/ios_plugins/share/`)도 같은 스크립트로 빌드해 `ios/plugins/share`에 넣는다. 아직 빌드 전이면 게임은 공유 대신 이미지만 저장한다.
   - AdMob: [poing-studios godot-admob-plugin](https://github.com/poingstudios/godot-admob-plugin) v5.1.0의 GDScript 부분이 `addons/admob/`에 있다. 네이티브 바이너리(`addons/admob/ios/bin/`, `android/bin/`)는 git 제외이며, `godot --headless --path . --import`를 처음 실행하면 플러그인이 같은 버전의 릴리스에서 자동으로 받는다. 수동으로 받을 때는 릴리스의 `ios-template-v4.7.2.zip`을 `addons/admob/ios/bin/`에 푼다.
   - Android 내보내기에는 AdMob을 넣지 않는다 (`admob/general/android/enabled=false`).

## 2. 광고·추적 설정 (코드에 반영됨)

- AdMob 앱 ID는 `project.godot`의 `admob/general/ios/app_id` → 내보낼 때 Info.plist `GADApplicationIdentifier`, `SKAdNetworkItems`가 자동으로 들어간다.
- 리워드 광고 단위: 디버그 빌드는 Google 테스트 단위, 릴리스 빌드는 실제 단위 (`scripts/autoload/ads.gd`). **TestFlight는 릴리스 빌드라 실제 광고가 나온다.** 테스트 중 광고를 많이 누르지 않는다.
- 첫 화면 전에: UMP 동의(필요한 지역만)에 답할 때까지 프롤로그·타이틀을 띄우지 않는다(`Ads.consent_finished`). 그다음 광고 SDK 초기화 → 리워드·전면 광고 미리 로드.
- ATT 동의 창(`NSUserTrackingUsageDescription`, `ios/plugins/att/att.gdip`)은 실행 시에 묻지 않고, 첫 광고(힌트 광고 또는 사건 해결 후 전면 광고)를 보여주기 직전에 묻는다(`Ads.ask_tracking_then`).
- 전면 광고는 사건 해결 후 판정 화면을 나갈 때 표시한다(`Ads.show_after_case`). 단위 ID는 `scripts/autoload/ads.gd`의 `INTERSTITIAL_UNIT`. 「広告なし＋ヒント無制限」(`jp.interest.cctv301.noads`)를 구매하면 자동 광고가 제거되고 영상 힌트를 광고 없이 볼 수 있다.
- 영상 힌트는 조사와 판정 화면에서 요청한다. 무료 유저는 보상형 광고가 완료되면 다시 볼 카메라와 시간대를 확인할 수 있다. 광고가 없거나 실패하면 다시 시도하라는 안내를 띄우고 새 광고를 불러온다. 네이티브 플러그인 없는 디버그 실행의 보상은 `--smoke`에서만 모의 처리한다. 조사 화면의 힌트 선택 규칙은 `scripts/core/hint.gd`에 있다.
- 일본어 줄바꿈: 내보낼 때 ICU 데이터를 넣는다(`internationalization/locale/include_text_server_data=true`). 없으면 iOS·Android에서 「。」가 줄 맨 앞에 온다.

## 3. 내보내기와 Archive

```
godot --headless --path . --import
godot --headless --path . --export-release "iOS" build/ios/CCTV301.xcodeproj
python3 tools/ios_add_firebase_spm.py build/ios      # Firebase SDK를 Swift 패키지로 추가
python3 tools/ios_localize_infoplist.py build/ios    # 언어별 ATT 문구, zh-Hans/zh-Hant, CFBundleLocalizations
cd build/ios
xcodebuild -project CCTV301.xcodeproj -scheme CCTV301 -configuration Release \
  -destination 'generic/platform=iOS' -archivePath $PWD/CCTV301.xcarchive \
  -allowProvisioningUpdates DEVELOPMENT_TEAM=<팀 ID> CODE_SIGN_STYLE=Automatic \
  CODE_SIGN_IDENTITY="Apple Development" archive
```

AdMob SDK는 Swift Package(`build/ios/admob_spm`)로 받으므로 첫 Archive는 인터넷이 필요하다.

## 3-1. Firebase (Analytics + Crashlytics)

- Firebase 프로젝트 `cctv301-game`, iOS 앱 `jp.interest.cctv301`.
- `GoogleService-Info.plist`는 공개 저장소라 git에서 제외한다. Firebase 콘솔 → 프로젝트 설정 → iOS 앱에서 받아 `ios/plugins/firebase/`에 둔다. 없으면 내보내기가 실패한다.
- 네이티브 연결은 `ios/plugins/firebase` (싱글턴 `Firebase`, 소스 `tools/ios_plugins/firebase/`). Firebase SDK는 헤더 없이 Objective-C 런타임으로 호출하고, SDK 자체는 위 스크립트가 AdMob의 Swift 패키지(`build/ios/admob_spm`)에 넣는다.
- GDScript 쪽은 `Analytics` 오토로드(`scripts/autoload/analytics.gd`). iOS가 아니면 아무것도 보내지 않는다. 이벤트: prologue_skip/prologue_complete, case_start, clue_found, hint_requested/hint_rewarded/hint_ad_skipped/hint_ad_unavailable, report_submit, case_solved, purchase_start/purchase_success/purchase_restore. 게임 문구나 개인정보는 보내지 않는다.
- 광고 개인화 신호는 기본 꺼짐. ATT를 허용했을 때만 Consent Mode `ad_personalization`/`ad_user_data`를 허용으로 바꾼다.
- Crashlytics dSYM 업로드 (Archive 후):
  ```
  ~/Library/Developer/Xcode/DerivedData/CCTV301-*/SourcePackages/checkouts/firebase-ios-sdk/Crashlytics/upload-symbols \
    -gsp ios/plugins/firebase/GoogleService-Info.plist -p ios build/ios/CCTV301.xcarchive/dSYMs
  ```

## 4. 업로드

버전은 프리셋의 `application/short_version`(1.0), 빌드 번호는 `application/version`. **업로드할 때마다 빌드 번호를 올린다.**

Xcode Organizer(Window → Organizer)에서 Archive를 고르고 Distribute App → App Store Connect → Upload. 또는:

```
xcodebuild -exportArchive -archivePath build/ios/CCTV301.xcarchive \
  -exportOptionsPlist build/ios/ExportOptions.plist -allowProvisioningUpdates
```

`ExportOptions.plist`는 `method`=`app-store-connect`, `destination`=`upload`, `teamID`를 넣어 `build/`(git 제외)에 둔다.

## 5. App Store 페이지 메타데이터 원고

- 저작권 표시 문구 — © 2026 COMINO Inc. / Interest LLC. All Rights Reserved.

## 6. 확인할 것 (실기기 TestFlight)

- 첫 실행 때 ATT 창이 뜨지 않고, 첫 힌트 광고 직전에 뜨는지. 거부해도 게임과 힌트가 동작하는지
- 힌트 → 광고 → ★ 표시, 광고를 중간에 닫으면 힌트 없음 안내
- 케이스 팩 구매·복원 (샌드박스 계정) — R09
