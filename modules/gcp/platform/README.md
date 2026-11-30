# modules/gcp/platform [예약]

GKE 플랫폼 Helm 릴리스 — Argo CD·ESO·KEDA, `system` 노드풀 배치.

아직 `.tf` 파일이 없습니다. 구현 시 다른 모듈과 동일한 `common_variables.tf`를 포함하고 `envs/gcp-prod`에서 `module "platform"`으로 호출합니다. 입력: `module.gke.*`(helm·kubernetes provider 구성), `module.iam.*`(eso GSA).
