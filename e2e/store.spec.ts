import { test, expect } from '@playwright/test';

test('the app answers on localhost', async ({ page }) => {
  await page.goto('/health');
  await expect(page.locator('body')).toContainText('"status":"ok"');
  await expect(page.locator('body')).toContainText('"host":"localhost"');
});

test('home page shows the store and an empty cart', async ({ page }) => {
  await page.goto('/');
  await expect(page).toHaveTitle('Brewly local');
  await expect(page.getByRole('heading', { name: 'Brewly local' })).toBeVisible();
  await expect(page.getByTestId('cart-count')).toHaveText('0');
  await expect(page.getByTestId('cart-total')).toHaveText('$0.00');
});

test('adding Kenya AA updates the cart', async ({ page }) => {
  await page.goto('/');
  await page.getByRole('button', { name: 'Add Kenya AA' }).click();
  await expect(page.getByTestId('cart-count')).toHaveText('1');
  await expect(page.getByTestId('cart-total')).toHaveText('$12.50');
});

test('adding two different coffees totals both', async ({ page }) => {
  await page.goto('/');
  await page.getByRole('button', { name: 'Add Kenya AA' }).click();
  await page.getByRole('button', { name: 'Add Colombia Huila' }).click();
  await expect(page.getByTestId('cart-count')).toHaveText('2');
  await expect(page.getByTestId('cart-total')).toHaveText('$23.50');
});
