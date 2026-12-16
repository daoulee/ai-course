# AI Course 복구 안내

## 복원 기준

기준 커밋은 `4581b92e5844dc0b857dcd22b47d3fdac0373eff`이다. 이 문서가 포함된 브랜치의 커밋을 별도 디렉터리에 체크아웃하고 기준 커밋과 비교한다. `git diff --name-only 4581b92e5844dc0b857dcd22b47d3fdac0373eff HEAD`로 추가 변경을 확인한다.

주차별 과제에서 실행 환경을 분리한다. Week 15의 Flutter 앱은 week15/notification_poc 아래에 있다.

## 실행 및 검증 순서

해당 경로에서 flutter pub get --enforce-lockfile, flutter analyze, flutter test를 실행한다. Python 실습은 각 주차별 가상 환경에서 재현한다.

## 별도 복구 및 한계

로컬 학습 데이터와 계정 상태는 별도 확인한다. 외부 인증, 동기화, 실기기 알림 및 Pages 배포는 복원 시험에 포함하지 않는다.

이 파일은 복구 절차를 기록한다. 의존성 설치, 빌드, 자동화 테스트 및 실제 기기 검증의 성공 여부는 각각 별도 기록으로 확인한다. 비밀정보는 저장소에 추가하지 않는다.
