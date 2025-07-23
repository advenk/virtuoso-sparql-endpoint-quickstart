# Hindi DBpedia SPARQL Endpoint Performance Testing Guide

## 🎯 **Overview**

This guide provides comprehensive performance and load testing for your Hindi DBpedia SPARQL endpoint. The testing covers:

- **Basic Query Performance**: Response times for simple queries
- **Complex Query Performance**: Multi-join and aggregation queries
- **Concurrent Load Testing**: Multiple simultaneous users
- **Memory Usage**: Resource consumption analysis
- **Docker Container Monitoring**: Real-time resource tracking

## 🛠️ **Prerequisites**

### **Required Software**
```bash
# Python dependencies
pip install requests psutil

# Optional load testing tools
sudo apt-get install apache2-utils siege  # Ubuntu/Debian
brew install apache2-utils siege          # macOS
```

### **Test Environment**
- SPARQL endpoint running at `http://localhost:8890/sparql`
- Docker container named `hindi-sparql`
- Sufficient system resources for testing

## 🧪 **Testing Tools**

### **1. Python Performance Tester (`performance_test.py`)**

Comprehensive testing with detailed metrics:

```bash
# Basic testing
python3 performance_test.py

# Custom endpoint
python3 performance_test.py --endpoint http://localhost:8890/sparql

# Load testing with custom parameters
python3 performance_test.py --threads 20 --duration 120

# Skip memory testing (faster)
python3 performance_test.py --skip-memory
```

**What it tests:**
- Basic query response times
- Complex query performance
- Concurrent load (configurable threads)
- Memory usage patterns
- System resource utilization

### **2. Shell Load Tester (`load_test.sh`)**

Quick load testing with multiple tools:

```bash
# Test local endpoint
./load_test.sh

# Test remote endpoint
./load_test.sh http://95.217.58.54:8890/sparql
```

**What it tests:**
- Apache Bench load testing 
- Siege load testing
- Custom concurrent load testing
- Resource monitoring during load
- Query complexity testing

### **3. Docker Monitor (`monitor_docker.sh`)**

Real-time container resource monitoring:

```bash
# Monitor default container
./monitor_docker.sh

# Monitor specific container
./monitor_docker.sh hindi-sparql
```

**What it monitors:**
- CPU usage percentage
- Memory usage and percentage
- Network I/O (upload/download)
- Block I/O (disk operations)
- Real-time CSV logging

## 📊 **Expected Performance Metrics**

### **Baseline Performance (Single User)**
- **Simple Count Query**: < 0.5 seconds
- **Complex Join Query**: < 2 seconds
- **Aggregation Query**: < 3 seconds
- **Text Search**: < 1 second

### **Load Testing Targets**
- **Concurrent Users**: 10-50 users
- **Queries per Second**: 5-20 QPS
- **Response Time**: < 5 seconds under load
- **Success Rate**: > 95%

### **Resource Usage**
- **Memory**: 2-4 GB (depending on data size)
- **CPU**: 10-30% under normal load
- **Disk I/O**: Minimal (data is in memory)
- **Network**: Varies with query complexity

## **Testing Scenarios**

### **Scenario 1: Basic Performance Test**
```bash
# Quick performance check
python3 performance_test.py --skip-memory
```

**Expected Results:**
- All basic queries complete in < 1 second
- Complex queries complete in < 3 seconds
- No failed queries

### **Scenario 2: Load Testing**
```bash
# Start monitoring in background
./monitor_docker.sh &

# Run load test
./load_test.sh http://YOUR_SERVER_IP:8890/sparql

# Stop monitoring (Ctrl+C)
```

**Expected Results:**
- Sustained 10-20 QPS
- Response times < 5 seconds
- Memory usage stable
- CPU usage < 50%

### **Scenario 3: Stress Testing**
```bash
# High load test
python3 performance_test.py --threads 50 --duration 300
```

**Expected Results:**
- System remains responsive
- No memory leaks
- Graceful degradation under extreme load

## 📈 **Performance Optimization**

### **Virtuoso Configuration Tuning**

Based on your server resources, adjust these parameters in the Dockerfile:

```dockerfile
ENV VIRT_PARAMETERS_NUMBEROFBUFFERS=4000      # Increase for more RAM
ENV VIRT_PARAMETERS_MAXDIRTYBUFFERS=800       # 20% of NUMBEROFBUFFERS
```

**Memory Guidelines:**
- **4GB RAM**: 2000 buffers
- **8GB RAM**: 4000 buffers
- **16GB RAM**: 8000 buffers
- **32GB+ RAM**: 16000 buffers

### **System Optimization**

```bash
# Increase file descriptor limits
echo "* soft nofile 65536" >> /etc/security/limits.conf
echo "* hard nofile 65536" >> /etc/security/limits.conf

# Optimize kernel parameters
echo "net.core.somaxconn = 65535" >> /etc/sysctl.conf
echo "net.ipv4.tcp_max_syn_backlog = 65535" >> /etc/sysctl.conf
sysctl -p
```

## 🔍 **Troubleshooting**

### **Common Issues**

1. **High Response Times**
   - Check memory usage
   - Verify buffer settings
   - Monitor disk I/O

2. **Memory Issues**
   - Increase buffer settings
   - Check for memory leaks
   - Monitor swap usage

3. **Connection Failures**
   - Check Docker resource limits
   - Verify network connectivity
   - Review container logs

### **Debug Commands**

```bash
# Check container status
docker ps
docker logs hindi-sparql

# Monitor resources
docker stats hindi-sparql

# Check system resources
htop
free -h
df -h
```

## 📋 **Performance Report Template**

After running tests, document your results:

```markdown
# Performance Test Report

## Test Environment
- Server: [Specifications]
- RAM: [Amount]
- CPU: [Cores/Speed]
- Network: [Bandwidth]

## Test Results
- Basic Query Performance: [Average times]
- Complex Query Performance: [Average times]
- Load Test Results: [QPS, response times]
- Memory Usage: [Peak usage]
- CPU Usage: [Peak usage]

## Recommendations
- [Optimization suggestions]
- [Resource requirements]
- [Scaling considerations]
```

## **Next Steps**

1. **Run baseline tests** to establish performance baseline
2. **Conduct load tests** to determine capacity limits
3. **Optimize configuration** based on results
4. **Monitor in production** for ongoing performance
5. **Scale resources** as needed for growth

## **Support**

If you encounter issues:
1. Check container logs: `docker logs hindi-sparql`
2. Monitor resources: `./monitor_docker.sh`
3. Review test results for patterns
4. Adjust configuration parameters
5. Consider hardware upgrades if needed 