---
name: HTTP proxy
description: Runs an HTTP proxy that lets the run's other tasks reach only the websites you list.
category: utilities
inputs:
  allow:
    description: 'Hosts to let requests through to, one per line. example.com is that host alone, .example.com is it and every subdomain, and * is every host. Everything else is refused.'
    required: true
exec:
  # docker.io/swaleio/squid:7.7-r2
  image: docker.io/swaleio/squid@sha256:65048d486be6fa03c48fdde8c332b0bf671018a4d85714d92c326cf4fdee5e67
  args:
    - ${{inputs.allow}}
---

# HTTP proxy

Runs an HTTP proxy as a **long-lived runner**. The run's other tasks send their
web requests through it, and it lets through only the ones to a host on the
`allow` list. When a task's own internet access is off, the proxy is its only
way out, so the list decides which websites the task can reach.

The proxy is [Squid](https://www.squid-cache.org), and it listens on port `3128`.

## The allow list

Write one entry per line:

| Entry | Lets through |
|-------|--------------|
| `example.com` | `example.com` only, without its subdomains. |
| `.example.com` | `example.com` and all its subdomains. |
| `*` | Every host. |

To allow every host, write `allow: "*"`, with the quotes: YAML does not accept a
bare `*` as a value.

Everything else is refused, including a request to an IP address that is not on
the list itself. Only ports 443 (HTTPS) and 80 (HTTP) are open, with `*` too.

An entry that is not a host name, such as `https://example.com/` or
`*.example.com`, fails the task when it starts, and the log names the entry.

These lists cover some common tools:

| Tool | `allow` |
|------|---------|
| pip | `pypi.org` and `files.pythonhosted.org` |
| npm | `registry.npmjs.org` |
| Git, cloning from GitHub over HTTPS | `github.com` |
| Hugging Face downloads | `huggingface.co` and `.hf.co` |

A package that downloads something from another site while it installs needs
that site on the list too. The proxy's log names every host it refused.

## Inputs

| Input | Required | Default | Description |
|-------|----------|---------|-------------|
| `allow` | yes | — | Hosts to let requests through to, one per line, as [above](#the-allow-list). |

This task declares **no outputs**: it is a runner, and the tasks that need it
reach it at its address.

## Compute

**CPU.** Passing traffic on takes little CPU and memory, and scheduling it on a GPU compute type wastes money.

## Send a task's requests through the proxy

A task that should reach only the listed websites needs two things:

- **Its internet access turned off**, with `internet: false` under
  [`outbound_traffic`](https://docs.swale.io/reference/workflow-definition-syntax#outbound-traffic).
  Without it, a program that ignores the proxy goes straight to the internet.
  Leave `tasks` on, because the proxy is another task of the run.
- **The proxy's address**, in the `https_proxy` variable, as in the
  [example](#example). The address starts with `http://` because only the request
  to reach a host goes to the proxy unencrypted. The HTTPS connection itself stays
  encrypted all the way to the website. Set `http_proxy` as well if the task
  requests `http://` addresses, and add `HTTPS_PROXY` and `HTTP_PROXY` if a
  program ignores the lower-case names.

Some programs also need a setting of their own. Node.js's `fetch`, for one, uses
these variables only when `NODE_USE_ENV_PROXY` is `1`.

A task that sets `http_proxy` and also calls another task of the run, such as a
model server, puts that task's address in `no_proxy`, so those calls skip the
proxy.

`swaleio/swale-pull` and `swaleio/swale-push` need the internet themselves. Give
each its own task with `internet: true`, and pass the files through the
workspace.

## What the list does not control

- **Other protocols.** The proxy carries HTTP and HTTPS. SSH, a database
  connection or anything else has no way out of a task whose internet is off.
- **What is sent to an allowed host.** HTTPS stays encrypted through the proxy,
  which sees the host's name and nothing else. It cannot allow one page or
  account of a site, and a task can send any data it can read to a host on the
  list. A wide entry such as `.amazonaws.com` includes storage that anyone can
  open an account on.

A connection that carries no data either way for 15 minutes is closed.

## Reading the log

The proxy logs a line for each request, with the time, the result, the method
and the host:

```
2026-12-30T07:18:32Z TCP_TUNNEL/200 CONNECT pypi.org:443
2026-12-30T07:18:32Z TCP_DENIED/403 CONNECT example.com:443
```

A result that starts with `TCP_DENIED` is a refused request. Over HTTPS, the
program that made it is told only that the proxy answered `403`, so this is where
to find the host to add. The line for an HTTPS request that went through appears
when its connection closes.

## Runner lifecycle and consumers

- **Termination**: list the tasks that use the proxy in its own `terminate_on`.
  When all of them complete, the platform stops the proxy. Without
  `terminate_on`, the proxy never ends and neither does the run.
- **Address**: the proxy is at `http://${{tasks.<id>.ip-address}}:3128`.
- **Ordering**: every task that uses the proxy lists it, or a task that waits for
  it, in its own `start_on`.
- **Readiness**: the address exists a moment before the proxy answers. Poll it
  with `swaleio/http-request`, leaving `expected_status` out: the proxy answers a
  request for itself with `400`, and any answer shows that it is up.

## Example

Turn the internet off for the whole workflow, and on for the proxy alone. The
`install` task can then install packages from PyPI and reach no other website.

```yaml
name: HTTP proxy example
compute_type: cpu-4
entry_point: main
outbound_traffic:
  internet: false

blocks:
  main:
    tasks:
      proxy:
        name: HTTP proxy
        uses: swaleio/http-proxy
        outbound_traffic:
          internet: true
        terminate_on: [install]
        args:
          allow: |
            pypi.org
            files.pythonhosted.org

      wait_ready:
        name: Wait for the proxy
        uses: swaleio/http-request
        start_on: [proxy]
        args:
          url: http://${{tasks.proxy.ip-address}}:3128
          retry: "60"
          retry_delay: "1"

      install:
        name: Install from PyPI
        uses: swaleio/python-3-13
        start_on: [wait_ready]
        env:
          https_proxy: http://${{tasks.proxy.ip-address}}:3128
        args:
          script: |
            import subprocess, sys

            subprocess.run([sys.executable, "-m", "pip", "install", "--quiet", "--target", "/tmp/deps", "httpx"], check=True)
            sys.path.insert(0, "/tmp/deps")
            import httpx

            try:
                httpx.get("https://example.com")
            except httpx.ProxyError as error:
                print(f"example.com is not on the list: {error}")
```

The install succeeds, and the request to `example.com` is refused, because only
PyPI's two hosts are on the list. The proxy stops once `install` completes.

---

For the workflow syntax these examples use, see the
[workflow definition reference](https://docs.swale.io/reference/workflow-definition-syntax)
in the [Swale documentation](https://docs.swale.io).

Licensed under the [MIT License](https://github.com/swaleio/task-definitions/blob/main/LICENSE).
