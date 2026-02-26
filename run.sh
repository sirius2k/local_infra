#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMPOSE_FILE="$SCRIPT_DIR/docker-compose.yml"
ENV_FILE="$SCRIPT_DIR/.env"
ENV_EXAMPLE="$SCRIPT_DIR/.env.example"

SERVICES=(postgres redis langfuse redisinsight pgadmin portainer)

# ── 색상 ──────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

info()    { echo -e "${CYAN}[INFO]${RESET}  $*"; }
success() { echo -e "${GREEN}[OK]${RESET}    $*"; }
warn()    { echo -e "${YELLOW}[WARN]${RESET}  $*"; }
error()   { echo -e "${RED}[ERROR]${RESET} $*" >&2; }

# ── 사전 검사 ──────────────────────────────────────────
check_prerequisites() {
  if ! command -v docker &>/dev/null; then
    error "Docker가 설치되어 있지 않습니다."
    exit 1
  fi

  if ! docker info &>/dev/null; then
    error "Docker 데몬이 실행 중이지 않습니다. Docker Desktop을 시작해 주세요."
    exit 1
  fi
}

# ── .env 초기화 ────────────────────────────────────────
check_env() {
  if [[ ! -f "$ENV_FILE" ]]; then
    warn ".env 파일이 없습니다."
    if [[ -f "$ENV_EXAMPLE" ]]; then
      cp "$ENV_EXAMPLE" "$ENV_FILE"
      warn ".env.example → .env 복사 완료."
      warn "필수 값을 채운 후 다시 실행해 주세요: $ENV_FILE"
      warn "  POSTGRES_PASSWORD, NEXTAUTH_SECRET, SALT"
    else
      error ".env.example 파일도 없습니다. .env 파일을 직접 생성해 주세요."
    fi
    exit 1
  fi

  # 필수 변수 확인
  local missing=()
  # shellcheck source=/dev/null
  source "$ENV_FILE"
  [[ -z "${POSTGRES_PASSWORD:-}" ]] && missing+=(POSTGRES_PASSWORD)
  [[ -z "${NEXTAUTH_SECRET:-}" ]]   && missing+=(NEXTAUTH_SECRET)
  [[ -z "${SALT:-}" ]]              && missing+=(SALT)
  [[ -z "${PGADMIN_PASSWORD:-}" ]]  && missing+=(PGADMIN_PASSWORD)

  if [[ ${#missing[@]} -gt 0 ]]; then
    error ".env에 다음 필수 변수가 비어 있습니다: ${missing[*]}"
    exit 1
  fi
}

# ── 상태 출력 ──────────────────────────────────────────
cmd_status() {
  echo -e "\n${BOLD}서비스 상태${RESET}"
  echo "─────────────────────────────────────────────"
  printf "%-12s %-20s %-10s %s\n" "서비스" "컨테이너" "상태" "포트"
  echo "─────────────────────────────────────────────"

  get_port() {
    case "$1" in
      postgres)  echo "5432" ;;
      redis)     echo "6379" ;;
      langfuse)     echo "3000" ;;
      redisinsight) echo "5540" ;;
      pgadmin)      echo "5050" ;;
      portainer) echo "9000" ;;
    esac
  }

  for svc in "${SERVICES[@]}"; do
    local container="infra-${svc}"
    local state health

    state=$(docker inspect --format='{{.State.Status}}' "$container" 2>/dev/null || echo "없음")
    health=$(docker inspect --format='{{if .State.Health}}{{.State.Health.Status}}{{else}}-{{end}}' "$container" 2>/dev/null || echo "-")

    local display_state="$state"
    if [[ "$state" == "running" ]]; then
      if [[ "$health" == "healthy" || "$health" == "-" ]]; then
        display_state="${GREEN}running${RESET}"
      else
        display_state="${YELLOW}${health}${RESET}"
      fi
    elif [[ "$state" == "없음" ]]; then
      display_state="${RED}없음${RESET}"
    else
      display_state="${RED}${state}${RESET}"
    fi

    printf "%-12s %-20s %-20b %s\n" "$svc" "$container" "$display_state" "$(get_port "$svc")"
  done
  echo ""
}

# ── start ──────────────────────────────────────────────
cmd_start() {
  check_prerequisites
  check_env

  info "서비스를 백그라운드로 시작합니다..."
  docker compose -f "$COMPOSE_FILE" --env-file "$ENV_FILE" up -d

  cmd_status

  echo -e "${BOLD}접속 정보${RESET}"
  echo "  PostgreSQL    : localhost:5432"
  echo "  Redis         : localhost:6379"
  echo "  Langfuse      : http://localhost:3000"
  echo "  RedisInsight  : http://localhost:5540"
  echo "  pgAdmin       : http://localhost:5050"
  echo "  Portainer     : http://localhost:9000"
}

# ── stop ───────────────────────────────────────────────
cmd_stop() {
  check_prerequisites
  info "서비스를 중지합니다..."
  docker compose -f "$COMPOSE_FILE" --env-file "$ENV_FILE" down
  success "모든 서비스가 중지되었습니다."
}

# ── restart ────────────────────────────────────────────
cmd_restart() {
  cmd_stop
  echo ""
  cmd_start
}

# ── logs ───────────────────────────────────────────────
cmd_logs() {
  local target="${1:-}"
  if [[ -n "$target" ]]; then
    docker compose -f "$COMPOSE_FILE" logs -f "$target"
  else
    docker compose -f "$COMPOSE_FILE" logs -f
  fi
}

# ── 사용법 ─────────────────────────────────────────────
usage() {
  echo -e "${BOLD}사용법:${RESET} $0 <커맨드> [옵션]"
  echo ""
  echo "커맨드:"
  echo "  start           모든 서비스 백그라운드 시작"
  echo "  stop            모든 서비스 중지"
  echo "  restart         중지 후 재시작"
  echo "  status          서비스 상태 확인"
  echo "  logs [서비스]   로그 스트리밍 (서비스 생략 시 전체)"
  echo ""
  echo "서비스명: postgres | redis | langfuse | redisinsight | pgadmin"
}

# ── 진입점 ─────────────────────────────────────────────
case "${1:-}" in
  start)   cmd_start ;;
  stop)    cmd_stop ;;
  restart) cmd_restart ;;
  status)  check_prerequisites; cmd_status ;;
  logs)    check_prerequisites; cmd_logs "${2:-}" ;;
  *)       usage; exit 1 ;;
esac
