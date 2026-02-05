---
name: video-editor-ffmpeg
description: FFmpeg.wasm 통합 및 비디오 처리. Use when working with video processing, FFmpeg operations, or media manipulation.
---

# Video Editor FFmpeg Integration

## FFmpeg.wasm 개요

브라우저에서 실행되는 FFmpeg (WebAssembly)
- 서버 없이 클라이언트에서 비디오 처리
- 다양한 포맷 지원
- 복잡한 비디오 편집 가능

## 설치

```bash
npm install @ffmpeg/ffmpeg @ffmpeg/util
```

## 초기화 패턴

### 싱글톤 인스턴스

```typescript
// lib/ffmpeg.ts
import { FFmpeg } from '@ffmpeg/ffmpeg';
import { toBlobURL } from '@ffmpeg/util';

let ffmpegInstance: FFmpeg | null = null;
let isLoading = false;

export async function getFFmpeg(): Promise<FFmpeg> {
  // 이미 로드됨
  if (ffmpegInstance?.loaded) {
    return ffmpegInstance;
  }

  // 로딩 중이면 대기
  if (isLoading) {
    await new Promise(resolve => {
      const check = setInterval(() => {
        if (ffmpegInstance?.loaded) {
          clearInterval(check);
          resolve(true);
        }
      }, 100);
    });
    return ffmpegInstance!;
  }

  // 새로 로드
  isLoading = true;
  ffmpegInstance = new FFmpeg();

  // CDN에서 파일 로드
  const baseURL = 'https://unpkg.com/@ffmpeg/core@0.12.6/dist/umd';
  await ffmpegInstance.load({
    coreURL: await toBlobURL(`${baseURL}/ffmpeg-core.js`, 'text/javascript'),
    wasmURL: await toBlobURL(`${baseURL}/ffmpeg-core.wasm`, 'application/wasm'),
  });

  isLoading = false;
  return ffmpegInstance;
}
```

### 로그 및 진행 상황

```typescript
ffmpeg.on('log', ({ message }) => {
  console.log('[FFmpeg]', message);
});

ffmpeg.on('progress', ({ progress, time }) => {
  console.log(`Progress: ${(progress * 100).toFixed(2)}%`);
  setProgress(progress * 100);
});
```

## 기본 작업 패턴

### 파일 읽기/쓰기

```typescript
import { fetchFile } from '@ffmpeg/util';

// 파일 시스템에 쓰기
await ffmpeg.writeFile('input.mp4', await fetchFile(videoFile));

// 파일 시스템에서 읽기
const data = await ffmpeg.readFile('output.mp4');
const blob = new Blob([data], { type: 'video/mp4' });

// Blob을 다운로드 가능한 URL로 변환
const url = URL.createObjectURL(blob);
```

### 파일 삭제 (메모리 관리)

```typescript
// 작업 후 정리
await ffmpeg.deleteFile('input.mp4');
await ffmpeg.deleteFile('output.mp4');
```

## 비디오 편집 작업

### 1. 비디오 자르기 (Trim)

```typescript
/**
 * 비디오를 특정 구간만 추출
 * @param input - 입력 파일
 * @param start - 시작 시간 (초)
 * @param duration - 길이 (초)
 */
export async function trimVideo(
  input: File,
  start: number,
  duration: number
): Promise<Blob> {
  const ffmpeg = await getFFmpeg();

  await ffmpeg.writeFile('input.mp4', await fetchFile(input));

  await ffmpeg.exec([
    '-i', 'input.mp4',
    '-ss', start.toString(),
    '-t', duration.toString(),
    '-c', 'copy', // 빠른 처리 (재인코딩 없음)
    'output.mp4'
  ]);

  const data = await ffmpeg.readFile('output.mp4');
  await ffmpeg.deleteFile('input.mp4');
  await ffmpeg.deleteFile('output.mp4');

  return new Blob([data], { type: 'video/mp4' });
}
```

### 2. 비디오 병합 (Concatenate)

