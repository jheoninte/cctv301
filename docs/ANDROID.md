# Android 테스트 빌드 (Godot 4.7.2, Windows)

디버그 APK를 만들어 실기기에서 Case 1을 플레이하는 절차. 스토어 업로드용 릴리스 서명은 MVP 이후.

## 1. 한 번만 하는 설치

1. **OpenJDK 17**: [Temurin 17](https://adoptium.net/temurin/releases/?variant=openjdk17&version=17) Windows x64 `.msi` 설치.
   기본 경로 예: `C:\Program Files\Eclipse Adoptium\jdk-17.x.x-hotspot`
2. **Android SDK** (둘 중 하나)
   - Android Studio를 설치하고 한 번 실행해 SDK 설치를 마친다. 기본 경로: `%LOCALAPPDATA%\Android\Sdk`
   - 또는 [command line tools](https://developer.android.com/studio#command-tools)만 받아서:
     ```
     sdkmanager --sdk_root=%LOCALAPPDATA%\Android\Sdk "platform-tools" "build-tools;35.0.1" "platforms;android-35" "cmdline-tools;latest"
     ```
   NDK·CMake는 Gradle 빌드에만 필요하다. 이 프로젝트는 기본(사전 빌드 템플릿) 내보내기라 필요 없다.
3. **Godot 내보내기 템플릿**: Godot 에디터 → `편집기` → `내보내기 템플릿 관리` → `다운로드 및 설치` (4.7.2).
4. **Godot 에디터 설정**: `편집기` → `에디터 설정` → `Export` → `Android`
   - `Java SDK Path`: 1번 JDK 폴더
   - `Android SDK Path`: 2번 SDK 폴더 (`platform-tools\adb.exe`가 있는 곳)

디버그 서명용 키스토어는 Godot가 처음 내보낼 때 자동으로 만든다.

## 2. 내보내기 프리셋

`export_presets.cfg`에 기기별 경로가 들어가서 git에서 제외한다. 각자 한 번 만든다.

1. `프로젝트` → `내보내기` → `추가` → `Android`
2. 설정
   - `Package / Unique Name`: `com.jheoninte.cctv301`
   - `Package / Name`: `CCTV 301`
   - `Screen / Orientation`: Portrait (project.godot에서도 세로 고정)
   - `Architectures`: `arm64-v8a`만 체크 (용량 절약)
3. `프로젝트 내보내기` → `Export With Debug` 체크 → `builds/cctv301-debug.apk`로 저장 (`builds/`는 git 제외)

## 3. 기기에 설치

- USB: 폰에서 개발자 옵션 → USB 디버깅을 켜고 연결한 뒤 `adb install -r builds\cctv301-debug.apk`
  (Godot 에디터 오른쪽 위 Android 아이콘의 원클릭 배포도 된다)
- 또는 APK 파일을 폰으로 옮겨 직접 설치 (출처를 알 수 없는 앱 허용 필요)

## 4. 확인할 것 (T02)

- [ ] 18개 클립이 모두 재생된다 (검은 화면 없음)
- [ ] 시크바로 영상 위치가 실제로 이동한다 (Theora 시크, Godot 4.5+)
- [ ] 일본어 폰트가 깨지지 않는다
- [ ] 마크 → 보고서 → 판정까지 끝까지 플레이된다
- [ ] 세로 화면 비율이 맞는다 (노치·내비게이션 바에 UI가 가리지 않음)

## 진동 (햅틱)

게임은 `Input.vibrate_handheld()`로 진동을 쓴다. Android 내보내기 프리셋의 **Permissions**에서 `Vibrate`를 켜야 한다 (`export_presets.cfg`는 git에 없으니 각 PC에서 한 번 설정). iOS는 권한 없이 동작한다.
