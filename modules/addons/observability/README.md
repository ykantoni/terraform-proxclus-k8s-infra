# Observability Addon Module

Dashboards, scrape config and alerts on top of `modules/addons/prometheus`
(kube-prometheus-stack) for the GPU and Longhorn. The Postgres equivalents live
with the app, in the apps repo's `postgres/monitoring.yaml`.

## Responsibilities

- a `ServiceMonitor` for every `longhorn-manager` pod (port `manager`, `/metrics`)
- a `PrometheusRule` with GPU and Longhorn alerts (`charts/observability`)
- the dashboards in `dashboards/`, as ConfigMaps labelled `grafana_dashboard=1`

GPU metrics come from dcgm-exporter, which `modules/addons/gpu-operator` already
scrapes. Each part is skipped when its addon is off.

## Dashboards

Grafana's sidecar loads them from ConfigMaps in any namespace, tagged `homelab`:

| Dashboard | Shows |
| --- | --- |
| GPU (NVIDIA DCGM) | model, utilization, tensor-core and memory-bandwidth activity, VRAM, clocks, PCIe, temperature, power, energy, and which pod holds the GPU |
| Longhorn storage | node readiness, volume robustness and state, per-volume throughput, IOPS and latency, filesystem fill, node storage, manager resource use |
| PostgreSQL primary / standby | up and role, connections, transactions, rows, cache hit ratio, locks, long transactions, deadlocks, temp files, database, WAL and volume size, replication lag, largest tables |

Edits made in Grafana's UI are overwritten on the next apply. To keep one,
export the dashboard JSON over the file in `dashboards/`.

## Useful queries

| What | PromQL |
| --- | --- |
| GPU utilization | `DCGM_FI_DEV_GPU_UTIL` |
| Tensor-core activity (LLM inference) | `DCGM_FI_PROF_PIPE_TENSOR_ACTIVE * 100` |
| VRAM used % | `DCGM_FI_DEV_FB_USED / (DCGM_FI_DEV_FB_USED + DCGM_FI_DEV_FB_FREE) * 100` |
| GPU energy, kWh over 24h | `increase(DCGM_FI_DEV_TOTAL_ENERGY_CONSUMPTION[24h]) / 3.6e9` |
| Pod holding the GPU | `DCGM_FI_DEV_FB_USED{exported_pod!=""}` (labels `exported_namespace`, `exported_pod`) |
| Unhealthy Longhorn volumes | `longhorn_volume_robustness != 1` (1 healthy, 2 degraded, 3 faulted) |
| Longhorn storage used % per node | `longhorn_node_storage_usage_bytes / longhorn_node_storage_capacity_bytes * 100` |
| Volume write latency, seconds | `longhorn_volume_write_latency / 1e9` |
| PVC filesystem fill % | `kubelet_volume_stats_used_bytes / kubelet_volume_stats_capacity_bytes * 100` |
| Postgres up | `pg_up` (label `namespace` is the server) |
| Postgres transactions/s | `sum by (namespace) (rate(pg_stat_database_xact_commit[5m]))` |
| Postgres connections % | `sum by (namespace) (pg_stat_database_numbackends) / on (namespace) pg_settings_max_connections * 100` |
| Postgres cache hit ratio | `sum by (namespace) (rate(pg_stat_database_blks_hit[5m])) / (sum by (namespace) (rate(pg_stat_database_blks_hit[5m])) + sum by (namespace) (rate(pg_stat_database_blks_read[5m])))` |
| Postgres replication lag | `pg_replication_lag_seconds and on (namespace) pg_replication_is_replica == 1` |

Units to watch: DCGM reports VRAM in MiB and energy in mJ; Longhorn reports
latency in nanoseconds.

## Alerts

| Alert | Fires when |
| --- | --- |
| GPUExporterDown | dcgm-exporter not scraped for 10m |
| GPUHot | a GPU above 85°C for 10m |
| GPUPCIeReplays | more than 10 PCIe retries in 15m |
| LonghornVolumeDegraded | a volume degraded for 10m |
| LonghornVolumeFaulted | a volume with no healthy replica for 2m |
| LonghornNodeNotReady / LonghornDiskNotReady | a node or disk not ready for 5m |
| LonghornNodeStorageAlmostFull | a node's Longhorn storage above 85% for 15m |

Full volumes are left to kube-prometheus-stack's own
`KubePersistentVolumeFillingUp`. Alertmanager has no receivers configured, so
alerts show in Prometheus and Grafana but notify nobody.
