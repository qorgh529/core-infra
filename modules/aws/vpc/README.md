# `modules/aws/vpc`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/aws-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/aws-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/aws-prod` 기준으로 읽습니다.

- **담당:** 네트워크·DR / **리뷰(부담당):** EKS
- **적용 단계:** 1단계(④)
- **역할:** VPC, 퍼블릭·프라이빗 앱(`internal-elb`, `karpenter.sh/discovery` 태그)·프라이빗 DB 서브넷, IGW, NAT, 라우트 테이블, VGW, 관리 EC2(SSM 전용), DR 장애 주입용 Route 53 DNS Firewall 규칙 그룹

## 파일 구성

| 파일 | 역할 |
|---|---|
| `common_variables.tf` | 공통 태그·이름 변수 (모든 루트·모듈이 같은 내용이어야 함, `make check-common-vars`) |
| `locals.tf` | root_name 로컬 (naming은 main.tf) |
| `main.tf` | VPC, 서브넷 3계층, IGW, NAT, 라우트 테이블, VGW, SSM 전용 관리 EC2(IAM·SG 포함), DNS Firewall 장애 주입 규칙 |
| `outputs.tf` | 다른 모듈·운영자가 쓰는 출력값 |
| `variables.tf` | 이 모듈 전용 입력 변수 (envs 루트에서 값·다른 모듈 출력이 배선됨) |
| `versions.tf` | Terraform·프로바이더 버전 제약 |

## 핵심·주의사항

- 관리 EC2는 인바운드 규칙이 없습니다(SSH 22 미개방). 접속은 SSM Session Manager로만 합니다.
- DNS Firewall 규칙 그룹은 VPC에 연결하지 않습니다. DR 리허설 때만 수동으로 연결합니다.
