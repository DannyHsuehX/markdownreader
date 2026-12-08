# Security Policy

## Supported versions

Security fixes are applied to the latest release. Builds from older tags are not maintained.

## Reporting a vulnerability

ReadMarkd is a local macOS app that does not make network requests. If you find a security issue, please do not open a public issue.

Use GitHub's private vulnerability reporting from the repository's **Security** tab and choose **Report a vulnerability**:

https://github.com/DannyHsuehX/markdownreader/security

Include the ReadMarkd version, macOS version, and the smallest Markdown file or set of steps that reproduces the issue.

## Scope

ReadMarkd treats Markdown as text. It does not execute HTML or JavaScript, load remote images, or fetch links; links are handed to the default browser. Crashes, unintended file writes, or file access outside the document you opened are not expected and should be reported.
