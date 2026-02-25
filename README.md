# Hive Teaching Lab — Docker Environment

A self-contained Apache Hive 3.1.3 lab for learning HiveQL, ACID transactions, and compaction — no cloud account needed.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     Docker Network: hive-net                │
│                                                             │
│  ┌──────────┐    ┌──────────┐                               │
│  │ NameNode │◄──►│ DataNode │       HDFS Layer              │
│  │ :9870 UI │    │ :9864 UI │                               │
│  │ :8020 RPC│    └──────────┘                               │
│  └────▲─────┘                                               │
│       │                                                     │
│  ┌────┴──────────────────────────────────────────────┐      │
│  │        Apache Hive 3.1.3  (Tez local engine)      │      │
│  │                                                   │      │
│  │  ┌───────────────┐      ┌──────────────────┐     │      │
│  │  │ Hive Metastore│◄────►│  HiveServer2     │     │      │
│  │  │   :9083       │      │  :10000 Thrift   │     │      │
│  │  └───────┬───────┘      │  :10002 Web UI   │     │      │
│  │          │              └────────▲─────────┘     │      │
│  └──────────┼───────────────────────┼───────────────┘      │
│             │                       │                       │
│  ┌──────────▼──────────┐   ┌───────┴──────────┐            │
│  │   MySQL 5.7 :3306   │   │   Hue  :8888     │            │
│  │  (Metastore DB)     │   │   (Web Query UI) │            │
│  └─────────────────────┘   └──────────────────┘            │
└─────────────────────────────────────────────────────────────┘
```

## Components

| Service         | Image                 | Port  | Purpose                        |
|-----------------|-----------------------|-------|--------------------------------|
| NameNode        | apache/hadoop:3.4.1   | 9870  | HDFS master / Web UI          |
| DataNode        | apache/hadoop:3.4.1   | 9864  | HDFS data storage             |
| Hive Metastore  | hive-iti:3.1.3 (built)| 9083  | Schema/table metadata (Thrift)|
| HiveServer2     | hive-iti:3.1.3 (built)| 10000 | SQL endpoint (Tez engine)     |
| MySQL           | mysql:5.7             | 3306  | External metastore database   |
| Hue             | gethue/hue:latest     | 8888  | Web-based SQL editor          |

> `hive-iti:3.1.3` is built locally from `Dockerfile.hive` — it adds the MySQL JDBC driver and bakes `hive-site.xml` into the base `apache/hive:3.1.3` image.

## Requirements

- Docker Engine 24+
- Docker Compose v2+
- **At least 6 GB RAM** allocated to Docker
- ~5 GB disk space for images

## Quick Start

```bash
# 1. Build the custom Hive image and start all services
docker compose up --build -d

# 2. Wait ~90 seconds for all services to initialize
#    (MySQL schema init + NameNode formatting on first run)

# 3. Check that everything is healthy
docker compose ps

# 4. Open the Web UIs:
#    Hue (query editor)  →  http://localhost:8888   (admin / admin)
#    HDFS NameNode       →  http://localhost:9870
#    HiveServer2 UI      →  http://localhost:10002
```

## Connecting via Beeline CLI

```bash
# Open an interactive Beeline session
docker exec -it hiveserver2 beeline -u "jdbc:hive2://localhost:10000/"

# Or run a one-liner query
docker exec hiveserver2 beeline -u "jdbc:hive2://localhost:10000/" -e "SHOW DATABASES;"
```


## Execution Engine

Hive uses **Tez in local mode** — all query execution runs inside the HiveServer2 JVM without a separate YARN cluster. This keeps the lab lightweight while still supporting the full Tez feature set (ACID, vectorization, etc.).

The explain plan for every query is written to the HiveServer2 log (see `hive.log.explain.output=true` in `hive-site.xml`).

```bash
# Live-tail the HiveServer2 log to see query plans
docker exec hiveserver2 bash -c "tail -f /tmp/hive/hive.log"
```

## Verify MySQL Metastore

```bash
docker exec -it metastore-db mysql -u hive -phive_password hive_metastore

# Inside MySQL:
SHOW TABLES;
SELECT TBL_NAME, TBL_TYPE FROM TBLS;
EXIT;
```

## Stop & Clean Up

```bash
# Stop services but keep all data (HDFS, MySQL)
docker compose down

# Stop and wipe all data (fresh start)
docker compose down -v
```

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| Hue shows "could not connect" | Wait 90 s after startup; Hive init takes time |
| `docker compose ps` shows metastore unhealthy | Run `docker logs hive-metastore` — usually a MySQL timing issue; `docker compose restart hive-metastore` |
| HDFS in safe mode | `docker exec namenode hdfs dfsadmin -safemode leave` |
| Port already in use | Change the host port in `docker-compose.yml` (left side of `host:container`) |
| Fresh start needed | `docker compose down -v && docker compose up -d` |
