<!-- noise-key-quickstart-ko -->
## 변경 사항

- AirPods 전환 시 메뉴 로딩 대기 및 상태 확인 로직 개선
- 단일 실행으로 ON/OFF 전환 확인 후 성공 알림 및 효과음 재생

## 사용 방법

별도 빌드 없이 Assets에서 파일을 다운로드하여 사용할 수 있습니다.

### Raycast 사용 시

1. `Raycast-AirPodsNoiseKey.zip` 다운로드 및 압축 해제
2. Raycast Settings → Extensions → Script Commands → Add Directories에서 해당 폴더 추가
3. `Toggle Headphone Noise Cancellation` 검색 후 단축키 설정

### Raycast 미사용 시

1. `AirPodsNoiseKey-macOS.zip` 다운로드 및 압축 해제
2. 앱을 응용 프로그램 폴더로 이동 후 실행
3. 시스템 설정 → 개인정보 보호 및 보안 → 손쉬운 사용에서 **AirPodsNoiseKey** 허용
4. `Control + Option + N`으로 노이즈 캔슬링 전환

### 손쉬운 사용 권한 오류가 발생하는 경우

`Allow Accessibility for this app (or Raycast)` 메시지가 표시되면 위 권한 설정이 필요합니다.

- 목록에 앱이 없다면 `+` 버튼으로 응용 프로그램 폴더의 `AirPodsNoiseKey.app`을 추가합니다.
- 권한 허용 후에도 오류가 발생하면 앱을 종료하고 다시 실행합니다.
- Raycast 사용자는 동일한 설정에서 Raycast를 허용합니다.

AirPods의 소음 제어 메뉴를 조작하기 위해 필요한 권한입니다.

### 참고 사항

- macOS 26 이상 지원
- AirPods: 손쉬운 사용 권한 허용, 듣기 모드 '끔' 활성화 필요 (AirPods 4 ANC / macOS 26.2 / Raycast 검증 완료)
- Bose: QC Ultra 2세대는 별도 설치 없이 동작(첫 실행 시 Bluetooth 권한 허용), 기타 모델은 [bosectl](https://github.com/aaronsb/bosectl) 설치 필요
- Apple 공증 미완료
<!-- noise-key-quickstart-ko-end -->
