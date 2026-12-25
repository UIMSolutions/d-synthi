#!/usr/bin/env bash
# Startet den Modus „server“ ohne Audiogerät und prüft HTTP, Sprachen und Zugriffsschutz.
# Aufruf: tests/smoke.sh <binärdatei> [port]
set -u
bin=${1:?Binärdatei fehlt}; port=${2:-18765}; base=http://127.0.0.1:$port; fail=0
SDL_AUDIODRIVER=dummy "$bin" --mode=server --port="$port" >/dev/null & pid=$!
trap 'kill $pid 2>/dev/null' EXIT
for _ in $(seq 50); do curl -s -o /dev/null "$base/" && break; sleep 0.1; done

check() { # Beschreibung, erwarteter Text, curl-Argumente...
    local name=$1 want=$2; shift 2
    if curl -s -m 5 -i "$@" | grep -aqF -- "$want"; then echo "ok   $name"; else echo "FAIL $name"; fail=1; fi
}
while read -r code help author; do
    check "Hilfe $code"  ">$help<"   "$base/help?lang=$code"
    check "Info $code"   ">$author<" "$base/about?lang=$code"
    check "Start $code"  "<html lang=\"$code\"" "$base/?lang=$code"
done <<'L'
de Hilfe Autor
en Help Author
ja ヘルプ 作者
fr Aide Auteur
es Ayuda Autor
tr Yardım Yazar
L
check "Accept-Language"   'lang="fr"'  -H 'Accept-Language: it, fr;q=0.8' "$base/"
check "Cookie"            'lang="tr"'  -H 'Cookie: synthesizer_lang=tr' -H 'Accept-Language: fr' "$base/"
check "Unbekannte Sprache" 'lang="en"' "$base/?lang=xx"
check "Copyright"         '© 2026 Ozan Nurettin Süel' "$base/about"
check "tabler.io lokal"   '200 OK'     "$base/assets/tabler.min.css"
check "htmx lokal"        '200 OK'     "$base/assets/htmx.min.js"
check "Name"              '<title>D-Synthi</title>' "$base/"
check "Lizenz"            'Apache-2.0' "$base/about"
check "Aufnahme"          'id="rec-record"' "$base/"
check "Fremder Host"      '403'        -H 'Host: evil.example' "$base/"
check "Fremde Herkunft"   '403'        -H 'Origin: http://evil.example' "$base/ws"
if curl -s -H 'HX-Request: true' "$base/help" | grep -q '<html'; then echo "FAIL Fragment"; fail=1; else echo "ok   Fragment"; fi
exit $fail
