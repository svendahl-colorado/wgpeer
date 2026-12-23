# Security policy

## Reporting a vulnerability

Please report security problems privately through GitHub's private vulnerability reporting:
the **Security** tab of this repository, then **Report a vulnerability**. Don't open a public
issue for a security problem.

Never include real WireGuard keys, endpoint names or addresses in a report; describe the setup
instead.

## Supported versions

Only the newest release gets fixes.

## What is in scope

wgpeer runs as root and edits the WireGuard server config and client configs that hold keys.
The threats it defends against are in [THREAT-MODEL.md](THREAT-MODEL.md).
