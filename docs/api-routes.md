# API Routes

Base path: `/api/v1`

## Auth

- `POST /auth/register`
- `POST /auth/login`

## Catalog

- `GET /products`
- `GET /products?category=phones-tablets&search=smartphone&sort=price`

## Orders

- `POST /orders`

Request body:

```json
{
  "items": [
    {
      "productId": "prod_123",
      "quantity": 2
    }
  ],
  "address": {
    "fullName": "Jane Doe",
    "phone": "+254700000000",
    "city": "Nairobi",
    "line1": "Westlands"
  },
  "paymentMethod": "CARD"
}
```

## Payments

- `POST /payments/:orderId/intent`
- `POST /payments/webhooks/stripe`

## Vendor

- `GET /vendors/me/dashboard`

## Admin

- `GET /admin/dashboard`

