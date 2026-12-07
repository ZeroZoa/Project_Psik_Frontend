# Psik Frontend

> **당신을 위한 피부 공식** — 화장품 성분 분석 · AI 피부 분석 · 스킨 다이어리 · 커뮤니티 서비스의 Flutter Web 클라이언트

- 서비스: https://psik.kr
- 백엔드 저장소: [Project_Psik_Backend](https://github.com/ZeroZoa/Project_Psik_Backend)
  - 전체 아키텍처, 설계 결정, CI/CD, 트러블슈팅, 개발 방식(Claude 하네스)은 백엔드 README에 정리했습니다.

<br>

## 주요 화면

| 기능 | 설명 |
|---|---|
| 홈 | 피부 고민에 맞춘 추천 성분 |
| 검색 | 성분 · 제품 검색, 제품 상세, 보유 제품 등록 |
| AI 상담 | 성분 DB 기반 RAG 챗봇 |
| 스킨 다이어리 | 날짜별 피부 기록, 사진으로 AI 피부 분석(점수 4종 + 요약) |
| 커뮤니티 | 게시글 · 댓글 · 좋아요 · 이미지 첨부 |
| 마이페이지 | 프로필, 피부 고민 설정, 내 글/댓글, 문의 |
| 관리자 | 성분 · 제품 등록/수정, 성분-제품 연결, 문의 관리 |

<!-- 스크린샷/GIF 추가 예정 -->

<br>

## 기술 스택

| 분류 | 사용 기술 |
|---|---|
| Framework | Flutter 3.8+ (Web 우선) |
| 상태관리 | Provider (`ChangeNotifier`) |
| 라우팅 | go_router 17 |
| 네트워크 | Dio 5.9 + 인증 인터셉터 |
| UI | fl_chart, image_picker |
| 배포 | Firebase Hosting, GitHub Actions |

<br>

## 프로젝트 구조

feature 단위로 나누고, 각 feature 안에서 데이터 계층과 화면 계층을 분리했습니다.

```
lib/
├── main.dart                  # Dio · Repository 생성, MultiProvider 등록
├── core/
│   ├── router/app_router.dart # go_router, ShellRoute + 하단 네비게이션
│   └── network/               # auth_interceptor.dart, api_error_handler.dart
├── common/                    # theme, 공용 widgets
└── features/
    ├── admin, auth, chat, community, diary, home, mypage, search
    └── <feature>/
        ├── data/              # models, repositories, services
        └── presentation/      # providers, view, widgets
```

<br>

## 핵심 설계: AccessToken은 메모리에만

- AccessToken은 `localStorage`가 아니라 `AuthInterceptor`의 메모리에만 보관합니다. `localStorage`는 페이지의 모든 JS가 읽을 수 있어서, XSS가 생기면 토큰이 그대로 탈취되기 때문입니다.
- 새로고침하면 메모리가 비므로, 앱이 시작될 때 `/api/auth/reissue`를 호출해 httpOnly 쿠키(RefreshToken)로 AccessToken을 다시 받습니다.
- `AuthInterceptor`가 요청마다 `Authorization: Bearer`를 붙이고, 401이 오면 자동으로 재발급한 뒤 다시 요청합니다.
- 로그인이 필요한 화면은 `AuthProvider.authReady`(부팅 시 로그인 확인 완료)를 기다린 뒤에 로그인 여부를 판단합니다.

<br>

## 실행 · CI/CD

```bash
flutter pub get
flutter run -d chrome --dart-define=API_URL=http://localhost:8080 --dart-define=OAUTH_URL=http://localhost:8080

flutter analyze
flutter test
```

| 워크플로 | 트리거 | 내용 |
|---|---|---|
| `frontend-ci.yml` | `develop` push, PR | `flutter test` → 웹 릴리스 빌드 검증 |
| `frontend-deploy.yml` | `main` push | 웹 빌드 → Firebase Hosting 배포 |

<br>

## 개발 방식

백엔드와 같은 원칙(결정과 반영은 개발자, Claude는 제안과 리뷰)으로 Claude Code 하네스를 구성했습니다. 자세한 내용은 [백엔드 README](https://github.com/ZeroZoa/Project_Psik_Backend#개발-방식-개발자와-claude의-역할)에 있습니다.

- **Hook**: 파일을 수정할 때마다 `flutter analyze`를 자동으로 실행합니다.
- **서브에이전트 `psik-frontend-reviewer`**: `kIsWeb` 분기, 토큰이 `localStorage`로 새는지, `notifyListeners()` 위치, 인터셉터 우회 여부를 점검합니다.
- **`/psik-auth-check`**: AccessToken 메모리 보관 원칙과 로그아웃 시 캐시 삭제를 점검합니다.