```typescript
/**
 * 여러 비디오를 하나로 병합
 */
export async function concatenateVideos(
  videos: File[]
): Promise<Blob> {
  const ffmpeg = await getFFmpeg();

  // 모든 파일 쓰기
  for (let i = 0; i < videos.length; i++) {
    await ffmpeg.writeFile(`input${i}.mp4`, await fetchFile(videos[i]));
  }

  // concat 파일 생성
  const fileList = videos.map((_, i) => `file 'input${i}.mp4'`).join('\n');
  await ffmpeg.writeFile('filelist.txt', fileList);

  // 병합 실행
  await ffmpeg.exec([
    '-f', 'concat',
    '-safe', '0',
    '-i', 'filelist.txt',
    '-c', 'copy',
    'output.mp4'
  ]);

  const data = await ffmpeg.readFile('output.mp4');

  // 정리
  for (let i = 0; i < videos.length; i++) {
    await ffmpeg.deleteFile(`input${i}.mp4`);
  }
  await ffmpeg.deleteFile('filelist.txt');
  await ffmpeg.deleteFile('output.mp4');

  return new Blob([data], { type: 'video/mp4' });
}
```

### 3. 오디오 추가/교체

```typescript
/**
 * 비디오에 오디오 트랙 추가
 */
export async function addAudio(
  video: File,
  audio: File,
  volume: number = 1.0
): Promise<Blob> {
  const ffmpeg = await getFFmpeg();

  await ffmpeg.writeFile('video.mp4', await fetchFile(video));
  await ffmpeg.writeFile('audio.mp3', await fetchFile(audio));

  await ffmpeg.exec([
    '-i', 'video.mp4',
    '-i', 'audio.mp3',
    '-c:v', 'copy', // 비디오는 복사
    '-c:a', 'aac', // 오디오는 AAC로 인코딩
    '-filter:a', `volume=${volume}`,
    '-shortest', // 짧은 쪽에 맞춤
    'output.mp4'
  ]);

  const data = await ffmpeg.readFile('output.mp4');
  await ffmpeg.deleteFile('video.mp4');
  await ffmpeg.deleteFile('audio.mp3');
  await ffmpeg.deleteFile('output.mp4');

  return new Blob([data], { type: 'video/mp4' });
}
```

### 4. 해상도 변경 (Resize)

```typescript
/**
 * 비디오 해상도 변경
 */
export async function resizeVideo(
  input: File,
  width: number,
  height: number
): Promise<Blob> {
  const ffmpeg = await getFFmpeg();

  await ffmpeg.writeFile('input.mp4', await fetchFile(input));

  await ffmpeg.exec([
    '-i', 'input.mp4',
    '-vf', `scale=${width}:${height}`,
    '-c:a', 'copy', // 오디오는 복사
    'output.mp4'
  ]);

  const data = await ffmpeg.readFile('output.mp4');
  await ffmpeg.deleteFile('input.mp4');
  await ffmpeg.deleteFile('output.mp4');

  return new Blob([data], { type: 'video/mp4' });
}
```

### 5. 포맷 변환

```typescript
/**
 * 비디오 포맷 변환
 */
export async function convertFormat(
  input: File,
  outputFormat: 'mp4' | 'webm' | 'avi'
): Promise<Blob> {
  const ffmpeg = await getFFmpeg();

  const inputExt = input.name.split('.').pop();
  await ffmpeg.writeFile(`input.${inputExt}`, await fetchFile(input));

  await ffmpeg.exec([
    '-i', `input.${inputExt}`,
    `output.${outputFormat}`
  ]);

  const data = await ffmpeg.readFile(`output.${outputFormat}`);
  await ffmpeg.deleteFile(`input.${inputExt}`);
  await ffmpeg.deleteFile(`output.${outputFormat}`);

  const mimeTypes = {
    mp4: 'video/mp4',
    webm: 'video/webm',
    avi: 'video/avi'
  };

  return new Blob([data], { type: mimeTypes[outputFormat] });
}
```

### 6. 썸네일 추출

```typescript
/**
 * 비디오에서 썸네일 이미지 추출
 */
export async function extractThumbnail(
  input: File,
  timeInSeconds: number = 1
): Promise<Blob> {
  const ffmpeg = await getFFmpeg();

  await ffmpeg.writeFile('input.mp4', await fetchFile(input));

  await ffmpeg.exec([
    '-i', 'input.mp4',
    '-ss', timeInSeconds.toString(),
    '-vframes', '1', // 1프레임만
    '-q:v', '2', // 고품질
    'thumbnail.jpg'
  ]);

  const data = await ffmpeg.readFile('thumbnail.jpg');
  await ffmpeg.deleteFile('input.mp4');
  await ffmpeg.deleteFile('thumbnail.jpg');

  return new Blob([data], { type: 'image/jpeg' });
}
```

