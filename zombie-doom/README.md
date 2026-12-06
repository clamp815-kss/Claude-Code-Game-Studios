# DEAD ZONE — Godot 4 좀비 슈터

Doom 스타일의 빠른 1인칭 웨이브 서바이벌 슈터입니다. 밤의 폐허 도시 구역에서 땅을 뚫고 올라오는 좀비 웨이브를 막아내세요.

![권총](docs/screenshot_pistol.png)
![조준](docs/screenshot_ads.png)

## 실행

- 엔진: **Godot 4.6** (Forward+ 렌더러)
- Godot 에디터에서 `zombie-doom/project.godot`를 열고 F5 키를 누르면 됩니다.
- 명령줄에서 바로 실행하려면 다음을 입력하세요.
  ```
  godot --path zombie-doom
  ```
  처음 열 때 에셋 임포트에 1~2분이 걸립니다.

### 웹(HTML5) 버전

1. `build_web.bat`을 실행하면 `build/web/index.html`이 만들어집니다 (약 230MB).
   - Godot 실행 파일이 PATH에 없으면 `GODOT` 환경 변수로 경로를 지정하세요.
2. `play_web.bat`을 실행하면 로컬 서버(`http://localhost:8060`)가 뜨고 브라우저가 열립니다.
   - 브라우저는 `index.html`을 파일로 직접 열면 `.wasm`/`.pck`를 불러오지 못하므로 반드시 이 서버로 여세요.
3. 화면을 클릭하면 마우스가 잠기고 게임이 시작됩니다. 마우스 잠금을 풀려면 ESC를 누르세요.

웹 버전은 WebGL 2(Compatibility 렌더러)로 돌아갑니다. 그래서 볼류메트릭 안개, SSAO, SSIL, SSR은 꺼지고, 대신 일반 안개를 진하게 씁니다.

## 조작

| 키 | 동작 |
|---|---|
| WASD / SHIFT / SPACE | 이동 / 질주 / 점프 |
| 좌클릭 / 우클릭 | 사격 / 조준(ADS) |
| R | 재장전 |
| 1~6 / 마우스 휠 / Q | 무기 선택 / 순환 / 직전 무기 |
| F | 손전등 |
| ESC | 일시정지 |

## 게임 시스템

- **무기 6종 (히트스캔)**: 교체할 때 내리고 올리는 애니메이션과 슬롯 표시줄이 나옵니다.

  | 키 | 무기 | 특징 |
  |---|---|---|
  | 1 | 권총 | 12발, 빠른 연사 |
  | 2 | .44 리볼버 | 6발, 80 데미지, 2마리 관통 |
  | 3 | 펌프 산탄총 | 펠릿 10발 확산, 근접 최강 |
  | 4 | 기관단총 | 32발 초고속 연사 |
  | 5 | 돌격소총 | 30발 연사, 2마리 관통 |
  | 6 | 볼트액션 저격소총 | 150 데미지, 4마리 관통, 고배율 조준 |

  - 헤드샷은 데미지가 2.5배입니다.
  - 탄약 상자를 먹으면 모든 무기의 탄약이 보충됩니다.
- **미니맵** (우측 상단): 건물, 벽, 소품 윤곽과 좀비(빨강), 탄약(노랑), 구급상자(초록), 플레이어 시야를 실시간으로 표시합니다.
- **좀비 AI**
  - 땅에서 기어 나와(SPAWN) 런타임에 베이크한 내비메시를 따라 플레이어를 추적하고, 근접 공격을 합니다.
  - 후반 웨이브일수록 뛰는 좀비(runner)의 비율이 늘어납니다.
- **웨이브 진행**
  - 웨이브가 오를수록 좀비 수, 체력, 데미지가 함께 늘어납니다.
  - 웨이브를 클리어하면 보너스 점수와 보급품(탄약 2개, 구급상자 1개)이 나옵니다.
- **연출**
  - HDRI 야간 하늘, 볼류메트릭 안개, SSAO/SSIL/SSR, 블룸을 씁니다.
  - 깜빡이는 나트륨 가로등과 불타는 드럼통이 장면을 밝힙니다.
  - 피 튀김, 탄착 스파크, 혈흔·탄흔 데칼을 표시합니다.
  - 무기 반동, 흔들림, 보행 흔들림(bob)을 적용합니다.
- **HUD**: Doom 스타일 하단 상태바, 히트마커(헤드샷은 노랑, 처치는 빨강), 피격 비네트, 저체력 경고를 표시합니다.

## 폴더 구조

```
scripts/   main.gd(맵·환경·웨이브) player.gd(무기 6종) zombie.gd pickup.gd hud.gd minimap.gd fx.gd sfx.gd
scenes/    main.tscn (main.gd가 모든 것을 코드로 구성)
assets/    외부 에셋 (아래 크레딧)
audio/     tools/gen_audio.py 로 절차 생성한 효과음
tools/     개발용: measure.gd(모델 크기), shot.gd(자동 스크린샷), sim.gd(헤드리스 웨이브 검증), test_melee_wall.gd(벽 너머 근접 공격 차단 테스트), fps_probe.gd(FPS 측정), serve_web.py(웹 빌드 로컬 서버), gen_audio.py
```

## 에셋 크레딧 / 라이선스

| 에셋 | 출처 | 라이선스 |
|---|---|---|
| 권총(service_pistol), 볼트액션 소총, 드럼통, 도로 방벽, 덮개 씌운 차, 쓰레기통, 타이어, 나무 상자, 가로등, 탄약 상자, 구급상자, 고목, 쓰레기 봉투, 연료통, 군용 상자 | [Poly Haven](https://polyhaven.com/models) | CC0 |
| PBR 텍스처: worn_asphalt, dark_brick_wall, rusty_metal_sheet, concrete_wall_008, damaged_concrete_floor | [Poly Haven](https://polyhaven.com/textures) | CC0 |
| HDRI: kloppenheim_02_puresky | [Poly Haven](https://polyhaven.com/hdris) | CC0 |
| 리볼버, 산탄총, 기관단총, 돌격소총 (Ultimate Gun Pack) | [Quaternius / OpenGameArt](https://opengameart.org/content/low-poly-guns-pack) | CC0 |
| 애니메이션 좀비 (SPAWN/IDLE/WALK/RUN/ATK/HIT/DEAD) | [ImageParSeconde/Animated-Zombie](https://github.com/ImageParSeconde/Animated-Zombie) | Boost Software License 1.0 (`assets/zombie/LICENSE`) |
| 한글 폰트 Noto Sans KR (웹 빌드용) | [Google Fonts](https://github.com/google/fonts/tree/main/ofl/notosanskr) | SIL OFL 1.1 (`assets/fonts/OFL.txt`) |
| 효과음 | 직접 절차 생성 (`tools/gen_audio.py`) | — |
