# Repository Agent Instructions

Guidance for AI coding agents working in this repository.

## 1. Keep Documentation & Work Log Accurate
- After meaningful experiments, bug fixes, training runs, or design pivots, append a concise dated entry (`YYYY-MM-DD — What was tried / problem -> solution`) to [`docs/work-log.md`](docs/work-log.md).
- Never invent benchmark numbers, capabilities, or hardware verification results; clearly distinguish measured results from estimates and hardware-tested features from simulation-only or experimental code.

## 2. Repository Workflow & Configuration
- Work on feature branches and keep commits scoped and descriptive (Conventional Commits preferred).
- Keep object, box, arena, and model parameters in `config/*.yaml` — never hardcode them inside ROS 2 nodes or UI layers.
- Preserve historical specs (`context/`), decision records (`context/04-decisions-and-reporting.md`), and experiment reports (`reports/`), as automated tests in `tools/tests/` check their structural consistency.

## 3. No Large Binaries, Weights, or Secrets in Git
- **Never commit** raw recordings, rosbags, `.zip` datasets, or model weights (`*.safetensors`, `*.pt`, `*.onnx`, `*.engine`, `*.trt`).
- **Never commit** `.env` files, passwords, API tokens, private keys, or unblurred photos of people.

## 4. Robot & Architecture Boundaries
- Keep ML/PyTorch/LeRobot packages **out of `ros2_ws/`** (`vla/`, `laptop/`, `perception/`, `bench/`, `tools/`, `docs/`, `context/` must retain `COLCON_IGNORE`). Connect ML policies to ROS 2 through `vla/policy/` and `numbat_vla_adapter`.
- **Never use `sudo`** on the target robot.
- Keep safety guards active on live runs (`numbat_chunk_guard`, `SAF-03` heartbeat, speed/joint clamping, and physical E-STOP readiness).

## 5. Verification Before Finishing
- Run relevant unit tests (e.g., `python -m numbat_config`, `pytest vla/policy/tests -p no:cacheprovider`, or Docker `colcon test`) after code changes.
- Check `git status` and `git diff` before committing to ensure no unintended artifacts, weights, datasets, or secrets are staged.
