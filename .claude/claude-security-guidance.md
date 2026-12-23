<!-- svendahl:begin v0.1.2 -->
## svendahl security rules (generated)

Profile standard; triggers secrets; stacks bash, github-actions.
Flag a change that breaks one of these rules, and name the rule ID.

- 02-05: Misuse cases exist
- 02-11: Every threat ID has at least one test
- 02-12: The threat model changes in the same PR as a design change
- 02-22: ASVS chapter checklist at Standard (added 2026-12-08, D34): `docs/asvs-checklist.md` lists
- 03-03: Validate every input at the trust boundary (requests, form data, server actions, tool argu
- 03-04: Least privilege everywhere: scopes, file permissions, database rights, token lifetimes, CI
- 03-05: No secrets in code, logs, error messages, client bundles, prompts or git, and none readabl
- 03-10: Security target: OWASP ASVS 5.0.0 Level 2 in the chapters that apply, plus Level 3 items c
- 03-78: Secrets are unreadable by the agent: deny reading environment files, private keys, cloud a
- 03-79: A read-deny rule doesn't stop a script from opening a file, so run the agent sandboxed whe
- 03-80: Never run the agent as a service account that owns production tokens
- 03-87: MCP servers and plugins: a per-project allowlist; never a send-capable or content-fetching
- 04-23: Mutation testing on core logic (validation, security guards, money and limit rules, parser
- 04-30: Input validation: malformed, oversized and hostile inputs are refused
- 05-12: Dependabot alerts and security updates on (free for private repos too)
- 05-13: Vulnerability audit in CI: `pip-audit` (hash-pinned; `uv.lock` is not in GitHub's dependen
- 05-14: A known-vulnerable dependency at high or critical severity that is reachable (07 section 2
- 05-17: Security tools are themselves supply chain: pin scanners (Trivy, gitleaks) by SHA or lockf
- 05-18: Dependabot `github-actions` updates keep the pins current. GitHub notes that SHA-pinned ac
- 05-19: Least-privilege token: `permissions: contents: read` at the top of the workflow; raise per
- 05-20: No script injection: never put `${{ github.event... }}` or other untrusted values straight
- 05-21: Avoid `pull_request_target`; never check out untrusted PR code with secrets available
- 05-22: No real secrets in CI. (Environment secrets with required approval are public-only on Free
- 06-14: Secrets live in a secrets store (a cloud vault or a hardware module), fetched at deploy or
- 06-15: Pass secrets as mounted files, not environment variables, where feasible (OWASP: "Avoid pa
- 06-16: Least privilege for secrets: each service reads only its own; people don't read production
- 06-17: Rotation: immediately on suspected exposure or an access change; otherwise by risk, "rathe
- 06-19: Phishing-resistant 2FA (passkey or hardware key) on every account the project depends on (
- 06-20: Fine-grained tokens with an expiry; no classic all-access tokens
- 06-21: Yearly review of SSH keys, deploy keys, OAuth grants, authorized apps and tokens on each a
- 06-22: The development machine is hardened (disk encryption, screen lock, updates) and the agent 
- 06-25: Never log passwords, tokens, session IDs, keys, connection strings, message content, or pe
- 06-37: Framework security releases are applied within the 06-38 deadlines
- 06-38: Patch deadlines (one rule, shared with 07 section 2; framework defaults): 72 hours when a 
- 07-04: Security vulnerabilities are never public issues while unfixed (section 5)
- 07-15: Each repo has a `SECURITY.md` saying how to report privately and which versions get fixes
- 07-16: Private reporting: an email contact while the repo is private; the code host's private vul
- 07-17: Acknowledge a report within 7 days
- 07-18: Fix privately (a draft advisory or private branch), release, then publish the advisory
- 07-19: If a secret was exposed: rotate it first, then check logs for misuse, then fix the cause; 
- 07-20: Dependency vulnerabilities are triaged with section 2; a reachable high or critical one bl

<!-- svendahl:end -->
