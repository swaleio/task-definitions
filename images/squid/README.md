# squid

Swale-built image that runs [Squid](https://www.squid-cache.org) as an HTTP
proxy with an allow list: it lets requests through to the hosts you name and
refuses every other one.

- **Base:** Canonical's `ubuntu/squid`, whose Squid Ubuntu keeps patched
- **Changes:** an entrypoint that turns a list of hosts into Squid's rule for
  them, in place of the service manager the base starts Squid with; Squid's
  settings, in `/etc/swale/squid.conf`; the license texts the base leaves out
- **User:** the base's non-root `_daemon_` (uid 584792); any other user works too
- **Port:** `3128`
- **`WORKDIR /mnt/workspace`**,
  **`ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]`**

## Invocation

The entrypoint takes **no arguments** and reads one variable:

| Input env | Required | Purpose |
|-----------|----------|---------|
| `INPUT_ALLOW` | yes | The hosts to let requests through to, separated by newlines or spaces. |

Each entry is one of:

| Entry | Lets through |
|-------|--------------|
| `example.com` | `example.com` only, without its subdomains. |
| `.example.com` | `example.com` and all its subdomains. |
| `*` | Every host. |

The container exits with an error when the list is empty or an entry is not a
host name, such as `https://example.com/` or `*.example.com`.

It needs a writable `/tmp`, where it keeps the list; the rest of the filesystem
can be read-only.

## What it lets through

- Ports 443 and 80 only, whatever the list says.
- A request to an IP address only when that address is on the list, even if the
  address belongs to a host that is.
- HTTPS as it is, still encrypted: the proxy sees the host's name and nothing
  else.

It caches nothing, and adds no header that names the proxy or its client.

## Output

Squid logs to the container's output, one line for each request with its time,
result, method and address:

```
2026-12-30T07:18:32Z TCP_TUNNEL/200 CONNECT pypi.org:443
2026-12-30T07:18:32Z TCP_DENIED/403 CONNECT example.com:443
```

A result that starts with `TCP_DENIED` is a refused request.

It writes nothing to `$WORKFLOW_TASK_OUTPUT`.

## Tags

Each tag is the version of Squid the image packages, such as `7.7`. It can
differ from the version in the base's tag, which Canonical keeps when it updates
Squid. A rebuild that keeps Squid's version, to pick up a fixed base image or
entrypoint, adds `-r1`, `-r2`, and so on. A tag is never reused; `latest` follows
the newest publish.

## Building

From the repository root:

```sh
docker build -t swaleio/squid:dev images/squid
```

Merging a change under `images/squid` publishes the image under its next tag;
task definitions reference it by digest.

---

Built from [`images/squid`](https://github.com/swaleio/task-definitions/tree/main/images/squid) in the
[swaleio/task-definitions](https://github.com/swaleio/task-definitions) repository. For how a task definition
references an image, see the
[task definition reference](https://docs.swale.io/reference/task-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

The Dockerfile, Squid settings and entrypoint are covered by the
[MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
Squid is GPL-2.0-or-later.

This image also contains software from other projects, each under its own
license. The license texts its Ubuntu packages ship are inside the image, in
`/usr/share/doc/<package>/copyright` and `/usr/share/common-licenses`. Source
code for its GPL and LGPL components, Squid among them:

- Ubuntu packages: `cat /usr/share/rocks/dpkg.query` inside the image lists them,
  and `https://launchpad.net/ubuntu/resolute/amd64/<package>/<version>` links to
  each one's source package
- Pebble, the base's service manager, under GPL-3.0:
  `https://github.com/canonical/pebble/tree/v<version>`, at the version
  `pebble version --client` prints inside the image. It builds in x-go, also
  under GPL-3.0: <https://github.com/canonical/x-go>, at the version Pebble's
  `go.mod` names

We also provide that source code on request: see
[Third-party software](https://github.com/swaleio/task-definitions#third-party-software).
