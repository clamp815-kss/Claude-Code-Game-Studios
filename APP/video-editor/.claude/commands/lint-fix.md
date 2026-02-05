# ESLint 자동 수정

코드 스타일과 품질 문제를 자동으로 수정합니다.

## 실행

```bash
cd video-editor && npm run lint
```

## 수행 작업

1. ESLint로 코드 검사
2. 자동 수정 가능한 문제 해결
3. 수동 수정 필요한 문제 리스트 출력

## 검사 항목

### Next.js 규칙
- `@next/next/no-html-link-for-pages`: <Link> 사용
- `@next/next/no-img-element`: next/image 사용
- `@next/next/no-sync-scripts`: 비동기 스크립트

### React 규칙
- `react-hooks/rules-of-hooks`: 훅 사용 규칙
- `react-hooks/exhaustive-deps`: useEffect 의존성

### TypeScript
- 미사용 변수 제거
- 타입 assertion 최소화

## 자주 발생하는 문제

```typescript
// ❌ BAD: img 태그 직접 사용
<img src="/logo.png" alt="Logo" />

// ✅ GOOD: next/image 사용
<Image src="/logo.png" alt="Logo" width={100} height={100} />
```
