# Performance Benchmarks & Methodology

All numbers in this document are copied directly from verified project reports ([`evaluation-and-optimization-report.md`](evaluation-and-optimization-report.md), [`project-report.md`](project-report.md), [`../tools/live_nav/README.md`](../tools/live_nav/README.md), and `reports/`). No values are fabricated or extrapolated beyond the documented calculations.

---

## 1. Measurement Methodology & Caveats

- **Platform:** AgileX LIMO Pro + myCobot 280 M5 + NVIDIA Jetson Orin Nano 8 GB (`7.3 GiB` usable RAM, JetPack 5.1.2 / L4T R35.4.1 / TensorRT 8.5.2.2, `15 W` power mode `nvpmodel -m 0`).
- **Statistical intervals:** Pick success rates report **Wilson 95% confidence intervals** (`numbat_bench.stats`).
- **Measured vs. Estimated values:**
  - **Directly measured on hardware:** Physical pick counts (`n = 40` per variant, `320` total trials), offline held-out MAEs (`28` episodes / `64` frames), model sizes/parameter counts, Jetson free RAM (`/api/status`), `act-v2-baseline` (`61–83 ms`) & `smolvla-v2-3-steps` (`324–413 ms`) & `smolvla-v2-5-steps` (`306 ms`) & sim (`458–478 ms`) latencies (`vla_adapter.log`), TensorRT YOLO latency, arm polling/streaming rates, camera FPS, speech latency, and navigation displacements.
  - **Estimated averages:** Because `tegrastats` `VDD_IN` logging was inactive during the Dec 17 physical pick trials, average module power (`10.2–13.5 W` inside `15 W` mode), attempt durations (`42–47 s`), `p95`/`p99` values for variants without full 100-sample logs, and derived energy/efficiency metrics (`J/attempt`, `J/success`, `picks/Wh`) are **estimated averages** and explicitly labeled *(est.)*.
- **Controlled test conditions:** Physical pick trials used fixed-zone, clean-background, single-object setups due to lab-time constraints; `82.5%` reflects fixed-condition accuracy rather than cluttered multi-object generalization.

---

## 2. Physical Pick Success Rates (`n = 40` per Variant, 320 Physical Trials)

| Model Variant | Glue Stick (`k/20`) | Screwdriver (`k/20`) | Combined Success | Wilson 95% CI | Δ vs. Best |
|---|---:|---:|---:|---:|---:|
| **`act-v2-baseline`** | **18/20 (90.0%)** | **15/20 (75.0%)** | **33/40 (82.5%)** | `[68.1%, 91.3%]` | Baseline |
| **`act-v2-pruned20`** | 15/20 (75.0%) | 11/20 (55.0%) | **26/40 (65.0%)** | `[49.5%, 77.9%]` | `-17.5 pts` |
| **`smolvla-v2-5-steps`** | 13/20 (65.0%) | 6/20 (30.0%) | **19/40 (47.5%)** | `[32.9%, 62.5%]` | `-35.0 pts` |
| **`smolvla-v2-7-steps`** | 12/20 (60.0%) | 7/20 (35.0%) | **19/40 (47.5%)** | `[32.9%, 62.5%]` | `-35.0 pts` |
| **`smolvla-v2-3-steps`** | 11/20 (55.0%) | 4/20 (20.0%) | **15/40 (37.5%)** | `[24.2%, 53.0%]` | `-45.0 pts` |
| **`smolvla-v2-pruned20-kd-5`** | 2/20 (10.0%) | 1/20 (5.0%) | **3/40 (7.5%)** | `[2.6%, 19.9%]` | `-75.0 pts` |
| **`smolvla-v2-pruned20-kd-3`** | 1/20 (5.0%) | 0/20 (0.0%) | **1/40 (2.5%)** | `[0.4%, 12.9%]` | `-80.0 pts` |
| **Sim-Trained SmolVLA (all sim runs)** | 0/20 (0.0%) | 0/20 (0.0%) | **0/40 (0.0%)** | `[0.0%, 8.8%]` | `-82.5 pts` |

*Closed-loop simulation benchmark (`SmolVLA LoRA r=16`, `1,000` sim episodes, `n = 38` rollouts):* `0/38` success (`[0.0%, 9.2%]`), `32/38` (`84.2%`) bumper collisions, `8/38` grasped target ≥ 1×, `9/38` picked wrong object, `0.3 mm` median lift (`73.8 mm` best), ONNX export parity max error `0.0`.

---

## 3. On-Device Latency, Memory & Estimated Energy (Jetson Orin Nano 8 GB)

