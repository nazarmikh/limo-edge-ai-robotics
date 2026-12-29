# Technical Design Decisions

This document summarizes the key engineering decisions and trade-offs made during development. For the complete chronological decision log (`DEC-001`–`DEC-021`), see [`../context/04-decisions-and-reporting.md`](../context/04-decisions-and-reporting.md).

---

## ADR-01: Choose ACT (`51.6 M`) Over Larger VLAs for On-Device Production
- **Context:** The Jetson Orin Nano provides `~7.3 GiB` shared RAM (`15 W` mode) and must run drivers, SLAM/AMCL, TensorRT YOLO-seg, and manipulation simultaneously.
- **Options Considered:** `act-v2` (`51.6 M`), `smolvla-v2` (`450.1 M`), `X-VLA` (`900 M`), `OpenVLA` (`7B`), `π₀` (`3B`).
- **Decision:** Deploy **`act-v2-baseline`** as the production pick policy; reject `X-VLA`/`OpenVLA`/`π₀` on memory budget grounds (`docs/budget.md`) and retain `smolvla-v2` as a language-conditioned research comparison.
- **Outcome:** `act-v2-baseline` achieved **`82.5%` physical picks (`33/40`)**, **`~61 ms` e2e `p50` (`16.4 Hz`)**, and **`1.35 GB` free RAM** alongside Nav + YOLO. `smolvla-v2` reached `47.5%` (`19/40`) at `306–470 ms` and required pausing Nav + YOLO.

## ADR-02: Split ROS 2 Runtime from ML Training & Use Hybrid TensorRT 8.5 Engines
- **Context:** The Jetson host runs JetPack 5.1.2 (L4T R35.4.1, Python 3.8, CUDA 11.4, TensorRT 8.5.2.2), which cannot natively run modern LeRobot `0.7.0` / PyTorch eagerly without exhausting RAM.
- **Decision:** Enforce strict isolation (`COLCON_IGNORE` outside `ros2_ws/`), communicate via a lightweight IPC/TCP protocol (`vla/policy/` + `numbat_vla_adapter`), and deploy 3-stage ONNX → **TensorRT 8.5 hybrid precision** engines (FP32 prefix + FP16 denoise for SmolVLA; FP16/FP32 for ACT and YOLO-seg).
- **Outcome:** Delivered an `8–11×` speedup over CPU ONNX with `0.0023–0.0034` max parity error while keeping the ROS 2 Jazzy container clean and reproducible.

## ADR-03: Pivot from Scripted Expert & Web Jogging to Kinesthetic Hybrid Recording
- **Context:** Collecting hundreds of real demonstrations within bounded lab sessions proved too slow via Cartesian/joint web jogging and brittle with the scripted top-down IK expert.
- **Decision:** Build a two-button **kinesthetic hybrid recorder** (`vla/recording/kinesthetic_rec.py`): relax servos, guide the arm by hand from carry pose to the object, then trigger scripted gripper close and return to carry pose.
- **Outcome:** Enabled collection of **330 raw pick episodes** across all 4 classes with `0` scheduler drops (after fixing `MultiThreadedExecutor` timer starvation and adding `stream_targets` to `numbat_arm_driver`).

## ADR-04: Wrist-Camera-Only Direct Framing & Automated Jump Filtering
- **Context:** Initial 4-class, 2-camera SmolVLA runs spun right on the robot because training demonstrations mixed search/spin-right motions with direct approaches, and `33/330` episodes contained single-frame joint wrap/encoder spikes (`78°–359°`).
- **Decision:** Reject adjacent-frame joint jumps `> 45.0°`, screen out search-spin episodes (`max |dJ1| <= 30.0°`), fix mislabeled glue sticks with clamped gripper targets (`0.05`), and drop the static base camera from pick policies.
- **Outcome:** Dropped TRT latency by `~25%`, removed background/human-arm confounders, eliminated the spin-right failure mode, and raised offline close accuracy from `4.2%` to **`100.0%`**.

## ADR-05: Keep Unpruned ACT Over 20% FFN-Pruned SmolVLA + KD
- **Context:** Course/edge optimization experiments evaluated 20% structured FFN pruning, mixed-precision INT8 PTQ, and teacher-student knowledge distillation (`vla/optimize/`).
- **Decision:** Do **not** deploy 20% FFN-pruned SmolVLA (`2.5–7.5%` live success) despite offline KD improving MAE from `12.86°` to `5.14°–6.25°`.
- **Outcome:** At `~25 cm` arm reach, `5°–6°` joint error translates to `~2.2–2.6 cm` TCP error — wider than a `13–21 mm` screwdriver handle. Flow-matching Euler integration amplified those per-step errors across steps. Mixed-precision INT8 PTQ remains the most promising future compression path (`1.57°` offline MAE on SmolVLA, `2.066°` on ACT).

## ADR-06: Settling-Aware Release Skill for myCobot Gravity Sag
- **Context:** Mission Control's release skill previously waited on `arm_driver`'s strict `3.0°` / `8.0 s` completion check after a `1.5 s` target delay, stalling against myCobot 280 servo sag under gravity (`3.2–4.9°` steady-state error on the forward-down pose).
- **Decision:** Update `tools/demo/robot_agent.py` to dispatch immediately (`duration_s=0.0`), wait with a settling-aware predicate (`wait_settled`: `6.0°` tolerance or `< 0.5°` motion over `0.6 s` after `1.2 s`), hold gripper open for `2.2 s`, and retry `carry()` up to 3 times.
- **Outcome:** Verified **`3/3` live releases** on the first carry attempt.

## ADR-07: Config-Driven Single Source of Truth & Mock-First CI
- **Context:** Hardcoded class names, arena dimensions, or hardware-only tests block iteration between lab sessions and risk silent drift across perception, navigation, and UI.
- **Decision:** Store all object, box, arena, robot-limit, and model specs in `config/*.yaml` (validated by JSON Schema via `numbat_config`), use string class names in ROS 2 interfaces, and pair every subsystem with a mock/CI suite (`numbat_mock`, `sim_up.sh --e2e`, `fake_robot.py`).
- **Outcome:** Changes to object specs or arena sizes require zero code edits, and regressions are caught automatically before robot lab time.
