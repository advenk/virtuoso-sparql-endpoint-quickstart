#!/bin/bash

# Docker Container Resource Monitoring Script
# Monitors CPU, memory, and network usage of the Hindi SPARQL container

CONTAINER_NAME="${1:-hindi-sparql}"
OUTPUT_FILE="docker_monitor_$(date +%Y%m%d_%H%M%S).csv"

echo "Monitoring Docker Container: $CONTAINER_NAME"
echo "Output file: $OUTPUT_FILE"

# Create CSV header
echo "Timestamp,CPU%,Memory%,Memory_MB,Network_RX_MB,Network_TX_MB,Block_IO_MB" > "$OUTPUT_FILE"

# Check if container exists
if ! docker ps --format "table {{.Names}}" | grep -q "^$CONTAINER_NAME$"; then
    echo "Container '$CONTAINER_NAME' not found!"
    echo "Available containers:"
    docker ps --format "table {{.Names}}"
    exit 1
fi

echo "Container found. Starting monitoring..."
echo "Press Ctrl+C to stop monitoring"

# Monitor loop
while true; do
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    # Get container stats
    stats=$(docker stats --no-stream --format "table {{.CPUPerc}}\t{{.MemPerc}}\t{{.MemUsage}}\t{{.NetIO}}\t{{.BlockIO}}" "$CONTAINER_NAME" | tail -n 1)
    
    # Parse stats
    cpu_percent=$(echo "$stats" | awk '{print $1}' | sed 's/%//')
    mem_percent=$(echo "$stats" | awk '{print $2}' | sed 's/%//')
    mem_usage=$(echo "$stats" | awk '{print $3}' | sed 's/MiB//')
    net_io=$(echo "$stats" | awk '{print $4}')
    block_io=$(echo "$stats" | awk '{print $5}')
    
    # Parse network IO (format: "1.2MB/3.4MB")
    net_rx=$(echo "$net_io" | cut -d'/' -f1 | sed 's/MB//')
    net_tx=$(echo "$net_io" | cut -d'/' -f2 | sed 's/MB//')
    
    # Parse block IO (format: "1.2MB/3.4MB")
    block_read=$(echo "$block_io" | cut -d'/' -f1 | sed 's/MB//')
    block_write=$(echo "$block_io" | cut -d'/' -f2 | sed 's/MB//')
    block_total=$(echo "$block_read + $block_write" | bc 2>/dev/null || echo "0")
    
    # Write to CSV
    echo "$timestamp,$cpu_percent,$mem_percent,$mem_usage,$net_rx,$net_tx,$block_total" >> "$OUTPUT_FILE"
    
    # Display current stats
    echo -ne "\r$timestamp | CPU: ${cpu_percent}% | Memory: ${mem_percent}% (${mem_usage}MB) | Network: ${net_rx}MB↓/${net_tx}MB↑"
    
    sleep 5
done 