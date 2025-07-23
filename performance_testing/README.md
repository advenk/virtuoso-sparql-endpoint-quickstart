# Performance Testing Tools

This directory contains comprehensive tools for testing and monitoring your SPARQL endpoint performance.

## Quick Start

### 1. Quick Performance Check
```bash
./quick_test.sh http://your-endpoint:8890/sparql
```

### 2. Comprehensive Performance Test
```bash
python3 performance_test.py --endpoint http://your-endpoint:8890/sparql
```

### 3. Load Testing
```bash
./load_test.sh http://your-endpoint:8890/sparql
```

### 4. Docker Monitoring (if running locally)
```bash
./monitor_docker.sh container-name
```

## Tools Overview

| Tool | Purpose | Usage |
|------|---------|-------|
| `performance_test.py` | Comprehensive Python-based tester | `python3 performance_test.py --endpoint URL` |
| `quick_test.sh` | Quick performance check | `./quick_test.sh URL` |
| `load_test.sh` | Load testing with multiple tools | `./load_test.sh URL` |
| `monitor_docker.sh` | Real-time Docker monitoring | `./monitor_docker.sh container-name` |
| `run_local_tests.sh` | Complete local testing suite | `./run_local_tests.sh` |
| `run_performance_tests.sh` | Complete server-side testing | `./run_performance_tests.sh` |
| `test_queries.sparql` | Collection of test queries | Use with any SPARQL client |
| `PERFORMANCE_TESTING_GUIDE.md` | Detailed documentation | Reference guide |

## Expected Performance

For a well-configured Virtuoso endpoint with ~3M triples:
- **Response Time**: < 1 second for most queries
- **Throughput**: 20-30 queries per second
- **Concurrent Users**: 10-20 simultaneous users
- **Success Rate**: 100%

## Configuration

Adjust Virtuoso memory settings in the main `Dockerfile`:
```dockerfile
ENV VIRT_PARAMETERS_NUMBEROFBUFFERS=4000      # Increase for more RAM
ENV VIRT_PARAMETERS_MAXDIRTYBUFFERS=800       # 20% of NUMBEROFBUFFERS
```

See `PERFORMANCE_TESTING_GUIDE.md` for detailed instructions and optimization tips. 