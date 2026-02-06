---
name: newproject
description: 한국어 UI를 포함한 새 프로젝트를 Windows 환경에 최적화하여 생성합니다
version: 1.0.0
author: User
---

# 새 프로젝트 생성

사용자에게 프로젝트 정보를 물어보고 Windows 환경에 최적화된 프로젝트를 생성합니다.

## 워크플로우

1. **프로젝트 정보 수집** (AskUserQuestion 사용):
   - 프로젝트 이름
   - 프로젝트 타입 (Next.js / Vite React / Express)
   - UI 라이브러리 (Tailwind CSS / Material-UI / 없음)

2. **환경 확인**:
   ```bash
   node --version
   npm --version
   ```

3. **프로젝트 생성** (비대화형 플래그 필수):

   **Next.js**:
   ```bash
   npx create-next-app@latest [프로젝트명] --typescript --tailwind --eslint --app --src-dir --import-alias "@/*" --turbopack --use-npm --yes
   ```

   **Vite React**:
   ```bash
   npm create vite@latest [프로젝트명] -- --template react-ts
   cd [프로젝트명]
   npm install
   ```

   **Express**:
   ```bash
   mkdir [프로젝트명]
   cd [프로젝트명]
   npm init -y
   npm install express typescript @types/express @types/node ts-node-dev
   npx tsc --init
   ```

4. **Tailwind CSS 설정** (선택된 경우):
   - Tailwind CSS v3 사용 (v4는 PostCSS 호환성 문제)
   - `postcss.config.js` 생성

5. **한국어 설정**:
   - README.md를 한국어로 작성
   - 모든 주석과 설명을 한국어로
   - UI 텍스트 기본값 한국어

6. **Git 초기화**:
   ```bash
   git init
   git add .
   git commit -m "Initial commit: [프로젝트 타입] 프로젝트 생성

   - TypeScript 설정
   - [UI 라이브러리] 구성
   - 한국어 UI

   Co-Authored-By: Claude Sonnet 4.5 <noreply@anthropic.com>"
   ```

7. **프로젝트 요약 출력**:
   ```
   ✅ 프로젝트 생성 완료!

   📁 프로젝트: [이름]
   🛠️ 타입: [타입]
   🎨 UI: [라이브러리]

   다음 명령어로 시작하세요:
   cd [프로젝트명]
   npm run dev
   ```

## 중요 규칙

- **항상 `--yes` 또는 `-y` 플래그 사용** (Windows 대화형 프롬프트 문제)
- **npm 사용** (pnpm/yarn 보다 Windows 호환성 우수)
- **패키지 설치 전 npm registry에서 존재 여부 확인**
- **버전 번호 추측 금지** - 최신 stable 버전 사용
- **모든 메시지 한국어로**
