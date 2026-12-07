# Psik Frontend

> **당신을 위한 피부 공식** — 화장품 성분 분석 · AI 피부 분석 · 스킨 다이어리 · 커뮤니티 서비스의 Flutter Web 클라이언트

- 서비스: https://psik.kr
- 백엔드 저장소: [Project_Psik_Backend](https://github.com/ZeroZoa/Project_Psik_Backend) — 전체 아키텍처, 서버 설계, 트러블슈팅은 백엔드 README에 정리

<br>

## 목차
1. [주요 화면](#주요-화면)
2. [기술 스택](#기술-스택)
3. [프로젝트 구조](#프로젝트-구조)
4. [핵심 설계 결정](#핵심-설계-결정)
5. [트러블슈팅](#트러블슈팅)
6. [테스트 · CI/CD](#테스트--cicd)
7. [로컬 실행](#로컬-실행)
8. [개발 방식: 나와 Claude의 역할](#개발-방식-나와-claude의-역할)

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

feature 단위로 나누고, 각 feature 안에서 데이터 계층과 화면 계층을 분리한다.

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

.claude/                       # Claude Code 하네스 (아래 "개발 방식" 참고)
```

<br>

## 핵심 설계 결정

### 1. AccessToken은 메모리에만
- 예전에는 AccessToken을 `localStorage`에 저장했다. `localStorage`는 페이지의 모든 JS가 읽을 수 있어서 XSS가 생기면 토큰이 그대로 탈취된다.
- 지금은 `AuthInterceptor`의 메모리 캐시에만 둔다. 오래 보관해야 하는 값은 httpOnly 쿠키의 RefreshToken 하나로 한정했다.
- 새로고침하면 메모리가 비므로, 부팅할 때 `/api/auth/reissue`를 호출해 쿠키로 AccessToken을 다시 받는다. OAuth 로그인 직후도 같은 흐름으로 처리한다.
- AccessToken을 쿠키가 아니라 헤더로 보내는 이유: 쿠키는 모든 요청에 자동으로 붙어서 CSRF 공격 범위가 API 전체로 넓어진다. 헤더는 토큰 값을 알아야만 위조할 수 있다.

### 2. 네트워크 레이어
- 모든 API 호출은 Dio를 거친다.
- `AuthInterceptor`가 요청마다 `Authorization: Bearer`를 붙이고, 401이 오면 자동으로 재발급한 뒤 다시 요청한다.
- 로그아웃 · 탈퇴 · 강제 로그아웃 때는 메모리 캐시를 즉시 비운다.

### 3. 상태관리
`ChangeNotifier`를 쓰고, 필드는 private에 getter로만 공개한다. 상태를 바꾼 직후 `notifyListeners()`를 호출한다. Repository는 생성자로 Dio를 주입받는다.

<br>

## 트러블슈팅

### 시작 화면 제거 후 로그인 상태 판단 문제
- **배경**: 시작(Splash) 화면이 로그인 확인이 끝날 때까지 메인 화면을 막고 있어서 첫 진입이 느렸다. 그래서 시작 화면을 삭제했다.
- **문제**: 메인을 바로 그리자, 로그인 확인(`/api/auth/reissue`)이 끝나기 전에 화면들이 "비로그인"으로 판단했다. 로그인한 사용자에게 홈 추천 성분이 안 떴고, 새로고침 직후 관리자 페이지 접근도 같은 이유로 막힐 수 있었다.
- **해결**: `AuthProvider`에 `Completer` 기반 `authReady`를 추가했다. 로그인이 필요한 화면(홈 추천, 마이페이지, 다이어리, 제품 보유 여부)은 이를 기다린 뒤에 판단하고, 라우터는 확인이 끝나기 전에는 리다이렉트를 미룬다.

<br>

## 테스트 · CI/CD

- **테스트**: `AuthInterceptor`, `AuthProvider` 단위 테스트. 위젯 테스트보다 Provider/Repository 단위 테스트를 우선한다.
- **브랜치 전략**: `develop` → PR → `main`

| 워크플로 | 트리거 | 내용 |
|---|---|---|
| `frontend-ci.yml` | `develop` push, PR | `flutter test` → 웹 릴리스 빌드 검증 |
| `frontend-deploy.yml` | `main` push | 웹 빌드 → Firebase Hosting 배포 |

<br>

## 로컬 실행

```bash
flutter pub get
flutter run -d chrome --dart-define=API_URL=http://localhost:8080 --dart-define=OAUTH_URL=http://localhost:8080

flutter analyze
flutter test
```

백엔드 로컬 실행은 [백엔드 README](https://github.com/ZeroZoa/Project_Psik_Backend#로컬-실행) 참고.

<br>

## 개발 방식: 나와 Claude의 역할

1인 개발 프로젝트로, **Claude Code**를 페어 프로그래머·리뷰어로 쓴다. 결정과 반영은 사람이 한다. 역할 분담과 하네스 설계 원칙은 [백엔드 README](https://github.com/ZeroZoa/Project_Psik_Backend#개발-방식-나와-claude의-역할)에 자세히 정리했고, 여기서는 프론트엔드 구성만 적는다.

| | 나 (노승준) | Claude |
|---|---|---|
| 설계 · 구현 | 화면/상태 설계, 코드 작성, 최종 결정 | 수정 전/후 스니펫 제안, 승인할 때만 직접 수정 |
| 리뷰 | 최종 승인 | 리뷰 에이전트로 체크리스트 점검 |
| git · 배포 | 직접 | 커밋 메시지 초안만 |

### 하네스 구성

```
.claude/
├── settings.json              # 권한 + 훅
├── agents/psik-reviewer.md    # 프론트 리뷰 전담 서브에이전트
└── commands/
    ├── psik-auth-check.md     # 토큰 메모리 전용 원칙 점검
    └── psik-deploy.md         # main 병합 후 CI · 헬스체크 확인
CLAUDE.md                      # 작업 규칙, 컨벤션, 설계 결정
```

- **`CLAUDE.md`**: 직접 수정 금지, git은 사용자만, "AccessToken은 절대 영속 저장소에 쓰지 않는다", Dio 외 HTTP 클라이언트 금지, `kIsWeb` 분기 시 양쪽 모두 고려.
- **권한**: `git status/diff/log`, `flutter analyze/test`는 자동 허용. `git push --force`, `rm -rf`는 차단.
- **Hook**: 파일을 수정할 때마다 `flutter analyze`를 자동 실행해 분석 오류를 바로 Claude에게 돌려준다.
  ```json
  "PostToolUse": [{ "matcher": "Edit|Write",
    "hooks": [{ "type": "command",
      "command": "cd \"$CLAUDE_PROJECT_DIR\" && flutter analyze --no-fatal-infos" }] }]
  ```
- **서브에이전트 `psik-frontend-reviewer`**: 읽기 도구만 쓴다. `kIsWeb` 분기, 토큰이 `localStorage`로 새는지, `notifyListeners()` 위치, Dio 에러 처리가 인터셉터를 우회하는지, 계층 분리를 점검한다.
- **`/psik-auth-check`**: AccessToken 메모리 전용 원칙, 부팅 재발급 흐름, 로그아웃 3곳의 캐시 삭제를 점검한다.
- **MCP**: IntelliJ MCP의 `get_file_problems`로 Dart 인스펙션을 확인한다. 최종 검증은 `flutter analyze` / `flutter test`로 한다.
