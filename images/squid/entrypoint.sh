#!/bin/sh
# Turns the allow list in INPUT_ALLOW into Squid's rule for it, then starts
# Squid. The settings that never change are in /etc/swale/squid.conf.
#
# -f keeps a * in the list from being expanded to file names.
set -euf

any=""
: > /tmp/allow
for host in ${INPUT_ALLOW:-}; do
  if [ "$host" = "*" ]; then
    any=1
  # Squid takes an entry such as *.example.com without a word and never matches
  # it, so refuse anything that is not a host name.
  elif printf '%s\n' "$host" | grep -Eq '^[.]?([A-Za-z0-9_-]+[.])*[A-Za-z0-9_-]+$'; then
    printf '%s\n' "$host" >> /tmp/allow
  else
    printf 'http-proxy: "%s" in allow is not a host name.\n' "$host" >&2
    echo 'http-proxy: write example.com for that host alone, or .example.com for it and every subdomain, with no scheme, port or path.' >&2
    exit 1
  fi
done

if [ -n "$any" ]; then
  echo 'http-proxy: allow has *, so requests to every host go through.'
  echo 'http_access allow all' > /tmp/allow.conf
elif [ -s /tmp/allow ]; then
  # Without -n, a request to an address goes through when the reverse DNS name of
  # that address is on the list.
  echo 'acl allowed dstdomain -n "/tmp/allow"' > /tmp/allow.conf
  echo 'http_access allow allowed' >> /tmp/allow.conf
else
  echo 'http-proxy: allow names no host.' >&2
  exit 1
fi

exec squid-gnutls -N -f /etc/swale/squid.conf
