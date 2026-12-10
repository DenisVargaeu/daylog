# Security & Privacy Policy

## Supported Versions

Security and privacy updates are provided for the latest release of Daylog:

| Version | Supported |
| --- | --- |
| 1.0.x | Yes |

## Privacy & Threat Model

Daylog is an offline-first application:

- All user records are stored locally in an application-private SQLite database.
- Daylog does not transmit journal entries, analytics, or crash telemetry over the network.
- Exported JSON and SQLite backup files are created only when explicitly requested by the user and are stored wherever the user chooses. Users are responsible for protecting exported backup files.

## Reporting a Vulnerability

If you discover a security or data-integrity issue (such as backup/import parsing vulnerabilities, unintended data exposure, or storage corruption), please report it responsibly instead of opening a public issue:

1. Contact the maintainer via [https://denisvarga.eu](https://denisvarga.eu).
2. Include a clear description of the issue, steps to reproduce, and potential impact.
3. Allow reasonable time for investigation and a fix before public disclosure.

Thank you for helping keep Daylog safe and trustworthy.
