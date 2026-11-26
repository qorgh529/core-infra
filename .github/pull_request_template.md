## 변경 요약
- **대상 루트:** `bootstrap/aws` · `bootstrap/gcp` · `envs/aws-prod` · `envs/gcp-prod` (변경 모듈: `modules/...`)
- **Phase:** `enable_cluster_resources` = `false`(Phase 1) / `true`(Phase 2)
- **목적:**
- **담당자:**
- **예상 영향 및 롤백 방법:**

## 파괴적 변경 확인
- [ ] `plan` 요약에 `destroy` 또는 `replace(-/+)`가 **없음**
- [ ] `destroy` 또는 `replace(-/+)`가 **있음** → PR 제목/본문 최상단에 `[경고: 파괴적 변경 발생]`을 표기하고, CloudShell에서 읽기 전용 역할로 상세 속성을 확인함

## 리뷰어 및 승인 체크 (CODEOWNERS 미사용)
- [ ] 해당 루트의 **부담당**을 리뷰어로 직접 지정함
- [ ] 파괴적 변경(`destroy`/`replace`)인 경우 **추가 승인자**(EKS 담당 팀장, 단 팀장이 작성자/부담당인 루트는 앱·GKE 담당)도 리뷰어로 직접 지정함
- [ ] `common_variables.tf` 변경 시 루트·모듈 전체 해시 일치 검증(`make check-common-vars`) 통과 확인
- [ ] 실제 `tfvars`, state, 계정 ID, IP, 시크릿이 커밋되지 않았음을 확인함
