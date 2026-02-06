'use client';

import { useState, useMemo, memo } from 'react';

// 입자 위치 생성 (고정값)
const generateParticles = () => {
  return Array.from({ length: 20 }, (_, i) => {
    const seed = i * 12345;
    const pseudoRandom1 = ((seed * 9301 + 49297) % 233280) / 233280;
    const pseudoRandom2 = ((seed * 9307 + 49299) % 233282) / 233282;
    const pseudoRandom3 = ((seed * 9311 + 49303) % 233286) / 233286;
    const pseudoRandom4 = ((seed * 9313 + 49307) % 233288) / 233288;

    return {
      left: pseudoRandom1 * 100,
      top: pseudoRandom2 * 100,
      delay: pseudoRandom3 * 5,
      duration: 5 + pseudoRandom4 * 10,
    };
  });
};

// 배경 컴포넌트 (재렌더링 방지)
const AnimatedBackground = memo(() => {
  const particles = useMemo(generateParticles, []);

  return (
    <>
      {/* 애니메이션 배경 */}
      <div className="animated-bg">
        <div className="gradient-orb orb-1"></div>
        <div className="gradient-orb orb-2"></div>
        <div className="gradient-orb orb-3"></div>
      </div>

      {/* 떠다니는 빛 입자 */}
      <div className="particles">
        {particles.map((particle, i) => (
          <div
            key={i}
            className="particle"
            style={{
              left: `${particle.left}%`,
              top: `${particle.top}%`,
              animationDelay: `${particle.delay}s`,
              animationDuration: `${particle.duration}s`,
            }}
          />
        ))}
      </div>
    </>
  );
});

AnimatedBackground.displayName = 'AnimatedBackground';

