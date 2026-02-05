import { FFmpeg } from '@ffmpeg/ffmpeg';
import { toBlobURL, fetchFile } from '@ffmpeg/util';

let ffmpegInstance: FFmpeg | null = null;
let isLoading = false;
let isLoaded = false;

/**
 * FFmpeg.wasm 인스턴스를 초기화하고 로드합니다.
 * 싱글톤 패턴으로 하나의 인스턴스만 유지합니다.
 */
export async function loadFFmpeg(
  onProgress?: (progress: number) => void
): Promise<FFmpeg> {
  // 이미 로드된 경우 기존 인스턴스 반환
  if (isLoaded && ffmpegInstance) {
    return ffmpegInstance;
  }

  // 로딩 중인 경우 대기
  if (isLoading) {
    return new Promise((resolve) => {
      const checkInterval = setInterval(() => {
        if (isLoaded && ffmpegInstance) {
          clearInterval(checkInterval);
          resolve(ffmpegInstance);
        }
      }, 100);
    });
  }

  isLoading = true;

  try {
    if (!ffmpegInstance) {
      ffmpegInstance = new FFmpeg();

      // 로딩 진행률 리스너
      ffmpegInstance.on('log', ({ message }) => {
        console.log('[FFmpeg]', message);
      });

      // 처리 진행률 리스너
      ffmpegInstance.on('progress', ({ progress }) => {
        if (onProgress) {
          onProgress(progress * 100);
        }
      });
    }

    // CDN에서 FFmpeg 코어 파일 로드
    const baseURL = 'https://unpkg.com/@ffmpeg/core@0.12.10/dist/umd';
    await ffmpegInstance.load({
      coreURL: await toBlobURL(`${baseURL}/ffmpeg-core.js`, 'text/javascript'),
      wasmURL: await toBlobURL(`${baseURL}/ffmpeg-core.wasm`, 'application/wasm'),
    });

    isLoaded = true;
    isLoading = false;
    console.log('[FFmpeg] Loaded successfully');
    return ffmpegInstance;
  } catch (error) {
    isLoading = false;
    console.error('[FFmpeg] Failed to load:', error);
    throw error;
  }
}

/**
 * FFmpeg 인스턴스를 반환합니다.
 * 로드되지 않은 경우 null을 반환합니다.
 */
export function getFFmpeg(): FFmpeg | null {
  return ffmpegInstance;
}

/**
 * FFmpeg 로딩 상태를 확인합니다.
 */
export function isFFmpegLoaded(): boolean {
  return isLoaded;
}

/**
 * 비디오 파일의 메타데이터(duration 등)를 추출합니다.
 */
export async function getVideoMetadata(file: File): Promise<{
  duration: number;
  width: number;
  height: number;
}> {
  const ffmpeg = await loadFFmpeg();
  const inputFileName = 'input.mp4';

  try {
    // 파일을 FFmpeg 가상 파일시스템에 작성
    await ffmpeg.writeFile(inputFileName, await fetchFile(file));

    // ffprobe 대신 ffmpeg로 메타데이터 추출
    // 실제로는 더 정확한 방법이 필요하지만, 여기서는 간단히 처리
    return {
      duration: 0, // 실제 구현 필요
      width: 1920,
      height: 1080,
    };
  } catch (error) {
    console.error('[FFmpeg] Failed to get metadata:', error);
    throw error;
  } finally {
    // 임시 파일 정리
    try {
      await ffmpeg.deleteFile(inputFileName);
    } catch {
      // 파일 삭제 실패 시 무시
    }
  }
}

/**
 * 여러 비디오를 하나로 연결합니다.
 */
