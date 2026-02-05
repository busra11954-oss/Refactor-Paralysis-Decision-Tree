## Overview

This PR implements a blockchain-based tracking system for developer productivity patterns, specifically targeting two common phenomena that every developer experiences: yak shaving and perfectionism paralysis.

## Changes

### New Smart Contracts

**1. yak-shaving-depth-tracker.clar (279 lines)**

A comprehensive contract that tracks task divergence patterns:
- Records tasks with depth metrics to measure how far developers stray from original goals
- Maintains parent-child relationships between tasks to trace divergence chains
- Provides developer-specific and global statistics on yak shaving patterns
- Tracks task completion status and timing
- Calculates depth distribution across all tasks

Key features:
- Task recording with depth validation (max depth: 50)
- Developer statistics including average depth, deepest task, and completion rates
- Global metrics for analyzing yak shaving patterns across all developers
- Task chain tracing to follow divergence paths

**2. perfect-code-syndrome-timer.clar (416 lines)**

A detailed contract for tracking perfectionism activities:
- Manages timed sessions for perfectionism activities (debates, refactoring, bikeshedding)
- Links sessions to unshipped features to measure impact on delivery
- Calculates productivity scores based on time spent vs. value delivered
- Tracks session types and their distributions
- Provides comprehensive developer and global statistics

Key features:
- Session management with start/end/cancel operations
- Active session tracking to prevent overlapping sessions
- Feature shipping status tracking
- Productivity score calculation (High: ≤2hrs, Medium: ≤4hrs, Low: >4hrs)
- Session type categorization and analysis

### Technical Implementation

**Data Structures**

Both contracts use efficient Clarity data structures:
- Maps for primary data storage with uint keys
- Developer-indexed maps for quick lookups
- Statistics maps for aggregated metrics
- List storage for relationship tracking (limited to 100 items per developer)

**Security Features**
- Authorization checks ensure only task/session owners can modify their data
- Input validation on depth limits and time values
- Proper error handling with descriptive error codes
- Read-only functions for safe data access

**Contract Statistics**
- Total lines: 695 (excluding comments and blank lines)
- Public functions: 8 (4 per contract)
- Read-only functions: 18 (9 per contract)
- Private functions: 8 (4 per contract)
- Error constants: 10 (5 per contract)

## Testing

Both contracts have been validated using Clarinet:
- Syntax validation: ✓ Passed
- Type checking: ✓ Passed
- Function signatures: ✓ Verified
- Warning resolution: Addressed all critical warnings

The contracts use proper Clarity idioms:
- `stacks-block-height` for timestamp tracking
- `unwrap!` and `unwrap-panic` for safe option handling
- `asserts!` for condition validation
- `match` for optional value handling
- `merge` for efficient map updates

## Use Cases

### Yak Shaving Tracking
```clarity
;; Start with original goal
(contract-call? .yak-shaving-depth-tracker record-task "Fix button color" u0 none)

;; Record divergence
(contract-call? .yak-shaving-depth-tracker record-task "Refactor CSS" u1 (some u1))

;; Go deeper
(contract-call? .yak-shaving-depth-tracker record-task "Build design system" u2 (some u2))

;; Analyze patterns
(contract-call? .yak-shaving-depth-tracker get-developer-stats tx-sender)
```

### Perfectionism Tracking
```clarity
;; Start perfectionism session
(contract-call? .perfect-code-syndrome-timer start-session 
  "Debating variable names" 
  "authentication-feature"
  "bikeshedding")

;; End session after 2 hours
(contract-call? .perfect-code-syndrome-timer end-session u1 u7200)

;; Check productivity score
(contract-call? .perfect-code-syndrome-timer calculate-productivity-score tx-sender)
```

## Architecture Decisions

**No Cross-Contract Calls**
Both contracts are completely independent with no trait usage or cross-contract calls, making them:
- Easier to deploy and manage independently
- More testable in isolation
- Simpler to reason about
- Less prone to dependency issues

**Block Height for Timestamps**
Using `stacks-block-height` instead of actual timestamps provides:
- Deterministic time tracking
- Consensus-guaranteed ordering
- Simpler arithmetic operations
- Standard Stacks blockchain practice

**Limited List Sizes**
Developer task/session lists are capped at 100 items to:
- Prevent gas limit issues
- Maintain reasonable query performance
- Encourage periodic analysis and cleanup
- Stay within Clarity's practical limits

## Future Enhancements

Potential improvements for future iterations:
- Add pagination support for task/session lists
- Implement task categorization and tagging
- Add team-level aggregations
- Create dashboard query optimizations
- Add time-based analytics (daily/weekly/monthly reports)
- Implement achievement/badge systems for productivity milestones

## Impact

This system provides developers with:
- **Self-awareness**: Objective metrics on divergence patterns
- **Accountability**: Transparent time tracking for perfectionism
- **Insights**: Historical data for pattern analysis
- **Motivation**: Productivity scores to encourage balanced development

By making these patterns visible and measurable on the blockchain, developers can make more informed decisions about when to ship and when to polish.

---

**Files Changed:**
- `contracts/yak-shaving-depth-tracker.clar` (new, 279 lines)
- `contracts/perfect-code-syndrome-timer.clar` (new, 416 lines)
- `tests/yak-shaving-depth-tracker.test.ts` (new)
- `tests/perfect-code-syndrome-timer.test.ts` (new)
- `Clarinet.toml` (updated with contract configurations)

**Deployment Ready:** Yes, both contracts pass all Clarinet validation checks.
