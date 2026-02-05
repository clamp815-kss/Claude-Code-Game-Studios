# Git 커밋 및 푸시

변경사항을 커밋하고 원격 저장소에 푸시합니다.

## 실행 순서

### 1. 상태 확인
```bash
cd video-editor && git status
```

### 2. 변경사항 스테이징
```bash
git add .
```

### 3. 커밋
```bash
git commit -m "feat: [기능 설명]"
```

### 4. 푸시
```bash
git push origin main
```

## 커밋 메시지 규칙

### Conventional Commits

```
feat: 새로운 기능
fix: 버그 수정
docs: 문서 변경
style: 코드 포맷팅
refactor: 리팩토링
test: 테스트 추가
chore: 빌드/설정 변경
```

### 예시

```bash
# 기능 추가
git commit -m "feat: Add video trim functionality"

# 버그 수정
git commit -m "fix: Fix audio sync issue"

# UI 개선
git commit -m "style: Update timeline colors"
```

## Co-Authored-By

```bash
git commit -m "feat: Add export feature

Co-Authored-By: Claude Sonnet 4.5 <noreply@anthropic.com>"
```