export async function concatenateVideos(
  files: File[],
  onProgress?: (progress: number) => void
): Promise<Blob> {
  const ffmpeg = await loadFFmpeg(onProgress);

  try {
    // 모든 파일을 FFmpeg 파일시스템에 작성
    const inputFiles: string[] = [];
    for (let i = 0; i < files.length; i++) {
      const fileName = `input${i}.mp4`;
      await ffmpeg.writeFile(fileName, await fetchFile(files[i]));
      inputFiles.push(fileName);
    }

    // concat 리스트 파일 생성
    const listContent = inputFiles.map((f) => `file '${f}'`).join('\n');
    await ffmpeg.writeFile('concat_list.txt', listContent);

    // 비디오 연결 실행
    await ffmpeg.exec([
      '-f',
      'concat',
      '-safe',
      '0',
      '-i',
      'concat_list.txt',
      '-c',
      'copy',
      'output.mp4',
    ]);

    // 결과 파일 읽기
    const data = await ffmpeg.readFile('output.mp4');
    const uint8Array = data instanceof Uint8Array ? data : new Uint8Array(0);
    const blob = new Blob([uint8Array as BlobPart], { type: 'video/mp4' });

    // 임시 파일 정리
    await ffmpeg.deleteFile('concat_list.txt');
    await ffmpeg.deleteFile('output.mp4');
    for (const fileName of inputFiles) {
      await ffmpeg.deleteFile(fileName);
    }

    return blob;
  } catch (error) {
    console.error('[FFmpeg] Failed to concatenate videos:', error);
    throw error;
  }
}

/**
 * 비디오에 오디오를 합성합니다.
 */
export async function mergeVideoWithAudio(
  videoFile: File,
  audioFile: File,
  onProgress?: (progress: number) => void
): Promise<Blob> {
  const ffmpeg = await loadFFmpeg(onProgress);

  try {
    // 파일 작성
    await ffmpeg.writeFile('video.mp4', await fetchFile(videoFile));
    await ffmpeg.writeFile('audio.mp3', await fetchFile(audioFile));

    // 비디오 + 오디오 합성
    await ffmpeg.exec([
      '-i',
      'video.mp4',
      '-i',
      'audio.mp3',
      '-c:v',
      'copy',
      '-c:a',
      'aac',
      '-strict',
      'experimental',
      'output.mp4',
    ]);

    // 결과 파일 읽기
    const data = await ffmpeg.readFile('output.mp4');
    const uint8Array = data instanceof Uint8Array ? data : new Uint8Array(0);
    const blob = new Blob([uint8Array as BlobPart], { type: 'video/mp4' });

    // 임시 파일 정리
    await ffmpeg.deleteFile('video.mp4');
    await ffmpeg.deleteFile('audio.mp3');
    await ffmpeg.deleteFile('output.mp4');

    return blob;
  } catch (error) {
    console.error('[FFmpeg] Failed to merge video with audio:', error);
    throw error;
  }
}

/**
 * 비디오를 특정 해상도로 리사이즈합니다.
 */
export async function resizeVideo(
  file: File,
  width: number,
  height: number,
  onProgress?: (progress: number) => void
): Promise<Blob> {
  const ffmpeg = await loadFFmpeg(onProgress);

  try {
    await ffmpeg.writeFile('input.mp4', await fetchFile(file));

    await ffmpeg.exec([
      '-i',
      'input.mp4',
      '-vf',
      `scale=${width}:${height}`,
      '-c:a',
      'copy',
      'output.mp4',
    ]);

    const data = await ffmpeg.readFile('output.mp4');
    const uint8Array = data instanceof Uint8Array ? data : new Uint8Array(0);
    const blob = new Blob([uint8Array as BlobPart], { type: 'video/mp4' });

    await ffmpeg.deleteFile('input.mp4');
    await ffmpeg.deleteFile('output.mp4');

    return blob;
  } catch (error) {
    console.error('[FFmpeg] Failed to resize video:', error);
    throw error;
  }
}

/**
 * 비디오의 특정 구간을 자릅니다.
 */
export async function trimVideo(
  file: File,
  startTime: number,
  endTime: number,
  onProgress?: (progress: number) => void
): Promise<Blob> {
  const ffmpeg = await loadFFmpeg(onProgress);

  try {
    await ffmpeg.writeFile('input.mp4', await fetchFile(file));

    const duration = endTime - startTime;
    await ffmpeg.exec([
      '-i',
      'input.mp4',
      '-ss',
      startTime.toString(),
      '-t',
      duration.toString(),
      '-c',
      'copy',
      'output.mp4',
    ]);

    const data = await ffmpeg.readFile('output.mp4');
    const uint8Array = data instanceof Uint8Array ? data : new Uint8Array(0);
    const blob = new Blob([uint8Array as BlobPart], { type: 'video/mp4' });

    await ffmpeg.deleteFile('input.mp4');
    await ffmpeg.deleteFile('output.mp4');

    return blob;
  } catch (error) {
    console.error('[FFmpeg] Failed to trim video:', error);
    throw error;
  }
}

/**
 * Export 설정 타입
 */
