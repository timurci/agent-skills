# Task Spec: <Title>

<!-- Pure schema for `.work/handoff/spec.md` (delete this comment in filled files). Do not log agreements or rejected alternatives here; they live in `.work/memory/plan.md`. -->

**Iteration ID:** <`work.sh init` stdout for a fresh spec, or `work.sh iteration-id` on a revisit. Used for `/tmp/<id>/`.>
**Plan Revision:** <omit unless this is a sanctioned continuation: `supersedes PLAN_REQUIRED pass:<N>` | `supersedes PLAN_REQUIRED no pass` | `supersedes PLAN_REQUIRED no pass at pass:<L>` | `supersedes verdict pass:<N>`.>
**AC Changes:** <omit on fresh spec; on revisit: `none`, or space-separated non-default keys from `changed=<comma-separated AC-N IDs (Given/When/Then, Manual Verification, or Guard Command changes)>` `removed=<comma-separated AC-N IDs>` `test_obsolete=<comma-separated AC-N IDs newly carrying Manual Verification or Guard Command>` `interfaces_changed=yes` `ingestion_changed=yes`.>

## 1. Intent, Scope & Non-Goals

- **Intent:** <What becomes true when complete, calibrated to scope and target audience.>
- **Scope:** <Modules, directories, or surfaces in scope for this iteration (pointers, not implementation steps); or None.>
- **Non-Goals:** <Adjacent behaviors and surfaces this iteration does not claim; reviewers must not demand them.>

## 2. Public Interfaces & Ingestion Boundary

- **Public Interfaces:** <Public module interfaces (exact signatures/types at module boundaries), CLI commands, or endpoints through which behavior is invoked and observed; or `None` for check-only tasks.>
- **Ingestion Boundary:** <Runtime entry point(s) where external input first enters, what invariants are enforced once there per `Boundary discipline`, any missing/`null`/`NaN` values intentionally preserved as domain data, and clean-input guarantees downstream modules may assume; or `None`.>
- **Relevant ADRs:** <Paths to governing `docs/adr/` files, or `None`.>

## 3. Acceptance Criteria

<!-- One concrete scenario (or invariant/property statement) per AC; every requested deliverable has at least one AC. Manual Verification and Guard Command are mutually exclusive; omit both on standard ACs. -->

- **AC-1 — <Behavior name>**
  - **Given** <concrete context / input preconditions>
  - **When** <action through a public interface (call, command, request)>
  - **Then** <observable outcome: return value, output, error, state>
- **AC-2 — <Behavior name where automation is not viable>**
  - **Given** <context>
  - **When** <action>
  - **Then** <observable outcome>
  - **Manual Verification:** <Exact command/steps to reproduce, expected observation, and why automated testing is not viable.>
- **AC-3 — <Check-only guard behavior>**
  - **Given** <clean code and targeted-mistake fixture>
  - **When** running `Guard Command`
  - **Then** guard exits non-zero naming rule/why/fix on targeted mistake and exits 0 on clean code once wired into `Gate Command`
  - **Guard Command:** `<exact command to run the guard (wired into Gate Command)>`

## 4. Gate, Runtime Proof & Stop Conditions

- **Gate Command:** `<exact full-gate command (typecheck, lint, test); for guard tasks, the wired check command>`
- **Runtime Proof:** <How to execute the built runnable artifact via public interfaces (CLI command, server request, UI flow) and expected one-line result signature; or `N/A` (<reason>) for non-runnable or library-only changes or check-only guard tasks.>
- **NO_OP Trigger:** <task-specific condition where requested behavior already exists, or `None`>
- **PLAN_REQUIRED Trigger:** <task-specific condition requiring spec revision beyond generic execution conflicts, or `None`>
