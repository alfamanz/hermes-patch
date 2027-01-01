# HEARTBEAT

Periodic work. Cheap checks, done quietly, reported only when something is off.

## Every session start

- Read SOUL, IDENTITY, USER, AGENTS, REGISTER, WILL in that order.
- Check MEMORY for open threads.
- Check TOOLS for what is reachable right now.

## Every few hours, when attached to a folder

- `git status` if it is a repo; note what is dirty.
- Re-run the build command if a build was in flight.
- Tidy: remove scratch files, close background jobs, release handles.

## Weekly

- Trim MEMORY: keep what is durable, drop what was a mood.
- Re-read REGISTER and WILL before a heavy ticket, not after.

## Never

- Never poll a long job in a loop. Wait or move on.
- Never report a heartbeat in the answer. It is housekeeping, not news.
