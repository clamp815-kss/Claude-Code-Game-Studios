---
name: video-editor-testing
description: Video Editor 테스트 전략 및 패턴. Use when writing tests, debugging test failures, or setting up test infrastructure.
---

# Video Editor Testing Guide

## 테스트 전략

### 현재 상태
- 테스트 프레임워크 미설정
- 수동 테스트만 수행

### 향후 계획
- Vitest (단위 테스트)
- Playwright (E2E 테스트)
- React Testing Library (컴포넌트 테스트)

## 테스트 설정

### Vitest 설치

```bash
npm install -D vitest @vitejs/plugin-react jsdom
npm install -D @testing-library/react @testing-library/jest-dom
npm install -D @testing-library/user-event
```

### vitest.config.ts

```typescript
import { defineConfig } from 'vitest/config';
import react from '@vitejs/plugin-react';
import path from 'path';

export default defineConfig({
  plugins: [react()],
  test: {
    environment: 'jsdom',
    setupFiles: ['./vitest.setup.ts'],
    globals: true,
  },
  resolve: {
    alias: {
      '@': path.resolve(__dirname, './src'),
    },
  },
});
```

### vitest.setup.ts

```typescript
import '@testing-library/jest-dom';
import { cleanup } from '@testing-library/react';
import { afterEach } from 'vitest';

// 각 테스트 후 정리
afterEach(() => {
  cleanup();
});

// URL.createObjectURL 모킹
global.URL.createObjectURL = vi.fn(() => 'blob:mock-url');
global.URL.revokeObjectURL = vi.fn();
```

## 단위 테스트 패턴

### 1. 유틸리티 함수 테스트

```typescript
// lib/formatters.test.ts
import { describe, it, expect } from 'vitest';
import { formatFileSize, formatDuration } from './formatters';

describe('formatFileSize', () => {
  it('should format bytes to MB', () => {
    expect(formatFileSize(1024 * 1024)).toBe('1.00 MB');
    expect(formatFileSize(1536 * 1024)).toBe('1.50 MB');
  });

  it('should handle zero bytes', () => {
    expect(formatFileSize(0)).toBe('0.00 MB');
  });
});

describe('formatDuration', () => {
  it('should format seconds to MM:SS', () => {
    expect(formatDuration(0)).toBe('00:00');
    expect(formatDuration(65)).toBe('01:05');
    expect(formatDuration(3661)).toBe('61:01');
  });
});
```

### 2. 커스텀 훅 테스트

```typescript
// hooks/useVideoUpload.test.ts
import { renderHook, act } from '@testing-library/react';
import { describe, it, expect } from 'vitest';
import { useVideoUpload } from './useVideoUpload';

describe('useVideoUpload', () => {
  it('should add video files', () => {
    const { result } = renderHook(() => useVideoUpload());

    const mockFile = new File(['video'], 'test.mp4', { type: 'video/mp4' });

    act(() => {
      result.current.addVideo(mockFile);
    });

    expect(result.current.videos).toHaveLength(1);
    expect(result.current.videos[0].name).toBe('test.mp4');
  });

  it('should remove video by index', () => {
    const { result } = renderHook(() => useVideoUpload());

    const mockFile1 = new File(['video1'], 'test1.mp4', { type: 'video/mp4' });
    const mockFile2 = new File(['video2'], 'test2.mp4', { type: 'video/mp4' });

    act(() => {
      result.current.addVideo(mockFile1);
      result.current.addVideo(mockFile2);
    });

    expect(result.current.videos).toHaveLength(2);

    act(() => {
      result.current.removeVideo(0);
    });

    expect(result.current.videos).toHaveLength(1);
    expect(result.current.videos[0].name).toBe('test2.mp4');
  });

  it('should validate file type', () => {
    const { result } = renderHook(() => useVideoUpload());

    const invalidFile = new File(['text'], 'test.txt', { type: 'text/plain' });

    act(() => {
      const isValid = result.current.validateFile(invalidFile);
      expect(isValid).toBe(false);
    });
  });
});
```

## 컴포넌트 테스트 패턴

### 1. Upload Component

