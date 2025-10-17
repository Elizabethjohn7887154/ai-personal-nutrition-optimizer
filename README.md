# AI Personal Nutrition Optimizer

A blockchain-based personalized nutrition application that leverages AI to analyze metabolic profiles, provide meal planning recommendations, and optimize health outcomes.

## Project Overview

The AI Personal Nutrition Optimizer is a decentralized application built on the Stacks blockchain using Clarity smart contracts. It enables users to:

1. Store and manage their metabolic profile data securely on the blockchain
2. Receive personalized meal recommendations based on their unique metabolic profile
3. Track progress and adjust nutritional recommendations over time

## Smart Contracts

This project includes two main smart contracts:

### Metabolic Profile Analyzer

This contract processes and stores user metabolic data including:
- Genetic information
- Microbiome test results
- Blood work data
- Continuous glucose monitoring metrics

The contract identifies food sensitivities, optimal macro ratios, and tracks how different foods affect energy levels and biomarkers.

### Meal Planning Recommendation Engine

This contract generates personalized meal plans based on:
- Nutritional targets from the Metabolic Profile Analyzer
- User taste preferences
- Dietary restrictions
- Food photo analysis for nutritional content estimation

It also creates shopping lists and suggests ingredient substitutions to accommodate dietary needs.

## Architecture

The smart contracts are designed to operate independently while complementing each other's functionality. User data is stored securely on-chain with proper access controls to ensure privacy and data ownership.

## Development

This project is developed using:
- Clarity programming language
- Clarinet development environment
- Stacks blockchain

## License

This project is licensed under the MIT License.