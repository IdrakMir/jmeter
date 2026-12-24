#!/usr/bin/env bash
# Запуск: ./run.sh <набор> [параметры JMeter, например -Jthreads=20]
set -uo pipefail
cd "$(dirname "$0")"
JMETER=./apache-jmeter-5.6.3/bin/jmeter
SUITE="${1:-help}"; [ $# -gt 0 ] && shift

run() { # имя, план, режим, параметры...
  local name="$1" plan="$2" mode="$3"; shift 3
  local out="results/$name-$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$out"
  echo "== $name"
  if ! "$JMETER" -n -t "tests/$plan" -l "$out/result.jtl" -j "$out/jmeter.log" -e -o "$out/report" \
      -Jjmeter.save.saveservice.output_format=csv "$@" > "$out/console.txt" 2>&1; then
    cat "$out/console.txt"; return 1
  fi
  python3 scripts/summary.py "$out/result.jtl" "$mode"; local rc=$?
  echo "Отчёт: $out/report/index.html"
  return $rc
}

case "$SUITE" in
  simple)   run simple   00-simple.jmx     func "$@" ;;
  public)   run public   01-public.jmx     func "$@" ;;
  customer) run customer 02-customer.jmx   func "$@" ;;
  load)     run load     03-load.jmx       load -Jthreads=10 -Jramp=5  -Jduration=40 "$@" ;;
  stress)   run stress   03-load.jmx       load -Jthreads=40 -Jramp=15 -Jduration=45 "$@" ;;
  spike)    run spike    03-load.jmx       load -Jthreads=50 -Jramp=2  -Jduration=20 "$@" ;;
  flash)    run flash    04-flash-sale.jmx func "$@" ;;
  gui)      "$JMETER" -t "tests/${1:-00-simple.jmx}" ;;
  *) echo "Наборы: simple | public | customer | load | stress | spike | flash | gui [файл.jmx]"; exit 2 ;;
esac