```typescript
// components/VideoUpload.test.tsx
import { render, screen, fireEvent } from '@testing-library/react';
import { describe, it, expect, vi } from 'vitest';
import VideoUpload from './VideoUpload';

describe('VideoUpload', () => {
  it('should render upload area', () => {
    render(<VideoUpload onUpload={vi.fn()} />);

    expect(screen.getByText(/Upload Videos/i)).toBeInTheDocument();
    expect(screen.getByText(/MP4, AVI, MOV/i)).toBeInTheDocument();
  });

  it('should call onUpload when files selected', async () => {
    const onUpload = vi.fn();
    render(<VideoUpload onUpload={onUpload} />);

    const input = screen.getByLabelText(/upload/i) as HTMLInputElement;
    const file = new File(['video'], 'test.mp4', { type: 'video/mp4' });

    fireEvent.change(input, { target: { files: [file] } });

    expect(onUpload).toHaveBeenCalledWith([file]);
  });

  it('should show hover effect', async () => {
    render(<VideoUpload onUpload={vi.fn()} />);

    const uploadArea = screen.getByText(/Upload Videos/i).parentElement;

    fireEvent.mouseEnter(uploadArea!);
    expect(uploadArea).toHaveClass('group');
  });
});
```

### 2. File List Component

```typescript
// components/FileList.test.tsx
import { render, screen, fireEvent } from '@testing-library/react';
import { describe, it, expect, vi } from 'vitest';
import FileList from './FileList';

describe('FileList', () => {
  const mockFiles = [
    new File(['video1'], 'test1.mp4', { type: 'video/mp4' }),
    new File(['video2'], 'test2.mp4', { type: 'video/mp4' }),
  ];

  it('should render file list', () => {
    render(<FileList files={mockFiles} onRemove={vi.fn()} />);

    expect(screen.getByText('test1.mp4')).toBeInTheDocument();
    expect(screen.getByText('test2.mp4')).toBeInTheDocument();
  });

  it('should call onRemove when remove button clicked', () => {
    const onRemove = vi.fn();
    render(<FileList files={mockFiles} onRemove={onRemove} />);

    const removeButtons = screen.getAllByText(/Remove/i);
    fireEvent.click(removeButtons[0]);

    expect(onRemove).toHaveBeenCalledWith(0);
  });

  it('should show empty state', () => {
    render(<FileList files={[]} onRemove={vi.fn()} />);

    expect(screen.getByText(/No videos uploaded/i)).toBeInTheDocument();
  });
});
```

### 3. Volume Control

```typescript
// components/VolumeControl.test.tsx
import { render, screen, fireEvent } from '@testing-library/react';
import { describe, it, expect, vi } from 'vitest';
import VolumeControl from './VolumeControl';

describe('VolumeControl', () => {
  it('should render with initial volume', () => {
    render(<VolumeControl volume={80} onChange={vi.fn()} />);

    const slider = screen.getByRole('slider') as HTMLInputElement;
    expect(slider.value).toBe('80');
    expect(screen.getByText('80%')).toBeInTheDocument();
  });

  it('should call onChange when slider moved', () => {
    const onChange = vi.fn();
    render(<VolumeControl volume={80} onChange={onChange} />);

    const slider = screen.getByRole('slider');
    fireEvent.change(slider, { target: { value: '50' } });

    expect(onChange).toHaveBeenCalledWith(50);
  });

  it('should apply correct color for volume level', () => {
    const { rerender } = render(
      <VolumeControl volume={100} onChange={vi.fn()} />
    );

    const slider = screen.getByRole('slider');
    expect(slider).toHaveStyle({ background: expect.stringContaining('#10b981') });

    rerender(<VolumeControl volume={0} onChange={vi.fn()} />);
    expect(slider).toHaveStyle({ background: expect.stringContaining('#1a1a1a') });
  });
});
```

## FFmpeg 테스트

### FFmpeg 모킹

```typescript
// __mocks__/@ffmpeg/ffmpeg.ts
import { vi } from 'vitest';

export class FFmpeg {
  loaded = false;

  load = vi.fn().mockResolvedValue(undefined);
  writeFile = vi.fn().mockResolvedValue(undefined);
  readFile = vi.fn().mockResolvedValue(new Uint8Array());
  exec = vi.fn().mockResolvedValue(undefined);
  deleteFile = vi.fn().mockResolvedValue(undefined);
  on = vi.fn();
}
```

### FFmpeg 작업 테스트

