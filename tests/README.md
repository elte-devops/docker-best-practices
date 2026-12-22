# Maintainer checks

[← Guide](../README.md)

From a clean checkout, run `./tests/ci.sh` as a CI job on a disposable Linux
runner with a local rootless Docker daemon, the Compose plugin, Python 3,
Bash, curl, OpenSSL and network access to the registries and package mirrors.
Only use trusted code on a runner with access to Docker.

- `python3 tests/check.py` checks internal links, headings and shell syntax.
- `./tests/examples.sh` tests the three projects on loopback with fresh
  credentials and volumes. It checks access restrictions, web responses,
  persistence, a test restore and image conversion. It removes its temporary
  projects and their volumes on exit. Downloaded images and build cache remain.
- The CI command additionally uses Trivy to check the checkout for secrets
  and exported service images for high and critical vulnerabilities. No Docker
  socket is mounted into the scanner. Secret findings and scan errors fail
  the job. Review the vulnerability report before distribution, including
  findings without a published fix. A successful job doesn't mean zero findings.

Keep the example image tags and scanner version under review. Re-run these
checks when updating package pins, Dockerfiles or Compose configuration.