export type ExportQuality = 'high' | 'medium' | 'low';
export type ExportResolution = 'original' | '1080p' | '720p' | '480p';

export interface ExportOptions {
  resolution: ExportResolution;
  quality: ExportQuality;
  filename?: string;
}

/**
 * 해상도를 FFmpeg 스케일 파라미터로 변환
 */
function getScaleParams(resolution: ExportResolution): string | null {
  switch (resolution) {
    case '1080p':
      return 'scale=1920:1080:force_original_aspect_ratio=decrease';
    case '720p':
      return 'scale=1280:720:force_original_aspect_ratio=decrease';
    case '480p':
      return 'scale=854:480:force_original_aspect_ratio=decrease';
    case 'original':
    default:
      return null;
  }
}

/**
 * 품질을 FFmpeg CRF 값으로 변환
 */
function getCRFValue(quality: ExportQuality): string {
  switch (quality) {
    case 'high':
      return '18'; // 고품질
    case 'medium':
      return '23'; // 중간
    case 'low':
      return '28'; // 저용량
    default:
      return '23';
  }
}

/**
 * 여러 비디오를 병합하고 설정에 맞게 Export합니다.
 */
export async function exportVideos(
  files: File[],
  options: ExportOptions,
  onProgress?: (progress: number) => void
): Promise<Blob> {
  if (files.length === 0) {
    throw new Error('병합할 비디오가 없습니다.');
  }

  const ffmpeg = await loadFFmpeg(onProgress);

  try {
    // 단일 파일인 경우
    if (files.length === 1) {
      await ffmpeg.writeFile('input.mp4', await fetchFile(files[0]));

      const scaleParam = getScaleParams(options.resolution);
      const crfValue = getCRFValue(options.quality);

      const args = ['-i', 'input.mp4'];

      if (scaleParam) {
        args.push('-vf', scaleParam);
      }

      args.push(
        '-c:v', 'libx264',
        '-crf', crfValue,
        '-preset', 'medium',
        '-c:a', 'aac',
        '-b:a', '128k',
        'output.mp4'
      );

      await ffmpeg.exec(args);

      const data = await ffmpeg.readFile('output.mp4');
      const uint8Array = data instanceof Uint8Array ? data : new Uint8Array(0);
      const blob = new Blob([uint8Array as BlobPart], { type: 'video/mp4' });

      await ffmpeg.deleteFile('input.mp4');
      await ffmpeg.deleteFile('output.mp4');

      return blob;
    }

    // 여러 파일 병합
    const inputFiles: string[] = [];
    for (let i = 0; i < files.length; i++) {
      const fileName = `input${i}.mp4`;
      await ffmpeg.writeFile(fileName, await fetchFile(files[i]));
      inputFiles.push(fileName);
    }

    // concat 리스트 파일 생성
    const listContent = inputFiles.map((f) => `file '${f}'`).join('\n');
    await ffmpeg.writeFile('concat_list.txt', listContent);

    // 병합 + 인코딩
    const scaleParam = getScaleParams(options.resolution);
    const crfValue = getCRFValue(options.quality);

    const args = [
      '-f', 'concat',
      '-safe', '0',
      '-i', 'concat_list.txt'
    ];

    if (scaleParam) {
      args.push('-vf', scaleParam);
    }

    args.push(
      '-c:v', 'libx264',
      '-crf', crfValue,
      '-preset', 'medium',
      '-c:a', 'aac',
      '-b:a', '128k',
      'output.mp4'
    );

    await ffmpeg.exec(args);

    // 결과 파일 읽기
    const data = await ffmpeg.readFile('output.mp4');
    const uint8Array = data instanceof Uint8Array ? data : new Uint8Array(0);
    const blob = new Blob([uint8Array as BlobPart], { type: 'video/mp4' });

    // 임시 파일 정리
    await ffmpeg.deleteFile('concat_list.txt');
    await ffmpeg.deleteFile('output.mp4');
    for (const fileName of inputFiles) {
      await ffmpeg.deleteFile(fileName);
    }

    return blob;
  } catch (error) {
    console.error('[FFmpeg] Failed to export videos:', error);
    throw error;
  }
}

/**
 * Blob을 다운로드합니다.
 */
export function downloadBlob(blob: Blob, filename: string): void {
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  document.body.removeChild(a);
  URL.revokeObjectURL(url);
}
