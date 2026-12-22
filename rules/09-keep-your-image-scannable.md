# Keep your image scannable

[← Back to the index](../README.md)

> Install runtime software when you build the image. Keep package records
> and commit the files that describe your dependencies.

## What a report can tell you

IIG regularly scans images for known vulnerabilities. The scanner uses
package records to identify software and versions. An inventory of software
components is often called a **software bill of materials (SBOM)**.
Findings help project owners and IIG know what needs attention.

An image scan inspects the built image. It can't inspect a later download
or a folder mounted only while the container runs. A clean report can
therefore miss vulnerable software. Coverage also depends on the scanner,
its configuration and the package format.

| Where is the software? | What can an image scan see? |
|---|---|
| OS or language package in the final image, with metadata | Usually identifiable if the scanner supports that package format. |
| Installed on startup or by hand via `exec` | The runtime change is outside the built image. |
| Installed into a mounted `vendor/` or `node_modules/` directory | The mounted copy is outside the image, even if it hides an older copy inside. |
| Bundled JavaScript or software with package records removed | Individual libraries and versions can be difficult to identify. |

## Keep it visible

- [Build dependencies into the image](01-build-dont-install-at-runtime.md).
  Keep installed package records, such as `vendor/composer/installed.json`,
  Python `.dist-info` directories and package manifests in `node_modules/`.
  Removing a package manager's download cache is fine.
- Install production dependencies in the runtime image. For example, use
  `npm ci --omit=dev` for a Node server or `composer install --no-dev` for
  PHP when the project supports it. Build tools can live in an earlier
  [build stage](02-dont-treat-containers-like-vms.md#but-i-install-into-a-bind-mounted-folder).
- Commit lock files such as `composer.lock`, `package-lock.json`,
  `yarn.lock` and `pnpm-lock.yaml`. For Python, record resolved versions
  in your project's lock file or pinned requirements.

## Frontend builds need a second check

When a build produces only `dist/` or `public/build/`, the source packages
may no longer be recognizable in the bundle. They still run in visitors'
browsers. Check dependencies in the source project too. For npm, run
`npm audit` against the committed lock file and review the findings.
Some scanners also read lock files. Ask IIG what the current report covers.

After you [update and rebuild](05-pin-and-update-images.md), check the
next report for the expected version. If a package is missing, tell IIG
which image, package and version you expected.
