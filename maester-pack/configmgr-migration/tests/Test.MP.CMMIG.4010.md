Checks that Intune holds at least one Windows Autopilot deployment profile, and that it is assigned.

The test passes when one is assigned and lists every profile with its assignment. Otherwise it asks you to investigate. Windows Autopilot device preparation policies, the newer alternative, are not read.

Why it matters for a migration: Autopilot is what replaces operating system deployment task sequences, and it is also how a hybrid joined device becomes Microsoft Entra joined (by being provisioned again). It pairs with the on-premises check **SCT.REPL.003** (task sequences) and with **MP.CMMIG.3001** (join types).

#### Remediation action

[Configure Windows Autopilot profiles](https://learn.microsoft.com/autopilot/profiles).

#### Related links

- [Windows Autopilot scenarios](https://learn.microsoft.com/autopilot/tutorial/autopilot-scenarios)

<!--- Results --->
%TestResult%
