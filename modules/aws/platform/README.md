# modules/aws/platform [예약]

EKS 플랫폼 Helm 릴리스 — Argo CD·ESO·LBC·KEDA·Karpenter·Prometheus Agent·VictoriaMetrics·vmalert·Grafana·mysqld_exporter·Fluent Bit(`aws-for-fluent-bit`), `ng-system` 노드 배치.

아직 `.tf` 파일이 없습니다. 구현 시 다른 모듈과 동일한 `common_variables.tf`를 포함하고 `envs/aws-prod`에서 `module "platform"`으로 호출합니다. 입력: `module.eks.*`(cluster_name·endpoint·CA로 helm·kubernetes provider 구성), `module.pod_identity.*`(역할 ARN을 차트 values에 주입).
