# 대출 · 대학 출석 확인 리마인더

시간표에 수업을 등록하면 오늘의 수업과 다음 수업을 확인할 수 있고, 수업 시작 10분 전에 출석 확인 알림을 받는 Flutter 앱이다.

## 제출 구성

- [기획 문서](제출용_계획서.md)
- [진행 과정 및 단계별 테스트](PROGRESS.md)
- [실습 서버 Gemma 작업 기록](conversations/GEMMA_WORK_LOG.md)
- [Flutter 앱 소스와 테스트](notification_poc/)

앱 구현에는 실습 서버의 gemma4를 사용했다. 과제 제출 기준은 [15주차 기말고사 안내](https://krchoi.com/lecture/ai/viewer/#week15)를 따른다.

## 실행

```bash
cd notification_poc
flutter pub get
flutter devices
flutter run -d <device-id>
```

자동 테스트는 같은 폴더에서 `flutter test --no-pub`로 실행한다. 검증한 Flutter 환경에서는 Android Gradle Plugin 버전 검사에 걸려 에뮬레이터 실행 시 `--android-skip-build-dependency-validation` 옵션을 사용했다.
