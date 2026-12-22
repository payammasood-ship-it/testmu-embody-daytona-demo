import { MENU, addToCart, itemCount, totalCents, formatPrice } from '/cart.js';

let cart = {};
const menu = document.getElementById('menu');

for (const item of MENU) {
  const li = document.createElement('li');
  li.innerHTML = `<span>${item.name} · ${formatPrice(item.priceCents)}</span>`;
  const btn = document.createElement('button');
  btn.textContent = `Add ${item.name}`;
  btn.addEventListener('click', () => {
    cart = addToCart(cart, item.id);
    document.querySelector('[data-testid="cart-count"]').textContent = String(itemCount(cart));
    document.querySelector('[data-testid="cart-total"]').textContent = formatPrice(totalCents(cart));
  });
  li.appendChild(btn);
  menu.appendChild(li);
}
