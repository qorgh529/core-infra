# `modules/gcp/iam`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/gcp-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/gcp-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/gcp-prod` 기준으로 읽습니다.

- **담당:** 앱·GKE / **리뷰(부담당):** 데이터
- **적용 단계:** 4단계(⑩ GKE 수동 생성 전 적용 가능)
- **역할:** GKE 노드 SA(`vetcore-prod-gke-node`), ESO GSA(`vetcore-prod-eso`), 중앙 Grafana GSA(`vetcore-prod-grafana`, `roles/monitoring.viewer`), Workload Identity 바인딩

## 파일 구성

| 파일 | 역할 |
|---|---|
| `common_variables.tf` | 공통 태그·이름 변수 (모든 루트·모듈이 같은 내용이어야 함, `make check-common-vars`) |
| `locals.tf` | naming 모듈 호출, GKE 노드 역할 목록 |
| `main.tf` | GKE 노드 SA·역할, ESO SA·secretAccessor·WI 바인딩, Grafana SA·monitoring.viewer·WI 바인딩 |
| `outputs.tf` | 다른 모듈·운영자가 쓰는 출력값 |
| `variables.tf` | 이 모듈 전용 입력 변수 (envs 루트에서 값·다른 모듈 출력이 배선됨) |
| `versions.tf` | Terraform·프로바이더 버전 제약 |

## 핵심·주의사항

- Workload Identity 바인딩은 GKE 워크로드 풀이 생긴 뒤에만 켭니다(`enable_workload_identity_bindings`).
