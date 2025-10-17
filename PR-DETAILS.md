# Personalized Nutrition Smart Contracts

This PR implements two Clarity smart contracts for the AI Personal Nutrition Optimizer project:

## Metabolic Profile Analyzer

A smart contract that processes and stores user metabolic profile data securely on-chain, including:

- Genetic data
- Microbiome test results
- Blood work metrics
- Continuous glucose monitoring data
- Food sensitivity tracking
- Optimal macro ratios personalized for each user

The contract includes features for:
- Secure data management with user-controlled access
- Third-party app authorization system
- Privacy controls with profile locking/unlocking
- Food energy impact tracking

## Meal Planning Recommendation Engine

A smart contract that generates personalized meal plans based on the user's metabolic profile, including:

- User taste preference management
- Meal plan generation with nutritional targets
- Individual meal tracking with full nutritional breakdown
- Food photo analysis for nutritional content estimation
- Shopping list generation by store section
- Ingredient substitution suggestions based on dietary restrictions

## Implementation Details

Both contracts are implemented with a focus on:
- Clean, maintainable code
- Efficient data structures
- Privacy and security
- Extensibility for future features

The contracts are independent but complementary, with the Metabolic Profile Analyzer providing the foundation for the personalized recommendations in the Meal Planning Recommendation Engine.