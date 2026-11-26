# GKE 클러스터 수동 생성 체크리스트 및 변경 기록

- 담당: 앱·GKE 담당 (대조: 데이터 담당, DR 구조 확인: 네트워크·DR 담당)
- 원칙: 최초 생성은 GCP 콘솔 + 아래 체크리스트 완료, 이후 변경은 GCP Cloud Shell CLI(`gcloud container`)로 수행하고 변경 전후 `describe` 결과를 기록합니다.

## 1. 사전 조건 (Terraform 완료 확인)
- [ ] `modules/gcp/vpc` (`envs/gcp-prod`) 적용 완료 (GKE 서브넷 `vetcore-gcp-prod-pri-app-subnet` 및 보조 대역 `pods`, `services` 확인)
- [ ] `modules/gcp/iam` (`envs/gcp-prod`) 적용 완료 (노드 SA `vetcore-prod-gke-node`, `eso`·`grafana` GSA 및 Workload Identity 바인딩 확인)

## 2. 최초 생성 체크리스트
- [ ] 클러스터 이름: `vetcore-gcp-prod-pri-app-gke`
- [ ] 위치 유형: Standard 존 단위 (`asia-northeast3-a`)
- [ ] 네트워크 / 서브넷: 기존 `modules/gcp/vpc` (`envs/gcp-prod`) 네트워크 및 `pods`/`services` 보조 대역 연결
- [ ] 프라이빗 노드 활성화, 컨트롤 플레인 CIDR 고정
- [ ] Workload Identity Federation for GKE 활성화 (`<PROJECT_ID>.svc.id.goog`)
- [ ] 시스템 노드 풀(`vetcore-gcp-prod-pri-app-np-system`): 상시 1대 (중앙 Grafana, VictoriaMetrics, Argo CD, ESO 운영), SA `vetcore-prod-gke-node`
- [ ] 앱 노드 풀(`vetcore-gcp-prod-pri-app-np-app`): 평소 `min = 0` (Pilot Light 비용 통제), SA `vetcore-prod-gke-node`
- [ ] 기본 Ops Agent/추가 상용 에이전트 미설치 (Prometheus Agent + `mysqld_exporter` -> 중앙 VictoriaMetrics 사용)

## 3. 검증 명령
```sh
gcloud container clusters describe vetcore-gcp-prod-pri-app-gke --zone asia-northeast3-a --format="yaml(name,currentMasterVersion,status,workloadIdentityConfig,nodePools[].{name:name,initialNodeCount:initialNodeCount,autoscaling:autoscaling})"
kubectl get nodes -o wide
```

## 4. 이후 변경 기록 (CLI · 전후 `describe`)

| 일시 | 작업자 | 사유 | 실행 명령 | 변경 전 `describe` 요약 | 변경 후 `describe` 요약 | 대조자 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| YYYY-MM-DD | (이름) | 최초 생성 확인 | `gcloud container clusters describe ...` | — | (프로젝트 ID/IP 마스킹 후 기록) | (이름) |

## 5. Phase 2 연결
- [ ] GKE Ingress가 만든 NEG 이름을 `gke_neg_name`에 기입하고 `envs/gcp-prod`를 `enable_cluster_resources = true`로 재적용 → `modules/gcp/traffic`의 NEG `data` 조회·백엔드 서비스·헬스체크 생성
