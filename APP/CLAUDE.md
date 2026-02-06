# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Skill Auto-Detection (스킬 자동 실행)

**자연어 입력을 분석하여 적절한 스킬을 자동으로 실행합니다.**

### 빠른 참조

| 요청 유형 | 트리거 키워드 | 실행 스킬 |
|---------|------------|---------|
| 새 프로젝트 | "새 프로젝트", "만들어" | `/newproject` |
| 작업 재개 | "계속", "이어서" | `/continue` |
| UI 디자인 | "UI", "디자인", "페이지" | `frontend-design` |
| 코드 리뷰 | "리뷰", "검토" | `code-reviewer` |
| 테스트 | "테스트", "test" | `generate-tests` |
| 분석 | "분석", "조사" | `analyze` |
| 디버깅 | "버그", "에러", "고쳐" | `debugger` |
| 병렬 작업 | "병렬", "동시에" | `dispatching-parallel-agents` |
| 완전 구현 | "끝까지", "완료할때까지" | `ralph-loop` |

**전체 규칙은 `C:\Users\clamp\.claude\CLAUDE.md`를 참조하세요.**

## Language Preference

**ALWAYS respond in Korean (한국어) unless explicitly asked otherwise.**

All communication, explanations, error messages, and UI text should be in Korean by default. Only use English when:
- The user explicitly requests English
- You are reading/writing code (code remains in English, but comments/explanations are in Korean)
- You are working with technical documentation that requires English

## Environment & Platform

### Windows Environment

This project runs on **Windows** (Node v24.11.1, WSL2 may be available).

**Critical Rules**:
- **Use non-interactive flags**: `--yes`, `-y`, `--no-interaction` (Windows terminals hang on prompts)
- **Prefer npm over pnpm/yarn** (better Windows compatibility)
- **Never guess package versions** - verify with `npm view [package]` first
- **Tailwind CSS v3 only** (v4 has PostCSS issues on Windows)
- **Check package Windows compatibility** before installing

**Tech Stack**:
- TypeScript (primary), React, Next.js, Express.js, Prisma
- Tailwind CSS v3, Electron, Python scripts

**Before Starting**:
- If project context is unclear, ask which project to work on
- List recently modified projects for confirmation
- Never assume - always verify correct directory

## Overview

This repository is a multi-project workspace containing various AI-related applications and tools. Each subdirectory represents a separate project with its own technology stack and purpose.

### Root Project: Auth System

The root directory contains an authentication system project:

- **Technology**: TypeScript, Express.js, Prisma
- **Purpose**: User authentication system with JWT
- **Package Manager**: **Always use npm** (package-lock.json present)
- **Entry Point**: `src/server.ts`

**Project Structure**:
```
src/
├── features/
│   └── auth/           # Authentication feature module
│       ├── controllers/    # HTTP request handlers
│       ├── services/       # Business logic
│       ├── middleware/     # Auth middleware (JWT)
│       ├── routes/         # API route definitions
│       ├── validators/     # Zod schema validators
│       └── __tests__/      # Jest unit tests
├── lib/                # Shared utilities
│   ├── config.ts       # Configuration management
│   ├── database.ts     # Prisma client
│   └── error-handler.ts
└── server.ts           # Application entry point
```

**Key Dependencies**:
- Express.js 4.x - Web framework
- Prisma 5.x - ORM and database toolkit
- JWT (jsonwebtoken) - Token-based authentication
- bcrypt - Password hashing
- Zod - Runtime type validation

**Development Workflow**:
```bash
# Install dependencies
npm install

# Development server with hot reload
npm run dev

# Type checking (run before committing)
npm run typecheck

# Run tests
npm test
npm run test:watch  # Watch mode

# Build for production
npm run build

# Start production server
npm start

# Database operations
npm run prisma:generate  # Generate Prisma client
npm run prisma:migrate   # Run migrations
npm run prisma:studio    # Open Prisma Studio
```

