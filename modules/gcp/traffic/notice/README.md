# DR 공지 정적 페이지 (GCS 버킷)

External LB의 기본 백엔드(`google_compute_backend_bucket.notice`, Cloud CDN 사용)가 가리키는 GCS 버킷에 올리는 공지 페이지입니다.
외부 폰트, 이미지, CDN, API 호출이 전혀 없는 단일 HTML 파일입니다. CSS와 SVG 로고·아이콘은 모두 인라인으로 넣었습니다.

| 파일 | 용도 | 상태 배지 |
|---|---|---|
| `index.html` | 서울 주 서비스 장애 감지 → GCP Pilot Light DR 전환 중 (기본) | 시스템 전환 중 |
| `maintenance.html` | DR 운영 종료 → 주 시스템(AWS) Failback, 데이터 동기화 점검 중 | 계획 점검 중 |

디자인 기준은 `app/src/main/resources/templates/fragments/layout.html`(헤더·푸터)와 `static/resources/css/vetcore.css`(컬러 `#00685f`/`#faf8ff`, `.vc-card`·`.vc-badge`·`.vc-btn-primary`)입니다.

## 버킷 설정 정합성 (`../main.tf`)

`website { main_page_suffix = "index.html", not_found_page = "index.html" }` 설정 때문에 루트(`/`)와 존재하지 않는 경로는 모두 **버킷의 `index.html` 객체**를 보여 줍니다.
따라서 현재 노출할 공지는 항상 `index.html` 이름으로 올립니다. Terraform은 수정하지 않았습니다.

## 업로드

```bash
BUCKET=gs://vetcore-gcp-prod-pub-web-gcs-notice-kdt5aws2
cd infra/gcp/traffic/notice

# 장애 전환 공지(기본)를 index.html로 게시
gcloud storage cp index.html "$BUCKET/index.html" \
  --cache-control="no-cache, max-age=0" --content-type="text/html; charset=utf-8"

# 점검 페이지 원본도 함께 보관 (/maintenance.html 로 직접 확인 가능)
gcloud storage cp maintenance.html "$BUCKET/maintenance.html" \
  --cache-control="no-cache, max-age=0" --content-type="text/html; charset=utf-8"
```

`Cache-Control: no-cache`를 쓰면 공지를 바꿨을 때 Cloud CDN과 브라우저가 이전 페이지를 계속 보여 주지 않습니다.

## 공지 전환

```bash
# 장애 공지 → Failback 점검 공지
gcloud storage cp maintenance.html "$BUCKET/index.html" \
  --cache-control="no-cache, max-age=0" --content-type="text/html; charset=utf-8"

# 점검 공지 → 장애 공지
gcloud storage cp index.html "$BUCKET/index.html" \
  --cache-control="no-cache, max-age=0" --content-type="text/html; charset=utf-8"

# CDN에 이미 캐시된 사본이 있으면 무효화 (URL map 이름은 terraform output/콘솔에서 확인)
gcloud compute url-maps invalidate-cdn-cache <URL_MAP_NAME> --path "/*" --async

# 확인
gcloud storage objects describe "$BUCKET/index.html" --format="value(cache_control,content_type)"
```

## 미검증 / 주의

- **공개 읽기 권한:** `traffic/*.tf`에는 버킷 객체 공개 읽기 IAM(`allUsers` → `roles/storage.objectViewer`)이 없습니다. Backend Bucket으로 서빙하려면 이 권한이 필요합니다. 다른 모듈이나 수동 설정으로 부여됐는지는 **미검증**입니다.
- 업로드 명령과 CDN 무효화는 실제 버킷에서 실행해 보지 않았습니다(**미검증**).
- "약 20~25분" 문구는 Pilot Light RTO 목표를 기준으로 한 안내 문구입니다. 실측값이 아니므로 런북 RTO가 바뀌면 `index.html`도 함께 수정하세요.
