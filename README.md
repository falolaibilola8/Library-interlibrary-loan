# Library Interlibrary Loan

A decentralized academic resource platform built on the Stacks blockchain for facilitating book sharing between libraries with comprehensive request management and shipping coordination capabilities.

## Overview

This smart contract system enables libraries to efficiently share resources through an interlibrary loan network. The platform manages loan requests, locates materials across participating libraries, coordinates shipping logistics, tracks due dates, and manages returns with complete transparency and accountability.

## Core Features

### Request Management
- Patron loan request submission and tracking
- ISBN and catalog-based material identification
- Priority level assignment for urgent requests
- Request status monitoring (pending, approved, fulfilled, denied)
- Multi-library request routing

### Material Location
- Cross-library inventory search capabilities
- Availability verification across network
- Holding library identification
- Alternative edition discovery
- Collection type categorization

### Shipping Coordination
- Outbound shipment scheduling and tracking
- Carrier and tracking number documentation
- Estimated delivery date calculation
- Inbound shipment confirmation
- Package condition verification

### Due Date Tracking
- Automatic due date calculation based on loan periods
- Extension request management
- Overdue notification triggers
- Grace period configuration
- Fine calculation support

### Return Management
- Return shipment coordination
- Condition assessment documentation
- Damage reporting and resolution
- Lost item processing
- Return confirmation and completion

## Smart Contracts

### interlibrary-loan-coordinator
The primary contract managing loan requests, material location, shipping coordination, due date tracking, and return processing for academic resource sharing between libraries.

## Technical Architecture

### Data Structures
- Library network profiles
- Patron loan requests
- Material holdings records
- Shipment tracking data
- Due date schedules
- Return documentation

### Key Functions
- Process loan requests
- Locate materials across libraries
- Coordinate shipping logistics
- Track due dates and extensions
- Manage returns and condition assessment
- Generate usage statistics

## Use Cases

1. **University Libraries**: Share specialized academic resources between campus libraries
2. **Public Library Systems**: Enable resource sharing across municipal library branches
3. **Research Institutions**: Facilitate access to rare books and research materials
4. **Consortium Networks**: Coordinate loans across multi-state library consortia
5. **Special Collections**: Manage controlled access to rare and archival materials

## Benefits

- **Efficiency**: Automated request routing reduces manual coordination overhead
- **Transparency**: Complete audit trail for all loan transactions
- **Accountability**: Clear responsibility tracking for materials in transit
- **Accessibility**: Expanded patron access to resources beyond local collections
- **Cost-Effectiveness**: Reduced duplicate acquisitions through resource sharing
- **Data Integrity**: Immutable blockchain records prevent disputes

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment
- Understanding of Clarity smart contract language

### Installation
```bash
# Clone the repository
git clone https://github.com/falolaibilola8/Library-interlibrary-loan.git

# Navigate to project directory
cd Library-interlibrary-loan

# Install dependencies
npm install

# Check contracts
clarinet check
```

### Testing
```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/interlibrary-loan-coordinator_test.ts
```

### Deployment
```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Contract Interactions

### Processing Requests
Librarians can submit interlibrary loan requests on behalf of patrons, including material details, priority level, and requesting library information.

### Locating Materials
The system searches the library network to identify which institutions hold the requested material and can fulfill the loan request.

### Coordinating Shipments
Lending libraries can schedule outbound shipments with carrier details and tracking information, while borrowing libraries confirm receipt.

### Tracking Due Dates
The system automatically calculates due dates based on configured loan periods and enables extension requests with approval workflows.

### Managing Returns
Borrowing libraries can coordinate return shipments, document material condition, and confirm successful returns to complete the loan cycle.

## Security Considerations

- Role-based access control for library staff
- Patron privacy protection for request data
- Secure material tracking throughout transit
- Audit logging for all transactions
- Damage claim dispute resolution mechanisms

## Roadmap

- [ ] Integration with library management systems (ILS)
- [ ] Automated material availability checking
- [ ] Real-time shipment tracking via carrier APIs
- [ ] Mobile app for patron request submission
- [ ] AI-powered alternative material recommendations
- [ ] Analytics dashboard for usage metrics

## Contributing

Contributions are welcome! Please read our contributing guidelines and submit pull requests for any enhancements.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or feature requests, please open an issue on GitHub or contact the development team.

## Acknowledgments

Built with Clarity on the Stacks blockchain to ensure transparency, efficiency, and trust in interlibrary resource sharing.
