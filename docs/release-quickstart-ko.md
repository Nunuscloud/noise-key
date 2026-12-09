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
3. `Control + Option + N`으로 노이즈 캔슬링 전환

### 참고 사항

- macOS 26 이상 지원
- AirPods: 손쉬운 사용 권한 허용, 듣기 모드 '끔' 활성화 필요 (AirPods 4 ANC / macOS 26.2 / Raycast 검증 완료)
- Bose: [bosectl](https://github.com/aaronsb/bosectl) 설치 필요 (QC Ultra 2세대 CLI 검증 완료, 기타 모델 미검증)
- Apple 공증 미완료
<!-- noise-key-quickstart-ko-end -->
