# TypeScript 타입 체크

프로젝트 전체의 타입 에러를 검사합니다.

## 실행

```bash
cd video-editor && npx tsc --noEmit
```

## 수행 작업

1. TypeScript 컴파일러로 타입 체크
2. 에러 발견 시 파일 경로와 라인 번호 출력
3. 에러 수정 제안

## 결과 해석

- ✅ **에러 없음**: 타입 안전성 확보
- ❌ **에러 있음**: 수정 필요

## 자주 발생하는 에러

### implicit any
```typescript
// ❌ BAD
const handleChange = (e) => { ... }

// ✅ GOOD
const handleChange = (e: React.ChangeEvent<HTMLInputElement>) => { ... }
```

### missing properties
```typescript
// ❌ BAD
const user = { name: "John" }; // age 누락

// ✅ GOOD
const user: User = { name: "John", age: 30 };
```
