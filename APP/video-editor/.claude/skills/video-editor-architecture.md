---
name: video-editor-architecture
description: Video Editor 프로젝트 아키텍처. Use when working with project structure, architecture decisions, or overall system design.
---

# Video Editor Architecture

## 프로젝트 개요

웹 기반 프로페셔널 비디오 에디터
- Next.js 16 (App Router + Turbopack)
- TypeScript + React 19
- Tailwind CSS v4 (다크 테마)
- FFmpeg.wasm (브라우저 비디오 처리)

## 아키텍처 패턴

### 현재: Simple SPA
```
video-editor/
├── src/app/          # Next.js App Router
│   ├── layout.tsx    # 루트 레이아웃
│   ├── page.tsx      # 메인 에디터 (All-in-one)
│   └── globals.css   # 다크 테마 스타일
└── public/           # 정적 파일
```

### 향후: Feature-based
```
src/
├── app/
│   └── (editor)/
│       ├── page.tsx
│       └── layout.tsx
├── features/
│   ├── video/
│   │   ├── VideoUploader.tsx
│   │   ├── VideoPreview.tsx
│   │   └── useVideoStore.ts
│   ├── audio/
│   │   ├── AudioUploader.tsx
│   │   ├── VolumeControl.tsx
│   │   └── useAudioStore.ts
│   └── timeline/
│       ├── Timeline.tsx
│       ├── VideoTrack.tsx
│       └── AudioTrack.tsx
└── shared/
    ├── ui/           # 공통 UI 컴포넌트
    └── utils/        # 유틸리티
```

## 상태 관리 전략

### 현재: Local State (useState)
```typescript
// page.tsx
const [videoFiles, setVideoFiles] = useState<File[]>([]);
const [audioFiles, setAudioFiles] = useState<File[]>([]);
const [isPlaying, setIsPlaying] = useState(false);
const [currentTime, setCurrentTime] = useState(0);
const [volume, setVolume] = useState(80);
```

### 향후: Zustand Store
```typescript
// stores/editorStore.ts
interface EditorState {
  // Video
  videos: VideoClip[];
  addVideo: (file: File) => void;
  removeVideo: (id: string) => void;

  // Audio
  audios: AudioClip[];
  addAudio: (file: File) => void;
  removeAudio: (id: string) => void;

  // Playback
  isPlaying: boolean;
  currentTime: number;
  duration: number;

  // Timeline
  zoom: number;
  selectedClipId: string | null;
}

const useEditorStore = create<EditorState>((set) => ({
  videos: [],
  audios: [],
  isPlaying: false,
  currentTime: 0,
  // ... actions
}));
```

## FFmpeg 통합 아키텍처

### 초기화 패턴
```typescript
// lib/ffmpeg.ts
let ffmpegInstance: FFmpeg | null = null;

export async function getFFmpeg(): Promise<FFmpeg> {
  if (!ffmpegInstance) {
    ffmpegInstance = new FFmpeg();
    await ffmpegInstance.load({
      coreURL: '/ffmpeg/ffmpeg-core.js',
      wasmURL: '/ffmpeg/ffmpeg-core.wasm',
    });
  }
  return ffmpegInstance;
}
```

### 작업 패턴
```typescript
// features/video/processVideo.ts
export async function processVideo(
  input: File,
  operations: Operation[]
): Promise<Blob> {
  const ffmpeg = await getFFmpeg();

  // 입력 파일 쓰기
  await ffmpeg.writeFile('input.mp4', await fetchFile(input));

  // FFmpeg 명령 생성
  const args = buildFFmpegArgs(operations);
  await ffmpeg.exec(args);

  // 결과 읽기
  const data = await ffmpeg.readFile('output.mp4');
  return new Blob([data], { type: 'video/mp4' });
}
```

## UI 계층 구조

```
Header (헤더바)
├── Logo & Title
├── New Project
└── Export MP4

Main Layout
├── Sidebar (288px)
│   ├── Video Clips Section
│   │   ├── Upload Area
│   │   └── File List
│   ├── Audio Tracks Section
│   │   ├── Upload Area
│   │   └── File List
│   └── Volume Control
│
├── Main Area (flex-1)
│   ├── Preview (flex-1)
│   │   └── Video Player
│   ├── Control Panel
│   │   ├── Play/Pause
│   │   ├── Seek Bar
│   │   └── Time Display
│   └── Timeline (224px)
│       ├── Video Track
│       └── Audio Track
│
└── Footer (상태바)
```

## 데이터 흐름

```
사용자 액션
    ↓
이벤트 핸들러 (page.tsx)
    ↓
상태 업데이트 (useState → 향후 Zustand)
    ↓
리렌더링
    ↓
UI 업데이트
```

### FFmpeg 작업 흐름
```
파일 업로드
    ↓
File 객체 저장
    ↓
FFmpeg 초기화 (lazy)
    ↓
파일 처리 요청
    ↓
FFmpeg 작업 (Worker)
    ↓
결과 Blob
    ↓
다운로드 또는 프리뷰
```

## 의존성 방향

```
UI Components
    ↓
Business Logic (hooks, utils)
    ↓
External Libraries (FFmpeg, Zustand)
```

## 보안 고려사항

### 파일 업로드
- 클라이언트 사이드 검증
- MIME 타입 확인
- 파일 크기 제한
- 악성 파일 차단

### FFmpeg 실행
- 브라우저 샌드박스 내 실행
- SharedArrayBuffer 요구사항
- CORS 헤더 설정

## 성능 최적화 전략

### 1. Code Splitting
```typescript
// Dynamic import for heavy libraries
const FFmpeg = dynamic(() => import('@ffmpeg/ffmpeg'), {
  ssr: false,
  loading: () => <LoadingSpinner />
});
```

### 2. Memoization
```typescript
const sortedVideos = useMemo(() =>
  videos.sort((a, b) => a.name.localeCompare(b.name)),
  [videos]
);
```

### 3. Virtual Scrolling
```typescript
// 타임라인 클립이 많을 때
import { FixedSizeList } from 'react-window';
```

### 4. Web Workers
```typescript
// FFmpeg 작업을 Worker로 이동
const worker = new Worker('/ffmpeg-worker.js');
```

## 배포 전략

### Vercel (권장)
- Next.js 최적화
- Edge Functions
- 자동 HTTPS
- Global CDN

### 정적 배포
```bash
npm run build
npm run export
```

### Docker
```dockerfile
FROM node:20-alpine
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build
CMD ["npm", "start"]
```

## 향후 확장 계획

### Phase 2: 기본 편집
- 자르기 (trim)
- 분할 (split)
- 병합 (merge)
- 속도 조절

### Phase 3: 고급 편집
- 트랜지션
- 필터/효과
- 텍스트 오버레이
- 색보정

### Phase 4: 협업
- 프로젝트 저장/불러오기
- 클라우드 동기화
- 실시간 협업

## 참고 문서

- [Next.js App Router](https://nextjs.org/docs/app)
- [FFmpeg.wasm](https://ffmpegwasm.netlify.app)
- [Zustand](https://docs.pmnd.rs/zustand)
