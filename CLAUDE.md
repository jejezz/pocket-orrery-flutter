# Pocket Orrery

항상 위에 떠 있는 작고 둥근(투명 배경) 태양계 시계 위젯 (Flutter 데스크톱). 시·분·초 바늘 대신 천체 운동이 시계 역할을 한다.
conventions-v1 규약을 따른다 (jejezz/application-release-templates).

## 규약·릴리스

- 식별자 `art.zoomon.pocketorrery`, 패키지 `pocket_orrery`, 저장소 `jejezz/pocket-orrery-flutter`, 표시 이름 `Pocket Orrery`.
- 릴리스 방식: **CI** (공개 저장소 전제, `.github/workflows/release-ci.yml`). 저장소가 비공개로 정해지면 `scripts/package.sh` 방식으로 바꾼다.
  **릴리스(버전 올림·태그·게시)는 사용자가 Daylight Taskbench에서 하는 단계다.** 시키지 않는 한 하지 않는다.
- 첫 태그는 `v0.1.0-rc.1`.
- 앱 아이콘은 **방식 2**(대표 모양 + 발자국 도장, conventions/icons.md): 보라 태양계 원판. `python tool/icon/make_orrery_icon.py`가 그려서 모든 플랫폼 아이콘을 만든다 — 손으로 고치지 않는다. 고양이 원본·`cat.json`은 쓰지 않는다.

## 제품 개념

- 바깥 24시간 낮·밤 고리(정오 위, 자정 아래, 시계 방향) + 중심 태양 + 수성·금성·지구·화성 궤도 + 지구를 도는 달.
- 궤도면은 비스듬히 내려다본 입체로 그린다(`OrbitView.tilt`). 천체는 태양 쪽이 밝고, 24시간 다이얼은 눕히지 않는다.
- 창은 늘 정사각형이고 260~1000 크기로 조절한다(마우스 휠, 호버 때 오른쪽 아래 손잡이, 창 모서리). 크기와 위치는 다음에 켤 때 복원한다(Windows).
- 지구 각도 = 2π(일수 + 시각/24 − 80)/365 (춘분 오른쪽, 하지 위, 추분 왼쪽, 동지 아래, 반시계). 달 위상은 삭망월 29.530588일, 기준 신월 2000-01-06 18:14 UTC.
- 일출·일몰은 근사식(적위 23.44°·sin(2π(일수−81)/365), 위도 기본 37.5°). 위치·시간대는 설정으로 받는다.
- 부가 정보 카드(일출/일몰, 달 위상·나이, 공전 진행률, 낮 길이)는 창을 키우거나 호버할 때 보인다.

## 구조

- `lib/astro/` — UI와 무관한 순수 Dart 천체 계산 (단위 테스트 `test/astro_test.dart`).
- `lib/orrery/` — CustomPainter와 위젯.
- 나머지(`about/`, `settings/`, `theme/`, `update/`, `window/`)는 공통 템플릿 복사본이다.
