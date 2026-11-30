# modules/aws/eks [예약]

EKS 클러스터, `ng-system` MNG(m6i.large, AL2023, 2a/2c, `node-role=system` taint), 애드온 — 현하님 담당.

아직 `.tf` 파일이 없습니다. 구현 시 다른 모듈과 동일한 `common_variables.tf`를 포함하고 `envs/aws-prod`에서 `module "eks"`로 호출합니다. 입력: `module.vpc.*`, `module.iam.*`.
