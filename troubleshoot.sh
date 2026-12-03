#!/usr/bin/env bash
#
# Linux Application & API Troubleshooting Toolkit
# Portfolio demonstration script.
#
# Checks:
#   - DNS resolution
#   - TCP connectivity to a host and port
#   - HTTP/API endpoint response
#   - Disk usage
#   - Recent application log errors
#
# Usage:
#   ./troubleshoot.sh --host example.com --port 443 \
#       --url https://example.com/health \
#       --log /var/log/myapp/application.log
#
# No credentials or internal company information are required.
# Requires: bash, curl, getent, df, awk, grep, date
#

set -uo pipefail

HOST=""
PORT="443"
URL=""
LOG_FILE=""
DISK_THRESHOLD="85"
LOG_LINES="200"

usage() {
    cat <<'EOF'
Linux Application & API Troubleshooting Toolkit

Usage:
  ./troubleshoot.sh [options]

Options:
  --host HOST          Hostname or IP address to resolve and test
  --port PORT          TCP port to test (default: 443)
  --url URL            HTTP/HTTPS endpoint to test with curl
  --log FILE           Application log file to scan for common errors
  --disk-threshold N   Warn when disk usage reaches N percent (default: 85)
  --log-lines N        Number of recent log lines to inspect (default: 200)
  -h, --help           Show this help

Examples:
  ./troubleshoot.sh --host example.com --port 443
  ./troubleshoot.sh --url https://example.com/health
  ./troubleshoot.sh --log ./sample-application.log
EOF
}

fail() {
    printf '[ERROR] %s\n' "$*" >&2
}

info() {
    printf '[INFO]  %s\n' "$*"
}

pass() {
    printf '[PASS]  %s\n' "$*"
}

warn() {
    printf '[WARN]  %s\n' "$*"
}

