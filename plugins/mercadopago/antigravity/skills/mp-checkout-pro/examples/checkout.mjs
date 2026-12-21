/**
 * Framework-neutral Checkout Pro example. Supply a trusted order loaded by the
 * application server and a Mercado Pago Preference instance configured there.
 */
export async function createCheckoutRedirect(order, preference) {
  const result = await preference.create({
    body: {
      items: order.items,
      external_reference: order.id,
    },
  });

  if (typeof result?.init_point !== "string" || !result.init_point) {
    throw new Error("Mercado Pago did not return a checkout URL");
  }

  return { status: 303, headers: { Location: result.init_point } };
}