export default function LoginPage() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [isLoading, setIsLoading] = useState(false);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setIsLoading(true);
    await new Promise(resolve => setTimeout(resolve, 1500));
    setIsLoading(false);
  };

  return (
    <div className="login-container">
      {/* 배경 애니메이션 (재렌더링 안됨) */}
      <AnimatedBackground />

      {/* 메인 콘텐츠 */}
      <div className="login-card">
        {/* 헤더 */}
        <div className="login-header">
          <div className="logo-container">
            <div className="logo-glow"></div>
            <svg className="logo" viewBox="0 0 40 40" fill="none">
              <path
                d="M20 5L35 15V25L20 35L5 25V15L20 5Z"
                stroke="currentColor"
                strokeWidth="2"
                strokeLinejoin="round"
              />
              <circle cx="20" cy="20" r="5" fill="currentColor" />
            </svg>
          </div>
          <h1 className="title">로그인</h1>
          <p className="subtitle">계정에 접속하세요</p>
        </div>

        {/* 로그인 폼 */}
        <form onSubmit={handleSubmit} className="login-form">
          {/* 이메일 입력 */}
          <div className="input-group">
            <label htmlFor="email" className="input-label">
              이메일
            </label>
            <div className="input-wrapper">
              <input
                id="email"
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="your@email.com"
                className="input-field"
                required
              />
              <div className="input-glow"></div>
            </div>
          </div>

          {/* 비밀번호 입력 */}
          <div className="input-group">
            <label htmlFor="password" className="input-label">
              비밀번호
            </label>
            <div className="input-wrapper">
              <input
                id="password"
                type="password"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="••••••••"
                className="input-field"
                required
              />
              <div className="input-glow"></div>
            </div>
          </div>

          {/* 비밀번호 찾기 */}
          <div className="forgot-password-container">
            <a href="/forgot-password" className="forgot-password-link">
              비밀번호를 잊으셨나요?
            </a>
          </div>

          {/* 로그인 버튼 */}
          <button
            type="submit"
            className="submit-button"
            disabled={isLoading}
          >
            <span className="button-bg"></span>
            <span className="button-content">
              {isLoading ? (
                <div className="loading-spinner">
                  <div className="spinner"></div>
                  <span>로그인 중...</span>
                </div>
              ) : (
                '로그인'
              )}
            </span>
          </button>
        </form>

        {/* 하단 링크 */}
        <div className="signup-link-container">
          <p className="signup-text">
            계정이 없으신가요?{' '}
            <a href="/signup" className="signup-link">
              회원가입
            </a>
          </p>
        </div>
      </div>

      {/* 스타일 */}
      <style jsx>{`
        /* 컨테이너 */
        .login-container {
          min-height: 100vh;
          display: flex;
          align-items: center;
          justify-content: center;
          padding: 1.5rem;
          position: relative;
          overflow: hidden;
          background: linear-gradient(135deg, #0f0c29 0%, #302b63 50%, #24243e 100%);
        }

        /* 애니메이션 배경 */
        .animated-bg {
          position: absolute;
          inset: 0;
          overflow: hidden;
          opacity: 0.6;
        }

        .gradient-orb {
          position: absolute;
          border-radius: 50%;
          filter: blur(80px);
          animation: float 20s ease-in-out infinite;
        }

        .orb-1 {
          width: 500px;
          height: 500px;
          background: radial-gradient(circle, rgba(167, 139, 250, 0.4) 0%, transparent 70%);
          top: -10%;
          left: -10%;
          animation-delay: 0s;
        }

        .orb-2 {
          width: 600px;
          height: 600px;
          background: radial-gradient(circle, rgba(59, 130, 246, 0.3) 0%, transparent 70%);
          bottom: -15%;
          right: -15%;
          animation-delay: -7s;
        }

        .orb-3 {
          width: 400px;
          height: 400px;
          background: radial-gradient(circle, rgba(236, 72, 153, 0.3) 0%, transparent 70%);
          top: 50%;
          left: 50%;
          transform: translate(-50%, -50%);
          animation-delay: -14s;
        }

        @keyframes float {
          0%, 100% {
            transform: translate(0, 0) scale(1);
          }
          33% {
            transform: translate(30px, -50px) scale(1.1);
          }
          66% {
            transform: translate(-20px, 20px) scale(0.9);
          }
        }

        /* 빛 입자 */
        .particles {
          position: absolute;
          inset: 0;
          pointer-events: none;
        }

        .particle {
          position: absolute;
          width: 4px;
          height: 4px;
          background: rgba(255, 255, 255, 0.8);
          border-radius: 50%;
          box-shadow: 0 0 10px rgba(255, 255, 255, 0.6);
          animation: particle-float linear infinite;
        }

        @keyframes particle-float {
          0% {
            transform: translateY(0) translateX(0);
            opacity: 0;
          }
          10% {
            opacity: 1;
          }
          90% {
            opacity: 1;
          }
          100% {
            transform: translateY(-100vh) translateX(calc(var(--random-x, 0) * 1px));
            opacity: 0;
          }
        }

        /* 로그인 카드 */
        .login-card {
          position: relative;
          width: 100%;
          max-width: 420px;
          background: rgba(255, 255, 255, 0.08);
          backdrop-filter: blur(20px);
          border: 1px solid rgba(255, 255, 255, 0.18);
          border-radius: 24px;
          padding: 3rem 2.5rem;
          box-shadow:
            0 8px 32px 0 rgba(0, 0, 0, 0.37),
            inset 0 1px 0 0 rgba(255, 255, 255, 0.1);
          animation: fadeInUp 0.8s cubic-bezier(0.16, 1, 0.3, 1) forwards;
        }

        @keyframes fadeInUp {
          from {
            opacity: 0;
            transform: translateY(20px);
          }
          to {
            opacity: 1;
            transform: translateY(0);
          }
        }

        /* 헤더 */
        .login-header {
          text-align: center;
          margin-bottom: 2.5rem;
          animation: fadeIn 0.6s ease-out 0.2s forwards;
          opacity: 0;
        }

        @keyframes fadeIn {
          from {
            opacity: 0;
          }
          to {
            opacity: 1;
          }
        }

        .logo-container {
          position: relative;
          display: inline-block;
          margin-bottom: 1.5rem;
        }

        .logo-glow {
          position: absolute;
          inset: -20px;
          background: radial-gradient(circle, rgba(167, 139, 250, 0.4) 0%, transparent 70%);
          filter: blur(20px);
          animation: pulse 3s ease-in-out infinite;
        }

        @keyframes pulse {
          0%, 100% {
            opacity: 0.5;
            transform: scale(1);
          }
          50% {
            opacity: 1;
            transform: scale(1.1);
          }
        }

        .logo {
          position: relative;
          width: 48px;
          height: 48px;
          color: #a78bfa;
          filter: drop-shadow(0 0 8px rgba(167, 139, 250, 0.6));
        }

        .title {
          font-family: 'Outfit', sans-serif;
          font-size: 2.5rem;
          font-weight: 700;
          background: linear-gradient(135deg, #ffffff 0%, #a78bfa 100%);
          -webkit-background-clip: text;
          -webkit-text-fill-color: transparent;
          background-clip: text;
          margin-bottom: 0.5rem;
          letter-spacing: -0.02em;
        }

        .subtitle {
          font-family: 'Noto Sans KR', sans-serif;
          font-size: 0.95rem;
          color: rgba(255, 255, 255, 0.6);
          font-weight: 400;
        }

        /* 폼 */
        .login-form {
          display: flex;
          flex-direction: column;
          gap: 1.5rem;
          animation: fadeIn 0.6s ease-out 0.4s forwards;
          opacity: 0;
        }

        .input-group {
          display: flex;
          flex-direction: column;
          gap: 0.5rem;
        }

        .input-label {
          font-family: 'Noto Sans KR', sans-serif;
          font-size: 0.875rem;
          font-weight: 500;
          color: rgba(255, 255, 255, 0.9);
          padding-left: 0.25rem;
        }

        .input-wrapper {
          position: relative;
        }

        .input-field {
          width: 100%;
          padding: 1rem 1.25rem;
          background: rgba(255, 255, 255, 0.05);
          border: 1px solid rgba(255, 255, 255, 0.1);
          border-radius: 12px;
          color: #ffffff;
          font-family: 'Noto Sans KR', sans-serif;
          font-size: 0.95rem;
          transition: all 0.3s cubic-bezier(0.4, 0, 0.2, 1);
          outline: none;
        }

        .input-field::placeholder {
          color: rgba(255, 255, 255, 0.3);
        }

        .input-field:focus {
          background: rgba(255, 255, 255, 0.08);
          border-color: rgba(167, 139, 250, 0.5);
          box-shadow: 0 0 0 3px rgba(167, 139, 250, 0.1);
        }

        .input-glow {
          position: absolute;
          inset: 0;
          border-radius: 12px;
          background: linear-gradient(135deg, rgba(167, 139, 250, 0.2), rgba(59, 130, 246, 0.2));
          opacity: 0;
          transition: opacity 0.3s;
          pointer-events: none;
          filter: blur(8px);
        }

        .input-field:focus + .input-glow {
          opacity: 1;
        }

        /* 비밀번호 찾기 */
        .forgot-password-container {
          text-align: right;
          margin-top: -0.5rem;
        }

        .forgot-password-link {
          font-family: 'Noto Sans KR', sans-serif;
          font-size: 0.875rem;
          color: rgba(167, 139, 250, 0.9);
          text-decoration: none;
          transition: color 0.2s;
        }

        .forgot-password-link:hover {
          color: #a78bfa;
          text-decoration: underline;
        }

        /* 로그인 버튼 */
        .submit-button {
          position: relative;
          width: 100%;
          padding: 1rem;
          margin-top: 0.5rem;
          border: none;
          border-radius: 12px;
          font-family: 'Noto Sans KR', sans-serif;
          font-size: 1rem;
          font-weight: 600;
          color: #ffffff;
          cursor: pointer;
          overflow: hidden;
          transition: transform 0.2s ease;
        }

        .submit-button:hover:not(:disabled) {
          transform: scale(1.02);
        }

        .submit-button:active:not(:disabled) {
          transform: scale(0.98);
        }

        .submit-button:disabled {
          cursor: not-allowed;
          opacity: 0.7;
        }

        .button-bg {
          position: absolute;
          inset: 0;
          background: linear-gradient(135deg, #a78bfa 0%, #6366f1 100%);
          transition: transform 0.3s ease, opacity 0.3s ease;
        }

        .submit-button:hover:not(:disabled) .button-bg {
          transform: scale(1.05);
        }

        .button-content {
          position: relative;
          display: flex;
          align-items: center;
          justify-content: center;
          gap: 0.5rem;
        }

        .loading-spinner {
          display: flex;
          align-items: center;
          gap: 0.75rem;
        }

        .spinner {
          width: 18px;
          height: 18px;
          border: 2px solid rgba(255, 255, 255, 0.3);
          border-top-color: #ffffff;
          border-radius: 50%;
          animation: spin 0.8s linear infinite;
        }

        @keyframes spin {
          to {
            transform: rotate(360deg);
          }
        }

        /* 회원가입 링크 */
        .signup-link-container {
          margin-top: 2rem;
          padding-top: 2rem;
          border-top: 1px solid rgba(255, 255, 255, 0.1);
          text-align: center;
          animation: fadeIn 0.6s ease-out 0.6s forwards;
          opacity: 0;
        }

        .signup-text {
          font-family: 'Noto Sans KR', sans-serif;
          font-size: 0.9rem;
          color: rgba(255, 255, 255, 0.6);
        }

        .signup-link {
          color: #a78bfa;
          font-weight: 600;
          text-decoration: none;
          transition: color 0.2s;
        }

        .signup-link:hover {
          color: #c4b5fd;
          text-decoration: underline;
        }

        /* 반응형 */
        @media (max-width: 640px) {
          .login-card {
            padding: 2rem 1.5rem;
          }

          .title {
            font-size: 2rem;
          }

          .orb-1, .orb-2, .orb-3 {
            width: 300px;
            height: 300px;
          }
        }
      `}</style>
    </div>
  );
}