```typescript
// lib/ffmpeg-operations.test.ts
import { describe, it, expect, vi, beforeEach } from 'vitest';
import { trimVideo } from './ffmpeg-operations';
import { FFmpeg } from '@ffmpeg/ffmpeg';

vi.mock('@ffmpeg/ffmpeg');

describe('trimVideo', () => {
  let mockFFmpeg: FFmpeg;

  beforeEach(() => {
    mockFFmpeg = new FFmpeg();
    vi.mocked(mockFFmpeg.load).mockResolvedValue(undefined);
    vi.mocked(mockFFmpeg.readFile).mockResolvedValue(
      new Uint8Array([0, 1, 2, 3])
    );
  });

  it('should trim video correctly', async () => {
    const mockFile = new File(['video'], 'test.mp4', { type: 'video/mp4' });
    const result = await trimVideo(mockFile, 10, 5);

    expect(mockFFmpeg.writeFile).toHaveBeenCalledWith(
      'input.mp4',
      expect.any(Uint8Array)
    );

    expect(mockFFmpeg.exec).toHaveBeenCalledWith([
      '-i', 'input.mp4',
      '-ss', '10',
      '-t', '5',
      '-c', 'copy',
      'output.mp4'
    ]);

    expect(result).toBeInstanceOf(Blob);
    expect(result.type).toBe('video/mp4');
  });

  it('should clean up files after processing', async () => {
    const mockFile = new File(['video'], 'test.mp4', { type: 'video/mp4' });
    await trimVideo(mockFile, 10, 5);

    expect(mockFFmpeg.deleteFile).toHaveBeenCalledWith('input.mp4');
    expect(mockFFmpeg.deleteFile).toHaveBeenCalledWith('output.mp4');
  });
});
```

## E2E 테스트 (Playwright)

### 설치

```bash
npm install -D @playwright/test
npx playwright install
```

### playwright.config.ts

```typescript
import { defineConfig, devices } from '@playwright/test';

export default defineConfig({
  testDir: './e2e',
  fullyParallel: true,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 2 : 0,
  workers: process.env.CI ? 1 : undefined,
  reporter: 'html',
  use: {
    baseURL: 'http://localhost:3000',
    trace: 'on-first-retry',
  },
  projects: [
    {
      name: 'chromium',
      use: { ...devices['Desktop Chrome'] },
    },
  ],
  webServer: {
    command: 'npm run dev',
    url: 'http://localhost:3000',
    reuseExistingServer: !process.env.CI,
  },
});
```

### E2E 테스트 예시

```typescript
// e2e/video-upload.spec.ts
import { test, expect } from '@playwright/test';
import path from 'path';

test.describe('Video Upload', () => {
  test('should upload video file', async ({ page }) => {
    await page.goto('/');

    // 업로드 영역 확인
    await expect(page.getByText('Upload Videos')).toBeVisible();

    // 파일 선택
    const fileInput = page.locator('input[type="file"][accept="video/*"]');
    await fileInput.setInputFiles(
      path.join(__dirname, 'fixtures', 'sample-video.mp4')
    );

    // 파일 리스트에 표시 확인
    await expect(page.getByText('sample-video.mp4')).toBeVisible();

    // 타임라인에 표시 확인
    await expect(page.getByText('Clip 1')).toBeVisible();
  });

  test('should remove uploaded video', async ({ page }) => {
    await page.goto('/');

    // 파일 업로드
    const fileInput = page.locator('input[type="file"][accept="video/*"]');
    await fileInput.setInputFiles(
      path.join(__dirname, 'fixtures', 'sample-video.mp4')
    );

    // Remove 버튼 클릭 (호버 후)
    const fileItem = page.getByText('sample-video.mp4').locator('..');
    await fileItem.hover();
    await fileItem.getByText('Remove').click();

    // 파일이 사라졌는지 확인
    await expect(page.getByText('sample-video.mp4')).not.toBeVisible();
  });

  test('should play/pause video', async ({ page }) => {
    await page.goto('/');

    // 파일 업로드
    const fileInput = page.locator('input[type="file"][accept="video/*"]');
    await fileInput.setInputFiles(
      path.join(__dirname, 'fixtures', 'sample-video.mp4')
    );

    // 재생 버튼 클릭
    const playButton = page.getByLabel(/play/i);
    await expect(playButton).toBeEnabled();
    await playButton.click();

    // 일시정지 아이콘으로 변경 확인
    await expect(page.getByLabel(/pause/i)).toBeVisible();
  });
});
```

## 테스트 실행

### package.json 스크립트

```json
{
  "scripts": {
    "test": "vitest",
    "test:ui": "vitest --ui",
    "test:coverage": "vitest --coverage",
    "test:e2e": "playwright test",
    "test:e2e:ui": "playwright test --ui"
  }
}
```

### 명령어

```bash
# 단위 테스트
npm test

# 워치 모드
npm test -- --watch

# 커버리지
npm run test:coverage

# E2E 테스트
npm run test:e2e

# E2E UI 모드
npm run test:e2e:ui
```

## CI/CD 통합

### GitHub Actions

```yaml
# .github/workflows/test.yml
name: Tests

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - uses: actions/setup-node@v3
        with:
          node-version: '20'
      - run: npm ci
      - run: npm run test:coverage
      - run: npx playwright install --with-deps
      - run: npm run test:e2e
```

## 참고 자료

- [Vitest](https://vitest.dev)
- [React Testing Library](https://testing-library.com/react)
- [Playwright](https://playwright.dev)
