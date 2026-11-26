# EKS 클러스터 수동 생성 체크리스트 및 변경 기록

- 담당: EKS 담당 (대조: CI/CD 담당, DR 구조 확인: 네트워크·DR 담당)
- 원칙: 최초 생성은 AWS 콘솔 + 아래 체크리스트 완료, 이후 변경은 AWS CloudShell CLI(`aws eks`)로 수행하고 변경 전후 `describe` 결과를 기록합니다.

## 1. 사전 조건 (Terraform 완료 확인)
- [ ] `modules/aws/vpc` (`envs/aws-prod`) 적용 완료 (서브넷 태그 `kubernetes.io/role/internal-elb=1`, `karpenter.sh/discovery=vetcore-aws-prod-pri-app-eks` 확인)
- [ ] `modules/aws/iam` (`envs/aws-prod`) 적용 완료 (클러스터 역할, MNG 노드 역할, Karpenter 노드 역할·SQS·EventBridge 확인)

## 2. 최초 생성 체크리스트
- [ ] 클러스터 이름: `vetcore-aws-prod-pri-app-eks`
- [ ] Kubernetes 버전: `1.32` (팀 합의 버전 기재)
- [ ] 클러스터 IAM 역할: `vetcore-aws-prod-sec-app-role-eks-cluster`
- [ ] VPC / 서브넷: 기존 `modules/aws/vpc` (`envs/aws-prod`)에서 생성한 프라이빗 앱 서브넷(`2a`, `2c`) 선택
- [ ] 인증 모드: `API_AND_CONFIG_MAP`
- [ ] 컨트롤 플레인 로그: `api`, `audit`, `authenticator` 활성화
- [ ] 관리형 노드 그룹(`system`): `vetcore-aws-prod-pri-app-ng-system` (상시 기동, 노드 역할 `vetcore-aws-prod-sec-app-role-eks-node`)
- [ ] 관리형 애드온: `vpc-cni`, `kube-proxy`, `coredns` 버전 확인 (Container Insights 애드온은 설치하지 않음 — Grafana + VictoriaMetrics 사용)
- [ ] 관리형 애드온 `eks-pod-identity-agent` 설치 (EKS Pod Identity 사용, OIDC 공급자 불필요)
- [ ] 엔드포인트 액세스: 최초 생성 시 임시 `Public+Private`(퍼블릭 허용 CIDR을 작업자 IP로 제한), 부트스트랩 완료 후 `Private Only`로 전환
- [ ] 생성 완료 후 `envs/aws-prod`를 `enable_cluster_resources = true`로 재적용(Phase 2) → `modules/aws/pod-identity` (EKS Pod Identity 역할·연결 `lbc`/`karpenter`/`eso`/`db_backup`, Karpenter Access Entry `EC2_LINUX`)
- [ ] 부트스트랩 완료 후 `Private Only` 전환: `aws eks update-cluster-config --name vetcore-aws-prod-pri-app-eks --resources-vpc-config endpointPublicAccess=false,endpointPrivateAccess=true`

> **`Private Only` CloudShell 제약:** AWS CloudShell은 퍼블릭 네트워크에서 실행되므로 `Private Only` 엔드포인트에 `kubectl`/`eksctl`로 직접 접속할 수 없습니다. `aws eks` API 호출(describe/update)은 CloudShell에서 가능하지만, `kubectl` 작업은 Bastion/VPN/SSM Session Manager(관리 EC2) 경유로 수행합니다.
>
> **`drift.yml` 전제:** 클러스터가 `destroy`된 상태에서는 `modules/aws/pod-identity` (`envs/aws-prod`, `enable_cluster_resources = true`)(EKS 클러스터 `data` 조회)·`modules/gcp/traffic` (`envs/gcp-prod`)(GKE NEG `data` 조회) plan이 실패하므로 드리프트 점검은 클러스터 기동 상태에서 실행합니다.

## 3. 검증 명령
```sh
aws eks describe-cluster --name vetcore-aws-prod-pri-app-eks --query 'cluster.{version:version,status:status,endpoint:endpoint,logging:logging}'
aws eks describe-nodegroup --cluster-name vetcore-aws-prod-pri-app-eks --nodegroup-name vetcore-aws-prod-pri-app-ng-system --query 'nodegroup.{status:status,scalingConfig:scalingConfig,instanceTypes:instanceTypes}'
kubectl get nodes -o wide
```

## 4. 이후 변경 기록 (CLI · 전후 `describe`)

| 일시 | 작업자 | 사유 | 실행 명령 | 변경 전 `describe` 요약 | 변경 후 `describe` 요약 | 대조자 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| YYYY-MM-DD | (이름) | 최초 생성 확인 | `aws eks describe-cluster ...` | — | (민감 ID/ARN 마스킹 후 기록) | (이름) |
