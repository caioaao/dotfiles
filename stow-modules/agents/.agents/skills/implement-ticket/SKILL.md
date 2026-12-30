---
name: implement-ticket
description: Take a ticket from its description to the outcome it asks for.
disable-model-invocation: true
---

# Implement a ticket

The arguments are a ticket URL or ID, then any instructions from the user,
which win over the ticket.

- Read the whole ticket: description, comments, attachments, parent and
  blocking relations.
- Ask the user when something unclear in the ticket would change the result.
- Tickets ask for different outcomes: a code change, an answer, a decision.
  Work out which one this is; it is done when that outcome meets the ticket's
  requirements.
- Keep the ticket's status current: in progress when you start, then whatever
  matches where the work stands.
- You may commit, push and open a PR. Whether and when is your call: an
  exploration may not need one, and some changes need the user's input first.
- The worktree is fresh, so its environment may not be set up yet.
