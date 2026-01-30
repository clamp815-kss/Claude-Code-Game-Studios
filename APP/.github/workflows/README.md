# GitHub Actions Workflows

이 디렉토리에는 프로젝트의 CI/CD 워크플로우가 포함되어 있습니다.

## 워크플로우 목록

### 1. CI (`ci.yml`)

**트리거:** Push/PR to master, main, develop

**작업:**
- **TypeScript Projects**: Type check, Lint, Build
  - multi-agent-parallel
  - ai-photo-app
- **Python Projects**: Format check, Lint, Type check
  - multi_agent_system.py
  - 기타 Python 파일들
- **Rust Projects**: Check, Test, Format check
  - wezterm-ai

### 2. Code Quality (`code-quality.yml`)

**트리거:** Pull Request 생성/업데이트

**작업:**
- **Format Check**: Prettier (JS/TS), Black (Python)
- **Security Scan**: Trivy 취약점 스캐너
- **Dependency Review**: 의존성 변경 검토

### 3. Auto Assign (`auto-assign.yml`)

**트리거:** PR/Issue 생성 시

**작업:**
- PR 작성자 자동 할당
- 파일 타입별 자동 라벨링
  - TypeScript → `typescript` 라벨
  - Python → `python` 라벨
  - Rust → `rust` 라벨

### 4. Stale Management (`stale.yml`)

**트리거:** 매일 자정 (UTC) 또는 수동 실행

**작업:**
- 60일간 활동 없는 Issue/PR을 `stale` 라벨 추가
- 7일 후 자동 닫기
- `pinned`, `security`, `bug` 라벨은 제외

## 워크플로우 상태 확인

프로젝트 README에 배지를 추가하여 워크플로우 상태 표시:

```markdown
![CI](https://github.com/{username}/{repo}/actions/workflows/ci.yml/badge.svg)
![Code Quality](https://github.com/{username}/{repo}/actions/workflows/code-quality.yml/badge.svg)
```

## 로컬 테스트

워크플로우를 GitHub에 푸시하기 전에 로컬에서 테스트:

```bash
# Act 설치 (GitHub Actions 로컬 실행 도구)
# https://github.com/nektos/act

# CI 워크플로우 로컬 실행
act push
```

## 권장 사항

### 1. GitHub Secrets 설정

보안이 필요한 토큰은 Repository Secrets에 추가:

```
Settings → Secrets and variables → Actions → New repository secret
```

### 2. Branch Protection Rules

주요 브랜치 보호 설정:

```
Settings → Branches → Add branch protection rule

- Branch name pattern: main, master
- ✅ Require status checks to pass before merging
- ✅ Require branches to be up to date before merging
- Status checks: CI, Format Check
```

### 3. 워크플로우 권한

`.github/workflows/*.yml` 파일의 권한 설정 확인:

```yaml
permissions:
  contents: read
  security-events: write  # Trivy 스캔 결과 업로드용
  pull-requests: write    # PR 라벨/할당용
```

## 문제 해결

### "continue-on-error: true"

현재 모든 워크플로우는 실패해도 계속 진행하도록 설정됨.
실제 운영 시 제거 권장:

```yaml
- name: Type check
  run: npm run typecheck
  # continue-on-error: true  # 이 줄 제거
```

### 특정 프로젝트만 실행

워크플로우 파일에서 `matrix.project` 수정:

```yaml
strategy:
  matrix:
    project: [multi-agent-parallel]  # 필요한 것만 남기기
```

## 추가 워크플로우

필요에 따라 추가 가능:

- **Deploy**: Vercel, Netlify, AWS 배포
- **Release**: 자동 버전 태깅 및 릴리스 노트
- **Notify**: Slack, Discord 알림
- **Performance**: Lighthouse CI, 번들 크기 체크
