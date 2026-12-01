# `modules/aws/iam`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** EKS / **리뷰(부담당):** CI/CD
- **적용 단계:** 4단계(⑨ 클러스터 수동 생성 전)
- **역할:** EKS 클러스터 IAM 역할, MNG 노드 역할, Karpenter 노드 역할·인스턴스 프로파일·인터럽션 SQS 큐·EventBridge 규칙
- **후속 작업:** 적용 후 `docs/clusters/eks.md` 체크리스트에 따라 EKS 클러스터를 수동 생성하고 `modules/aws/pod-identity`를 적용합니다.

## 파일 구성

| 파일 | 역할 |
|---|---|
| `common_variables.tf` | 공통 태그·이름 변수 (모든 루트·모듈이 같은 내용이어야 함, `make check-common-vars`) |
| `locals.tf` | naming 모듈 호출, 노드 관리형 정책 목록·Karpenter 이벤트 패턴 |
| `main.tf` | EKS 클러스터 역할, MNG 노드 역할, Karpenter 노드 역할·인스턴스 프로파일, 인터럽션 SQS 큐·큐 정책, EventBridge 규칙·대상 |
| `outputs.tf` | 다른 모듈·운영자가 쓰는 출력값 |
| `variables.tf` | 이 모듈 전용 입력 변수 (envs 루트에서 값·다른 모듈 출력이 배선됨) |
| `versions.tf` | Terraform·프로바이더 버전 제약 |

## 핵심·주의사항

- EKS 클러스터 자체는 Terraform이 만들지 않습니다. 이 출력값으로 사람이 수동 생성합니다 (`docs/clusters/eks.md`).
