# VetCore Infra

> **안내**: 5인 팀 최종 프로젝트 VetCore의 코드를 팀원 동의를 받아 옮긴 사본입니다.
>
> - 원본: [bespin-CORE/infra](https://github.com/bespin-CORE/infra) (기준 커밋 [`472d0b5`](https://github.com/bespin-CORE/infra/commit/472d0b537c30e339c74e378fd13620ffeddb22b9))
> - 기간: 2026.11~2026.12
> - 담당([qorgh529](https://github.com/qorgh529)): CI/CD, GitOps, 모니터링, 로그, 알림 / 비용 관리는 공동
> - 함께 보기: [core-app](https://github.com/qorgh529/core-app) · [core-gitops](https://github.com/qorgh529/core-gitops)
> - 이 사본에서는 GitHub Actions를 꺼 두었습니다. 워크플로 파일은 팀 레포에서 쓰던 그대로입니다.

VetCore 인프라 Terraform

## 프로젝트 요약

희귀질환 반려동물 진료 예약 플랫폼 VetCore의 AWS·GCP 인프라 코드입니다.

- **구조**: AWS 서울(EKS, 2개 AZ)이 Primary, GCP 서울(GKE, Cloud SQL)이 Pilot Light DR입니다.
- **평상시 진입**: Route 53 → CloudFront+WAF → VPC origin → Internal ALB → EKS
- **DR 전환 시 진입**: External HTTPS LB+Cloud Armor → GKE
- **데이터 복제**: GCP DMS로 RDS MySQL 8.4 → Cloud SQL 연속 복제(CDC), 클라우드 간 연결은 HA VPN 터널 2개 + BGP
- **DR 결과**: RTO 33분 20초(판단 20분 + 전환 13분 20초, 목표 1시간), RPO 0.1초 미만(목표 1분)

## 코드 구성

| 경로 | 내용 |
| --- | --- |
| [`bootstrap/aws`](bootstrap/aws), [`bootstrap/gcp`](bootstrap/gcp) | state 버킷, CI 인증(OIDC·WIF) 등 클라우드별 최초 1회 구성 |
| [`envs/aws-prod`](envs/aws-prod), [`envs/gcp-prod`](envs/gcp-prod) | 클라우드별 서비스 루트. `modules/`를 호출 |
| [`modules/aws`](modules/aws) | AWS 모듈 10개 |
| [`modules/gcp`](modules/gcp) | GCP 모듈 7개 |
| [`modules/naming`](modules/naming) | 공통 이름·태그 모듈 1개 |
| [`scripts`](scripts), [`docs/dr/failover-runbook.md`](docs/dr/failover-runbook.md) | DR 전환 스크립트와 런북 |

- plan은 PR에서 자동으로 검증하고 apply는 사람이 수행합니다. ([plan.yml](.github/workflows/plan.yml))
- 운영 로그 분석용 Athena 저장 쿼리 6종이 있고 쿼리당 스캔 상한은 1GB입니다. ([athena-ops.tf](envs/aws-prod/athena-ops.tf))
- 실제 tfvars와 state는 커밋하지 않습니다. 값 구조는 각 루트의 `terraform.tfvars.example`을 참고합니다.

## 로컬 검증

`terraform`과 `tflint`가 필요하며 자격 증명 없이 실행합니다.

```bash
make check
```
