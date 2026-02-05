---
name: video-editor-ui-patterns
description: Video Editor UI 컴포넌트 패턴 및 디자인 시스템. Use when creating UI components, styling, or working with Tailwind CSS.
---

# Video Editor UI Patterns

## 디자인 시스템

### 색상 팔레트

```css
/* globals.css */
:root {
  /* 배경 */
  --background: #1a1a1a;      /* 메인 배경 */
  --card: #242424;            /* 카드/패널 */
  --secondary: #374151;       /* 테두리/비활성 */

  /* 액센트 */
  --primary: #3b82f6;         /* 파랑 - 비디오 */
  --accent: #10b981;          /* 초록 - 오디오 */

  /* 텍스트 */
  --foreground: #ededed;      /* 메인 텍스트 */
}
```

### 색상 사용 규칙

| 색상 | 용도 | 예시 |
|------|------|------|
| Blue (#3b82f6) | 비디오 관련 | 비디오 트랙, 비디오 업로드, 재생 버튼 |
| Green (#10b981) | 오디오 관련 | 오디오 트랙, 볼륨 슬라이더 |
| Red | 삭제/경고 | Remove 버튼, 에러 메시지 |
| Gray | 비활성 | Disabled 상태, 보조 텍스트 |

## 컴포넌트 패턴

### 1. Upload Area

```tsx
<label className="block">
  <input
    type="file"
    accept="video/*"
    multiple
    onChange={handleUpload}
    className="hidden"
  />
  <div className="border-2 border-dashed border-[#374151] rounded-lg p-4 cursor-pointer hover:border-blue-500 hover:bg-[#1a1a1a] transition-all text-center group">
    <Upload className="w-8 h-8 mx-auto mb-2 text-gray-400 group-hover:text-blue-500 transition-colors" />
    <p className="text-sm text-gray-400 group-hover:text-blue-400 transition-colors">
      Upload Videos
    </p>
    <p className="text-xs text-gray-500 mt-1">MP4, AVI, MOV</p>
  </div>
</label>
```

**특징:**
- `group` + `group-hover:` 패턴
- 다층 호버 효과
- 아이콘 + 텍스트 조합
- 숨겨진 input + label 트릭

### 2. File List Item

```tsx
<div className="bg-[#374151] hover:bg-[#4b5563] p-3 rounded group transition-colors">
  <div className="flex items-center justify-between">
    <div className="flex-1 truncate">
      <p className="text-xs font-medium truncate">{file.name}</p>
      <p className="text-xs text-gray-400">
        {(file.size / 1024 / 1024).toFixed(2)} MB
      </p>
    </div>
    <button
      onClick={() => removeFile(idx)}
      className="opacity-0 group-hover:opacity-100 text-red-400 hover:text-red-300 text-xs transition-opacity"
    >
      Remove
    </button>
  </div>
</div>
```

**특징:**
- 호버 시 버튼 표시 (`opacity-0` → `opacity-100`)
- `truncate`로 긴 파일명 처리
- 파일 크기 표시 (MB 단위)

### 3. Slider (Volume/Seek)

```tsx
<input
  type="range"
  min="0"
  max="100"
  value={volume}
  onChange={(e) => setVolume(Number(e.target.value))}
  className="w-full h-2 bg-[#1a1a1a] rounded-lg appearance-none cursor-pointer"
  style={{
    background: `linear-gradient(to right, #10b981 0%, #10b981 ${volume}%, #1a1a1a ${volume}%, #1a1a1a 100%)`
  }}
/>
<div className="flex justify-between mt-2">
  <span className="text-xs text-gray-400">0%</span>
  <span className="text-xs font-semibold text-green-400">{volume}%</span>
  <span className="text-xs text-gray-400">100%</span>
</div>
```

**특징:**
- 그라데이션 배경으로 진행 표시
- 현재 값 강조 표시
- 오디오는 green, 비디오는 blue 사용

### 4. Timeline Track

```tsx
{/* 비디오 트랙 */}
<div className="bg-[#242424] rounded-lg p-3 border border-[#374151]">
  <div className="text-xs text-gray-400 mb-2 flex items-center gap-2">
    <div className="w-2 h-2 bg-blue-500 rounded-full"></div>
    Video Track
  </div>
  <div className="flex gap-2 overflow-x-auto pb-2">
    {videos.map((file, idx) => (
      <div
        key={idx}
        className="bg-gradient-to-r from-blue-600 to-blue-700 hover:from-blue-500 hover:to-blue-600 h-14 rounded px-3 py-2 text-xs truncate min-w-[120px] shadow-lg transition-all cursor-pointer border border-blue-500/30"
        title={file.name}
      >
        <div className="font-semibold truncate">{file.name}</div>
        <div className="text-blue-200 text-[10px] mt-1">Clip {idx + 1}</div>
      </div>
    ))}
  </div>
</div>
```

**특징:**
- 색상으로 트랙 구분 (blue = video, green = audio)
- 그라데이션 배경 (`from-blue-600 to-blue-700`)
- 수평 스크롤 (`overflow-x-auto`)
- 최소 너비 보장 (`min-w-[120px]`)

### 5. Button Styles

```tsx
// Primary Button
<button className="px-4 py-2 bg-blue-600 hover:bg-blue-700 rounded-lg transition-colors">
  New Project
</button>

// Success Button
<button className="px-4 py-2 bg-green-600 hover:bg-green-700 rounded-lg transition-colors flex items-center gap-2">
  <Download className="w-4 h-4" />
  Export MP4
</button>

// Icon Button (큰)
<button className="w-14 h-14 bg-blue-600 hover:bg-blue-700 disabled:bg-[#374151] disabled:cursor-not-allowed rounded-full flex items-center justify-center transition-all shadow-lg hover:shadow-blue-500/50">
  {isPlaying ? <Pause className="w-7 h-7" /> : <Play className="w-7 h-7 ml-1" />}
</button>
```

**특징:**
- 모든 버튼에 `transition-colors`
- Disabled 상태 스타일링
- 아이콘 + 텍스트 조합 (`flex items-center gap-2`)
- 그림자 효과 (`shadow-lg`, `hover:shadow-blue-500/50`)

## 레이아웃 패턴

### Sidebar Layout

```tsx
<div className="flex h-[calc(100vh-73px)]">
  {/* 사이드바 - 고정 너비 */}
  <aside className="w-72 bg-[#242424] border-r border-[#374151] p-4 overflow-y-auto">
    {/* 콘텐츠 */}
  </aside>

  {/* 메인 - 남은 공간 */}
  <main className="flex-1 flex flex-col">
    {/* 프리뷰 */}
    <div className="flex-1 bg-black flex items-center justify-center">
      {/* ... */}
    </div>

    {/* 컨트롤 */}
    <div className="bg-[#242424] border-t border-[#374151] p-6">
      {/* ... */}
    </div>

    {/* 타임라인 */}
    <div className="bg-[#1a1a1a] border-t border-[#374151] p-4 h-56">
      {/* ... */}
    </div>
  </main>
</div>
```

**특징:**
- `calc()` 함수로 헤더 높이 제외
- Flexbox로 유연한 레이아웃
- 고정 높이 (`h-56`) vs 유연 높이 (`flex-1`)

### Section Header

```tsx
<h3 className="text-sm font-semibold text-gray-400 mb-3 flex items-center gap-2">
  <div className="w-1 h-4 bg-blue-500 rounded"></div>
  VIDEO CLIPS
</h3>
```

**특징:**
- 작은 색상 바로 시각적 구분
- 대문자 + 작은 폰트
- 일관된 간격 (`mb-3`)

## 애니메이션 패턴

### Transition

```tsx
// 기본
className="transition-colors"

// All properties
className="transition-all"

// 커스텀 duration
className="transition-colors duration-300"
```

### Pulse (로딩)

```tsx
<div className="animate-pulse">
  <Upload className="w-20 h-20 mx-auto mb-4 opacity-30" />
  <p>업로드된 비디오가 없습니다</p>
</div>
```

### Glow Effect

```tsx
<div className="relative">
  <Play className="w-32 h-32 mx-auto text-blue-500" />
  <div className="absolute inset-0 bg-blue-500 opacity-20 blur-3xl"></div>
</div>
```

## 반응형 패턴

### Mobile First

```tsx
// 모바일: 세로 스택
<div className="flex flex-col lg:flex-row">

// 작은 화면: 숨김
<div className="hidden md:block">

// 타블렛: 2열, 데스크톱: 3열
<div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
```

### 사이드바 반응형

```tsx
// 데스크톱: 고정 사이드바
// 모바일: Drawer 또는 하단 시트
<aside className="w-72 lg:block hidden">

// 모바일 토글 버튼
<button className="lg:hidden">
  <Menu />
</button>
```

## 접근성 패턴

### ARIA 속성

```tsx
// 슬라이더
<input
  type="range"
  aria-label="Volume"
  aria-valuemin={0}
  aria-valuemax={100}
  aria-valuenow={volume}
/>

// 버튼 상태
<button
  aria-label={isPlaying ? "Pause" : "Play"}
  aria-pressed={isPlaying}
>
```

### 키보드 네비게이션

```tsx
// 포커스 표시
className="focus:outline-none focus:ring-2 focus:ring-blue-500"

// Tab 순서
tabIndex={0}
```

## 에러 상태

```tsx
// 빈 상태
{videos.length === 0 && (
  <p className="text-xs text-gray-500 text-center py-2">
    No videos uploaded
  </p>
)}

// 에러 메시지
<div className="bg-red-500/10 border border-red-500/30 rounded-lg p-3">
  <p className="text-red-400 text-sm">Failed to load video</p>
</div>

// 경고
<div className="bg-yellow-500/10 border border-yellow-500/30 rounded-lg p-3">
  <p className="text-yellow-400 text-sm">Large file size may cause lag</p>
</div>
```

## 성능 고려사항

### 이미지 최적화
```tsx
// next/image 사용
import Image from 'next/image';

<Image
  src="/thumbnail.jpg"
  width={120}
  height={68}
  alt="Video thumbnail"
/>
```

### 가상 스크롤
```tsx
// 클립이 많을 때
import { FixedSizeList } from 'react-window';

<FixedSizeList
  height={400}
  itemCount={videos.length}
  itemSize={60}
>
  {({ index, style }) => (
    <VideoClip file={videos[index]} style={style} />
  )}
</FixedSizeList>
```

## 참고 자료

- [Tailwind CSS](https://tailwindcss.com/docs)
- [Lucide Icons](https://lucide.dev)
- [React Aria](https://react-spectrum.adobe.com/react-aria/)
