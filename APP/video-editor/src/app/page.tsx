'use client';

import { useState, useEffect, useCallback } from 'react';
import { Upload, Play, Pause, Download, Music, Scissors, Volume2, Loader2, Split, ZoomIn, X, FileVideo, Settings } from 'lucide-react';
import { useFFmpeg } from '@/hooks/useFFmpeg';
import { useVideoPlayer } from '@/hooks/useVideoPlayer';
import { useVideoEditor } from '@/hooks/useVideoEditor';
import { useExport, estimateFileSize } from '@/hooks/useExport';
import type { ExportQuality, ExportResolution } from '@/lib/ffmpeg';

export default function VideoEditor() {
  const [videoFiles, setVideoFiles] = useState<File[]>([]);
  const [audioFiles, setAudioFiles] = useState<File[]>([]);
  const [volume, setVolume] = useState(80);
  const [currentVideoIndex, setCurrentVideoIndex] = useState(0);
  const [showTrimDialog, setShowTrimDialog] = useState(false);
  const [showSplitConfirm, setShowSplitConfirm] = useState(false);
  const [showExportDialog, setShowExportDialog] = useState(false);

  // Export 설정
  const [exportFilename, setExportFilename] = useState('');
  const [exportResolution, setExportResolution] = useState<ExportResolution>('original');
  const [exportQuality, setExportQuality] = useState<ExportQuality>('medium');

  // FFmpeg 훅
  const { status: ffmpegStatus, loadProgress, isLoaded: isFFmpegLoaded } = useFFmpeg();

  // 비디오 플레이어 훅
  const { videoRef, state: playerState, actions: playerActions } = useVideoPlayer();

  // 비디오 에디터 훅
  const { state: editorState, actions: editorActions } = useVideoEditor();

  // Export 훅
  const { state: exportState, exportAndDownload, reset: resetExport } = useExport();

  const handleVideoUpload = (e: React.ChangeEvent<HTMLInputElement>) => {
    if (e.target.files) {
      const files = Array.from(e.target.files);
      setVideoFiles([...videoFiles, ...files]);
      // 에디터 클립도 생성
      editorActions.createClipsFromFiles([...videoFiles, ...files]);
    }
  };

  // 키보드 단축키
  useEffect(() => {
    const handleKeyPress = (e: KeyboardEvent) => {
      if (!playerState.isReady || videoFiles.length === 0) return;

      // I: In 포인트 설정
      if (e.key === 'i' || e.key === 'I') {
        editorActions.setInPoint(playerState.currentTime);
      }
      // O: Out 포인트 설정
      else if (e.key === 'o' || e.key === 'O') {
        editorActions.setOutPoint(playerState.currentTime);
      }
      // S: Split (분할)
      else if (e.key === 's' || e.key === 'S') {
        if (!editorState.isProcessing) {
          setShowSplitConfirm(true);
        }
      }
      // Space: 재생/일시정지
      else if (e.key === ' ') {
        e.preventDefault();
        playerActions.togglePlay();
      }
    };

    window.addEventListener('keydown', handleKeyPress);
    return () => window.removeEventListener('keydown', handleKeyPress);
    // editorActions와 playerActions는 객체이므로 의존성에서 제외
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [playerState.isReady, playerState.currentTime, videoFiles.length, editorState.isProcessing]);

  // 자르기 실행
  const handleTrim = useCallback(async () => {
    if (!playerState.isReady || editorState.inPoint === null || editorState.outPoint === null) {
      alert('In/Out 포인트를 설정해주세요.');
      return;
    }

    try {
      const result = await editorActions.trimCurrentClip(
        playerState.currentTime,
        playerState.duration
      );

      if (result) {
        // 자른 비디오를 파일 목록에 추가
        setVideoFiles([...videoFiles, result.file]);
        editorActions.clearPoints();
        setShowTrimDialog(false);
        alert('비디오가 성공적으로 잘렸습니다!');
      }
    } catch (error) {
      console.error('Trim error:', error);
      alert(error instanceof Error ? error.message : '비디오 자르기 실패');
    }
  }, [playerState, editorState, editorActions, videoFiles]);

  // 분할 실행
  const handleSplit = useCallback(async () => {
    if (!playerState.isReady || playerState.currentTime <= 0 || playerState.currentTime >= playerState.duration) {
      alert('유효한 분할 지점을 선택해주세요.');
      return;
    }

    setShowSplitConfirm(false);

    try {
      const result = await editorActions.splitClipAtTime(
        playerState.currentTime,
        playerState.duration
      );

      if (result) {
        // 원본 비디오를 제거하고 분할된 두 부분을 추가
        const newFiles = videoFiles.filter((_, i) => i !== currentVideoIndex);
        newFiles.splice(currentVideoIndex, 0, result.before, result.after);
        setVideoFiles(newFiles);
        setCurrentVideoIndex(currentVideoIndex); // 첫 번째 파트 선택
        alert('비디오가 성공적으로 분할되었습니다!');
      }
    } catch (error) {
      console.error('Split error:', error);
      alert(error instanceof Error ? error.message : '비디오 분할 실패');
    }
  }, [playerState, editorActions, videoFiles, currentVideoIndex]);

  // Export 실행
  const handleExport = useCallback(async () => {
    if (videoFiles.length === 0) {
      alert('Export할 비디오가 없습니다.');
      return;
    }

    try {
      await exportAndDownload(videoFiles, {
        resolution: exportResolution,
        quality: exportQuality,
        filename: exportFilename || undefined,
      });

      // 성공 시 다이얼로그 닫기
      setTimeout(() => {
        setShowExportDialog(false);
        resetExport();
        alert('비디오가 성공적으로 내보내기되었습니다!');
      }, 500);
    } catch (error) {
      console.error('Export error:', error);
      alert(error instanceof Error ? error.message : '비디오 Export 실패');
    }
  }, [videoFiles, exportResolution, exportQuality, exportFilename, exportAndDownload, resetExport]);

  // 비디오 파일이 변경되면 첫 번째 비디오를 로드
  useEffect(() => {
    if (videoFiles.length > 0 && currentVideoIndex < videoFiles.length) {
      const videoFile = videoFiles[currentVideoIndex];
      const videoUrl = URL.createObjectURL(videoFile);
      playerActions.loadVideo(videoUrl);

      // 현재 클립을 에디터에 선택
      if (editorState.clips[currentVideoIndex]) {
        editorActions.selectClip(editorState.clips[currentVideoIndex].id);
      }

      // 클린업: URL 해제
      return () => {
        URL.revokeObjectURL(videoUrl);
      };
    }
    // playerActions와 editorActions는 객체이므로 의존성에서 제외
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [videoFiles, currentVideoIndex, editorState.clips]);

  // 볼륨 변경 시 플레이어에 반영
  useEffect(() => {
    playerActions.setVolume(volume / 100);
    // playerActions는 객체이므로 의존성에서 제외
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [volume]);

  // 시간을 포맷하는 헬퍼 함수
  const formatTime = (seconds: number): string => {
    if (isNaN(seconds) || !isFinite(seconds)) return '00:00';
    const mins = Math.floor(seconds / 60);
    const secs = Math.floor(seconds % 60);
    return `${mins.toString().padStart(2, '0')}:${secs.toString().padStart(2, '0')}`;
  };

  const handleAudioUpload = (e: React.ChangeEvent<HTMLInputElement>) => {
    if (e.target.files) {
      const files = Array.from(e.target.files);
      setAudioFiles([...audioFiles, ...files]);
    }
  };

  const removeVideo = (index: number) => {
    setVideoFiles(videoFiles.filter((_, i) => i !== index));
  };

  const removeAudio = (index: number) => {
    setAudioFiles(audioFiles.filter((_, i) => i !== index));
  };

  return (
    <div className="min-h-screen bg-[#1a1a1a] text-white">
      {/* 헤더 */}
      <header className="bg-[#242424] border-b border-[#374151] px-6 py-4">
        <div className="flex items-center justify-between">
          <div className="flex items-center gap-3">
            <Scissors className="w-8 h-8 text-blue-500" />
            <h1 className="text-2xl font-bold">비디오 편집기 프로</h1>
            <span className="text-xs bg-blue-600 px-2 py-1 rounded">2026</span>
          </div>
          <div className="flex gap-2">
            <button
              onClick={() => setShowTrimDialog(true)}
              disabled={!playerState.isReady || videoFiles.length === 0 || editorState.isProcessing}
              className="px-4 py-2 bg-purple-600 hover:bg-purple-700 disabled:bg-gray-600 disabled:cursor-not-allowed rounded-lg transition-colors flex items-center gap-2"
              title="비디오 자르기 (In/Out 포인트)"
            >
              <Scissors className="w-4 h-4" />
              자르기
            </button>
            <button
              onClick={() => setShowSplitConfirm(true)}
              disabled={!playerState.isReady || videoFiles.length === 0 || editorState.isProcessing}
              className="px-4 py-2 bg-orange-600 hover:bg-orange-700 disabled:bg-gray-600 disabled:cursor-not-allowed rounded-lg transition-colors flex items-center gap-2"
              title="현재 위치에서 분할"
            >
              <Split className="w-4 h-4" />
              분할
            </button>
            <button className="px-4 py-2 bg-blue-600 hover:bg-blue-700 rounded-lg transition-colors">
              새 프로젝트
            </button>
            <button
              onClick={() => setShowExportDialog(true)}
              disabled={videoFiles.length === 0 || exportState.isExporting}
              className="px-4 py-2 bg-green-600 hover:bg-green-700 disabled:bg-gray-600 disabled:cursor-not-allowed rounded-lg transition-colors flex items-center gap-2"
            >
              <Download className="w-4 h-4" />
              MP4 내보내기
            </button>
          </div>
        </div>
      </header>

      <div className="flex h-[calc(100vh-73px)]">
        {/* 사이드바 */}
        <aside className="w-72 bg-[#242424] border-r border-[#374151] p-4 overflow-y-auto">
          <div className="space-y-6">
            {/* 비디오 섹션 */}
            <div>
              <h3 className="text-sm font-semibold text-gray-400 mb-3 flex items-center gap-2">
                <div className="w-1 h-4 bg-blue-500 rounded"></div>
                비디오 클립
              </h3>
              <label className="block">
                <input
                  type="file"
                  accept="video/*"
                  multiple
                  onChange={handleVideoUpload}
                  className="hidden"
                />
                <div className="border-2 border-dashed border-[#374151] rounded-lg p-4 cursor-pointer hover:border-blue-500 hover:bg-[#1a1a1a] transition-all text-center group">
                  <Upload className="w-8 h-8 mx-auto mb-2 text-gray-400 group-hover:text-blue-500 transition-colors" />
                  <p className="text-sm text-gray-400 group-hover:text-blue-400 transition-colors">비디오 업로드</p>
                  <p className="text-xs text-gray-500 mt-1">MP4, AVI, MOV</p>
                </div>
              </label>
              <div className="mt-3 space-y-2">
                {videoFiles.map((file, idx) => (
                  <div key={idx} className="bg-[#374151] hover:bg-[#4b5563] p-3 rounded group transition-colors">
                    <div className="flex items-center justify-between">
                      <div className="flex-1 truncate">
                        <p className="text-xs font-medium truncate">{file.name}</p>
                        <p className="text-xs text-gray-400">{(file.size / 1024 / 1024).toFixed(2)} MB</p>
                      </div>
                      <button
                        onClick={() => removeVideo(idx)}
                        className="opacity-0 group-hover:opacity-100 text-red-400 hover:text-red-300 text-xs transition-opacity"
                      >
                        삭제
                      </button>
                    </div>
                  </div>
                ))}
                {videoFiles.length === 0 && (
                  <p className="text-xs text-gray-500 text-center py-2">업로드된 비디오 없음</p>
                )}
              </div>
            </div>

            {/* 오디오 섹션 */}
            <div>
              <h3 className="text-sm font-semibold text-gray-400 mb-3 flex items-center gap-2">
                <div className="w-1 h-4 bg-green-500 rounded"></div>
                오디오 트랙
              </h3>
              <label className="block">
                <input
                  type="file"
                  accept="audio/*"
                  multiple
                  onChange={handleAudioUpload}
                  className="hidden"
                />
                <div className="border-2 border-dashed border-[#374151] rounded-lg p-4 cursor-pointer hover:border-green-500 hover:bg-[#1a1a1a] transition-all text-center group">
                  <Music className="w-8 h-8 mx-auto mb-2 text-gray-400 group-hover:text-green-500 transition-colors" />
                  <p className="text-sm text-gray-400 group-hover:text-green-400 transition-colors">오디오 업로드</p>
                  <p className="text-xs text-gray-500 mt-1">MP3, WAV, OGG</p>
                </div>
              </label>
              <div className="mt-3 space-y-2">
                {audioFiles.map((file, idx) => (
                  <div key={idx} className="bg-[#374151] hover:bg-[#4b5563] p-3 rounded group transition-colors">
                    <div className="flex items-center justify-between">
                      <div className="flex items-center gap-2 flex-1 truncate">
                        <Music className="w-4 h-4 text-green-500 flex-shrink-0" />
                        <div className="flex-1 truncate">
                          <p className="text-xs font-medium truncate">{file.name}</p>
                          <p className="text-xs text-gray-400">{(file.size / 1024 / 1024).toFixed(2)} MB</p>
                        </div>
                      </div>
                      <button
                        onClick={() => removeAudio(idx)}
                        className="opacity-0 group-hover:opacity-100 text-red-400 hover:text-red-300 text-xs transition-opacity"
                      >
                        삭제
                      </button>
                    </div>
                  </div>
                ))}
                {audioFiles.length === 0 && (
                  <p className="text-xs text-gray-500 text-center py-2">오디오 트랙 없음</p>
                )}
              </div>
            </div>

            {/* 볼륨 컨트롤 */}
            <div>
              <h3 className="text-sm font-semibold text-gray-400 mb-3 flex items-center gap-2">
                <Volume2 className="w-4 h-4" />
                볼륨
              </h3>
              <div className="bg-[#374151] p-4 rounded-lg">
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
              </div>
            </div>
          </div>
        </aside>

        {/* 메인 영역 */}
        <main className="flex-1 flex flex-col">
          {/* 비디오 프리뷰 */}
          <div className="flex-1 bg-black flex items-center justify-center relative">
            {videoFiles.length === 0 ? (
              <div className="text-center text-gray-500 animate-pulse">
                <Upload className="w-20 h-20 mx-auto mb-4 opacity-30" />
                <p className="text-2xl font-semibold">업로드된 비디오가 없습니다</p>
                <p className="text-sm mt-3 text-gray-600">왼쪽 사이드바에서 비디오를 업로드하세요</p>
              </div>
            ) : !isFFmpegLoaded ? (
              <div className="bg-[#242424] rounded-xl p-12 shadow-2xl border border-[#374151]">
                <div className="relative mb-6">
                  <Loader2 className="w-32 h-32 mx-auto text-blue-500 animate-spin" />
                  <div className="absolute inset-0 bg-blue-500 opacity-20 blur-3xl"></div>
                </div>
                <p className="text-2xl font-semibold mb-2">FFmpeg.wasm 로딩 중...</p>
                <div className="w-full bg-[#374151] rounded-full h-2 mt-4 overflow-hidden">
                  <div
                    className="bg-blue-500 h-full transition-all duration-300"
                    style={{ width: `${loadProgress}%` }}
                  ></div>
                </div>
                <p className="text-sm text-gray-400 mt-2">{Math.round(loadProgress)}%</p>
                <div className="space-y-2 mt-6">
                  <p className="text-sm text-gray-400">
                    📹 {videoFiles.length}개의 비디오 클립
                  </p>
                  {audioFiles.length > 0 && (
                    <p className="text-sm text-green-400">
                      🎵 {audioFiles.length}개의 오디오 트랙
                    </p>
                  )}
                </div>
              </div>
            ) : (
              <div className="relative w-full h-full flex items-center justify-center p-8">
                <video
                  ref={videoRef}
                  className="max-w-full max-h-full rounded-lg shadow-2xl"
                  style={{ maxHeight: 'calc(100% - 4rem)' }}
                />
                {!playerState.isReady && (
                  <div className="absolute inset-0 flex items-center justify-center bg-black bg-opacity-50">
                    <Loader2 className="w-16 h-16 text-blue-500 animate-spin" />
                  </div>
                )}
                {/* 비디오 정보 오버레이 */}
                <div className="absolute top-4 left-4 bg-black bg-opacity-75 px-4 py-2 rounded-lg">
                  <p className="text-xs text-gray-300">
                    {videoFiles[currentVideoIndex]?.name}
                  </p>
                  <p className="text-xs text-gray-500 mt-1">
                    클립 {currentVideoIndex + 1} / {videoFiles.length}
                  </p>
                </div>
              </div>
            )}
          </div>

          {/* 컨트롤 패널 */}
          <div className="bg-[#242424] border-t border-[#374151] p-6">
            {/* In/Out 포인트 컨트롤 */}
            <div className="flex items-center justify-center gap-4 mb-4">
              <button
                onClick={() => editorActions.setInPoint(playerState.currentTime)}
                disabled={videoFiles.length === 0 || !playerState.isReady || editorState.isProcessing}
                className="px-3 py-1.5 bg-green-600 hover:bg-green-700 disabled:bg-gray-600 disabled:cursor-not-allowed rounded text-xs transition-colors flex items-center gap-1"
                title="In 포인트 설정 (I)"
              >
                <ZoomIn className="w-3 h-3" />
                In: {editorState.inPoint !== null ? formatTime(editorState.inPoint) : '--:--'}
              </button>
              <button
                onClick={() => editorActions.setOutPoint(playerState.currentTime)}
                disabled={videoFiles.length === 0 || !playerState.isReady || editorState.isProcessing}
                className="px-3 py-1.5 bg-red-600 hover:bg-red-700 disabled:bg-gray-600 disabled:cursor-not-allowed rounded text-xs transition-colors flex items-center gap-1"
                title="Out 포인트 설정 (O)"
              >
                <ZoomIn className="w-3 h-3" />
                Out: {editorState.outPoint !== null ? formatTime(editorState.outPoint) : '--:--'}
              </button>
              <button
                onClick={editorActions.clearPoints}
                disabled={editorState.inPoint === null && editorState.outPoint === null}
                className="px-3 py-1.5 bg-gray-600 hover:bg-gray-700 disabled:bg-gray-700 disabled:cursor-not-allowed rounded text-xs transition-colors"
                title="포인트 초기화"
              >
                초기화
              </button>
              <div className="flex-1"></div>
              <div className="text-xs text-gray-400">
                단축키: I (In), O (Out), S (분할), Space (재생/정지)
              </div>
            </div>

            <div className="flex items-center justify-center gap-6">
              <button
                onClick={playerActions.togglePlay}
                disabled={videoFiles.length === 0 || !playerState.isReady}
                className="w-14 h-14 bg-blue-600 hover:bg-blue-700 disabled:bg-[#374151] disabled:cursor-not-allowed rounded-full flex items-center justify-center transition-all shadow-lg hover:shadow-blue-500/50"
              >
                {playerState.isPlaying ? (
                  <Pause className="w-7 h-7" />
                ) : (
                  <Play className="w-7 h-7 ml-1" />
                )}
              </button>
              <div className="flex-1 max-w-3xl relative">
                <input
                  type="range"
                  min="0"
                  max={playerState.duration || 100}
                  value={playerState.currentTime}
                  onChange={(e) => playerActions.seekTo(Number(e.target.value))}
                  disabled={videoFiles.length === 0 || !playerState.isReady}
                  className="w-full h-2 bg-[#374151] rounded-lg appearance-none cursor-pointer disabled:cursor-not-allowed relative z-10"
                  style={{
                    background: playerState.duration
                      ? `linear-gradient(to right, #3b82f6 0%, #3b82f6 ${(playerState.currentTime / playerState.duration) * 100}%, #374151 ${(playerState.currentTime / playerState.duration) * 100}%, #374151 100%)`
                      : '#374151'
                  }}
                />
                {/* In/Out 포인트 마커 */}
                {playerState.duration > 0 && (
                  <>
                    {editorState.inPoint !== null && (
                      <div
                        className="absolute top-0 w-1 h-2 bg-green-500 rounded-full"
                        style={{
                          left: `${(editorState.inPoint / playerState.duration) * 100}%`,
                          transform: 'translateX(-50%)',
                        }}
                      />
                    )}
                    {editorState.outPoint !== null && (
                      <div
                        className="absolute top-0 w-1 h-2 bg-red-500 rounded-full"
                        style={{
                          left: `${(editorState.outPoint / playerState.duration) * 100}%`,
                          transform: 'translateX(-50%)',
                        }}
                      />
                    )}
                    {/* 선택 구간 하이라이트 */}
                    {editorState.inPoint !== null && editorState.outPoint !== null && (
                      <div
                        className="absolute top-0 h-2 bg-yellow-500 opacity-30 rounded-lg pointer-events-none"
                        style={{
                          left: `${(editorState.inPoint / playerState.duration) * 100}%`,
                          width: `${((editorState.outPoint - editorState.inPoint) / playerState.duration) * 100}%`,
                        }}
                      />
                    )}
                  </>
                )}
              </div>
              <span className="text-sm text-gray-400 w-32 text-right font-mono">
                {formatTime(playerState.currentTime)} / {formatTime(playerState.duration)}
              </span>
            </div>
          </div>

          {/* 타임라인 */}
          <div className="bg-[#1a1a1a] border-t border-[#374151] p-4 h-56 overflow-y-auto">
            <div className="space-y-3">
              <div className="flex items-center justify-between mb-3">
                <div className="text-xs font-semibold text-gray-400">타임라인</div>
                <div className="text-xs text-gray-500">0초 ────── 10초 ────── 20초 ────── 30초</div>
              </div>

              {/* 비디오 트랙 */}
              <div className="bg-[#242424] rounded-lg p-3 border border-[#374151]">
                <div className="text-xs text-gray-400 mb-2 flex items-center gap-2">
                  <div className="w-2 h-2 bg-blue-500 rounded-full"></div>
                  비디오 트랙
                </div>
                <div className="flex gap-2 overflow-x-auto pb-2">
                  {videoFiles.map((file, idx) => (
                    <div
                      key={idx}
                      onClick={() => {
                        setCurrentVideoIndex(idx);
                        playerActions.pause();
                      }}
                      className={`h-14 rounded px-3 py-2 text-xs truncate min-w-[120px] shadow-lg transition-all cursor-pointer ${
                        idx === currentVideoIndex
                          ? 'bg-gradient-to-r from-blue-500 to-blue-600 border-2 border-blue-400'
                          : 'bg-gradient-to-r from-blue-600 to-blue-700 hover:from-blue-500 hover:to-blue-600 border border-blue-500/30'
                      }`}
                      title={file.name}
                    >
                      <div className="font-semibold truncate">{file.name}</div>
                      <div className={`text-[10px] mt-1 ${idx === currentVideoIndex ? 'text-blue-100' : 'text-blue-200'}`}>
                        클립 {idx + 1} {idx === currentVideoIndex && '▶'}
                      </div>
                    </div>
                  ))}
                  {videoFiles.length === 0 && (
                    <div className="text-gray-500 text-xs py-4 text-center w-full">
                      비디오를 추가하세요
                    </div>
                  )}
                </div>
              </div>

              {/* 오디오 트랙 */}
              <div className="bg-[#242424] rounded-lg p-3 border border-[#374151]">
                <div className="text-xs text-gray-400 mb-2 flex items-center gap-2">
                  <div className="w-2 h-2 bg-green-500 rounded-full"></div>
                  오디오 트랙
                </div>
                <div className="flex gap-2 overflow-x-auto pb-2">
                  {audioFiles.map((file, idx) => (
                    <div
                      key={idx}
                      className="bg-gradient-to-r from-green-600 to-green-700 hover:from-green-500 hover:to-green-600 h-14 rounded px-3 py-2 text-xs truncate min-w-[120px] shadow-lg transition-all cursor-pointer border border-green-500/30 flex items-center gap-2"
                      title={file.name}
                    >
                      <Music className="w-4 h-4 flex-shrink-0" />
                      <div className="flex-1 truncate">
                        <div className="font-semibold truncate">{file.name}</div>
                        <div className="text-green-200 text-[10px] mt-1">트랙 {idx + 1}</div>
                      </div>
                    </div>
                  ))}
                  {audioFiles.length === 0 && (
                    <div className="text-gray-500 text-xs py-4 text-center w-full">
                      오디오를 추가하세요 (음악/음성 합성 가능!)
                    </div>
                  )}
                </div>
              </div>
            </div>
          </div>
        </main>
      </div>

      {/* 하단 상태바 */}
      <footer className="bg-[#242424] border-t border-[#374151] px-6 py-2 text-xs text-gray-400">
        <div className="flex justify-between items-center">
          <span className="flex items-center gap-2">
            {ffmpegStatus === 'loading' ? (
              <>
                <Loader2 className="w-3 h-3 animate-spin text-blue-500" />
                <span className="text-blue-400">FFmpeg 로딩 중... {Math.round(loadProgress)}%</span>
              </>
            ) : ffmpegStatus === 'loaded' ? (
              <>
                <div className="w-2 h-2 bg-green-500 rounded-full animate-pulse"></div>
                <span className="text-green-400">준비 완료</span>
              </>
            ) : ffmpegStatus === 'error' ? (
              <>
                <div className="w-2 h-2 bg-red-500 rounded-full"></div>
                <span className="text-red-400">FFmpeg 로드 실패</span>
              </>
            ) : (
              <>
                <div className="w-2 h-2 bg-yellow-500 rounded-full"></div>
                <span className="text-yellow-400">초기화 중...</span>
              </>
            )}
          </span>
          <span>
            비디오 {videoFiles.length}개 • 오디오 {audioFiles.length}개 • 볼륨: {volume}%
            {playerState.isReady && videoFiles.length > 0 && (
              <> • {playerState.isPlaying ? '▶ 재생 중' : '⏸ 일시정지'}</>
            )}
          </span>
          <span className="text-gray-500">Powered by FFmpeg.wasm</span>
        </div>
      </footer>

      {/* 자르기 다이얼로그 */}
      {showTrimDialog && (
        <div className="fixed inset-0 bg-black bg-opacity-70 flex items-center justify-center z-50">
          <div className="bg-[#242424] border-2 border-[#374151] rounded-xl p-6 max-w-md w-full mx-4 shadow-2xl">
            <div className="flex items-center gap-3 mb-4">
              <Scissors className="w-6 h-6 text-purple-500" />
              <h2 className="text-xl font-bold">비디오 자르기</h2>
            </div>

            <div className="space-y-4 mb-6">
              <div className="bg-[#1a1a1a] p-4 rounded-lg">
                <p className="text-sm text-gray-400 mb-2">선택한 구간</p>
                <div className="flex items-center gap-2 text-lg font-mono">
                  <span className="text-green-400">
                    {editorState.inPoint !== null ? formatTime(editorState.inPoint) : '--:--'}
                  </span>
                  <span className="text-gray-500">~</span>
                  <span className="text-red-400">
                    {editorState.outPoint !== null ? formatTime(editorState.outPoint) : '--:--'}
                  </span>
                </div>
                {editorState.inPoint !== null && editorState.outPoint !== null && (
                  <p className="text-xs text-gray-500 mt-2">
                    구간 길이: {formatTime(editorState.outPoint - editorState.inPoint)}
                  </p>
                )}
              </div>

              {editorState.isProcessing && (
                <div className="bg-[#1a1a1a] p-4 rounded-lg">
                  <div className="flex items-center gap-2 mb-2">
                    <Loader2 className="w-4 h-4 animate-spin text-purple-500" />
                    <span className="text-sm text-gray-400">처리 중...</span>
                  </div>
                  <div className="w-full bg-[#374151] rounded-full h-2 overflow-hidden">
                    <div
                      className="bg-purple-500 h-full transition-all duration-300"
                      style={{ width: `${editorState.processingProgress}%` }}
                    ></div>
                  </div>
                  <p className="text-xs text-gray-500 mt-2 text-right">
                    {Math.round(editorState.processingProgress)}%
                  </p>
                </div>
              )}

              <div className="bg-blue-500 bg-opacity-10 border border-blue-500 border-opacity-30 p-3 rounded-lg">
                <p className="text-xs text-blue-300">
                  💡 In/Out 포인트를 설정하지 않은 경우 전체 비디오가 자동으로 선택됩니다.
                </p>
              </div>
            </div>

            <div className="flex gap-3">
              <button
                onClick={() => setShowTrimDialog(false)}
                disabled={editorState.isProcessing}
                className="flex-1 px-4 py-2 bg-gray-600 hover:bg-gray-700 disabled:bg-gray-700 disabled:cursor-not-allowed rounded-lg transition-colors"
              >
                취소
              </button>
              <button
                onClick={handleTrim}
                disabled={editorState.isProcessing || editorState.inPoint === null || editorState.outPoint === null}
                className="flex-1 px-4 py-2 bg-purple-600 hover:bg-purple-700 disabled:bg-gray-600 disabled:cursor-not-allowed rounded-lg transition-colors flex items-center justify-center gap-2"
              >
                {editorState.isProcessing ? (
                  <>
                    <Loader2 className="w-4 h-4 animate-spin" />
                    처리 중...
                  </>
                ) : (
                  <>
                    <Scissors className="w-4 h-4" />
                    자르기 실행
                  </>
                )}
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Export 다이얼로그 */}
      {showExportDialog && (
        <div className="fixed inset-0 bg-black bg-opacity-70 flex items-center justify-center z-50">
          <div className="bg-[#242424] border-2 border-[#374151] rounded-xl p-6 max-w-lg w-full mx-4 shadow-2xl">
            <div className="flex items-center justify-between mb-4">
              <div className="flex items-center gap-3">
                <FileVideo className="w-6 h-6 text-green-500" />
                <h2 className="text-xl font-bold">MP4 내보내기</h2>
              </div>
              <button
                onClick={() => {
                  setShowExportDialog(false);
                  resetExport();
                }}
                disabled={exportState.isExporting}
                className="text-gray-400 hover:text-white transition-colors disabled:cursor-not-allowed"
              >
                <X className="w-6 h-6" />
              </button>
            </div>

            <div className="space-y-4 mb-6">
              {/* 파일명 입력 */}
              <div>
                <label className="block text-sm font-semibold text-gray-400 mb-2">
                  출력 파일명
                </label>
                <input
                  type="text"
                  value={exportFilename}
                  onChange={(e) => setExportFilename(e.target.value)}
                  placeholder="video-export (자동 생성)"
                  disabled={exportState.isExporting}
                  className="w-full px-3 py-2 bg-[#1a1a1a] border border-[#374151] rounded-lg text-white placeholder-gray-500 focus:outline-none focus:border-green-500 disabled:cursor-not-allowed disabled:opacity-50"
                />
                <p className="text-xs text-gray-500 mt-1">
                  .mp4 확장자는 자동으로 추가됩니다
                </p>
              </div>

              {/* 해상도 선택 */}
              <div>
                <label className="block text-sm font-semibold text-gray-400 mb-2 flex items-center gap-2">
                  <Settings className="w-4 h-4" />
                  해상도
                </label>
                <div className="grid grid-cols-2 gap-2">
                  {(['original', '1080p', '720p', '480p'] as ExportResolution[]).map((res) => (
                    <button
                      key={res}
                      onClick={() => setExportResolution(res)}
                      disabled={exportState.isExporting}
                      className={`px-4 py-2 rounded-lg transition-colors text-sm font-medium disabled:cursor-not-allowed ${
                        exportResolution === res
                          ? 'bg-green-600 text-white'
                          : 'bg-[#374151] text-gray-300 hover:bg-[#4b5563]'
                      }`}
                    >
                      {res === 'original' ? '원본' : res}
                    </button>
                  ))}
                </div>
              </div>

              {/* 품질 선택 */}
              <div>
                <label className="block text-sm font-semibold text-gray-400 mb-2">
                  품질
                </label>
                <div className="grid grid-cols-3 gap-2">
                  {[
                    { value: 'high' as ExportQuality, label: '고품질', desc: '크기 큼' },
                    { value: 'medium' as ExportQuality, label: '중간', desc: '권장' },
                    { value: 'low' as ExportQuality, label: '저용량', desc: '크기 작음' },
                  ].map((quality) => (
                    <button
                      key={quality.value}
                      onClick={() => setExportQuality(quality.value)}
                      disabled={exportState.isExporting}
                      className={`px-3 py-2 rounded-lg transition-colors text-sm disabled:cursor-not-allowed ${
                        exportQuality === quality.value
                          ? 'bg-green-600 text-white'
                          : 'bg-[#374151] text-gray-300 hover:bg-[#4b5563]'
                      }`}
                    >
                      <div className="font-medium">{quality.label}</div>
                      <div className="text-xs opacity-70">{quality.desc}</div>
                    </button>
                  ))}
                </div>
              </div>

              {/* 예상 파일 크기 */}
              <div className="bg-[#1a1a1a] p-4 rounded-lg">
                <div className="flex justify-between items-center mb-2">
                  <span className="text-sm text-gray-400">비디오 클립</span>
                  <span className="text-sm font-mono text-white">{videoFiles.length}개</span>
                </div>
                <div className="flex justify-between items-center">
                  <span className="text-sm text-gray-400">예상 파일 크기</span>
                  <span className="text-sm font-mono text-green-400">
                    {estimateFileSize(videoFiles, exportQuality, exportResolution)}
                  </span>
                </div>
              </div>

              {/* 진행률 바 */}
              {exportState.isExporting && (
                <div className="bg-[#1a1a1a] p-4 rounded-lg">
                  <div className="flex items-center gap-2 mb-2">
                    <Loader2 className="w-4 h-4 animate-spin text-green-500" />
                    <span className="text-sm text-gray-400">처리 중...</span>
                  </div>
                  <div className="w-full bg-[#374151] rounded-full h-2 overflow-hidden">
                    <div
                      className="bg-green-500 h-full transition-all duration-300"
                      style={{ width: `${exportState.progress}%` }}
                    ></div>
                  </div>
                  <p className="text-xs text-gray-500 mt-2 text-right">
                    {Math.round(exportState.progress)}%
                  </p>
                </div>
              )}

              {/* 에러 메시지 */}
              {exportState.error && (
                <div className="bg-red-500 bg-opacity-10 border border-red-500 border-opacity-30 p-3 rounded-lg">
                  <p className="text-xs text-red-300">
                    ❌ {exportState.error}
                  </p>
                </div>
              )}

              {/* 안내 메시지 */}
              {!exportState.isExporting && !exportState.error && (
                <div className="bg-blue-500 bg-opacity-10 border border-blue-500 border-opacity-30 p-3 rounded-lg">
                  <p className="text-xs text-blue-300">
                    💡 모든 비디오 클립이 순서대로 병합되어 하나의 MP4 파일로 내보내집니다.
                  </p>
                </div>
              )}
            </div>

            <div className="flex gap-3">
              <button
                onClick={() => {
                  setShowExportDialog(false);
                  resetExport();
                }}
                disabled={exportState.isExporting}
                className="flex-1 px-4 py-2 bg-gray-600 hover:bg-gray-700 disabled:bg-gray-700 disabled:cursor-not-allowed rounded-lg transition-colors"
              >
                취소
              </button>
              <button
                onClick={handleExport}
                disabled={exportState.isExporting || videoFiles.length === 0}
                className="flex-1 px-4 py-2 bg-green-600 hover:bg-green-700 disabled:bg-gray-600 disabled:cursor-not-allowed rounded-lg transition-colors flex items-center justify-center gap-2"
              >
                {exportState.isExporting ? (
                  <>
                    <Loader2 className="w-4 h-4 animate-spin" />
                    처리 중...
                  </>
                ) : (
                  <>
                    <Download className="w-4 h-4" />
                    내보내기 시작
                  </>
                )}
              </button>
            </div>
          </div>
        </div>
      )}

      {/* 분할 확인 다이얼로그 */}
      {showSplitConfirm && (
        <div className="fixed inset-0 bg-black bg-opacity-70 flex items-center justify-center z-50">
          <div className="bg-[#242424] border-2 border-[#374151] rounded-xl p-6 max-w-md w-full mx-4 shadow-2xl">
            <div className="flex items-center gap-3 mb-4">
              <Split className="w-6 h-6 text-orange-500" />
              <h2 className="text-xl font-bold">비디오 분할</h2>
            </div>

            <div className="space-y-4 mb-6">
              <div className="bg-[#1a1a1a] p-4 rounded-lg">
                <p className="text-sm text-gray-400 mb-2">분할 지점</p>
                <div className="text-lg font-mono text-orange-400">
                  {formatTime(playerState.currentTime)}
                </div>
                <p className="text-xs text-gray-500 mt-2">
                  현재 클립이 두 개로 나뉩니다.
                </p>
              </div>

              {editorState.isProcessing && (
                <div className="bg-[#1a1a1a] p-4 rounded-lg">
                  <div className="flex items-center gap-2 mb-2">
                    <Loader2 className="w-4 h-4 animate-spin text-orange-500" />
                    <span className="text-sm text-gray-400">분할 처리 중...</span>
                  </div>
                  <div className="w-full bg-[#374151] rounded-full h-2 overflow-hidden">
                    <div
                      className="bg-orange-500 h-full transition-all duration-300"
                      style={{ width: `${editorState.processingProgress}%` }}
                    ></div>
                  </div>
                  <p className="text-xs text-gray-500 mt-2 text-right">
                    {Math.round(editorState.processingProgress)}%
                  </p>
                </div>
              )}

              <div className="bg-yellow-500 bg-opacity-10 border border-yellow-500 border-opacity-30 p-3 rounded-lg">
                <p className="text-xs text-yellow-300">
                  ⚠️ 분할 후 원본 클립은 제거되고 두 개의 새로운 클립이 생성됩니다.
                </p>
              </div>
            </div>

            <div className="flex gap-3">
              <button
                onClick={() => setShowSplitConfirm(false)}
                disabled={editorState.isProcessing}
                className="flex-1 px-4 py-2 bg-gray-600 hover:bg-gray-700 disabled:bg-gray-700 disabled:cursor-not-allowed rounded-lg transition-colors"
              >
                취소
              </button>
              <button
                onClick={handleSplit}
                disabled={editorState.isProcessing}
                className="flex-1 px-4 py-2 bg-orange-600 hover:bg-orange-700 disabled:bg-gray-600 disabled:cursor-not-allowed rounded-lg transition-colors flex items-center justify-center gap-2"
              >
                {editorState.isProcessing ? (
                  <>
                    <Loader2 className="w-4 h-4 animate-spin" />
                    처리 중...
                  </>
                ) : (
                  <>
                    <Split className="w-4 h-4" />
                    분할 실행
                  </>
                )}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