**Coding Conventions**:
- Prefer `type` over `interface` for type definitions
- **Never use `enum`** - use string literal unions instead
- Use Zod schemas for validation and type inference
- Follow feature-based organization (by domain, not by layer)
- Keep business logic in service files
- Controllers should be thin - delegate to services
- Always hash passwords with bcrypt before storage
- Use JWT for stateless authentication
- Write tests for all auth-related functionality

**Testing Strategy**:
- Unit tests with Jest for services and utilities
- Integration tests with Supertest for API endpoints
- Test authentication flows (signup, login, logout, token refresh)
- Mock Prisma client in tests

**Security Guidelines**:
- Never log sensitive data (passwords, tokens)
- Validate all user inputs with Zod
- Use bcrypt with appropriate salt rounds (10+)
- Set secure cookie options (httpOnly, secure in production)
- Implement rate limiting for auth endpoints
- Use environment variables for secrets (.env file)

**Context Management Strategy**:
- Use `/clear` at the start of each new task
- Update this file immediately after corrections
- Separate planning (Plan Mode) from execution
- Include verification steps in all workflows

## Project Structure

### Primary Projects

#### 1. Multi-Agent Parallel Execution System (`multi-agent-parallel/`)
- **Technology**: TypeScript, Claude Agent SDK
- **Purpose**: Multi-agent orchestration with parallel execution capabilities
- **Entry Point**: `src/index.ts`

**Key Architecture:**
- **Agents** (`src/agents.ts`): Six specialized agents with distinct roles
  - `file-analyzer`: Code quality and security analysis
  - `test-runner`: Test execution and analysis
  - `code-reviewer`: Code review and improvement suggestions
  - `documentation-writer`: Technical documentation creation
  - `build-deploy`: Build and deployment operations
  - `ui-ux-designer`: UI/UX analysis and accessibility review
- **API Server** (`src/api/server.ts`): Express + WebSocket server for real-time monitoring
- **Dashboard** (`dashboard/`): React-based monitoring interface
- **Examples** (`src/examples/`): Demonstration workflows

**Common Commands:**
```bash
# Install dependencies
npm install

# Run main program
npm start

# Run examples
npm run example:parallel
npm run example:collaborative
npm run example:ui-ux

# Type checking
npm run typecheck

# Build
npm run build

# Dashboard (requires two terminals)
npm run api         # Terminal 1: Start API server
npm run dashboard   # Terminal 2: Start React dashboard
```

**Architecture Pattern:**
- Uses Claude Agent SDK `query()` function for agent orchestration
- Session management via `sessionId` for context preservation across queries
- Permission modes: `bypassPermissions`, `acceptEdits`, or `default`
- Agents defined as `AgentDefinition` objects with description, prompt, tools, and model

#### 2. Multi-Agent System Simulator (`multi_agent_system.py`)
- **Technology**: Python with Rich TUI library
- **Purpose**: Simulated multi-agent team with live dashboard
- **Pattern**: Async orchestration with progress tracking and real-time UI updates

**Common Commands:**
```bash
# Install dependencies
pip install rich

# Run simulator
python multi_agent_system.py
```

#### 3. Stock Predictor (`requirements.txt` at root)
- **Technology**: Python with pandas, yfinance, scikit-learn
- **Purpose**: Stock price prediction using linear regression

**Common Commands:**
```bash
# Install dependencies
pip install -r requirements.txt

# Run stock predictor
python -m stock_predictor.cli
```

#### 4. WezTerm AI Integration (`wezterm-ai/`)
- **Technology**: Rust with egui, tokio
- **Purpose**: Terminal AI assistant integration
- **Architecture**: Cargo workspace with three members (ui, ai, app)

**Common Commands:**
```bash
cd wezterm-ai

# Build
cargo build

# Run tests
cargo test

# Run
cargo run
```

#### 5. AI Photo App (`ai-photo-app/`)
- **Technology**: JavaScript/Vite
- **Purpose**: AI-powered photo application

