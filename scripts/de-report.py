#!/usr/bin/env python3
"""Summarize logs-data/ for NIST CSF 2.0 Detect (DE) reporting (stdlib only)."""

from collections import Counter
import json
from pathlib import Path
import re
import sys

LOGS_DIR = Path(__file__).resolve().parent.parent / "logs-data"

FW_PREFIX_RE = re.compile(r"\b(FW-[A-Z]+-DROP)\b")
SRC_RE = re.compile(r"\bSRC=([0-9a-fA-F.:]+)")
DPT_RE = re.compile(r"\bDPT=(\d+)")
HTTP_STATUS_RE = re.compile(r'"\s+(\d{3})\s+')
FAILED_LOGIN_RE = re.compile(r'login esuat pentru utilizatorul:\s*([^"\s]+)')
DNS_QUERY_RE = re.compile(r"query:\s+(\S+\s+IN\s+\S+)")
DB_CONN_RE = re.compile(r"connection (?:received|authorized|authentication failed)")


def read_lines(name: str) -> list[str]:
    path = LOGS_DIR / name
    if not path.is_file():
        return []
    return path.read_text(encoding="utf-8", errors="replace").splitlines()


def print_counter(title: str, counter: Counter, limit: int = 10) -> None:
    print(f"  {title}:")
    if not counter:
        print("    (none)")
        return
    for key, count in counter.most_common(limit):
        print(f"    {count:6d}  {key}")


def summarize_firewall() -> None:
    lines = read_lines("fw-nft.log")
    chains: Counter[str] = Counter()
    srcs: Counter[str] = Counter()
    dpts: Counter[str] = Counter()
    for line in lines:
        if m := FW_PREFIX_RE.search(line):
            chains[m.group(1)] += 1
        if m := SRC_RE.search(line):
            srcs[m.group(1)] += 1
        if m := DPT_RE.search(line):
            dpts[m.group(1)] += 1

    print(f"\n[Firewall Drops — fw-nft.log: {len(lines)} lines]")
    print_counter("By chain", chains)
    print_counter("Top source IPs", srcs)
    print_counter("Top destination ports", dpts)


def summarize_suricata() -> None:
    lines = read_lines("fw-suricata.log")
    sigs: Counter[str] = Counter()
    srcs: Counter[str] = Counter()
    for line in lines:
        idx = line.find("{")
        if idx == -1:
            continue
        try:
            evt = json.loads(line[idx:])
        except json.JSONDecodeError:
            continue
        alert = evt.get("alert") or {}
        if sig := alert.get("signature"):
            sigs[sig] += 1
        if src := evt.get("src_ip"):
            srcs[src] += 1

    print(f"\n[Suricata Alerts — fw-suricata.log: {len(lines)} lines]")
    print_counter("By signature", sigs)
    print_counter("Top source IPs", srcs)


def summarize_web() -> None:
    access_lines = read_lines("web-access.log")
    statuses: Counter[str] = Counter()
    for line in access_lines:
        if m := HTTP_STATUS_RE.search(line):
            statuses[m.group(1)] += 1

    error_lines = read_lines("web-error.log")
    failed_users: Counter[str] = Counter()
    for line in error_lines:
        if m := FAILED_LOGIN_RE.search(line):
            failed_users[m.group(1).strip()] += 1

    print(f"\n[Web Server — web-access.log: {len(access_lines)} lines, web-error.log: {len(error_lines)} lines]")
    print_counter("HTTP status codes", statuses)
    print_counter("Failed logins by username", failed_users)


def summarize_dns() -> None:
    lines = read_lines("dns-query.log")
    queries: Counter[str] = Counter()
    for line in lines:
        if m := DNS_QUERY_RE.search(line):
            queries[m.group(1)] += 1
    sec_lines = read_lines("dns-security.log")

    print(f"\n[DNS — dns-query.log: {len(lines)} lines, dns-security.log: {len(sec_lines)} lines]")
    print_counter("Top DNS queries", queries)


def summarize_db() -> None:
    lines = read_lines("db-postgres.log")
    events: Counter[str] = Counter()
    for line in lines:
        if m := DB_CONN_RE.search(line):
            events[m.group(0)] += 1

    print(f"\n[PostgreSQL — db-postgres.log: {len(lines)} lines]")
    print_counter("Connection events", events)


def main() -> int:
    if not LOGS_DIR.is_dir():
        print(f"Logs directory not found: {LOGS_DIR}", file=sys.stderr)
        return 1
    print(f"=== Tema-SAC NIST CSF 2.0 Detect (DE) Summary ({LOGS_DIR}) ===")
    summarize_firewall()
    summarize_suricata()
    summarize_web()
    summarize_dns()
    summarize_db()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
