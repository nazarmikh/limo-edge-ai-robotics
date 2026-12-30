# Documentation Index

## Portfolio & Engineering Reference

- [`architecture.md`](architecture.md): Distributed system architecture, Mermaid diagram, 17 ROS 2 packages, non-ROS modules, and capability maturity matrix.
- [`hardware-and-requirements.md`](hardware-and-requirements.md): Robot/sensor/Jetson hardware specs, software environments, and 8 GB RAM envelope.
- [`deployment.md`](deployment.md): Local Docker, hardware-free rehearsal, live-nav E2E simulation, isolated `uv` VLA env, and on-Jetson deployment steps.
- [`design-decisions.md`](design-decisions.md): Key engineering ADRs and trade-offs (ACT vs. SmolVLA, TensorRT 8.5 hybrid precision, kinesthetic recording, pruning/KD analysis, release settling fix).
- [`benchmarks.md`](benchmarks.md): Verified pick accuracy, latency (`p50`/`p95`/`p99`), RAM, estimated energy efficiency, perception, arm, speech, and navigation benchmarks.
- [`assets/edge-ai-mobile-manipulation-demo.mp4`](assets/edge-ai-mobile-manipulation-demo.mp4): Main narrated portfolio demo video (`1:15`, `1080p @ 30 fps`, `13.2 MB`).

## System Reports & History

- [`project-report.md`](project-report.md): Consolidated engineering report across all subsystems, problem/solution log, and Dec 17 physical evaluation.
- [`evaluation-and-optimization-report.md`](evaluation-and-optimization-report.md): Detailed model, optimization, simulation, and rubric evaluation report.
- [`work-log.md`](work-log.md): Chronological plain-English log of experiments, bugs, and design pivots.
- [`topics.md`](topics.md): ROS 2 topic, action, service, and QoS contract.
- [`budget.md`](budget.md): Jetson 8 GB memory, GPU-time, and roofline planning budget.

## Operational Runbooks & Protocols

- [`dev-setup.md`](dev-setup.md): Jazzy dev container, RViz/WSL2 mirrored networking, and robot connection troubleshooting.
- [`optimization-protocol.md`](optimization-protocol.md): Fixed VLA optimization protocol, calibration set spec, and live A/B rules.
- [`lab-runbook.md`](lab-runbook.md): Pre-session checklist, safety/E-stop, power-mode check, `lab_up.sh`, rosbag presets, and data copy.
- [`session-plan-template.md`](session-plan-template.md): Per-session slot and data-collection template.
- [`demo-runbook.md`](demo-runbook.md): Demo-day roles, setup timeline, command-path checks, and recovery steps.
- [`vla-scripted-collection.md`](vla-scripted-collection.md): Scripted expert VLA collection design with self-reset (`DEC-018`).
- [`demonstration-protocol.md`](demonstration-protocol.md): Operator protocol and pre/post-session checklist for scripted VLA sessions.
