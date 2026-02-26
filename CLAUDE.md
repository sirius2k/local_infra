# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 프로젝트 개요

로컬 개발환경용 인프라 서비스를 Docker Compose로 구성한 저장소입니다.

## 서비스

| 서비스 | 컨테이너명 | 포트 |
|--------|-----------|------|
| PostgreSQL 16 | infra-postgres | 5432 |
| Redis 7 (alpine) | infra-redis | 6379 |
| Langfuse V2 | infra-langfuse | 3000 |
| RedisInsight | infra-redisinsight | 5540 |
| pgAdmin 4 | infra-pgadmin | 5050 |
| Portainer CE | infra-portainer | 9000 |

## 주요 명령어

```bash
docker compose up -d        # 모든 서비스 백그라운드 시작
docker compose down         # 서비스 중지
docker compose ps           # 상태 확인
docker compose logs -f      # 전체 로그 스트리밍
docker compose logs -f langfuse  # 특정 서비스 로그
docker compose restart langfuse  # 특정 서비스 재시작
```

## 환경변수 (.env)

`.env` 파일이 필요하며 다음 값을 포함해야 합니다:

- `POSTGRES_PASSWORD` — PostgreSQL 비밀번호
- `NEXTAUTH_SECRET` — Langfuse NextAuth 시크릿 (base64)
- `SALT` — Langfuse 비밀번호 해싱용 salt (base64)
- `PGADMIN_PASSWORD` — pgAdmin 관리자 비밀번호

선택적 오버라이드: `POSTGRES_USER` (기본값: `postgres`), `POSTGRES_DB` (기본값: `postgres`), `PGADMIN_EMAIL` (기본값: `admin@local.dev`)

## Portainer 초기 설정

최초 접속(`http://localhost:9000`) 시 관리자 계정을 생성해야 합니다. 이후 **"Get Started"** → **local** 환경을 선택하면 로컬 Docker 전체를 관리할 수 있습니다.

## 아키텍처 특이사항

- Langfuse는 `langfuse` DB를 별도로 사용하며, 시작 시 자동으로 마이그레이션을 수행합니다. postgres와 redis의 healthcheck가 통과된 후에만 시작됩니다 (`depends_on` + `condition: service_healthy`).
- Redis는 AOF 영속성 모드로 동작합니다 (`--appendonly yes`).
- RedisInsight는 redis의 healthcheck가 통과된 후에만 시작됩니다 (`depends_on` + `condition: service_healthy`).
- pgAdmin은 postgres의 healthcheck가 통과된 후에만 시작됩니다 (`depends_on` + `condition: service_healthy`).
- 볼륨(`postgres_data`, `redis_data`, `redisinsight_data`, `pgadmin_data`, `portainer_data`)은 named volume으로 컨테이너 재생성 시에도 데이터가 유지됩니다.
- Portainer는 `/var/run/docker.sock`을 마운트해 로컬 Docker 데몬에 직접 접근합니다.
