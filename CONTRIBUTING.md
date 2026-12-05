# Contributing

Thank you for helping. This project is meant to be built with the community.

## The three rules that are not negotiable

1. **Nothing real.** No customer, company, person, tenant, server, domain or account name anywhere: not in code, tests, comments, commit messages, branch names, issues or pull requests. Use Contoso and Fabrikam. Never attach real assessment output; replace names first.
2. **Read-only.** The assessment module only reads. Scripts that change a site or a device do not go into `src/SccmToolkit`.
3. **Only code you may give.** Contributions are accepted under the MIT licence of this repository. Do not paste code from a project with no licence or a share-alike licence (GPL, LGPL, AGPL); re-implement the idea. If you copy from an MIT-compatible source, keep its notice and record it in [docs/06-sources-and-licences.md](docs/06-sources-and-licences.md). If you wrote it at work, make sure you are allowed to contribute it.

## How

- Read [docs/04-maintaining.md](docs/04-maintaining.md): it has the step-by-step for adding a check, the code rules (the module must run in Windows PowerShell 5.1), and how to test.
- One change per pull request. Say what you verified and what you did not. If you ran a check against a live site, say so: that is the most valuable contribution right now. See [docs/07-status-and-roadmap.md](docs/07-status-and-roadmap.md) for what needs confirming.
- Both test jobs (Windows PowerShell 5.1 and PowerShell 7) must pass.
- Every new or changed check needs: full help in the function, unit tests, and its entry in [docs/03-checks.md](docs/03-checks.md).

## Reporting a wrong result

Open an issue with: the check Id, the module version, your Configuration Manager version, what the check said, and what the console shows. Replace all names.
