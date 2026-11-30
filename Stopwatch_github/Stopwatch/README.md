# ⏱️ Stopwatch with Lap Time Memory (Verilog / Basys3)

최대 **5개의 Lap Time을 저장·조회**할 수 있는 스톱워치를 Verilog로 설계하고 **Basys3 FPGA 보드**에 구현한 개인 미니 프로젝트입니다.

- **개발 기간**: 2026.10 (발표 2026.10.19)
- **개발 환경**: Xilinx Vivado, Verilog HDL
- **타깃 보드**: Digilent Basys3 (Artix-7, 100 MHz 시스템 클럭)

---

## 1. 주요 기능

| 기능 | 설명 |
|---|---|
| Stopwatch | Run / Stop / Clear, Up / Down 카운트 방향 전환 (msec·sec·min·hour) |
| Lap Time | Lap 버튼으로 현재 시간을 화면에 고정, **내부 시간은 계속 진행** |
| Lap Time 저장 | Lap 진입 시 시간을 자동 저장 (최대 5개), `sw[5:1]`로 원하는 기록 조회 |
| 표시 전환 | `sw0`으로 `sec.msec` ↔ `hour.min` 표시 전환, 가운데 점은 0.5초 간격 점멸 |

## 2. 보드 입출력

![board io](docs/images/board_io.png)

| 입력/출력 | 보드 | 기능 |
|---|---|---|
| `btnR` | 오른쪽 버튼 | Run / Stop |
| `btnL` | 왼쪽 버튼 | Clear |
| `btnU` | 위 버튼 | Mode (Up/Down 카운트 전환) |
| `btnD` | 아래 버튼 | Lap (진입/해제) |
| `rst` | 가운데 버튼 | Reset |
| `sw0` | SW0 | 표시 전환 (0: sec.msec / 1: hour.min) |
| `sw[5:1]` | SW1~SW5 | 저장된 1~5번째 Lap Time 조회 (하나만 ON일 때 동작) |
| `fnd_com`, `fnd_font` | 4-digit FND | 시간 표시 |

## 3. Block Diagram

### Top
![top](docs/images/block_top.png)

버튼 입력 → **BTN Debounce** → **Control Unit(FSM)** → **Datapath(카운터 + Lap 레지스터 + 저장 메모리)** → **FND Controller** 구조입니다.

### Control Unit FSM
![fsm](docs/images/fsm.png)

| State | 출력 | 전이 |
|---|---|---|
| STOP | run_stop=0 | btn_run_stop → RUN, btn_clear → CLEAR, btn_mode → MODE |
| RUN | run_stop=1 | btn_lap → LAP, btn_run_stop → STOP |
| LAP | run_stop=1, lap=1, save=1 | btn_lap → RUN, btn_run_stop → STOP |
| CLEAR | clear=1 | 다음 클럭에 STOP |
| MODE | mode 토글 | 다음 클럭에 STOP |

### Datapath
![datapath](docs/images/datapath.png)

- `tick_gen_100Hz` → msec(0~99) → sec(0~59) → min(0~59) → hour(0~23) 카운터 체인
- **Lap 레지스터**: Lap 진입 시점의 시간을 고정하여 출력
- **저장 메모리(5개)**: Lap 진입 1회당 정확히 1개만 저장 (save 신호를 edge 펄스로 변환)
- **자리올림 중 저장 방지**: carry tick이 전파되는 클럭에는 저장을 1클럭 미뤄 시간이 어긋난 값이 저장되지 않도록 처리
- **출력 우선순위**: 저장 기록 조회(`sw[5:1]`) > Lap 고정값 > 현재 시간
- `sw[5:1]`은 2단 동기화 플립플롭을 거쳐 사용

### FND Controller
![fnd](docs/images/fnd_controller.png)

- 100 MHz → 800 Hz 분주 후 자리 선택 카운터로 4자리 다이나믹 구동
- digit splitter로 각 값을 1의 자리/10의 자리로 분리, `sw0`에 따라 표시 그룹 선택
- msec 값으로 가운데 dot 점멸 (0~49: ON, 50~99: OFF)

## 4. Simulation

### Control Unit
`STOP → RUN → STOP → MODE → STOP → RUN → STOP → CLEAR → STOP → RUN → LAP` 순서로 상태 전이와 출력 확인. MODE/CLEAR 상태는 1클럭만 유지됨.

![sim cu](docs/images/sim_control_unit.png)

### Datapath
- Lap 진입 순간의 시간이 해제될 때까지 고정 출력, 내부 시간은 계속 진행
- `save=1`이 유지되어도 `lap_count`는 1만 증가
- `sw[5:1]`로 저장된 Lap Time(0.03초, 0.07초) 조회 확인

![sim dp](docs/images/sim_datapath.png)

### FND Controller
- `sw_display_mode` 변화에 따라 `sec.msec` ↔ `hour.min` 표시 전환
- msec 값에 따른 dot 점멸, `fnd_com`과 `fnd_font`의 타이밍 일치 확인

![sim fnd](docs/images/sim_fnd_controller.png)

## 5. 파일 구조

```
├── src/
│   ├── stopwatch.v          # Top + stopwatch_datapath, tick_counter, tick_gen_100hz
│   ├── control_unit.v       # 버튼 입력 기반 FSM
│   ├── btn_debounce.v       # 8-bit shift register 디바운스 + rising edge 검출
│   └── fnd_controller.v     # 7-segment FND 구동
├── sim/
│   ├── tb_control_unit.v
│   ├── tb_datapath.v
│   └── tb_fnd_controller.v
├── constraints/
│   └── Basys-3-Master.xdc   # 핀 배치
└── docs/
    ├── stopwatch_presentation.pdf
    └── images/
```

## 6. 결과 및 고찰

**결과**
1. 버튼 4개로 Run / Stop / Clear / Count 방향 전환이 가능한 Stopwatch 구현
2. 버튼 1개로 Lap Time 활성화·해제 (Stopwatch 시간은 계속 진행)
3. 최대 5개의 Lap Time 저장 및 스위치 5개로 조회

**고찰**
- Block Diagram을 먼저 작성하고 그에 맞춰 RTL을 작성하는 설계 흐름을 익힘
- Control Unit(FSM)과 Datapath를 분리하는 구조에 대한 이해
- 모듈별 Simulation plan을 세우고 파형으로 검증하는 과정 학습
- 아쉬운 점: 시간 내에 Watch / Alarm 기능까지 확장하지 못함
