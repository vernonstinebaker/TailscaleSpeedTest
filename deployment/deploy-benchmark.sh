#!/bin/bash
set -euo pipefail

# TailscaleSpeedTest Benchmark Service Deployment Script for Ubuntu 24.04

BENCHMARK_DIR="${BENCHMARK_DIR:-$HOME/tools/benchmark}"
BENCHMARK_USER="${BENCHMARK_USER:-$(whoami)}"
SWIFT_URL="https://download.swift.org/swift-6.0.3-release/ubuntu2404/swift-6.0.3-RELEASE-ubuntu24.04.tar.gz"
SWIFT_DIR="/opt/swift-6.0.3"
REPO_URL="${REPO_URL:-https://github.com/vernonstinebaker/TailscaleSpeedTest.git}"
BENCHMARK_DOMAIN="${BENCHMARK_DOMAIN:-benchmark.example.com}"

echo "=== Creating benchmark directory ==="
mkdir -p "$BENCHMARK_DIR"

echo "=== Checking for Swift ==="
if ! command -v swift &> /dev/null || ! swift --version | grep -q "Swift version 6"; then
    echo "Installing Swift 6.0.3..."
    sudo mkdir -p "$SWIFT_DIR"
    curl -fsSL "$SWIFT_URL" | sudo tar xz -C /opt --strip-components=1
    sudo ln -sf "$SWIFT_DIR/usr/bin/swift" /usr/local/bin/swift
    echo 'export PATH="/opt/swift-6.0.3/usr/bin:$PATH"' >> ~/.bashrc
    export PATH="/opt/swift-6.0.3/usr/bin:$PATH"
fi

echo "=== Installing dependencies ==="
sudo apt-get update
sudo apt-get install -y git curl libcurl4-openssl-dev libxml2-dev libssl-dev

echo "=== Cloning repository ==="
if [ -d "$BENCHMARK_DIR/repo" ]; then
    cd "$BENCHMARK_DIR/repo"
    git pull
else
    git clone "$REPO_URL" "$BENCHMARK_DIR/repo"
    cd "$BENCHMARK_DIR/repo"
fi

echo "=== Building benchmark service ==="
cd "$BENCHMARK_DIR/repo"
swift build --product TailscaleSpeedTestBenchmarkService -c release

echo "=== Installing binary ==="
cp .build/release/TailscaleSpeedTestBenchmarkService "$BENCHMARK_DIR/benchmark-service"

echo "=== Creating systemd service ==="
cat > /tmp/benchmark-service.service << EOF
[Unit]
Description=TailscaleSpeedTest Benchmark Service
After=network.target

[Service]
Type=simple
User=${BENCHMARK_USER}
WorkingDirectory=${BENCHMARK_DIR}
Environment="BENCHMARK_HOST=127.0.0.1"
Environment="BENCHMARK_PORT=9387"
ExecStart=${BENCHMARK_DIR}/benchmark-service
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

sudo mv /tmp/benchmark-service.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable benchmark-service
sudo systemctl restart benchmark-service

echo "=== Checking service status ==="
sleep 2
sudo systemctl status benchmark-service --no-pager

echo ""
echo "=== Deployment complete ==="
echo "Benchmark service running on 127.0.0.1:9387"
echo ""
echo "Add this to your Caddy config:"
echo ""
echo "${BENCHMARK_DOMAIN} {"
echo "    reverse_proxy 127.0.0.1:9387"
echo "}"
echo ""
echo "Then: sudo systemctl reload caddy"