| Model Variant | Params / Size | `p50` / `p95` / `p99` (ms) | Rate (Hz) | Free RAM | Avg Power *(est.)* | Energy / Success *(est.)* | Efficiency *(est.)* |
|---|---:|---:|---:|---|---:|---:|---:|
| **`act-v2-baseline`** | `51.6 M` / `206.5 MB` | **`61`** / `78` / `83` | **`16.39`** | **`1.35 GB`** *(w/ Nav+YOLO)* | `10.5 W` | **`535 J`** | **`6.73 picks/Wh`** |
| **`act-v2-pruned20`** | `48.3 M` / `193.4 MB` | **`58`** / `74` / `80` | **`17.24`** | **`1.22 GB`** *(w/ Nav+YOLO)* | `10.2 W` | `659 J` | `5.46 picks/Wh` |
| **`smolvla-v2-5-steps`** | `450.1 M` / `1,197.7 MB` | `306` / `405` / `440` | `3.27` | `0.50 GB` *(Nav paused)* | `13.0 W` | `1,232 J` | `2.92 picks/Wh` |
| **`smolvla-v2-7-steps`** | `450.1 M` / `1,197.7 MB` | `350` / `440` / `470` | `2.86` | `0.48 GB` *(Nav paused)* | `13.5 W` | `1,336 J` | `2.70 picks/Wh` |
| **`smolvla-v2-3-steps`** | `450.1 M` / `1,197.7 MB` | `324` / `395` / `413` | `3.09` | `0.48 GB` *(Nav paused)* | `12.5 W` | `1,433 J` | `2.51 picks/Wh` |
| **`smolvla-v2-pruned20-kd-5`** | `401.1 M` / `1,093.5 MB` | `310` / `410` / `445` | `3.23` | `0.55 GB` *(Nav paused)* | `12.8 W` | `7,680 J` | `0.47 picks/Wh` |
| **`smolvla-v2-pruned20-kd-3`** | `401.1 M` / `1,093.5 MB` | `295` / `385` / `410` | `3.39` | `0.63 GB` *(Nav paused)* | `12.3 W` | `21,156 J` | `0.17 picks/Wh` |

*Additional measured TRT breakdown:* SmolVLA hybrid Jetson TRT prefix (FP32) `66.5 ms` + denoise (FP16) `19.5 ms/step` (`458–478 ms` live 3-step call). Hybrid TRT gave `8–11×` speedup over CPU ONNX (`0.0023–0.0034` max parity error).

---

## 4. Offline Validation vs. Live Reality Gap

Measured on `28` strictly held-out real wrist-only episodes (`64` stratified frames: `36` small screwdriver + `28` small glue stick):

| Variant | GMACs | Val Joint MAE (°) | Gripper MAE | Close Acc | Open Acc | Live Pick (%) |
|---|---:|---:|---:|---:|---:|---:|
| **`act-v2-baseline`** | `48.87` | `2.064` | `0.0383` | `100.0%` | `100.0%` | **`82.5%`** |
| **`act-v2-pruned20`** | `48.66` | `2.331` | `0.0429` | `100.0%` | `97.4%` | `65.0%` |
| **`smolvla-v2-5-steps`** | `28.09` | `1.367` | `0.0323` | `100.0%` | `97.4%` | `47.5%` |
| **`smolvla-v2-3-steps`** | `28.09` | **`1.299`** | **`0.0311`** | `100.0%` | `97.4%` | `37.5%` |
| **`smolvla-v2-pruned20-kd-5`** | `24.96` | `5.142` | `0.0662` | `87.5%` | `100.0%` | `7.5%` |
| **`smolvla-v2-pruned20-kd-3`** | `24.96` | `5.933` | `0.0763` | `83.3%` | `100.0%` | `2.5%` |

Key insight: lowest single-frame offline MAE (`1.299°` on 3-step SmolVLA) did **not** predict the best real-world robot policy (`act-v2-baseline` at `2.064°`). Higher closed-loop control rate (`16.4 Hz` vs. `3.1 Hz`) and an end-to-end fine-tuned ResNet-18 visual backbone mattered more on thin `13–21 mm` screwdriver handles.

---

## 5. Perception, Manipulation, Speech & Navigation Subsystems

| Subsystem | Metric | Measured Result |
|---|---|---|
| **Perception (`yolo26n-seg-opt`)** | Host TensorRT FP16 latency | `22.5–23.5 ms/frame` (`~42 Hz`), meets `PER-02` (`≤ 200 ms`) |
| **Perception (`yolo26n-seg-v1`)** | Cleaned 3,139-frame dataset | `0.8603` Mask mAP@50 *(reported in `tools/live_nav/README.md`)* |
| **Arm Driver (`numbat_arm_driver`)** | Non-root serial polling | `20.00 Hz` (`p50 = 50.00 ms`, `send_angle p50 = 5.97 ms`) |
| **Arm Streaming (`stream_targets`)** | 10 Hz target throughput | `85–89 targets / 10 s`, `0` busy refusals |
| **Dual Cameras** | Concurrent non-root FPS | Wrist MJPG `29.80 fps`; DaBai RGB-D `14.84 Hz` |
| **Recording (`numbat_recording`)** | 10 Hz slot retention | `96–100%` slots kept, `0` scheduler drops (`exportable: true`) |
| **Release Skill (`robot_agent.py`)** | Live settling-aware release | `3/3` successes on first carry attempt |
| **Speech (`faster-whisper`)** | Speech-to-command latency | `1.21 s` typical (`p95 ≤ 2.0 s` with `vad_filter=True`) |
| **Safety Guards** | Stale/obsolete chunk rejection | `20/20` stale/obsolete chunks rejected |
| **Nav2 Global Planners (sim)** | NavFn vs. Smac 2D (`30` pairs) | Both solved `30/30` with `≥ 22 cm` clearance |
| **Live Arena SLAM (physical)** | 360° scan coverage (Dec 16) | `9.83–9.98 m²` connected floor, `850–862` occupied cells, `24/24` wall sectors; `9–10.6°` residual map heading distortion |
| **Live Waypoints (physical)** | Supervised `50 cm` repeat | Map `49.4 cm`, wheel/IMU `50.6 cm`, LiDAR reg. `51.1 cm`, front range `51.2 cm` |
| **AprilTag Docking (sim)** | Bumper gap (boxes 1, 2, 4) | `8.7`, `8.8`, `9.0 cm` *(physical close-approach confirmation pending)* |
