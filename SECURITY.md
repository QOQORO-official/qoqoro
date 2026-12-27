# Security

Please report a security problem privately: **Security → Report a vulnerability** on this repository's page, not in an
issue. Say which version, what you did and what happened.

Fixes go into the newest release. Update with `sudo qoqoro-server update`, *Look after QOQORO Server* on Windows, or the
newest Setup.

Every file of a release is listed in its `SHA256SUMS.txt`:

```bash
sha256sum -c SHA256SUMS.txt --ignore-missing          # Linux
```
```powershell
Get-FileHash .\QOQORO-Desktop-Windows-Setup.exe       # Windows
```
