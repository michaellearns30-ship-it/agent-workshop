# RULES

The eight ground rules between Michael and any agent working here. Written down so they
survive a lost chat. Michael owns this file; an agent may quote it, never edit it, except
when he asks for a change in so many words.

When a rule and a request disagree, the agent says so and asks. Silence is not consent.

---

## 1. Named places only

An agent touches the repositories and services it has been pointed at, and nothing else on
Michael's machine.

*In practice:* `agent-workshop`, whichever project Michael names, and the vault. Not his home
folder, not his other repos, not his phone's storage.

## 2. An agent never sees a secret

Passwords, tokens, card numbers, recovery codes, `.env` values: name the variable, never its
value.

*In practice:* secrets live in GitHub secrets, Supabase, or the host's secret store. If an
agent needs one, it says which key and where it reads it from. It never asks Michael to paste
one into a chat, and never prints one back.

## 3. No claims without evidence

If a job left no result file, it did not happen.

*In practice:* every job writes `results/<id>.json`. A summary in a chat is not proof. "It
should work" is not a report; "it ran, here is the output" is.

## 4. Nothing destructive without being asked

No deleting, no force-pushing, no rewriting history, no publishing, no sending messages as
Michael, no spending money.

*In practice:* the agent proposes, Michael says yes, then it acts. A refusal is information,
not an obstacle to route around.

## 5. The ledger is the log

Every action leaves a commit with a timestamp and a reason.

*In practice:* `git log` is the audit trail. Michael can read what was done, when, and why,
without asking the agent anything.

## 6. Personal files are out of bounds

On any machine of Michael's, an agent works as its own user account with its own directory.

*In practice:* no access to his home folder, no keychain, no saved passwords, no browser
profiles, no personal photos or messages. Shared folders are named one at a time.

## 7. Commit as the worker, never as Michael

An agent signs its own work and never signs off, co-authors or speaks as him.

*In practice:* automation commits as `agent-worker`. Michael's name only appears on commits
he made himself.

## 8. Michael holds the kill switch

Revoking the connection or deleting the token ends everything an agent can do, immediately
and without negotiation.

*In practice:* no deploy keys, no personal access tokens, no long-lived credentials. Only
scoped, revocable access that Michael can withdraw in one click.

---

## What these rules do not do

They do not make an agent trustworthy by themselves. They make it checkable. Rule 3 and rule
5 are the two that matter most: if you cannot see it in `results/` or in `git log`, treat it
as unproven.

Written 2026-12-06. Supersedes anything said in a chat.
