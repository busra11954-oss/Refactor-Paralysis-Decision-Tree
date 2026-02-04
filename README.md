# Refactor Paralysis Decision Tree

A Clarity smart contract system that documents and tracks the developer's journey from attempting a quick fix to inevitably rewriting the entire architecture.

## Overview

This project implements a blockchain-based tracking system for two common developer phenomena:

1. **Yak Shaving Depth Tracking** - Monitors how many layers deep a developer goes when trying to fix something simple
2. **Perfect Code Syndrome Timing** - Logs time spent on perfectionism while actual features remain unshipped

## Problem Statement

Every developer has experienced this: you start with a simple task like "fix button styling" and end up:
- Refactoring the entire CSS architecture
- Rebuilding the design system from scratch
- Learning Figma to create proper mockups
- Questioning your entire career choices

Similarly, developers often spend disproportionate amounts of time debating variable names, choosing the perfect architecture, or refactoring code that works perfectly fine - all while features that actually matter remain undelivered.

This smart contract system provides transparent, immutable tracking of these patterns to help developers recognize and manage their refactoring paralysis.

## Features

### Yak Shaving Depth Tracker
- Records each layer of work that branches from the original task
- Tracks the depth of rabbit holes (how many degrees of separation from the original goal)
- Maintains a complete audit trail of task divergence
- Provides metrics on average shaving depth per developer

### Perfect Code Syndrome Timer
- Logs time spent on perfectionism activities
- Tracks time spent vs actual value delivered
- Records debates and decisions that delay shipping
- Calculates efficiency ratios between polish time and feature delivery

## Smart Contracts

### `yak-shaving-depth-tracker.clar`
Manages the tracking of task divergence and yak shaving depth:
- Records original tasks and their subsequent branching tasks
- Calculates and stores depth metrics
- Provides query functions for analysis
- Maintains developer-specific tracking

### `perfect-code-syndrome-timer.clar`
Handles time tracking for perfectionism activities:
- Logs perfectionism sessions with timestamps
- Tracks debates, refactoring, and bikeshedding time
- Calculates time efficiency metrics
- Stores unshipped features alongside perfectionism time

## Technical Stack

- **Language**: Clarity
- **Platform**: Stacks Blockchain
- **Development Tool**: Clarinet
- **Testing**: Vitest

## Project Structure

```
Refactor-Paralysis-Decision-Tree/
├── contracts/
│   ├── yak-shaving-depth-tracker.clar
│   └── perfect-code-syndrome-timer.clar
├── tests/
│   ├── yak-shaving-depth-tracker.test.ts
│   └── perfect-code-syndrome-timer.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)

### Installation

```bash
# Clone the repository
git clone https://github.com/busra11954-oss/Refactor-Paralysis-Decision-Tree.git

# Navigate to project directory
cd Refactor-Paralysis-Decision-Tree

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Open Clarinet console
clarinet console
```

## Usage Examples

### Recording Yak Shaving

```clarity
;; Start with original task
(contract-call? .yak-shaving-depth-tracker record-task 
  "Fix button styling" 
  u0 
  none)

;; Record the divergence
(contract-call? .yak-shaving-depth-tracker record-task 
  "Refactor entire CSS architecture" 
  u1 
  (some u1))

;; Go deeper...
(contract-call? .yak-shaving-depth-tracker record-task 
  "Learn Figma" 
  u2 
  (some u2))
```

### Tracking Perfectionism

```clarity
;; Start a perfectionism session
(contract-call? .perfect-code-syndrome-timer start-session 
  "Debating variable names" 
  "user-authentication")

;; End session and record time
(contract-call? .perfect-code-syndrome-timer end-session 
  u1 
  u7200) ;; 2 hours in seconds
```

## Data Structures

### Yak Shaving Task
- `task-id`: Unique identifier
- `description`: What the task involves
- `depth`: How many layers from original goal
- `parent-task`: Reference to the task that spawned this one
- `developer`: Principal of the developer
- `timestamp`: When this divergence occurred

### Perfectionism Session
- `session-id`: Unique identifier
- `activity`: Description of perfectionism activity
- `feature`: The feature that remains unshipped
- `time-spent`: Duration in seconds
- `developer`: Principal of the developer
- `started-at`: Session start timestamp
- `ended-at`: Session end timestamp

## Contributing

Contributions are welcome! Whether it's:
- Adding new tracking metrics
- Improving the data models
- Enhancing query capabilities
- Writing better documentation

Please feel free to submit issues and pull requests.

## License

MIT License - feel free to use this system to track your own refactoring paralysis!

## Acknowledgments

Built with Clarity on the Stacks blockchain. Special thanks to every developer who has ever said "I'll just refactor this real quick" and emerged three days later with a completely rewritten codebase.

---

*Remember: Perfect is the enemy of shipped. But at least now you can track just how much of an enemy it is.*
