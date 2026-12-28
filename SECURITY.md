# Security review

The December 28, 2026 review covered the Flutter source, Android and iOS project configuration, web entry point, Supabase migrations, live row policies, and files selected for Git. This was a defensive review with functional checks. It did not include penetration testing, a native iOS build, or a production deployment review.

## Access and credentials

- The app uses a [Supabase publishable key](https://supabase.com/docs/guides/api/api-keys) intended for client distribution. Row policies restrict shipments and customer contacts to the authenticated owner. The user-editable profile name is for display only.
- Keep secret keys, signing credentials, local configuration, exports, and logs outside Git. Check staged files with `git diff --cached --name-only` and `git ls-files --cached --ignored --exclude-standard`. Ignore rules do not protect files already tracked.
- Run the SQL rollback tests under `supabase/tests` in a test project after any grants or policy changes. Both isolation checks passed during this review.

## Before production

- Supabase reported [leaked-password protection](https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection) disabled. Enable it in Auth settings if available on your plan. Verify email delivery and restrict redirect URLs to the intended app and deployment origins.
- Supply an Android release signing configuration outside version control. Debug signing is for development only. Review device session storage and backup policy before using shared tablets for customer records. Sign out between operators.
- Serve the web build over HTTPS. Test recovery links and sign-out on each supported platform.
- Repeat dependency checks before release. The review found no OSV matches for 110 hosted Dart packages and 87 Android debug runtime Maven coordinates checked. This does not cover the complete SDK, build tools, or iOS dependencies.
