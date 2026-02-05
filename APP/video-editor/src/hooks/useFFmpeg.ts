import { useState, useEffect, useCallback } from 'react';
import { loadFFmpeg, isFFmpegLoaded } from '@/lib/ffmpeg';

export type FFmpegStatus = 'idle' | 'loading' | 'loaded' | 'error';

/**
 * FFmpeg.wasm을 관리하는 커스텀 훅
 */
export function useFFmpeg() {
  const [status, setStatus] = useState<FFmpegStatus>('idle');
  const [loadProgress, setLoadProgress] = useState(0);
  const [error, setError] = useState<Error | null>(null);

  // FFmpeg 로드
  const load = useCallback(async () => {
    if (isFFmpegLoaded()) {
      setStatus('loaded');
      return;
    }

    setStatus('loading');
    setError(null);

    try {
      await loadFFmpeg((progress) => {
        setLoadProgress(progress);
      });
      setStatus('loaded');
      setLoadProgress(100);
    } catch (err) {
      const error = err instanceof Error ? err : new Error('Failed to load FFmpeg');
      setError(error);
      setStatus('error');
      console.error('FFmpeg loading error:', error);
    }
  }, []);

  // 컴포넌트 마운트 시 자동 로드
  useEffect(() => {
    if (status === 'idle') {
      load();
    }
    // load 함수는 useCallback으로 메모이제이션되어 있지만
    // 의존성에서 제거하여 마운트 시 한 번만 실행되도록 함
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [status]);

  return {
    status,
    loadProgress,
    error,
    isLoaded: status === 'loaded',
    isLoading: status === 'loading',
    isError: status === 'error',
    load,
  };
}
