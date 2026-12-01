# `modules/gcp/traffic`

> **Child module:** 이 폴더는 단독 루트가 아니며 `envs/gcp-prod`에서 `module` 블록으로 호출됩니다. `backend`/`provider`는 `envs/gcp-prod`가 소유하며, 이 폴더에서 직접 `init/apply`하지 않습니다. 아래 "적용" 안내는 `envs/gcp-prod` 기준으로 읽습니다.

- **담당:** 네트워크·DR / **리뷰(부담당):** EKS
- **적용 단계:** 7단계(⑰ `modules/aws/traffic` 직전; Certificate Manager 인증서는 ⑱ DNS CNAME 반영 후 ACTIVE)
- **역할:** 외부 LB(기본 경로 `default_service`에 `lifecycle { ignore_changes }` 적용), 공지 페이지 GCS 버킷 + Cloud CDN, Certificate Manager, GKE NEG(`data` 조회) 백엔드 서비스, Cloud Monitoring Notification Channel·Uptime Check

## 파일 구성

| 파일 | 역할 |
|---|---|
| `common_variables.tf` | 공통 태그·이름 변수 (모든 루트·모듈이 같은 내용이어야 함, `make check-common-vars`) |
| `locals.tf` | naming 모듈 호출, 공지 버킷명·`attach_gke_neg` 로컬 |
| `main.tf` | 고정 IP, 공지 버킷·백엔드 버킷(CDN), GKE NEG 조회·헬스체크·백엔드 서비스, URL Map, Certificate Manager, HTTP/HTTPS 프록시·포워딩 규칙, 알림 채널·업타임 체크 |
| `outputs.tf` | 다른 모듈·운영자가 쓰는 출력값 |
| `variables.tf` | 이 모듈 전용 입력 변수 (envs 루트에서 값·다른 모듈 출력이 배선됨) |
| `versions.tf` | Terraform·프로바이더 버전 제약 |
| `notice/` | DR 공지 정적 HTML (버킷 업로드용) |

## 핵심·주의사항

- URL Map `default_service`는 `ignore_changes`입니다. DR 전환은 사람이 수동으로 하고, Terraform이 되돌리지 않습니다.
- `notice/` 폴더의 정적 페이지를 공지 버킷에 업로드합니다 (`notice/README.md`).
