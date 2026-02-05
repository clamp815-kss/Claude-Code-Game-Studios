import { useState, useCallback } from 'react';
import { exportVideos, downloadBlob, ExportOptions, ExportQuality, ExportResolution } from '@/lib/ffmpeg';

export interface ExportState {
  isExporting: boolean;
  progress: number;
  error: string | null;
}

/**
 * 비디오 Export 기능을 관리하는 커스텀 훅
 */
export function useExport() {
  const [state, setState] = useState<ExportState>({
    isExporting: false,
    progress: 0,
    error: null,
  });

  /**
   * 비디오를 Export하고 다운로드합니다.
   */
  const exportAndDownload = useCallback(
    async (
      files: File[],
      options: ExportOptions
    ): Promise<void> => {
      if (files.length === 0) {
        setState((prev) => ({
          ...prev,
          error: '병합할 비디오가 없습니다.',
        }));
        return;
      }

      setState({
        isExporting: true,
        progress: 0,
        error: null,
      });

      try {
        const blob = await exportVideos(
          files,
          options,
          (progress) => {
            setState((prev) => ({
              ...prev,
              progress,
            }));
          }
        );

        // 파일명 생성
        const timestamp = new Date().toISOString().replace(/[:.]/g, '-').slice(0, -5);
        const filename = options.filename || `video-export-${timestamp}.mp4`;

        // 다운로드
        downloadBlob(blob, filename);

        setState({
          isExporting: false,
          progress: 100,
          error: null,
        });
      } catch (error) {
        const errorMessage = error instanceof Error ? error.message : '비디오 Export 실패';
        console.error('[Export Error]', error);
        setState({
          isExporting: false,
          progress: 0,
          error: errorMessage,
        });
        throw error;
      }
    },
    []
  );

  /**
   * Export 상태를 초기화합니다.
   */
  const reset = useCallback(() => {
    setState({
      isExporting: false,
      progress: 0,
      error: null,
    });
  }, []);

  return {
    state,
    exportAndDownload,
    reset,
  };
}

/**
 * 파일 크기를 추정합니다 (간단한 추정).
 */
export function estimateFileSize(
  files: File[],
  quality: ExportQuality,
  resolution: ExportResolution
): string {
  if (files.length === 0) return '0 MB';

  const totalSize = files.reduce((sum, file) => sum + file.size, 0);

  // 해상도 감소 비율
  let resolutionFactor = 1.0;
  switch (resolution) {
    case '720p':
      resolutionFactor = 0.5;
      break;
    case '480p':
      resolutionFactor = 0.3;
      break;
    case '1080p':
    case 'original':
    default:
      resolutionFactor = 1.0;
  }

  // 품질 비율
  let qualityFactor = 1.0;
  switch (quality) {
    case 'high':
      qualityFactor = 1.2;
      break;
    case 'medium':
      qualityFactor = 0.8;
      break;
    case 'low':
      qualityFactor = 0.5;
      break;
  }

  const estimatedBytes = totalSize * resolutionFactor * qualityFactor;
  const estimatedMB = estimatedBytes / (1024 * 1024);

  if (estimatedMB < 1) {
    return `${(estimatedMB * 1024).toFixed(0)} KB`;
  } else if (estimatedMB < 1024) {
    return `${estimatedMB.toFixed(1)} MB`;
  } else {
    return `${(estimatedMB / 1024).toFixed(2)} GB`;
  }
}
