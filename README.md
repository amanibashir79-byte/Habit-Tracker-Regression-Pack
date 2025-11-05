# Habit-Tracker-Regression-Pack

A sophisticated blockchain-based system for analyzing and predicting habit formation patterns using Clarity smart contracts on the Stacks blockchain.

## Overview

The Habit-Tracker-Regression-Pack provides analytical tools for understanding the sustainability of personal habits through mathematical modeling and on-chain data storage. This system helps users quantify the fragility of their habit streaks and predict the decay of motivation over time.

## Description

Backtests great habits you almost formed last quarter.

## Smart Contracts

### 1. Motivation Decay Predictor
**Purpose**: Estimates the half-life of good intentions per Monday

This contract models the natural decay of motivation over time, particularly focusing on the weekly reset phenomenon known as "Monday motivation." By tracking historical data and applying exponential decay models, it predicts how long your current motivation will last before requiring renewal.

**Key Features**:
- Tracks motivation levels over time
- Calculates half-life metrics for motivation persistence
- Provides weekly decay projections
- Historical data analysis for pattern recognition

### 2. Streak Fragility Index
**Purpose**: Quantifies the risk of losing momentum to a single donut

This contract assesses the robustness of habit streaks by analyzing vulnerability points and external temptation factors. It quantifies how likely a habit is to break given various scenarios and circumstances.

**Key Features**:
- Calculates streak fragility scores
- Tracks external temptation events
- Provides risk assessments for habit maintenance
- Historical break pattern analysis

## Technical Stack

- **Language**: Clarity
- **Platform**: Stacks Blockchain
- **Development Tool**: Clarinet
- **Testing**: Vitest

## Project Structure

```
Habit-Tracker-Regression-Pack/
├── contracts/
│   ├── motivation-decay-predictor.clar
│   └── streak-fragility-index.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
└── package.json
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)

### Installation

1. Clone the repository:
```bash
git clone https://github.com/amanibashir79-byte/Habit-Tracker-Regression-Pack.git
cd Habit-Tracker-Regression-Pack
```

2. Install dependencies:
```bash
npm install
```

### Usage

Check contract syntax:
```bash
clarinet check
```

Run tests:
```bash
npm test
```

Deploy to devnet:
```bash
clarinet integrate
```

## Contract Interactions

### Motivation Decay Predictor

Track your motivation levels and get predictions on sustainability.

### Streak Fragility Index

Assess the strength of your habit streaks and identify risk factors.

## Development

To add new functionality or modify existing contracts:

1. Make changes to the `.clar` files in the `contracts/` directory
2. Run `clarinet check` to validate syntax
3. Write tests in the `tests/` directory
4. Run the test suite to ensure everything works

## Contributing

Contributions are welcome! Please follow the standard fork-and-pull-request workflow.

## License

MIT License - feel free to use this project for personal or commercial purposes.

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.

---

**Note**: This project is for educational and analytical purposes. Habit formation is complex and multifaceted - these tools provide mathematical models but should not replace professional advice for serious behavioral change initiatives.
