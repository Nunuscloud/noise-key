<!-- noise-key-quickstart-ko -->
## 변경 사항

- **Bose 내장 지원**: QC Ultra 2세대는 bosectl 등 별도 설치 없이 Bluetooth로 직접 제어 (연결 1회로 읽기·쓰기·확인, 체감 속도 개선)
- **스피커 출력 안내**: 헤드폰이 출력 장치가 아니면 실패 대신 알림으로 안내
- **Bluetooth 권한 감지**: 권한이 막혀 있으면 원인을 알려 줌
- **업데이트 알림**: 하루 1번 새 버전을 확인해 알림 (`NOISE_KEY_NO_UPDATE_CHECK=1`로 끄기)
- Tinycast 지원 안내 추가, 정식 릴리스 전환

## 설치

Assets에서 받아 바로 사용할 수 있습니다. 빌드는 필요 없습니다.

### Raycast / Tinycast

1. `Raycast-AirPodsNoiseKey.zip` 압축 해제 후 `bash install-raycast.sh` 실행
2. `~/Library/Application Support/NoiseKey/Raycast` 폴더 등록
   - Raycast: Settings → Extensions → Script Commands → Add Directories
   - Tinycast: Settings → Commands → Import Raycast Scripts (기존 커맨드가 있으면 먼저 삭제)
3. `Toggle Headphone Noise Cancellation`에 단축키 지정
4. 실행 앱(Raycast/Tinycast)에 권한 허용
   - AirPods: 개인정보 보호 및 보안 → **손쉬운 사용**
   - Bose: 개인정보 보호 및 보안 → **Bluetooth**

### 단독 앱

1. `AirPodsNoiseKey-macOS.zip` 압축 해제 후 앱을 응용 프로그램 폴더로 이동
2. 실행 후 손쉬운 사용 / Bluetooth 권한 허용
3. `Control + Option + N` 또는 메뉴 막대 아이콘으로 전환

### 참고

- macOS 26 이상
- AirPods 4 (ANC), Bose QC Ultra 2세대에서 확인 (macOS 26.2)
- 기타 Bose 모델은 [bosectl](https://github.com/aaronsb/bosectl) 설치 시 자동으로 사용
- 새 버전 알림을 GitHub로 받으려면 저장소의 Watch → Custom → Releases
- Apple 공증 미완료 (ad-hoc 서명)
<!-- noise-key-quickstart-ko-end -->
