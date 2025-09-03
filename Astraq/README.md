# Astraq - Interstellar Fleet Management Smart Contract

A comprehensive space fleet management system built on the Stacks blockchain, allowing commanders to deploy, manage, and operate interstellar fleets with full vessel tracking and access control systems.

## 🚀 Overview

Astraq provides a decentralized platform for managing space fleets in a blockchain-based universe. Fleet commanders can deploy fleets, assign vessels, manage crew capacities, and grant access permissions to other officers. The system includes built-in safeguards, operational status tracking, and a federation tax system.

## 📋 Features

### Fleet Management
- **Deploy New Fleets**: Create fleets with custom designations and mission briefs
- **Operational Status Control**: Stand down or reactivate fleets as needed
- **Commander Authority**: Full control over owned fleets with permission delegation
- **Multi-Fleet Support**: Commanders can operate up to 100 fleets simultaneously

### Vessel Operations
- **Vessel Assignment**: Add ships to fleets with detailed specifications
- **Crew Management**: Update vessel crew capacities and combat ratings
- **Decommissioning**: Remove vessels from active fleet service
- **Maintenance Tracking**: Automatic logging of vessel maintenance schedules

### Access Control System
- **Clearance Levels**: Three permission tiers (monitor, command, modify)
- **Officer Permissions**: Grant specific access rights to trusted personnel
- **Commander Override**: Fleet commanders maintain ultimate authority
- **Security Validation**: Multiple authorization checks throughout operations

### Administrative Features
- **Federation Tax**: Configurable tax system (max 10%)
- **Fleet Admiral Controls**: System-wide administrative functions
- **Registry Management**: Comprehensive vessel and fleet tracking

## 🛠 Technical Specifications

### Constants
- `FLEET-ADMIRAL`: Contract deployer with administrative privileges
- Error codes for various failure scenarios (400-408 range)
- Federation tax rate stored in basis points (420 = 4.2%)

### Data Structures

#### Fleet Data
```clarity
{
  commander: principal,
  designation: string-ascii 64,
  mission-brief: string-ascii 256,
  total-firepower: uint,
  deployed-at: uint,
  is-operational: bool
}
```

#### Vessel Data
```clarity
{
  ship-class: string-ascii 12,
  vessel-name: string-ascii 64,
  crew-capacity: uint,
  tactical-weight: uint,
  combat-rating: uint,
  last-maintenance: uint
}
```

#### Clearance Permissions
```clarity
{
  can-monitor: bool,
  can-command: bool,
  can-modify: bool
}
```

## 🎮 Usage Guide

### Deploying a Fleet

```clarity
(contract-call? .spacehub deploy-fleet "Alpha Squadron" "Deep space exploration mission")
```

**Parameters:**
- `designation`: Fleet name (1-64 characters)
- `mission-brief`: Mission description (up to 256 characters)

**Returns:** Fleet ID (uint)

### Assigning Vessels

```clarity
(contract-call? .spacehub assign-vessel-to-fleet 
  u1                    ;; fleet-id
  "Destroyer"          ;; ship-class (max 12 chars)
  "USS Enterprise"     ;; vessel-name (max 64 chars)
  u150                 ;; crew-capacity
  u2500               ;; tactical-weight (max 10000)
)
```

**Requirements:**
- Must be fleet commander
- Fleet must be operational
- Crew capacity > 0
- Tactical weight ≤ 10,000

### Updating Vessel Capacity

```clarity
(contract-call? .spacehub update-vessel-capacity u1 u1 u200)
```

Automatically updates combat rating and fleet total firepower.

### Managing Fleet Status

```clarity
;; Stand down fleet
(contract-call? .spacehub stand-down-fleet u1)

;; Reactivate fleet
(contract-call? .spacehub reactivate-fleet u1)
```

### Granting Access Permissions

```clarity
(contract-call? .spacehub grant-fleet-clearance 
  u1                           ;; fleet-id
  'SP1234567890ABCDEF          ;; officer principal
  true                         ;; can-monitor
  false                        ;; can-command
  false                        ;; can-modify
)
```

## 📊 Read-Only Functions

### Fleet Information
```clarity
(contract-call? .spacehub get-fleet u1)
(contract-call? .spacehub get-fleet-vessel u1 u1)
(contract-call? .spacehub get-commander-fleets 'SP1234567890ABCDEF)
```

### Access Control
```clarity
(contract-call? .spacehub get-fleet-clearance u1 'SP1234567890ABCDEF)
(contract-call? .spacehub can-access-fleet u1 'SP1234567890ABCDEF)
```

### System Status
```clarity
(contract-call? .spacehub get-federation-tax)
(contract-call? .spacehub get-next-fleet-id)
(contract-call? .spacehub get-next-vessel-id)
(contract-call? .spacehub get-fleet-admiral)
```

## ⚠️ Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 400 | ERR-ADMIRAL-ONLY | Function requires fleet admiral privileges |
| 401 | ERR-CLEARANCE-DENIED | Insufficient permissions for operation |
| 402 | ERR-FLEET-NOT-FOUND | Specified fleet does not exist |
| 403 | ERR-VESSEL-NOT-FOUND | Specified vessel does not exist |
| 404 | ERR-INSUFFICIENT-FUEL | Reserved for future fuel system |
| 405 | ERR-INVALID-CAPACITY | Invalid capacity or empty designation |
| 406 | ERR-FLEET-EXISTS | Fleet ID already exists |
| 407 | ERR-INVALID-ALLOCATION | Invalid allocation (tactical weight or tax rate) |
| 408 | ERR-VESSEL-EXISTS | Reserved for future vessel collision detection |

## 🔒 Security Features

### Authorization Checks
- Fleet commanders have full control over their fleets
- Operations require active fleet status
- Multi-level permission system prevents unauthorized access
- Admiral-only functions for system configuration

### Data Validation
- String length limits prevent overflow attacks
- Numerical constraints on tactical weights and tax rates
- Existence checks before operations
- Capacity validation for crew assignments

### Operational Safeguards
- Fleets can be stood down to prevent operations during maintenance
- Vessel decommissioning properly updates fleet firepower
- Commander fleet lists are capped at 100 entries
- Federation tax capped at 10% maximum

## 🚀 Deployment

1. Deploy the contract to Stacks blockchain
2. The deployer becomes the Fleet Admiral
3. Set initial federation tax rate (optional)
4. Begin fleet deployment operations

## 🔄 Future Enhancements

- Fuel consumption system (ERR-INSUFFICIENT-FUEL reserved)
- Vessel collision detection (ERR-VESSEL-EXISTS reserved)
- Advanced combat simulation
- Inter-fleet communication protocols
- Resource management system
- Automated maintenance scheduling