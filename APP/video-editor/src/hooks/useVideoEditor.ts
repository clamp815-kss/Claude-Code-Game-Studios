import { useState, useCallback } from 'react';
import { trimVideo } from '@/lib/ffmpeg';

export interface TimeRange {
  start: number;
  end: number;
}

export interface VideoClip {
  id: string;
  file: File;
  startTime: number;
  endTime: number;
  duration: number;
  originalFile?: File; // 원본 파일 (분할 전)
}

export interface EditorState {
  inPoint: number | null;
  outPoint: number | null;
  selectedClipId: string | null;
  clips: VideoClip[];
  isProcessing: boolean;
  processingProgress: number;
}

/**
 * 비디오 편집 (자르기/분할) 기능을 관리하는 커스텀 훅
 */
export function useVideoEditor() {
  const [state, setState] = useState<EditorState>({
    inPoint: null,
    outPoint: null,
    selectedClipId: null,
    clips: [],
    isProcessing: false,
    processingProgress: 0,
  });

  // In 포인트 설정
  const setInPoint = useCallback((time: number) => {
    setState((prev) => ({ ...prev, inPoint: time }));
  }, []);

  // Out 포인트 설정
  const setOutPoint = useCallback((time: number) => {
    setState((prev) => ({ ...prev, outPoint: time }));
  }, []);

  // In/Out 포인트 초기화
  const clearPoints = useCallback(() => {
    setState((prev) => ({ ...prev, inPoint: null, outPoint: null }));
  }, []);

  // 클립 선택
  const selectClip = useCallback((clipId: string) => {
    setState((prev) => ({ ...prev, selectedClipId: clipId }));
  }, []);

  // 비디오 파일에서 클립 생성
  const createClipsFromFiles = useCallback((files: File[]) => {
    const newClips: VideoClip[] = files.map((file, index) => ({
      id: `clip-${Date.now()}-${index}`,
      file,
      startTime: 0,
      endTime: 0, // duration은 비디오 로드 후 설정
      duration: 0,
      originalFile: file,
    }));
    setState((prev) => ({ ...prev, clips: newClips }));
    return newClips;
  }, []);

  // 클립 업데이트 (duration 설정 등)
  const updateClip = useCallback((clipId: string, updates: Partial<VideoClip>) => {
    setState((prev) => ({
      ...prev,
      clips: prev.clips.map((clip) =>
        clip.id === clipId ? { ...clip, ...updates } : clip
      ),
    }));
  }, []);

  // 비디오 자르기 (In/Out 포인트 기준)
  const trimCurrentClip = useCallback(
    async (currentTime: number, duration: number): Promise<{ file: File; blob: Blob } | null> => {
      const { selectedClipId, clips, inPoint, outPoint } = state;

      if (!selectedClipId) {
        throw new Error('선택된 클립이 없습니다.');
      }

      const clip = clips.find((c) => c.id === selectedClipId);
      if (!clip) {
        throw new Error('클립을 찾을 수 없습니다.');
      }

      // In/Out 포인트 검증
      const start = inPoint ?? 0;
      const end = outPoint ?? duration;

      if (start >= end) {
        throw new Error('시작 지점이 종료 지점보다 뒤에 있습니다.');
      }

      setState((prev) => ({ ...prev, isProcessing: true, processingProgress: 0 }));

      try {
        const blob = await trimVideo(
          clip.file,
          start,
          end,
          (progress) => {
            setState((prev) => ({ ...prev, processingProgress: progress }));
          }
        );

        // Blob을 File로 변환
        const trimmedFile = new File(
          [blob],
          `${clip.file.name.replace(/\.[^/.]+$/, '')}_trimmed.mp4`,
          { type: 'video/mp4' }
        );

        setState((prev) => ({
          ...prev,
          isProcessing: false,
          processingProgress: 0,
        }));

        return { file: trimmedFile, blob };
      } catch (error) {
        setState((prev) => ({
          ...prev,
          isProcessing: false,
          processingProgress: 0,
        }));
        throw error;
      }
    },
    [state]
  );

  // 현재 재생 위치에서 클립 분할
  const splitClipAtTime = useCallback(
    async (currentTime: number, duration: number): Promise<{ before: File; after: File } | null> => {
      const { selectedClipId, clips } = state;

      if (!selectedClipId) {
        throw new Error('선택된 클립이 없습니다.');
      }

      const clip = clips.find((c) => c.id === selectedClipId);
      if (!clip) {
        throw new Error('클립을 찾을 수 없습니다.');
      }

      if (currentTime <= 0 || currentTime >= duration) {
        throw new Error('유효하지 않은 분할 지점입니다.');
      }

      setState((prev) => ({ ...prev, isProcessing: true, processingProgress: 0 }));

      try {
        // 첫 번째 부분 (0 ~ currentTime)
        const beforeBlob = await trimVideo(
          clip.file,
          0,
          currentTime,
          (progress) => {
            setState((prev) => ({ ...prev, processingProgress: progress * 0.5 }));
          }
        );

        // 두 번째 부분 (currentTime ~ end)
        const afterBlob = await trimVideo(
          clip.file,
          currentTime,
          duration,
          (progress) => {
            setState((prev) => ({ ...prev, processingProgress: 50 + progress * 0.5 }));
          }
        );

        // Blob을 File로 변환
        const beforeFile = new File(
          [beforeBlob],
          `${clip.file.name.replace(/\.[^/.]+$/, '')}_part1.mp4`,
          { type: 'video/mp4' }
        );

        const afterFile = new File(
          [afterBlob],
          `${clip.file.name.replace(/\.[^/.]+$/, '')}_part2.mp4`,
          { type: 'video/mp4' }
        );

        setState((prev) => ({
          ...prev,
          isProcessing: false,
          processingProgress: 0,
        }));

        return { before: beforeFile, after: afterFile };
      } catch (error) {
        setState((prev) => ({
          ...prev,
          isProcessing: false,
          processingProgress: 0,
        }));
        throw error;
      }
    },
    [state]
  );

  // 클립 삭제
  const removeClip = useCallback((clipId: string) => {
    setState((prev) => ({
      ...prev,
      clips: prev.clips.filter((c) => c.id !== clipId),
      selectedClipId: prev.selectedClipId === clipId ? null : prev.selectedClipId,
    }));
  }, []);

  // 클립 추가
  const addClip = useCallback((clip: VideoClip) => {
    setState((prev) => ({
      ...prev,
      clips: [...prev.clips, clip],
    }));
  }, []);

  return {
    state,
    actions: {
      setInPoint,
      setOutPoint,
      clearPoints,
      selectClip,
      createClipsFromFiles,
      updateClip,
      trimCurrentClip,
      splitClipAtTime,
      removeClip,
      addClip,
    },
  };
}
