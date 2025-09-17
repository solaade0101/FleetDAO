 FleetDAO  Decentralized Fleet Insurance DAO

A Clarity smart contract implementing a Decentralized Autonomous Organization (DAO) for fleet insurance, where commercial vehicle owners pool resources and democratically vote on insurance claims.

 Overview

FleetDAO enables commercial vehicle owners to create a selfmanaged insurance pool through blockchain technology. Members contribute funds to a shared pool and participate in governance by voting on submitted insurance claims. This decentralized approach reduces overhead costs and gives participants direct control over claim approvals.

 Features

 Core Functionality
 Membership System: Vehicle owners join the DAO and maintain active status
 Resource Pooling: Members contribute STX tokens to build shared insurance funds
 Claim Management: Submit, vote on, and process insurance claims
 Democratic Governance: All members vote on claim approvals
 Automated Payouts: Approved claims are paid directly from the pool

 Security & Governance
 Minimum contribution requirements
 Timelimited voting periods
 Duplicate vote prevention
 Member verification for all operations
 Admin controls for key parameters

 Contract Functions

 Member Functions
 joindao()  Join the insurance DAO
 contribute(amount)  Add funds to the insurance pool
 submitclaim(amount, description)  Submit an insurance claim
 voteonclaim(claimid, votefor)  Vote on pending claims
 finalizeclaim(claimid)  Close voting and determine approval
 payoutclaim(claimid)  Execute approved claim payments

 ReadOnly Functions
 getpoolbalance()  Check total pooled funds
 getmemberinfo(member)  Get member details
 ismember(address)  Check membership status
 getclaim(claimid)  Get claim details
 hasvoted(claimid, voter)  Check if member voted on claim

 Admin Functions
 setminimumcontribution(amount)  Update minimum contribution
 setvotingperiod(blocks)  Update voting duration

 Getting Started

 Prerequisites
 [Clarinet](https://github.com/hirosystems/clarinet) installed
 Stacks wallet for testing

 Installation
1. Clone the repository
2. Run clarinet check to verify contract syntax
3. Use clarinet console to interact with the contract locally

Testing

Run the contract validation:
shellscript
clarinet check


 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run clarinet check to ensure no errors
5. Submit a pull request


 License

This project is open source and available under the MIT License.