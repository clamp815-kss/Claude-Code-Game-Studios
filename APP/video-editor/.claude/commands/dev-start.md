# 개발 서버 시작

로컬 개발 서버를 실행합니다.

## 실행

```bash
cd video-editor && npm run dev
```

## 서버 정보

- **로컬**: http://localhost:3000
- **네트워크**: 자동 감지된 IP 주소
- **Hot Reload**: 파일 변경 시 자동 반영

## Turbopack

Next.js 16은 Turbopack을 기본으로 사용합니다:
- 빠른 HMR (Hot Module Replacement)
- 증분 빌드
- 최적화된 번들링

## 서버 종료

- `Ctrl + C`: 서버 중지

## 문제 해결

### 포트 충돌
```bash
# 다른 포트 사용
PORT=3001 npm run dev
```

### 캐시 문제
```bash
# .next 폴더 삭제 후 재시작
rm -rf .next
npm run dev
```

### 메모리 부족
```bash
# Node.js 메모리 증가
NODE_OPTIONS='--max-old-space-size=4096' npm run dev
```
