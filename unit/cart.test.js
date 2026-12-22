import { describe, it, expect } from 'vitest';
import { addToCart, itemCount, totalCents, formatPrice, findItem } from '../src/cart.js';

describe('cart', () => {
  it('adds an item to an empty cart', () => {
    expect(addToCart({}, 'kenya-aa')).toEqual({ 'kenya-aa': 1 });
  });

  it('adds to the quantity of an item already in the cart', () => {
    expect(addToCart({ 'kenya-aa': 1 }, 'kenya-aa', 2)).toEqual({ 'kenya-aa': 3 });
  });

  it('does not change the cart it was given', () => {
    const cart = { 'kenya-aa': 1 };
    addToCart(cart, 'colombia-huila');
    expect(cart).toEqual({ 'kenya-aa': 1 });
  });

  it('counts items across lines', () => {
    expect(itemCount({ 'kenya-aa': 2, 'colombia-huila': 1 })).toBe(3);
  });

  it('totals the cart in cents', () => {
    expect(totalCents({ 'kenya-aa': 2, 'colombia-huila': 1 })).toBe(3600);
  });

  it('formats cents as dollars', () => {
    expect(formatPrice(2500)).toBe('$25.00');
  });

  it('rejects an unknown item', () => {
    expect(() => findItem('decaf-mystery')).toThrow('Unknown item');
  });

  it('rejects a quantity below one', () => {
    expect(() => addToCart({}, 'kenya-aa', 0)).toThrow();
  });
});