while (($#)); do
    case "$1" in
        --host)
            [[ $# -ge 2 ]] || { fail "Missing value for --host"; exit 2; }
            HOST="$2"; shift 2 ;;
        --port)
            [[ $# -ge 2 ]] || { fail "Missing value for --port"; exit 2; }
            PORT="$2"; shift 2 ;;
        --url)
            [[ $# -ge 2 ]] || { fail "Missing value for --url"; exit 2; }
            URL="$2"; shift 2 ;;
        --log)
            [[ $# -ge 2 ]] || { fail "Missing value for --log"; exit 2; }
            LOG_FILE="$2"; shift 2 ;;
        --disk-threshold)
            [[ $# -ge 2 ]] || { fail "Missing value for --disk-threshold"; exit 2; }
            DISK_THRESHOLD="$2"; shift 2 ;;
        --log-lines)
            [[ $# -ge 2 ]] || { fail "Missing value for --log-lines"; exit 2; }
            LOG_LINES="$2"; shift 2 ;;
        -h|--help)
            usage; exit 0 ;;
        *)
            fail "Unknown option: $1"
            usage
            exit 2 ;;
    esac
done

if ! [[ "$PORT" =~ ^[0-9]+$ ]] || ((PORT < 1 || PORT > 65535)); then
    fail "Port must be a number between 1 and 65535."
    exit 2
fi

if ! [[ "$DISK_THRESHOLD" =~ ^[0-9]+$ ]] || ((DISK_THRESHOLD < 1 || DISK_THRESHOLD > 100)); then
    fail "Disk threshold must be between 1 and 100."
    exit 2
fi

if ! [[ "$LOG_LINES" =~ ^[0-9]+$ ]] || ((LOG_LINES < 1)); then
    fail "Log lines must be a positive integer."
    exit 2
fi

for cmd in date df awk grep; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        fail "Required command not found: $cmd"
        exit 2
    fi
done

printf '\n============================================================\n'
printf ' Linux Application & API Troubleshooting Toolkit\n'
printf ' Started: %s\n' "$(date '+%Y-%m-%d %H:%M:%S %Z')"
printf '============================================================\n\n'

# 1. DNS resolution
if [[ -n "$HOST" ]]; then
    printf '%s\n' '--- DNS resolution ---'
    if command -v getent >/dev/null 2>&1; then
        DNS_RESULT="$(getent ahosts "$HOST" 2>/dev/null | awk '!seen[$1]++ {print $1}' | head -n 5)"
        if [[ -n "$DNS_RESULT" ]]; then
            pass "DNS lookup succeeded for $HOST"
            printf '%s\n' "$DNS_RESULT"
        else
            warn "DNS lookup did not return an address for $HOST"
        fi
    else
        warn "getent is not installed; DNS check skipped"
    fi
    printf '\n'

    # 2. TCP connectivity
    printf '%s\n' '--- TCP connectivity ---'
    if command -v timeout >/dev/null 2>&1; then
        if timeout 5 bash -c ':</dev/tcp/"$1"/"$2"' _ "$HOST" "$PORT" 2>/dev/null; then
            pass "TCP connection succeeded to $HOST:$PORT"
        else
            warn "Could not establish TCP connection to $HOST:$PORT (timeout, firewall, routing, or service may be responsible)"
        fi
    else
        warn "timeout command is unavailable; TCP check skipped"
    fi
    printf '\n'
fi

# 3. HTTP/API endpoint
if [[ -n "$URL" ]]; then
    printf '%s\n' '--- HTTP/API endpoint ---'
    if command -v curl >/dev/null 2>&1; then
        HTTP_RESULT="$(curl --silent --show-error --location \
            --connect-timeout 5 --max-time 15 \
            --output /dev/null \
            --write-out 'HTTP %{http_code} | time %{time_total}s | remote %{remote_ip}' \
            "$URL" 2>&1)"
        CURL_STATUS=$?
        if ((CURL_STATUS == 0)); then
            HTTP_CODE="$(printf '%s' "$HTTP_RESULT" | awk '{print $2}')"
            if [[ "$HTTP_CODE" =~ ^2[0-9][0-9]$ ]]; then
                pass "Endpoint responded successfully: $HTTP_RESULT"
            elif [[ "$HTTP_CODE" =~ ^[0-9]{3}$ ]]; then
                warn "Endpoint responded, but returned a non-2xx status: $HTTP_RESULT"
            else
                warn "Received an unexpected response: $HTTP_RESULT"
            fi
        else
            warn "Request failed (curl exit $CURL_STATUS): $HTTP_RESULT"
        fi
    else
        warn "curl is not installed; API check skipped"
    fi
    printf '\n'
fi

# 4. Disk usage
printf '%s\n' '--- Disk usage ---'
while IFS= read -r line; do
    [[ -n "$line" ]] || continue
    usage_pct="$(awk '{gsub(/%/,"",$5); print $5}' <<< "$line")"
    mount_point="$(awk '{print $6}' <<< "$line")"
    if [[ "$usage_pct" =~ ^[0-9]+$ ]]; then
        if ((usage_pct >= DISK_THRESHOLD)); then
            warn "Disk usage at ${usage_pct}% on $mount_point (threshold: ${DISK_THRESHOLD}%)"
        else
            pass "Disk usage at ${usage_pct}% on $mount_point"
        fi
    fi
done < <(df -P -x tmpfs -x devtmpfs 2>/dev/null | tail -n +2)
printf '\n'

# 5. Application log scan
if [[ -n "$LOG_FILE" ]]; then
    printf '%s\n' '--- Application log review ---'
    if [[ -f "$LOG_FILE" && -r "$LOG_FILE" ]]; then
        MATCHES="$(tail -n "$LOG_LINES" "$LOG_FILE" |
            grep -Ein 'error|exception|failed|failure|timeout|503|502|401|403|429' || true)"
        if [[ -n "$MATCHES" ]]; then
            warn "Potential error indicators found in the last $LOG_LINES lines of $LOG_FILE:"
            printf '%s\n' "$MATCHES" | tail -n 30
            info "Displayed up to the 30 most recent matching lines."
        else
            pass "No common error indicators found in the last $LOG_LINES lines."
        fi
    else
        warn "Log file does not exist or is not readable: $LOG_FILE"
    fi
    printf '\n'
fi

printf '%s\n' '--- Troubleshooting complete ---'
printf ' Finished: %s\n' "$(date '+%Y-%m-%d %H:%M:%S %Z')"
printf '%s\n\n' 'Note: Results are diagnostic indicators, not proof of root cause.'