**Common Commands:**
```bash
cd ai-photo-app

# Install dependencies
npm install

# Dev server
npm run dev

# Build
npm run build
```

### Secondary Projects

- `agent/`: Multi-agent system with virtual environment
- `ai-kitchen/`: AI smart kitchen web application
- `bowing/`: Bowling club management applications
- `cursorstudy/`: Image analyzer and prompt optimizer
- `games/`: Various game implementations (candy game, fruit game, cherry master)
- `KAKAO/`: Kakao API analyzer
- `saju-app/`: Fortune-telling application
- `weather/`: Weather application
- `youtube/` & `youtubeserch/`: YouTube-related tools

## Development Patterns

### Multi-Agent System Architecture

The repository contains two distinct multi-agent architectures:

**TypeScript/Agent SDK Pattern** (`multi-agent-parallel/`):
- Declarative agent definitions with role-specific prompts
- Tool-based permissions (`Read`, `Write`, `Bash`, `Glob`, `Grep`, `WebSearch`)
- Session-based context management for multi-turn workflows
- Real-time monitoring via WebSocket API
- Agents run in Claude's runtime environment

**Python/Simulation Pattern** (`multi_agent_system.py`):
- Object-oriented agent hierarchy with `BaseAgent` and `TeamLeaderAgent`
- Async task execution with progress tracking
- Rich TUI for live status visualization
- File-based output to `project_workspace/`

### TypeScript Projects

- Use ES modules (`"type": "module"` in package.json)
- TypeScript with ts-node loader: `node --loader ts-node/esm`
- No transpilation step for development (direct TS execution)

### Python Projects

- Virtual environments typically in `.venv/`
- Mixed Korean/English documentation
- Rich library for TUI interfaces where applicable

### Web Applications

- Most use Vite or direct HTML/JS
- No build step required for simple apps
- Check for `vite.config.js` or `package.json` scripts

## Important Conventions

### File Organization
- Each project maintains its own dependencies and configuration
- Shared output directories: `project_workspace/`, `dist/`
- Agent SDK projects use `src/` for source files

### Authentication (Claude Agent SDK Projects)
Two authentication methods:
1. **Claude Code CLI login** (recommended): Run `claude` and authenticate once
2. **API key**: Set `ANTHROPIC_API_KEY` in `.env` file

### Agent Invocation Pattern
```typescript
import { query } from "@anthropic-ai/claude-agent-sdk";
import { allAgents } from "./agents.js";

for await (const message of query({
  prompt: "Your instruction here",
  options: {
    allowedTools: ["Task", "Read", "Bash", "Glob"],
    agents: allAgents,
    permissionMode: "bypassPermissions",
    allowDangerouslySkipPermissions: true
  }
})) {
  if ("result" in message) {
    console.log(message.result);
  }
  if (message.type === "system" && message.subtype === "init") {
    // Capture sessionId for resuming
  }
}
```

## Testing

- TypeScript projects: Run `npm run typecheck` before committing
- Rust projects: `cargo test` in wezterm-ai workspace
- Python projects: No unified test framework configured

## Platform Specifics

- Repository root contains IntelliJ IDEA installation artifacts (`bin/`, `lib/`, `plugins/`, etc.)
- Windows-specific files present (`uninstall.exe`, batch files)
- Cross-platform support intended for AI applications

## Troubleshooting

### TypeScript Agent SDK Issues
- Ensure Claude Code CLI is installed: `npm install -g @anthropic-ai/claude-code`
- Check authentication: Either logged in via `claude` command or `ANTHROPIC_API_KEY` set
- Permission errors: Add `allowDangerouslySkipPermissions: true` for automation

### Python Environment
- Install Rich library for TUI projects: `pip install rich`
- Virtual environments may need activation before running scripts

### Build Failures
- TypeScript: Run `npm run typecheck` to identify type errors
- Rust: Check `Cargo.toml` workspace configuration
- Node projects: Clear `node_modules/` and reinstall if package-lock is outdated
