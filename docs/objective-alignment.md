# Objective Alignment

## Objective 1

Design and implement a retail supply chain management application that supports inventory management, order processing, and supplier retailer interaction.

### Implemented in the phone app

- Dashboard focused on stock visibility and operational KPIs
- Inventory module for monitoring stock levels and availability
- Order processing module for supply order creation and status tracking
- Partner module for supplier and retailer relationship management

## Objective 2

Develop an inventory management module that allows suppliers and retailers to track stock levels, update product availability, and receive low-stock alerts in real time.

### Implemented in the phone app

- Per-product stock level and reorder point visibility
- Stock update form with availability status selection
- Low-stock alerts surfaced on the dashboard
- Supplier and retailer workflow positioning through shared order and partner views

## Assessment Properties

### 1. Objectives and Scope of the Project

The current app scope covers:

- inventory management
- order processing
- supplier and retailer interaction
- low-stock alerts
- staff login and registration
- dummy cashout workflow for operational payout simulation

### 2. Attractive GUI

The mobile interface already demonstrates:

- branded SupplyChain-Plus identity
- strong dashboard hero and KPI cards
- color-coded alerts and status indicators
- polished cards, modal forms, and quick actions
- mobile-first navigation suitable for presentation

### 3. Forms and Validation

Validated forms are present for:

- login
- registration
- stock updates
- order creation
- partner onboarding
- partner messaging
- checkout approval
- dummy cashout

Validation includes:

- required fields
- email validation
- password length checks
- numeric validation for stock and amount fields
- quantity and threshold validation
- phone/contact length checks

### 4. Implementation Progress

Implementation is beyond 50 percent for the assessed scope because the core mobile workflow is already operational.

Completed implementation:

- mobile user interface
- backend SCM API
- authentication flow
- inventory module
- order module
- partner interaction module
- low-stock alerting
- dummy payout/cashout flow
- Android APK generation

Clear remaining steps to complete the next phase:

1. Host the backend on a permanent public URL.
2. Rebuild the APK against that public backend URL.
3. Persist more operational data to PostgreSQL instead of in-memory demo storage.
4. Add role-specific dashboards for supplier, retailer, and warehouse officer users.
5. Add live notifications for low-stock and order updates.

## Remaining production work

- Persist forms to backend APIs instead of demo state
- Push notifications or websocket updates for true real-time alerts
- Role-aware login for supplier versus retailer permissions
- Inventory movement history and audit logging
