// Pure cart logic. Used by the page in the browser and by the Vitest unit tests.
export const MENU = [
  { id: 'kenya-aa', name: 'Kenya AA', priceCents: 1250 },
  { id: 'colombia-huila', name: 'Colombia Huila', priceCents: 1100 },
  { id: 'ethiopia-yirgacheffe', name: 'Ethiopia Yirgacheffe', priceCents: 1400 }
];

export function findItem(id) {
  const item = MENU.find((m) => m.id === id);
  if (!item) throw new Error(`Unknown item: ${id}`);
  return item;
}

export function addToCart(cart, id, qty = 1) {
  if (!Number.isInteger(qty) || qty < 1) throw new Error('Quantity must be a whole number of 1 or more');
  findItem(id);
  const next = { ...cart };
  next[id] = (next[id] || 0) + qty;
  return next;
}

export function itemCount(cart) {
  return Object.values(cart).reduce((sum, q) => sum + q, 0);
}

export function totalCents(cart) {
  return Object.entries(cart).reduce((sum, [id, q]) => sum + findItem(id).priceCents * q, 0);
}

export function formatPrice(cents) {
  return `$${(cents / 100).toFixed(2)}`;
}
