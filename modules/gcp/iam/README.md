# `modules/gcp/iam`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/gcp-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/gcp-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/gcp-prod` 기준으로 읽습니다.

- **담당:** 앱·GKE / **리뷰(부담당):** 데이터
- **적용 단계:** 4단계(⑩ GKE 수동 생성 전 적용 가능)
- **역할:** GKE 노드 SA(`vetcore-prod-gke-node`), ESO GSA(`vetcore-prod-eso`), 중앙 Grafana GSA(`vetcore-prod-grafana`, `roles/monitoring.viewer`), Workload Identity 바인딩
