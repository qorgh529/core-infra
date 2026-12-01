# `modules/naming`

> **Child module (리소스 생성 없음):** 모든 루트와 모듈이 호출하는 이름·태그 계산 모듈입니다. `<project>-<cloud>-<env>-<zone>-<tier>-<resource>` 규칙에 따른 이름과 필수 태그(라벨)를 한곳에서 만듭니다.

## 파일 구성

| 파일 | 역할 |
|---|---|
| `versions.tf` | Terraform 최소 버전 (프로바이더 없음, 순수 계산 모듈) |
| `variables.tf` | 입력: project·cloud·env·dr_role·team·owner·cost_center·managed_by·lifecycle_tag |
| `main.tf` | `locals`로 접두사, 기본 태그·라벨, 티어 태그, 리소스별 이름 맵(`names`) 계산 |
| `outputs.tf` | `prefix`, `names`, `default_tags`(AWS), `default_labels`(GCP), `tier_tags` |

## 핵심·주의사항

- 새 리소스를 추가하면 `main.tf`의 `names` 맵에 키를 먼저 추가합니다. 그다음 모듈에서 `module.naming.names.<키>`로 참조합니다. 이름 문자열을 직접 조합하지 마세요.
- 이 모듈에는 `common_variables.tf`가 없습니다. 입력은 호출하는 쪽이 공통 변수를 그대로 넘겨 줍니다.
- 이름·태그 규칙을 바꾸면 모든 리소스 이름이 바뀔 수 있습니다(교체 위험). 반드시 4개 루트 모두 plan으로 영향을 확인하세요.
