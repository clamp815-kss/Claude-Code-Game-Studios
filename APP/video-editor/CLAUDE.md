# Video Editor Pro - Development Guide

이 파일은 Claude Code가 프로젝트 작업 시 따라야 할 가이드라인입니다.

## 프로젝트 개요

웹 기반 프로페셔널 비디오 에디터
- 비디오 업로드 및 편집
- 오디오 트랙 합성
- 타임라인 기반 편집 UI

## 패키지 관리

**항상 `npm` 사용**
- 설치: `npm install`
- 실행: `npm run dev`
- 빌드: `npm run build`

## 개발 워크플로우

### 1. 변경 작업 순서

```bash
# 1. 파일 수정
# 2. 타입 체크
npm run typecheck

# 3. 린트
npm run lint

# 4. 로컬 테스트
npm run dev

# 5. 빌드 검증
npm run build
```

### 2. 코드 작성 전 확인사항

- [ ] 기존 파일을 Read로 먼저 읽었는가?
- [ ] 타입 정의가 명확한가?
- [ ] UI 일관성을 유지하는가?

## 기술 스택

### Core
- **Next.js 16** - React 프레임워크 (App Router + Turbopack)
- **TypeScript 5** - 타입 안전성
- **React 19** - UI 라이브러리

### Styling
- **Tailwind CSS v4** - 유틸리티 CSS
- **다크 테마** - 프로페셔널 색상 시스템
  - Background: `#1a1a1a`
  - Card: `#242424`
  - Border: `#374151`
  - Primary: `#3b82f6` (blue)
  - Accent: `#10b981` (green)

### Libraries
- **FFmpeg.wasm** - 브라우저 비디오 처리
- **Zustand** - 상태 관리
- **Lucide React** - 아이콘

## 프로젝트 구조

```
video-editor/
├── src/
│   └── app/
│       ├── layout.tsx       # 루트 레이아웃
│       ├── page.tsx         # 메인 에디터 페이지
│       └── globals.css      # 글로벌 스타일 (다크 테마)
├── public/                  # 정적 파일
└── README.md               # 프로젝트 문서
```

## 코딩 컨벤션

### TypeScript

```typescript
// ✅ GOOD: 타입 정의
type VideoFile = {
  file: File;
  duration?: number;
};

// ❌ BAD: any 사용
const handleUpload = (e: any) => { ... }
```

### React 컴포넌트

```tsx
// ✅ GOOD: 명확한 타입
const VideoPlayer: React.FC<{ file: File }> = ({ file }) => {
  return <video src={URL.createObjectURL(file)} />;
};

// ✅ GOOD: 상태 타입 명시
const [videos, setVideos] = useState<File[]>([]);
```

### Tailwind CSS

```tsx
// ✅ GOOD: 일관된 색상 사용
<div className="bg-[#242424] border border-[#374151]">

// ✅ GOOD: 호버 효과
<button className="hover:bg-blue-700 transition-colors">
```

## UI/UX 원칙

### 색상 시스템
- **Blue (`#3b82f6`)**: 비디오 관련 (트랙, 버튼)
- **Green (`#10b981`)**: 오디오 관련 (트랙, 볼륨)
- **Red**: 삭제/경고
- **Gray 계열**: 배경 및 비활성

### 인터랙션
- 모든 버튼에 `hover:` 효과
- 드래그 앤 드롭 영역에 `group-hover:` 피드백
- 트랜지션은 `transition-colors` 또는 `transition-all`

### 접근성
- 비활성 버튼: `disabled:` 스타일 + `cursor-not-allowed`
- 아이콘에 텍스트 레이블 함께 제공
- 적절한 대비율 유지

## 상태 관리

### 로컬 상태 (useState)
- 파일 목록 (`videoFiles`, `audioFiles`)
- UI 상태 (`isPlaying`, `currentTime`, `volume`)

### 향후 Zustand 활용
- 타임라인 상태
- 편집 히스토리
- 프로젝트 설정

## FFmpeg 통합 (향후)

```typescript
// FFmpeg.wasm 로딩 패턴
import { FFmpeg } from '@ffmpeg/ffmpeg';
import { fetchFile } from '@ffmpeg/util';

const ffmpeg = new FFmpeg();
await ffmpeg.load();

// 비디오 처리 예시
await ffmpeg.writeFile('input.mp4', await fetchFile(videoFile));
await ffmpeg.exec(['-i', 'input.mp4', '-vf', 'scale=1280:720', 'output.mp4']);
const data = await ffmpeg.readFile('output.mp4');
```

## 금지 사항

### ❌ 절대 금지
- `any` 타입 사용
- `console.log` (프로덕션 코드)
- 인라인 스타일 (Tailwind 사용)
- 하드코딩된 색상 (CSS 변수 사용)

### ⚠️ 주의 필요
- 대용량 파일 업로드 시 메모리 관리
- FFmpeg 작업 시 Progress 피드백 제공
- 브라우저 호환성 (FFmpeg.wasm은 최신 브라우저 필요)

## 테스트 (향후)

```bash
# 유닛 테스트 (Vitest)
npm test

# E2E 테스트 (Playwright)
npm run test:e2e
```

## 배포

```bash
# Vercel 배포
npm run build
vercel --prod

# 또는 정적 내보내기
npm run build
npm run export
```

## 유용한 명령어

```bash
# 개발 서버
npm run dev

# 프로덕션 빌드
npm run build

# 프로덕션 실행
npm run start

# 타입 체크
npx tsc --noEmit

# 린트
npm run lint
```

## 문제 해결

### FFmpeg 로딩 실패
- SharedArrayBuffer 지원 필요
- HTTPS 환경에서만 동작
- Headers 설정: `Cross-Origin-Opener-Policy`, `Cross-Origin-Embedder-Policy`

### 파일 업로드 제한
- 브라우저 메모리 제한 고려
- 대용량 파일은 청크 단위 처리

### Next.js 빌드 에러
- `use client` 디렉티브 확인
- 동적 import 사용 고려 (FFmpeg)

## 참고 자료

- [Next.js 문서](https://nextjs.org/docs)
- [FFmpeg.wasm](https://ffmpegwasm.netlify.app)
- [Tailwind CSS](https://tailwindcss.com/docs)
- [Zustand](https://docs.pmnd.rs/zustand)
