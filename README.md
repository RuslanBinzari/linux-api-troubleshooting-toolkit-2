# Linux Application & API Troubleshooting Toolkit

A small Bash portfolio project demonstrating practical Linux troubleshooting and support skills.

## What it checks

- DNS resolution for a hostname
- TCP connectivity to a specified host and port
- HTTP/HTTPS endpoint response using `curl`
- Disk usage against a configurable threshold
- Recent application log lines for common indicators such as errors, exceptions, failures, timeouts, HTTP 5xx responses, authentication failures and rate limiting

## Requirements

- Bash
- `curl` (for HTTP endpoint checks)
- `getent` (for DNS checks)
- Standard Linux utilities: `df`, `awk`, `grep`, `tail`, `date`
- `timeout` (for TCP checks)

The script skips checks when an optional utility is unavailable and reports that clearly.

## Usage

Make the script executable:

```bash
chmod +x troubleshoot.sh
```

Run individual checks:

```bash
./troubleshoot.sh --host example.com --port 443
./troubleshoot.sh --url https://example.com/health
./troubleshoot.sh --log ./sample-application.log
```

Combine checks:

```bash
./troubleshoot.sh \
  --host example.com \
  --port 443 \
  --url https://example.com/health \
  --log ./sample-application.log \
  --disk-threshold 85 \
  --log-lines 300
```

Show help:

```bash
./troubleshoot.sh --help
```

## Example use case

When investigating an application or integration issue, an engineer can use the toolkit to check whether a host resolves, whether a TCP port is reachable, whether an HTTP endpoint responds, whether a filesystem is nearing capacity, and whether recent application logs contain common error indicators.

The output helps organise initial checks before deeper investigation.

## Safety and limitations

- The script performs read-only diagnostic checks; it does not change system configuration.
- Do not pass private URLs, access tokens, credentials, customer data or internal hostnames when publishing examples.
- Log output may contain sensitive information. Review and redact logs before sharing.
- HTTP status codes and log matches are indicators only; they do not establish root cause.
- The script does not authenticate to APIs or send request bodies.

## Portfolio note

This is an independently written demonstration project inspired by general application-support troubleshooting activities. It is not an original Daxtra internal script and contains no Daxtra code, customer information or confidential configuration.