## React 통합 패턴

### Hook으로 추상화

```typescript
// hooks/useFFmpeg.ts
import { useState, useCallback } from 'react';
import { getFFmpeg } from '@/lib/ffmpeg';

export function useFFmpeg() {
  const [isLoading, setIsLoading] = useState(false);
  const [progress, setProgress] = useState(0);
  const [error, setError] = useState<string | null>(null);

  const initialize = useCallback(async () => {
    setIsLoading(true);
    setError(null);
    try {
      const ffmpeg = await getFFmpeg();
      ffmpeg.on('progress', ({ progress }) => {
        setProgress(progress * 100);
      });
      return ffmpeg;
    } catch (err) {
      setError(err instanceof Error ? err.message : 'FFmpeg load failed');
      return null;
    } finally {
      setIsLoading(false);
    }
  }, []);

  return {
    isLoading,
    progress,
    error,
    initialize
  };
}
```

### 사용 예시

```typescript
function VideoEditor() {
  const { isLoading, progress, initialize } = useFFmpeg();
  const [processedVideo, setProcessedVideo] = useState<Blob | null>(null);

  const handleTrim = async (file: File, start: number, duration: number) => {
    await initialize();
    const result = await trimVideo(file, start, duration);
    setProcessedVideo(result);
  };

  return (
    <div>
      {isLoading && (
        <div className="fixed inset-0 bg-black/50 flex items-center justify-center">
          <div className="bg-white rounded-lg p-6">
            <p>Processing video... {progress.toFixed(0)}%</p>
            <div className="w-full bg-gray-200 rounded-full h-2 mt-2">
              <div
                className="bg-blue-600 h-2 rounded-full"
                style={{ width: `${progress}%` }}
              />
            </div>
          </div>
        </div>
      )}

      {/* UI */}
    </div>
  );
}
```

## 성능 최적화

### Dynamic Import

```typescript
// 필요할 때만 로드
const processVideo = async () => {
  const { trimVideo } = await import('@/lib/ffmpeg-operations');
  return await trimVideo(file, start, duration);
};
```

### Web Worker 사용

```typescript
// ffmpeg-worker.ts
import { FFmpeg } from '@ffmpeg/ffmpeg';

self.onmessage = async (e) => {
  const { type, data } = e.data;

  if (type === 'trim') {
    const result = await trimVideo(data.file, data.start, data.duration);
    self.postMessage({ type: 'success', data: result });
  }
};
```

### 메모리 관리

```typescript
// 작업 후 즉시 정리
useEffect(() => {
  return () => {
    // 컴포넌트 언마운트 시 URL 정리
    if (videoUrl) {
      URL.revokeObjectURL(videoUrl);
    }
  };
}, [videoUrl]);
```

## 에러 처리

```typescript
try {
  const ffmpeg = await getFFmpeg();
  await ffmpeg.exec([...]);
} catch (error) {
  if (error instanceof Error) {
    if (error.message.includes('SharedArrayBuffer')) {
      // COOP/COEP 헤더 설정 필요
      console.error('SharedArrayBuffer not available');
    } else if (error.message.includes('out of memory')) {
      // 파일이 너무 큼
      console.error('File too large');
    } else {
      console.error('FFmpeg error:', error.message);
    }
  }
}
```

## Next.js 설정

### Headers 설정 (SharedArrayBuffer 지원)

```typescript
// next.config.ts
const nextConfig = {
  async headers() {
    return [
      {
        source: '/:path*',
        headers: [
          {
            key: 'Cross-Origin-Opener-Policy',
            value: 'same-origin',
          },
          {
            key: 'Cross-Origin-Embedder-Policy',
            value: 'require-corp',
          },
        ],
      },
    ];
  },
};

export default nextConfig;
```

## 브라우저 호환성

- Chrome/Edge: ✅ 완전 지원
- Firefox: ✅ 완전 지원
- Safari: ✅ 16.4+ 지원
- Mobile: ⚠️ 메모리 제한 주의

## 참고 자료

- [FFmpeg.wasm 공식 문서](https://ffmpegwasm.netlify.app)
- [FFmpeg 명령어 가이드](https://ffmpeg.org/ffmpeg.html)
- [WebAssembly MDN](https://developer.mozilla.org/en-US/docs/WebAssembly)
