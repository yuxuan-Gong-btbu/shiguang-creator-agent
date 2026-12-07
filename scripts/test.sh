#!/bin/zsh
set -euo pipefail
PROJECT_DIR="${0:A:h:h}"
mkdir -p "$PROJECT_DIR/.build/module-cache"
COMMON=("$PROJECT_DIR/Sources/Models.swift" "$PROJECT_DIR/Sources/AgentCore.swift" "$PROJECT_DIR/Sources/Agent.swift" "$PROJECT_DIR/Sources/SnapshotOCR.swift")
swiftc -swift-version 5 -module-cache-path "$PROJECT_DIR/.build/module-cache" "${COMMON[@]}" "$PROJECT_DIR/Sources/SelfTests.swift" "$PROJECT_DIR/Tests/StorageTest.swift" -o "$PROJECT_DIR/.build/storage-test"
"$PROJECT_DIR/.build/storage-test"
swiftc -swift-version 5 -module-cache-path "$PROJECT_DIR/.build/module-cache" "${COMMON[@]}" "$PROJECT_DIR/Tests/AgentIntegration.swift" -o "$PROJECT_DIR/.build/agent-integration"
"$PROJECT_DIR/.build/agent-integration"
swiftc -swift-version 5 -module-cache-path "$PROJECT_DIR/.build/module-cache" "${COMMON[@]}" "$PROJECT_DIR/Tests/AgentCoreTest.swift" -o "$PROJECT_DIR/.build/agent-core-test"
"$PROJECT_DIR/.build/agent-core-test"
python3 "$PROJECT_DIR/core/agent_core.py" >/dev/null
python3 "$PROJECT_DIR/eval/run_eval.py" --judge deterministic >/dev/null
echo "PASS: Python core and 30-case deterministic evaluation"
