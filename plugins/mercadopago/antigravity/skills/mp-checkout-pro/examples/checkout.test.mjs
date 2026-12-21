import assert from "node:assert/strict";
import test from "node:test";
import { createCheckoutRedirect } from "./checkout.mjs";

const order = {
  id: "order-demo-001",
  items: [{ title: "Demo item", quantity: 1, unit_price: 100, currency_id: "CLP" }],
};

test("creates a preference for the server-side order and redirects to the returned URL", async () => {
  const checkoutUrl = "https://checkout.example.test/order-demo-001";
  const preference = {
    async create(payload) {
      assert.deepEqual(payload, {
        body: { items: order.items, external_reference: order.id },
      });
      return {
        id: "pref-demo-001",
        init_point: checkoutUrl,
        sandbox_init_point: "https://checkout.example.test/unused",
        test_only_credential: "APP_USR-demo-secret",
      };
    },
  };

  const response = await createCheckoutRedirect(order, preference);
  assert.deepEqual(response, { status: 303, headers: { Location: checkoutUrl } });
  assert.doesNotMatch(JSON.stringify(response), /APP_USR-demo-secret/);
});

test("does not redirect when the preference response lacks init_point", async () => {
  const preference = { create: async () => ({ id: "pref-demo-001" }) };

  await assert.rejects(createCheckoutRedirect(order, preference), /checkout URL/);
});
