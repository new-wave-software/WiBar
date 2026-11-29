# Security

WiBar runs with the Accessibility permission, outside the App Sandbox, and
installs a keyboard event tap for its shortcuts. 

## Reporting a vulnerability

Please don't open a public issue. Use GitHub's
[private vulnerability reporting](../../security/advisories/new) for this
repository, or email **new.wave.software@pm.me**.

Include the WiBar and macOS versions, what an attacker could do, and steps to
reproduce it. You'll get a reply as soon as the report has been read, and credit
in the changelog when the fix ships unless you'd rather not be named.

## What WiBar does and doesn't do

- It makes no network connections.
- It reads window titles and frames through the Accessibility API and keeps them
  in memory only. Settings, pins and tile positions are stored in
  `~/Library/Preferences/com.new-wave-software.WiBar.plist`.
- The event tap acts only on the configured switcher and tiling shortcuts.
  Other keystrokes pass through and are neither stored nor logged.
- Only the latest release gets fixes.
