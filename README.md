# 한눈에 (OneGlance) — 초경량 iOS 다이나믹 아일랜드 할 일 앱

오늘 해야 할 일과 한 일을 한눈에 보고, iPhone 다이나믹 아일랜드(실시간 현황)에서 진행률과 지연 상태를 바로 확인할 수 있는 초경량 네이티브 iOS 앱입니다.

## 주요 기능
- **다이나믹 아일랜드 실시간 현황 (`ActivityKit`)**
  - **기본 상태**: 남은 할 일 수 + 오늘 완료 퍼센트 표시
  - **꾹 누르기 (확장 뷰)**: 남은 할 일 목록과 진행률을 넓게 표시하며, 확장 화면에서 바로 탭해 완료 처리 가능 (`iOS 17+ AppIntents`)
  - **테두리 색상 (`keylineTint`)**:
    - 모두 완료: 얇은 **초록색 테두리**
    - 하나라도 미완료: 얇은 **빨간색 테두리**
    - 1일 이상 지연: 빨간색 **은은한 강조/반짝임**
  - **음악 등 다른 앱 실행 시 (`minimal` 모드)**: iOS 시스템이 자동으로 다이나믹 아일랜드 옆에 **작은 원형 점/숫자**로 분리 표시합니다.
- **2열 화면 구성 (`할 일들` | `한 일들`)**
  - 왼쪽 `할 일들` 카드를 **오른쪽으로 밀기(슬라이드)** → 완료 처리 및 오른쪽 `한 일들`로 이동
  - 오른쪽 `한 일들` 카드를 **왼쪽으로 밀기(슬라이드)** → 실수로 완료한 항목 즉시 되돌리기
  - 아무 카드나 **꾹 누르기** → 오타 수정 / 삭제 메뉴
  - 오른쪽 아래 **`+` 버튼** → 타이핑으로 빠르게 할 일 추가
  - 상단 **오늘 완료 퍼센트(%)** 및 진행 바
- **설정 (부드러운 무채색 테마 & 폰트)**
  - 5가지 부드러운 무채색 팔레트 (`따뜻한 종이`, `안개 회색`, `부드러운 차콜`, `클라우드 화이트`, `모래 무채색`) — 왼쪽/오른쪽 배경 톤을 자연스럽게 구분
  - 4가지 iOS 기본 내장 폰트 + 글자 크기 조절 (**추가 용량 0 KB**)
- **저장공간 최적화**
  - 외부 라이브러리·이미지·커스텀 폰트 **0개** (순수 SwiftUI + SF Symbols + 초경량 JSON)
  - Release 빌드 `-Osize` + `DEAD_CODE_STRIPPING` 적용 → 설치 용량 **약 2~3 MB 수준**

---

## iPhone 설치 방법 (iOS 17 이상 / 무료 Apple ID 가능)

> 다이나믹 아일랜드(ActivityKit)는 Apple 정책상 네이티브 iOS 앱으로 빌드·서명해야 iPhone에 설치할 수 있습니다.

### 방법 1. Mac이 있는 경우 (가장 간단 — 무료 Apple ID로 직접 설치)
1. 이 폴더(`OneGlance`)를 Mac으로 복사하고 `OneGlance.xcodeproj`를 **Xcode 15 이상**으로 엽니다.
2. 상단 프로젝트 설정 → **Signing & Capabilities**에서 두 타겟 모두 설정합니다:
   - `OneGlance` 타겟: Team에 본인 Apple ID 선택, Bundle Identifier를 고유하게 변경 (예: `com.본인아이디.oneglance`)
   - `OneGlanceWidgetExtension` 타겟: 같은 Team 선택, Bundle Identifier를 `com.본인아이디.oneglance.widget`으로 변경
   - (App Group을 쓰는 경우 `OneGlance.entitlements`, `OneGlanceWidget.entitlements`, `Shared/TodoStore.swift`의 `group.com.oneglance.todo`도 동일하게 맞추세요. 무료 Apple ID에서 App Group이 제한되면 기본 `Documents` 저장으로 자동 폴백됩니다.)
3. iPhone을 케이블로 연결하고 상단 실행 기기를 본인 iPhone으로 선택한 뒤 **Run (`⌘R`)**을 누릅니다.
4. iPhone **설정 > 일반 > VPN 및 기기 관리**에서 본인 개발자 계정을 **신뢰**합니다.
5. iPhone **설정 > 한눈에 > 실시간 현황**이 켜져 있는지 확인합니다.

### 방법 2. Mac이 없는 경우 (Windows PC + GitHub Actions 무료 빌드 + Sideloadly / AltStore)
1. 이 `OneGlance` 폴더를 본인 GitHub 저장소에 올립니다.
2. GitHub 저장소의 **Actions** 탭 → **Build Unsigned iOS IPA** → **Run workflow**를 실행합니다.
   - GitHub의 무료 macOS 러너가 `-Osize` 초경량 옵션으로 `OneGlance-unsigned.ipa`를 자동 빌드해줍니다.
3. 완료된 워크플로의 **Artifacts**에서 `OneGlance-unsigned-ipa`를 다운로드합니다.
4. Windows PC에서 **Sideloadly** 또는 **AltStore / SideStore**에 본인 Apple ID로 서명하여 iPhone에 설치합니다.

---

## 참고: iOS 다이나믹 아일랜드 시스템 제약
- iOS는 배터리 절약을 위해 Live Activity의 지속 시간을 최대 약 8시간으로 제한하며, 앱이 백그라운드에 있을 때 연속 애니메이션을 제한합니다.
- 따라서 지연(1일+) 상태의 빨간 테두리는 항상 유지되며, 은은한 반짝임 효과는 앱 활성 상태/업데이트 시점에 부드럽게 동작합니다.
- 음악·타이머 등 다른 앱이 다이나믹 아일랜드를 사용할 때는 iOS 기본 기능(`minimal`)으로 옆에 작은 원형 점으로 자동 전환되며, 그 점을 꾹 누르면 언제든 할 일 목록이 펼쳐집니다.
