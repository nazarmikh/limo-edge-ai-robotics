# Contributing

Thank you for your interest in contributing to this project.

## Development Workflow

1. Create a feature branch from `main` (for example, `feat/arm-settling` or `fix/lidar-calibration`).
2. Keep changes focused and well-scoped. Avoid mixing unrelated refactors with bug fixes or new experiments.
3. Update the relevant configuration in `config/` rather than hardcoding object, box, arena, or model parameters in nodes.
4. Run the verification checks relevant to your change before opening a pull request.
5. Open a pull request summarizing the problem, approach, and verification results (clearly noting anything that could not be tested without physical hardware).

Use Conventional Commit prefixes where helpful (`feat:`, `fix:`, `docs:`, `chore:`, `test:`, `refactor:`).

## Verification

```bash
# Validate YAML configs against schema
python -m numbat_config

# Python packages (CPU-only)
pytest config/tests bench/tests laptop/tests perception/tests perception/detection_eval/tests vla/policy/tests tools/tests -p no:cacheprovider

# Full ROS 2 Jazzy build & tests (Docker)
docker compose build dev
docker compose run --rm dev colcon build
docker compose run --rm dev bash -c "colcon test && colcon test-result --verbose"
docker compose run --rm pytest
```

For VLA training and export tests, use the isolated `uv` environment described in [`vla/env/README.md`](vla/env/README.md).

## Architectural Invariants

- **Single source of truth:** Object classes, arena dimensions, robot limits, and model definitions live in `config/*.yaml` and are validated by `numbat_config`.
- **ML isolation from ROS 2:** Keep PyTorch, LeRobot, Transformers, and PEFT out of `ros2_ws/`. Every top-level folder outside `ros2_ws/` carries a `COLCON_IGNORE` file (checked by `tools/ci/check_colcon_layout.sh`). ML policies connect to ROS 2 through `vla/policy/` and `numbat_vla_adapter`.
- **No large binaries or secrets in Git:** Never commit rosbags, raw recordings, `.zip` datasets, model weights (`*.pt`, `*.onnx`, `*.engine`, `*.safetensors`), `.env` files, API tokens, or unblurred photos of people.
- **Historical specs & reports:** `context/` and `reports/` preserve the original engineering specifications, decision records (`DEC-001`–`DEC-021`), and experimental logs for traceability.

## Hardware Safety Checklist

When running on physical hardware (AgileX LIMO Pro + myCobot 280 M5):

- Do **not** use `sudo` inside the robot workspace/container environment.
- Verify the active `ROS_DOMAIN_ID` and RMW match the target robot before launching nodes.
- Keep one operator next to the physical power switch (hardware E-STOP) during every live run.
- Keep software safety guards enabled: `numbat_chunk_guard` (image-age, obsolete-chunk, and joint-limit checks), `SAF-03` heartbeat, and `arm_driver` workspace/speed clamping.
