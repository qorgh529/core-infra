# EKS 클러스터 수동 생성 체크리스트 및 변경 기록

- 담당: EKS 담당 (대조: CI/CD 담당, DR 구조 확인: 네트워크·DR 담당)
- 원칙: 최초 생성은 AWS 콘솔 + 아래 체크리스트 완료, 이후 변경은 AWS CloudShell CLI(`aws eks`)로 수행하고 변경 전후 `describe` 결과를 기록합니다.

## 1. 사전 조건 (Terraform 완료 확인)
- [ ] `aws/vpc` 적용 완료 (서브넷 태그 `kubernetes.io/role/internal-elb=1`, `karpenter.sh/discovery=vetcore-aws-prod-pri-app-eks` 확인)
- [ ] `aws/iam` 적용 완료 (클러스터 역할, MNG 노드 역할, Karpenter 노드 역할·SQS·EventBridge 확인)

## 2. 최초 생성 체크리스트
- [ ] 클러스터 이름: `vetcore-aws-prod-pri-app-eks`
- [ ] Kubernetes 버전: `1.32` (팀 합의 버전 기재)
- [ ] 클러스터 IAM 역할: `vetcore-aws-prod-sec-app-role-eks-cluster`
- [ ] VPC / 서브넷: 기존 `aws/vpc`에서 생성한 프라이빗 앱 서브넷(`2a`, `2c`) 선택
- [ ] 인증 모드: `API_AND_CONFIG_MAP`
- [ ] 컨트롤 플레인 로그: `api`, `audit`, `authenticator` 활성화
- [ ] 관리형 노드 그룹(`system`): `vetcore-aws-prod-pri-app-ng-system` (상시 기동, 노드 역할 `vetcore-aws-prod-sec-app-role-eks-node`)
- [ ] 관리형 애드온: `vpc-cni`, `kube-proxy`, `coredns` 버전 확인 (Container Insights 애드온은 설치하지 않음 — Grafana + VictoriaMetrics 사용)
- [ ] 생성 완료 후 `aws/irsa` 적용 (OIDC 조회, `lbc`/`keda`/`karpenter`/`eso`/`monitoring` IRSA, Karpenter Access Entry `EC2_LINUX`)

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
