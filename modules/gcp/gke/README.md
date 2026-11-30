# modules/gcp/gke [예약]

GKE 클러스터, `system` 노드풀(평시 앱 Pod 0, DR용).

아직 `.tf` 파일이 없습니다. 구현 시 다른 모듈과 동일한 `common_variables.tf`를 포함하고 `envs/gcp-prod`에서 `module "gke"`로 호출합니다. 입력: `module.vpc.*`, `module.iam.*`.
