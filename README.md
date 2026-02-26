# Local Dev Infra

로컬 개발환경용 인프라 서비스를 Docker Compose로 구성한 프로젝트입니다.

## 서비스

| 서비스 | 포트 | 설명 |
|--------|------|------|
| PostgreSQL 16 | 5432 | 관계형 데이터베이스 |
| Redis 7 | 6379 | 인메모리 캐시 / 메시지 브로커 |
| Langfuse V2 | 3000 | LLM 관측성 플랫폼 |
| RedisInsight | 5540 | Redis 관리 웹 인터페이스 |
| pgAdmin 4 | 5050 | PostgreSQL 관리 웹 인터페이스 |
| Portainer CE | 9000 | Docker 웹 대시보드 |

## 사전 요구사항

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) 또는 Docker Engine

## 설치 및 설정

### 1. 환경변수 파일 생성

```bash
cp .env.example .env
```

`.env` 파일을 열고 아래 필수 값을 채워주세요.

| 변수 | 필수 | 설명 |
|------|------|------|
| `POSTGRES_PASSWORD` | ✅ | PostgreSQL 비밀번호 |
| `NEXTAUTH_SECRET` | ✅ | Langfuse NextAuth 시크릿 (랜덤 base64 문자열) |
| `SALT` | ✅ | Langfuse 비밀번호 해싱용 salt (랜덤 base64 문자열) |
| `PGADMIN_PASSWORD` | ✅ | pgAdmin 관리자 비밀번호 |
| `POSTGRES_USER` | - | PostgreSQL 유저 (기본값: `postgres`) |
| `POSTGRES_DB` | - | PostgreSQL 기본 DB (기본값: `postgres`) |
| `PGADMIN_EMAIL` | - | pgAdmin 관리자 이메일 (기본값: `admin@local.dev`) |

`NEXTAUTH_SECRET`과 `SALT`는 아래 명령어로 생성할 수 있습니다.

```bash
openssl rand -base64 32
```

### 2. 서비스 시작

```bash
./run.sh start
```

## 실행 스크립트

`run.sh`로 모든 서비스를 관리합니다.

```bash
./run.sh start           # 모든 서비스 백그라운드 시작
./run.sh stop            # 모든 서비스 중지
./run.sh restart         # 재시작
./run.sh status          # 서비스 상태 확인
./run.sh logs            # 전체 로그 스트리밍
./run.sh logs langfuse   # 특정 서비스 로그 (postgres | redis | langfuse | redisinsight | pgadmin | portainer)
```

## 서비스별 접속 가이드

### PostgreSQL

```
Host     : localhost
Port     : 5432
User     : .env의 POSTGRES_USER
Password : .env의 POSTGRES_PASSWORD
Database : .env의 POSTGRES_DB
```

### Redis

```
Host : localhost
Port : 6379
```

### Langfuse

브라우저에서 `http://localhost:3000` 접속 후 회원가입하면 관리자 계정이 생성됩니다.

### RedisInsight

브라우저에서 `http://localhost:5540` 접속 후 Redis 연결 시 Host는 `redis`, Port는 `6379`를 사용합니다.

### pgAdmin

```
Host     : localhost
Port     : 5050
Email    : .env의 PGADMIN_EMAIL (기본값: admin@local.dev)
Password : .env의 PGADMIN_PASSWORD
```

브라우저에서 `http://localhost:5050` 접속 후 로그인합니다. 서버 연결 시 Host는 `postgres`, Port는 `5432`를 사용합니다.

### Portainer

브라우저에서 `http://localhost:9000` 최초 접속 시 관리자 계정을 생성합니다.
이후 **Get Started** → **local** 을 선택하면 로컬 Docker 환경 전체를 관리할 수 있습니다.
