---
name: continue
description: 이전 작업을 스마트하게 재개합니다 (최근 프로젝트 자동 감지)
version: 1.0.0
author: User
---

# 작업 재개

최근 수정된 프로젝트를 자동으로 찾아 컨텍스트를 복원하고 작업을 재개합니다.

## 워크플로우

1. **최근 프로젝트 찾기**:
   ```bash
   # 최근 24시간 내 수정된 프로젝트 디렉토리 찾기
   find . -maxdepth 2 -type d \( -name ".git" -o -name "package.json" -o -name "tsconfig.json" \) -mtime -1 2>/dev/null | head -5
   ```

2. **프로젝트 목록 표시**:
   ```
   📁 최근 수정된 프로젝트:

   1. ./project-a (3시간 전)
   2. ./project-b (5시간 전)
   3. ./project-c (12시간 전)
   ```

3. **사용자 확인** (AskUserQuestion):
   - "어떤 프로젝트를 계속하시겠습니까?"
   - 옵션: 위에서 찾은 프로젝트 목록

4. **프로젝트 컨텍스트 수집**:
   ```bash
   cd [선택한 프로젝트]

   # Git 상태
   git status --short

   # 최근 커밋
   git log -3 --oneline

   # 최근 수정 파일
   git diff --name-only

   # Package.json 확인
   cat package.json | jq '{name, version, scripts}'

   # TODO 주석 찾기
   grep -r "TODO\|FIXME\|XXX" src/ --include="*.ts" --include="*.tsx" --include="*.js" --include="*.jsx" 2>/dev/null | head -10
   ```

5. **컨텍스트 요약 출력** (한국어):
   ```
   📂 프로젝트: [이름]
   📝 최근 커밋: [커밋 메시지]
   🔄 수정된 파일: [파일 목록]

   📋 발견된 TODO:
   - [TODO 항목 1]
   - [TODO 항목 2]

   💡 다음 작업:
   [추론된 다음 작업]

   계속 진행하시겠습니까? 아니면 다른 작업을 하시겠습니까?
   ```

6. **환경 상태 확인**:
   - `node_modules` 존재 여부
   - TypeScript 프로젝트인 경우 `tsc --noEmit`로 타입 체크
   - 패키지 업데이트 필요 여부

7. **선택적 자동 작업**:
   - Git pull (원격 브랜치가 있는 경우)
   - npm install (package.json이 변경된 경우)
   - 이전 dev server 프로세스 정리

## 중요 규칙

- **파일 수정 전 반드시 사용자 확인**
- **자동으로 코드 변경하지 않음** (컨텍스트만 제공)
- **여러 프로젝트가 있으면 명확히 구분하여 표시**
- **모든 출력 한국어로**
- **탐색은 최소한으로** (과도한 codebase 탐색 금지)

## 사용 예시

```
사용자: /continue

Claude:
📁 최근 수정된 프로젝트:

1. ./video-editor (2시간 전) - Next.js
2. ./blog-automation (6시간 전) - Python
3. ./finance-dashboard (1일 전) - Next.js

어떤 프로젝트를 계속하시겠습니까?
```
